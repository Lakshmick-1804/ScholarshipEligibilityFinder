package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.SessionService;
import jakarta.servlet.http.HttpServletRequest;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class AdminControllerTest {

    @Test
    void rejectsNonAdminAndMapsTriggerFailuresToBadRequest() {
        SessionService sessionService = mock(SessionService.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        NamedParameterJdbcTemplate namedJdbc = mock(NamedParameterJdbcTemplate.class);

        AdminController controller = new AdminController(sessionService, jdbc, namedJdbc);

        User student = new User();
        student.setId(5);
        student.setRole("STUDENT");

        HttpServletRequest studentReq = mock(HttpServletRequest.class);
        when(sessionService.extractBearerToken(studentReq)).thenReturn("student-tok");
        when(sessionService.validate("student-tok")).thenReturn(Optional.of(student));

        ResponseStatusException forbidden = assertThrows(ResponseStatusException.class,
                () -> controller.overview(studentReq));
        assertEquals(HttpStatus.FORBIDDEN, forbidden.getStatusCode());

        User admin = new User();
        admin.setId(1);
        admin.setRole("ADMIN");
        HttpServletRequest adminReq = mock(HttpServletRequest.class);
        when(sessionService.extractBearerToken(adminReq)).thenReturn("admin-tok");
        when(sessionService.validate("admin-tok")).thenReturn(Optional.of(admin));

        when(namedJdbc.update(anyString(), any(MapSqlParameterSource.class)))
                .thenThrow(new DataIntegrityViolationException(
                        "Assertion failed: Cannot set application_status to OPEN when application_deadline is in the past."));

        ResponseStatusException badReq = assertThrows(ResponseStatusException.class,
                () -> controller.updateScholarship(70, Map.of(
                        "applicationStatus", "OPEN",
                        "applicationDeadline", "2026-12-15",
                        "verificationStatus", "TO_BE_REVERIFIED"
                ), adminReq));
        assertEquals(HttpStatus.BAD_REQUEST, badReq.getStatusCode());
        assertTrue(badReq.getReason().contains("Assertion failed"));
    }

    @Test
    void preservesOmittedFieldsOnPartialUpdate() {
        SessionService sessionService = mock(SessionService.class);
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        NamedParameterJdbcTemplate namedJdbc = mock(NamedParameterJdbcTemplate.class);

        AdminController controller = new AdminController(sessionService, jdbc, namedJdbc);

        User admin = new User();
        admin.setId(1);
        admin.setRole("ADMIN");
        HttpServletRequest adminReq = mock(HttpServletRequest.class);
        when(sessionService.extractBearerToken(adminReq)).thenReturn("admin-tok");
        when(sessionService.validate("admin-tok")).thenReturn(Optional.of(admin));

        when(namedJdbc.update(anyString(), any(MapSqlParameterSource.class))).thenReturn(1);

        var res = controller.updateScholarship(70, Map.of(
                "applicationStatus", "OPEN",
                "verificationStatus", "VERIFIED",
                "verificationNote", "Verified"
        ), adminReq);

        assertEquals(HttpStatus.OK, res.getStatusCode());
        var captor = org.mockito.ArgumentCaptor.forClass(MapSqlParameterSource.class);
        verify(namedJdbc).update(anyString(), captor.capture());
        MapSqlParameterSource params = captor.getValue();
        assertEquals(0, params.getValue("hasApplicationUrl"));
        assertEquals(0, params.getValue("hasInfoUrl"));
        assertEquals(0, params.getValue("hasIncomeLimitValue"));
        assertEquals(0, params.getValue("hasAmountMax"));
        assertEquals(0, params.getValue("hasStatus"));
    }
}
