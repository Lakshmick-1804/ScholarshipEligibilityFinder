/* =====================================================================
   Scholarship Eligibility Finder - account page
   File: frontend/account.js

   Lets a Google-only user set a password (so both sign-in methods work)
   and lets an email/password user change their password. The session token
   is validated by Spring Boot on every request.
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const USER_KEY = 'scholarship_user';
const TOKEN_KEY = 'scholarship_token';
const token = localStorage.getItem(TOKEN_KEY);

const loading = document.getElementById('account-loading');
const content = document.getElementById('account-content');
const accountError = document.getElementById('account-error');
const passwordForm = document.getElementById('password-form');
const passwordBtn = document.getElementById('password-btn');
const passwordError = document.getElementById('password-error');
const passwordSuccess = document.getElementById('password-success');
const currentGroup = document.getElementById('current-password-group');
const currentPassword = document.getElementById('current-password');
const newPassword = document.getElementById('new-password');
const confirmPassword = document.getElementById('confirm-password');
const passwordHelp = document.getElementById('password-help');
const badgePassword = document.getElementById('badge-password');
const badgeGoogle = document.getElementById('badge-google');

let currentUser = null;

function redirectToLogin() {
    localStorage.removeItem(USER_KEY);
    localStorage.removeItem(TOKEN_KEY);
    window.location.href = 'auth.html';
}

function showFatal(message) {
    loading.hidden = true;
    content.hidden = true;
    accountError.hidden = false;
    accountError.textContent = message;
}

async function api(path, options = {}) {
    const response = await window.SEF.fetchWithTimeout(`${API_BASE}${path}`, {
        ...options,
        headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${token}`,
            ...(options.headers || {})
        }
    }, 35000);

    let data = null;
    try {
        data = await response.json();
    } catch {
        // ignore non-JSON errors
    }

    if (response.status === 401) {
        redirectToLogin();
        throw new Error('Your session has expired.');
    }

    if (!response.ok || !data || data.success === false) {
        throw new Error((data && data.message) || `Request failed (${response.status}).`);
    }
    return data;
}

function updateStoredUser(user) {
    currentUser = user;
    localStorage.setItem(USER_KEY, JSON.stringify(user));
}

function renderUser() {
    const initials = (currentUser.fullName || '?')
        .split(/\s+/)
        .filter(Boolean)
        .slice(0, 2)
        .map(part => part[0].toUpperCase())
        .join('');

    document.getElementById('account-avatar').textContent = initials || '?';
    document.getElementById('account-name').textContent = currentUser.fullName || 'Student';
    document.getElementById('account-email').textContent = currentUser.email || '';

    badgePassword.classList.toggle('is-on', Boolean(currentUser.hasPassword));
    badgePassword.textContent = currentUser.hasPassword ? '✓ Password set' : 'No password yet';
    badgeGoogle.classList.toggle('is-on', Boolean(currentUser.googleLinked));
    badgeGoogle.textContent = currentUser.googleLinked ? '✓ Google linked' : 'Google not linked';

    if (currentUser.hasPassword) {
        currentGroup.hidden = false;
        currentPassword.required = true;
        passwordHelp.textContent = 'Enter your current password, then choose a new one.';
        passwordBtn.textContent = 'Update password';
    } else {
        currentGroup.hidden = true;
        currentPassword.required = false;
        currentPassword.value = '';
        passwordHelp.textContent = currentUser.googleLinked
            ? 'You currently sign in with Google. Set a password to enable email/password sign-in too.'
            : 'Set a password to enable email/password sign-in.';
        passwordBtn.textContent = 'Set password';
    }
}

async function loadAccount() {
    if (!token) {
        redirectToLogin();
        return;
    }

    try {
        const [meData, profData, levels, insts, states] = await Promise.all([
            api('/auth/me', { method: 'GET' }),
            api('/profile', { method: 'GET' }),
            window.SEF.cachedJson('sef_levels_v1', 600000, () =>
                window.SEF.fetchWithTimeout(`${API_BASE}/education-levels`, {}, 35000).then(r => {
                    if (!r.ok) throw new Error(`HTTP ${r.status}`);
                    return r.json();
                })
            ),
            window.SEF.cachedJson('sef_institutions_v1', 600000, () =>
                window.SEF.fetchWithTimeout(`${API_BASE}/institutions`, {}, 35000).then(r => {
                    if (!r.ok) throw new Error(`HTTP ${r.status}`);
                    return r.json();
                })
            ),
            window.SEF.cachedJson('sef_states_v1', 600000, () =>
                window.SEF.fetchWithTimeout(`${API_BASE}/states`, {}, 35000).then(r => {
                    if (!r.ok) throw new Error(`HTTP ${r.status}`);
                    return r.json();
                })
            ).catch(() => [])
        ]);
        updateStoredUser(meData.user);
        loading.hidden = true;
        content.hidden = false;
        renderUser();
        populateProfileForm(profData, levels, insts, states);
    } catch (error) {
        if (error.message !== 'Your session has expired.') {
            showFatal(`Could not load your account (${error.message}). Please make sure the backend is running and refresh.`);
        }
    }
}

function populateProfileForm(prof, levels, insts, states) {
    const levelSel = document.getElementById('prof-level');
    const instSel = document.getElementById('prof-institution');
    const stateList = document.getElementById('state-options');
    const esc = window.SEF.escapeHtml;
    levelSel.innerHTML = `<option value="">-- Select level --</option>` +
        (levels || []).map(l => `<option value="${esc(l.id)}">${esc(l.displayName)}</option>`).join('');
    instSel.innerHTML = `<option value="">-- Select institution --</option>` +
        (insts || []).map(i => `<option value="${esc(i.id)}">${esc(i.name)}</option>`).join('');
    if (stateList && Array.isArray(states)) {
        stateList.innerHTML = states
            .filter(s => s.type !== 'ALL_INDIA')
            .map(s => `<option value="${esc(s.name)}">`)
            .join('');
    }

    document.getElementById('prof-name').value = prof.fullName || '';
    levelSel.value = prof.educationLevelId || '';
    instSel.value = prof.institutionId || '';
    document.getElementById('prof-course').value = prof.course || '';
    document.getElementById('prof-class').value = prof.currentClass || '';
    document.getElementById('prof-category').value = prof.category || '';
    document.getElementById('prof-state').value = prof.stateName || '';
    document.getElementById('prof-phone').value = prof.phone || '';
}

document.getElementById('profile-form').addEventListener('submit', async e => {
    e.preventDefault();
    const errEl = document.getElementById('profile-error');
    const okEl = document.getElementById('profile-success');
    const btn = document.getElementById('profile-btn');
    errEl.textContent = '';
    okEl.textContent = '';
    btn.disabled = true;
    try {
        const res = await api('/profile', {
            method: 'PUT',
            body: JSON.stringify({
                fullName: document.getElementById('prof-name').value,
                educationLevelId: document.getElementById('prof-level').value || null,
                institutionId: document.getElementById('prof-institution').value || null,
                course: document.getElementById('prof-course').value,
                currentClass: document.getElementById('prof-class').value,
                category: document.getElementById('prof-category').value,
                stateName: document.getElementById('prof-state').value,
                phone: document.getElementById('prof-phone').value
            })
        });
        okEl.textContent = res.message || 'Student profile saved.';
    } catch (err) {
        errEl.textContent = err.message;
    } finally {
        btn.disabled = false;
    }
});

passwordForm.addEventListener('submit', async event => {
    event.preventDefault();
    passwordError.textContent = '';
    passwordSuccess.textContent = '';

    const next = newPassword.value;
    const confirm = confirmPassword.value;

    if (next.length < 8) {
        passwordError.textContent = 'Password must be at least 8 characters.';
        return;
    }
    if (next !== confirm) {
        passwordError.textContent = 'Passwords do not match.';
        return;
    }
    if (currentUser.hasPassword && !currentPassword.value) {
        passwordError.textContent = 'Enter your current password.';
        return;
    }

    passwordBtn.disabled = true;
    passwordBtn.textContent = currentUser.hasPassword ? 'Updating…' : 'Setting…';

    try {
        const data = await api('/auth/password', {
            method: 'POST',
            body: JSON.stringify({
                currentPassword: currentUser.hasPassword ? currentPassword.value : null,
                newPassword: next
            })
        });

        updateStoredUser(data.user);
        renderUser();
        passwordForm.reset();
        passwordSuccess.textContent = data.message || 'Password updated successfully.';
    } catch (error) {
        passwordError.textContent = error.message || 'Could not update the password.';
    } finally {
        passwordBtn.disabled = false;
        passwordBtn.textContent = currentUser.hasPassword ? 'Update password' : 'Set password';
    }
});

document.getElementById('logout-btn').addEventListener('click', async () => {
    try {
        await api('/auth/logout', { method: 'POST' });
    } catch {
        // Clear the browser session even if the server is unreachable.
    }
    redirectToLogin();
});

loadAccount();
