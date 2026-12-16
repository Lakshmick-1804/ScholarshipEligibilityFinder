/* =====================================================================
   Scholarship Eligibility Finder — Browse page
   File: frontend/browse.js

   Talks to:
     GET /api/meta            -> filter options
     GET /api/scholarships    -> filtered, paginated catalogue
     GET /api/scholarships/id -> one full record for the modal

   Everything shown here comes from MySQL. Nothing is hard-coded.
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || ((window.location.hostname === "localhost" ||
         window.location.hostname === "127.0.0.1")
        ? "http://localhost:8080/api"
        : `http://${window.location.hostname}:8080/api`);

const PAGE_SIZE = 12;

const state = {
    page: 1,
    total: 0,
    totalPages: 0,
    savedIds: new Set()
};

const els = {
    form: document.getElementById("browse-filters"),
    q: document.getElementById("filter-q"),
    level: document.getElementById("filter-level"),
    category: document.getElementById("filter-category"),
    route: document.getElementById("filter-route"),
    status: document.getElementById("filter-status"),
    verification: document.getElementById("filter-verification"),
    government: document.getElementById("filter-government"),
    reset: document.getElementById("browse-reset"),
    statusText: document.getElementById("browse-status"),
    results: document.getElementById("browse-results"),
    pagination: document.getElementById("browse-pagination"),
    modal: document.getElementById("detail-modal"),
    modalBox: document.getElementById("modal-box"),
    modalLogo: document.getElementById("modal-logo"),
    modalTitle: document.getElementById("modal-title"),
    modalProvider: document.getElementById("modal-provider"),
    modalBody: document.getElementById("modal-body"),
    modalFooter: document.getElementById("modal-footer"),
    modalClose: document.getElementById("modal-close")
};

init();

async function init() {
    bindEvents();
    await Promise.all([loadSavedIds(), loadMeta(), loadResults()]);
    const openId = new URLSearchParams(window.location.search).get("id");
    if (openId) {
        openDetails(Number(openId));
    }
}

async function loadSavedIds() {
    const token = localStorage.getItem("scholarship_token");
    if (!token) return;
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/saved-scholarships/ids`, {
            headers: { Authorization: `Bearer ${token}` }
        }, 20000);
        if (res.ok) {
            const ids = await res.json();
            ids.forEach(id => state.savedIds.add(Number(id)));
            document.querySelectorAll(".btn-save-sch[data-save-id]").forEach(el => {
                const sid = Number(el.dataset.saveId);
                el.textContent = state.savedIds.has(sid) ? "Saved ✓" : "Save Scholarship";
            });
        }
    } catch {}
}

document.addEventListener("click", async function (event) {
    const btn = event.target.closest(".btn-save-sch");
    if (!btn) return;
    const token = localStorage.getItem("scholarship_token");
    if (!token) {
        window.location.href = "auth.html";
        return;
    }
    const id = Number(btn.dataset.saveId);
    const isSaved = state.savedIds.has(id);
    btn.disabled = true;
    try {
        const res = await window.SEF.fetchWithTimeout(`${API_BASE}/saved-scholarships/${id}`, {
            method: isSaved ? "DELETE" : "POST",
            headers: { Authorization: `Bearer ${token}` }
        }, 20000);
        if (res.status === 401) {
            localStorage.removeItem("scholarship_token");
            localStorage.removeItem("scholarship_user");
            window.location.replace("auth.html");
            return;
        }
        if (res.ok) {
            if (isSaved) state.savedIds.delete(id);
            else state.savedIds.add(id);
            document.querySelectorAll(`.btn-save-sch[data-save-id="${id}"]`).forEach(el => {
                el.textContent = state.savedIds.has(id) ? "Saved ✓" : "Save Scholarship";
            });
        }
    } finally {
        btn.disabled = false;
    }
});

function bindEvents() {
    els.form.addEventListener("submit", function (event) {
        event.preventDefault();
        state.page = 1;
        loadResults();
    });

    els.reset.addEventListener("click", function () {
        els.form.reset();
        state.page = 1;
        loadResults();
    });

    els.modalClose.addEventListener("click", closeModal);
    els.modal.addEventListener("click", function (event) {
        if (event.target === els.modal) {
            closeModal();
        }
    });
    document.addEventListener("keydown", function (event) {
        if (event.key === "Escape" && !els.modal.hidden) {
            closeModal();
        }
    });
}

/* ---------------------------------------------------------------------
   FILTER OPTIONS
   --------------------------------------------------------------------- */
