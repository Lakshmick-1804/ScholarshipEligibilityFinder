package com.scholarship.finder.service;

import org.springframework.stereotype.Service;

import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Base64;

/**
 * Password hashing for local accounts.
 *
 * <p>New passwords use PBKDF2-HMAC-SHA256 with a random 16-byte salt and
 * 210,000 iterations. The stored value has the form:</p>
 *
 * <pre>pbkdf2_sha256$210000$&lt;salt-base64&gt;$&lt;hash-base64&gt;</pre>
 *
 * <p>The old project version stored a plain Base64 SHA-256 digest. Those
 * hashes are still accepted so existing accounts keep working, but they are
 * transparently upgraded to PBKDF2 after the next successful login.</p>
 */
@Service
public class PasswordService {
    private static final String PREFIX = "pbkdf2_sha256";
    private static final String SEPARATOR = "$";
    private static final int ITERATIONS = 210_000;
    private static final int SALT_BYTES = 16;
    private static final int KEY_BITS = 256;

    private final SecureRandom secureRandom = new SecureRandom();

    public String hash(String password) {
        byte[] salt = new byte[SALT_BYTES];
        secureRandom.nextBytes(salt);

        byte[] derived = derive(password, salt, ITERATIONS, KEY_BITS);
        Base64.Encoder encoder = Base64.getEncoder().withoutPadding();

        return String.join(SEPARATOR,
                PREFIX,
                Integer.toString(ITERATIONS),
                encoder.encodeToString(salt),
                encoder.encodeToString(derived));
    }

    public boolean matches(String password, String storedHash) {
        if (password == null || storedHash == null || storedHash.isBlank()) {
            return false;
        }

        if (storedHash.startsWith(PREFIX + SEPARATOR)) {
            return matchesPbkdf2(password, storedHash);
        }

        // Legacy SHA-256, kept only so older accounts are not locked out.
        return MessageDigest.isEqual(
                legacySha256(password).getBytes(StandardCharsets.UTF_8),
                storedHash.getBytes(StandardCharsets.UTF_8));
    }

    public boolean needsUpgrade(String storedHash) {
        return storedHash != null && !storedHash.startsWith(PREFIX + SEPARATOR);
    }

    private boolean matchesPbkdf2(String password, String storedHash) {
        try {
            String[] parts = storedHash.split("\\$");
            if (parts.length != 4) {
                return false;
            }

            int iterations = Integer.parseInt(parts[1]);
            byte[] salt = Base64.getDecoder().decode(parts[2]);
            byte[] expected = Base64.getDecoder().decode(parts[3]);
            byte[] actual = derive(password, salt, iterations, expected.length * 8);

            return MessageDigest.isEqual(expected, actual);
        } catch (RuntimeException ex) {
            return false;
        }
    }

    private byte[] derive(String password, byte[] salt, int iterations, int keyBits) {
        try {
            PBEKeySpec spec = new PBEKeySpec(password.toCharArray(), salt, iterations, keyBits);
            try {
                return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                        .generateSecret(spec)
                        .getEncoded();
            } finally {
                spec.clearPassword();
            }
        } catch (Exception ex) {
            throw new IllegalStateException("Password hashing is unavailable", ex);
        }
    }

    private String legacySha256(String password) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            return Base64.getEncoder().encodeToString(
                    digest.digest(password.getBytes(StandardCharsets.UTF_8)));
        } catch (Exception ex) {
            throw new IllegalStateException("Password hashing is unavailable", ex);
        }
    }
}
