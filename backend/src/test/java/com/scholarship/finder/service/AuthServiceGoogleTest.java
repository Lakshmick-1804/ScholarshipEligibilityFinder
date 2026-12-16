package com.scholarship.finder.service;

import com.scholarship.finder.dto.AuthRequest;
import com.scholarship.finder.dto.AuthResponse;
import com.scholarship.finder.model.User;
import com.scholarship.finder.repository.UserRepository;
import jakarta.servlet.http.HttpServletRequest;
import org.junit.jupiter.api.Test;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class AuthServiceGoogleTest {

    @Test
    void linksExistingLocalAccountOnGoogleSignInWithoutCreatingDuplicate() throws Exception {
        UserRepository userRepo = mock(UserRepository.class);
        PasswordService passwordService = mock(PasswordService.class);
        SessionService sessionService = mock(SessionService.class);
        GoogleTokenVerifier verifier = mock(GoogleTokenVerifier.class);

        User existingLocal = new User();
        existingLocal.setId(42);
        existingLocal.setFullName("Existing Student");
        existingLocal.setEmail("student@example.com");
        existingLocal.setPasswordHash("pbkdf2-hash");
        existingLocal.setProvider("LOCAL");

        when(verifier.verify("valid-id-token")).thenReturn(
                new GoogleTokenVerifier.GoogleIdentity("google-sub-123", "student@example.com", "Existing Student", ""));
        when(userRepo.findByGoogleId("google-sub-123")).thenReturn(Optional.empty());
        when(userRepo.findByEmail("student@example.com")).thenReturn(Optional.of(existingLocal));
        when(userRepo.save(any(User.class))).thenAnswer(inv -> inv.getArgument(0));
        when(sessionService.createSession(any(User.class), any(HttpServletRequest.class)))
                .thenReturn("session-token-xyz");

        AuthService authService = new AuthService(userRepo, passwordService, sessionService, verifier);
        AuthRequest req = new AuthRequest();
        req.setGoogleToken("valid-id-token");

        AuthResponse res = authService.googleAuth(req, mock(HttpServletRequest.class));
        assertTrue(res.isSuccess());
        assertEquals("session-token-xyz", res.getToken());
        assertEquals(42, res.getUser().getId());
        assertEquals("BOTH", res.getUser().getProvider());
        assertTrue(res.getUser().isGoogleLinked());
        assertTrue(res.getUser().isHasPassword());
    }

    @Test
    void createsNewGoogleUserWhenEmailNotFound() throws Exception {
        UserRepository userRepo = mock(UserRepository.class);
        PasswordService passwordService = mock(PasswordService.class);
        SessionService sessionService = mock(SessionService.class);
        GoogleTokenVerifier verifier = mock(GoogleTokenVerifier.class);

        when(verifier.verify("new-user-token")).thenReturn(
                new GoogleTokenVerifier.GoogleIdentity("google-sub-999", "new@example.com", "New Student", ""));
        when(userRepo.findByGoogleId("google-sub-999")).thenReturn(Optional.empty());
        when(userRepo.findByEmail("new@example.com")).thenReturn(Optional.empty());
        when(userRepo.save(any(User.class))).thenAnswer(inv -> {
            User u = inv.getArgument(0);
            u.setId(77);
            return u;
        });
        when(sessionService.createSession(any(User.class), any(HttpServletRequest.class)))
                .thenReturn("new-session-token");

        AuthService authService = new AuthService(userRepo, passwordService, sessionService, verifier);
        AuthRequest req = new AuthRequest();
        req.setGoogleToken("new-user-token");

        AuthResponse res = authService.googleAuth(req, mock(HttpServletRequest.class));
        assertTrue(res.isSuccess());
        assertEquals(77, res.getUser().getId());
        assertEquals("GOOGLE", res.getUser().getProvider());
        assertTrue(res.getUser().isGoogleLinked());
        assertFalse(res.getUser().isHasPassword());
    }
}
