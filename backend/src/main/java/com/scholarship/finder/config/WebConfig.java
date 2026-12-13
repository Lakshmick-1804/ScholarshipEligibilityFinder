package com.scholarship.finder.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.util.Arrays;
import java.util.List;

/**
 * CORS for the REST API.
 *
 * <p>The default is {@code *} so the project works from localhost, a phone on
 * the LAN, and a static host without code changes. Authentication uses a Bearer
 * token, not cookies, so wildcard CORS does not automatically authenticate a
 * request. In production set:</p>
 *
 * <pre>APP_CORS_ALLOWED_ORIGINS=https://your-site.example</pre>
 *
 * <p>for a strict allow-list.</p>
 */
@Configuration
public class WebConfig implements WebMvcConfigurer {
    private final List<String> allowedOrigins;

    public WebConfig(@Value("${app.cors.allowed-origins:*}") String origins) {
        this.allowedOrigins = Arrays.stream(origins.split(","))
                .map(String::trim)
                .filter(value -> !value.isEmpty())
                .toList();
    }

    @Override
    public void addCorsMappings(CorsRegistry registry) {
        var mapping = registry.addMapping("/api/**")
                .allowedMethods("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS")
                .allowedHeaders("*")
                .maxAge(3600);

        if (allowedOrigins.isEmpty() || allowedOrigins.contains("*")) {
            mapping.allowedOriginPatterns("*");
        } else {
            mapping.allowedOrigins(allowedOrigins.toArray(String[]::new));
        }
    }
}
