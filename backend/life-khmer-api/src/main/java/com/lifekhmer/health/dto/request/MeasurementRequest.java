package com.lifekhmer.health.dto.request;

import com.lifekhmer.health.entity.MeasurementType;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PastOrPresent;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.UUID;

public record MeasurementRequest(
        @NotNull
        MeasurementType measurementType,

        @NotNull
        @DecimalMin("0.01")
        @DecimalMax("1000")
        BigDecimal value,

        @DecimalMin("0.01")
        @DecimalMax("1000")
        BigDecimal secondaryValue,

        @NotBlank
        @Size(max = 20)
        String unit,

        @NotNull
        @PastOrPresent
        LocalDateTime recordedAt,

        @Size(max = 1000)
        String notes,

        UUID familyMemberId
) {
}
