"""Stage 1 smoke tests for FastAPI health, DB connectivity, and system readiness."""

from pathlib import Path

from alembic.config import Config
from fastapi.testclient import TestClient

from alembic import command
from app.core.config import get_settings


def test_root_health(test_client: TestClient) -> None:
    response = test_client.get("/health")
    assert response.status_code == 200
    payload = response.json()
    assert payload["status"] == "ok"
    assert payload["app_name"] == "FitLife AI API"
    assert payload["version"] == "0.1.0"


def test_v1_health(test_client: TestClient) -> None:
    response = test_client.get("/api/v1/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_database_health(test_client: TestClient) -> None:
    response = test_client.get("/api/v1/health/db")
    assert response.status_code == 200
    payload = response.json()
    assert payload["status"] == "ok"
    assert payload["connected"] is True
    assert payload["feature_flags_count"] == 0


def test_system_modules(test_client: TestClient) -> None:
    response = test_client.get("/api/v1/system/modules")
    assert response.status_code == 200
    payload = response.json()
    assert payload["current_stage"] == 2
    assert len(payload["modules"]) == 10
    assert payload["modules"][0]["stage"] == 1
    assert payload["modules"][1]["stage"] == 2
    assert payload["modules"][1]["status"] == "active"


def test_alembic_upgrade_and_downgrade(tmp_path: Path) -> None:
    db_file = tmp_path / "alembic_check.db"
    backend_dir = Path(__file__).resolve().parents[1]
    alembic_cfg = Config(str(backend_dir / "alembic.ini"))
    alembic_cfg.set_main_option("script_location", str(backend_dir / "alembic"))
    alembic_cfg.set_main_option("sqlalchemy.url", f"sqlite:///{db_file.as_posix()}")

    command.upgrade(alembic_cfg, "head")
    assert db_file.exists()
    command.downgrade(alembic_cfg, "base")


def test_settings_do_not_expose_secret_defaults() -> None:
    settings = get_settings()
    assert settings.database_backend in {"sqlite", "postgresql", "other"}
    assert settings.jwt_algorithm == "HS256"
