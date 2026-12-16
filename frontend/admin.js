const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const token = localStorage.getItem('scholarship_token');
if (!token) window.location.replace('auth.html');

const statusEl = document.getElementById('admin-status');
const contentEl = document.getElementById('admin-content');
const tbodyEl = document.getElementById('admin-tbody');
const updateSelectEl = document.getElementById('u-id');

function headers() {
    return { 'Content-Type': 'application/json', 'Authorization': `Bearer ${token}` };
}

function esc(v) {
    if (v === null || v === undefined) return '';
    return window.SEF.escapeHtml(v);
}

async function parseJsonSafe(res) {
    try {
        return await res.json();
    } catch {
        return {};
    }
}

function handleUnauthorized() {
    localStorage.removeItem('scholarship_token');
    localStorage.removeItem('scholarship_user');
    window.location.replace('auth.html');
}

async function loadAdmin() {
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/admin/overview`, { headers: headers() }, 35000);
        if (res.status === 401) {
            handleUnauthorized();
            return;
        }
        if (res.status === 403) {
            statusEl.textContent = 'Access denied: Admin role required. Students cannot access admin operations.';
            return;
        }
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        statusEl.textContent = '';
        contentEl.hidden = false;
        const rows = data.scholarships || [];
        updateSelectEl.innerHTML = rows.map(r => `<option value="${r.id}">#${r.id} - ${esc(r.name)}</option>`).join('');
        tbodyEl.innerHTML = rows.map(r => `
            <tr>
                <td>${r.id}</td>
                <td>${esc(r.name)}</td>
                <td>${esc(r.providerName)}</td>
                <td>${esc(r.applicationStatus)}</td>
                <td>${esc(r.applicationDeadline ? (window.SEF.formatDate(r.applicationDeadline) || r.applicationDeadline) : '—')}</td>
                <td>${esc(r.verificationStatus)}</td>
                <td><button class="btn btn-secondary" type="button" onclick="archiveRow(${r.id})">Archive</button></td>
            </tr>
        `).join('');
    } catch (e) {
        statusEl.textContent = `Error: ${e.message}`;
    }
}

document.getElementById('add-scholarship-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    statusEl.textContent = 'Saving scholarship…';
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/admin/scholarships`, {
            method: 'POST',
            headers: headers(),
            body: JSON.stringify({
                name: document.getElementById('s-name').value,
                providerName: document.getElementById('s-provider').value,
                governmentCategory: document.getElementById('s-gov').value,
                description: document.getElementById('s-desc').value,
                benefitText: document.getElementById('s-benefit').value,
                applicationStatus: document.getElementById('s-app-status').value,
                applicationDeadline: document.getElementById('s-deadline').value || null,
                applicationUrl: document.getElementById('s-url').value || null
            })
        }, 25000);
        if (res.status === 401) { handleUnauthorized(); return; }
        const out = await parseJsonSafe(res);
        statusEl.textContent = out.message || (res.ok ? 'Scholarship created.' : `HTTP ${res.status}`);
        if (res.ok) {
            e.target.reset();
            loadAdmin();
        }
    } catch (err) {
        statusEl.textContent = `Error: ${err.message}`;
    }
});

document.getElementById('update-scholarship-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const id = updateSelectEl.value;
    statusEl.textContent = 'Updating scholarship…';
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/admin/scholarships/${id}`, {
            method: 'PUT',
            headers: headers(),
            body: JSON.stringify({
                applicationStatus: document.getElementById('u-app-status').value,
                applicationDeadline: document.getElementById('u-deadline').value || null,
                verificationStatus: document.getElementById('u-ver-status').value,
                verificationNote: document.getElementById('u-note').value
            })
        }, 25000);
        if (res.status === 401) { handleUnauthorized(); return; }
        const out = await parseJsonSafe(res);
        statusEl.textContent = out.message || (res.ok ? 'Scholarship updated.' : `HTTP ${res.status}`);
        if (res.ok) loadAdmin();
    } catch (err) {
        statusEl.textContent = `Error: ${err.message}`;
    }
});

window.archiveRow = async function (id) {
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/admin/scholarships/${id}`, {
            method: 'DELETE',
            headers: headers()
        }, 25000);
        if (res.status === 401) { handleUnauthorized(); return; }
        const out = await parseJsonSafe(res);
        statusEl.textContent = out.message || (res.ok ? 'Archived.' : `HTTP ${res.status}`);
        if (res.ok) loadAdmin();
    } catch (err) {
        statusEl.textContent = `Error: ${err.message}`;
    }
};

loadAdmin();
