package com.lifekhmer.authentication.dto.response;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

public record AuthMeResponse(
        UUID userId,
        UUID accountId,
        String fullName,
        String email,
        LocalDate dateOfBirth,
        String gender,
        BigDecimal heightCm,
        BigDecimal weightKg,
        BigDecimal dailySugarLimitG,
        String preferredLanguage,
        String profileImageKey,
        String status,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
