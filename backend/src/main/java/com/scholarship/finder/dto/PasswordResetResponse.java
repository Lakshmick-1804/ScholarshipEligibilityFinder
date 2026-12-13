package com.scholarship.finder.dto;

/**
 * Response for the password-reset endpoints.
 *
 * <p>{@code resetUrl} is populated only for loopback requests when email is
 * unavailable and the local development fallback is enabled.</p>
 */
public class PasswordResetResponse {
    private boolean success;
    private String message;
    private boolean emailSent;
    private String resetUrl;
    private String email;

    public PasswordResetResponse() {
    }

    public PasswordResetResponse(boolean success, String message) {
        this.success = success;
        this.message = message;
    }

    public PasswordResetResponse(boolean success, String message, boolean emailSent,
                                 String resetUrl, String email) {
        this.success = success;
        this.message = message;
        this.emailSent = emailSent;
        this.resetUrl = resetUrl;
        this.email = email;
    }

    public boolean isSuccess() {
        return success;
    }

    public void setSuccess(boolean success) {
        this.success = success;
    }

    public String getMessage() {
        return message;
    }

    public void setMessage(String message) {
        this.message = message;
    }

    public boolean isEmailSent() {
        return emailSent;
    }

    public void setEmailSent(boolean emailSent) {
        this.emailSent = emailSent;
    }

    public String getResetUrl() {
        return resetUrl;
    }

    public void setResetUrl(String resetUrl) {
        this.resetUrl = resetUrl;
    }

    public String getEmail() {
        return email;
    }

    public void setEmail(String email) {
        this.email = email;
    }
}
