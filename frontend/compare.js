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
    if (v === null || v === undefined || String(v).trim() === '') return '—';
    return window.SEF.escapeHtml(v);
}

function formatDeadline(value) {
    if (!value) return 'Not confirmed';
    return window.SEF.formatDate(value) || String(value);
}

async function fetchScholarshipList() {
    const onSlow = () => {
        statusEl.textContent = 'Connecting to server (may take a few seconds if waking up)…';
    };

    const optRes = await window.SEF.fetchWithTimeout(
        `${API_BASE}/scholarships/options`,
        {},
        35000,
        onSlow
    );

    if (optRes.ok) {
        const list = await optRes.json();
        if (Array.isArray(list)) return { items: list, cacheTtl: 600000 };
    }

    // Compatibility fallback if the deployed backend doesn't yet expose /scholarships/options
    // (older backend routes /scholarships/options to /{id} and returns 400, or 404).
    if (optRes.status === 400 || optRes.status === 404) {
        const listRes = await window.SEF.fetchWithTimeout(
            `${API_BASE}/scholarships?size=100`,
            {},
            35000,
            onSlow
        );
        if (!listRes.ok) {
            throw new Error(`HTTP ${listRes.status}`);
        }
        const data = await listRes.json();
        const items = data.items || data.content || (Array.isArray(data) ? data : []);
        return { items, cacheTtl: 60000 };
    }

    throw new Error(`HTTP ${optRes.status}`);
}

async function init() {
    statusEl.textContent = 'Loading scholarship list…';
    try {
        let items = null;
        try {
            const raw = sessionStorage.getItem('sef_cmp_options_v2');
            if (raw) {
                const parsed = JSON.parse(raw);
                if (parsed && (Date.now() - parsed.ts) < (parsed.ttl || 600000) && Array.isArray(parsed.data)) {
                    items = parsed.data;
                }
            }
        } catch {}

        if (!items) {
            const fetched = await fetchScholarshipList();
            items = fetched.items;
            try {
                sessionStorage.setItem('sef_cmp_options_v2', JSON.stringify({
                    ts: Date.now(),
                    ttl: fetched.cacheTtl,
                    data: items
                }));
            } catch {}
        }

        const opts = (items || []).map(x => `<option value="${esc(x.id)}">${esc(x.name)}</option>`).join('');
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
        statusEl.innerHTML = `Could not load scholarships (${esc(e.message)}). <button type="button" class="btn btn-secondary" onclick="window.location.reload()">Retry</button>`;
    }
}

async function runCompare() {
    const rawIds = [s1.value, s2.value, s3.value].filter(Boolean);
    const ids = [...new Set(rawIds)];
    if (ids.length < 2) {
        statusEl.textContent = 'Please select at least 2 different scholarships.';
        resultEl.innerHTML = '';
        return;
    }
    statusEl.textContent = 'Comparing from MySQL…';
    try {
        const res = await window.SEF.fetchWithTimeout(
            `${API_BASE}/scholarships/compare?ids=${encodeURIComponent(ids.join(','))}`,
            {},
            35000,
            () => { statusEl.textContent = 'Fetching comparison data from server…'; }
        );
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const rows = await res.json();
        statusEl.textContent = '';
        renderTable(rows);
    } catch (e) {
        statusEl.textContent = `Comparison failed (${e.message}).`;
    }
}

function renderTable(rows) {
    if (!rows || !rows.length) {
        resultEl.innerHTML = '';
        return;
    }
    const fields = [
        ['Scholarship Name', r => `<strong>${esc(r.name)}</strong>`],
        ['Provider', r => esc(r.providerName)],
        ['Type', r => esc(r.governmentCategory)],
        ['Benefits', r => esc(r.benefitText || r.amountText)],
        ['Eligibility Criteria', r => esc(r.eligibilityText || r.description)],
        ['Income Limit', r => esc(r.incomeLimitText)],
        ['Marks Requirement', r => esc(r.marksLimitText)],
        ['Education Levels', r => esc(r.levels)],
        ['Categories', r => esc(r.categories)],
        ['Required Documents', r => esc(r.documents)],
        ['Application Status', r => esc(r.applicationStatus)],
        ['Deadline', r => esc(formatDeadline(r.applicationDeadline))],
        ['Renewal', r => esc(r.renewalAvailable)],
        ['Verification', r => esc(r.verificationStatus)],
        ['Official Link', r => {
            const url = window.SEF.safeUrl(r.applicationUrl);
            return url ? `<a href="${esc(url)}" target="_blank" rel="noopener noreferrer">Open Portal ↗</a>` : '—';
        }]
    ];

    const thead = `<thead><tr><th>Field</th>${rows.map((r, i) => `<th>Scholarship ${i + 1}: ${esc(r.name)}</th>`).join('')}</tr></thead>`;
    const tbody = `<tbody>${
        fields.map(([label, fn]) => `<tr><th scope="row">${esc(label)}</th>${rows.map(r => `<td>${fn(r)}</td>`).join('')}</tr>`).join('')
    }</tbody>`;

    resultEl.innerHTML = `<table class="cmp-table">${thead}${tbody}</table>`;
}

document.getElementById('cmp-btn').addEventListener('click', runCompare);
init();
