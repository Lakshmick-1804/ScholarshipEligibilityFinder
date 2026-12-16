self.addEventListener('push', function (event) {
    let data = {
        title: 'Scholarship Deadline Reminder',
        body: 'You have an upcoming scholarship deadline.',
        url: '/deadlines.html'
    };
    if (event.data) {
        try {
            data = Object.assign(data, event.data.json());
        } catch (e) {
            data.body = event.data.text();
        }
    }
    event.waitUntil(
        self.registration.showNotification(data.title, {
            body: data.body,
            icon: '/images/ffe-logo.png',
            badge: '/images/ffe-logo.png',
            data: { url: data.url || '/deadlines.html' }
        })
    );
});

self.addEventListener('notificationclick', function (event) {
    event.notification.close();
    const targetUrl = (event.notification.data && event.notification.data.url) || '/deadlines.html';
    event.waitUntil(
        clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function (windowClients) {
            for (const client of windowClients) {
                if ('focus' in client) {
                    if ('navigate' in client) {
                        return client.navigate(targetUrl).then(c => (c ? c.focus() : client.focus())).catch(() => client.focus());
                    }
                    return client.focus();
                }
            }
            if (clients.openWindow) {
                return clients.openWindow(targetUrl);
            }
        })
    );
});
