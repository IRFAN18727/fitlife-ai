"""Password hashing, token hashing, and JWT access/refresh helpers."""

import hashlib
import uuid
from datetime import UTC, datetime, timedelta
from typing import Any

import bcrypt
import jwt

from app.core.config import Settings


class TokenValidationError(Exception):
    """Raised when a JWT token is expired, malformed, or wrong token type."""


def hash_password(password: str) -> str:
    """Hash a plaintext password using bcrypt."""
    salt = bcrypt.gensalt(rounds=12)
    return bcrypt.hashpw(password.encode("utf-8"), salt).decode("utf-8")


def verify_password(password: str, password_hash: str) -> bool:
    """Verify a plaintext password against a stored bcrypt hash."""
    try:
        return bcrypt.checkpw(password.encode("utf-8"), password_hash.encode("utf-8"))
    except ValueError:
        return False


def hash_token(raw_value: str) -> str:
    """Return deterministic SHA-256 hex digest for session tokens or IP addresses."""
    return hashlib.sha256(raw_value.encode("utf-8")).hexdigest()


def create_access_token(user_id: str, session_id: str, settings: Settings) -> str:
    """Issue a short-lived signed JWT access token."""
    now = datetime.now(UTC)
    payload = {
        "sub": user_id,
        "sid": session_id,
        "type": "access",
        "jti": str(uuid.uuid4()),
        "iat": int(now.timestamp()),
        "exp": int((now + timedelta(minutes=settings.access_token_expire_minutes)).timestamp()),
    }
    return jwt.encode(payload, settings.jwt_secret_key, algorithm=settings.jwt_algorithm)


def create_refresh_token(user_id: str, session_id: str, settings: Settings) -> tuple[str, datetime]:
    """Issue a signed JWT refresh token alongside its UTC expiration timestamp."""
    now = datetime.now(UTC)
    expires_at = now + timedelta(days=settings.refresh_token_expire_days)
    payload = {
        "sub": user_id,
        "sid": session_id,
        "type": "refresh",
        "jti": str(uuid.uuid4()),
        "iat": int(now.timestamp()),
        "exp": int(expires_at.timestamp()),
    }
    token = jwt.encode(payload, settings.jwt_secret_key, algorithm=settings.jwt_algorithm)
    return token, expires_at


def decode_token(token: str, settings: Settings, expected_type: str) -> dict[str, Any]:
    """Decode and validate JWT signature, expiry, and expected token type."""
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret_key,
            algorithms=[settings.jwt_algorithm],
        )
    except jwt.PyJWTError as exc:
        raise TokenValidationError("Invalid or expired token") from exc

    if payload.get("type") != expected_type or not payload.get("sub") or not payload.get("sid"):
        raise TokenValidationError("Unexpected token type or claims")

    return payload
