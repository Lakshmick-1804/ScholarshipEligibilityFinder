/* =====================================================================
   Scholarship Eligibility Finder - forgot-password page
   File: frontend/forgot-password.js

   The backend creates a one-time reset token. When SMTP is configured it
   emails the link. On localhost, if email is unavailable, the link is shown
   here so the feature can be demonstrated without a mail account.
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const form = document.getElementById('forgot-form');
const emailInput = document.getElementById('forgot-email');
const submitBtn = document.getElementById('forgot-btn');
const errorElement = document.getElementById('forgot-error');
const successElement = document.getElementById('forgot-success');
const devLinkBox = document.getElementById('dev-link-box');
const devLinkMessage = document.getElementById('dev-link-message');
const devResetLink = document.getElementById('dev-reset-link');

function setError(message) {
    errorElement.textContent = message || '';
}

function setSuccess(message) {
    successElement.textContent = message || '';
}

function friendlyError(error) {
    if (error instanceof TypeError) {
        return 'Unable to reach the server. Make sure the backend is running and try again.';
    }
    return error?.message || 'Could not request a reset link. Please try again.';
}

async function api(path, options = {}) {
    const response = await fetch(`${API_BASE}${path}`, {
        ...options,
        headers: {
            'Content-Type': 'application/json',
            ...(options.headers || {})
        }
    });

    let data = null;
    try {
        data = await response.json();
    } catch {
        // A proxy or server error may not return JSON.
    }

    if (!response.ok || !data || data.success === false) {
        throw new Error((data && data.message)
            || `The server returned an error (${response.status}).`);
    }
    return data;
}

form.addEventListener('submit', async event => {
    event.preventDefault();
    setError('');
    setSuccess('');
    devLinkBox.hidden = true;

    const email = emailInput.value.trim();
    if (!email) {
        setError('Please enter your email address.');
        emailInput.focus();
        return;
    }
    if (!EMAIL_PATTERN.test(email)) {
        setError('Please enter a valid email address.');
        emailInput.focus();
        return;
    }

    submitBtn.disabled = true;
    submitBtn.textContent = 'Sending…';

    try {
        const data = await api('/auth/password-reset/request', {
            method: 'POST',
            body: JSON.stringify({ email })
        });

        setSuccess(data.message || 'If an account exists, a reset link has been sent.');

        if (data.resetUrl) {
            devResetLink.href = data.resetUrl;
            devLinkMessage.textContent = data.email
                ? `Local one-time link for ${data.email}. It expires after 30 minutes and can be used once.`
                : 'Use this local one-time link. It expires after 30 minutes and can be used once.';
            devLinkBox.hidden = false;
            devResetLink.focus();
        }
    } catch (error) {
        setError(friendlyError(error));
    } finally {
        submitBtn.disabled = false;
        submitBtn.textContent = 'Send reset link';
    }
});
