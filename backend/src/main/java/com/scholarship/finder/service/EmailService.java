package com.scholarship.finder.service;

import jakarta.mail.internet.MimeMessage;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.regex.Pattern;

/**
 * Sends transactional emails (password reset & deadline reminders) using
 * Resend HTTPS API, Brevo HTTPS API, or SMTP when configured.
 *
 * <p>The application starts cleanly even without email credentials; in that
 * case {@link #isConfigured()} is false.</p>
 */
@Service
public class EmailService {
    private static final Logger log = LoggerFactory.getLogger(EmailService.class);
    private static final String BREVO_ENDPOINT = "https://api.brevo.com/v3/smtp/email";
    private static final String RESEND_ENDPOINT = "https://api.resend.com/emails";
    private static final Pattern EMAIL_PATTERN =
            Pattern.compile("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$");
    private static final DateTimeFormatter DATE_FMT =
            DateTimeFormatter.ofPattern("d MMMM yyyy", Locale.ENGLISH);

    private final ObjectProvider<JavaMailSender> mailSenderProvider;
    private final String mailHost;
    private final String fromAddress;
    private final String brevoApiKey;
    private final String resendApiKey;
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    public EmailService(ObjectProvider<JavaMailSender> mailSenderProvider,
                        @Value("${spring.mail.host:}") String mailHost,
                        @Value("${app.password-reset.from:}") String fromAddress,
                        @Value("${spring.mail.username:}") String mailUsername,
                        @Value("${app.mail.brevo-api-key:}") String brevoApiKey,
                        @Value("${app.mail.resend-api-key:}") String resendApiKey) {
        this.mailSenderProvider = mailSenderProvider;
        this.mailHost = trim(mailHost);
        this.fromAddress = trim(fromAddress).isBlank() ? trim(mailUsername) : trim(fromAddress);
        this.brevoApiKey = trim(brevoApiKey);
        this.resendApiKey = trim(resendApiKey);
    }

    public boolean isConfigured() {
        return isResendConfigured() || isBrevoConfigured() || isSmtpConfigured();
    }

    public String getActiveProviderName() {
        if (isResendConfigured()) return "RESEND";
        if (isBrevoConfigured()) return "BREVO";
        if (isSmtpConfigured()) return "SMTP";
        return "NONE";
    }

    public static boolean isValidEmail(String email) {
        if (email == null) return false;
        String trimmed = email.trim();
        return !trimmed.isEmpty() && trimmed.length() <= 100 && EMAIL_PATTERN.matcher(trimmed).matches();
    }

    private boolean isResendConfigured() {
        return !resendApiKey.isBlank() && !fromAddress.isBlank();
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

        EmailSendResult result = deliverEmail(to, subject, body, null);
        return result.sent();
    }

    /**
     * Sends a responsive HTML + plain-text scholarship deadline reminder email.
     */
    public EmailSendResult sendDeadlineReminder(
            String to,
            String fullName,
            String scholarshipName,
            String providerName,
            LocalDate deadline,
            long daysRemaining,
            String detailsUrl,
            String preferencesUrl,
            String applyUrl) {

        if (!isValidEmail(to)) {
            return new EmailSendResult(false, getActiveProviderName(), "Missing or invalid recipient email.");
        }
        if (!isConfigured()) {
            return new EmailSendResult(false, "NONE",
                    "Email provider is not configured (set RESEND_API_KEY or BREVO_API_KEY or MAIL_HOST, plus MAIL_FROM).");
        }

        String dayLabel = daysRemaining == 1 ? "1 day" : daysRemaining + " days";
        String formattedDeadline = deadline.format(DATE_FMT);
        String subject = "Reminder: " + scholarshipName + " deadline in " + dayLabel;

        String textBody = buildReminderText(
                fullName, scholarshipName, providerName, formattedDeadline,
                dayLabel, detailsUrl, preferencesUrl, applyUrl);
        String htmlBody = buildReminderHtml(
                fullName, scholarshipName, providerName, formattedDeadline,
                dayLabel, detailsUrl, preferencesUrl, applyUrl);

        return deliverEmail(to.trim(), subject, textBody, htmlBody);
    }

