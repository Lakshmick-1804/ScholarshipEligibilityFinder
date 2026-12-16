/* =====================================================================
   Scholarship Eligibility Finder - frontend logic
   File: frontend/script.js

   WHAT THIS FILE DOES
     Screen 1  -> load the 16 education levels from the backend and let
                  the student pick one
     Screen 2  -> show only the form fields that matter for that level,
                  load the state list, validate the form, then send the
                  profile to the backend
     Screen 3  -> show what came back (for now a simple list, or a
                  friendly "no matches yet" message)

   Nothing here is hard-coded about individual scholarships - everything
   comes from MySQL through Spring Boot.
   ===================================================================== */

/* The address of our Spring Boot backend. Set window.SCHOLARSHIP_API_BASE
   before loading this file when the API is hosted on another domain. */
const API_BASE = window.SCHOLARSHIP_API_BASE
    || (window.location.hostname === 'localhost' || window.location.hostname === '127.0.0.1'
        ? "http://localhost:8080/api"
        : `http://${window.location.hostname}:8080/api`);

/* Key used to remember the chosen level if the page is refreshed. */
const STORAGE_KEY = "selectedEducationLevelId";

/* ---------------------------------------------------------------------
   ELEMENT LOOKUP
   Collect the elements once instead of searching the page repeatedly.
   --------------------------------------------------------------------- */
const els = {
    screens: {
        level: document.getElementById("screen-level"),
        details: document.getElementById("screen-details"),
        results: document.getElementById("screen-results")
    },
    stepIds: {
        level: "step-1",
        details: "step-2",
        results: "step-3"
    },

    /* Screen 1 */
    grid: document.getElementById("level-grid"),
    status: document.getElementById("load-status"),
    note: document.getElementById("selection-note"),
    continueBtn: document.getElementById("continue-btn"),

    /* Screen 2 */
    form: document.getElementById("details-form"),
    detailsSubtitle: document.getElementById("details-subtitle"),
    selectedLevelValue: document.getElementById("selected-level-value"),
    stateSelect: document.getElementById("state-select"),
    categorySelect: document.getElementById("category-select"),
    incomeSelect: document.getElementById("income-select"),
    genderSelect: document.getElementById("gender-select"),
    instituteTypeSelect: document.getElementById("institute-type-select"),
    marksInput: document.getElementById("marks-input"),
    instituteInput: document.getElementById("institute-input"),
    instituteLabel: document.getElementById("institute-label"),
    admissionRouteSelect: document.getElementById("admission-route-select"),
    courseInput: document.getElementById("course-input"),
    branchInput: document.getElementById("branch-input"),
    freshSelect: document.getElementById("fresh-select"),
    yearSelect: document.getElementById("year-select"),
    fieldMarks: document.getElementById("field-marks"),
    fieldInstitute: document.getElementById("field-institute"),
    fieldCourse: document.getElementById("field-course"),
    fieldBranch: document.getElementById("field-branch"),
    fieldFresh: document.getElementById("field-fresh"),
    fieldYear: document.getElementById("field-year"),
    fieldAdmissionRoute: document.getElementById("field-admission-route"),
    searchBtn: document.getElementById("search-btn"),
    backToLevels: document.getElementById("back-to-levels"),

    /* Screen 3 */
    resultsSubtitle: document.getElementById("results-subtitle"),
    resultsDisclaimer: document.getElementById("results-disclaimer"),
    resultsContent: document.getElementById("results-content"),
    backToDetails: document.getElementById("back-to-details"),
    startOver: document.getElementById("start-over")
};

/* ---------------------------------------------------------------------
   STATE
   --------------------------------------------------------------------- */
let levels = [];        // all levels loaded from the database
let selectedId = null;  // id of the selected level, or null
let statesLoaded = false;
const savedIds = new Set();

/* ---------------------------------------------------------------------
   START-UP
   --------------------------------------------------------------------- */
loadSavedIds();
loadLevels();

async function loadSavedIds() {
    const token = localStorage.getItem("scholarship_token");
    if (!token) return;
    try {
        const res = await fetch(`${API_BASE}/saved-scholarships/ids`, {
            headers: { Authorization: `Bearer ${token}` }
        });
        if (res.ok) {
            const ids = await res.json();
            ids.forEach(id => savedIds.add(Number(id)));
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
    const isSaved = savedIds.has(id);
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
            if (isSaved) savedIds.delete(id);
            else savedIds.add(id);
            document.querySelectorAll(`.btn-save-sch[data-save-id="${id}"]`).forEach(el => {
                el.textContent = savedIds.has(id) ? "Saved ✓" : "Save Scholarship";
            });
        }
    } finally {
        btn.disabled = false;
    }
});

/* ---------------------------------------------------------------------
   SCREEN 1 - LOAD AND RENDER LEVELS
   --------------------------------------------------------------------- */
