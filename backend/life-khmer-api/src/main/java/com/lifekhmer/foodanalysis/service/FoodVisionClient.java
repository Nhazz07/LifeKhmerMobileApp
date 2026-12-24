package com.lifekhmer.foodanalysis.service;

import java.math.BigDecimal;
import java.util.List;

public interface FoodVisionClient {

    boolean isConfigured();

    FoodVisionResult analyze(byte[] content, String contentType);

    record VitaminEstimate(
            String name,
            String amount,
            String unit,
            BigDecimal dailyValuePercent
    ) {
    }

    record FoodVisionResult(
            String detectedFoodName,
            BigDecimal confidence,
            BigDecimal calories,
            BigDecimal protein,
            BigDecimal carbohydrates,
            BigDecimal sugar,
            BigDecimal fat,
            BigDecimal suggestedPortionGrams,
            String rawResponse,
            List<VitaminEstimate> vitamins,
            String recommendation,
            String recommendationReason
    ) {
    }
}
