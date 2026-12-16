const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const token = localStorage.getItem('scholarship_token');
if (!token) window.location.replace('auth.html');

const dlStatus = document.getElementById('dl-status');
const dlContainer = document.getElementById('dl-container');
const notifStatus = document.getElementById('notif-status');
const notifHistory = document.getElementById('notif-history');
const emailInfoEl = document.getElementById('email-reminder-info');

let vapidPublicKey = '';
let pushConfigured = false;

function esc(v) {
    return window.SEF.escapeHtml(v);
}

function authHeaders() {
    return { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` };
}

function handleUnauthorized() {
    localStorage.removeItem('scholarship_token');
    localStorage.removeItem('scholarship_user');
    window.location.replace('auth.html');
}

async function init() {
    await Promise.all([loadDeadlines(), loadNotifications()]);
}

async function loadDeadlines() {
    dlStatus.textContent = 'Loading your saved deadlines…';
    try {
        const res = await window.SEF.fetchWithTimeout(
            `${API_BASE}/deadlines`,
            { headers: authHeaders() },
            35000,
            () => { dlStatus.textContent = 'Connecting to server (may take a few seconds if waking up)…'; }
        );
        if (res.status === 401) {
            handleUnauthorized();
            return;
        }
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const items = await res.json();
        dlStatus.textContent = '';
        renderDeadlines(items);
    } catch (e) {
        dlStatus.innerHTML = `Could not load deadlines (${esc(e.message)}). <button type="button" class="btn btn-secondary" onclick="window.location.reload()">Retry</button>`;
    }
}

function renderDeadlines(items) {
    if (!items.length) {
        dlContainer.innerHTML = `
            <div style="background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);padding:1.5rem;text-align:center;">
                <p>You haven't saved any scholarships yet. Explore scholarships and save the ones you're interested in to track their deadlines.</p>
                <div style="display:flex;gap:0.75rem;justify-content:center;margin-top:0.75rem;">
                    <a class="btn btn-primary" href="index.html">Find Scholarships</a>
                    <a class="btn btn-secondary" href="browse.html">Browse All</a>
                </div>
            </div>`;
        return;
    }

    const groups = {
        closingSoon: [],
        approaching: [],
        upcoming: [],
        passed: [],
        unconfirmed: []
    };

    items.forEach(s => {
        if (!s.applicationDeadline || s.daysRemaining === null || s.daysRemaining === undefined) {
            groups.unconfirmed.push(s);
        } else if (s.daysRemaining < 0) {
            groups.passed.push(s);
        } else if (s.daysRemaining <= 3) {
            groups.closingSoon.push(s);
        } else if (s.daysRemaining <= 7) {
            groups.approaching.push(s);
        } else {
            groups.upcoming.push(s);
        }
    });

    const sections = [
        ['Closing Soon (0–3 days)', groups.closingSoon, 'dl-soon'],
        ['Deadline Approaching (4–7 days)', groups.approaching, 'dl-approach'],
        ['Upcoming Deadlines (>7 days)', groups.upcoming, 'dl-upcoming'],
        ['Deadline Passed', groups.passed, 'dl-passed'],
        ['Unconfirmed / Not Announced', groups.unconfirmed, 'dl-passed']
    ];

    dlContainer.innerHTML = sections
        .filter(([, list]) => list.length > 0)
        .map(([title, list, cls]) => `
            <section class="dl-section">
                <h3>${title} (${list.length})</h3>
                <div class="dl-grid">
                    ${list.map(s => {
                        const rem = s.daysRemaining === null || s.daysRemaining === undefined
                            ? 'Date unconfirmed'
                            : s.daysRemaining < 0
                                ? `Passed ${Math.abs(s.daysRemaining)} day(s) ago`
                                : s.daysRemaining === 0
                                    ? 'Closes today'
                                    : `${s.daysRemaining} day(s) left`;
                        const url = window.SEF.safeUrl(s.applicationUrl || s.infoUrl);
                        const formattedDl = s.applicationDeadline
                            ? (window.SEF.formatDate(s.applicationDeadline) || s.applicationDeadline)
                            : 'Not confirmed';
                        return `
                            <article class="dl-card">
                                <div style="display:flex;justify-content:space-between;gap:0.5rem;align-items:flex-start;">
                                    <strong>${esc(s.name)}</strong>
                                    <span class="dl-badge ${cls}">${esc(rem)}</span>
                                </div>
                                <p style="color:var(--muted);font-size:0.86rem;margin:0.35rem 0;">
                                    ${esc(s.providerName)} • Status: ${esc(s.applicationStatus)}<br>
                                    Deadline: <strong>${esc(formattedDl)}</strong>
                                </p>
                                <div style="display:flex;gap:0.5rem;flex-wrap:wrap;margin-top:0.5rem;">
                                    ${url ? `<a class="btn btn-primary" href="${esc(url)}" target="_blank" rel="noopener noreferrer">View Scholarship</a>` : ''}
                                    <button class="btn btn-secondary" type="button" onclick="removeSaved(${s.id})">Remove from Saved</button>
                                </div>
                            </article>`;
                    }).join('')}
                </div>
            </section>
        `).join('');
}

window.removeSaved = async function (id) {
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/saved-scholarships/${id}`, {
            method: 'DELETE',
            headers: authHeaders()
        }, 20000);
        if (res.status === 401) { handleUnauthorized(); return; }
        loadDeadlines();
        loadNotifications();
    } catch (e) {
        dlStatus.textContent = `Could not remove scholarship (${e.message}).`;
    }
};

