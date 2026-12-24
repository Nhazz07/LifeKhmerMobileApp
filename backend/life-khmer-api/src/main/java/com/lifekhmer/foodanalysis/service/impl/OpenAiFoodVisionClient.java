package com.lifekhmer.foodanalysis.service.impl;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.lifekhmer.common.exception.RateLimitException;
import com.lifekhmer.common.exception.ServiceUnavailableException;
import com.lifekhmer.foodanalysis.service.FoodVisionClient;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Base64;

@Service
public class OpenAiFoodVisionClient implements FoodVisionClient {
    private static final Logger log = LoggerFactory.getLogger(OpenAiFoodVisionClient.class);
    static final String DEFAULT_FREE_MODEL = "openrouter/free";
    private static final String DEFAULT_BASE_URL = "https://openrouter.ai/api/v1";
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;

    @Value("${app.openai.api-key:}")
    private String apiKey;
    @Value("${app.openai.base-url:https://openrouter.ai/api/v1}")
    private String baseUrl;
    @Value("${app.openai.model:openrouter/free}")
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
        String resolvedModel = resolveModel();
        payload.put("model", resolvedModel);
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
                "Identify the dish in this photo and estimate its nutrition. Return JSON with fields: "
                        + "detectedFoodName (string), confidence (number 0-100), "
                        + "calories (kcal for the suggested portion), protein (g), "
                        + "carbohydrates (g), sugar (g, total sugars), fat (g), "
                        + "suggestedPortionGrams (number), "
                        + "vitamins (array of objects with name, amount, unit, dailyValuePercent; "
                        + "include the main vitamins and minerals such as Vitamin A, Vitamin C, B vitamins, "
                        + "iron, calcium, potassium, and sodium when relevant; dailyValuePercent is a number 0-500), "
                        + "recommendation (one of GOOD, MODERATE, LIMIT; use LIMIT when high in sugar, sodium, "
                        + "saturated fat, or generally advised not to eat in large amounts), "
                        + "recommendationReason (short plain-language explanation, maximum 40 words). "
                        + "Use non-negative numbers and estimate the whole visible serving. "
                        + "If the image is unclear, make your best conservative estimate and explain the uncertainty.");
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
            if (response.statusCode() == 429) {
                log.warn("OpenRouter rate limit reached for model {}", resolvedModel);
                throw new RateLimitException(
                        "OpenRouter free-model rate limit reached. Free models allow about 20 requests per minute "
                                + "and 50 requests per day. Please wait and try again later.");
            }
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                log.warn("OpenRouter vision request failed with status {} for model {}",
                        response.statusCode(), resolvedModel);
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
        return FoodVisionResponseParser.parse(objectMapper, content);
    }

    String resolveModel() {
        String configured = model == null ? "" : model.trim();
        if (configured.isEmpty()) {
            return DEFAULT_FREE_MODEL;
        }
        if (!configured.equals(DEFAULT_FREE_MODEL) && !configured.endsWith(":free")) {
            log.warn("Configured OpenRouter model '{}' is not a free model; using {}", configured, DEFAULT_FREE_MODEL);
            return DEFAULT_FREE_MODEL;
        }
        return configured;
    }

    private String chatCompletionsUrl() {
        String base = baseUrl == null || baseUrl.isBlank()
                ? DEFAULT_BASE_URL
                : baseUrl.trim();
        while (base.endsWith("/")) {
            base = base.substring(0, base.length() - 1);
        }
        return base + "/chat/completions";
    }
}
