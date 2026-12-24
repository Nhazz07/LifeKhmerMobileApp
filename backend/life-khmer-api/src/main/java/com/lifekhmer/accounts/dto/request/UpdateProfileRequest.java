package com.lifekhmer.accounts.dto.request;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Past;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

public record UpdateProfileRequest(
        @NotBlank @Size(max = 100) String fullName,
        @Past LocalDate dateOfBirth,
        @Size(max = 30) String gender,
        @DecimalMin("30.00") @DecimalMax("300.00") BigDecimal heightCm,
        @DecimalMin("2.00") @DecimalMax("500.00") BigDecimal weightKg,
        @DecimalMin("0.01") @DecimalMax("2000.00") BigDecimal dailySugarLimitG,
        @NotBlank @Size(max = 10) String preferredLanguage
) {
}
