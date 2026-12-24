package com.lifekhmer.family.dto.response;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

public record FamilyMemberResponse(
        UUID id,
        String fullName,
        String relationship,
        LocalDate dateOfBirth,
        String gender,
        BigDecimal dailySugarLimitG,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
}
