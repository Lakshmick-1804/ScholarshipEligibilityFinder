/* =====================================================================
   Student Dashboard — live MySQL-backed controller
   File: frontend/dashboard.js
   ===================================================================== */
const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const token = localStorage.getItem('scholarship_token');
if (!token) {
    window.location.replace('auth.html');
}

const statusEl = document.getElementById('dash-status');
const welcomeEl = document.getElementById('dash-welcome');
const statsEl = document.getElementById('dash-stats');
const recListEl = document.getElementById('rec-list');
const savedListEl = document.getElementById('saved-list');
const deadlineListEl = document.getElementById('deadline-list');
const activityListEl = document.getElementById('activity-list');

function esc(val) {
    if (val === null || val === undefined) return '';
    return String(val)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;');
}

function authHeaders() {
    return {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
    };
}

async function loadDashboard() {
    try {
        const res = await fetch(`${API_BASE}/dashboard`, { headers: authHeaders() });
        if (res.status === 401) {
            localStorage.removeItem('scholarship_token');
            localStorage.removeItem('scholarship_user');
            window.location.replace('auth.html');
            return;
        }
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        statusEl.textContent = '';
        renderWelcome(data.student || {});
        renderStats(data.summary || {});
        renderRecommendations(data.recommendations || [], data.student || {});
        renderSaved(data.savedScholarships || []);
        renderDeadlines(data.deadlines || {});
        renderActivity(data.recentActivity || []);
    } catch (err) {
        statusEl.textContent = `Could not load dashboard (${err.message}).`;
    }
}

function renderWelcome(student) {
    welcomeEl.hidden = false;
    document.getElementById('welcome-name').textContent = `Welcome, ${student.fullName || 'Student'}`;
    const parts = [
        student.educationLevelName ? `Level: ${student.educationLevelName}` : 'Education level not set',
        student.course ? `Course: ${student.course}` : null,
        student.currentClass ? `Class/Year: ${student.currentClass}` : null,
        student.institutionName ? `Institution: ${student.institutionName}` : null,
        student.category ? `Category: ${student.category}` : null,
        student.stateName ? `State: ${student.stateName}` : null
    ].filter(Boolean);
    document.getElementById('welcome-profile').textContent = parts.join(' • ');

    if (String(student.role || '').toUpperCase() === 'ADMIN') {
        const adminLink = document.getElementById('nav-admin');
        if (adminLink) adminLink.hidden = false;
    }
}

function renderStats(summary) {
    const cards = [
        { label: 'Total Scholarships', value: summary.totalScholarships ?? 0 },
        { label: 'Government', value: summary.governmentScholarships ?? 0 },
        { label: 'Private', value: summary.privateScholarships ?? 0 },
        { label: 'Matching Your Profile', value: summary.matchingProfile ?? 0 },
        { label: 'Saved Scholarships', value: summary.savedScholarships ?? 0 },
        { label: 'Upcoming Deadlines', value: summary.upcomingDeadlines ?? 0 }
    ];
    statsEl.innerHTML = cards.map(c => `
        <div class="stat-card">
            <div class="stat-value">${esc(c.value)}</div>
            <div class="stat-label">${esc(c.label)}</div>
        </div>
    `).join('');
}

function mapEligibilityBadge(status) {
    if (status === 'POTENTIALLY_ELIGIBLE') return { text: 'Eligible (Potential)', cls: 'badge-ok' };
    if (status === 'NOT_ELIGIBLE') return { text: 'Not Eligible', cls: 'badge-muted' };
    return { text: 'Needs More Info', cls: 'badge-warn' };
}

function renderRecommendations(recs, student) {
    if (!student.educationLevelId) {
        recListEl.innerHTML = `
            <li class="dash-item">
                <div class="dash-item-title">Complete your student profile</div>
                <p class="dash-item-sub">Set your Education Level, Category, and Course in <a href="account.html">My Profile</a> to see personalized MySQL recommendations.</p>
            </li>`;
        return;
    }
    if (!recs.length) {
        recListEl.innerHTML = `<li class="dash-item">No scholarships matched your stored level yet. Try <a href="browse.html">Browse</a>.</li>`;
        return;
    }
    recListEl.innerHTML = recs.map(r => {
        const b = mapEligibilityBadge(r.matchStatus);
        const reason = (r.reasons && r.reasons.length) ? r.reasons[0] : 'Checked against scholarship rules.';
        const link = r.applicationUrl || r.infoUrl;
        return `
            <li class="dash-item">
                <div class="dash-item-head">
                    <span class="dash-item-title">${esc(r.name)}</span>
                    <span class="badge-pill ${b.cls}">${esc(b.text)}</span>
                </div>
                <div class="dash-item-sub">${esc(r.providerName)} • ${esc(r.governmentCategory || 'Scheme')} • Deadline: ${esc(r.applicationDeadline || 'Not confirmed')}</div>
                <div class="dash-item-sub">${esc(r.benefitText || r.amountText || '')}</div>
                <div class="dash-item-sub"><em>Reason:</em> ${esc(reason)}</div>
                <div class="dash-actions">
                    <button class="btn btn-sm" type="button" onclick="saveScholarship(${r.id})">Save</button>
                    ${link ? `<a class="btn btn-primary btn-sm" href="${esc(link)}" target="_blank" rel="noopener">Official Link</a>` : ''}
                </div>
            </li>`;
    }).join('');
}

