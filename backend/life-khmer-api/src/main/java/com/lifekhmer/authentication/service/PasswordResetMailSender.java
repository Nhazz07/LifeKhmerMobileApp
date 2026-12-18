package com.lifekhmer.authentication.service;

import java.time.LocalDateTime;

public interface PasswordResetMailSender {

    void sendPasswordReset(String email, String resetToken, LocalDateTime expiresAt);
}
