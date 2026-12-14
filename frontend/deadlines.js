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

let vapidPublicKey = '';
let pushConfigured = false;

function esc(v) {
    if (v === null || v === undefined) return '';
    return String(v).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

function authHeaders() {
    return { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` };
}

async function init() {
    await Promise.all([loadDeadlines(), loadNotifications()]);
}

async function loadDeadlines() {
    try {
        const res = await fetch(`${API_BASE}/deadlines`, { headers: authHeaders() });
        if (res.status === 401) { window.location.replace('auth.html'); return; }
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const items = await res.json();
        dlStatus.textContent = '';
        renderDeadlines(items);
    } catch (e) {
        dlStatus.textContent = `Could not load deadlines (${e.message}).`;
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
                        const url = s.applicationUrl || s.infoUrl;
                        return `
                            <article class="dl-card">
                                <div style="display:flex;justify-content:space-between;gap:0.5rem;align-items:flex-start;">
                                    <strong>${esc(s.name)}</strong>
                                    <span class="dl-badge ${cls}">${esc(rem)}</span>
                                </div>
                                <p style="color:var(--muted);font-size:0.86rem;margin:0.35rem 0;">
                                    ${esc(s.providerName)} • Status: ${esc(s.applicationStatus)}<br>
                                    Deadline: <strong>${esc(s.applicationDeadline || 'Not confirmed')}</strong>
                                </p>
                                <div style="display:flex;gap:0.5rem;flex-wrap:wrap;margin-top:0.5rem;">
                                    ${url ? `<a class="btn btn-primary" href="${esc(url)}" target="_blank" rel="noopener">View Scholarship</a>` : ''}
                                    <button class="btn btn-secondary" type="button" onclick="removeSaved(${s.id})">Remove from Saved</button>
                                </div>
                            </article>`;
                    }).join('')}
                </div>
            </section>
        `).join('');
}

window.removeSaved = async function (id) {
    await fetch(`${API_BASE}/saved-scholarships/${id}`, { method: 'DELETE', headers: authHeaders() });
    loadDeadlines();
};

async function loadNotifications() {
    try {
        const res = await fetch(`${API_BASE}/notifications`, { headers: authHeaders() });
        if (!res.ok) return;
        const data = await res.json();
        const prefs = data.preferences || {};
        document.getElementById('pref-enabled').checked = !!prefs.notificationsEnabled;
        document.getElementById('pref-7').checked = !!prefs.remind7Days;
        document.getElementById('pref-3').checked = !!prefs.remind3Days;
        document.getElementById('pref-1').checked = !!prefs.remind1Day;
        vapidPublicKey = data.vapidPublicKey || '';
        pushConfigured = !!data.pushConfigured;

        const pushBtn = document.getElementById('enable-push-btn');
        if (data.pushSubscribed) {
            pushBtn.textContent = 'Disable Browser Push';
            pushBtn.dataset.subscribed = 'true';
        } else {
            pushBtn.textContent = 'Enable Browser Push';
            pushBtn.dataset.subscribed = 'false';
        }

        const list = data.notifications || [];
        notifHistory.innerHTML = list.length
            ? list.map(n => `
                <li class="notif-item ${n.isRead ? '' : 'unread'}">
                    <div>
                        <strong>${esc(n.title)}</strong> (${esc(n.reminderInterval)}d reminder)<br>
                        <span style="font-size:0.88rem;color:var(--muted);">${esc(n.message)}</span>
                    </div>
                    <div style="display:flex;gap:0.5rem;">
                        <a class="btn btn-primary" href="browse.html?id=${n.scholarshipId}" onclick="markRead(${n.id})">Open</a>
                        ${!n.isRead ? `<button class="btn btn-secondary" type="button" onclick="markRead(${n.id})">Mark Read</button>` : ''}
                    </div>
                </li>
            `).join('')
            : '<li class="notif-item">No deadline notifications sent yet.</li>';
    } catch {}
}

window.markRead = async function (id) {
    await fetch(`${API_BASE}/notifications/${id}/read`, { method: 'POST', headers: authHeaders() });
    loadNotifications();
};

document.getElementById('save-prefs-btn').addEventListener('click', async () => {
    const res = await fetch(`${API_BASE}/notifications/preferences`, {
        method: 'PUT',
        headers: authHeaders(),
        body: JSON.stringify({
            notificationsEnabled: document.getElementById('pref-enabled').checked,
            remind7Days: document.getElementById('pref-7').checked,
            remind3Days: document.getElementById('pref-3').checked,
            remind1Day: document.getElementById('pref-1').checked
        })
    });
    const out = await res.json();
    notifStatus.textContent = out.message || 'Preferences saved.';
});

document.getElementById('enable-push-btn').addEventListener('click', async () => {
    const btn = document.getElementById('enable-push-btn');
    if (btn.dataset.subscribed === 'true') {
        await fetch(`${API_BASE}/notifications/unsubscribe`, { method: 'DELETE', headers: authHeaders() });
        notifStatus.textContent = 'Browser push notifications disabled. In-app reminders remain active.';
        loadNotifications();
        return;
    }

    if (!('serviceWorker' in navigator) || !('PushManager' in window) || !('Notification' in window)) {
        notifStatus.textContent = 'Browser push is not supported on this browser. In-app reminders remain active.';
        return;
    }
    if (!pushConfigured || !vapidPublicKey) {
        notifStatus.textContent = 'Web Push VAPID keys are not configured on the server yet. In-app reminders remain active.';
        return;
    }

    const perm = await Notification.requestPermission();
    if (perm !== 'granted') {
        notifStatus.textContent = 'Notification permission was denied. In-app reminders remain active.';
        return;
    }

    try {
        const reg = await navigator.serviceWorker.register('/sw.js');
        const sub = await reg.pushManager.subscribe({
            userVisibleOnly: true,
            applicationServerKey: urlBase64ToUint8Array(vapidPublicKey)
        });
        const res = await fetch(`${API_BASE}/notifications/subscribe`, {
            method: 'POST',
            headers: authHeaders(),
            body: JSON.stringify(sub.toJSON())
        });
        const out = await res.json();
        notifStatus.textContent = out.message || 'Push enabled.';
        loadNotifications();
    } catch (e) {
        notifStatus.textContent = `Could not enable push (${e.message}). In-app reminders remain active.`;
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
