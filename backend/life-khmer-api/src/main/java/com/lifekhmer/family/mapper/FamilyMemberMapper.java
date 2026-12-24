package com.lifekhmer.family.mapper;

import com.lifekhmer.family.dto.request.FamilyMemberRequest;
import com.lifekhmer.family.dto.response.FamilyMemberResponse;
import com.lifekhmer.family.entity.FamilyMember;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;

@Component
public class FamilyMemberMapper {

    private static final BigDecimal DEFAULT_SUGAR_LIMIT = BigDecimal.valueOf(30);

    public FamilyMemberResponse toResponse(FamilyMember member) {
        return new FamilyMemberResponse(
                member.getId(),
                member.getFullName(),
                member.getRelationship(),
                member.getDateOfBirth(),
                member.getGender(),
                member.getDailySugarLimitG(),
                member.getCreatedAt(),
                member.getUpdatedAt()
        );
    }

    public void apply(FamilyMember member, FamilyMemberRequest request) {
        member.setFullName(request.fullName().trim());
        member.setRelationship(request.relationship().trim());
        member.setDateOfBirth(request.dateOfBirth());
        String gender = request.gender() == null ? null : request.gender().trim();
        member.setGender(gender == null || gender.isEmpty() ? null : gender);
        member.setDailySugarLimitG(request.dailySugarLimitG() == null
                ? DEFAULT_SUGAR_LIMIT
                : request.dailySugarLimitG());
    }
}
