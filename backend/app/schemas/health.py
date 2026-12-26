"""Health and foundation system status schemas."""

from pydantic import BaseModel


class HealthResponse(BaseModel):
    """Standard service health response."""

    status: str
    app_name: str
    version: str
    environment: str


class DatabaseHealthResponse(BaseModel):
    """Database connectivity and schema readiness response."""

    status: str
    database_backend: str
    connected: bool
    feature_flags_count: int


class ModuleStatusItem(BaseModel):
    """Stage/module implementation status for Admin Foundation Overview."""

    stage: int
    name: str
    status: str
    completion_percent: int


class SystemModulesResponse(BaseModel):
    """Overview of the 10-stage platform build status."""

    current_stage: int
    ai_configured: bool
    modules: list[ModuleStatusItem]
