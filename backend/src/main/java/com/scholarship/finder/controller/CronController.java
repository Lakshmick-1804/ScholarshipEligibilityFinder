package com.scholarship.finder.controller;

import com.scholarship.finder.service.NotificationService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Secret-protected endpoint for external schedulers (Vercel Cron, cron-job.org)
 * so deadline reminder emails and Web Push notifications run automatically even
 * when the backend service sleeps on free-tier hosting.
 */
@RestController
@RequestMapping("/api/cron")
public class CronController {

    private final NotificationService notificationService;
    private final String cronSecret;

    public CronController(NotificationService notificationService,
                          @Value("${app.cron.secret:}") String cronSecret) {
        this.notificationService = notificationService;
        this.cronSecret = cronSecret == null ? "" : cronSecret.trim();
    }

    @RequestMapping(value = "/deadline-reminders", method = {RequestMethod.POST, RequestMethod.GET})
    public ResponseEntity<Map<String, Object>> runDeadlineReminders(
            @RequestParam(required = false) String date,
            HttpServletRequest request) {

        verifyCronSecret(request);

        LocalDate refDate = notificationService.todayInAppZone();
        if (date != null && !date.isBlank()) {
            try {
                refDate = LocalDate.parse(date.trim());
            } catch (Exception ex) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Invalid date format (expected YYYY-MM-DD).");
            }
        }

        NotificationService.ReminderRunSummary summary =
                notificationService.processDeadlineRemindersDetailed(refDate, null);

        Map<String, Object> response = new LinkedHashMap<>();
        response.put("success", true);
        response.put("referenceDate", summary.referenceDate());
        response.put("timezone", summary.timezone());
        response.put("emailConfigured", summary.emailConfigured());
        response.put("emailProvider", summary.emailProvider());
        response.put("notificationsCreated", summary.notificationsCreated());
        response.put("emailsSent", summary.emailsSent());
        response.put("emailsFailed", summary.emailsFailed());
        response.put("emailsSkipped", summary.emailsSkipped());
        response.put("pushesSent", summary.pushesSent());
        return ResponseEntity.ok(response);
    }

    private void verifyCronSecret(HttpServletRequest request) {
        if (cronSecret.isBlank()) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                    "CRON_SECRET is not configured on the server.");
        }

        String provided = request.getHeader("X-Cron-Secret");
        if (provided == null || provided.isBlank()) {
            String auth = request.getHeader("Authorization");
            if (auth != null && auth.regionMatches(true, 0, "Bearer ", 0, 7)) {
                provided = auth.substring(7).trim();
            }
        }

        if (provided == null || !MessageDigest.isEqual(
                cronSecret.getBytes(StandardCharsets.UTF_8),
                provided.trim().getBytes(StandardCharsets.UTF_8))) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid or missing cron secret.");
        }
    }
}
