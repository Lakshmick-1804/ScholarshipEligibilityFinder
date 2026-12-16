package com.scholarship.finder.config;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

@Component
@Order(1)
public class SqlCaptureFilter extends OncePerRequestFilter {

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        String uri = request.getRequestURI();
        return uri == null || !uri.startsWith("/api/");
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        String method = request.getMethod();
        String uri = request.getRequestURI();
        String page = resolvePage(uri);
        String action = resolveAction(method, uri);
        SqlCaptureContext.set(page, action, uri, method);
        try {
            filterChain.doFilter(request, response);
        } finally {
            SqlCaptureContext.clear();
        }
    }

    private String resolvePage(String uri) {
        if (uri == null) return "unknown";
        if (uri.startsWith("/api/auth")) return "auth";
        if (uri.startsWith("/api/search")) return "search";
        if (uri.startsWith("/api/scholarships")) return "browse/search";
        if (uri.startsWith("/api/saved-scholarships")) return "saved";
        if (uri.startsWith("/api/deadlines")) return "deadlines";
        if (uri.startsWith("/api/reminders")) return "reminders";
        if (uri.startsWith("/api/dashboard")) return "dashboard";
        if (uri.startsWith("/api/profile")) return "account/profile";
        if (uri.startsWith("/api/notifications")) return "notifications";
        if (uri.startsWith("/api/admin/sql-log")) return "admin-sql-log";
        if (uri.startsWith("/api/admin")) return "admin";
        if (uri.startsWith("/api/analytics")) return "analytics";
        if (uri.startsWith("/api/states")) return "shared";
        if (uri.startsWith("/api/education-levels")) return "shared";
        if (uri.startsWith("/api/categories")) return "shared";
        if (uri.startsWith("/api/institutions")) return "shared";
        return "api";
    }

    private String resolveAction(String method, String uri) {
        if (uri == null) return method;
        String m = method == null ? "" : method.toUpperCase();
        // Specific labels for common actions
        if (uri.equals("/api/auth/login") && "POST".equals(m)) return "Login";
        if (uri.equals("/api/auth/register") && "POST".equals(m)) return "Register";
        if (uri.equals("/api/auth/google") && "POST".equals(m)) return "Google login";
        if (uri.equals("/api/auth/logout") && "POST".equals(m)) return "Logout";
        if (uri.equals("/api/auth/me") && "GET".equals(m)) return "Get current user";
        if (uri.equals("/api/auth/config") && "GET".equals(m)) return "Get auth config";
        if (uri.equals("/api/auth/forgot-password") && "POST".equals(m)) return "Forgot password";
        if (uri.equals("/api/auth/reset-password") && "POST".equals(m)) return "Reset password";
        if (uri.equals("/api/auth/reset-password/validate") && "GET".equals(m)) return "Validate reset token";
        if (uri.equals("/api/auth/password") && "POST".equals(m)) return "Change password";
        if (uri.equals("/api/search") && "POST".equals(m)) return "Search scholarships";
        if (uri.equals("/api/scholarships/compare") && "POST".equals(m)) return "Compare scholarships";
        if (uri.startsWith("/api/scholarships/") && "GET".equals(m)) return "View scholarship details";
        if (uri.equals("/api/scholarships") && "GET".equals(m)) return "Browse scholarships";
        if (uri.equals("/api/saved-scholarships") && "GET".equals(m)) return "List saved scholarships";
        if (uri.startsWith("/api/saved-scholarships/") && "POST".equals(m)) return "Save scholarship";
        if (uri.startsWith("/api/saved-scholarships/") && "DELETE".equals(m)) return "Remove saved scholarship";
        if (uri.equals("/api/reminders") && "POST".equals(m)) return "Create/update reminder";
        if (uri.startsWith("/api/reminders/") && "DELETE".equals(m)) return "Delete reminder";
        if (uri.equals("/api/deadlines") && "GET".equals(m)) return "View deadlines";
        if (uri.equals("/api/dashboard") && "GET".equals(m)) return "Load dashboard";
        if (uri.equals("/api/profile") && "GET".equals(m)) return "View profile";
        if (uri.equals("/api/profile") && "PUT".equals(m)) return "Update profile";
        if (uri.equals("/api/notifications/preferences") && "GET".equals(m)) return "Get notification preferences";
        if (uri.equals("/api/notifications/preferences") && "PUT".equals(m)) return "Update notification preferences";
        if (uri.equals("/api/notifications") && "GET".equals(m)) return "List notifications";
        if (uri.equals("/api/notifications/unread-count") && "GET".equals(m)) return "Get unread notification count";
        if (uri.equals("/api/notifications/read-all") && "POST".equals(m)) return "Mark all notifications read";
        if (uri.startsWith("/api/notifications/") && uri.endsWith("/read") && "POST".equals(m)) return "Mark notification read";
        if (uri.equals("/api/notifications/test") && "POST".equals(m)) return "Send test notification";
        if (uri.equals("/api/notifications/push/public-key") && "GET".equals(m)) return "Get VAPID public key";
        if (uri.equals("/api/notifications/push/subscribe") && "POST".equals(m)) return "Subscribe push";
        if (uri.equals("/api/notifications/push/unsubscribe") && "POST".equals(m)) return "Unsubscribe push";
        if (uri.equals("/api/admin/overview") && "GET".equals(m)) return "Admin overview";
        if (uri.startsWith("/api/admin/scholarships/") && uri.endsWith("/rules") && "PUT".equals(m)) return "Replace scholarship rules";
        if (uri.equals("/api/admin/scholarships") && "POST".equals(m)) return "Admin create scholarship";
        if (uri.startsWith("/api/admin/scholarships/") && "PUT".equals(m)) return "Admin update scholarship";
        if (uri.startsWith("/api/admin/scholarships/") && "DELETE".equals(m)) return "Admin delete scholarship";
        if (uri.equals("/api/admin/providers") && "POST".equals(m)) return "Admin create provider";
        if (uri.startsWith("/api/admin/providers/") && "PUT".equals(m)) return "Admin update provider";
        if (uri.startsWith("/api/admin/providers/") && "DELETE".equals(m)) return "Admin delete provider";
        if (uri.startsWith("/api/admin/sql-log/export") && "GET".equals(m)) return "Export SQL log";
        if (uri.startsWith("/api/admin/sql-log") && "GET".equals(m)) return "View SQL log";
        if (uri.equals("/api/analytics/summary") && "GET".equals(m)) return "View analytics summary";
        if (uri.startsWith("/api/states")) return "Load states";
        if (uri.startsWith("/api/education-levels")) return "Load education levels";
        if (uri.startsWith("/api/categories")) return "Load categories";
        if (uri.startsWith("/api/institutions")) return "Load institutions";
        return m + " " + uri;
    }
}