async function loadLevels() {
    const cacheKey = "sef_levels_v1";
    try {
        const cached = sessionStorage.getItem(cacheKey);
        if (cached) {
            const parsed = JSON.parse(cached);
            if (Date.now() - parsed.ts < 600000 && Array.isArray(parsed.data) && parsed.data.length) {
                levels = parsed.data;
                renderLevels();
                showStatus("");
                restoreSelection();
                return;
            }
        }
    } catch {}

    showStatus("Loading education levels…");

    try {
        const response = await window.SEF.fetchWithTimeout(
            `${API_BASE}/education-levels`,
            {},
            35000,
            function () { showStatus("Waking up server (may take a few seconds)…"); }
        );

        /* fetch() only rejects on network errors. A 404 or 500 is still
           a "successful" response, so we must check .ok ourselves. */
        if (!response.ok) {
            throw new Error(`server returned ${response.status}`);
        }

        levels = await response.json();
        try { sessionStorage.setItem(cacheKey, JSON.stringify({ ts: Date.now(), data: levels })); } catch {}

        if (!Array.isArray(levels) || levels.length === 0) {
            throw new Error("no education levels found");
        }

        renderLevels();
        showStatus("");
        restoreSelection();

    } catch (error) {
        showStatus(
            `Could not load education levels (${error.message}). ` +
            "Please make sure the backend is running.",
            true
        );
        showRetryButton();
        els.continueBtn.disabled = true;
    }
}

function renderLevels() {
    els.grid.innerHTML = ""; // clear any previous cards

    levels.forEach(function (level) {
        const card = document.createElement("button");
        card.type = "button";
        card.className = "level-card";
        card.dataset.id = String(level.id);
        card.setAttribute("aria-pressed", "false");

        card.innerHTML = `
            <span class="level-badge" aria-hidden="true">${badgeFor(level)}</span>
            <span class="level-label">${escapeHtml(level.displayName)}</span>
            <span class="level-hint">${escapeHtml(hintFor(level))}</span>
        `;

        card.addEventListener("click", function () {
            selectLevel(level.id);
        });

        els.grid.appendChild(card);
    });
}

/* Class 1-12 show their number; other levels show a small icon. */
function badgeFor(level) {
    if (level.code && level.code.indexOf("CLASS_") === 0) {
        return level.code.replace("CLASS_", "");
    }

    const icons = {
        DIPLOMA: "📘",
        ITI: "🔧",
        UG: "🎓",
        PG: "🧑‍🎓",
        OTHER: "📚"
    };
    return icons[level.code] || "📘";
}

/* Small grey line under the level name. */
function hintFor(level) {
    if (level.stage) {
        const stageHints = {
            PRIMARY: "Primary (Class 1–5)",
            UPPER_PRIMARY: "Upper primary (Class 6–8)",
            SECONDARY: "Secondary (Class 9–10)",
            HIGHER_SECONDARY: "Higher secondary (Class 11–12)",
            DIPLOMA: "Diploma",
            ITI: "ITI",
            UNDERGRADUATE: "Undergraduate",
            POSTGRADUATE: "Postgraduate",
            OTHER: "Other course"
        };
        if (stageHints[level.stage]) {
            return stageHints[level.stage];
        }
    }

    const hints = {
        SCHOOL: "School",
        DIPLOMA: "Diploma",
        UNDERGRADUATE: "Undergraduate",
        POSTGRADUATE: "Postgraduate",
        OTHER: "Other course"
    };
    return hints[level.category] || "";
}

function selectLevel(id) {
    selectedId = id;

    /* Remember the choice so a refresh does not lose it. */
    sessionStorage.setItem(STORAGE_KEY, String(id));

    /* Update every card's selected state. */
    document.querySelectorAll(".level-card").forEach(function (card) {
        const isSelected = Number(card.dataset.id) === id;
        card.setAttribute("aria-pressed", isSelected ? "true" : "false");
    });

    const level = getSelectedLevel();

    if (level) {
        els.note.textContent = `Selected: ${level.displayName}`;
    }

    els.continueBtn.disabled = false;
}

/* If the student refreshes the page, restore the previous choice. */
function restoreSelection() {
    const saved = sessionStorage.getItem(STORAGE_KEY);
    if (!saved) {
        return;
    }

    const id = Number(saved);
    const exists = levels.some(function (level) {
        return level.id === id;
    });

    if (exists) {
        selectLevel(id);
    }
}

function getSelectedLevel() {
    return levels.find(function (level) {
        return level.id === selectedId;
    });
}

/* ---------------------------------------------------------------------
   SCREEN NAVIGATION
   --------------------------------------------------------------------- */
function showScreen(name) {
    Object.keys(els.screens).forEach(function (key) {
        els.screens[key].hidden = (key !== name);
    });

    updateSteps(name);
    window.scrollTo({ top: 0, behavior: "smooth" });
}

function updateSteps(currentName) {
    const order = ["level", "details", "results"];
    const currentIndex = order.indexOf(currentName);

    order.forEach(function (key, index) {
        const step = document.getElementById(els.stepIds[key]);
        step.classList.toggle("is-active", index === currentIndex);
        step.classList.toggle("is-done", index < currentIndex);
    });
}

/* ---------------------------------------------------------------------
   SCREEN 1 -> SCREEN 2
   --------------------------------------------------------------------- */
