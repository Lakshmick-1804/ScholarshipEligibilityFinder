const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const token = localStorage.getItem('scholarship_token');
if (!token) window.location.replace('auth.html');

const statusEl = document.getElementById('dash-status');
const welcomeEl = document.getElementById('dash-welcome');
const statsEl = document.getElementById('dash-stats');
const recCardsEl = document.getElementById('rec-cards');
const savedListEl = document.getElementById('saved-list');
const deadlineListEl = document.getElementById('deadline-list');
const modalEl = document.getElementById('detail-modal');
const modalBody = document.getElementById('modal-body');

function esc(v) {
    return window.SEF.escapeHtml(v);
}

function fmtDate(v) {
    return v ? (window.SEF.formatDate(v) || String(v)) : 'Not confirmed';
}

function authHeaders() {
    return { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` };
}

async function loadDashboard() {
    statusEl.textContent = 'Loading your dashboard…';
    try {
        const res = await window.SEF.fetchWithTimeout(
            `${API_BASE}/dashboard`,
            { headers: authHeaders() },
            35000,
            () => { statusEl.textContent = 'Connecting to server (may take a few seconds if waking up)…'; }
        );
        if (res.status === 401) {
            localStorage.removeItem('scholarship_token');
            localStorage.removeItem('scholarship_user');
            window.location.replace('auth.html');
            return;
        }
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        statusEl.textContent = '';
        renderWelcome(data.student || {}, data.summary || {});
        renderStats(data.summary || {});
        renderRecommendations(data.recommendations || [], data.student || {});
        renderSaved(data.savedScholarships || []);
        renderDeadlines(data.savedDeadlines || []);
    } catch (err) {
        statusEl.innerHTML = `Could not load dashboard (${esc(err.message)}). <button type="button" class="btn btn-secondary btn-sm" onclick="window.location.reload()">Retry</button>`;
    }
}

function renderWelcome(student, summary) {
    welcomeEl.hidden = false;
    document.getElementById('welcome-name').textContent = `Welcome, ${student.fullName || 'Student'}`;
    const parts = [
        student.educationLevelName ? `Level: ${student.educationLevelName}` : 'Education level not set',
        student.course ? `Course: ${student.course}` : null,
        student.institutionName ? `Institution: ${student.institutionName}` : null
    ].filter(Boolean);
    document.getElementById('welcome-profile').textContent = parts.join(' • ');
    document.getElementById('notif-count').textContent = summary.unreadNotifications ?? 0;

    if (String(student.role || '').toUpperCase() === 'ADMIN') {
        const adminLink = document.getElementById('nav-admin');
        if (adminLink) adminLink.hidden = false;
    }
}

function renderStats(summary) {
    const cards = [
        { label: 'Total Scholarships Available', value: summary.totalScholarships ?? 0 },
        { label: 'Matching Your Level', value: summary.matchingLevel ?? 0 },
        { label: 'Saved by You', value: summary.savedScholarships ?? 0 },
        { label: 'Upcoming Saved Deadlines', value: summary.savedUpcomingDeadlines ?? 0 }
    ];
    statsEl.innerHTML = cards.map(c => `
        <div class="stat-card">
            <p class="stat-label">${esc(c.label)}</p>
            <p class="stat-value">${esc(c.value)}</p>
        </div>
    `).join('');
}

function statusBadge(matchStatus) {
    if (matchStatus === 'POTENTIALLY_ELIGIBLE') return { text: 'Eligible (Potential)', cls: 'badge-ok' };
    return { text: 'Needs More Info', cls: 'badge-warn' };
}

function renderRecommendations(recs, student) {
    if (!student.educationLevelId) {
        recCardsEl.innerHTML = `
            <div class="dash-card" style="grid-column:1/-1;">
                <div>
                    <strong>Complete your student profile</strong>
                    <p class="dash-meta">Add your education level, course, and category in <a href="account.html">My Profile</a> to see personalized scholarship recommendations.</p>
                </div>
                <div class="dash-actions"><a class="btn btn-primary btn-sm" href="account.html">Set Up Profile</a></div>
            </div>`;
        return;
    }
    if (!recs.length) {
        recCardsEl.innerHTML = `<div class="dash-card" style="grid-column:1/-1;">No matching scholarships found for your profile yet. Try <a href="browse.html">Browse</a>.</div>`;
        return;
    }
    recCardsEl.innerHTML = recs.map(r => {
        const b = statusBadge(r.matchStatus);
        const saved = !!r.isSaved;
        return `
            <article class="dash-card">
                <div>
                    <div style="display:flex;justify-content:space-between;gap:0.5rem;align-items:flex-start;">
                        <strong>${esc(r.name)}</strong>
                        <span class="badge-pill ${b.cls}">${esc(b.text)}</span>
                    </div>
                    <p class="dash-meta">${esc(r.providerName)} • ${esc(r.educationLevelName || '')}</p>
                    <p class="dash-meta">${esc(r.benefitText || r.amountText || 'See details for benefits')}</p>
                    <p class="dash-meta">Deadline: <strong>${esc(fmtDate(r.applicationDeadline))}</strong></p>
                </div>
                <div class="dash-actions">
                    <button class="btn btn-primary btn-sm" type="button" onclick="openDetails(${r.id})">View Details</button>
                    <button class="btn btn-secondary btn-sm" type="button" onclick="toggleSave(${r.id}, ${saved})">${saved ? 'Saved ✓' : 'Save Scholarship'}</button>
                </div>
            </article>`;
    }).join('');
}

function renderSaved(saved) {
    if (!saved.length) {
        savedListEl.innerHTML = `<li class="dash-item">You haven't saved any scholarships yet. Save scholarships from Recommendations or <a href="index.html">Find Scholarships</a>.</li>`;
        return;
    }
    savedListEl.innerHTML = saved.slice(0, 5).map(s => `
        <li class="dash-item">
            <div style="display:flex;justify-content:space-between;gap:0.5rem;align-items:flex-start;">
                <strong>${esc(s.name)}</strong>
                <span class="badge-pill">${esc(s.applicationStatus)}</span>
            </div>
            <div class="dash-meta">${esc(s.providerName)} • ${esc(s.amountText || s.benefitText || '')}</div>
            <div class="dash-meta">Deadline: ${esc(fmtDate(s.applicationDeadline))} • Saved: ${esc(String(s.savedAt || '').slice(0, 10))}</div>
            <div class="dash-actions">
                <button class="btn btn-primary btn-sm" type="button" onclick="openDetails(${s.id})">View Details</button>
                <button class="btn btn-secondary btn-sm" type="button" onclick="toggleSave(${s.id}, true)">Remove</button>
            </div>
        </li>
    `).join('');
}

