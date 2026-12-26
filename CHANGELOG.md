# Changelog

All notable changes to **FitLife AI** are documented in this file.

## [0.1.0] - Stage 1: Architecture and Foundation (2026-12-27)
### Added
- Monorepo directory architecture (`backend/`, `admin/`, `mobile/`, `docs/`, `.github/workflows/`).
- Architecture, 30-table normalized database schema, API specification, and free-tier constraints documentation.
- FastAPI backend foundation with Pydantic settings, SQLAlchemy 2.0, Alembic migration `0001_stage1_foundation`, `/health` and `/api/v1/health/db` endpoints, and pytest smoke suite.
- React + TypeScript + Vite + Tailwind CSS + Recharts Admin Portal foundation with live backend health status and Vitest suite.
- Flutter + Dart + Material 3 + Riverpod + GoRouter + Dio foundation app with 5-tab navigation (`Home`, `Nutrition`, `Workout`, `AI Coach`, `Profile`), light/dark themes, en/te/hi localization foundation, and reusable loading/empty/error/offline widgets.
- GitHub Actions CI workflows for Backend, Admin, and Flutter.