els.continueBtn.addEventListener("click", function () {
    const level = getSelectedLevel();
    if (!level) {
        return;
    }

    configureForm(level);
    loadStates();        // only fetches the first time
    showScreen("details");
});

/* Show only the fields that matter for the chosen level. */
function configureForm(level) {
    const isSchool = level.category === "SCHOOL";
    const isHigherEducation = !isSchool;

    /* Class 1-8 students usually do not have meaningful marks yet. */
    let classNumber = null;
    if (isSchool && level.code) {
        classNumber = Number(level.code.replace("CLASS_", ""));
    }
    const showMarks = isSchool ? (classNumber >= 9) : true;

    /* Admission route only makes sense after Class 12 / for diploma + ITI. */
    const routeStages = ["DIPLOMA", "ITI", "UNDERGRADUATE", "POSTGRADUATE"];
    const showRoute = isHigherEducation && routeStages.includes(level.stage);

    els.fieldMarks.hidden = !showMarks;
    els.fieldInstitute.hidden = false;
    els.instituteLabel.textContent = isSchool
        ? "School name (optional)"
        : "College / institute name (optional)";

    els.fieldCourse.hidden = !isHigherEducation;
    els.fieldBranch.hidden = !isHigherEducation;
    els.fieldYear.hidden = !isHigherEducation;
    els.fieldFresh.hidden = !isHigherEducation;
    els.fieldAdmissionRoute.hidden = !showRoute;

    /* Reset values that are not relevant to the chosen level. */
    if (!showRoute) {
        els.admissionRouteSelect.value = "NA";
    }
    if (!isHigherEducation) {
        els.courseInput.value = "";
        els.branchInput.value = "";
        els.freshSelect.value = "";
    }

    els.detailsSubtitle.textContent =
        `You selected ${level.displayName}. Only the fields that matter for this level are shown.`;

    els.selectedLevelValue.textContent = level.displayName;

    clearErrors();
}

/* ---------------------------------------------------------------------
   STATE LIST
   --------------------------------------------------------------------- */
async function loadStates() {
    if (statesLoaded) {
        return;
    }

    try {
        const states = await window.SEF.cachedJson("sef_states_v1", 600000, async () => {
            const response = await window.SEF.fetchWithTimeout(`${API_BASE}/states`, {}, 35000);
            if (!response.ok) {
                throw new Error(`server returned ${response.status}`);
            }
            return response.json();
        });

        els.stateSelect.innerHTML = '<option value="">Select your state</option>';

        /* "All India" is a rule value, not a place where someone lives,
           so it is left out of the dropdown. */
        states
            .filter(function (state) { return state.type !== "ALL_INDIA"; })
            .forEach(function (state) {
                const option = document.createElement("option");
                option.value = state.name;
                option.textContent = state.name;
                els.stateSelect.appendChild(option);
            });

        statesLoaded = true;

    } catch (error) {
        els.stateSelect.innerHTML = '<option value="">Could not load states</option>';
        setError("state", "Could not load the state list. Please go back and try again.");
    }
}

/* ---------------------------------------------------------------------
   SCREEN 2 -> SCREEN 3 (FORM SUBMISSION)
   --------------------------------------------------------------------- */
els.form.addEventListener("submit", async function (event) {
    event.preventDefault();   // stop the browser from reloading the page

    const payload = collectAndValidate();
    if (!payload) {
        return;               // validation already showed messages
    }

    els.searchBtn.disabled = true;
    els.searchBtn.textContent = "Searching…";

    try {
        const token = localStorage.getItem("scholarship_token");
        const headers = { "Content-Type": "application/json" };
        if (token) headers["Authorization"] = `Bearer ${token}`;
        const response = await window.SEF.fetchWithTimeout(`${API_BASE}/scholarships/search`, {
            method: "POST",
            headers,
            body: JSON.stringify(payload)
        }, 40000, () => {
            els.searchBtn.textContent = "Waking server & matching…";
        });

        if (!response.ok) {
            throw new Error(`server returned ${response.status}`);
        }

        const results = await response.json();
        showResults(results);

    } catch (error) {
        showSearchError(error.message);

    } finally {
        els.searchBtn.disabled = false;
        els.searchBtn.textContent = "Find scholarships";
    }
});

