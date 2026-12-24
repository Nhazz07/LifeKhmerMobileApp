package com.lifekhmer.foodanalysis.dto.response;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

public record FoodAnalysisResponse(
        UUID id,
        String imageUrl,
        String detectedFoodName,
        BigDecimal confidence,
        String status,
        BigDecimal estimatedCalories,
        BigDecimal estimatedProtein,
        BigDecimal estimatedCarbohydrates,
        BigDecimal estimatedSugar,
        BigDecimal estimatedFat,
        BigDecimal suggestedPortionGrams,
        List<VitaminInfo> vitamins,
        String recommendation,
        String recommendationReason,
        boolean isEstimate,
        String disclaimer,
        LocalDateTime createdAt
) {
    public record VitaminInfo(
            String name,
            String amount,
            String unit,
            BigDecimal dailyValuePercent
    ) {
    }
}
