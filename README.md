# FitLife AI

**An intelligent personal fitness coach that understands Indian food, calculates nutrition, creates personalized workout programs, tracks progress, and communicates naturally in multiple Indian languages.**

Repository: `https://github.com/IRFAN18727/fitlife-ai`

---

## Architecture Overview

FitLife AI is a zero-cost, open-source-first monorepo with three connected applications:

1. **Android Mobile App (`mobile/`)** — Flutter + Dart + Material 3 + Riverpod + GoRouter + Dio + FL Chart + Hive/SQLite offline cache.
2. **Backend API (`backend/`)** — Python + FastAPI + Pydantic v2 + SQLAlchemy 2.0 + Alembic + PostgreSQL (Supabase free tier) / SQLite (local dev) + secure backend-only Gemini integration.
3. **Admin Portal (`admin/`)** — React + TypeScript + Vite + Tailwind CSS + Recharts with role-based access control.

See [docs/architecture.md](docs/architecture.md), [docs/database-schema.md](docs/database-schema.md), [docs/api-spec.md](docs/api-spec.md), and [docs/free-tier-limits.md](docs/free-tier-limits.md) for full technical documentation.

---

## Current Stage

- **Stage 2: Authentication and User Profiles** (Completed)
- See [DEVELOPMENT_PROGRESS.md](DEVELOPMENT_PROGRESS.md) and [CHANGELOG.md](CHANGELOG.md) for milestone tracking.

---

## Quick Start (Local Development)

### 1. Environment Setup
```bash
cp .env.example .env
```

### 2. Backend (`backend/`)
```bash
cd backend
python -m venv .venv
# Windows PowerShell: .venv\Scripts\Activate.ps1
pip install -r requirements.txt
alembic upgrade head
uvicorn app.main:app --reload --port 8000
```
Health check: `http://localhost:8000/health` and `http://localhost:8000/api/v1/health/db`

Run backend tests:
```bash
cd backend
pytest
```

### 3. Admin Portal (`admin/`)
```bash
cd admin
npm install
npm run dev
```
Admin UI: `http://localhost:5173`

Run admin tests & production build:
```bash
cd admin
npm run typecheck
npm test
npm run build
```

### 4. Flutter Mobile App (`mobile/`)
Requires Flutter SDK, Dart, Java JDK 17, and Android SDK installed locally:
```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

---

## Health & Safety Disclaimer

FitLife AI nutrition calculations, workout plans, and AI coaching suggestions are educational wellness tools and **not** medical advice, diagnosis, or prescription. Consult a qualified healthcare professional before making major dietary or exercise changes.
