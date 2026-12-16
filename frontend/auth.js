/* =====================================================================
   Scholarship Eligibility Finder - sign-in page
   File: frontend/auth.js

   Supports two independent sign-in methods:
     1. Email + password (local account)
     2. Google Identity Services (ID token verified by the backend)

   The browser never decides who the user is. It sends credentials or the
   Google ID token to Spring Boot, which returns an opaque session token.
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const USER_KEY = 'scholarship_user';
const TOKEN_KEY = 'scholarship_token';
const AUTH_CONFIG_KEY = 'scholarship_auth_config';
const AUTH_CONFIG_TTL_MS = 5 * 60 * 1000;
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const loginForm = document.getElementById('login-form-element');
const signupForm = document.getElementById('signup-form-element');
const loginBtn = document.getElementById('login-btn');
const signupBtn = document.getElementById('signup-btn');
const loginError = document.getElementById('login-error');
const signupError = document.getElementById('signup-error');
const googleNoteLogin = document.getElementById('google-note-login');
const googleNoteSignup = document.getElementById('google-note-signup');
const googleSlotLogin = document.getElementById('google-btn-login');
const googleSlotSignup = document.getElementById('google-btn-signup');

let googleConfig = null;
let googleBusy = false;

/* ---------------------------------------------------------------------
   Small helpers
   --------------------------------------------------------------------- */
function setError(target, message) {
    const element = target === 'login' ? loginError : signupError;
    element.textContent = message || '';
}

function clearErrors() {
    setError('login', '');
    setError('signup', '');
}

function setBusy(button, busy, busyText, normalText) {
    button.disabled = busy;
    button.textContent = busy ? busyText : normalText;
}

function friendlyError(error) {
    if (error instanceof TypeError) {
        return 'Unable to reach the sign-in server. Make sure the backend is running and try again.';
    }
    return error?.message || 'Sign-in failed. Please try again.';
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
            || `The sign-in server returned an error (${response.status}).`);
    }
    return data;
}

/* Cache successful /auth/config responses briefly so repeated auth-page loads
   do not each pay the Render cold-start and CORS preflight cost. Errors are
   never cached, and storage failures simply fall back to a fresh request. */
async function loadAuthConfig() {
    try {
        const raw = sessionStorage.getItem(AUTH_CONFIG_KEY);
        if (raw) {
            const cached = JSON.parse(raw);
            const fresh = cached
                && cached.value
                && cached.fetchedAt
                && (Date.now() - cached.fetchedAt) < AUTH_CONFIG_TTL_MS;
            if (fresh) return cached.value;
        }
    } catch {
        // sessionStorage may be unavailable; continue with a network fetch.
    }

    const value = await api('/auth/config', { method: 'GET' });
    try {
        sessionStorage.setItem(AUTH_CONFIG_KEY, JSON.stringify({
            fetchedAt: Date.now(),
            value
        }));
    } catch {
        // Caching is best-effort only.
    }
    return value;
}

function saveSession(data) {
    if (!data.token || !data.user) {
        throw new Error('The server did not return a valid session.');
    }
    localStorage.setItem(USER_KEY, JSON.stringify(data.user));
    localStorage.setItem(TOKEN_KEY, data.token);
}

function goToApp() {
    window.location.href = 'dashboard.html';
}

/* ---------------------------------------------------------------------
   Tabs
   --------------------------------------------------------------------- */
function activateTab(name) {
    document.querySelectorAll('.auth-tab').forEach(tab => {
        const active = tab.dataset.tab === name;
        tab.classList.toggle('active', active);
        tab.setAttribute('aria-selected', String(active));
    });
    document.querySelectorAll('.auth-form').forEach(form => {
        form.classList.toggle('active', form.id === `${name}-form`);
    });
    clearErrors();

    const firstInput = document.querySelector(`#${name}-form input`);
    if (firstInput) {
        firstInput.focus({ preventScroll: true });
    }
}

document.querySelectorAll('.auth-tab').forEach(tab => {
    tab.addEventListener('click', () => activateTab(tab.dataset.tab));
});

document.querySelectorAll('[data-switch-tab]').forEach(button => {
    button.addEventListener('click', () => activateTab(button.dataset.switchTab));
});

/* ---------------------------------------------------------------------
   Email + password sign-in
   --------------------------------------------------------------------- */
loginForm.addEventListener('submit', async event => {
    event.preventDefault();
    clearErrors();

    const email = document.getElementById('login-email').value.trim();
    const password = document.getElementById('login-password').value;

    if (!email) {
        setError('login', 'Please enter your email address.');
        return;
    }
    if (!EMAIL_PATTERN.test(email)) {
        setError('login', 'Please enter a valid email address.');
        return;
    }
    if (!password) {
        setError('login', 'Please enter your password.');
        return;
    }

    setBusy(loginBtn, true, 'Logging in…', 'Login');
    try {
        const data = await api('/auth/login', {
            method: 'POST',
            body: JSON.stringify({ email, password })
        });
        saveSession(data);
        goToApp();
    } catch (error) {
        setError('login', friendlyError(error));
    } finally {
        setBusy(loginBtn, false, 'Logging in…', 'Login');
    }
});

/* ---------------------------------------------------------------------
   Email + password registration
   --------------------------------------------------------------------- */