/* Reads the form, shows errors, and returns the JSON body (or null). */
function collectAndValidate() {
    clearErrors();
    let valid = true;

    if (!els.stateSelect.value) {
        setError("state", "Please select your state or union territory.");
        valid = false;
    }

    if (!els.categorySelect.value) {
        setError("category", "Please select your social category.");
        valid = false;
    }

    if (!els.incomeSelect.value) {
        setError("income", "Please select an income range.");
        valid = false;
    }

    /* Marks are optional, but if typed they must be 0-100. */
    let marks = null;
    if (!els.fieldMarks.hidden && els.marksInput.value.trim() !== "") {
        marks = Number(els.marksInput.value);

        if (!Number.isFinite(marks) || marks < 0 || marks > 100) {
            setError("marks", "Marks must be a number between 0 and 100.");
            valid = false;
        }
    }

    if (!valid) {
        return null;
    }

    /* The chosen <option> carries the numeric range in data-min/data-max. */
    const incomeOption = els.incomeSelect.selectedOptions[0];
    const minAttr = incomeOption.dataset.min;
    const maxAttr = incomeOption.dataset.max;

    const level = getSelectedLevel();
    const user = JSON.parse(localStorage.getItem("scholarship_user") || "null");

    return {
        educationLevelId: selectedId,
        stateName: els.stateSelect.value,
        category: els.categorySelect.value,
        gender: emptyToNull(els.genderSelect.value),
        instituteType: emptyToNull(els.instituteTypeSelect.value) || "NOT_SURE",

        incomeRangeMin: minAttr ? Number(minAttr) : null,
        incomeRangeMax: maxAttr ? Number(maxAttr) : null,

        marksPercentage: marks,
        instituteName: emptyToNull(els.instituteInput.value),
        courseName: els.fieldCourse.hidden ? null : emptyToNull(els.courseInput.value),
        branchName: els.fieldBranch.hidden ? null : emptyToNull(els.branchInput.value),
        yearOfStudy: els.fieldYear.hidden ? null : emptyToNull(els.yearSelect.value),
        freshOrRenewal: els.fieldFresh.hidden ? null : emptyToNull(els.freshSelect.value),
        admissionRoute: els.fieldAdmissionRoute.hidden ? "NA" : els.admissionRouteSelect.value,
        currentClass: level ? level.displayName : null,
        userId: user ? user.id : null,

        answers: {}
    };
}

/* ---------------------------------------------------------------------
   SCREEN 3 - RESULTS
   --------------------------------------------------------------------- */
function showResults(results) {
    showScreen("results");

    const level = getSelectedLevel();
    const levelName = level ? level.displayName : "your level";

    const hasResults = Array.isArray(results) && results.length > 0;
    els.resultsDisclaimer.hidden = !hasResults;

    if (!hasResults) {
        els.resultsSubtitle.textContent =
            `No scholarships are stored for ${levelName} yet.`;

        els.resultsContent.innerHTML = `
            <div class="result-empty">
                <span class="result-empty-icon" aria-hidden="true">🔎</span>
                <h3>No matching scholarships yet</h3>
                <p>
                    The catalogue does not contain a scholarship for this exact
                    class or level. This is <strong>not</strong> a judgement about
                    your eligibility.
                </p>
                <p>
                    Scholarships are added only after their official source is
                    checked. Try the <a href="browse.html">Browse</a> page to see
                    the full catalogue.
                </p>
            </div>
        `;
        return;
    }

    const eligible = results.filter(function (r) {
        return r.matchStatus === "POTENTIALLY_ELIGIBLE";
    });
    const needs = results.filter(function (r) {
        return r.matchStatus === "NEEDS_VERIFICATION";
    });
    const notEligible = results.filter(function (r) {
        return r.matchStatus === "NOT_ELIGIBLE";
    });

    els.resultsSubtitle.textContent =
        `${results.length} scholarship${results.length === 1 ? "" : "s"} assessed for ${levelName} · ` +
        `${eligible.length} potentially eligible · ${needs.length} need more information · ` +
        `${notEligible.length} not eligible`;

    const container = document.createElement("div");
    container.className = "result-groups";

    appendGroup(container, "Potentially eligible",
        "These match every criterion we could check. Final decisions belong to the provider.",
        eligible, levelName);

    appendGroup(container, "Needs more information / verification",
        "No confirmed failure, but some answers are missing or the record is not yet verified.",
        needs, levelName);

    appendGroup(container, "Not eligible for this profile",
        "One or more mandatory conditions are not met. The reason is shown on each card.",
        notEligible, levelName);

    els.resultsContent.innerHTML = "";
    els.resultsContent.appendChild(container);
}

function appendGroup(container, title, subtitle, items, levelName) {
    if (!items.length) {
        return;
    }

    const section = document.createElement("section");
    section.className = "result-group";

    const head = document.createElement("div");
    head.className = "result-group-head";
    head.innerHTML = `
        <h3>${escapeHtml(title)} <span class="result-count">${items.length}</span></h3>
        <p>${escapeHtml(subtitle)}</p>
    `;
    section.appendChild(head);

    const list = document.createElement("div");
    list.className = "result-list";
    items.forEach(function (result) {
        list.appendChild(buildScholarshipCard(result, levelName));
    });
    section.appendChild(list);

    container.appendChild(section);
}

/* ---------------------------------------------------------------------
   ONE RESULT CARD
   Everything shown here comes from the backend. If a value is missing we
   say so plainly - we never invent an amount, a date or a URL.
   --------------------------------------------------------------------- */