async function loadMeta() {
    try {
        const meta = await window.SEF.cachedJson("sef_meta_v1", 600000, async () => {
            const response = await window.SEF.fetchWithTimeout(`${API_BASE}/meta`, {}, 35000);
            if (!response.ok) {
                throw new Error(`HTTP ${response.status}`);
            }
            return response.json();
        });

        setOptions(els.level, "All levels",
            meta.levels || [], "id", "displayName");

        setOptions(els.category, "All categories",
            meta.categories || [], "name", "name");

        setOptions(els.route, "Any route",
            meta.admissionRoutes || [], "code", "name");

        setOptions(els.status, "Any status",
            (meta.applicationStatuses || []).map(function (row) {
                return {
                    value: row.applicationStatus,
                    label: applicationStatusLabel(row.applicationStatus)
                };
            }), "value", "label");

        setOptions(els.verification, "Any verification",
            (meta.verificationStatuses || []).map(function (row) {
                return {
                    value: row.verificationStatus,
                    label: verificationLabel(row.verificationStatus)
                };
            }), "value", "label");

    } catch (error) {
        els.statusText.textContent =
            "Could not load filter options. Is the backend running?";
    }
}

function setOptions(select, placeholder, items, valueKey, labelKey) {
    const current = select.value;

    let html = `<option value="">${escapeHtml(placeholder)}</option>`;
    html += items.map(function (item) {
        const value = item[valueKey];
        const label = item[labelKey];
        if (value === null || value === undefined || value === "") {
            return "";
        }
        return `<option value="${escapeHtml(String(value))}">` +
               `${escapeHtml(String(label == null ? value : label))}</option>`;
    }).join("");

    select.innerHTML = html;

    const canRestore = Array.from(select.options).some(function (option) {
        return option.value === current;
    });
    if (canRestore) {
        select.value = current;
    }
}

/* ---------------------------------------------------------------------
   LOAD + RENDER RESULTS
   --------------------------------------------------------------------- */
async function loadResults() {
    els.statusText.textContent = "Loading…";
    els.results.innerHTML = "";

    const params = new URLSearchParams();
    addParam(params, "q", els.q.value.trim());
    addParam(params, "levelId", els.level.value);
    addParam(params, "category", els.category.value);
    addParam(params, "admissionRoute", els.route.value);
    addParam(params, "applicationStatus", els.status.value);
    addParam(params, "verificationStatus", els.verification.value);
    addParam(params, "governmentCategory", els.government.value);
    params.set("page", String(state.page));
    params.set("size", String(PAGE_SIZE));

    try {
        const response = await window.SEF.fetchWithTimeout(
            `${API_BASE}/scholarships?${params.toString()}`,
            {},
            35000,
            () => { els.statusText.textContent = "Connecting to server (may take a few seconds if waking up)…"; }
        );
        if (!response.ok) {
            throw new Error(`HTTP ${response.status}`);
        }
        const data = await response.json();

        state.total = data.total || 0;
        state.totalPages = data.totalPages || 0;
        state.page = data.page || 1;

        if (!data.items || data.items.length === 0) {
            els.statusText.textContent = "0 scholarships match these filters";
            els.results.innerHTML = `
                <div class="result-empty" style="grid-column: 1 / -1;">
                    <span class="result-empty-icon" aria-hidden="true">🔎</span>
                    <h3>No scholarships match these filters</h3>
                    <p>
                        Try removing a filter or choosing “All levels”. This catalogue
                        only contains records whose official source is stored.
                    </p>
                </div>
            `;
            els.pagination.hidden = true;
            return;
        }

        const first = (state.page - 1) * PAGE_SIZE + 1;
        const last = Math.min(state.page * PAGE_SIZE, state.total);
        els.statusText.textContent =
            `Showing ${first}–${last} of ${state.total} scholarships`;

        els.results.innerHTML = "";
        data.items.forEach(function (item) {
            els.results.appendChild(buildCatalogueCard(item));
        });

        renderPagination();
    } catch (error) {
        els.statusText.textContent = "Could not load scholarships.";
        els.results.innerHTML = `
            <div class="result-empty" style="grid-column: 1 / -1;">
                <span class="result-empty-icon" aria-hidden="true">⚠️</span>
                <h3>The catalogue could not be loaded</h3>
                <p>${escapeHtml(error.message)}. Please make sure the backend is running.</p>
            </div>
        `;
        els.pagination.hidden = true;
    }
}