signupForm.addEventListener('submit', async event => {
    event.preventDefault();
    clearErrors();

    const fullName = document.getElementById('signup-name').value.trim();
    const email = document.getElementById('signup-email').value.trim();
    const password = document.getElementById('signup-password').value;
    const confirm = document.getElementById('signup-confirm').value;

    if (fullName.length < 2) {
        setError('signup', 'Please enter your full name.');
        return;
    }
    if (!email) {
        setError('signup', 'Please enter your email address.');
        return;
    }
    if (!EMAIL_PATTERN.test(email)) {
        setError('signup', 'Please enter a valid email address.');
        return;
    }
    if (password.length < 8) {
        setError('signup', 'Password must be at least 8 characters.');
        return;
    }
    if (password !== confirm) {
        setError('signup', 'Passwords do not match.');
        return;
    }

    setBusy(signupBtn, true, 'Creating account…', 'Register');
    try {
        const data = await api('/auth/register', {
            method: 'POST',
            body: JSON.stringify({ fullName, email, password })
        });
        saveSession(data);
        goToApp();
    } catch (error) {
        setError('signup', friendlyError(error));
    } finally {
        setBusy(signupBtn, false, 'Creating account…', 'Register');
    }
});

/* ---------------------------------------------------------------------
   Google Sign-In
   --------------------------------------------------------------------- */
function showGoogleNote(message, isError = false) {
    [googleNoteLogin, googleNoteSignup].forEach(note => {
        if (!note) return;
        note.textContent = message;
        note.classList.toggle('google-note-error', isError);
    });
}

async function loadGoogleSignIn() {
    try {
        googleConfig = await loadAuthConfig();
    } catch (error) {
        showGoogleNote('Google Sign-In is unavailable right now. Email and password sign-in still works.', true);
        return;
    }

    if (!googleConfig.googleEnabled || !googleConfig.googleClientId) {
        if (googleSlotLogin) googleSlotLogin.hidden = true;
        if (googleSlotSignup) googleSlotSignup.hidden = true;
        showGoogleNote('Google Sign-In is not configured on this server. Use email and password.', true);
        return;
    }

    const loaded = await waitForGoogle(8000);
    if (!loaded || !window.google?.accounts?.id) {
        showGoogleNote('The Google Sign-In library could not load. Check the internet connection or use email and password.', true);
        return;
    }

    initializeGoogle();
}

function waitForGoogle(timeoutMs) {
    return new Promise(resolve => {
        const started = Date.now();
        const timer = window.setInterval(() => {
            if (window.google?.accounts?.id) {
                window.clearInterval(timer);
                resolve(true);
            } else if (Date.now() - started >= timeoutMs) {
                window.clearInterval(timer);
                resolve(false);
            }
        }, 100);
    });
}

function initializeGoogle() {
    window.google.accounts.id.initialize({
        client_id: googleConfig.googleClientId,
        callback: handleGoogleCredential,
        auto_select: false,
        cancel_on_tap_outside: true,
        ux_mode: 'popup',
        use_fedcm_for_prompt: false
    });

    renderGoogleButtons();
    window.setTimeout(checkGoogleRendered, 4000);
    window.addEventListener('resize', debounce(renderGoogleButtons, 250));
}

function renderGoogleButtons() {
    [googleSlotLogin, googleSlotSignup].forEach(slot => {
        if (!slot) return;
        slot.innerHTML = '';
        const available = Math.floor(slot.getBoundingClientRect().width || 340);
        const width = Math.max(220, Math.min(360, available));
        window.google.accounts.id.renderButton(slot, {
            type: 'standard',
            shape: 'rectangular',
            theme: 'outline',
            text: 'continue_with',
            size: 'large',
            logo_alignment: 'left',
            width
        });
    });
}

function checkGoogleRendered() {
    if (googleBusy) return;

    const slots = [googleSlotLogin, googleSlotSignup].filter(Boolean);
    const rendered = slots.some(slot => slot.querySelector('iframe, [role="button"]'));
    if (!rendered) {
        const origin = window.location.origin;
        showGoogleNote(
            `Google Sign-In could not load for ${origin}. The site owner must add this exact origin under `
            + '"Authorized JavaScript origins" in Google Cloud Console. Email and password sign-in still works.',
            true
        );
    }
}

async function handleGoogleCredential(response) {
    clearErrors();

    if (!response?.credential) {
        setError('login', 'Google did not return a sign-in credential. Please try again.');
        return;
    }

    googleBusy = true;
    showGoogleNote('Signing in with Google…');
    try {
        const data = await api('/auth/google', {
            method: 'POST',
            body: JSON.stringify({ googleToken: response.credential })
        });
        saveSession(data);
        goToApp();
    } catch (error) {
        const message = friendlyError(error);
        setError('login', message);
        setError('signup', message);
        showGoogleNote('Google sign-in failed. You can still use email and password.', true);
    } finally {
        googleBusy = false;
    }
}

function debounce(fn, delay) {
    let timer = null;
    return (...args) => {
        window.clearTimeout(timer);
        timer = window.setTimeout(() => fn(...args), delay);
    };
}

/* ---------------------------------------------------------------------
   Already signed in? Validate the server-side session before redirecting.
   --------------------------------------------------------------------- */
async function redirectIfAlreadySignedIn() {
    const token = localStorage.getItem(TOKEN_KEY);
    if (!token) return;

    try {
        const response = await fetch(`${API_BASE}/auth/me`, {
            headers: { Authorization: `Bearer ${token}` }
        });
        if (!response.ok) {
            localStorage.removeItem(USER_KEY);
            localStorage.removeItem(TOKEN_KEY);
            return;
        }
        const data = await response.json();
        if (data.success && data.user) {
            localStorage.setItem(USER_KEY, JSON.stringify(data.user));
            goToApp();
        }
    } catch {
        // Backend may be down. Leave the form available.
    }
}

/* ---------------------------------------------------------------------
   Start
   --------------------------------------------------------------------- */
redirectIfAlreadySignedIn();
loadGoogleSignIn();
