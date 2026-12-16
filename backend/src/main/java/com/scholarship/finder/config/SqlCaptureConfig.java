package com.scholarship.finder.config;

import com.scholarship.finder.service.SqlQueryLogService;
import org.springframework.beans.BeansException;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.config.BeanPostProcessor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import javax.sql.DataSource;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.Statement;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

@Configuration
public class SqlCaptureConfig {

    @Bean
    public static BeanPostProcessor sqlCaptureDataSourceBeanPostProcessor(ObjectProvider<SqlQueryLogService> logServiceProvider) {
        return new BeanPostProcessor() {
            @Override
            public Object postProcessAfterInitialization(Object bean, String beanName) throws BeansException {
                if (bean instanceof DataSource && !(bean instanceof SqlCaptureDataSourceMarker)) {
                    return wrapDataSource((DataSource) bean, logServiceProvider);
                }
                return bean;
            }
        };
    }

    interface SqlCaptureDataSourceMarker { }

    private static DataSource wrapDataSource(DataSource target, ObjectProvider<SqlQueryLogService> logServiceProvider) {
        InvocationHandler handler = (proxy, method, args) -> {
            if (method.getDeclaringClass() == Object.class) {
                return method.invoke(target, args);
            }
            String name = method.getName();
            if ("unwrap".equals(name) && args != null && args.length == 1 && args[0] instanceof Class<?>) {
                Class<?> iface = (Class<?>) args[0];
                if (iface.isInstance(proxy)) return proxy;
                return target.unwrap(iface);
            }
            if ("isWrapperFor".equals(name) && args != null && args.length == 1 && args[0] instanceof Class<?>) {
                Class<?> iface = (Class<?>) args[0];
                return iface.isInstance(proxy) || target.isWrapperFor(iface);
            }
            Object result = invoke(target, method, args);
            if ("getConnection".equals(name) && result instanceof Connection) {
                return wrapConnection((Connection) result, logServiceProvider);
            }
            return result;
        };
        Set<Class<?>> interfaces = collectInterfaces(target.getClass(), DataSource.class);
        interfaces.add(SqlCaptureDataSourceMarker.class);
        return (DataSource) Proxy.newProxyInstance(DataSource.class.getClassLoader(),
                interfaces.toArray(new Class<?>[0]), handler);
    }

    private static Connection wrapConnection(Connection target, ObjectProvider<SqlQueryLogService> logServiceProvider) {
        InvocationHandler handler = (proxy, method, args) -> {
            if (method.getDeclaringClass() == Object.class) {
                return method.invoke(target, args);
            }
            String name = method.getName();
            if ("unwrap".equals(name) && args != null && args.length == 1 && args[0] instanceof Class<?>) {
                Class<?> iface = (Class<?>) args[0];
                if (iface.isInstance(proxy)) return proxy;
                return target.unwrap(iface);
            }
            if ("isWrapperFor".equals(name) && args != null && args.length == 1 && args[0] instanceof Class<?>) {
                Class<?> iface = (Class<?>) args[0];
                return iface.isInstance(proxy) || target.isWrapperFor(iface);
            }
            Object result = invoke(target, method, args);
            if (result instanceof Statement) {
                String sql = (args != null && args.length > 0 && args[0] instanceof String) ? (String) args[0] : null;
                if (result instanceof CallableStatement) {
                    return wrapStatement((CallableStatement) result, sql, logServiceProvider, CallableStatement.class);
                }
                if (result instanceof PreparedStatement) {
                    return wrapStatement((PreparedStatement) result, sql, logServiceProvider, PreparedStatement.class);
                }
                return wrapStatement((Statement) result, null, logServiceProvider, Statement.class);
            }
            return result;
        };
        Set<Class<?>> interfaces = collectInterfaces(target.getClass(), Connection.class);
        return (Connection) Proxy.newProxyInstance(Connection.class.getClassLoader(),
                interfaces.toArray(new Class<?>[0]), handler);
    }

