"""Lightweight sliding-window in-memory rate limiter for auth endpoints."""

import time
from collections import defaultdict, deque
from threading import Lock

from fastapi import HTTPException, Request, status

from app.core.config import get_settings


class SlidingWindowRateLimiter:
    """Thread-safe per-key sliding-window request limiter."""

    def __init__(self) -> None:
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._lock = Lock()

    def check(self, key: str, limit: int, window_seconds: int = 60) -> None:
        now = time.monotonic()
        cutoff = now - window_seconds
        with self._lock:
            bucket = self._hits[key]
            while bucket and bucket[0] < cutoff:
                bucket.popleft()
            if len(bucket) >= limit:
                raise HTTPException(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    detail="Too many authentication attempts. Please wait a minute and try again.",
                )
            bucket.append(now)

    def reset(self) -> None:
        with self._lock:
            self._hits.clear()


auth_rate_limiter = SlidingWindowRateLimiter()


def enforce_auth_rate_limit(request: Request) -> None:
    """FastAPI dependency enforcing per-IP auth rate limits when enabled."""
    settings = get_settings()
    if not settings.rate_limit_enabled:
        return
    client_host = request.client.host if request.client else "unknown"
    key = f"{request.url.path}:{client_host}"
    auth_rate_limiter.check(key=key, limit=settings.auth_rate_limit_per_minute, window_seconds=60)
