package com.scholarship.finder.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

/**
 * Sends password-reset emails when SMTP is configured.
 *
 * <p>The application deliberately starts without SMTP. In that case
 * {@link #isConfigured()} is false and the reset service can use its
 * localhost-only development fallback instead.</p>
 */
@Service
public class EmailService {
    private static final Logger log = LoggerFactory.getLogger(EmailService.class);

    private final ObjectProvider<JavaMailSender> mailSenderProvider;
    private final String mailHost;
    private final String fromAddress;

    public EmailService(ObjectProvider<JavaMailSender> mailSenderProvider,
                        @Value("${spring.mail.host:}") String mailHost,
                        @Value("${app.password-reset.from:}") String fromAddress,
                        @Value("${spring.mail.username:}") String mailUsername) {
        this.mailSenderProvider = mailSenderProvider;
        this.mailHost = trim(mailHost);
        this.fromAddress = trim(fromAddress).isBlank() ? trim(mailUsername) : trim(fromAddress);
    }

    public boolean isConfigured() {
        return !mailHost.isBlank()
                && !fromAddress.isBlank()
                && mailSenderProvider.getIfAvailable() != null;
    }

    /**
     * @return true only when the message was handed to the mail server
     *         successfully. The caller decides whether a local fallback is
     *         appropriate.
     */
    public boolean sendPasswordReset(String to, String fullName, String resetUrl, int expiresMinutes) {
        JavaMailSender mailSender = mailSenderProvider.getIfAvailable();
        if (!isConfigured() || mailSender == null) {
            return false;
        }

        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(fromAddress);
        message.setTo(to);
        message.setSubject("Reset your Scholarship Eligibility Finder password");
        message.setText("""
                Hello %s,

                We received a request to reset the password for your Scholarship Eligibility Finder account.

                Open this one-time link to choose a new password:
                %s

                The link expires in %d minutes and can be used only once.
                If you did not ask for this reset, you can ignore this email.

                Scholarship Eligibility Finder
                """.formatted(displayName(fullName), resetUrl, expiresMinutes));

        try {
            mailSender.send(message);
            return true;
        } catch (MailException ex) {
            // Never log the reset URL or token.
            log.warn("Password-reset email could not be sent: {}", ex.getMessage());
            return false;
        }
    }

    private String displayName(String fullName) {
        if (fullName == null || fullName.isBlank()) {
            return "there";
        }
        return fullName.trim();
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
