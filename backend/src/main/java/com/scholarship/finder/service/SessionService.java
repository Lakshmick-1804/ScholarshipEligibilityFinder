package com.scholarship.finder.service;

import com.scholarship.finder.model.User;
import com.scholarship.finder.model.UserSession;
import com.scholarship.finder.repository.UserRepository;
import com.scholarship.finder.repository.UserSessionRepository;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.HexFormat;
import java.util.List;
import java.util.Optional;

/**
 * Server-side session management.
 *
 * <p>The browser gets a random opaque token. The database stores only its
 * SHA-256 hash, so reading the database does not reveal usable tokens. Sessions
 * expire automatically, can be revoked on logout, and are invalidated when the
 * password changes.</p>
 */
@Service
public class SessionService {
    private static final int TOKEN_BYTES = 32;
    private static final int MAX_ACTIVE_SESSIONS = 10;

    private final UserSessionRepository sessionRepository;
    private final UserRepository userRepository;
    private final SecureRandom secureRandom = new SecureRandom();
    private final int sessionDays;

    public SessionService(UserSessionRepository sessionRepository,
                          UserRepository userRepository,
                          @Value("${app.session.days:7}") int sessionDays) {
        this.sessionRepository = sessionRepository;
        this.userRepository = userRepository;
        this.sessionDays = Math.max(1, sessionDays);
    }

    @Transactional
    public String createSession(User user, HttpServletRequest request) {
        // Keep the table small and limit the number of devices per account.
        List<UserSession> active = sessionRepository
                .findByUserIdAndRevokedAtIsNullOrderByCreatedAtDesc(user.getId());
        LocalDateTime now = LocalDateTime.now();
        for (int i = MAX_ACTIVE_SESSIONS - 1; i < active.size(); i++) {
            UserSession old = active.get(i);
            if (old.getRevokedAt() == null) {
                old.setRevokedAt(now);
                sessionRepository.save(old);
            }
        }

        byte[] random = new byte[TOKEN_BYTES];
        secureRandom.nextBytes(random);
        String token = Base64.getUrlEncoder().withoutPadding().encodeToString(random);

        UserSession session = new UserSession();
        session.setUserId(user.getId());
        session.setTokenHash(hashToken(token));
        session.setExpiresAt(now.plusDays(sessionDays));
        session.setUserAgent(truncate(request.getHeader("User-Agent"), 255));
        session.setIpAddress(truncate(request.getRemoteAddr(), 45));
        sessionRepository.save(session);

        return token;
    }

    @Transactional
    public Optional<User> validate(String token) {
        if (token == null || token.isBlank()) {
            return Optional.empty();
        }

        Optional<UserSession> sessionOpt = sessionRepository.findByTokenHash(hashToken(token));
        if (sessionOpt.isEmpty()) {
            return Optional.empty();
        }

        UserSession session = sessionOpt.get();
        LocalDateTime now = LocalDateTime.now();
        if (session.getRevokedAt() != null || !session.getExpiresAt().isAfter(now)) {
            if (session.getRevokedAt() == null) {
                session.setRevokedAt(now);
                sessionRepository.save(session);
            }
            return Optional.empty();
        }

        // Avoid a database write on every single request.
        if (session.getLastUsedAt() == null
                || session.getLastUsedAt().isBefore(now.minusMinutes(5))) {
            session.setLastUsedAt(now);
            sessionRepository.save(session);
        }

        return userRepository.findById(session.getUserId());
    }

    @Transactional
    public void revoke(String token) {
        if (token == null || token.isBlank()) {
            return;
        }
        sessionRepository.findByTokenHash(hashToken(token)).ifPresent(session -> {
            if (session.getRevokedAt() == null) {
                session.setRevokedAt(LocalDateTime.now());
                sessionRepository.save(session);
            }
        });
    }

    @Transactional
    public void revokeOtherSessions(Integer userId, String currentToken) {
        if (userId == null) {
            return;
        }
        if (currentToken == null || currentToken.isBlank()) {
            revokeAllSessions(userId);
        } else {
            sessionRepository.revokeAllExcept(userId, hashToken(currentToken), LocalDateTime.now());
        }
    }

    @Transactional
    public void revokeAllSessions(Integer userId) {
        if (userId == null) {
            return;
        }
        sessionRepository.revokeAllForUser(userId, LocalDateTime.now());
    }

    public String extractBearerToken(HttpServletRequest request) {
        if (request == null) {
            return null;
        }
        String header = request.getHeader("Authorization");
        if (header == null || !header.regionMatches(true, 0, "Bearer ", 0, 7)) {
            return null;
        }
        String token = header.substring(7).trim();
        return token.isEmpty() ? null : token;
    }

    public static String hashToken(String token) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(token.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (Exception ex) {
            throw new IllegalStateException("Session tokens cannot be hashed", ex);
        }
    }

    private String truncate(String value, int maxLength) {
        if (value == null) {
            return null;
        }
        return value.length() <= maxLength ? value : value.substring(0, maxLength);
    }
}