async function loadNotifications() {
    try {
        const res = await window.SEF.fetchWithTimeout(
            `${API_BASE}/notifications`,
            { headers: authHeaders() },
            35000
        );
        if (res.status === 401) { handleUnauthorized(); return; }
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        const prefs = data.preferences || {};
        document.getElementById('pref-enabled').checked = !!prefs.notificationsEnabled;
        document.getElementById('pref-7').checked = !!prefs.remind7Days;
        document.getElementById('pref-3').checked = !!prefs.remind3Days;
        document.getElementById('pref-1').checked = !!prefs.remind1Day;
        vapidPublicKey = data.vapidPublicKey || '';
        pushConfigured = !!data.pushConfigured;

        if (emailInfoEl) {
            const emailLabel = data.userEmail ? esc(data.userEmail) : 'your account email';
            const tzLabel = esc(data.timezone || 'Asia/Kolkata');
            emailInfoEl.innerHTML = data.emailConfigured
                ? `Email reminders active for <strong>${emailLabel}</strong> (${tzLabel}).`
                : `Registered email: <strong>${emailLabel}</strong> (${tzLabel}). Automatic email delivery awaits email provider configuration on the backend.`;
        }

        const pushBtn = document.getElementById('enable-push-btn');
        if (data.pushSubscribed) {
            pushBtn.textContent = 'Disable Browser Push';
            pushBtn.dataset.subscribed = 'true';
        } else {
            pushBtn.textContent = 'Enable Browser Push';
            pushBtn.dataset.subscribed = 'false';
        }

        const list = data.notifications || [];
        const emailMap = new Map();
        (data.emailReminders || []).forEach(er => {
            emailMap.set(`${er.scholarshipId}-${er.reminderInterval}`, er);
        });

        notifHistory.innerHTML = list.length
            ? list.map(n => {
                const emailInfo = emailMap.get(`${n.scholarshipId}-${n.reminderInterval}`);
                const emailBadge = emailInfo
                    ? ` • Email: ${esc(emailInfo.sentStatus)}`
                    : '';
                return `
                <li class="notif-item ${n.isRead ? '' : 'unread'}">
                    <div>
                        <strong>${esc(n.title)}</strong> (${esc(n.reminderInterval)}d reminder${emailBadge})<br>
                        <span style="font-size:0.88rem;color:var(--muted);">${esc(n.message)}</span>
                    </div>
                    <div style="display:flex;gap:0.5rem;">
                        <a class="btn btn-primary" href="browse.html?id=${n.scholarshipId}" onclick="markRead(${n.id})">Open</a>
                        ${!n.isRead ? `<button class="btn btn-secondary" type="button" onclick="markRead(${n.id})">Mark Read</button>` : ''}
                    </div>
                </li>`;
            }).join('')
            : '<li class="notif-item">No deadline notifications sent yet.</li>';
    } catch (e) {
        if (notifStatus && !notifStatus.textContent) {
            notifStatus.textContent = `Could not load reminder preferences (${e.message}).`;
        }
    }
}