    private EmailSendResult deliverEmail(String to, String subject, String textBody, String htmlBody) {
        if (isResendConfigured()) {
            return sendViaResend(to, subject, textBody, htmlBody);
        }
        if (isBrevoConfigured()) {
            return sendViaBrevo(to, subject, textBody, htmlBody);
        }

        JavaMailSender mailSender = mailSenderProvider.getIfAvailable();
        if (!isSmtpConfigured() || mailSender == null) {
            return new EmailSendResult(false, "NONE", "No email provider configured.");
        }

        try {
            if (htmlBody != null && !htmlBody.isBlank()) {
                MimeMessage mime = mailSender.createMimeMessage();
                MimeMessageHelper helper = new MimeMessageHelper(mime, true, StandardCharsets.UTF_8.name());
                helper.setFrom(fromAddress, "Scholarship Eligibility Finder");
                helper.setTo(to);
                helper.setSubject(subject);
                helper.setText(textBody, htmlBody);
                mailSender.send(mime);
            } else {
                SimpleMailMessage message = new SimpleMailMessage();
                message.setFrom(fromAddress);
                message.setTo(to);
                message.setSubject(subject);
                message.setText(textBody);
                mailSender.send(message);
            }
            return new EmailSendResult(true, "SMTP", null);
        } catch (MailException ex) {
            log.warn("SMTP email could not be sent: {}", ex.getMessage());
            return new EmailSendResult(false, "SMTP", truncate(ex.getMessage(), 450));
        } catch (Exception ex) {
            log.warn("Email build/send failed: {}", ex.getMessage());
            return new EmailSendResult(false, "SMTP", truncate(ex.getMessage(), 450));
        }
    }

    private EmailSendResult sendViaResend(String to, String subject, String textBody, String htmlBody) {
        StringBuilder json = new StringBuilder();
        json.append("{\"from\":").append(jsonString("Scholarship Eligibility Finder <" + fromAddress + ">"))
            .append(",\"to\":[").append(jsonString(to)).append("]")
            .append(",\"subject\":").append(jsonString(subject))
            .append(",\"text\":").append(jsonString(textBody));
        if (htmlBody != null && !htmlBody.isBlank()) {
            json.append(",\"html\":").append(jsonString(htmlBody));
        }
        json.append("}");

        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create(RESEND_ENDPOINT))
                .timeout(Duration.ofSeconds(12))
                .header("Accept", "application/json")
                .header("Content-Type", "application/json; charset=UTF-8")
                .header("Authorization", "Bearer " + resendApiKey)
                .POST(HttpRequest.BodyPublishers.ofString(json.toString(), StandardCharsets.UTF_8))
                .build();

