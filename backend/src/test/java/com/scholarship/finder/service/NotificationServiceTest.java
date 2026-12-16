package com.scholarship.finder.service;

import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;

import java.sql.Date;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class NotificationServiceTest {

    @Test
    void defaultsToAsiaKolkataTimezone() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        NamedParameterJdbcTemplate namedJdbc = mock(NamedParameterJdbcTemplate.class);
        EmailService emailService = mock(EmailService.class);

        NotificationService service = new NotificationService(
                jdbc, namedJdbc, emailService, "", "", "", "https://example.vercel.app", "Asia/Kolkata");

        assertEquals(ZoneId.of("Asia/Kolkata"), service.getAppZone());
    }

    @Test
    void sends7Day3Day1DayAndSkipsExpiredAndDisabledIntervalsAndDuplicates() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        NamedParameterJdbcTemplate namedJdbc = mock(NamedParameterJdbcTemplate.class);
        EmailService emailService = mock(EmailService.class);

        when(emailService.isConfigured()).thenReturn(true);
        when(emailService.getActiveProviderName()).thenReturn("RESEND");
        when(emailService.sendDeadlineReminder(any(), any(), any(), any(), any(), anyLong(), any(), any(), any()))
                .thenReturn(new EmailService.EmailSendResult(true, "RESEND", null));

        LocalDate refDate = LocalDate.of(2026, 12, 13);

        List<Map<String, Object>> rows = List.of(
                // 7 days out, enabled
                row(1, "u1@example.com", "Student One", 1, 1, 1, 1, 10, "Scholarship A", Date.valueOf("2026-12-20")),
                // 3 days out, 3-day disabled -> skip
                row(1, "u1@example.com", "Student One", 1, 1, 0, 1, 11, "Scholarship B", Date.valueOf("2026-12-16")),
                // 1 day out, enabled
                row(1, "u1@example.com", "Student One", 1, 1, 1, 1, 12, "Scholarship C", Date.valueOf("2026-12-14")),
                // expired -> skip
                row(1, "u1@example.com", "Student One", 1, 1, 1, 1, 13, "Expired Scholarship", Date.valueOf("2026-12-10"))
        );

        when(namedJdbc.queryForList(anyString(), any(MapSqlParameterSource.class))).thenReturn(rows);
        // First run: notifications INSERT returns 1, email_reminders claim INSERT returns 1
        when(jdbc.update(contains("INSERT IGNORE INTO notifications"), any(), any(), any(), any(), any()))
                .thenReturn(1);
        when(jdbc.update(contains("INSERT IGNORE INTO email_reminders"), any(), any(), any(), any(), any(), any()))
                .thenReturn(1);

        NotificationService service = new NotificationService(
                jdbc, namedJdbc, emailService, "", "", "", "https://example.vercel.app", "Asia/Kolkata");

        NotificationService.ReminderRunSummary firstRun = service.processDeadlineRemindersDetailed(refDate, null);
        assertEquals(2, firstRun.notificationsCreated());
        assertEquals(2, firstRun.emailsSent());
        assertEquals(0, firstRun.emailsFailed());

        verify(emailService, times(1)).sendDeadlineReminder(
                eq("u1@example.com"), eq("Student One"), eq("Scholarship A"), eq("Provider"),
                eq(LocalDate.of(2026, 12, 20)), eq(7L),
                eq("https://example.vercel.app/browse.html?id=10"),
                eq("https://example.vercel.app/deadlines.html#notifications"),
                eq("https://apply.example.com")
        );
        verify(emailService, times(1)).sendDeadlineReminder(
                eq("u1@example.com"), eq("Student One"), eq("Scholarship C"), eq("Provider"),
                eq(LocalDate.of(2026, 12, 14)), eq(1L),
                anyString(), anyString(), anyString()
        );

        // Second overlapping run: claim INSERT returns 0 and existing row is SENT -> no duplicate email!
        when(jdbc.update(contains("INSERT IGNORE INTO notifications"), any(), any(), any(), any(), any()))
                .thenReturn(0);
        when(jdbc.update(contains("UPDATE notifications"), any(), any(), any(), any(), any()))
                .thenReturn(0);
        when(jdbc.update(contains("INSERT IGNORE INTO email_reminders"), any(), any(), any(), any(), any(), any()))
                .thenReturn(0);
        when(jdbc.queryForList(contains("FROM email_reminders"), any(), any(), any(), any()))
                .thenReturn(List.of(Map.of("id", 99L, "sent_status", "SENT", "attempt_count", 1)));

        NotificationService.ReminderRunSummary secondRun = service.processDeadlineRemindersDetailed(refDate, null);
        assertEquals(0, secondRun.notificationsCreated());
        assertEquals(0, secondRun.emailsSent());
        assertEquals(2, secondRun.emailsSkipped());
        verify(emailService, times(2)).sendDeadlineReminder(any(), any(), any(), any(), any(), anyLong(), any(), any(), any());
    }

    private Map<String, Object> row(int userId, String email, String name, int enabled,
                                    int r7, int r3, int r1, int schId, String schName, Date deadline) {
        Map<String, Object> m = new HashMap<>();
        m.put("user_id", userId);
        m.put("user_email", email);
        m.put("user_name", name);
        m.put("notifications_enabled", enabled);
        m.put("remind_7_days", r7);
        m.put("remind_3_days", r3);
        m.put("remind_1_day", r1);
        m.put("scholarship_id", schId);
        m.put("scholarship_name", schName);
        m.put("provider_name", "Provider");
        m.put("application_url", "https://apply.example.com");
        m.put("info_url", "https://info.example.com");
        m.put("application_deadline", deadline);
        return m;
    }
}
