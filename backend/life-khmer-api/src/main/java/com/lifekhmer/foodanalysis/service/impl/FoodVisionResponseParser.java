package com.lifekhmer.foodanalysis.service.impl;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifekhmer.common.exception.ServiceUnavailableException;
import com.lifekhmer.foodanalysis.service.FoodVisionClient;
import com.lifekhmer.foodanalysis.service.FoodVisionClient.FoodVisionResult;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

final class FoodVisionResponseParser {

    private static final BigDecimal MAX_CONFIDENCE = BigDecimal.valueOf(100);
    private static final BigDecimal DEFAULT_PORTION_GRAMS = BigDecimal.valueOf(250);

    private FoodVisionResponseParser() {
    }

    static FoodVisionResult parse(ObjectMapper objectMapper, String content) {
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

            if (calories.compareTo(BigDecimal.ZERO) == 0
                    && protein.compareTo(BigDecimal.ZERO) == 0
                    && carbohydrates.compareTo(BigDecimal.ZERO) == 0
                    && sugar.compareTo(BigDecimal.ZERO) == 0
                    && fat.compareTo(BigDecimal.ZERO) == 0) {
                throw new ServiceUnavailableException(
                        "AI food analysis could not estimate nutrition for this image");
            }

            String recommendation = normalizeRecommendation(
                    firstText(root, "recommendation", "advice", "verdict", "recommendationLevel"));
            String recommendationReason = firstText(
                    root, "recommendationReason", "reason", "healthAdvice", "adviceText");
            if (recommendationReason == null || recommendationReason.isBlank()) {
                recommendationReason = "AI nutrition estimate. Enjoy a balanced variety of foods.";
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
                    json,
                    parseVitamins(root.get("vitamins")),
                    recommendation,
                    recommendationReason.trim()
            );
        } catch (ServiceUnavailableException exception) {
            throw exception;
        } catch (IOException | RuntimeException exception) {
            throw new ServiceUnavailableException("AI food analysis returned an invalid response");
        }
    }


    private static List<FoodVisionClient.VitaminEstimate> parseVitamins(JsonNode node) {
        List<FoodVisionClient.VitaminEstimate> vitamins = new ArrayList<>();
        if (node == null || node.isNull()) {
            return vitamins;
        }
        if (node.isTextual()) {
            String text = node.asText("").trim();
            if (!text.isEmpty()) {
                vitamins.add(new FoodVisionClient.VitaminEstimate(text, "", "", null));
            }
            return vitamins;
        }
        if (!node.isArray()) {
            return vitamins;
        }
        for (JsonNode item : node) {
            if (item == null || item.isNull()) {
                continue;
            }
            if (item.isTextual()) {
                String name = item.asText("").trim();
                if (!name.isEmpty()) {
                    vitamins.add(new FoodVisionClient.VitaminEstimate(name, "", "", null));
                }
                continue;
            }
            if (!item.isObject()) {
                continue;
            }
            String name = textValue(item, "name", "vitamin", "nutrient");
            if (name == null || name.isBlank()) {
                continue;
            }
            String amount = textValue(item, "amount", "quantity", "value");
            String unit = textValue(item, "unit", "measure");
            BigDecimal dvPercent = optionalDecimal(item,
                    "dailyValuePercent", "percentDailyValue", "dvPercent", "dailyValue");
            if (dvPercent != null) {
                dvPercent = dvPercent.max(BigDecimal.ZERO).min(BigDecimal.valueOf(500))
                        .setScale(1, RoundingMode.HALF_UP);
            }
            vitamins.add(new FoodVisionClient.VitaminEstimate(
                    name.trim(),
                    amount == null ? "" : amount.trim(),
                    unit == null ? "" : unit.trim(),
                    dvPercent));
            if (vitamins.size() >= 12) {
                break;
            }
        }
        return vitamins;
    }

    private static String textValue(JsonNode root, String... names) {
        for (String name : names) {
            JsonNode node = root.get(name);
            if (node != null && !node.isNull() && !node.isMissingNode()) {
                String value = node.asText("").trim();
                if (!value.isEmpty()) {
                    return value;
                }
            }
        }
        return null;
    }

    private static String normalizeRecommendation(String value) {
        if (value == null || value.isBlank()) {
            return "MODERATE";
        }
        String normalized = value.trim().toUpperCase(Locale.ROOT);
        if (normalized.equals("GOOD") || normalized.equals("LIMIT") || normalized.equals("MODERATE")) {
            return normalized;
        }
        if (normalized.contains("LIMIT") || normalized.contains("AVOID")
                || normalized.contains("NOT RECOMMEND") || normalized.contains("EAT LESS")
                || normalized.contains("TOO MUCH") || normalized.contains("UNHEALTHY")
                || normalized.contains("HIGH RISK")) {
            return "LIMIT";
        }
        if (normalized.contains("MODERATE") || normalized.contains("IN MODERATION")
                || normalized.contains("OCCASIONAL") || normalized.contains("BALANCED")) {
            return "MODERATE";
        }
        if (normalized.contains("GOOD") || normalized.contains("HEALTHY")
                || normalized.contains("RECOMMEND")) {
            return "GOOD";
        }
        return "MODERATE";
    }

    static String stripCodeFences(String text) {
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

    private static BigDecimal requiredDecimal(JsonNode root, String... names) {
        BigDecimal value = optionalDecimal(root, names);
        if (value == null) {
            throw new ServiceUnavailableException("AI food analysis returned incomplete nutrition data");
        }
        return value;
    }

    private static BigDecimal optionalDecimal(JsonNode root, String... names) {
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

    private static String firstText(JsonNode root, String... names) {
        for (String name : names) {
            JsonNode node = root.get(name);
            if (node != null && !node.isNull() && !node.asText("").isBlank()) {
                return node.asText();
            }
        }
        return null;
    }

    private static BigDecimal nonNegative(BigDecimal value, String field) {
        if (value.compareTo(BigDecimal.ZERO) < 0) {
            throw new ServiceUnavailableException("AI food analysis returned a negative " + field + " value");
        }
        return value;
    }
}
