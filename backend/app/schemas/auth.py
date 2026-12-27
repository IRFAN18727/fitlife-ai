"""Pydantic schemas for authentication and session management."""

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, EmailStr, Field, field_validator


class RegisterRequest(BaseModel):
    """User account registration payload with mandatory privacy consent."""

    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    consent_accepted: bool
    preferred_language: Literal["en", "te", "hi"] = "en"

    @field_validator("consent_accepted")
    @classmethod
    def must_accept_consent(cls, value: bool) -> bool:
        if not value:
            raise ValueError("Explicit consent to privacy policy and terms is required.")
        return value


class LoginRequest(BaseModel):
    """Email and password login payload."""

    email: EmailStr
    password: str = Field(min_length=1, max_length=128)


class RefreshRequest(BaseModel):
    """Refresh token rotation payload."""

    refresh_token: str = Field(min_length=10)


class LogoutRequest(BaseModel):
    """Optional refresh token payload for explicit session revocation."""

    refresh_token: str | None = None


class UserSummary(BaseModel):
    """Public-safe authenticated user summary."""

    id: str
    email: EmailStr
    is_active: bool
    onboarding_completed: bool
    created_at: datetime


class TokenResponse(BaseModel):
    """JWT access + refresh token pair returned on auth events."""

    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserSummary
