package com.scholarship.finder.service;

import com.scholarship.finder.dto.AuthRequest;
import com.scholarship.finder.dto.PasswordResetResponse;
import com.scholarship.finder.model.PasswordResetToken;
import com.scholarship.finder.model.User;
import com.scholarship.finder.repository.PasswordResetTokenRepository;
import com.scholarship.finder.repository.UserRepository;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.Locale;
import java.util.Optional;
import java.util.regex.Pattern;

/**
 * Forgot-password flow.
 *
 * <p>A request creates a random, short-lived, single-use token. Only its
 * SHA-256 hash is stored. When SMTP is configured the reset link is emailed.
 * If email is unavailable, a loopback request may receive the link directly
 * so the feature remains demonstrable on a local machine.</p>
 */
@Service
public class PasswordResetService {
    private static final Pattern EMAIL_PATTERN =
            Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");
    private static final int MIN_PASSWORD_LENGTH = 8;
    private static final int MAX_PASSWORD_LENGTH = 128;
    private static final int TOKEN_BYTES = 32;
    private static final int REQUEST_COOLDOWN_SECONDS = 60;
    private static final String GENERIC_MESSAGE =
            "If an account exists for that email, a password reset link has been sent. "
            + "Check the inbox and spam folder.";

    private final UserRepository userRepository;
    private final PasswordResetTokenRepository resetTokenRepository;
    private final PasswordService passwordService;
    private final SessionService sessionService;
    private final EmailService emailService;
    private final SqlActivityLogger sqlActivityLogger;
    private final SecureRandom secureRandom = new SecureRandom();
    private final String frontendBaseUrl;
    private final int expiresMinutes;
    private final boolean devLinkEnabled;

    public PasswordResetService(UserRepository userRepository,
                                PasswordResetTokenRepository resetTokenRepository,
                                PasswordService passwordService,
                                SessionService sessionService,
                                EmailService emailService,
                                SqlActivityLogger sqlActivityLogger,
                                @Value("${app.password-reset.frontend-url:http://localhost:5500}")
                                String frontendBaseUrl,
                                @Value("${app.password-reset.minutes:30}") int expiresMinutes,
                                @Value("${app.password-reset.dev-link-enabled:true}") boolean devLinkEnabled) {
        this.userRepository = userRepository;
        this.resetTokenRepository = resetTokenRepository;
        this.passwordService = passwordService;
        this.sessionService = sessionService;
        this.emailService = emailService;
        this.sqlActivityLogger = sqlActivityLogger;
        this.frontendBaseUrl = trimTrailingSlash(frontendBaseUrl);
        this.expiresMinutes = Math.max(5, expiresMinutes);
        this.devLinkEnabled = devLinkEnabled;
    }

    @Transactional
    public PasswordResetResponse requestReset(AuthRequest request, HttpServletRequest httpRequest) {
        String email = requireEmail(request == null ? null : request.getEmail());
        LocalDateTime now = LocalDateTime.now();
        resetTokenRepository.deleteExpiredBefore(now.minusDays(1));

        Optional<User> userOpt = userRepository.findByEmail(email);
        if (userOpt.isEmpty()) {
            return new PasswordResetResponse(true, GENERIC_MESSAGE);
        }

        User user = userOpt.get();
        Optional<PasswordResetToken> latest =
                resetTokenRepository.findTopByUserIdOrderByCreatedAtDesc(user.getId());
        if (latest.isPresent()
                && latest.get().getCreatedAt() != null
                && latest.get().getCreatedAt().isAfter(now.minusSeconds(REQUEST_COOLDOWN_SECONDS))) {
            return new PasswordResetResponse(true,
                    "A reset link was requested recently. Check your inbox, or wait a minute before trying again.");
        }

        // Only the newest link should work.
        resetTokenRepository.deleteByUserId(user.getId());

        byte[] random = new byte[TOKEN_BYTES];
        secureRandom.nextBytes(random);
        String rawToken = Base64.getUrlEncoder().withoutPadding().encodeToString(random);

        PasswordResetToken resetToken = new PasswordResetToken();
        resetToken.setUserId(user.getId());
        resetToken.setTokenHash(SessionService.hashToken(rawToken));
        resetToken.setExpiresAt(now.plusMinutes(expiresMinutes));
        resetToken.setRequestIp(truncate(httpRequest == null ? null : httpRequest.getRemoteAddr(), 45));
        resetTokenRepository.save(resetToken);
        if (sqlActivityLogger != null) {
            sqlActivityLogger.log("INSERT", "password_reset_tokens", user.getId(), "POST /api/auth/password-reset/request",
                    "INSERT INTO password_reset_tokens (user_id, token_hash, expires_at) VALUES (?, '[REDACTED]', ?)", 1);
        }

        String resetUrl = frontendBaseUrl + "/reset-password.html?token="
                + URLEncoder.encode(rawToken, StandardCharsets.UTF_8);
        boolean emailSent = emailService.sendPasswordReset(
                user.getEmail(), user.getFullName(), resetUrl, expiresMinutes);

        if (!emailSent && devLinkEnabled && isLocalRequest(httpRequest)) {
            String message = emailService.isConfigured()
                    ? "The email could not be sent. Use this local one-time reset link instead."
                    : "Email delivery is not configured. Use this local one-time reset link.";
            return new PasswordResetResponse(true, message, false, resetUrl, maskEmail(user.getEmail()));
        }

        return new PasswordResetResponse(true, GENERIC_MESSAGE, emailSent, null, null);
    }

    @Transactional(readOnly = true)
    public PasswordResetResponse checkToken(String rawToken) {
        PasswordResetToken token = requireActiveToken(rawToken);
        User user = userRepository.findById(token.getUserId())
                .orElseThrow(() -> new AuthException(HttpStatus.BAD_REQUEST,
                        "This reset link is invalid or has expired. Request a new one."));
        return new PasswordResetResponse(true, "Reset link is valid.", false, null,
                maskEmail(user.getEmail()));
    }

    @Transactional
    public PasswordResetResponse confirmReset(AuthRequest request) {
        if (request == null) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "The reset request is missing.");
        }

        PasswordResetToken token = requireActiveToken(request.getResetToken());
        String newPassword = requireNewPassword(request.getNewPassword());
        User user = userRepository.findById(token.getUserId())
                .orElseThrow(() -> new AuthException(HttpStatus.BAD_REQUEST,
                        "This reset link is invalid or has expired. Request a new one."));

        if (user.getPasswordHash() != null
                && !user.getPasswordHash().isBlank()
                && passwordService.matches(newPassword, user.getPasswordHash())) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Choose a password different from your current password.");
        }

        user.setPasswordHash(passwordService.hash(newPassword));
        user.setProvider(user.getGoogleId() == null ? "LOCAL" : "BOTH");
        userRepository.save(user);

        resetTokenRepository.markAllUsedForUser(user.getId(), LocalDateTime.now());
        sessionService.revokeAllSessions(user.getId());
        if (sqlActivityLogger != null) {
            sqlActivityLogger.log("UPDATE", "users", user.getId(), "POST /api/auth/password-reset/confirm",
                    "UPDATE users SET password_hash = '[REDACTED]', provider = ? WHERE id = ?", 1);
        }

        return new PasswordResetResponse(true,
                "Password reset successfully. Sign in with your new password.");
    }

    private PasswordResetToken requireActiveToken(String rawToken) {
        if (rawToken == null || rawToken.isBlank()) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "This reset link is missing a token. Request a new link.");
        }

        String token = rawToken.trim();
        if (token.length() > 200) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "This reset link is invalid or has expired. Request a new one.");
        }

        PasswordResetToken resetToken = resetTokenRepository
                .findByTokenHash(SessionService.hashToken(token))
                .orElseThrow(() -> new AuthException(HttpStatus.BAD_REQUEST,
                        "This reset link is invalid or has expired. Request a new one."));

        if (resetToken.getUsedAt() != null
                || !resetToken.getExpiresAt().isAfter(LocalDateTime.now())) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "This reset link is invalid or has expired. Request a new one.");
        }
        return resetToken;
    }

    private String requireEmail(String rawEmail) {
        if (rawEmail == null || rawEmail.isBlank()) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "Email is required.");
        }

        String email = rawEmail.trim().toLowerCase(Locale.ROOT);
        if (email.length() > 100 || !EMAIL_PATTERN.matcher(email).matches()) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "Enter a valid email address.");
        }
        return email;
    }

    private String requireNewPassword(String password) {
        if (password == null || password.isBlank()) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "New password is required.");
        }
        if (password.length() < MIN_PASSWORD_LENGTH) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Password must be at least " + MIN_PASSWORD_LENGTH + " characters.");
        }
        if (password.length() > MAX_PASSWORD_LENGTH) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Password must be at most " + MAX_PASSWORD_LENGTH + " characters.");
        }
        return password;
    }

    private boolean isLocalRequest(HttpServletRequest request) {
        if (request == null) {
            return false;
        }
        return isLoopbackAddress(request.getRemoteAddr())
                && isLoopbackAddress(request.getServerName());
    }

    private boolean isLoopbackAddress(String value) {
        if (value == null) {
            return false;
        }
        String address = value.trim().toLowerCase(Locale.ROOT);
        return address.equals("127.0.0.1")
                || address.equals("::1")
                || address.equals("0:0:0:0:0:0:0:1")
                || address.equals("localhost")
                || address.equals("[::1]");
    }

    private String maskEmail(String email) {
        int at = email.indexOf('@');
        if (at <= 0) {
            return email;
        }
        String local = email.substring(0, at);
        String domain = email.substring(at);
        if (local.length() == 1) {
            return local.charAt(0) + "***" + domain;
        }
        return local.charAt(0) + "***" + local.charAt(local.length() - 1) + domain;
    }

    private String trimTrailingSlash(String value) {
        String base = value == null || value.isBlank() ? "http://localhost:5500" : value.trim();
        while (base.endsWith("/")) {
            base = base.substring(0, base.length() - 1);
        }
        return base;
    }

    private String truncate(String value, int maxLength) {
        if (value == null) {
            return null;
        }
        return value.length() <= maxLength ? value : value.substring(0, maxLength);
    }
}
