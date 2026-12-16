package com.scholarship.finder.service;

import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.mockito.InOrder;
import org.springframework.jdbc.core.JdbcTemplate;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class SchemaMaintenanceServiceTest {

    @Test
    void closesExpiredOpenRowsBeforeRepairingUtf8Mojibake() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        when(jdbc.update(contains("SET application_status = 'CLOSED'"))).thenReturn(1);
        when(jdbc.update(contains("REPLACE(REPLACE(name"))).thenReturn(20);
        when(jdbc.queryForObject(contains("information_schema.statistics"), eq(Integer.class), any(), any()))
                .thenReturn(1);

        SchemaMaintenanceService service = new SchemaMaintenanceService(jdbc, true);
        service.ensureSchemaAndEncoding();

        InOrder order = inOrder(jdbc);
        order.verify(jdbc).execute(contains("CREATE TABLE IF NOT EXISTS email_reminders"));
        order.verify(jdbc).update(contains("SET application_status = 'CLOSED'"));
        order.verify(jdbc).update(contains("REPLACE(REPLACE(name"));
    }

    @Test
    void doesNothingWhenAutoEnsureIsDisabled() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        SchemaMaintenanceService service = new SchemaMaintenanceService(jdbc, false);
        service.ensureSchemaAndEncoding();
        verifyNoInteractions(jdbc);
    }

    @Test
    void usesExactMojibakePatternsInsteadOfBroadQuestionMarkMatch() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        when(jdbc.update(anyString())).thenReturn(0);

        SchemaMaintenanceService service = new SchemaMaintenanceService(jdbc, true);
        service.repairScholarshipMojibake();

        ArgumentCaptor<String> sqlCaptor = ArgumentCaptor.forClass(String.class);
        verify(jdbc).update(sqlCaptor.capture());
        String sql = sqlCaptor.getValue();

        assertFalse(sql.contains("LIKE '%?%'"), "Must not use broad LIKE '%?%'");
        assertFalse(sql.contains("LIKE '%Γ%'"), "Must not use broad LIKE '%Γ%'");
        assertTrue(sql.contains("LIKE '%ΓÇô%'"));
        assertTrue(sql.contains("LIKE '%Γé╣%'"));
        assertTrue(sql.contains("LIKE '%under ?15%'"));
    }
}