function renderSaved(saved) {
    if (!saved.length) {
        savedListEl.innerHTML = `<li class="dash-item">You have not saved any scholarships yet. Save one from Recommendations or <a href="browse.html">Browse</a>.</li>`;
        return;
    }
    savedListEl.innerHTML = saved.map(s => `
        <li class="dash-item">
            <div class="dash-item-head">
                <span class="dash-item-title">${esc(s.name)}</span>
                <span class="badge-pill">${esc(s.applicationStatus)}</span>
            </div>
            <div class="dash-item-sub">${esc(s.providerName)} • Deadline: ${esc(s.applicationDeadline || 'Unconfirmed')}</div>
            <div class="dash-actions">
                ${(s.applicationUrl || s.infoUrl) ? `<a class="btn btn-primary btn-sm" href="${esc(s.applicationUrl || s.infoUrl)}" target="_blank" rel="noopener">Open</a>` : ''}
                <button class="btn btn-secondary btn-sm" type="button" onclick="removeSaved(${s.id})">Remove</button>
            </div>
        </li>
    `).join('');
}

function renderDeadlines(deadlines) {
    const items = [];
    (deadlines.upcoming || []).forEach(d => {
        items.push(`
            <li class="dash-item">
                <div class="dash-item-head">
                    <span class="dash-item-title">${esc(d.name)}</span>
                    <span class="badge-pill badge-ok">${esc(d.daysRemaining)} days left</span>
                </div>
                <div class="dash-item-sub">${esc(d.providerName)} • Closes: ${esc(d.applicationDeadline)}</div>
                <div class="dash-actions">
                    <button class="btn btn-sm" type="button" onclick="setReminder(${d.id}, '${esc(d.applicationDeadline)}')">Remind Me</button>
                </div>
            </li>`);
    });
    (deadlines.closed || []).slice(0, 3).forEach(d => {
        items.push(`
            <li class="dash-item">
                <div class="dash-item-head">
                    <span class="dash-item-title">${esc(d.name)}</span>
                    <span class="badge-pill badge-muted">CLOSED</span>
                </div>
                <div class="dash-item-sub">${esc(d.providerName)} • Closed: ${esc(d.applicationDeadline || 'Past cycle')}</div>
            </li>`);
    });
    (deadlines.unconfirmed || []).slice(0, 3).forEach(d => {
        items.push(`
            <li class="dash-item">
                <div class="dash-item-head">
                    <span class="dash-item-title">${esc(d.name)}</span>
                    <span class="badge-pill badge-warn">DATE UNCONFIRMED</span>
                </div>
                <div class="dash-item-sub">${esc(d.providerName)} • ${esc(d.academicYear || 'Check official portal')}</div>
            </li>`);
    });
    deadlineListEl.innerHTML = items.length ? items.join('') : `<li class="dash-item">No deadline records found.</li>`;
}

function renderActivity(activity) {
    if (!activity.length) {
        activityListEl.innerHTML = `<li class="dash-item">No recent activity yet. Run an eligibility check or save a scholarship.</li>`;
        return;
    }
    activityListEl.innerHTML = activity.map(a => `
        <li class="dash-item">
            <div class="dash-item-head">
                <span class="dash-item-title">${esc(a.title)}</span>
                <span class="badge-pill">${esc(a.activityType)}</span>
            </div>
            <div class="dash-item-sub">${esc(a.detail)}</div>
        </li>
    `).join('');
}

window.saveScholarship = async function (id) {
    await fetch(`${API_BASE}/saved-scholarships/${id}`, { method: 'POST', headers: authHeaders() });
    loadDashboard();
};

window.removeSaved = async function (id) {
    await fetch(`${API_BASE}/saved-scholarships/${id}`, { method: 'DELETE', headers: authHeaders() });
    loadDashboard();
};

window.setReminder = async function (id, dateStr) {
    await fetch(`${API_BASE}/reminders`, {
        method: 'POST',
        headers: authHeaders(),
        body: JSON.stringify({ scholarshipId: id, reminderDate: dateStr })
    });
    statusEl.textContent = 'Deadline reminder saved in MySQL.';
    loadDashboard();
};

document.getElementById('dash-logout').addEventListener('click', async () => {
    try {
        await fetch(`${API_BASE}/auth/logout`, { method: 'POST', headers: authHeaders() });
    } catch {}
    localStorage.removeItem('scholarship_token');
    localStorage.removeItem('scholarship_user');
    window.location.replace('auth.html');
});

loadDashboard();
