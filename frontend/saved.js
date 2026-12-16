const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const token = localStorage.getItem('scholarship_token');
if (!token) window.location.replace('auth.html');

const statusEl = document.getElementById('saved-status');
const gridEl = document.getElementById('saved-grid');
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

async function loadSaved() {
    statusEl.textContent = 'Loading saved scholarships…';
    try {
        const res = await window.SEF.fetchWithTimeout(
            `${API_BASE}/saved-scholarships`,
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
        const items = await res.json();
        statusEl.textContent = items.length ? `${items.length} saved scholarship(s)` : '';
        renderSaved(items);
    } catch (e) {
        statusEl.innerHTML = `Could not load saved scholarships (${esc(e.message)}). <button type="button" class="btn btn-secondary" onclick="window.location.reload()">Retry</button>`;
    }
}

function renderSaved(items) {
    if (!items.length) {
        gridEl.innerHTML = `
            <div class="empty-state" style="grid-column:1/-1;background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);padding:1.5rem;text-align:center;">
                <p>You haven't saved any scholarships yet. Explore scholarships and save the ones you're interested in to track their deadlines.</p>
                <div style="display:flex;gap:0.75rem;justify-content:center;margin-top:0.75rem;">
                    <a class="btn btn-primary" href="index.html">Find Scholarships</a>
                    <a class="btn btn-secondary" href="browse.html">Browse All</a>
                </div>
            </div>`;
        return;
    }

    gridEl.innerHTML = items.map(s => `
        <article class="browse-card">
            <div class="browse-card-head">
                <div>
                    <h3 class="browse-title">${esc(s.name)}</h3>
                    <p class="browse-provider">${esc(s.providerName)}</p>
                </div>
                <span class="badge">${esc(s.applicationStatus || 'UNKNOWN')}</span>
            </div>
            <p class="browse-benefit">${esc(s.benefitText || s.amountText || 'See official portal for benefit details.')}</p>
            <p class="browse-meta">
                Deadline: <strong>${esc(fmtDate(s.applicationDeadline))}</strong><br>
                Saved on: ${esc(String(s.savedAt || '').slice(0, 10))}
            </p>
            <div class="browse-actions" style="display:flex;flex-wrap:wrap;gap:0.5rem;margin-top:0.75rem;">
                <button class="btn btn-primary" type="button" onclick="openDetails(${s.id})">View Details</button>
                <button class="btn btn-secondary" type="button" onclick="removeSaved(${s.id})">Remove</button>
            </div>
        </article>
    `).join('');
}

window.removeSaved = async function (id) {
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/saved-scholarships/${id}`, {
            method: 'DELETE',
            headers: authHeaders()
        }, 20000);
        if (res.status === 401) {
            localStorage.removeItem('scholarship_token');
            localStorage.removeItem('scholarship_user');
            window.location.replace('auth.html');
            return;
        }
        loadSaved();
    } catch (e) {
        statusEl.textContent = `Could not remove scholarship (${e.message}).`;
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

loadSaved();
