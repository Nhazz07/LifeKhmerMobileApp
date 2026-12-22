package com.lifekhmer.foodanalysis.service;

import java.math.BigDecimal;

public interface FoodVisionClient {

    boolean isConfigured();

    FoodVisionResult analyze(byte[] content, String contentType);

    record FoodVisionResult(
            String detectedFoodName,
            BigDecimal confidence,
            BigDecimal calories,
            BigDecimal protein,
            BigDecimal carbohydrates,
            BigDecimal sugar,
            BigDecimal fat,
            BigDecimal suggestedPortionGrams,
            String rawResponse
    ) {
    }
}
