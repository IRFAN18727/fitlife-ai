"""Health check and system foundation endpoints."""

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.database import check_database_health, get_db
from app.models.foundation import FeatureFlag
from app.schemas.health import (
    DatabaseHealthResponse,
    HealthResponse,
    ModuleStatusItem,
    SystemModulesResponse,
)

router = APIRouter(tags=["health"])

ROADMAP_MODULES = [
    ModuleStatusItem(stage=1, name="Architecture & Foundation", status="active", completion_percent=100),
    ModuleStatusItem(stage=2, name="Auth & User Profiles", status="active", completion_percent=100),
    ModuleStatusItem(stage=3, name="Indian Nutrition Engine", status="planned", completion_percent=0),
    ModuleStatusItem(stage=4, name="Tracking & Gap Detection", status="planned", completion_percent=0),
    ModuleStatusItem(stage=5, name="Smart Workout Engine", status="planned", completion_percent=0),
    ModuleStatusItem(stage=6, name="Multilingual AI Coach", status="planned", completion_percent=0),
    ModuleStatusItem(stage=7, name="Optimizers & Budget Planner", status="planned", completion_percent=0),
    ModuleStatusItem(stage=8, name="Admin Management Portal", status="planned", completion_percent=0),
    ModuleStatusItem(stage=9, name="QA & Security Audit", status="planned", completion_percent=0),
    ModuleStatusItem(stage=10, name="Deployment & Release", status="planned", completion_percent=0),
]


@router.get("/health", response_model=HealthResponse)
def health_check(settings: Annotated[Settings, Depends(get_settings)]) -> HealthResponse:
    """Return service liveness metadata."""
    return HealthResponse(
        status="ok",
        app_name=settings.app_name,
        version=settings.app_version,
        environment=settings.app_env,
    )


@router.get("/health/db", response_model=DatabaseHealthResponse)
def database_health_check(
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> DatabaseHealthResponse:
    """Verify database connectivity and foundation table availability."""
    try:
        connected = check_database_health(db)
        flags_count = db.scalar(select(func.count()).select_from(FeatureFlag)) or 0
    except SQLAlchemyError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Database health check failed. Ensure migrations have been applied.",
        ) from exc

    return DatabaseHealthResponse(
        status="ok" if connected else "degraded",
        database_backend=settings.database_backend,
        connected=connected,
        feature_flags_count=flags_count,
    )


@router.get("/system/modules", response_model=SystemModulesResponse)
def get_system_modules(
    settings: Annotated[Settings, Depends(get_settings)],
) -> SystemModulesResponse:
    """Return current stage readiness and non-sensitive capability flags."""
    return SystemModulesResponse(
        current_stage=2,
        ai_configured=bool(settings.gemini_api_key.strip()),
        modules=ROADMAP_MODULES,
    )
