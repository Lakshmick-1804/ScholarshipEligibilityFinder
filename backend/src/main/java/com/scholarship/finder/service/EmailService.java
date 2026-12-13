package com.scholarship.finder.service;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

/**
 * Sends password-reset emails when SMTP or Brevo HTTPS API is configured.
 *
 * <p>The application deliberately starts without email credentials. In that case
 * {@link #isConfigured()} is false and the reset service can use its
 * localhost-only development fallback instead.</p>
 */
@Service
public class EmailService {
    private static final Logger log = LoggerFactory.getLogger(EmailService.class);
    private static final String BREVO_ENDPOINT = "https://api.brevo.com/v3/smtp/email";

    private final ObjectProvider<JavaMailSender> mailSenderProvider;
    private final String mailHost;
    private final String fromAddress;
    private final String brevoApiKey;
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    public EmailService(ObjectProvider<JavaMailSender> mailSenderProvider,
                        @Value("${spring.mail.host:}") String mailHost,
                        @Value("${app.password-reset.from:}") String fromAddress,
                        @Value("${spring.mail.username:}") String mailUsername,
                        @Value("${app.mail.brevo-api-key:}") String brevoApiKey) {
        this.mailSenderProvider = mailSenderProvider;
        this.mailHost = trim(mailHost);
        this.fromAddress = trim(fromAddress).isBlank() ? trim(mailUsername) : trim(fromAddress);
        this.brevoApiKey = trim(brevoApiKey);
    }

    public boolean isConfigured() {
        return isBrevoConfigured() || isSmtpConfigured();
    }

    private boolean isBrevoConfigured() {
        return !brevoApiKey.isBlank() && !fromAddress.isBlank();
    }

    private boolean isSmtpConfigured() {
        return !mailHost.isBlank()
                && !fromAddress.isBlank()
                && mailSenderProvider.getIfAvailable() != null;
    }

    /**
     * @return true only when the message was handed to the mail provider
     *         successfully. The caller decides whether a local fallback is
     *         appropriate.
     */
    public boolean sendPasswordReset(String to, String fullName, String resetUrl, int expiresMinutes) {
        String subject = "Reset your Scholarship Eligibility Finder password";
        String body = """
                Hello %s,

                We received a request to reset the password for your Scholarship Eligibility Finder account.

                Open this one-time link to choose a new password:
                %s

                The link expires in %d minutes and can be used only once.
                If you did not ask for this reset, you can ignore this email.

                Scholarship Eligibility Finder
                """.formatted(displayName(fullName), resetUrl, expiresMinutes);

        if (isBrevoConfigured()) {
            return sendViaBrevo(to, subject, body);
        }

        JavaMailSender mailSender = mailSenderProvider.getIfAvailable();
        if (!isSmtpConfigured() || mailSender == null) {
            return false;
        }

        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(fromAddress);
        message.setTo(to);
        message.setSubject(subject);
        message.setText(body);

        try {
            mailSender.send(message);
            return true;
        } catch (MailException ex) {
            // Never log the reset URL or token.
            log.warn("Password-reset email could not be sent: {}", ex.getMessage());
            return false;
        }
    }

    private boolean sendViaBrevo(String to, String subject, String body) {
        String payload = """
                {"sender":{"name":"Scholarship Eligibility Finder","email":%s},"to":[{"email":%s}],"subject":%s,"textContent":%s}
                """.formatted(jsonString(fromAddress), jsonString(to), jsonString(subject), jsonString(body));

        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create(BREVO_ENDPOINT))
                .timeout(Duration.ofSeconds(10))
                .header("accept", "application/json")
                .header("content-type", "application/json")
                .header("api-key", brevoApiKey)
                .POST(HttpRequest.BodyPublishers.ofString(payload))
                .build();

        try {
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() >= 200 && response.statusCode() < 300) {
                return true;
            }
            // Never log the reset URL or token.
            log.warn("Brevo email request failed with status {}", response.statusCode());
            return false;
        } catch (Exception ex) {
            if (ex instanceof InterruptedException) {
                Thread.currentThread().interrupt();
            }
            log.warn("Brevo email request could not be sent: {}", ex.getMessage());
            return false;
        }
    }

    private String jsonString(String value) {
        if (value == null) {
            return "null";
        }
        StringBuilder sb = new StringBuilder(value.length() + 2);
        sb.append('"');
        for (int i = 0; i < value.length(); i++) {
            char c = value.charAt(i);
            switch (c) {
                case '"' -> sb.append("\\\"");
                case '\\' -> sb.append("\\\\");
                case '\n' -> sb.append("\\n");
                case '\r' -> sb.append("\\r");
                case '\t' -> sb.append("\\t");
                default -> {
                    if (c < 0x20) {
                        sb.append(String.format("\\u%04x", (int) c));
                    } else {
                        sb.append(c);
                    }
                }
            }
        }
        sb.append('"');
        return sb.toString();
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
