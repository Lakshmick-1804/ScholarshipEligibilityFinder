/* =====================================================================
   Scholarship Eligibility Finder - reset-password page
   File: frontend/reset-password.js

   The token comes from the one-time link. The backend validates it before
   this page shows the form, and marks it used after a successful reset.
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const token = new URLSearchParams(window.location.search).get('token');

const subtitle = document.getElementById('reset-subtitle');
const form = document.getElementById('reset-form');
const emailElement = document.getElementById('reset-email');
const passwordInput = document.getElementById('reset-password');
const confirmInput = document.getElementById('reset-confirm');
const submitBtn = document.getElementById('reset-btn');
const errorElement = document.getElementById('reset-error');
const successElement = document.getElementById('reset-success');
const invalidBox = document.getElementById('reset-invalid');
const invalidMessage = document.getElementById('reset-invalid-message');
const doneBox = document.getElementById('reset-done');
const doneMessage = document.getElementById('reset-done-message');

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
    return error?.message || 'Could not reset the password. Please try again.';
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

function showInvalid(message) {
    form.hidden = true;
    doneBox.hidden = true;
    invalidBox.hidden = false;
    invalidMessage.textContent = message;
    subtitle.textContent = 'This reset link cannot be used.';
}

async function checkToken() {
    if (!token) {
        showInvalid('This reset link is missing a token. Request a new link.');
        return;
    }

    try {
        const data = await api(`/auth/password-reset/check?token=${encodeURIComponent(token)}`);
        form.hidden = false;
        subtitle.textContent = 'Your reset link is valid. Choose a new password below.';
        emailElement.textContent = data.email
            ? `Resetting the password for ${data.email}.`
            : '';
        passwordInput.focus();
    } catch (error) {
        showInvalid(friendlyError(error));
    }
}

form.addEventListener('submit', async event => {
    event.preventDefault();
    setError('');
    setSuccess('');

    const password = passwordInput.value;
    const confirm = confirmInput.value;

    if (password.length < 8) {
        setError('Password must be at least 8 characters.');
        passwordInput.focus();
        return;
    }
    if (password !== confirm) {
        setError('The two passwords do not match.');
        confirmInput.focus();
        return;
    }

    submitBtn.disabled = true;
    submitBtn.textContent = 'Updating…';

    try {
        const data = await api('/auth/password-reset/confirm', {
            method: 'POST',
            body: JSON.stringify({ resetToken: token, newPassword: password })
        });

        form.hidden = true;
        invalidBox.hidden = true;
        doneBox.hidden = false;
        subtitle.textContent = 'Password updated';
        doneMessage.textContent = data.message
            || 'Password reset successfully. Sign in with your new password.';
        doneMessage.focus();

        // Keep the used token out of the address bar and browser history.
        window.history.replaceState({}, document.title, 'reset-password.html');
    } catch (error) {
        setError(friendlyError(error));
    } finally {
        submitBtn.disabled = false;
        submitBtn.textContent = 'Update password';
    }
});

checkToken();
