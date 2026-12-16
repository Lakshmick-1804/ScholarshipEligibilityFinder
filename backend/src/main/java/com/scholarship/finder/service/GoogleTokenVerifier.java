package com.scholarship.finder.service;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.math.BigInteger;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.KeyFactory;
import java.security.PublicKey;
import java.security.Signature;
import java.security.spec.RSAPublicKeySpec;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Verifies a Google Identity Services ID token ({@code credential}) on the
 * server. The browser is never trusted to tell us who the user is.
 *
 * <p>The verifier checks the RS256 signature against Google's published JWKS,
 * the issuer, the audience (our OAuth client ID), the expiry, and that Google
 * marked the email address as verified.</p>
 */
@Service
public class GoogleTokenVerifier {
    private static final Logger log = LoggerFactory.getLogger(GoogleTokenVerifier.class);
    private static final Duration KEY_CACHE_TTL = Duration.ofHours(1);
    private static final long CLOCK_SKEW_SECONDS = 60;

    private final String clientId;
    private final String jwksUri;
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;
    private final Map<String, PublicKey> keys = new ConcurrentHashMap<>();
    private final Object refreshLock = new Object();

    private volatile Instant keysFetchedAt = Instant.EPOCH;

    public GoogleTokenVerifier(@Value("${google.client-id:}") String clientId,
                               @Value("${google.jwks-uri:https://www.googleapis.com/oauth2/v3/certs}") String jwksUri,
                               ObjectMapper objectMapper) {
        this.clientId = clientId == null ? "" : clientId.trim();
        this.jwksUri = jwksUri == null ? "" : jwksUri.trim();
        this.objectMapper = objectMapper;
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(8))
                .followRedirects(HttpClient.Redirect.NORMAL)
                .build();
    }

    public boolean isConfigured() {
        return !clientId.isBlank();
    }

    public GoogleIdentity verify(String idToken) throws GoogleTokenException {
        if (!isConfigured()) {
            throw new GoogleTokenException(
                    "Google sign-in is not configured on the server. Set GOOGLE_CLIENT_ID or google.client-id.");
        }
        if (idToken == null || idToken.isBlank()) {
            throw new GoogleTokenException("Google did not return an ID token.");
        }

        String[] parts = idToken.split("\\.");
        if (parts.length != 3) {
            throw new GoogleTokenException("The Google ID token is malformed.");
        }

        JsonNode header = decodeJson(parts[0], "The Google ID token header is invalid.");
        JsonNode payload = decodeJson(parts[1], "The Google ID token payload is invalid.");

        String algorithm = header.path("alg").asText("");
        if (!"RS256".equals(algorithm)) {
            throw new GoogleTokenException("The Google ID token uses an unsupported signature algorithm.");
        }

        String keyId = header.path("kid").asText("");
        if (keyId.isBlank()) {
            throw new GoogleTokenException("The Google ID token does not identify a signing key.");
        }

        PublicKey signingKey = findKey(keyId);
        verifySignature(parts[0] + "." + parts[1], parts[2], signingKey);

        String issuer = payload.path("iss").asText("");
        if (!"accounts.google.com".equals(issuer) && !"https://accounts.google.com".equals(issuer)) {
            throw new GoogleTokenException("The Google ID token was issued by an unexpected provider.");
        }

        if (!audienceMatches(payload.path("aud"))) {
            throw new GoogleTokenException("The Google ID token was issued for a different application.");
        }

        long now = Instant.now().getEpochSecond();
        long expiresAt = payload.path("exp").asLong(0);
        if (expiresAt <= now - CLOCK_SKEW_SECONDS) {
            throw new GoogleTokenException("The Google ID token has expired. Please try again.");
        }

        long issuedAt = payload.path("iat").asLong(0);
        if (issuedAt > now + 300) {
            throw new GoogleTokenException("The Google ID token has an invalid issue time.");
        }

        String subject = payload.path("sub").asText("");
        String email = payload.path("email").asText("").trim().toLowerCase(java.util.Locale.ROOT);
        if (subject.isBlank() || email.isBlank()) {
            throw new GoogleTokenException("Google did not return an account identifier or email address.");
        }

        if (!emailVerified(payload.path("email_verified"))) {
            throw new GoogleTokenException("Google has not verified this email address.");
        }

        String name = payload.path("name").asText("");
        String picture = payload.path("picture").asText("");

        return new GoogleIdentity(subject, email, name, picture);
    }

    private JsonNode decodeJson(String encoded, String errorMessage) throws GoogleTokenException {
        try {
            byte[] decoded = Base64.getUrlDecoder().decode(encoded);
            return objectMapper.readTree(decoded);
        } catch (Exception ex) {
            throw new GoogleTokenException(errorMessage);
        }
    }

    private boolean audienceMatches(JsonNode audience) {
        if (audience == null || audience.isMissingNode() || audience.isNull()) {
            return false;
        }
        if (audience.isTextual()) {
            return clientId.equals(audience.asText());
        }
        if (audience.isArray()) {
            for (JsonNode value : audience) {
                if (clientId.equals(value.asText())) {
                    return true;
                }
            }
        }
        return false;
    }

    private boolean emailVerified(JsonNode emailVerified) {
        if (emailVerified == null || emailVerified.isMissingNode() || emailVerified.isNull()) {
            return false;
        }
        return emailVerified.asBoolean(false) || "true".equalsIgnoreCase(emailVerified.asText(""));
    }

    private void verifySignature(String signedContent, String encodedSignature, PublicKey key)
            throws GoogleTokenException {
        try {
            Signature verifier = Signature.getInstance("SHA256withRSA");
            verifier.initVerify(key);
            verifier.update(signedContent.getBytes(StandardCharsets.US_ASCII));
            byte[] signature = Base64.getUrlDecoder().decode(encodedSignature);
            if (!verifier.verify(signature)) {
                throw new GoogleTokenException("The Google ID token signature is invalid.");
            }
        } catch (GoogleTokenException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new GoogleTokenException("The Google ID token signature could not be verified.");
        }
    }

    private PublicKey findKey(String keyId) throws GoogleTokenException {
        PublicKey key = keys.get(keyId);
        if (key != null && !isCacheStale()) {
            return key;
        }

        synchronized (refreshLock) {
            key = keys.get(keyId);
            if (key != null && !isCacheStale()) {
                return key;
            }

            refreshKeys();
            key = keys.get(keyId);
            if (key == null) {
                throw new GoogleTokenException(
                        "Google's signing key for this token is unknown. Please try signing in again.");
            }
            return key;
        }
    }

    private boolean isCacheStale() {
        return keys.isEmpty()
                || Duration.between(keysFetchedAt, Instant.now()).compareTo(KEY_CACHE_TTL) > 0;
    }

    private void refreshKeys() throws GoogleTokenException {
        if (jwksUri.isBlank()) {
            throw new GoogleTokenException(
                    "Google's signing-key address is not configured on the server.");
        }

        try {
            HttpRequest request = HttpRequest.newBuilder(URI.create(jwksUri))
                    .timeout(Duration.ofSeconds(8))
                    .header("Accept", "application/json")
                    .GET()
                    .build();

            HttpResponse<String> response = httpClient.send(
                    request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));

            if (response.statusCode() != 200) {
                throw new GoogleTokenException(
                        "Google's public signing keys are unavailable right now. Check the internet connection and try again.");
            }

            JsonNode root = objectMapper.readTree(response.body());
            JsonNode keyList = root.path("keys");
            if (!keyList.isArray() || keyList.isEmpty()) {
                throw new GoogleTokenException(
                        "Google returned an empty signing-key list. Please try again.");
            }

            Map<String, PublicKey> refreshed = new HashMap<>();
            for (JsonNode keyNode : keyList) {
                if (!"RSA".equals(keyNode.path("kty").asText())) {
                    continue;
                }
                String kid = keyNode.path("kid").asText("");
                String modulus = keyNode.path("n").asText("");
                String exponent = keyNode.path("e").asText("");
                if (kid.isBlank() || modulus.isBlank() || exponent.isBlank()) {
                    continue;
                }

                BigInteger n = new BigInteger(1, Base64.getUrlDecoder().decode(modulus));
                BigInteger e = new BigInteger(1, Base64.getUrlDecoder().decode(exponent));
                PublicKey publicKey = KeyFactory.getInstance("RSA")
                        .generatePublic(new RSAPublicKeySpec(n, e));
                refreshed.put(kid, publicKey);
            }

            if (refreshed.isEmpty()) {
                throw new GoogleTokenException(
                        "Google's signing keys could not be read. Please try again.");
            }

            keys.clear();
            keys.putAll(refreshed);
            keysFetchedAt = Instant.now();
        } catch (GoogleTokenException ex) {
            throw ex;
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            throw new GoogleTokenException("Google sign-in was interrupted. Please try again.");
        } catch (Exception ex) {
            log.warn("Could not refresh Google signing keys: {}", ex.getMessage());
            throw new GoogleTokenException(
                    "Google sign-in could not reach Google's verification service. Check the internet connection and try again.");
        }
    }

    public record GoogleIdentity(String subject, String email, String name, String picture) {
    }

    public static class GoogleTokenException extends Exception {
        public GoogleTokenException(String message) {
            super(message);
        }
    }
}