        return executeHttpEmail("RESEND", request);
    }

    private EmailSendResult sendViaBrevo(String to, String subject, String textBody, String htmlBody) {
        StringBuilder json = new StringBuilder();
        json.append("{\"sender\":{\"name\":\"Scholarship Eligibility Finder\",\"email\":")
            .append(jsonString(fromAddress))
            .append("},\"to\":[{\"email\":")
            .append(jsonString(to))
            .append("}],\"subject\":")
            .append(jsonString(subject))
            .append(",\"textContent\":")
            .append(jsonString(textBody));
        if (htmlBody != null && !htmlBody.isBlank()) {
            json.append(",\"htmlContent\":").append(jsonString(htmlBody));
        }
        json.append("}");

        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create(BREVO_ENDPOINT))
                .timeout(Duration.ofSeconds(12))
                .header("accept", "application/json")
                .header("content-type", "application/json; charset=UTF-8")
                .header("api-key", brevoApiKey)
                .POST(HttpRequest.BodyPublishers.ofString(json.toString(), StandardCharsets.UTF_8))
                .build();

        return executeHttpEmail("BREVO", request);
    }

    private EmailSendResult executeHttpEmail(String provider, HttpRequest request) {
        try {
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
            if (response.statusCode() >= 200 && response.statusCode() < 300) {
                return new EmailSendResult(true, provider, null);
            }
            String err = "HTTP " + response.statusCode() + ": " + truncate(response.body(), 300);
            log.warn("{} email request failed: {}", provider, err);
            return new EmailSendResult(false, provider, truncate(err, 450));
        } catch (Exception ex) {
            if (ex instanceof InterruptedException) {
                Thread.currentThread().interrupt();
            }
            log.warn("{} email request could not be sent: {}", provider, ex.getMessage());
            return new EmailSendResult(false, provider, truncate(ex.getMessage(), 450));
        }
    }

    private String buildReminderText(
            String fullName,
            String scholarshipName,
            String providerName,
            String formattedDeadline,
            String dayLabel,
            String detailsUrl,
            String preferencesUrl,
            String applyUrl) {
        StringBuilder sb = new StringBuilder();
        sb.append("Hello ").append(displayName(fullName)).append(",\n\n");
        sb.append("This is a reminder that the application deadline for ")
          .append(scholarshipName).append(" is approaching.\n\n");
        if (providerName != null && !providerName.isBlank()) {
            sb.append("Provider: ").append(providerName).append("\n");
        }
        sb.append("Deadline: ").append(formattedDeadline).append("\n");
        sb.append("Time remaining: ").append(dayLabel).append("\n\n");
        sb.append("Make sure to complete and submit your application before the deadline.\n\n");
        sb.append("View scholarship details:\n").append(detailsUrl).append("\n\n");
        if (applyUrl != null && !applyUrl.isBlank()) {
            sb.append("Official application portal:\n").append(applyUrl).append("\n\n");
        }
        sb.append("Manage your reminder preferences:\n").append(preferencesUrl).append("\n\n");
        sb.append("Scholarship Eligibility Finder\n");
        return sb.toString();
    }

    private String buildReminderHtml(
            String fullName,
            String scholarshipName,
            String providerName,
            String formattedDeadline,
            String dayLabel,
            String detailsUrl,
            String preferencesUrl,
            String applyUrl) {

        String safeName = escHtml(displayName(fullName));
        String safeScholarship = escHtml(scholarshipName);
        String safeProvider = providerName != null && !providerName.isBlank()
                ? "<p style=\"margin:4px 0 0;color:#475569;font-size:14px;\">" + escHtml(providerName) + "</p>"
                : "";
        String urgencyBg = dayLabel.startsWith("1 ") ? "#fee2e2" : (dayLabel.startsWith("3 ") ? "#fef3c7" : "#dbeafe");
        String urgencyFg = dayLabel.startsWith("1 ") ? "#991b1b" : (dayLabel.startsWith("3 ") ? "#92400e" : "#1e40af");

        String applyBtn = (applyUrl != null && !applyUrl.isBlank())
                ? "<a href=\"" + escHtml(applyUrl) + "\" style=\"display:inline-block;margin:8px 8px 0 0;padding:11px 18px;background:#ffffff;color:#1d4ed8;border:1px solid #bfdbfe;border-radius:8px;text-decoration:none;font-weight:600;font-size:14px;\">Official Portal &#8599;</a>"
                : "";

        return """
                <!DOCTYPE html>
                <html lang="en">
                <head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0"></head>
                <body style="margin:0;padding:0;background:#f8fafc;font-family:system-ui,-apple-system,'Segoe UI',Roboto,Arial,sans-serif;color:#0f172a;">
                  <table role="presentation" width="100%%" cellspacing="0" cellpadding="0" style="padding:24px 12px;">
                    <tr>
                      <td align="center">
                        <table role="presentation" width="100%%" cellspacing="0" cellpadding="0" style="max-width:580px;background:#ffffff;border:1px solid #e2e8f0;border-radius:12px;overflow:hidden;">
                          <tr>
                            <td style="padding:20px 24px;background:#1d4ed8;color:#ffffff;">
                              <div style="font-size:13px;opacity:0.9;font-weight:600;">Scholarship Eligibility Finder</div>
                              <h1 style="margin:6px 0 0;font-size:20px;line-height:1.3;">Scholarship Deadline Approaching</h1>
                            </td>
                          </tr>
                          <tr>
                            <td style="padding:24px;">
                              <p style="margin:0 0 14px;font-size:15px;line-height:1.6;">Hello %s,</p>
                              <p style="margin:0 0 18px;font-size:15px;line-height:1.6;">
                                This is a reminder that the application deadline for your saved scholarship is approaching.
                              </p>
                              <div style="padding:16px;background:#f8fafc;border:1px solid #e2e8f0;border-radius:10px;margin-bottom:20px;">
                                <span style="display:inline-block;padding:4px 10px;border-radius:999px;background:%s;color:%s;font-size:12px;font-weight:700;margin-bottom:8px;">
                                  Time remaining: %s
                                </span>
                                <h2 style="margin:4px 0 0;font-size:17px;color:#0f172a;line-height:1.35;">%s</h2>
                                %s
                                <p style="margin:12px 0 0;font-size:14px;color:#334155;">
                                  <strong>Application Deadline:</strong> %s
                                </p>
                              </div>
                              <p style="margin:0 0 18px;font-size:14px;line-height:1.6;color:#334155;">
                                Make sure to review the required documents and submit your application before the deadline.
                              </p>
                              <div style="margin-bottom:8px;">
                                <a href="%s" style="display:inline-block;margin:8px 8px 0 0;padding:11px 20px;background:#2563eb;color:#ffffff;border-radius:8px;text-decoration:none;font-weight:600;font-size:14px;">View Scholarship Details</a>
                                %s
                              </div>
                            </td>
                          </tr>
                          <tr>
                            <td style="padding:16px 24px;background:#f8fafc;border-top:1px solid #e2e8f0;font-size:12px;color:#64748b;line-height:1.5;">
                              You received this email because deadline reminders are enabled on your Scholarship Eligibility Finder account.<br>
                              <a href="%s" style="color:#2563eb;text-decoration:underline;">Manage notification preferences</a>
                            </td>
                          </tr>
                        </table>
                      </td>
                    </tr>
                  </table>
                </body>
                </html>
                """.formatted(
                safeName,
                urgencyBg, urgencyFg, escHtml(dayLabel),
                safeScholarship,
                safeProvider,
                escHtml(formattedDeadline),
                escHtml(detailsUrl),
                applyBtn,
                escHtml(preferencesUrl)
        );
    }

    private String escHtml(String value) {
        if (value == null) return "";
        return value
                .replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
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

    private String truncate(String value, int max) {
        if (value == null) return null;
        return value.length() <= max ? value : value.substring(0, max);
    }

    public record EmailSendResult(boolean sent, String provider, String errorMessage) {
    }
}