function buildScholarshipCard(result, levelName) {
    const status = (result.matchStatus || "NEEDS_VERIFICATION").toUpperCase();

    let badgeClass = "badge-check";
    let badgeLabel = "Needs more information";
    if (status === "POTENTIALLY_ELIGIBLE") {
        badgeClass = "badge-ok";
        badgeLabel = "Potentially eligible";
    } else if (status === "NOT_ELIGIBLE") {
        badgeClass = "badge-no";
        badgeLabel = "Not eligible";
    }

    const reasons = (result.reasons || [])
        .map(function (reason) { return `<li>${escapeHtml(reason)}</li>`; })
        .join("");

    const pending = (result.pendingChecks || [])
        .map(function (check) { return `<li>${escapeHtml(check)}</li>`; })
        .join("");

    const card = document.createElement("article");
    card.className = "scholarship-card" + (status === "NOT_ELIGIBLE" ? " card-not-eligible" : "");

    const logoHtml = result.logoUrl
        ? `<img class="card-logo"
                src="${escapeHtml(result.logoUrl)}"
                alt="${escapeHtml(result.name)} logo"
                onerror="this.style.display='none'">`
        : `<div class="card-logo-placeholder" aria-hidden="true">🏛️</div>`;

    const govTag = result.governmentCategory
        ? `<span class="tag">${escapeHtml(result.governmentCategory === "GOVERNMENT" ? "Government" : "Private")}</span>`
        : "";

    const verifyTag = result.verificationStatus
        ? `<span class="tag tag-verify">${escapeHtml(verificationLabel(result.verificationStatus))}</span>`
        : "";

    const eligibleClass = result.eligibleClassText
        ? `<div class="fact">
               <dt>Eligible class / stage</dt>
               <dd>${escapeHtml(result.eligibleClassText)}</dd>
           </div>`
        : "";

    const reasonsHeading = status === "NOT_ELIGIBLE" ? "Assessment" : "Why it matched";

    card.innerHTML = `
        <header class="card-head">
            ${logoHtml}
            <div class="card-head-text">
                <h3 class="card-title">${escapeHtml(result.name)}</h3>
                <p class="card-provider">
                    ${escapeHtml(result.providerName || "Provider not stated")}
                    ${result.providerType
                        ? `<span class="provider-type">${escapeHtml(providerTypeLabel(result.providerType))}</span>`
                        : ""}
                </p>
                <div class="card-tags">${govTag}${verifyTag}</div>
            </div>
            <span class="badge ${badgeClass}">${badgeLabel}</span>
        </header>

        ${result.description
            ? `<p class="card-description">${escapeHtml(result.description)}</p>`
            : ""}

        <dl class="card-facts">
            <div class="fact">
                <dt>Amount / benefits</dt>
                <dd>${escapeHtml(amountTextOf(result))}</dd>
            </div>
            <div class="fact">
                <dt>Education level</dt>
                <dd>${escapeHtml(levelName)}</dd>
            </div>
            ${eligibleClass}
            <div class="fact">
                <dt>Application window</dt>
                <dd>${escapeHtml(applicationWindowText(result))}</dd>
            </div>
        </dl>

        ${reasons
            ? `<section class="card-section">
                   <h4>${reasonsHeading}</h4>
                   <ul class="check-list">${reasons}</ul>
               </section>`
            : ""}

        ${pending
            ? `<section class="card-section">
                   <h4>Needs more information / verification</h4>
                   <ul class="warn-list">${pending}</ul>
               </section>`
            : ""}

        <footer class="card-footer">
            <div class="card-buttons">
                <button type="button" class="btn btn-secondary btn-details"
                        data-scholarship-id="${result.id}">
                    View Details
                </button>
                ${applySectionHtml(result)}
            </div>
            <p class="card-verified">${escapeHtml(verifiedText(result))}</p>
        </footer>
    `;

    card.querySelector(".btn-details").addEventListener("click", function () {
        openModal(result, levelName);
    });

    return card;
}

/* ---------------------------------------------------------------------
   DETAIL MODAL
   --------------------------------------------------------------------- */

const modal         = document.getElementById("detail-modal");
const modalBox      = document.getElementById("modal-box");
const modalLogo     = document.getElementById("modal-logo");
const modalTitle    = document.getElementById("modal-title");
const modalProvider = document.getElementById("modal-provider");
const modalBody     = document.getElementById("modal-body");
const modalFooter   = document.getElementById("modal-footer");
const modalClose    = document.getElementById("modal-close");

function openModal(result, levelName) {
    /* Populate header */
    modalTitle.textContent = result.name || "";
    modalProvider.textContent =
        (result.providerName || "") +
        (result.providerType ? " · " + providerTypeLabel(result.providerType) : "");

    if (result.logoUrl) {
        modalLogo.src    = result.logoUrl;
        modalLogo.alt    = (result.name || "") + " logo";
        modalLogo.hidden = false;
        modalLogo.onerror = function () { modalLogo.hidden = true; };
    } else {
        modalLogo.hidden = true;
    }

    /* Build the detail body */
    modalBody.innerHTML = buildModalBody(result, levelName);

    /* Build the footer buttons */
    modalFooter.innerHTML = buildModalFooter(result);

    /* Show and focus */
    modal.hidden = false;
    document.body.classList.add("modal-open");
    modalBox.focus();
}

function closeModal() {
    modal.hidden = true;
    document.body.classList.remove("modal-open");
}

/* Close on ✕ button */
modalClose.addEventListener("click", closeModal);

/* Close on Escape key */
document.addEventListener("keydown", function (event) {
    if (event.key === "Escape" && !modal.hidden) {
        closeModal();
    }
});

