package com.moviebooking.backend.service;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Brute-force protection: after 5 failed logins from the same IP for the same email,
 * further attempts are blocked for 15 minutes. State is kept in memory, so it resets
 * when the app restarts. For several servers, move this to Redis.
 */
@Service
public class LoginAttemptService {

    private static final int MAX_FAILURES = 5;
    private static final long WINDOW_MS = 15 * 60 * 1000L;

    private static final class Attempt {
        int failures;
        long windowStart;
    }

    private final Map<String, Attempt> attempts = new ConcurrentHashMap<>();

    public void checkAllowed(String key) {
        Attempt a = attempts.get(key);
        if (a == null) return;
        synchronized (a) {
            long now = System.currentTimeMillis();
            if (now - a.windowStart > WINDOW_MS) {
                attempts.remove(key);
                return;
            }
            if (a.failures >= MAX_FAILURES) {
                throw new ResponseStatusException(HttpStatus.TOO_MANY_REQUESTS,
                        "Too many failed attempts. Try again in 15 minutes.");
            }
        }
    }

    public void recordFailure(String key) {
        if (attempts.size() > 10_000) {
            long now = System.currentTimeMillis();
            attempts.values().removeIf(x -> now - x.windowStart > WINDOW_MS);
        }
        Attempt a = attempts.computeIfAbsent(key, k -> {
            Attempt n = new Attempt();
            n.windowStart = System.currentTimeMillis();
            return n;
        });
        synchronized (a) {
            a.failures++;
        }
    }

    public void reset(String key) {
        attempts.remove(key);
    }
}
