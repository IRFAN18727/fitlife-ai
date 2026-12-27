"""Authentication endpoints: register, login, refresh, logout, and current user."""

from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import bearer_scheme, get_current_user
from app.core.config import Settings, get_settings
from app.core.database import get_db
from app.core.rate_limit import enforce_auth_rate_limit
from app.core.security import (
    TokenValidationError,
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    hash_token,
    verify_password,
)
from app.models.user import (
    NotificationPreference,
    User,
    UserConsent,
    UserPreference,
    UserSession,
)
from app.schemas.auth import (
    LoginRequest,
    LogoutRequest,
    RefreshRequest,
    RegisterRequest,
    TokenResponse,
    UserSummary,
)

router = APIRouter(prefix="/auth", tags=["auth"])


def _ensure_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)


def _issue_session_tokens(
    db: Session,
    user: User,
    settings: Settings,
    user_agent: str | None = None,
) -> TokenResponse:
    session = UserSession(
        user_id=user.id,
        refresh_token_hash="pending",
        expires_at=datetime.now(UTC),
        user_agent=(user_agent or "")[:255] or None,
    )
    db.add(session)
    db.flush()

    access_token = create_access_token(user_id=user.id, session_id=session.id, settings=settings)
    refresh_token, expires_at = create_refresh_token(
        user_id=user.id, session_id=session.id, settings=settings
    )
    session.refresh_token_hash = hash_token(refresh_token)
    session.expires_at = expires_at
    db.commit()
    db.refresh(user)

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        expires_in=settings.access_token_expire_minutes * 60,
        user=UserSummary(
            id=user.id,
            email=user.email,
            is_active=user.is_active,
            onboarding_completed=user.onboarding_completed,
            created_at=user.created_at,
        ),
    )


@router.post(
    "/register",
    response_model=TokenResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(enforce_auth_rate_limit)],
)
def register_user(
    payload: RegisterRequest,
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> TokenResponse:
    """Register a new user account with explicit consent and initialize default preferences."""
    normalized_email = payload.email.strip().lower()
    existing = db.scalar(select(User).where(User.email == normalized_email))
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        )

    user = User(
        email=normalized_email,
        password_hash=hash_password(payload.password),
        is_active=True,
        onboarding_completed=False,
    )
    db.add(user)
    db.flush()

    client_host = request.client.host if request.client else ""
    db.add(
        UserConsent(
            user_id=user.id,
            consent_type="privacy_and_terms",
            policy_version=settings.policy_version,
            ip_hash=hash_token(client_host) if client_host else None,
        )
    )
    db.add(
        UserPreference(
            user_id=user.id,
            dietary_preference="vegetarian",
            preferred_language=payload.preferred_language,
            workout_location="home",
        )
    )
    db.add(NotificationPreference(user_id=user.id))

    return _issue_session_tokens(
        db=db,
        user=user,
        settings=settings,
        user_agent=request.headers.get("user-agent"),
    )


@router.post(
    "/login",
    response_model=TokenResponse,
    dependencies=[Depends(enforce_auth_rate_limit)],
)
def login_user(
    payload: LoginRequest,
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> TokenResponse:
    """Authenticate an existing user and issue fresh JWT access/refresh tokens."""
    normalized_email = payload.email.strip().lower()
    user = db.scalar(select(User).where(User.email == normalized_email))
    if (
        user is None
        or not user.is_active
        or user.deleted_at is not None
        or not verify_password(payload.password, user.password_hash)
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password.",
        )

    return _issue_session_tokens(
        db=db,
        user=user,
        settings=settings,
        user_agent=request.headers.get("user-agent"),
    )


@router.post("/refresh", response_model=TokenResponse)
def refresh_tokens(
    payload: RefreshRequest,
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> TokenResponse:
    """Rotate refresh token and return a new access/refresh token pair."""
    try:
        claims = decode_token(payload.refresh_token, settings=settings, expected_type="refresh")
    except TokenValidationError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired refresh token.",
        ) from exc

    session_id = str(claims["sid"])
    user_id = str(claims["sub"])
    session = db.get(UserSession, session_id)
    now = datetime.now(UTC)

    if (
        session is None
        or session.user_id != user_id
        or session.revoked_at is not None
        or _ensure_utc(session.expires_at) <= now
        or session.refresh_token_hash != hash_token(payload.refresh_token)
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Refresh session is invalid or revoked.",
        )

    user = db.get(User, user_id)
    if user is None or not user.is_active or user.deleted_at is not None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User account is inactive or deleted.",
        )

    new_access = create_access_token(user_id=user.id, session_id=session.id, settings=settings)
    new_refresh, new_exp = create_refresh_token(
        user_id=user.id, session_id=session.id, settings=settings
    )
    session.refresh_token_hash = hash_token(new_refresh)
    session.expires_at = new_exp
    db.commit()

    return TokenResponse(
        access_token=new_access,
        refresh_token=new_refresh,
        expires_in=settings.access_token_expire_minutes * 60,
        user=UserSummary(
            id=user.id,
            email=user.email,
            is_active=user.is_active,
            onboarding_completed=user.onboarding_completed,
            created_at=user.created_at,
        ),
    )


@router.post("/logout", status_code=status.HTTP_200_OK)
def logout_user(
    current_user: Annotated[User, Depends(get_current_user)],
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
    payload: LogoutRequest | None = None,
) -> dict[str, str]:
    """Revoke the current access session (and optional refresh session)."""
    session_ids: set[str] = set()
    if credentials is not None:
        claims = decode_token(credentials.credentials, settings=settings, expected_type="access")
        session_ids.add(str(claims["sid"]))
    if payload and payload.refresh_token:
        try:
            refresh_claims = decode_token(
                payload.refresh_token, settings=settings, expected_type="refresh"
            )
            if str(refresh_claims["sub"]) == current_user.id:
                session_ids.add(str(refresh_claims["sid"]))
        except TokenValidationError:
            pass

    now = datetime.now(UTC)
    for sid in session_ids:
        session = db.get(UserSession, sid)
        if session is not None and session.user_id == current_user.id and session.revoked_at is None:
            session.revoked_at = now
    db.commit()

    return {"status": "logged_out"}


@router.get("/me", response_model=UserSummary)
def get_me(current_user: Annotated[User, Depends(get_current_user)]) -> UserSummary:
    """Return the authenticated user's account summary."""
    return UserSummary(
        id=current_user.id,
        email=current_user.email,
        is_active=current_user.is_active,
        onboarding_completed=current_user.onboarding_completed,
        created_at=current_user.created_at,
    )
