# FitLife AI — API Specification

Base URL (Local): `http://localhost:8000`
Versioned API Prefix: `/api/v1`

## Stage 1 Endpoints (Implemented)
- `GET /health` — Service liveness probe (`status`, `app_name`, `version`, `environment`).
- `GET /api/v1/health` — Versioned health summary.
- `GET /api/v1/health/db` — Database connectivity and foundation table count check (`database_backend`, `connected`, `feature_flags_count`).
- `GET /api/v1/system/modules` — Returns Stage 1–10 module readiness metadata for the Admin Overview foundation.

## Planned Endpoints (Stages 2–8)
- **Stage 2 (`/api/v1/auth/*`, `/api/v1/profile/*`):** Registration, JWT login/refresh/logout, onboarding, goal calculation, dietary & language settings, GDPR-style export & deletion.
- **Stage 3 (`/api/v1/foods/*`, `/api/v1/recipes/*`, `/api/v1/meals/*`):** Indian food search (en/te/hi), raw/cooked filters, unit conversions, recipe & combination calculators, meal logging, favourites.
- **Stage 4 (`/api/v1/tracking/*`):** Daily/weekly nutrition summary, water logs, weight & body measurements, non-diagnostic nutrient gap detection.
- **Stage 5 (`/api/v1/exercises/*`, `/api/v1/workouts/*`):** Anatomy-mapped exercises, personalized 2–6 day workout generator, session/set logging, PRs & progressive overload.
- **Stage 6 (`/api/v1/ai/*`):** Multilingual Gemini coaching proxy, intent routing, natural-language meal parsing, quota status & deterministic fallback.
- **Stage 7 (`/api/v1/optimizers/*`):** Meal combination optimizer, adaptive progress intelligence, budget nutrition planner.
- **Stage 8 (`/api/v1/admin/*`):** RBAC-guarded admin management, CSV food import, audit logs, feature flags, announcements.
