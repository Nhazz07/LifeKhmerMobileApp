package com.lifekhmer.accounts.mapper;

import com.lifekhmer.accounts.dto.request.UpdateProfileRequest;
import com.lifekhmer.accounts.dto.response.ProfileResponse;
import com.lifekhmer.accounts.entity.User;
import org.springframework.stereotype.Component;

@Component
public class ProfileMapper {

    public ProfileResponse toResponse(User user) {
        return new ProfileResponse(
                user.getId(),
                user.getFullName(),
                user.getDateOfBirth(),
                user.getGender(),
                user.getHeightCm(),
                user.getWeightKg(),
                user.getDailySugarLimitG(),
                user.getPreferredLanguage(),
                user.getProfileImageKey(),
                user.getStatus(),
                user.getCreatedAt(),
                user.getUpdatedAt()
        );
    }

    public void update(User user, UpdateProfileRequest request) {
        user.setFullName(request.fullName().trim());
        user.setDateOfBirth(request.dateOfBirth());
        user.setGender(request.gender());
        user.setHeightCm(request.heightCm());
        user.setWeightKg(request.weightKg());
        if (request.dailySugarLimitG() != null) {
            user.setDailySugarLimitG(request.dailySugarLimitG());
        }
        user.setPreferredLanguage(request.preferredLanguage().trim());
    }
}
