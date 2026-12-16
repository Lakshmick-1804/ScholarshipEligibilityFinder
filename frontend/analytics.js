/* =====================================================================
   Scholarship Eligibility Finder — Analytics page
   File: frontend/analytics.js

   Reads GET /api/analytics. Every number is produced by SQL on the
   server; this file only draws it.
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || ((window.location.hostname === "localhost" ||
         window.location.hostname === "127.0.0.1")
        ? "http://localhost:8080/api"
        : `http://${window.location.hostname}:8080/api`);

const els = {
    status: document.getElementById("analytics-status"),
    stats: document.getElementById("stat-grid"),
    levels: document.getElementById("chart-levels"),
    appStatus: document.getElementById("chart-status"),
    verification: document.getElementById("chart-verification"),
    government: document.getElementById("chart-government"),
    providerType: document.getElementById("chart-provider-type"),
    scholarshipType: document.getElementById("chart-scholarship-type"),
    income: document.getElementById("chart-income"),
    topProviders: document.getElementById("chart-top-providers"),
    categories: document.getElementById("chart-categories"),
    deadlines: document.querySelector("#table-deadlines tbody"),
    verified: document.querySelector("#table-verified tbody"),
    coverage: document.querySelector("#table-coverage tbody")
};

loadAnalytics();

async function loadAnalytics() {
    els.status.textContent = "Loading live figures…";

    try {
        const data = await window.SEF.cachedJson("sef_analytics_v1", 300000, async () => {
            const response = await window.SEF.fetchWithTimeout(
                `${API_BASE}/analytics`,
                {},
                35000,
                () => { els.status.textContent = "Connecting to server (may take a few seconds if waking up)…"; }
            );
            if (!response.ok) {
                throw new Error(`HTTP ${response.status}`);
            }
            return response.json();
        });

        els.status.textContent = "";
        renderStats(data);
        renderCharts(data);
        renderDeadlines(data.upcomingDeadlines || []);
        renderRecentVerification(data.mostRecentVerification || []);
        renderCoverage(data.classCoverage || []);
    } catch (error) {
        els.status.textContent =
            `Could not load analytics (${error.message}). Is the backend running?`;
    }
}

/* ---------------------------------------------------------------------
   TOP SUMMARY CARDS
   --------------------------------------------------------------------- */
function renderStats(data) {
    const totals = data.totals || {};

    const openNow = number(totals.openNow);
    const datedDeadlines = number(data.openWithDatedDeadline);
    const roundTheYear = Math.max(0, openNow - datedDeadlines);

    const cards = [
        {
            label: "Scholarships",
            value: number(totals.scholarships),
            note: "active catalogue records"
        },
        {
            label: "Providers",
            value: number(totals.providers),
            note: "distinct organisations"
        },
        {
            label: "Open now",
            value: openNow,
            note: `${datedDeadlines} dated · ${roundTheYear} round-the-year`
        },
        {
            label: "Government",
            value: number(totals.government),
            note: `${number(totals.private)} private`
        },
        {
            label: "Verified",
            value: number(totals.verified),
            note: `${number(totals.toBeReverified)} to be re-verified`
        },
        {
            label: "Official sources",
            value: number(totals.officialSources),
            note: "distinct source codes linked"
        },
        {
            label: "Numeric benefit avg",
            value: data.benefitStats && data.benefitStats.avgMaxAmount ? `₹${number(data.benefitStats.avgMaxAmount)}` : "—",
            note: data.benefitStats ? `MIN ₹${number(data.benefitStats.minAmount)} · MAX ₹${number(data.benefitStats.maxAmount)} (${number(data.benefitStats.numericCount)} schemes)` : ""
        }
    ];

    els.stats.innerHTML = cards.map(function (card) {
        return `<div class="stat-card">
            <p class="stat-label">${escapeHtml(card.label)}</p>
            <p class="stat-value">${escapeHtml(card.value)}</p>
            <p class="stat-note">${escapeHtml(card.note)}</p>
        </div>`;
    }).join("");
}

/* ---------------------------------------------------------------------
   HORIZONTAL BAR CHARTS
   --------------------------------------------------------------------- */
function renderCharts(data) {
    renderBars(els.levels, data.byLevel || [],
        row => row.levelName,
        row => row.scholarshipCount,
        () => "");

    renderBars(els.appStatus, data.byApplicationStatus || [],
        row => applicationStatusLabel(row.applicationStatus),
        row => row.scholarshipCount,
        row => {
            const status = (row.applicationStatus || "").toUpperCase();
            if (status === "OPEN") return "is-green";
            if (status === "CLOSED") return "is-red";
            if (status === "UNKNOWN") return "is-amber";
            return "";
        });

    renderBars(els.verification, data.byVerificationStatus || [],
        row => verificationLabel(row.verificationStatus),
        row => row.scholarshipCount,
        row => {
            const status = (row.verificationStatus || "").toUpperCase();
            if (status === "VERIFIED") return "is-green";
            if (status === "TO_BE_REVERIFIED") return "is-amber";
            if (status === "NOT_CONFIRMED") return "is-red";
            return "";
        });

    renderBars(els.government, data.byGovernmentCategory || [],
        row => governmentLabel(row.governmentCategory),
        row => row.scholarshipCount,
        row => (row.governmentCategory || "").toUpperCase() === "GOVERNMENT"
            ? "is-green" : "");

    renderBars(els.providerType, data.byProviderType || [],
        row => providerTypeLabel(row.providerType),
        row => row.scholarshipCount,
        () => "");

    renderBars(els.scholarshipType, data.byScholarshipType || [],
        row => row.scholarshipType || "Not stated",
        row => row.scholarshipCount,
        () => "is-amber");

    renderBars(els.income, data.incomeBuckets || [],
        row => row.incomeBucket || "Not stated",
        row => row.scholarshipCount,
        () => "");

    renderBars(els.topProviders, data.topProviders || [],
        row => row.providerName,
        row => row.scholarshipCount,
        () => "");

    renderBars(els.categories, data.byCategory || [],
        row => row.categoryName,
        row => row.scholarshipCount,
        () => "");
}

