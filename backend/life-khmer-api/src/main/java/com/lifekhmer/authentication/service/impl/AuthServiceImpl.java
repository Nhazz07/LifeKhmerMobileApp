package com.lifekhmer.authentication.service.impl;

import com.lifekhmer.accounts.entity.User;
import com.lifekhmer.accounts.repository.UserRepository;
import com.lifekhmer.authentication.dto.request.ForgotPasswordRequest;
import com.lifekhmer.authentication.dto.request.LoginRequest;
import com.lifekhmer.authentication.dto.request.RefreshTokenRequest;
import com.lifekhmer.authentication.dto.request.RegisterRequest;
import com.lifekhmer.authentication.dto.request.ResetPasswordRequest;
import com.lifekhmer.authentication.dto.response.AuthMeResponse;
import com.lifekhmer.authentication.dto.response.LoginResponse;
import com.lifekhmer.authentication.dto.response.RegisterResponse;
import com.lifekhmer.authentication.entity.Account;
import com.lifekhmer.authentication.entity.PasswordResetToken;
import com.lifekhmer.authentication.entity.RefreshToken;
import com.lifekhmer.authentication.entity.eum.AuthProvider;
import com.lifekhmer.authentication.mapper.AuthMapper;
import com.lifekhmer.authentication.repository.AccountRepository;
import com.lifekhmer.authentication.repository.PasswordResetTokenRepository;
import com.lifekhmer.authentication.repository.RefreshTokenRepository;
import com.lifekhmer.authentication.security.JwtService;
import com.lifekhmer.authentication.service.AuthService;
import com.lifekhmer.authentication.service.PasswordResetMailSender;
import com.lifekhmer.common.exception.BadRequestException;
import com.lifekhmer.common.exception.DuplicateResourceException;
import com.lifekhmer.common.exception.ResourceNotFoundException;
import com.lifekhmer.common.exception.UnauthorizedException;
import com.lifekhmer.common.security.TokenHasher;
import com.lifekhmer.security.CurrentUserService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class AuthServiceImpl implements AuthService {

    private final UserRepository userRepository;
    private final AccountRepository accountRepository;
    private final AuthMapper authMapper;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final RefreshTokenRepository refreshTokenRepository;
    private final PasswordResetTokenRepository passwordResetTokenRepository;
    private final PasswordResetMailSender passwordResetMailSender;
    private final CurrentUserService currentUserService;

    private final SecureRandom secureRandom = new SecureRandom();

    @Value("${app.password-reset.expiration-minutes:30}")
    private long resetTokenExpirationMinutes = 30;

    @Override
    @Transactional
    public RegisterResponse register(RegisterRequest request) {
        String email = normalizeEmail(request.email());

        if (accountRepository.existsByProviderAndProviderSubject(AuthProvider.LOCAL, email)) {
            throw new DuplicateResourceException("An account with this email already exists");
        }

        User user = authMapper.toUserEntity(request);
        user = userRepository.save(user);

        Account account = new Account();
        account.setUser(user);
        account.setProvider(AuthProvider.LOCAL);
        account.setProviderSubject(email);
        account.setPasswordHash(passwordEncoder.encode(request.password()));
        account = accountRepository.save(account);

        return authMapper.toRegisterResponse(user, account);
    }

    @Override
    @Transactional
    public LoginResponse login(LoginRequest request) {
        String email = normalizeEmail(request.email());

        Account account = accountRepository.findByProviderAndProviderSubject(AuthProvider.LOCAL, email)
                .orElseThrow(() -> new UnauthorizedException("Invalid email or password"));

        if (account.getPasswordHash() == null
                || !passwordEncoder.matches(request.password(), account.getPasswordHash())) {
            throw new UnauthorizedException("Invalid email or password");
        }

        User user = account.getUser();
        String accessToken = jwtService.generateAccessToken(user);
        String refreshToken = issueRefreshToken(user);

        return authMapper.toLoginResponse(
                user,
                account,
                accessToken,
                refreshToken,
                jwtService.getAccessTokenExpiration()
        );
    }

    @Override
    @Transactional
    public LoginResponse refresh(RefreshTokenRequest request) {
        if (!jwtService.isTokenValid(request.refreshToken(), "refresh")) {
            throw new UnauthorizedException("Invalid or expired refresh token");
        }

        String tokenHash = TokenHasher.sha256Hex(request.refreshToken());
        RefreshToken existing = refreshTokenRepository.findByTokenHash(tokenHash)
                .orElseThrow(() -> new UnauthorizedException("Invalid or expired refresh token"));

        if (!existing.isActive()) {
            throw new UnauthorizedException("Refresh token has been revoked or expired");
        }

        existing.setRevokedAt(LocalDateTime.now());
        String rawReplacement = issueRefreshToken(existing.getUser());
        RefreshToken replacement = refreshTokenRepository.findByTokenHash(TokenHasher.sha256Hex(rawReplacement))
                .orElseThrow(() -> new IllegalStateException("Replacement refresh token was not stored"));
        existing.setReplacedByTokenId(replacement.getId());
        refreshTokenRepository.save(existing);

        User user = existing.getUser();
        Account account = accountRepository.findByUserIdAndProvider(user.getId(), AuthProvider.LOCAL)
                .orElseThrow(() -> new BadRequestException("No local account is linked"));

        return authMapper.toLoginResponse(
                user,
                account,
                jwtService.generateAccessToken(user),
                rawReplacement,
                jwtService.getAccessTokenExpiration()
        );
    }

    @Override
    @Transactional
    public void logout(String rawToken) {
        refreshTokenRepository.findByTokenHash(TokenHasher.sha256Hex(rawToken))
                .ifPresent(token -> {
                    if (token.getRevokedAt() == null) {
                        token.setRevokedAt(LocalDateTime.now());
                        refreshTokenRepository.save(token);
                    }
                });
    }

    @Override
    @Transactional
    public void logoutAll() {
        revokeAllRefreshTokens(currentUserService.getCurrentUserId());
    }

    @Override
    @Transactional(readOnly = true)
    public AuthMeResponse me() {
        UUID userId = currentUserService.getCurrentUserId();
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User profile not found"));
        Account account = accountRepository.findByUserIdAndProvider(userId, AuthProvider.LOCAL)
                .orElseThrow(() -> new ResourceNotFoundException("Account not found"));

        return new AuthMeResponse(
                user.getId(),
                account.getId(),
                user.getFullName(),
                account.getProviderSubject(),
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

    @Override
    @Transactional
    public void forgotPassword(ForgotPasswordRequest request) {
        String email = normalizeEmail(request.email());
        Account account = accountRepository
                .findByProviderAndProviderSubject(AuthProvider.LOCAL, email)
                .orElse(null);
        if (account == null) {
            return;
        }

        LocalDateTime now = LocalDateTime.now();
        List<PasswordResetToken> existingTokens =
                passwordResetTokenRepository.findByUserIdAndUsedAtIsNull(account.getUser().getId());
        existingTokens.forEach(token -> token.setUsedAt(now));
        if (!existingTokens.isEmpty()) {
            passwordResetTokenRepository.saveAll(existingTokens);
        }

        String rawToken = generateResetToken();
        PasswordResetToken token = new PasswordResetToken();
        token.setUser(account.getUser());
        token.setTokenHash(TokenHasher.sha256Hex(rawToken));
        token.setExpiresAt(now.plusMinutes(resetTokenExpirationMinutes));
        passwordResetTokenRepository.save(token);

        try {
            passwordResetMailSender.sendPasswordReset(email, rawToken, token.getExpiresAt());
        } catch (RuntimeException exception) {
            log.warn("Password reset notification could not be delivered for {}: {}",
                    email, exception.getMessage());
        }
    }

    @Override
    @Transactional
    public void resetPassword(ResetPasswordRequest request) {
        PasswordResetToken token = passwordResetTokenRepository
                .findByTokenHash(TokenHasher.sha256Hex(request.token()))
                .orElseThrow(() -> new BadRequestException("Invalid or expired password reset token"));

        if (!token.isActive()) {
            throw new BadRequestException("Invalid or expired password reset token");
        }

        User user = token.getUser();
        Account account = accountRepository.findByUserIdAndProvider(user.getId(), AuthProvider.LOCAL)
                .orElseThrow(() -> new BadRequestException("No local account is linked to this reset token"));

        account.setPasswordHash(passwordEncoder.encode(request.newPassword()));
        accountRepository.save(account);

        token.setUsedAt(LocalDateTime.now());
        passwordResetTokenRepository.save(token);

        revokeAllRefreshTokens(user.getId());
    }

    private String issueRefreshToken(User user) {
        String rawToken = jwtService.generateRefreshToken(user);
        RefreshToken stored = new RefreshToken();
        stored.setUser(user);
        stored.setTokenHash(TokenHasher.sha256Hex(rawToken));
        stored.setExpiresAt(LocalDateTime.now()
                .plusSeconds(jwtService.getRefreshTokenExpiration() / 1000));
        refreshTokenRepository.save(stored);
        return rawToken;
    }

    private void revokeAllRefreshTokens(UUID userId) {
        List<RefreshToken> activeTokens =
                refreshTokenRepository.findByUserIdAndRevokedAtIsNull(userId);
        if (activeTokens.isEmpty()) {
            return;
        }
        LocalDateTime now = LocalDateTime.now();
        activeTokens.forEach(token -> token.setRevokedAt(now));
        refreshTokenRepository.saveAll(activeTokens);
    }

    private String generateResetToken() {
        byte[] bytes = new byte[32];
        secureRandom.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    private String normalizeEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }
}
