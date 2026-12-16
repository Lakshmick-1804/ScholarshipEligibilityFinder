package com.scholarship.finder.controller;

import com.scholarship.finder.service.MatchingService;
import com.scholarship.finder.service.SessionService;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

import java.sql.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class SearchControllerCompareTest {

    @Test
    void normalizesIsoDeadlineAndPreservesUtf8SymbolsInCompare() {
        NamedParameterJdbcTemplate namedJdbc = mock(NamedParameterJdbcTemplate.class);
        SearchController controller = new SearchController(
                mock(MatchingService.class),
                mock(JdbcTemplate.class),
                namedJdbc,
                mock(SessionService.class));

        Map<String, Object> row = new HashMap<>();
        row.put("id", 1);
        row.put("name", "AICTE Pragati Scholarship – Technical Degree");
        row.put("amountText", "₹50,000/year");
        row.put("applicationDeadline", Date.valueOf("2026-12-20"));

        when(namedJdbc.queryForList(anyString(), any(MapSqlParameterSource.class)))
                .thenReturn(List.of(row));

        List<Map<String, Object>> result = controller.compare("1,58");
        assertEquals(1, result.size());
        assertEquals("2026-12-20", result.get(0).get("applicationDeadline"));
        assertEquals("₹50,000/year", result.get(0).get("amountText"));
        assertEquals("AICTE Pragati Scholarship – Technical Degree", result.get(0).get("name"));

        assertThrows(ResponseStatusException.class, () -> controller.compare("1,abc"));
    }
}