function addParam(params, key, value) {
    if (value !== null && value !== undefined && String(value).trim() !== "") {
        params.set(key, String(value).trim());
    }
}

function buildCatalogueCard(item) {
    const card = document.createElement("article");
    card.className = "catalogue-card " + (
        item.verificationStatus === "TO_BE_REVERIFIED" ? "card-not-eligible" : ""
    );

    const logoHtml = item.logoUrl
        ? `<img class="card-logo" src="${escapeHtml(item.logoUrl)}"
                alt="${escapeHtml(item.name)} logo"
                onerror="this.style.display='none'">`
        : `<div class="card-logo-placeholder" aria-hidden="true">🏛️</div>`;

    const govTag = item.governmentCategory
        ? `<span class="tag">${escapeHtml(
            item.governmentCategory === "GOVERNMENT" ? "Government" : "Private"
        )}</span>`
        : "";

    const verifyTag = item.verificationStatus
        ? `<span class="tag tag-verify">${escapeHtml(verificationLabel(item.verificationStatus))}</span>`
        : "";

    const statusTag = item.applicationStatus
        ? `<span class="tag">${escapeHtml(applicationStatusLabel(item.applicationStatus))}</span>`
        : "";

    const levels = item.levels || "Level not linked";
    const categories = item.categories || "No category restriction stored";
    const amount = item.amountText || "Amount not stated";
    const income = item.incomeLimitText || "Income limit not stated";

    const deadline = item.applicationDeadline
        ? `Deadline: ${formatDate(item.applicationDeadline)}`
        : "Deadline not confirmed";

    const safeApply = safeUrl(item.applicationUrl);
    const applyHtml = (item.applicationStatus === "OPEN" && safeApply)
        ? `<a class="btn btn-primary btn-apply"
                href="${escapeHtml(safeApply)}"
                target="_blank" rel="noopener noreferrer">
                Apply Now ↗
           </a>`
        : "";

    card.innerHTML = `
        <header class="catalogue-head">
            ${logoHtml}
            <div class="card-head-text">
                <h3 class="catalogue-name">${escapeHtml(item.name)}</h3>
                <p class="catalogue-provider">
                    ${escapeHtml(item.providerName || "Provider not stated")}
                </p>
                <div class="card-tags">${govTag}${verifyTag}${statusTag}</div>
            </div>
        </header>

        <dl class="catalogue-facts">
            <div><strong>Levels:</strong> ${escapeHtml(levels)}</div>
            <div><strong>Categories:</strong> ${escapeHtml(categories)}</div>
            <div><strong>Amount:</strong> ${escapeHtml(amount)}</div>
            <div><strong>Income limit:</strong> ${escapeHtml(income)}</div>
            <div><strong>Dates:</strong> ${escapeHtml(deadline)}</div>
        </dl>

        <footer class="catalogue-foot">
            <button type="button" class="btn btn-secondary btn-details"
                    data-scholarship-id="${item.id}">
                View details
            </button>
            <button type="button" class="btn btn-secondary btn-save-sch"
                    data-save-id="${item.id}">
                ${state.savedIds.has(Number(item.id)) ? "Saved ✓" : "Save Scholarship"}
            </button>
            ${applyHtml}
        </footer>
    `;

    card.querySelector(".btn-details").addEventListener("click", function () {
        openDetails(item.id);
    });

    return card;
}

function renderPagination() {
    const totalPages = state.totalPages;

    if (totalPages <= 1) {
        els.pagination.hidden = true;
        els.pagination.innerHTML = "";
        return;
    }

    els.pagination.hidden = false;
    els.pagination.innerHTML = `
        <button type="button" id="page-prev" ${state.page <= 1 ? "disabled" : ""}>
            ← Previous
        </button>
        <span class="page-info">Page ${state.page} of ${totalPages}</span>
        <button type="button" id="page-next" ${state.page >= totalPages ? "disabled" : ""}>
            Next →
        </button>
    `;

    const prev = document.getElementById("page-prev");
    const next = document.getElementById("page-next");

    if (prev) {
        prev.addEventListener("click", function () {
            if (state.page > 1) {
                state.page -= 1;
                loadResults();
                window.scrollTo({ top: 0, behavior: "smooth" });
            }
        });
    }

    if (next) {
        next.addEventListener("click", function () {
            if (state.page < totalPages) {
                state.page += 1;
                loadResults();
                window.scrollTo({ top: 0, behavior: "smooth" });
            }
        });
    }
}

