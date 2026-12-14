const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? 'http://localhost:8080/api'
        : `http://${window.location.hostname}:8080/api`);

const s1 = document.getElementById('cmp-1');
const s2 = document.getElementById('cmp-2');
const s3 = document.getElementById('cmp-3');
const statusEl = document.getElementById('cmp-status');
const resultEl = document.getElementById('cmp-result');

function esc(v) {
    if (v === null || v === undefined) return '—';
    return String(v).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

async function init() {
    statusEl.textContent = 'Loading scholarship list…';
    try {
        const res = await fetch(`${API_BASE}/scholarships?size=100`);
        const data = await res.json();
        const items = data.items || data.content || data || [];
        const opts = items.map(x => `<option value="${x.id}">${esc(x.name)}</option>`).join('');
        s1.innerHTML = opts;
        s2.innerHTML = opts;
        s3.innerHTML = `<option value="">-- None --</option>${opts}`;
        if (items.length >= 2) {
            s1.value = items[0].id;
            s2.value = items[1].id;
            runCompare();
        } else {
            statusEl.textContent = 'Not enough scholarships to compare.';
        }
    } catch (e) {
        statusEl.textContent = `Could not load scholarships (${e.message}).`;
    }
}

async function runCompare() {
    const ids = [s1.value, s2.value, s3.value].filter(Boolean);
    if (ids.length < 2) {
        statusEl.textContent = 'Please select at least 2 scholarships.';
        return;
    }
    statusEl.textContent = 'Comparing from MySQL…';
    try {
        const res = await fetch(`${API_BASE}/scholarships/compare?ids=${encodeURIComponent(ids.join(','))}`);
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const rows = await res.json();
        statusEl.textContent = '';
        renderTable(rows);
    } catch (e) {
        statusEl.textContent = `Comparison failed (${e.message}).`;
    }
}

function renderTable(rows) {
    if (!rows.length) {
        resultEl.innerHTML = '';
        return;
    }
    const fields = [
        ['Scholarship Name', r => `<strong>${esc(r.name)}</strong>`],
        ['Provider', r => esc(r.providerName)],
        ['Type', r => esc(r.governmentCategory)],
        ['Benefits', r => esc(r.benefitText || r.amountText)],
        ['Income Limit', r => esc(r.incomeLimitText)],
        ['Marks Requirement', r => esc(r.marksLimitText)],
        ['Education Levels', r => esc(r.levels)],
        ['Categories', r => esc(r.categories)],
        ['Required Documents', r => esc(r.documents)],
        ['Application Status', r => esc(r.applicationStatus)],
        ['Deadline', r => esc(r.applicationDeadline || 'Not confirmed')],
        ['Verification', r => esc(r.verificationStatus)],
        ['Official Link', r => r.applicationUrl ? `<a href="${esc(r.applicationUrl)}" target="_blank" rel="noopener">Open Portal</a>` : '—']
    ];
    resultEl.innerHTML = `<table class="cmp-table"><tbody>${
        fields.map(([label, fn]) => `<tr><th>${label}</th>${rows.map(r => `<td>${fn(r)}</td>`).join('')}</tr>`).join('')
    }</tbody></table>`;
}

document.getElementById('cmp-btn').addEventListener('click', runCompare);
init();
