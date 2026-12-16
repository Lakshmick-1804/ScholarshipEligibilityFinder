package com.scholarship.finder.service;

import com.scholarship.finder.dto.AuthRequest;
import com.scholarship.finder.dto.AuthResponse;
import com.scholarship.finder.model.User;
import com.scholarship.finder.repository.UserRepository;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Locale;
import java.util.Optional;
import java.util.regex.Pattern;

@Service
public class AuthService {
    private static final Pattern EMAIL_PATTERN =
            Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");
    private static final int MIN_PASSWORD_LENGTH = 8;
    private static final int MAX_PASSWORD_LENGTH = 128;

    private final UserRepository userRepository;
    private final PasswordService passwordService;
    private final SessionService sessionService;
    private final GoogleTokenVerifier googleTokenVerifier;
    private final SqlActivityLogger sqlActivityLogger;

    public AuthService(UserRepository userRepository,
                       PasswordService passwordService,
                       SessionService sessionService,
                       GoogleTokenVerifier googleTokenVerifier) {
        this(userRepository, passwordService, sessionService, googleTokenVerifier, null);
    }

    @Autowired
    public AuthService(UserRepository userRepository,
                       PasswordService passwordService,
                       SessionService sessionService,
                       GoogleTokenVerifier googleTokenVerifier,
                       SqlActivityLogger sqlActivityLogger) {
        this.userRepository = userRepository;
        this.passwordService = passwordService;
        this.sessionService = sessionService;
        this.googleTokenVerifier = googleTokenVerifier;
        this.sqlActivityLogger = sqlActivityLogger;
    }

    private void logSql(String op, String table, Integer userId, String endpoint, String sql, int rows) {
        if (sqlActivityLogger != null) {
            sqlActivityLogger.log(op, table, userId, endpoint, sql, rows);
        }
    }

