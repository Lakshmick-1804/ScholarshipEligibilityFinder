package com.scholarship.finder.controller;

import com.scholarship.finder.model.User;
import com.scholarship.finder.service.SessionService;
import com.scholarship.finder.service.SqlQueryLogService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.util.Map;

@RestController
@RequestMapping("/api/admin/sql-log")
public class SqlLogController {

    private final SessionService sessionService;
    private final SqlQueryLogService sqlQueryLogService;

    public SqlLogController(SessionService sessionService, SqlQueryLogService sqlQueryLogService) {
        this.sessionService = sessionService;
        this.sqlQueryLogService = sqlQueryLogService;
    }

    @GetMapping
    public Map<String, Object> list(@RequestParam(name = "limit", defaultValue = "100") int limit,
                                    HttpServletRequest request) {
        requireAdmin(request);
        return Map.of("items", sqlQueryLogService.listRecent(limit));
    }

    @GetMapping(value = "/export", produces = "text/sql")
    public ResponseEntity<byte[]> export(HttpServletRequest request) {
        requireAdmin(request);
        String content = sqlQueryLogService.exportCompleteSqlFile();
        byte[] bytes = content.getBytes(StandardCharsets.UTF_8);
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"complete_website_queries.sql\"")
                .contentType(new MediaType("text", "sql", StandardCharsets.UTF_8))
                .body(bytes);
    }

    private User requireAdmin(HttpServletRequest request) {
        String token = sessionService.extractBearerToken(request);
        User user = sessionService.validate(token)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Login required"));
        if (!"ADMIN".equalsIgnoreCase(user.getRole())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Admin access required");
        }
        return user;
    }
}

