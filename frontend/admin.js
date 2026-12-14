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
    return String(v).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

async function loadAdmin() {
    try {
        const res = await fetch(`${API_BASE}/admin/overview`, { headers: headers() });
        if (res.status === 401) {
            window.location.replace('auth.html');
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
                <td>${esc(r.applicationDeadline || '—')}</td>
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
    const res = await fetch(`${API_BASE}/admin/scholarships`, {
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
    });
    const out = await res.json();
    statusEl.textContent = out.message || 'Done.';
    if (res.ok) {
        e.target.reset();
        loadAdmin();
    }
});

document.getElementById('update-scholarship-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const id = updateSelectEl.value;
    const res = await fetch(`${API_BASE}/admin/scholarships/${id}`, {
        method: 'PUT',
        headers: headers(),
        body: JSON.stringify({
            applicationStatus: document.getElementById('u-app-status').value,
            applicationDeadline: document.getElementById('u-deadline').value || null,
            verificationStatus: document.getElementById('u-ver-status').value,
            verificationNote: document.getElementById('u-note').value
        })
    });
    const out = await res.json();
    statusEl.textContent = out.message || `HTTP ${res.status}`;
    if (res.ok) loadAdmin();
});

window.archiveRow = async function (id) {
    const res = await fetch(`${API_BASE}/admin/scholarships/${id}`, { method: 'DELETE', headers: headers() });
    const out = await res.json();
    statusEl.textContent = out.message || 'Archived.';
    loadAdmin();
};

loadAdmin();
