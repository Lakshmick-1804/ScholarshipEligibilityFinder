package com.scholarship.finder.config;

public final class SqlCaptureContext {
    private static final ThreadLocal<SqlCaptureContext> CURRENT = new ThreadLocal<>();

    private final String pageName;
    private final String actionName;
    private final String endpoint;
    private final String httpMethod;

    private SqlCaptureContext(String pageName, String actionName, String endpoint, String httpMethod) {
        this.pageName = pageName;
        this.actionName = actionName;
        this.endpoint = endpoint;
        this.httpMethod = httpMethod;
    }

    public static void set(String pageName, String actionName, String endpoint, String httpMethod) {
        CURRENT.set(new SqlCaptureContext(pageName, actionName, endpoint, httpMethod));
    }

    public static void clear() {
        CURRENT.remove();
    }

    public static SqlCaptureContext get() {
        return CURRENT.get();
    }

    public String getPageName() { return pageName; }
    public String getActionName() { return actionName; }
    public String getEndpoint() { return endpoint; }
    public String getHttpMethod() { return httpMethod; }
}