    @Transactional
    public AuthResponse register(AuthRequest request, HttpServletRequest httpRequest) {
        String fullName = requireFullName(request.getFullName());
        String email = requireEmail(request.getEmail());
        String password = requireNewPassword(request.getPassword());

        if (userRepository.existsByEmail(email)) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "An account already exists with this email. Sign in with your password or Google.");
        }

        User user = new User();
        user.setFullName(fullName);
        user.setEmail(email);
        user.setPasswordHash(passwordService.hash(password));
        user.setProvider("LOCAL");

        try {
            user = userRepository.save(user);
        } catch (DataIntegrityViolationException ex) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "An account already exists with this email. Sign in instead.");
        }

        String token = sessionService.createSession(user, httpRequest);
        logSql("INSERT", "users", user.getId(), "POST /api/auth/register",
                "INSERT INTO users (full_name, email, password_hash, provider) VALUES (?, ?, '[REDACTED]', 'LOCAL')", 1);
        logSql("INSERT", "user_sessions", user.getId(), "POST /api/auth/register",
                "INSERT INTO user_sessions (user_id, token_hash, expires_at) VALUES (?, '[REDACTED]', ?)", 1);
        return new AuthResponse(true, "Registration successful", token, toUserDto(user));
    }

    @Transactional
    public AuthResponse login(AuthRequest request, HttpServletRequest httpRequest) {
        String email = requireEmail(request.getEmail());
        String password = requireLoginPassword(request.getPassword());

        User user = userRepository.findByEmail(email).orElse(null);
        if (user == null) {
            throw new AuthException(HttpStatus.UNAUTHORIZED, "Invalid email or password.");
        }

        if (user.getPasswordHash() == null || user.getPasswordHash().isBlank()) {
            if (user.getGoogleId() != null && !user.getGoogleId().isBlank()) {
                throw new AuthException(HttpStatus.UNAUTHORIZED,
                        "This account uses Google Sign-In. Continue with Google, then set a password from Account settings.");
            }
            throw new AuthException(HttpStatus.UNAUTHORIZED,
                    "This account does not have a password yet. Use Google Sign-In or register again.");
        }

        if (!passwordService.matches(password, user.getPasswordHash())) {
            throw new AuthException(HttpStatus.UNAUTHORIZED, "Invalid email or password.");
        }

        // Existing SHA-256 hashes are upgraded transparently after a valid login.
        if (passwordService.needsUpgrade(user.getPasswordHash())) {
            user.setPasswordHash(passwordService.hash(password));
            userRepository.save(user);
        }

        String token = sessionService.createSession(user, httpRequest);
        logSql("SELECT", "users", user.getId(), "POST /api/auth/login",
                "SELECT id, full_name, email, provider, role FROM users WHERE email = ?", 1);
        logSql("INSERT", "user_sessions", user.getId(), "POST /api/auth/login",
                "INSERT INTO user_sessions (user_id, token_hash, expires_at) VALUES (?, '[REDACTED]', ?)", 1);
        return new AuthResponse(true, "Login successful", token, toUserDto(user));
    }

    @Transactional
    public AuthResponse googleAuth(AuthRequest request, HttpServletRequest httpRequest) {
        GoogleTokenVerifier.GoogleIdentity identity;
        try {
            identity = googleTokenVerifier.verify(request.getGoogleToken());
        } catch (GoogleTokenVerifier.GoogleTokenException ex) {
            throw new AuthException(HttpStatus.UNAUTHORIZED, ex.getMessage());
        }

        String email = identity.email().trim().toLowerCase(Locale.ROOT);
        Optional<User> byGoogleId = userRepository.findByGoogleId(identity.subject());
        Optional<User> byEmail = userRepository.findByEmail(email);

        if (byGoogleId.isPresent() && byEmail.isPresent()
                && !byGoogleId.get().getId().equals(byEmail.get().getId())) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "This Google account and email address belong to different accounts. Contact support.");
        }

        User user;
        if (byGoogleId.isPresent()) {
            user = byGoogleId.get();

            // Google addresses can change. Keep the local account usable by the
            // new verified address, but never merge it into a different account.
            if (!email.equalsIgnoreCase(user.getEmail())) {
                if (userRepository.existsByEmail(email)) {
                    throw new AuthException(HttpStatus.CONFLICT,
                            "The verified Google email is already used by another account.");
                }
                user.setEmail(email);
            }

            user.setProvider(user.getPasswordHash() == null ? "GOOGLE" : "BOTH");
        } else if (byEmail.isPresent()) {
            user = byEmail.get();

            if (user.getGoogleId() != null && !user.getGoogleId().equals(identity.subject())) {
                throw new AuthException(HttpStatus.CONFLICT,
                        "This email address is already linked to a different Google account.");
            }

            // Safe linking: Google has verified that the user owns this email.
            user.setGoogleId(identity.subject());
            user.setProvider(user.getPasswordHash() == null ? "GOOGLE" : "BOTH");
        } else {
            user = new User();
            user.setFullName(defaultName(identity.name(), email));
            user.setEmail(email);
            user.setProvider("GOOGLE");
            user.setGoogleId(identity.subject());
            user.setPasswordHash(null);
        }

        try {
            user = userRepository.save(user);
        } catch (DataIntegrityViolationException ex) {
            throw new AuthException(HttpStatus.CONFLICT,
                    "This Google account could not be linked because the email or Google identity is already in use.");
        }

        String token = sessionService.createSession(user, httpRequest);
        logSql("SELECT", "users", user.getId(), "POST /api/auth/google",
                "SELECT id, full_name, email, provider, google_id FROM users WHERE google_id = ? OR email = ?", 1);
        logSql("INSERT", "user_sessions", user.getId(), "POST /api/auth/google",
                "INSERT INTO user_sessions (user_id, token_hash, expires_at) VALUES (?, '[REDACTED]', ?)", 1);
        return new AuthResponse(true, "Google sign-in successful", token, toUserDto(user));
    }

    @Transactional
    public AuthResponse changePassword(User user, String currentToken, AuthRequest request) {
        String newPassword = requireNewPassword(request.getNewPassword());

        if (user.getPasswordHash() != null && !user.getPasswordHash().isBlank()) {
            String currentPassword = request.getCurrentPassword();
            if (currentPassword == null || currentPassword.isBlank()) {
                throw new AuthException(HttpStatus.BAD_REQUEST, "Enter your current password.");
            }
            if (!passwordService.matches(currentPassword, user.getPasswordHash())) {
                throw new AuthException(HttpStatus.BAD_REQUEST, "Current password is incorrect.");
            }
        }

        user.setPasswordHash(passwordService.hash(newPassword));
        user.setProvider(user.getGoogleId() == null ? "LOCAL" : "BOTH");
        userRepository.save(user);

        // A password change signs out every other device, but keeps this one.
        sessionService.revokeOtherSessions(user.getId(), currentToken);
        logSql("UPDATE", "users", user.getId(), "POST /api/auth/password",
                "UPDATE users SET password_hash = '[REDACTED]', provider = ? WHERE id = ?", 1);
        logSql("UPDATE", "user_sessions", user.getId(), "POST /api/auth/password",
                "UPDATE user_sessions SET revoked_at = NOW() WHERE user_id = ? AND token_hash <> '[REDACTED]'", 1);

        return new AuthResponse(true,
                user.getGoogleId() == null
                        ? "Password updated successfully."
                        : "Password set successfully. You can now sign in with email and password.",
                null,
                toUserDto(user));
    }

    public AuthResponse currentUser(User user) {
        logSql("SELECT", "users", user.getId(), "GET /api/auth/me",
                "SELECT id, full_name, email, provider, role FROM users WHERE id = ?", 1);
        return new AuthResponse(true, "Session valid", null, toUserDto(user));
    }

    public void logout(String token) {
        sessionService.revoke(token);
        logSql("UPDATE", "user_sessions", null, "POST /api/auth/logout",
                "UPDATE user_sessions SET revoked_at = NOW() WHERE token_hash = '[REDACTED]'", 1);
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

    private String requireFullName(String rawName) {
        if (rawName == null || rawName.isBlank()) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "Full name is required.");
        }

        String name = rawName.trim().replaceAll("\\s+", " ");
        if (name.length() < 2 || name.length() > 100) {
            throw new AuthException(HttpStatus.BAD_REQUEST,
                    "Full name must be between 2 and 100 characters.");
        }
        return name;
    }

    private String requireNewPassword(String password) {
        if (password == null || password.isBlank()) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "Password is required.");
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

    private String requireLoginPassword(String password) {
        if (password == null || password.isBlank()) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "Password is required.");
        }
        if (password.length() > MAX_PASSWORD_LENGTH) {
            throw new AuthException(HttpStatus.BAD_REQUEST, "Invalid email or password.");
        }
        return password;
    }

    private String defaultName(String googleName, String email) {
        if (googleName != null && !googleName.isBlank()) {
            String name = googleName.trim().replaceAll("\\s+", " ");
            return name.length() > 100 ? name.substring(0, 100) : name;
        }
        int at = email.indexOf('@');
        String localPart = at > 0 ? email.substring(0, at) : email;
        return localPart.length() > 100 ? localPart.substring(0, 100) : localPart;
    }

    private AuthResponse.UserDto toUserDto(User user) {
        AuthResponse.UserDto dto = new AuthResponse.UserDto();
        dto.setId(user.getId());
        dto.setFullName(user.getFullName());
        dto.setEmail(user.getEmail());
        dto.setProvider(user.getProvider());
        dto.setRole(user.getRole() == null ? "STUDENT" : user.getRole());
        dto.setHasPassword(user.getPasswordHash() != null && !user.getPasswordHash().isBlank());
        dto.setGoogleLinked(user.getGoogleId() != null && !user.getGoogleId().isBlank());
        return dto;
    }
}