/* ---------------------------------------------------------------------
   DETAILS MODAL
   --------------------------------------------------------------------- */
async function openDetails(id) {
    els.modal.hidden = false;
    document.body.classList.add("modal-open");
    els.modalBox.focus();

    els.modalTitle.textContent = "Loading…";
    els.modalProvider.textContent = "";
    els.modalLogo.hidden = true;
    els.modalBody.innerHTML = `<p class="modal-text">Loading details…</p>`;
    els.modalFooter.innerHTML = "";

    try {
        const response = await window.SEF.fetchWithTimeout(`${API_BASE}/scholarships/${id}`, {}, 25000);
        if (!response.ok) {
            throw new Error(`HTTP ${response.status}`);
        }
        const item = await response.json();

        els.modalTitle.textContent = item.name || "Scholarship";
        els.modalProvider.textContent = item.providerName || "";

        const logo = safeUrl(item.logoUrl);
        if (logo) {
            els.modalLogo.src = logo;
            els.modalLogo.alt = `${item.name} logo`;
            els.modalLogo.hidden = false;
        } else {
            els.modalLogo.hidden = true;
        }

        els.modalBody.innerHTML = buildDetailsBody(item);
        els.modalFooter.innerHTML = buildDetailsFooter(item);
        bindFooterButtons();
    } catch (error) {
        els.modalTitle.textContent = "Details unavailable";
        els.modalBody.innerHTML = `
            <p class="modal-text">
                Could not load this record (${escapeHtml(error.message)}).
            </p>
        `;
        els.modalFooter.innerHTML = `<button type="button" class="btn btn-secondary"
            id="modal-close-bottom">Close</button>`;
        bindFooterButtons();
    }
}

function buildDetailsBody(item) {
    const sections = [];

    if (item.description) {
        sections.push(sectionHtml(null, `<p class="modal-text">${escapeHtml(item.description)}</p>`));
    }

    const facts = [];
    addFact(facts, "Education levels",
        (item.levels || []).map(function (level) { return level.name; }).join(", "));
    addFact(facts, "Eligible class / stage", item.eligibleClassText);
    addFact(facts, "Fresh entry class", item.freshEntryClass);
    addFact(facts, "Amount", item.amountText || item.benefitText);
    addFact(facts, "Academic year", item.academicYear);
    addFact(facts, "Income limit", item.incomeLimitText);
    addFact(facts, "Marks requirement", item.marksLimitText);
    addFact(facts, "Gender criteria", item.genderCriteria);
    addFact(facts, "Eligible categories", item.eligibleCategoryText);
    addFact(facts, "Admission type", item.admissionTypeText);
    addFact(facts, "Renewal", item.renewalAvailable);
    addFact(facts, "Application status", applicationStatusLabel(item.applicationStatus));
    addFact(facts, "Applications open", item.applicationOpenDate ? formatDate(item.applicationOpenDate) : null);
    addFact(facts, "Deadline", item.applicationDeadline ? formatDate(item.applicationDeadline) : null);
    addFact(facts, "Verification status", verificationLabel(item.verificationStatus));
    addFact(facts, "Information verified", item.lastVerifiedDate ? formatDate(item.lastVerifiedDate) : null);
    addFact(facts, "Record origin", recordOriginLabel(item.recordOrigin));

    if (facts.length) {
        const rows = facts.map(function (pair) {
            return `<tr><th scope="row">${escapeHtml(pair[0])}</th>` +
                   `<td>${escapeHtml(pair[1])}</td></tr>`;
        }).join("");
        sections.push(sectionHtml("Key information",
            `<table class="modal-table"><tbody>${rows}</tbody></table>`));
    }

    if (item.eligibilityText) {
        sections.push(sectionHtml("Eligibility criteria",
            `<p class="modal-text">${escapeHtml(item.eligibilityText)}</p>`));
    }

    if (item.courseEligibility) {
        sections.push(sectionHtml("Eligible courses / streams",
            `<p class="modal-text">${escapeHtml(item.courseEligibility)}</p>`));
    }

    if (item.requiredDocuments) {
        sections.push(sectionHtml("Documents required",
            `<p class="modal-text">${escapeHtml(item.requiredDocuments)}</p>`));
    }

    const noteParts = [];
    if (item.verificationNote) {
        noteParts.push(`<p class="modal-text"><strong>Verification note:</strong> ` +
            `${escapeHtml(item.verificationNote)}</p>`);
    }
    if (item.sourceNotes) {
        noteParts.push(`<p class="modal-text"><strong>Source notes:</strong> ` +
            `${escapeHtml(item.sourceNotes)}</p>`);
    }
    if (item.sourceCode) {
        noteParts.push(`<p class="modal-text"><strong>Source reference:</strong> ` +
            `${escapeHtml(item.sourceCode)}</p>`);
    }
    if (item.officialSource) {
        const srcUrl = safeUrl(item.officialSource.url);
        if (srcUrl) {
            noteParts.push(`<p class="modal-text"><strong>Official source:</strong> ` +
                `<a href="${escapeHtml(srcUrl)}" target="_blank" rel="noopener noreferrer">` +
                `${escapeHtml(item.officialSource.title || srcUrl)} ↗</a></p>`);
        }
        if (item.officialSource.caution) {
            noteParts.push(`<p class="modal-text"><strong>Caution:</strong> ` +
                `${escapeHtml(item.officialSource.caution)}</p>`);
        }
    }
    if (noteParts.length) {
        sections.push(sectionHtml("Source & verification", noteParts.join("")));
    }

    return sections.join("");
}