/* Close when the dark backdrop itself is clicked */
modal.addEventListener("click", function (event) {
    if (event.target === modal) {
        closeModal();
    }
});

function buildModalBody(result, levelName) {
    const sections = [];

    if (result.description) {
        sections.push(modalSection(null, `<p>${escapeHtml(result.description)}</p>`));
    }

    const facts = [];
    if (levelName)              facts.push(["Education level",       escapeHtml(levelName)]);
    if (result.eligibleClassText)
                                facts.push(["Eligible class / stage", escapeHtml(result.eligibleClassText)]);
    if (result.freshEntryClass) facts.push(["Fresh entry class",     escapeHtml(result.freshEntryClass)]);
    if (result.amountText || result.benefitText)
                                facts.push(["Scholarship amount",    escapeHtml(amountTextOf(result))]);
    if (result.academicYear)    facts.push(["Academic year",         escapeHtml(result.academicYear)]);
    if (result.incomeLimitText) facts.push(["Income limit",          escapeHtml(result.incomeLimitText)]);
    if (result.marksLimitText)  facts.push(["Marks requirement",     escapeHtml(result.marksLimitText)]);
    if (result.genderCriteria)  facts.push(["Gender criteria",       escapeHtml(result.genderCriteria)]);
    if (result.eligibleCategoryText)
                                facts.push(["Eligible categories",   escapeHtml(result.eligibleCategoryText)]);
    if (result.admissionTypeText)
                                facts.push(["Admission type",        escapeHtml(result.admissionTypeText)]);
    if (result.renewalAvailable)
                                facts.push(["Renewal",               escapeHtml(result.renewalAvailable)]);
    if (result.applicationStatus)
                                facts.push(["Application status",    escapeHtml(applicationStatusLabel(result.applicationStatus))]);
    if (result.applicationDeadline)
                                facts.push(["Application deadline",  escapeHtml(formatDate(result.applicationDeadline))]);
    if (result.applicationOpenDate)
                                facts.push(["Applications open",     escapeHtml(formatDate(result.applicationOpenDate))]);
    facts.push(["Verification status", escapeHtml(verificationLabel(result.verificationStatus))]);
    if (result.lastVerifiedDate)
                                facts.push(["Information verified",  escapeHtml(formatDate(result.lastVerifiedDate))]);

    if (facts.length) {
        const rows = facts.map(function (f) {
            return `<tr><th scope="row">${f[0]}</th><td>${f[1]}</td></tr>`;
        }).join("");
        sections.push(modalSection("Key Information",
            `<table class="modal-table"><tbody>${rows}</tbody></table>`));
    }

    if (result.eligibilityText) {
        sections.push(modalSection("Eligibility Criteria",
            `<p class="modal-text">${escapeHtml(result.eligibilityText)}</p>`));
    }

    if (result.courseEligibility) {
        sections.push(modalSection("Eligible Courses / Streams",
            `<p class="modal-text">${escapeHtml(result.courseEligibility)}</p>`));
    }

    if (result.reasons && result.reasons.length) {
        const items = result.reasons.map(function (r) {
            return `<li>${escapeHtml(r)}</li>`;
        }).join("");
        const heading = result.matchStatus === "NOT_ELIGIBLE" ? "Assessment" : "Why It Matched";
        sections.push(modalSection(heading,
            `<ul class="check-list">${items}</ul>`));
    }

    if (result.pendingChecks && result.pendingChecks.length) {
        const items = result.pendingChecks.map(function (c) {
            return `<li>${escapeHtml(c)}</li>`;
        }).join("");
        sections.push(modalSection("Needs More Information / Verification",
            `<ul class="warn-list">${items}</ul>`));
    }

    if (result.requiredDocuments) {
        sections.push(modalSection("Documents Required",
            `<p class="modal-text">${escapeHtml(result.requiredDocuments)}</p>`));
    }

    if (result.verificationNote || result.sourceNotes) {
        const parts = [];
        if (result.verificationNote) {
            parts.push(`<p class="modal-text"><strong>Verification note:</strong> ${escapeHtml(result.verificationNote)}</p>`);
        }
        if (result.sourceNotes) {
            parts.push(`<p class="modal-text"><strong>Source notes:</strong> ${escapeHtml(result.sourceNotes)}</p>`);
        }
        if (result.sourceCode) {
            parts.push(`<p class="modal-text"><strong>Source reference:</strong> ${escapeHtml(result.sourceCode)}</p>`);
        }
        sections.push(modalSection("Source & Verification", parts.join("")));
    }

    return sections.join("");
}

