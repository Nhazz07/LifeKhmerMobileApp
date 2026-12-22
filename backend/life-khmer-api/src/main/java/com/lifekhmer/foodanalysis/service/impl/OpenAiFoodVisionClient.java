package com.lifekhmer.foodanalysis.service.impl;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.lifekhmer.common.exception.ServiceUnavailableException;
import com.lifekhmer.foodanalysis.service.FoodVisionClient;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Base64;

@Service
public class OpenAiFoodVisionClient implements FoodVisionClient {
    private static final Logger log = LoggerFactory.getLogger(OpenAiFoodVisionClient.class);
    private static final BigDecimal MAX_CONFIDENCE = BigDecimal.valueOf(100);
    private static final BigDecimal DEFAULT_PORTION_GRAMS = BigDecimal.valueOf(250);

    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;

    @Value("${app.openai.api-key:}")
    private String apiKey;
    @Value("${app.openai.base-url:https://openrouter.ai/api/v1}")
    private String baseUrl;
    @Value("${app.openai.model:openai/gpt-4o-mini}")
    private String model;
    @Value("${app.openai.http-referer:}")
    private String httpReferer;
    @Value("${app.openai.app-title:LifeKhmer}")
    private String appTitle;
    @Value("${app.openai.timeout-seconds:45}")
    private long timeoutSeconds;

