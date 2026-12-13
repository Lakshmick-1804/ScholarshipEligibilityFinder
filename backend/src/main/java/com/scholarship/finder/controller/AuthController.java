package com.scholarship.finder.controller;

import com.scholarship.finder.dto.AuthRequest;
import com.scholarship.finder.dto.AuthResponse;
import com.scholarship.finder.dto.PasswordResetResponse;
import com.scholarship.finder.model.User;
import com.scholarship.finder.service.AuthException;
import com.scholarship.finder.service.AuthService;
import com.scholarship.finder.service.PasswordResetService;
import com.scholarship.finder.service.SessionService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Optional;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final AuthService authService;
    private final PasswordResetService passwordResetService;
    private final SessionService sessionService;
    private final String googleClientId;

    public AuthController(AuthService authService,
                          PasswordResetService passwordResetService,
                          SessionService sessionService,
                          @Value("${google.client-id:}") String googleClientId) {
        this.authService = authService;
        this.passwordResetService = passwordResetService;
        this.sessionService = sessionService;
        this.googleClientId = googleClientId == null ? "" : googleClientId.trim();
    }

    /**
     * Public, non-secret configuration for the sign-in page. Keeping the Google
     * client ID in one place means localhost and production can use different
     * OAuth clients without editing HTML.
     */
    @GetMapping("/config")
    public Map<String, Object> config() {
        Map<String, Object> config = new LinkedHashMap<>();
        config.put("googleClientId", googleClientId);
        config.put("googleEnabled", !googleClientId.isBlank());
        config.put("passwordMinLength", 8);
        return config;
    }

    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@RequestBody AuthRequest request,
                                                 HttpServletRequest httpRequest) {
        return ResponseEntity.ok(authService.register(request, httpRequest));
    }

    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(@RequestBody AuthRequest request,
                                              HttpServletRequest httpRequest) {
        return ResponseEntity.ok(authService.login(request, httpRequest));
    }

    @PostMapping("/google")
    public ResponseEntity<AuthResponse> google(@RequestBody AuthRequest request,
                                               HttpServletRequest httpRequest) {
        return ResponseEntity.ok(authService.googleAuth(request, httpRequest));
    }

    @GetMapping("/me")
    public ResponseEntity<AuthResponse> me(HttpServletRequest httpRequest) {
        User user = requireUser(httpRequest);
        return ResponseEntity.ok(authService.currentUser(user));
    }

    @PostMapping("/logout")
    public ResponseEntity<AuthResponse> logout(HttpServletRequest httpRequest) {
        String token = sessionService.extractBearerToken(httpRequest);
        authService.logout(token);
        return ResponseEntity.ok(new AuthResponse(true, "Signed out successfully."));
    }

    @PostMapping("/password")
    public ResponseEntity<AuthResponse> changePassword(@RequestBody AuthRequest request,
                                                        HttpServletRequest httpRequest) {
        User user = requireUser(httpRequest);
        String token = sessionService.extractBearerToken(httpRequest);
        return ResponseEntity.ok(authService.changePassword(user, token, request));
    }

    @PostMapping("/password-reset/request")
    public ResponseEntity<PasswordResetResponse> requestPasswordReset(
            @RequestBody AuthRequest request,
            HttpServletRequest httpRequest) {
        return ResponseEntity.ok(passwordResetService.requestReset(request, httpRequest));
    }

    @GetMapping("/password-reset/check")
    public ResponseEntity<PasswordResetResponse> checkPasswordReset(
            @RequestParam("token") String token) {
        return ResponseEntity.ok(passwordResetService.checkToken(token));
    }

    @PostMapping("/password-reset/confirm")
    public ResponseEntity<PasswordResetResponse> confirmPasswordReset(
            @RequestBody AuthRequest request) {
        return ResponseEntity.ok(passwordResetService.confirmReset(request));
    }

    private User requireUser(HttpServletRequest httpRequest) {
        String token = sessionService.extractBearerToken(httpRequest);
        Optional<User> user = sessionService.validate(token);
        if (user.isEmpty()) {
            throw new AuthException(HttpStatus.UNAUTHORIZED,
                    "Your session has expired. Please sign in again.");
        }
        return user.get();
    }
}
