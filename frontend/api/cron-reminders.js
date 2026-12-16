/**
 * Vercel Cron / Serverless bridge to trigger backend deadline reminder emails
 * and Web Push notifications even when no user has the website open.
 */
module.exports = async function handler(req, res) {
    const cronSecret = (process.env.CRON_SECRET || '').trim();
    if (!cronSecret) {
        return res.status(503).json({
            success: false,
            message: 'CRON_SECRET environment variable is not configured in Vercel.'
        });
    }

    const authHeader = req.headers.authorization || '';
    const headerSecret = req.headers['x-cron-secret'] || '';
    const provided = authHeader.startsWith('Bearer ')
        ? authHeader.slice(7).trim()
        : String(headerSecret).trim();

    if (!provided || provided !== cronSecret) {
        return res.status(401).json({ success: false, message: 'Unauthorized cron invocation.' });
    }

    const apiBase = (process.env.SCHOLARSHIP_API_BASE || 'https://scholarship-finder-api-6v2h.onrender.com/api')
        .replace(/\/+$/, '');

    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 55000);

    try {
        const response = await fetch(`${apiBase}/cron/deadline-reminders`, {
            method: 'POST',
            headers: {
                'X-Cron-Secret': cronSecret,
                'Content-Type': 'application/json'
            },
            signal: controller.signal
        });
        const text = await response.text();
        let data;
        try {
            data = JSON.parse(text);
        } catch {
            data = { raw: text };
        }
        return res.status(response.status).json(data);
    } catch (error) {
        return res.status(502).json({
            success: false,
            message: error.name === 'AbortError'
                ? 'Backend timed out while waking up or sending reminders.'
                : `Failed to reach backend: ${error.message}`
        });
    } finally {
        clearTimeout(timeout);
    }
};
