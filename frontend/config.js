/* =====================================================================
   Runtime API configuration for deployed environments.
   On localhost / 127.0.0.1, window.SCHOLARSHIP_API_BASE stays unset so
   each page script falls back to http://localhost:8080/api.
   Update the production URL below once your Render backend is live.
   ===================================================================== */
(function () {
    var host = window.location.hostname;
    if (host !== 'localhost' && host !== '127.0.0.1') {
        window.SCHOLARSHIP_API_BASE = 'https://scholarship-finder-api-6v2h.onrender.com/api';
    }
})();
