/* =====================================================================
   Scholarship Eligibility Finder — DBMS page live counts
   File: frontend/dbms.js

   Reads GET /api/meta and prints real row counts so the documentation
   cannot drift away from the database.
   ===================================================================== */

const API_BASE = window.SCHOLARSHIP_API_BASE
    || ((window.location.hostname === "localhost" ||
         window.location.hostname === "127.0.0.1")
        ? "http://localhost:8080/api"
        : `http://${window.location.hostname}:8080/api`);

const target = document.getElementById("live-counts");

fetch(`${API_BASE}/meta`)
    .then(function (response) {
        if (!response.ok) {
            throw new Error(`HTTP ${response.status}`);
        }
        return response.json();
    })
    .then(function (meta) {
        const counts = meta.counts || {};
        target.textContent =
            `Live from MySQL right now: ${counts.scholarships} active scholarships, ` +
            `${counts.providers} providers, ${counts.categories} categories, ` +
            `${counts.officialSources} official sources, ${counts.rules} matching rules, ` +
            `${counts.searches} privacy-safe searches logged.`;
    })
    .catch(function (error) {
        target.textContent =
            `Live counts unavailable (${error.message}). Start the backend on port 8080.`;
    });