function buildDetailsFooter(item) {
    const buttons = [];
    const status = (item.applicationStatus || "").toUpperCase();
    const applyUrl = safeUrl(item.applicationUrl);
    const infoUrl = safeUrl(item.infoUrl);
    const notifUrl = safeUrl(item.notificationUrl);

    if (status === "OPEN" && applyUrl) {
        buttons.push(`<a class="btn btn-primary btn-apply"
            href="${escapeHtml(applyUrl)}" target="_blank" rel="noopener noreferrer">
            Apply Now ↗</a>`);
    }

    if (infoUrl) {
        buttons.push(`<a class="btn btn-secondary btn-official"
            href="${escapeHtml(infoUrl)}" target="_blank" rel="noopener noreferrer">
            Official Website ↗</a>`);
    }

    if (notifUrl && notifUrl !== infoUrl) {
        buttons.push(`<a class="btn btn-secondary btn-official"
            href="${escapeHtml(notifUrl)}" target="_blank" rel="noopener noreferrer">
            Official Notification ↗</a>`);
    }

    buttons.push(`<button type="button" class="btn btn-secondary"
        id="modal-close-bottom">Close</button>`);

    return `<div class="modal-footer-buttons">${buttons.join("")}</div>`;
}

function bindFooterButtons() {
    const closeBtn = document.getElementById("modal-close-bottom");
    if (closeBtn) {
        closeBtn.addEventListener("click", closeModal);
    }
}

function closeModal() {
    els.modal.hidden = true;
    document.body.classList.remove("modal-open");
    els.modalLogo.hidden = true;
}

function sectionHtml(heading, content) {
    return `<section class="modal-section">
        ${heading ? `<h3 class="modal-section-title">${escapeHtml(heading)}</h3>` : ""}
        ${content}
    </section>`;
}

function addFact(facts, label, value) {
    if (value !== null && value !== undefined && String(value).trim() !== "") {
        facts.push([label, String(value)]);
    }
}

/* ---------------------------------------------------------------------
   SMALL FORMATTERS
   --------------------------------------------------------------------- */
const MONTH_NAMES = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
];

function formatDate(isoDate) {
    if (!isoDate) {
        return "";
    }

    /* Handle "2026-10-31", "2026-10-31T00:00:00+05:30" and [2026,10,31].
       Only the first ten characters of a string are used so a time suffix
       never produces NaN. */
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

function recordOriginLabel(origin) {
    const labels = {
        CURATED: "Curated (hand-checked)",
        LEGACY_IMPORT: "Imported from workbook",
        SCHOOL_IMPORT: "Imported from school sheet"
    };
    return labels[(origin || "").toUpperCase()] || origin || "";
}

function safeUrl(url) {
    if (!url) {
        return null;
    }
    const trimmed = String(url).trim();
    if (!/^https?:\/\//i.test(trimmed)) {
        return null;
    }
    try {
        const parsed = new URL(trimmed);
        if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
            return null;
        }
        return parsed.href;
    } catch (error) {
        return null;
    }
}

function escapeHtml(value) {
    return String(value == null ? "" : value)
        .replaceAll("&", "&amp;")
        .replaceAll("<", "&lt;")
        .replaceAll(">", "&gt;")
        .replaceAll('"', "&quot;")
        .replaceAll("'", "&#39;");
}
