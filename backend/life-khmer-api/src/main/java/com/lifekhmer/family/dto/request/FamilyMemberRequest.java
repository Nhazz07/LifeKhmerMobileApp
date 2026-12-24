package com.lifekhmer.family.dto.request;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Past;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

public record FamilyMemberRequest(
        @NotBlank @Size(max = 100) String fullName,
        @NotBlank @Size(max = 50) String relationship,
        @Past LocalDate dateOfBirth,
        @Size(max = 30) String gender,
        @DecimalMin("0.01") @DecimalMax("2000.00") BigDecimal dailySugarLimitG
) {
}
