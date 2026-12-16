package com.scholarship.finder.config;

public final class SqlCaptureBypass {
    private static final ThreadLocal<Boolean> BYPASS = ThreadLocal.withInitial(() -> false);

    private SqlCaptureBypass() {}

    public static boolean isBypassed() {
        return Boolean.TRUE.equals(BYPASS.get());
    }

    public static void set(boolean value) {
        BYPASS.set(value);
    }

    public static void clear() {
        BYPASS.remove();
    }
}
