package com.scholarship.finder.controller;

import com.scholarship.finder.service.NotificationService;
import jakarta.servlet.http.HttpServletRequest;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class CronControllerTest {

    @Test
    void rejectsUnauthorizedAndRunsWithValidSecret() {
        NotificationService notificationService = mock(NotificationService.class);
        when(notificationService.todayInAppZone()).thenReturn(LocalDate.of(2026, 12, 16));
        when(notificationService.processDeadlineRemindersDetailed(LocalDate.of(2026, 12, 16), null))
                .thenReturn(new NotificationService.ReminderRunSummary(
                        "2026-12-16", "Asia/Kolkata", true, "RESEND", 1, 1, 0, 0, 0));

        CronController controller = new CronController(notificationService, "super-secret-123");

        HttpServletRequest badReq = mock(HttpServletRequest.class);
        when(badReq.getHeader("X-Cron-Secret")).thenReturn("wrong");
        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> controller.runDeadlineReminders(null, badReq));
        assertEquals(HttpStatus.UNAUTHORIZED, ex.getStatusCode());

        HttpServletRequest goodReq = mock(HttpServletRequest.class);
        when(goodReq.getHeader("X-Cron-Secret")).thenReturn("super-secret-123");
        ResponseEntity<Map<String, Object>> res = controller.runDeadlineReminders(null, goodReq);
        assertEquals(HttpStatus.OK, res.getStatusCode());
        assertEquals(true, res.getBody().get("success"));
        assertEquals(1, res.getBody().get("emailsSent"));
    }
}
