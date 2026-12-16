package com.scholarship.finder.service;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.mail.javamail.JavaMailSender;

import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.mock;

class EmailServiceTest {

    @SuppressWarnings("unchecked")
    private ObjectProvider<JavaMailSender> emptyProvider() {
        return mock(ObjectProvider.class);
    }

    @Test
    void detectsValidAndInvalidEmails() {
        assertTrue(EmailService.isValidEmail("student@example.com"));
        assertTrue(EmailService.isValidEmail("  user.name+1@college.edu.in  "));
        assertFalse(EmailService.isValidEmail(null));
        assertFalse(EmailService.isValidEmail(""));
        assertFalse(EmailService.isValidEmail("not-an-email"));
        assertFalse(EmailService.isValidEmail("missing@domain"));
    }

    @Test
    void returnsClearResultWhenUnconfiguredOrInvalidRecipient() {
        EmailService service = new EmailService(emptyProvider(), "", "", "", "", "");
        assertFalse(service.isConfigured());
        assertEquals("NONE", service.getActiveProviderName());

        EmailService.EmailSendResult badEmail = service.sendDeadlineReminder(
                "invalid", "Lakshmi", "Test Scholarship", "Provider",
                LocalDate.of(2026, 12, 20), 7,
                "https://example.com/browse.html?id=1",
                "https://example.com/deadlines.html#notifications",
                null
        );
        assertFalse(badEmail.sent());
        assertTrue(badEmail.errorMessage().contains("invalid"));

        EmailService.EmailSendResult unconfigured = service.sendDeadlineReminder(
                "student@example.com", "Lakshmi", "Test Scholarship", "Provider",
                LocalDate.of(2026, 12, 20), 7,
                "https://example.com/browse.html?id=1",
                "https://example.com/deadlines.html#notifications",
                null
        );
        assertFalse(unconfigured.sent());
        assertEquals("NONE", unconfigured.provider());
    }

    @Test
    void prefersResendOverBrevoWhenBothKeysExist() {
        EmailService service = new EmailService(
                emptyProvider(), "", "noreply@example.com", "", "brevo-key", "resend-key");
        assertTrue(service.isConfigured());
        assertEquals("RESEND", service.getActiveProviderName());
    }
}