function renderDeadlines(deadlines) {
    if (!deadlines.length) {
        deadlineListEl.innerHTML = `<li class="dash-item">You haven't saved any scholarships with upcoming deadlines yet. <a href="browse.html">Explore scholarships</a> to track their deadlines.</li>`;
        return;
    }
    deadlineListEl.innerHTML = deadlines.slice(0, 5).map(d => `
        <li class="dash-item">
            <div style="display:flex;justify-content:space-between;gap:0.5rem;align-items:flex-start;">
                <strong>${esc(d.name)}</strong>
                <span class="badge-pill badge-ok">${esc(d.daysRemaining)} day(s) left</span>
            </div>
            <div class="dash-meta">${esc(d.providerName)} • Closes ${esc(fmtDate(d.applicationDeadline))}</div>
            <div class="dash-actions">
                <button class="btn btn-primary btn-sm" type="button" onclick="openDetails(${d.id})">View Details</button>
            </div>
        </li>
    `).join('');
}

window.toggleSave = async function (id, currentlySaved) {
    try {
        const method = currentlySaved ? 'DELETE' : 'POST';
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/saved-scholarships/${id}`, {
            method,
            headers: authHeaders()
        }, 20000);
        if (res.status === 401) { window.location.replace('auth.html'); return; }
        loadDashboard();
    } catch (err) {
        statusEl.textContent = `Could not update saved list (${err.message}).`;
    }
};

window.openDetails = async function (id) {
    modalEl.hidden = false;
    modalBody.innerHTML = '<p>Loading details…</p>';
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/scholarships/${id}`, {}, 20000);
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const d = await res.json();
        document.getElementById('modal-title').textContent = d.name || 'Scholarship Details';
        const link = window.SEF.safeUrl(d.applicationUrl || d.infoUrl);
        modalBody.innerHTML = `
            <p><strong>Provider:</strong> ${esc(d.providerName)}</p>
            <p><strong>Benefits:</strong> ${esc(d.benefitText || d.amountText || '—')}</p>
            <p><strong>Eligibility:</strong> ${esc(d.eligibilityText || '—')}</p>
            <p><strong>Income Limit:</strong> ${esc(d.incomeLimitText || '—')}</p>
            <p><strong>Deadline:</strong> ${esc(fmtDate(d.applicationDeadline))} (${esc(d.applicationStatus)})</p>
            <p><strong>Documents:</strong> ${esc(d.requiredDocuments || '—')}</p>
            ${link ? `<p><a class="btn btn-primary" href="${esc(link)}" target="_blank" rel="noopener noreferrer">Open Official Portal ↗</a></p>` : ''}
        `;
    } catch (e) {
        modalBody.innerHTML = `<p>Could not load details (${esc(e.message)}).</p>`;
    }
};

document.getElementById('modal-close').addEventListener('click', () => { modalEl.hidden = true; });
modalEl.addEventListener('click', (e) => { if (e.target === modalEl) modalEl.hidden = true; });

document.getElementById('dash-logout').addEventListener('click', async () => {
    try { await fetch(`${API_BASE}/auth/logout`, { method: 'POST', headers: authHeaders() }); } catch {}
    localStorage.removeItem('scholarship_token');
    localStorage.removeItem('scholarship_user');
    window.location.replace('auth.html');
});

loadDashboard();
