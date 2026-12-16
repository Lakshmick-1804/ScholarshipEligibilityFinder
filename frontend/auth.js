/* =====================================================================
   Scholarship Eligibility Finder - sign-in page
   File: frontend/auth.js

   Supports two independent sign-in methods:
     1. Email + password (local account)
     2. Google Identity Services (ID token verified by the backend)
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const USER_KEY = 'scholarship_user';
const TOKEN_KEY = 'scholarship_token';
const AUTH_CONFIG_CACHE_KEY = 'scholarship_auth_config_v1';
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
let googleInitialized = false;
let googleBusy = false;

function setError(target, message) {
    const element = target === 'login' ? loginError : signupError;
    if (element) element.textContent = message || '';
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

async function api(path, options = {}, timeoutMs = 45000, onSlow = null) {
    const fetcher = window.SEF?.fetchWithTimeout
        ? () => window.SEF.fetchWithTimeout(`${API_BASE}${path}`, {
            ...options,
            headers: {
                'Content-Type': 'application/json',
                ...(options.headers || {})
            }
        }, timeoutMs, onSlow)
        : () => fetch(`${API_BASE}${path}`, {
            ...options,
            headers: {
                'Content-Type': 'application/json',
                ...(options.headers || {})
            }
        });

    const response = await fetcher();

    let data = null;
    try {
        data = await response.json();
    } catch {
        // Proxy or server error may not return JSON.
    }

    if (!response.ok || !data || data.success === false) {
        throw new Error((data && data.message)
            || `The sign-in server returned an error (${response.status}).`);
    }
    return data;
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

    if (googleInitialized) {
        renderGoogleButtons();
    }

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
        }, 45000, () => {
            setBusy(loginBtn, true, 'Waking server, please wait…', 'Login');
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
        }, 45000, () => {
            setBusy(signupBtn, true, 'Waking server, please wait…', 'Register');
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

function readCachedAuthConfig() {
    try {
        const raw = localStorage.getItem(AUTH_CONFIG_CACHE_KEY);
        if (!raw) return null;
        const parsed = JSON.parse(raw);
        if (parsed && parsed.googleClientId && (Date.now() - parsed.ts) < 24 * 60 * 60 * 1000) {
            return parsed;
        }
    } catch {}
    return null;
}

function writeCachedAuthConfig(cfg) {
    try {
        if (cfg && cfg.googleEnabled && cfg.googleClientId) {
            localStorage.setItem(AUTH_CONFIG_CACHE_KEY, JSON.stringify({
                ts: Date.now(),
                googleEnabled: true,
                googleClientId: cfg.googleClientId
            }));
        }
    } catch {}
}

async function fetchAuthConfigWithRetry() {
    let lastError = null;
    for (let attempt = 1; attempt <= 2; attempt++) {
        try {
            return await api('/auth/config', { method: 'GET' }, 30000, () => {
                if (!googleInitialized) {
                    showGoogleNote('Waking up authentication server…');
                }
            });
        } catch (err) {
            lastError = err;
            await new Promise(r => setTimeout(r, 1200));
        }
    }
    throw lastError;
}

async function loadGoogleSignIn() {
    showGoogleNote('Loading Google Sign-In…');

    const cached = readCachedAuthConfig();
    if (cached) {
        googleConfig = cached;
        await tryInitGoogleLibrary();
    }

    try {
        const fresh = await fetchAuthConfigWithRetry();
        writeCachedAuthConfig(fresh);

        if (!fresh.googleEnabled || !fresh.googleClientId) {
            if (googleSlotLogin) googleSlotLogin.hidden = true;
            if (googleSlotSignup) googleSlotSignup.hidden = true;
            showGoogleNote('Google Sign-In is not configured on this server. Use email and password.', true);
            return;
        }

        const changed = !googleConfig || googleConfig.googleClientId !== fresh.googleClientId;
        googleConfig = fresh;
        if (!googleInitialized || changed) {
            googleInitialized = false;
            await tryInitGoogleLibrary();
        }
    } catch (error) {
        if (!googleInitialized) {
            showGoogleNote('Google Sign-In is temporarily unavailable while the server starts. Email/password still works, or refresh in a few seconds.', true);
        }
    }
}

async function tryInitGoogleLibrary() {
    if (!googleConfig?.googleClientId) return;
    const loaded = await waitForGoogle(10000);
    if (!loaded || !window.google?.accounts?.id) {
        showGoogleNote('The Google Sign-In script could not load (check network or ad-blocker). Email and password still work.', true);
        return;
    }
    initializeGoogle();
}

function waitForGoogle(timeoutMs) {
    return new Promise(resolve => {
        if (window.google?.accounts?.id) {
            resolve(true);
            return;
        }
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
    if (!window.google?.accounts?.id || !googleConfig?.googleClientId) return;
    window.google.accounts.id.initialize({
        client_id: googleConfig.googleClientId,
        callback: handleGoogleCredential,
        auto_select: false,
        cancel_on_tap_outside: true,
        ux_mode: 'popup'
    });
    googleInitialized = true;
    showGoogleNote('Google Sign-In is verified securely on the server.');
    renderGoogleButtons();
    window.setTimeout(checkGoogleRendered, 4500);
    window.addEventListener('resize', debounce(renderGoogleButtons, 250));
}

function renderGoogleButtons() {
    if (!window.google?.accounts?.id || !googleInitialized) return;
    [googleSlotLogin, googleSlotSignup].forEach(slot => {
        if (!slot) return;
        const rect = slot.getBoundingClientRect();
        if (rect.width === 0) {
            // Tab is currently hidden; skip until visible so GIS measures width properly.
            return;
        }
        slot.hidden = false;
        slot.innerHTML = '';
        const width = Math.max(220, Math.min(360, Math.floor(rect.width)));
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

    const visibleSlots = [googleSlotLogin, googleSlotSignup].filter(
        slot => slot && slot.getBoundingClientRect().width > 0
    );
    if (!visibleSlots.length) return;

    const rendered = visibleSlots.some(slot => slot.querySelector('iframe, [role="button"]'));
    if (!rendered) {
        const origin = window.location.origin;
        showGoogleNote(
            `Google Sign-In could not render for ${origin}. Verify that ${origin} is listed under `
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
        }, 45000, () => {
            showGoogleNote('Waking up server & completing Google sign-in…');
        });
        saveSession(data);
        goToApp();
    } catch (error) {
        const message = friendlyError(error);
        setError('login', message);
        setError('signup', message);
        showGoogleNote(message, true);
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
        const response = await window.SEF.fetchWithTimeout(`${API_BASE}/auth/me`, {
            headers: { Authorization: `Bearer ${token}` }
        }, 15000);
        if (response.status === 401 || response.status === 403) {
            localStorage.removeItem(USER_KEY);
            localStorage.removeItem(TOKEN_KEY);
            return;
        }
        if (!response.ok) return;
        const data = await response.json();
        if (data.success && data.user) {
            localStorage.setItem(USER_KEY, JSON.stringify(data.user));
            goToApp();
        }
    } catch {
        // Backend may be sleeping/unreachable. Leave the form available.
    }
}

redirectIfAlreadySignedIn();
loadGoogleSignIn();