    public OpenAiFoodVisionClient(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(10))
                .build();
    }

    @Override
    public boolean isConfigured() {
        return apiKey != null && !apiKey.isBlank();
    }

    @Override
    public FoodVisionResult analyze(byte[] content, String contentType) {
        if (!isConfigured()) {
            throw new ServiceUnavailableException("AI food analysis is not configured");
        }

        String dataUrl = "data:" + contentType + ";base64,"
                + Base64.getEncoder().encodeToString(content);
        ObjectNode payload = objectMapper.createObjectNode();
        payload.put("model", model == null || model.isBlank() ? "openai/gpt-4o-mini" : model.trim());
        payload.put("temperature", 0.2);

        ObjectNode responseFormat = payload.putObject("response_format");
        responseFormat.put("type", "json_object");

        ArrayNode messages = payload.putArray("messages");
        ObjectNode systemMessage = messages.addObject();
        systemMessage.put("role", "system");
        systemMessage.put("content",
                "You analyze photos of Cambodian food and return conservative nutritional estimates. "
                        + "Never give medical diagnosis. Reply with JSON only.");

        ObjectNode userMessage = messages.addObject();
        userMessage.put("role", "user");
        ArrayNode userContent = userMessage.putArray("content");
        ObjectNode textPart = userContent.addObject();
        textPart.put("type", "text");
        textPart.put("text",
                "Identify the dish in this photo. Return JSON with fields: "
                        + "detectedFoodName (string), confidence (number 0-100), "
                        + "calories (kcal for the suggested portion), protein (g), "
                        + "carbohydrates (g), sugar (g, total sugars), fat (g), "
                        + "suggestedPortionGrams (number). "
                        + "Use non-negative numbers and estimate the whole visible serving.");
        ObjectNode imagePart = userContent.addObject();
        imagePart.put("type", "image_url");
        ObjectNode imageUrl = imagePart.putObject("image_url");
        imageUrl.put("url", dataUrl);

        HttpRequest request;
        try {
            HttpRequest.Builder requestBuilder = HttpRequest.newBuilder(URI.create(chatCompletionsUrl()))
                    .timeout(Duration.ofSeconds(Math.max(5, timeoutSeconds)))
                    .header("Authorization", "Bearer " + apiKey.trim())
                    .header("Content-Type", "application/json");
            if (httpReferer != null && !httpReferer.isBlank()) {
                requestBuilder.header("HTTP-Referer", httpReferer.trim());
            }
            if (appTitle != null && !appTitle.isBlank()) {
                requestBuilder.header("X-Title", appTitle.trim());
            }
            request = requestBuilder
                    .POST(HttpRequest.BodyPublishers.ofString(objectMapper.writeValueAsString(payload)))
                    .build();
        } catch (IllegalArgumentException exception) {
            throw new ServiceUnavailableException("AI food analysis endpoint is invalid");
        } catch (IOException exception) {
            throw new ServiceUnavailableException("AI food analysis request could not be prepared");
        }

        try {
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                log.warn("OpenAI vision request failed with status {}", response.statusCode());
                throw new ServiceUnavailableException("AI food analysis service is temporarily unavailable");
            }
            JsonNode root = objectMapper.readTree(response.body());
            JsonNode choices = root.path("choices");
            if (!choices.isArray() || choices.isEmpty()) {
                throw new ServiceUnavailableException("AI food analysis returned an invalid response");
            }
            String contentText = choices.path(0).path("message").path("content").asText("");
            return parseVisionResult(contentText);
        } catch (IOException exception) {
            throw new ServiceUnavailableException("AI food analysis service is temporarily unavailable");
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            throw new ServiceUnavailableException("AI food analysis was interrupted");
        }
    }

    FoodVisionResult parseVisionResult(String content) {
        if (content == null || content.isBlank()) {
            throw new ServiceUnavailableException("AI food analysis returned an empty response");
        }
        String json = stripCodeFences(content.trim());
        try {
            JsonNode root = objectMapper.readTree(json);
            String detectedFoodName = firstText(root, "detectedFoodName", "foodName", "name");
            if (detectedFoodName == null || detectedFoodName.isBlank()) {
                throw new ServiceUnavailableException("AI food analysis did not identify a food");
            }

            BigDecimal calories = requiredDecimal(root, "calories", "estimatedCalories");
            BigDecimal protein = requiredDecimal(root, "protein", "estimatedProtein");
            BigDecimal carbohydrates = requiredDecimal(root, "carbohydrates", "carbs", "estimatedCarbohydrates");
            BigDecimal sugar = requiredDecimal(root, "sugar", "sugars", "estimatedSugar");
            BigDecimal fat = requiredDecimal(root, "fat", "estimatedFat");

            BigDecimal confidence = optionalDecimal(root, "confidence");
            if (confidence == null) {
                confidence = BigDecimal.ZERO;
            }
            if (confidence.compareTo(BigDecimal.ZERO) >= 0 && confidence.compareTo(BigDecimal.ONE) <= 0) {
                confidence = confidence.multiply(MAX_CONFIDENCE);
            }
            confidence = confidence.max(BigDecimal.ZERO).min(MAX_CONFIDENCE)
                    .setScale(2, RoundingMode.HALF_UP);

            BigDecimal portion = optionalDecimal(root, "suggestedPortionGrams", "portionGrams");
            if (portion == null || portion.compareTo(BigDecimal.ZERO) <= 0) {
                portion = DEFAULT_PORTION_GRAMS;
            }

            return new FoodVisionResult(
                    detectedFoodName.trim(),
                    confidence,
                    nonNegative(calories, "calories"),
                    nonNegative(protein, "protein"),
                    nonNegative(carbohydrates, "carbohydrates"),
                    nonNegative(sugar, "sugar"),
                    nonNegative(fat, "fat"),
                    portion.setScale(2, RoundingMode.HALF_UP),
                    json
            );
        } catch (ServiceUnavailableException exception) {
            throw exception;
        } catch (IOException | RuntimeException exception) {
            throw new ServiceUnavailableException("AI food analysis returned an invalid response");
        }
    }

    private String chatCompletionsUrl() {
        String base = baseUrl == null || baseUrl.isBlank()
                ? "https://openrouter.ai/api/v1"
                : baseUrl.trim();
        while (base.endsWith("/")) {
            base = base.substring(0, base.length() - 1);
        }
        return base + "/chat/completions";
    }

    private BigDecimal requiredDecimal(JsonNode root, String... names) {
        BigDecimal value = optionalDecimal(root, names);
        if (value == null) {
            throw new ServiceUnavailableException("AI food analysis returned incomplete nutrition data");
        }
        return value;
    }

    private BigDecimal optionalDecimal(JsonNode root, String... names) {
        for (String name : names) {
            JsonNode node = root.get(name);
            if (node != null && !node.isNull() && !node.isMissingNode()) {
                try {
                    if (node.isNumber()) {
                        return node.decimalValue();
                    }
                    String text = node.asText("").trim();
                    if (!text.isEmpty()) {
                        return new BigDecimal(text);
                    }
                } catch (NumberFormatException ignored) {
                    throw new ServiceUnavailableException("AI food analysis returned invalid numbers");
                }
            }
        }
        return null;
    }

    private String firstText(JsonNode root, String... names) {
        for (String name : names) {
            JsonNode node = root.get(name);
            if (node != null && !node.isNull() && !node.asText("").isBlank()) {
                return node.asText();
            }
        }
        return null;
    }

    private BigDecimal nonNegative(BigDecimal value, String field) {
        if (value.compareTo(BigDecimal.ZERO) < 0) {
            throw new ServiceUnavailableException("AI food analysis returned a negative " + field + " value");
        }
        return value;
    }

    private String stripCodeFences(String text) {
        String cleaned = text;
        if (cleaned.startsWith("```")) {
            int firstNewline = cleaned.indexOf('\n');
            if (firstNewline >= 0) {
                cleaned = cleaned.substring(firstNewline + 1);
            }
            int closingFence = cleaned.lastIndexOf("```");
            if (closingFence >= 0) {
                cleaned = cleaned.substring(0, closingFence);
            }
        }
        int start = cleaned.indexOf('{');
        int end = cleaned.lastIndexOf('}');
        if (start >= 0 && end > start) {
            cleaned = cleaned.substring(start, end + 1);
        }
        return cleaned.trim();
    }
}
