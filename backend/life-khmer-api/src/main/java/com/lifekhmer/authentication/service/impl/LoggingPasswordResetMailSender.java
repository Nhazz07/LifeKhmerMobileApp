package com.lifekhmer.authentication.service.impl;

import com.lifekhmer.authentication.service.PasswordResetMailSender;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

/**
 * Development sender that never talks to an external provider. The token is only
 * written to logs when app.password-reset.log-token is explicitly enabled.
 */
@Service
public class LoggingPasswordResetMailSender implements PasswordResetMailSender {
    private static final Logger log = LoggerFactory.getLogger(LoggingPasswordResetMailSender.class);

    @Value("${app.password-reset.log-token:false}")
    private boolean logToken;

    @Override
    public void sendPasswordReset(String email, String resetToken, LocalDateTime expiresAt) {
        if (logToken) {
            log.info("Password reset requested for {} (expires at {}): token={}",
                    email, expiresAt, resetToken);
        } else {
            log.info("Password reset requested for {} (expires at {}). "
                    + "Configure a mail sender or enable PASSWORD_RESET_LOG_TOKEN for local development.",
                    email, expiresAt);
        }
    }
}
