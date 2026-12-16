package com.scholarship.finder.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.util.Arrays;
import java.util.List;

/**
 * CORS for the REST API.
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
                .allowedMethods("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS", "HEAD")
                .allowedHeaders("*")
                .maxAge(3600);

        if (allowedOrigins.isEmpty() || allowedOrigins.contains("*")) {
            mapping.allowedOriginPatterns("*");
        } else {
            boolean hasWildcardPattern = allowedOrigins.stream().anyMatch(o -> o.contains("*"));
            if (hasWildcardPattern) {
                mapping.allowedOriginPatterns(allowedOrigins.toArray(String[]::new));
            } else {
                mapping.allowedOrigins(allowedOrigins.toArray(String[]::new));
            }
        }
    }
}
