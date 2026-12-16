/* =====================================================================
   Runtime API configuration & shared helpers for deployed environments.
   On localhost / 127.0.0.1, window.SCHOLARSHIP_API_BASE stays unset so
   each page script falls back to http://localhost:8080/api.
   ===================================================================== */
(function () {
    var host = window.location.hostname;
    if (host !== 'localhost' && host !== '127.0.0.1') {
        window.SCHOLARSHIP_API_BASE = 'https://scholarship-finder-api-6v2h.onrender.com/api';
    }

    var MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    function escapeHtml(value) {
        return String(value == null ? '' : value)
            .replaceAll('&', '&amp;')
            .replaceAll('<', '&lt;')
            .replaceAll('>', '&gt;')
            .replaceAll('"', '&quot;')
            .replaceAll("'", '&#39;');
    }

    function formatDate(isoDate) {
        if (!isoDate) return '';
        var text = Array.isArray(isoDate)
            ? isoDate.slice(0, 3).join('-')
            : String(isoDate).trim().slice(0, 10);
        var parts = text.split('-');
        if (parts.length !== 3) return String(isoDate);
        var year = Number(parts[0]);
        var month = Number(parts[1]);
        var day = Number(parts[2]);
        if (!year || !month || month < 1 || month > 12) return String(isoDate);
        return day + ' ' + MONTHS[month - 1] + ' ' + year;
    }

    function safeUrl(url) {
        if (!url) return null;
        var trimmed = String(url).trim();
        if (!/^https?:\/\//i.test(trimmed)) return null;
        try {
            var parsed = new URL(trimmed);
            return (parsed.protocol === 'http:' || parsed.protocol === 'https:') ? parsed.href : null;
        } catch (e) {
            return null;
        }
    }

    async function fetchWithTimeout(url, options, timeoutMs, onSlow) {
        var controller = new AbortController();
        var ms = timeoutMs || 35000;
        var timer = setTimeout(function () { controller.abort(); }, ms);
        var slowTimer = typeof onSlow === 'function' ? setTimeout(onSlow, 3500) : null;
        try {
            var opts = Object.assign({}, options || {}, { signal: controller.signal });
            return await fetch(url, opts);
        } catch (err) {
            if (err && err.name === 'AbortError') {
                throw new Error('Request timed out. The server may still be waking up — please retry.');
            }
            throw err;
        } finally {
            clearTimeout(timer);
            if (slowTimer) clearTimeout(slowTimer);
        }
    }

    async function cachedJson(cacheKey, ttlMs, fetcher) {
        try {
            var raw = sessionStorage.getItem(cacheKey);
            if (raw) {
                var parsed = JSON.parse(raw);
                if (parsed && (Date.now() - parsed.ts) < ttlMs && parsed.data !== undefined) {
                    return parsed.data;
                }
            }
        } catch (e) {}
        var data = await fetcher();
        try {
            sessionStorage.setItem(cacheKey, JSON.stringify({ ts: Date.now(), data: data }));
        } catch (e) {}
        return data;
    }

    window.SEF = {
        escapeHtml: escapeHtml,
        formatDate: formatDate,
        safeUrl: safeUrl,
        fetchWithTimeout: fetchWithTimeout,
        cachedJson: cachedJson
    };
})();