function renderBars(container, rows, labelOf, valueOf, colorOf) {
    if (!container) {
        return;
    }

    if (!rows || rows.length === 0) {
        container.innerHTML = `<p class="chart-sub">No data yet.</p>`;
        return;
    }

    const max = Math.max.apply(null, rows.map(function (row) {
        return number(valueOf(row));
    }).concat(1));

    container.innerHTML = rows.map(function (row) {
        const value = number(valueOf(row));
        const percent = max > 0 ? Math.round((value / max) * 100) : 0;
        const color = colorOf(row) || "";

        return `<div class="bar-row">
            <span class="bar-label" title="${escapeHtml(labelOf(row))}">
                ${escapeHtml(labelOf(row))}
            </span>
            <span class="bar-track">
                <span class="bar-fill ${escapeHtml(color)}"
                      style="width: ${percent}%"></span>
            </span>
            <span class="bar-value">${escapeHtml(value)}</span>
        </div>`;
    }).join("");
}

/* ---------------------------------------------------------------------
   TABLES
   --------------------------------------------------------------------- */
function renderDeadlines(rows) {
    const body = els.deadlines;

    if (!rows.length) {
        body.innerHTML = `<tr><td colspan="4">No confirmed future deadlines.</td></tr>`;
        return;
    }

    body.innerHTML = rows.map(function (row) {
        return `<tr>
            <td>${escapeHtml(row.name)}</td>
            <td>${escapeHtml(row.providerName || "")}</td>
            <td>${escapeHtml(formatDate(row.applicationDeadline))}</td>
            <td><span class="tag tag-verify">${escapeHtml(verificationLabel(row.verificationStatus))}</span></td>
        </tr>`;
    }).join("");
}

function renderRecentVerification(rows) {
    const body = els.verified;

    if (!rows.length) {
        body.innerHTML = `<tr><td colspan="3">No verification dates stored yet.</td></tr>`;
        return;
    }

    body.innerHTML = rows.map(function (row) {
        return `<tr>
            <td>${escapeHtml(row.name)}</td>
            <td>${escapeHtml(formatDate(row.lastVerifiedDate))}</td>
            <td>${escapeHtml(verificationLabel(row.verificationStatus))}</td>
        </tr>`;
    }).join("");
}

function renderCoverage(rows) {
    const body = els.coverage;

    if (!rows.length) {
        body.innerHTML = `<tr><td colspan="3">No coverage data yet.</td></tr>`;
        return;
    }

    body.innerHTML = rows.map(function (row) {
        const names = row.scholarshipNames
            ? String(row.scholarshipNames).split(" | ").join(", ")
            : "—";
        return `<tr>
            <td>${escapeHtml(row.levelName)}</td>
            <td>${escapeHtml(number(row.scholarshipCount))}</td>
            <td>${escapeHtml(names)}</td>
        </tr>`;
    }).join("");
}

/* ---------------------------------------------------------------------
   LABELS + FORMATTERS
   --------------------------------------------------------------------- */
function verificationLabel(status) {
    const labels = {
        VERIFIED: "Verified",
        TO_BE_REVERIFIED: "To be re-verified",
        NOT_CONFIRMED: "Not confirmed",
        ARCHIVED: "Archived"
    };
    return labels[(status || "").toUpperCase()] || "Not confirmed";
}

function applicationStatusLabel(status) {
    const labels = {
        OPEN: "Applications open",
        CLOSED: "Applications closed",
        UPCOMING: "Opening soon",
        UNKNOWN: "Status not confirmed"
    };
    return labels[(status || "").toUpperCase()] || "Status not confirmed";
}

function governmentLabel(value) {
    const labels = {
        GOVERNMENT: "Government",
        PRIVATE: "Private",
        NOT_CLASSIFIED: "Not classified"
    };
    return labels[(value || "").toUpperCase()] || value || "Not classified";
}

function providerTypeLabel(value) {
    const labels = {
        CENTRAL: "Central government",
        STATE: "State government",
        PRIVATE: "Private / corporate",
        NGO: "NGO / foundation",
        OTHER: "Other"
    };
    return labels[(value || "").toUpperCase()] || value || "Other";
}

const MONTH_NAMES = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
];

function formatDate(isoDate) {
    if (!isoDate) {
        return "";
    }

    /* Accept "2026-10-31", "2026-10-31T00:00:00+05:30" and [2026,10,31]. */
    let text;
    if (Array.isArray(isoDate)) {
        text = isoDate.slice(0, 3).join("-");
    } else {
        text = String(isoDate).trim().slice(0, 10);
    }

    const parts = text.split("-");
    if (parts.length !== 3) {
        return String(isoDate);
    }
    const year = Number(parts[0]);
    const month = Number(parts[1]);
    const day = Number(parts[2]);
    if (!year || !month || month < 1 || month > 12) {
        return String(isoDate);
    }
    return `${day} ${MONTH_NAMES[month - 1]} ${year}`;
}

function number(value) {
    if (value === null || value === undefined || value === "") {
        return 0;
    }
    return Number(value) || 0;
}

function escapeHtml(value) {
    return String(value == null ? "" : value)
        .replaceAll("&", "&amp;")
        .replaceAll("<", "&lt;")
        .replaceAll(">", "&gt;")
        .replaceAll('"', "&quot;")
        .replaceAll("'", "&#39;");
}