    @SuppressWarnings("unchecked")
    private static <T extends Statement> T wrapStatement(T target, String preparedSql, ObjectProvider<SqlQueryLogService> logServiceProvider, Class<T> primary) {
        InvocationHandler handler = (proxy, method, args) -> {
            if (method.getDeclaringClass() == Object.class) {
                return method.invoke(target, args);
            }
            String name = method.getName();
            if ("unwrap".equals(name) && args != null && args.length == 1 && args[0] instanceof Class<?>) {
                Class<?> iface = (Class<?>) args[0];
                if (iface.isInstance(proxy)) return proxy;
                return target.unwrap(iface);
            }
            if ("isWrapperFor".equals(name) && args != null && args.length == 1 && args[0] instanceof Class<?>) {
                Class<?> iface = (Class<?>) args[0];
                return iface.isInstance(proxy) || target.isWrapperFor(iface);
            }
            if (isExecuteMethod(name)) {
                String sql = extractSql(preparedSql, args);
                if (SqlCaptureBypass.isBypassed() || sql == null || sql.isBlank()) {
                    return invoke(target, method, args);
                }
                try {
                    Object result = invoke(target, method, args);
                    int rows = extractRowsAffected(name, result, target);
                    safeRecord(logServiceProvider, sql, true, rows, null);
                    return result;
                } catch (Throwable t) {
                    Throwable root = unwrapThrowable(t);
                    safeRecord(logServiceProvider, sql, false, -1, root.getMessage());
                    throw t;
                }
            }
            return invoke(target, method, args);
        };
        Set<Class<?>> interfaces = collectInterfaces(target.getClass(), primary);
        return (T) Proxy.newProxyInstance(primary.getClassLoader(), interfaces.toArray(new Class<?>[0]), handler);
    }

    private static boolean isExecuteMethod(String name) {
        return "execute".equals(name) || "executeQuery".equals(name) || "executeUpdate".equals(name)
                || "executeLargeUpdate".equals(name) || "executeBatch".equals(name) || "executeLargeBatch".equals(name);
    }

    private static String extractSql(String preparedSql, Object[] args) {
        if (preparedSql != null && !preparedSql.isBlank()) return preparedSql;
        if (args != null && args.length > 0 && args[0] instanceof String s && !s.isBlank()) return s;
        return null;
    }

    private static int extractRowsAffected(String methodName, Object result, Statement target) {
        try {
            if ("executeUpdate".equals(methodName) || "executeLargeUpdate".equals(methodName)) {
                if (result instanceof Number n) return n.intValue();
            }
            if ("executeBatch".equals(methodName) || "executeLargeBatch".equals(methodName)) {
                if (result instanceof int[] arr) {
                    int sum = 0; for (int v : arr) { if (v > 0) sum += v; } return sum;
                }
                if (result instanceof long[] arr) {
                    long sum = 0; for (long v : arr) { if (v > 0) sum += v; } return (int) Math.min(Integer.MAX_VALUE, sum);
                }
            }
            if ("executeQuery".equals(methodName)) return 0;
            if ("execute".equals(methodName)) {
                if (result instanceof Boolean b && !b) {
                    int c = target.getUpdateCount();
                    return c < 0 ? 0 : c;
                }
                return 0;
            }
        } catch (Exception ignored) {
        }
        return -1;
    }

    private static void safeRecord(ObjectProvider<SqlQueryLogService> provider, String sql, boolean success, int rows, String error) {
        try {
            SqlQueryLogService service = provider.getIfAvailable();
            if (service != null) {
                service.record(sql, success, rows, error);
            }
        } catch (Exception ignored) {
            // Never break application SQL execution.
        }
    }

    private static Object invoke(Object target, Method method, Object[] args) throws Throwable {
        try {
            return method.invoke(target, args);
        } catch (InvocationTargetException e) {
            throw e.getCause() != null ? e.getCause() : e;
        }
    }

    private static Throwable unwrapThrowable(Throwable t) {
        if (t instanceof InvocationTargetException ite && ite.getCause() != null) return ite.getCause();
        return t;
    }

    private static Set<Class<?>> collectInterfaces(Class<?> type, Class<?> primary) {
        Set<Class<?>> out = new HashSet<>();
        out.add(primary);
        Class<?> c = type;
        while (c != null) {
            out.addAll(Arrays.asList(c.getInterfaces()));
            c = c.getSuperclass();
        }
        return out;
    }
}
