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
import java.time.Instant;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Server-side session management with short-lived in-memory validation cache
 * to avoid repeated database round-trips across parallel frontend API calls.
 */
@Service
public class SessionService {
    private static final int TOKEN_BYTES = 32;
    private static final int MAX_ACTIVE_SESSIONS = 10;
    private static final long VALIDATION_CACHE_TTL_MS = 20_000L;

    private final UserSessionRepository sessionRepository;
    private final UserRepository userRepository;
    private final SecureRandom secureRandom = new SecureRandom();
    private final int sessionDays;
    private final Map<String, CachedSession> validationCache = new ConcurrentHashMap<>();

    private record CachedSession(Integer userId, LocalDateTime expiresAt, long cachedAtMs) {
        boolean isFresh(long nowMs) {
            return (nowMs - cachedAtMs) < VALIDATION_CACHE_TTL_MS
                    && expiresAt != null
                    && expiresAt.isAfter(LocalDateTime.now());
        }
    }

    public SessionService(UserSessionRepository sessionRepository,
                          UserRepository userRepository,
                          @Value("${app.session.days:7}") int sessionDays) {
        this.sessionRepository = sessionRepository;
        this.userRepository = userRepository;
        this.sessionDays = Math.max(1, sessionDays);
    }

    @Transactional
    public String createSession(User user, HttpServletRequest request) {
        List<UserSession> active = sessionRepository
                .findByUserIdAndRevokedAtIsNullOrderByCreatedAtDesc(user.getId());
        LocalDateTime now = LocalDateTime.now();
        for (int i = MAX_ACTIVE_SESSIONS - 1; i < active.size(); i++) {
            UserSession old = active.get(i);
            if (old.getRevokedAt() == null) {
                old.setRevokedAt(now);
                sessionRepository.save(old);
                validationCache.remove(old.getTokenHash());
            }
        }

        byte[] random = new byte[TOKEN_BYTES];
        secureRandom.nextBytes(random);
        String token = Base64.getUrlEncoder().withoutPadding().encodeToString(random);
        String tokenHash = hashToken(token);
        LocalDateTime expiresAt = now.plusDays(sessionDays);

        UserSession session = new UserSession();
        session.setUserId(user.getId());
        session.setTokenHash(tokenHash);
        session.setExpiresAt(expiresAt);
        session.setUserAgent(truncate(request.getHeader("User-Agent"), 255));
        session.setIpAddress(truncate(request.getRemoteAddr(), 45));
        sessionRepository.save(session);

        validationCache.put(tokenHash, new CachedSession(user.getId(), expiresAt, Instant.now().toEpochMilli()));
        return token;
    }

    @Transactional
    public Optional<User> validate(String token) {
        if (token == null || token.isBlank()) {
            return Optional.empty();
        }

        String tokenHash = hashToken(token);
        long nowMs = Instant.now().toEpochMilli();
        CachedSession cached = validationCache.get(tokenHash);
        if (cached != null && cached.isFresh(nowMs)) {
            return userRepository.findById(cached.userId());
        }

        Optional<UserSession> sessionOpt = sessionRepository.findByTokenHash(tokenHash);
        if (sessionOpt.isEmpty()) {
            validationCache.remove(tokenHash);
            return Optional.empty();
        }

        UserSession session = sessionOpt.get();
        LocalDateTime now = LocalDateTime.now();
        if (session.getRevokedAt() != null || !session.getExpiresAt().isAfter(now)) {
            validationCache.remove(tokenHash);
            if (session.getRevokedAt() == null) {
                session.setRevokedAt(now);
                sessionRepository.save(session);
            }
            return Optional.empty();
        }

        if (session.getLastUsedAt() == null
                || session.getLastUsedAt().isBefore(now.minusMinutes(10))) {
            session.setLastUsedAt(now);
            sessionRepository.save(session);
        }

        validationCache.put(tokenHash, new CachedSession(session.getUserId(), session.getExpiresAt(), nowMs));
        return userRepository.findById(session.getUserId());
    }

    @Transactional
    public void revoke(String token) {
        if (token == null || token.isBlank()) {
            return;
        }
        String tokenHash = hashToken(token);
        validationCache.remove(tokenHash);
        sessionRepository.findByTokenHash(tokenHash).ifPresent(session -> {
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
        String keepHash = (currentToken == null || currentToken.isBlank()) ? null : hashToken(currentToken);
        validationCache.entrySet().removeIf(entry ->
                userId.equals(entry.getValue().userId()) && !entry.getKey().equals(keepHash));

        if (keepHash == null) {
            revokeAllSessions(userId);
        } else {
            sessionRepository.revokeAllExcept(userId, keepHash, LocalDateTime.now());
        }
    }

    @Transactional
    public void revokeAllSessions(Integer userId) {
        if (userId == null) {
            return;
        }
        validationCache.entrySet().removeIf(entry -> userId.equals(entry.getValue().userId()));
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
