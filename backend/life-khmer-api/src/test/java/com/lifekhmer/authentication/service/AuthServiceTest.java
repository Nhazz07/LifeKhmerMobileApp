package com.lifekhmer.authentication.service;

import com.lifekhmer.accounts.entity.User;
import com.lifekhmer.accounts.repository.UserRepository;
import com.lifekhmer.authentication.dto.request.ForgotPasswordRequest;
import com.lifekhmer.authentication.dto.request.LoginRequest;
import com.lifekhmer.authentication.dto.request.ResetPasswordRequest;
import com.lifekhmer.authentication.dto.response.AuthMeResponse;
import com.lifekhmer.authentication.dto.response.LoginResponse;
import com.lifekhmer.authentication.entity.Account;
import com.lifekhmer.authentication.entity.PasswordResetToken;
import com.lifekhmer.authentication.entity.RefreshToken;
import com.lifekhmer.authentication.entity.eum.AuthProvider;
import com.lifekhmer.authentication.mapper.AuthMapper;
import com.lifekhmer.authentication.repository.AccountRepository;
import com.lifekhmer.authentication.repository.PasswordResetTokenRepository;
import com.lifekhmer.authentication.repository.RefreshTokenRepository;
import com.lifekhmer.authentication.security.JwtService;
import com.lifekhmer.authentication.service.impl.AuthServiceImpl;
import com.lifekhmer.common.exception.BadRequestException;
import com.lifekhmer.common.security.TokenHasher;
import com.lifekhmer.security.CurrentUserService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    @Mock
    private UserRepository userRepository;
    @Mock
    private AccountRepository accountRepository;
    @Mock
    private PasswordEncoder passwordEncoder;
    @Mock
    private JwtService jwtService;
    @Mock
    private RefreshTokenRepository refreshTokenRepository;
    @Mock
    private PasswordResetTokenRepository passwordResetTokenRepository;
    @Mock
    private PasswordResetMailSender passwordResetMailSender;
    @Mock
    private CurrentUserService currentUserService;

    private AuthServiceImpl authService;
    private User user;
    private Account account;

    @BeforeEach
    void setUp() {
        authService = new AuthServiceImpl(
                userRepository,
                accountRepository,
                new AuthMapper(),
                passwordEncoder,
                jwtService,
                refreshTokenRepository,
                passwordResetTokenRepository,
                passwordResetMailSender,
                currentUserService
        );
        user = new User();
        user.setId(UUID.randomUUID());
        user.setFullName("Chann Sok");
        user.setPreferredLanguage("km");

        account = new Account();
        account.setId(UUID.randomUUID());
        account.setUser(user);
        account.setProvider(AuthProvider.LOCAL);
        account.setProviderSubject("chann@example.com");
        account.setPasswordHash("old-hash");
    }

    @Test
    void loginStoresRefreshTokenAndReturnsTokens() {
        when(accountRepository.findByProviderAndProviderSubject(AuthProvider.LOCAL, "chann@example.com"))
                .thenReturn(Optional.of(account));
        when(passwordEncoder.matches("password123", "old-hash")).thenReturn(true);
        when(jwtService.generateAccessToken(user)).thenReturn("access-token");
        when(jwtService.generateRefreshToken(user)).thenReturn("refresh-token");
        when(jwtService.getAccessTokenExpiration()).thenReturn(900_000L);
        when(jwtService.getRefreshTokenExpiration()).thenReturn(2_592_000_000L);

        LoginResponse response = authService.login(new LoginRequest(" Chann@Example.com ", "password123"));

        assertThat(response.accessToken()).isEqualTo("access-token");
        assertThat(response.refreshToken()).isEqualTo("refresh-token");
        assertThat(response.email()).isEqualTo("chann@example.com");
        ArgumentCaptor<RefreshToken> captor = ArgumentCaptor.forClass(RefreshToken.class);
        verify(refreshTokenRepository).save(captor.capture());
        assertThat(captor.getValue().getTokenHash()).isEqualTo(TokenHasher.sha256Hex("refresh-token"));
    }

    @Test
    void loginRejectsInvalidPassword() {
        when(accountRepository.findByProviderAndProviderSubject(AuthProvider.LOCAL, "chann@example.com"))
                .thenReturn(Optional.of(account));
        when(passwordEncoder.matches("wrong-password", "old-hash")).thenReturn(false);

        assertThatThrownBy(() -> authService.login(new LoginRequest("chann@example.com", "wrong-password")))
                .isInstanceOf(com.lifekhmer.common.exception.UnauthorizedException.class);
        verify(refreshTokenRepository, never()).save(any());
    }

    @Test
    void meReturnsAuthenticatedProfile() {
        when(currentUserService.getCurrentUserId()).thenReturn(user.getId());
        when(userRepository.findById(user.getId())).thenReturn(Optional.of(user));
        when(accountRepository.findByUserIdAndProvider(user.getId(), AuthProvider.LOCAL))
                .thenReturn(Optional.of(account));

        AuthMeResponse response = authService.me();

        assertThat(response.userId()).isEqualTo(user.getId());
        assertThat(response.email()).isEqualTo("chann@example.com");
        assertThat(response.fullName()).isEqualTo("Chann Sok");
        assertThat(response.preferredLanguage()).isEqualTo("km");
    }

    @Test
    void forgotPasswordCreatesHashedTokenAndNotifiesSender() {
        PasswordResetToken existing = new PasswordResetToken();
        existing.setUser(user);
        existing.setTokenHash("existing-hash");
        existing.setExpiresAt(LocalDateTime.now().plusMinutes(10));
        when(accountRepository.findByProviderAndProviderSubject(AuthProvider.LOCAL, "chann@example.com"))
                .thenReturn(Optional.of(account));
        when(passwordResetTokenRepository.findByUserIdAndUsedAtIsNull(user.getId()))
                .thenReturn(List.of(existing));

        authService.forgotPassword(new ForgotPasswordRequest("chann@example.com"));

        assertThat(existing.getUsedAt()).isNotNull();
        verify(passwordResetTokenRepository).saveAll(List.of(existing));

        ArgumentCaptor<PasswordResetToken> tokenCaptor = ArgumentCaptor.forClass(PasswordResetToken.class);
        verify(passwordResetTokenRepository).save(tokenCaptor.capture());
        PasswordResetToken saved = tokenCaptor.getValue();
        assertThat(saved.getExpiresAt()).isAfter(LocalDateTime.now().plusMinutes(20));

        ArgumentCaptor<String> rawTokenCaptor = ArgumentCaptor.forClass(String.class);
        verify(passwordResetMailSender).sendPasswordReset(
                eq("chann@example.com"), rawTokenCaptor.capture(), any(LocalDateTime.class));
        assertThat(saved.getTokenHash()).isEqualTo(TokenHasher.sha256Hex(rawTokenCaptor.getValue()));
        assertThat(rawTokenCaptor.getValue()).hasSizeGreaterThan(20);
    }

    @Test
    void forgotPasswordDoesNotRevealUnknownEmail() {
        when(accountRepository.findByProviderAndProviderSubject(AuthProvider.LOCAL, "missing@example.com"))
                .thenReturn(Optional.empty());

        authService.forgotPassword(new ForgotPasswordRequest("missing@example.com"));

        verify(passwordResetTokenRepository, never()).save(any());
        verify(passwordResetMailSender, never()).sendPasswordReset(anyString(), anyString(), any());
    }

    @Test
    void resetPasswordUpdatesPasswordMarksTokenUsedAndRevokesRefreshTokens() {
        String rawToken = "raw-reset-token";
        PasswordResetToken token = new PasswordResetToken();
        token.setId(UUID.randomUUID());
        token.setUser(user);
        token.setTokenHash(TokenHasher.sha256Hex(rawToken));
        token.setExpiresAt(LocalDateTime.now().plusMinutes(10));

        RefreshToken refreshA = new RefreshToken();
        refreshA.setUser(user);
        refreshA.setTokenHash("a");
        refreshA.setExpiresAt(LocalDateTime.now().plusDays(1));
        RefreshToken refreshB = new RefreshToken();
        refreshB.setUser(user);
        refreshB.setTokenHash("b");
        refreshB.setExpiresAt(LocalDateTime.now().plusDays(1));

        when(passwordResetTokenRepository.findByTokenHash(TokenHasher.sha256Hex(rawToken)))
                .thenReturn(Optional.of(token));
        when(accountRepository.findByUserIdAndProvider(user.getId(), AuthProvider.LOCAL))
                .thenReturn(Optional.of(account));
        when(passwordEncoder.encode("new-password-123")).thenReturn("new-hash");
        when(refreshTokenRepository.findByUserIdAndRevokedAtIsNull(user.getId()))
                .thenReturn(List.of(refreshA, refreshB));

        authService.resetPassword(new ResetPasswordRequest(rawToken, "new-password-123"));

        assertThat(account.getPasswordHash()).isEqualTo("new-hash");
        assertThat(token.getUsedAt()).isNotNull();
        verify(accountRepository).save(account);
        verify(passwordResetTokenRepository).save(token);
        verify(refreshTokenRepository).saveAll(anyList());
        assertThat(refreshA.getRevokedAt()).isNotNull();
        assertThat(refreshB.getRevokedAt()).isNotNull();
    }

    @Test
    void resetPasswordRejectsUsedOrExpiredTokens() {
        String rawToken = "used-token";
        PasswordResetToken token = new PasswordResetToken();
        token.setUser(user);
        token.setTokenHash(TokenHasher.sha256Hex(rawToken));
        token.setExpiresAt(LocalDateTime.now().minusMinutes(1));
        when(passwordResetTokenRepository.findByTokenHash(TokenHasher.sha256Hex(rawToken)))
                .thenReturn(Optional.of(token));

        assertThatThrownBy(() -> authService.resetPassword(
                new ResetPasswordRequest(rawToken, "new-password-123")))
                .isInstanceOf(BadRequestException.class);
        verify(accountRepository, never()).save(any());
    }

    @Test
    void logoutAllRevokesEveryActiveRefreshTokenForCurrentUser() {
        UUID userId = UUID.randomUUID();
        RefreshToken first = new RefreshToken();
        first.setUser(user);
        first.setTokenHash("first");
        first.setExpiresAt(LocalDateTime.now().plusDays(1));
        RefreshToken second = new RefreshToken();
        second.setUser(user);
        second.setTokenHash("second");
        second.setExpiresAt(LocalDateTime.now().plusDays(1));

        when(currentUserService.getCurrentUserId()).thenReturn(userId);
        when(refreshTokenRepository.findByUserIdAndRevokedAtIsNull(userId))
                .thenReturn(List.of(first, second));

        authService.logoutAll();

        assertThat(first.getRevokedAt()).isNotNull();
        assertThat(second.getRevokedAt()).isNotNull();
        verify(refreshTokenRepository).saveAll(List.of(first, second));
    }
}
