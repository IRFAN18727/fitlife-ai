# Changelog

All notable changes to **FitLife AI** are documented in this file.

## [0.2.0] - Stage 2: Authentication and User Profiles (2026-12-27)
### Added
- Alembic migration `0002_stage2_auth_profiles` with `users`, `user_sessions`, `user_profiles`, `user_preferences`, `fitness_goals`, `notification_preferences`, `user_consents`, and conditional PostgreSQL Row-Level Security (RLS) policies.
- JWT access + refresh token rotation (`PyJWT`), `bcrypt` password hashing, auth rate limiting, and explicit consent capture.
- Complete Module A onboarding endpoint (`PUT /api/v1/profile/onboarding`), deterministic Mifflin-St Jeor conservative target calculator (`services/goal_calculator.py`), profile/preference editing (`PATCH /api/v1/profile`), data export (`GET /api/v1/profile/export`), and account deletion (`DELETE /api/v1/profile/account`).
- Backend pytest coverage for auth lifecycle, rate limiting, goal calculations, user isolation, export, and deletion.
- Flutter Login, Register (with consent), Onboarding wizard, personalized Dashboard summary, Profile edit/export/delete/logout, and GoRouter auth/onboarding guards (`mobile/test/widget_test.dart`).

## [0.1.0] - Stage 1: Architecture and Foundation (2026-12-27)
### Added
- Monorepo directory architecture (`backend/`, `admin/`, `mobile/`, `docs/`, `.github/workflows/`).
- Architecture, 30-table normalized database schema, API specification, and free-tier constraints documentation.
- FastAPI backend foundation with Pydantic settings, SQLAlchemy 2.0, Alembic migration `0001_stage1_foundation`, `/health` and `/api/v1/health/db` endpoints, and pytest smoke suite.
- React + TypeScript + Vite + Tailwind CSS + Recharts Admin Portal foundation with live backend health status and Vitest suite.
- Flutter + Dart + Material 3 + Riverpod + GoRouter + Dio foundation app with 5-tab navigation (`Home`, `Nutrition`, `Workout`, `AI Coach`, `Profile`), light/dark themes, en/te/hi localization foundation, and reusable loading/empty/error/offline widgets.
- GitHub Actions CI workflows for Backend, Admin, and Flutter.