function buildModalFooter(result) {
    const buttons = [];
    const applyUrl = safeUrl(result.applicationUrl);
    const infoUrl  = safeUrl(result.infoUrl);
    const notifUrl = safeUrl(result.notificationUrl);
    const status   = (result.applicationStatus || "").toUpperCase();

    if (status === "OPEN" && applyUrl) {
        buttons.push(
            `<a class="btn btn-primary btn-apply"
                href="${escapeHtml(applyUrl)}"
                target="_blank" rel="noopener noreferrer">
                Apply Now <span aria-hidden="true">↗</span>
            </a>`
        );
    }

    if (infoUrl) {
        buttons.push(
            `<a class="btn btn-secondary btn-official"
                href="${escapeHtml(infoUrl)}"
                target="_blank" rel="noopener noreferrer">
                Official Website <span aria-hidden="true">↗</span>
            </a>`
        );
    }

    if (notifUrl && notifUrl !== infoUrl) {
        buttons.push(
            `<a class="btn btn-secondary btn-official"
                href="${escapeHtml(notifUrl)}"
                target="_blank" rel="noopener noreferrer">
                Official Notification <span aria-hidden="true">↗</span>
            </a>`
        );
    }

    if (result.id) {
        const isSaved = savedIds.has(Number(result.id));
        buttons.push(
            `<button type="button" class="btn btn-secondary btn-save-sch" data-save-id="${result.id}">
                ${isSaved ? "Saved ✓" : "Save Scholarship"}
            </button>`
        );
    }

    buttons.push(
        `<button type="button" class="btn btn-secondary" id="modal-close-bottom">
            Close
        </button>`
    );

    const html = `<div class="modal-footer-buttons">${buttons.join("")}</div>`;

    setTimeout(function () {
        const closeBtn = document.getElementById("modal-close-bottom");
        if (closeBtn) { closeBtn.addEventListener("click", closeModal); }
    }, 0);

    return html;
}

function modalSection(heading, content) {
    const h = heading
        ? `<h3 class="modal-section-title">${escapeHtml(heading)}</h3>`
        : "";
    return `<section class="modal-section">${h}${content}</section>`;
}

function applicationStatusLabel(status) {
    const labels = {
        OPEN:     "Open – accepting applications",
        CLOSED:   "Closed for the current cycle",
        UPCOMING: "Upcoming – not yet open",
        UNKNOWN:  "Status not confirmed"
    };
    return labels[(status || "").toUpperCase()] || status;
}

/* Decides what the Apply area says. This is the rule that protects the
   student from applying through a wrong or dead link. */
function applySectionHtml(result) {
    const status = (result.applicationStatus || "UNKNOWN").toUpperCase();
    const applyUrl = safeUrl(result.applicationUrl);
    const infoUrl = safeUrl(result.infoUrl);
    const notifUrl = safeUrl(result.notificationUrl);

    const buttons = [];
    const notices = [];

    if (status === "OPEN" && applyUrl) {
        buttons.push(`
            <a class="btn btn-primary btn-apply"
               href="${escapeHtml(applyUrl)}"
               target="_blank" rel="noopener noreferrer">
                Apply Now <span aria-hidden="true">↗</span>
            </a>
        `);
    } else if (status === "OPEN" && !applyUrl) {
        notices.push("Application link currently unavailable");
    } else if (status === "CLOSED") {
        notices.push("Applications are closed for the current cycle");
    } else if (status === "UPCOMING") {
        notices.push(result.applicationOpenDate
            ? `Applications open on ${formatDate(result.applicationOpenDate)}`
            : (result.linkNotice || "Applications are not open yet"));
    } else {
        notices.push(
            result.linkNotice ||
            "Application status not confirmed — please check the official page"
        );
    }

    if (infoUrl) {
        buttons.push(`
            <a class="btn btn-secondary btn-official"
               href="${escapeHtml(infoUrl)}"
               target="_blank" rel="noopener noreferrer">
                Official Website <span aria-hidden="true">↗</span>
            </a>
        `);
    }

    if (notifUrl && notifUrl !== infoUrl) {
        buttons.push(`
            <a class="btn btn-secondary btn-official"
               href="${escapeHtml(notifUrl)}"
               target="_blank" rel="noopener noreferrer">
                Official Notification <span aria-hidden="true">↗</span>
            </a>
        `);
    }

    if (!applyUrl && !infoUrl && !notifUrl) {
        notices.push(
            "No official link is stored for this scholarship yet — do not apply through unofficial websites"
        );
    }

    /* A stored deadline in the past means our data is probably stale. */
    const deadlineOnly = dateOnly(result.applicationDeadline);
    if (status === "OPEN" && deadlineOnly
            && new Date(deadlineOnly + "T23:59:59") < new Date()) {
        notices.push(
            `The stored deadline (${formatDate(result.applicationDeadline)}) has passed — ` +
            "check the official page for the next cycle"
        );
    }

    const noticeHtml = notices
        .map(function (notice) { return `<p class="card-notice">${escapeHtml(notice)}</p>`; })
        .join("");

    if (result.id) {
        const isSaved = savedIds.has(Number(result.id));
        buttons.push(`
            <button type="button" class="btn btn-secondary btn-save-sch" data-save-id="${result.id}">
                ${isSaved ? "Saved ✓" : "Save Scholarship"}
            </button>
        `);
    }

    const buttonHtml = buttons.length
        ? `<div class="card-buttons">${buttons.join("")}</div>`
        : "";

    return `${noticeHtml}${buttonHtml}`;
}

/* ---------------------------------------------------------------------
   SMALL FORMATTERS FOR THE CARD
   --------------------------------------------------------------------- */