window.markRead = async function (id) {
    try {
        await fetch(`${API_BASE}/notifications/${id}/read`, {
            method: 'POST',
            headers: authHeaders(),
            keepalive: true
        });
        loadNotifications();
    } catch {}
};

document.getElementById('save-prefs-btn').addEventListener('click', async () => {
    const btn = document.getElementById('save-prefs-btn');
    btn.disabled = true;
    notifStatus.textContent = 'Saving preferences…';
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/notifications/preferences`, {
            method: 'PUT',
            headers: authHeaders(),
            body: JSON.stringify({
                notificationsEnabled: document.getElementById('pref-enabled').checked,
                remind7Days: document.getElementById('pref-7').checked,
                remind3Days: document.getElementById('pref-3').checked,
                remind1Day: document.getElementById('pref-1').checked
            })
        }, 25000);
        if (res.status === 401) { handleUnauthorized(); return; }
        const out = await res.json();
        if (!res.ok) throw new Error(out.message || `HTTP ${res.status}`);
        notifStatus.textContent = out.message || 'Preferences saved.';
    } catch (e) {
        notifStatus.textContent = `Could not save preferences (${e.message}).`;
    } finally {
        btn.disabled = false;
    }
});

document.getElementById('enable-push-btn').addEventListener('click', async () => {
    const btn = document.getElementById('enable-push-btn');
    btn.disabled = true;
    try {
        if (btn.dataset.subscribed === 'true') {
            const res = await window.SEF.fetchWithTimeout(`${API_BASE}/notifications/unsubscribe`, {
                method: 'DELETE',
                headers: authHeaders()
            }, 20000);
            if (res.status === 401) { handleUnauthorized(); return; }
            notifStatus.textContent = 'Browser push notifications disabled. Email & in-app reminders remain independent.';
            await loadNotifications();
            return;
        }

        if (!('serviceWorker' in navigator) || !('PushManager' in window) || !('Notification' in window)) {
            notifStatus.textContent = 'Browser push is not supported on this browser. Email & in-app reminders remain active.';
            return;
        }
        if (!pushConfigured || !vapidPublicKey) {
            notifStatus.textContent = 'Web Push VAPID keys are not configured on the server yet. Email & in-app reminders remain active.';
            return;
        }

        const perm = await Notification.requestPermission();
        if (perm !== 'granted') {
            notifStatus.textContent = 'Notification permission was denied. Email & in-app reminders remain active.';
            return;
        }

        await navigator.serviceWorker.register('/sw.js');
        const readyReg = await navigator.serviceWorker.ready;
        const existingSub = await readyReg.pushManager.getSubscription();
        const sub = existingSub || await readyReg.pushManager.subscribe({
            userVisibleOnly: true,
            applicationServerKey: urlBase64ToUint8Array(vapidPublicKey)
        });
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/notifications/subscribe`, {
            method: 'POST',
            headers: authHeaders(),
            body: JSON.stringify(sub.toJSON())
        }, 25000);
        if (res.status === 401) { handleUnauthorized(); return; }
        const out = await res.json();
        if (!res.ok) throw new Error(out.message || `HTTP ${res.status}`);
        notifStatus.textContent = out.message || 'Browser push notifications enabled.';
        await loadNotifications();
    } catch (e) {
        notifStatus.textContent = `Could not update browser push (${e.message}).`;
    } finally {
        btn.disabled = false;
    }
});

function urlBase64ToUint8Array(base64String) {
    const padding = '='.repeat((4 - base64String.length % 4) % 4);
    const base64 = (base64String + padding).replace(/-/g, '+').replace(/_/g, '/');
    const rawData = window.atob(base64);
    const outputArray = new Uint8Array(rawData.length);
    for (let i = 0; i < rawData.length; ++i) outputArray[i] = rawData.charCodeAt(i);
    return outputArray;
}

init();
