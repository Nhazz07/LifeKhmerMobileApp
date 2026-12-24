package com.lifekhmer.nutrition.dto.request;

import com.lifekhmer.nutrition.entity.MealType;
import jakarta.validation.constraints.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record CustomMealRequest(
        @NotBlank
        @Size(max = 150)
        String foodName,

        @NotNull
        MealType mealType,

        @DecimalMin("0.01")
        @DecimalMax("5000")
        BigDecimal portionGrams,

        @PastOrPresent
        LocalDateTime consumedAt,

        @Size(max = 1000)
        String notes,

        @DecimalMin("0")
        @DecimalMax("100000")
        BigDecimal calories,

        @DecimalMin("0")
        @DecimalMax("10000")
        BigDecimal protein,

        @DecimalMin("0")
        @DecimalMax("10000")
        BigDecimal carbohydrates,

        @DecimalMin("0")
        @DecimalMax("10000")
        BigDecimal fat,

        @NotNull
        @DecimalMin("0")
        @DecimalMax("10000")
        BigDecimal sugar,

        @DecimalMin("0")
        @DecimalMax("10000")
        BigDecimal fiber
) {
}