const PROVIDER_LABELS = {
    CENTRAL: "Central government",
    STATE: "State government",
    PRIVATE: "Private",
    NGO: "NGO"
};

function providerTypeLabel(type) {
    return PROVIDER_LABELS[type] || "";
}

function amountTextOf(result) {
    if (result.amountText && result.benefitText) {
        return `${result.amountText} — ${result.benefitText}`;
    }
    if (result.amountText) {
        return result.amountText;
    }
    if (result.benefitText) {
        return result.benefitText;
    }
    return "Not stated on the official page";
}

function applicationWindowText(result) {
    const parts = [];

    if (result.applicationOpenDate) {
        parts.push(`Opens ${formatDate(result.applicationOpenDate)}`);
    }
    if (result.applicationDeadline) {
        parts.push(`Deadline ${formatDate(result.applicationDeadline)}`);
    }

    return parts.length ? parts.join(" · ") : "Not announced";
}

function verifiedText(result) {
    const label = verificationLabel(result.verificationStatus);
    if (result.lastVerifiedDate) {
        return `${label} · last checked ${formatDate(result.lastVerifiedDate)}`;
    }
    return `${label} · verification date not recorded`;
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

/* "2026-10-31" -> "31 Oct 2026"
   We split the text ourselves instead of using new Date(), because
   Date() can shift the day by one in some time zones. */
const MONTH_NAMES = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
];

function formatDate(isoDate) {
    if (!isoDate) {
        return "";
    }

    /* Two safe shapes:
         "2026-10-31"                     (plain LocalDate)
         "2026-10-31T00:00:00+05:30"      (LocalDate with a time suffix)
       We only use the first ten characters, so a time zone can never shift
       the day by one. */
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

    if (!year || !month || !day || month < 1 || month > 12) {
        return String(isoDate);
    }

    return `${day} ${MONTH_NAMES[month - 1]} ${year}`;
}

/* Return a plain yyyy-mm-dd string for date comparisons. */
function dateOnly(value) {
    if (!value) {
        return "";
    }
    if (Array.isArray(value)) {
        return value.slice(0, 3).join("-");
    }
    return String(value).trim().slice(0, 10);
}

/* Only complete http(s) links are allowed.
   "javascript:..." or a stray word like "not a url" is dropped instead of
   being placed into the page (a relative value must not silently become
   a link to our own site). */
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

function showSearchError(message) {
    showScreen("results");
    els.resultsSubtitle.textContent = "Something went wrong";
    els.resultsDisclaimer.hidden = true;

    els.resultsContent.innerHTML = `
        <div class="result-empty">
            <span class="result-empty-icon" aria-hidden="true">⚠️</span>
            <h3>We could not search right now</h3>
            <p>${escapeHtml(message)}</p>
            <p>Please make sure the backend is running, then try again.</p>
        </div>
    `;
}

/* ---------------------------------------------------------------------
   BACK / START OVER
   --------------------------------------------------------------------- */
els.backToLevels.addEventListener("click", function () {
    showScreen("level");
});

els.backToDetails.addEventListener("click", function () {
    showScreen("details");
});

els.startOver.addEventListener("click", function () {
    selectedId = null;
    sessionStorage.removeItem(STORAGE_KEY);

    document.querySelectorAll(".level-card").forEach(function (card) {
        card.setAttribute("aria-pressed", "false");
    });

    els.note.textContent = "";
    els.continueBtn.disabled = true;

    clearErrors();
    els.resultsContent.innerHTML = "";
    els.resultsSubtitle.textContent = "";
    els.resultsDisclaimer.hidden = true;

    showScreen("level");
});

/* ---------------------------------------------------------------------
   SMALL HELPERS
   --------------------------------------------------------------------- */

function setError(field, message) {
    const errorElement = document.getElementById(`${field}-error`);
    if (errorElement) {
        errorElement.textContent = message;
    }

    const wrapper = document.getElementById(`field-${field}`);
    if (wrapper) {
        wrapper.classList.toggle("has-error", Boolean(message));
    }
}

function clearErrors() {
    ["state", "category", "income", "marks"].forEach(function (field) {
        setError(field, "");
    });
}

function emptyToNull(value) {
    const trimmed = (value || "").trim();
    return trimmed === "" ? null : trimmed;
}

function showStatus(message, isError) {
    els.status.textContent = message;
    els.status.classList.toggle("is-error", Boolean(isError));
}

function showRetryButton() {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "btn btn-primary";
    button.style.marginTop = "0.75rem";
    button.textContent = "Try again";
    button.addEventListener("click", function () {
        button.remove();
        loadLevels();
    });
    els.status.appendChild(document.createElement("br"));
    els.status.appendChild(button);
}

/* Never insert raw text from the server into innerHTML.
   This turns < > & " into safe characters. */
function escapeHtml(value) {
    return String(value == null ? "" : value)
        .replaceAll("&", "&amp;")
        .replaceAll("<", "&lt;")
        .replaceAll(">", "&gt;")
        .replaceAll('"', "&quot;")
        .replaceAll("'", "&#39;");
}
