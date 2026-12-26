# FitLife AI — Technical Architecture

## 1. System Components

1. **Mobile Client (`mobile/`)**
   - Framework: Flutter (Material 3, light & dark themes).
   - State Management: Riverpod (`flutter_riverpod`).
   - Routing: GoRouter (`StatefulShellRoute.indexedStack`) with 5 primary destinations: Home, Nutrition, Workout, AI Coach, Profile.
   - Networking: Dio with typed error handling, auth interceptors (Stage 2+), and explicit timeout/offline states.
   - Local Storage: SQLite / Hive (offline cache for food database, workout plans, and queued logs).
   - Charts: `fl_chart`.

2. **Backend Service (`backend/`)**
   - Framework: FastAPI (Python 3.11+).
   - Validation: Pydantic v2 + `pydantic-settings`.
   - Persistence: SQLAlchemy 2.0 ORM + Alembic migrations.
   - Databases: SQLite (`fitlife_local.db`) for zero-setup local development; PostgreSQL (Supabase free tier or self-hosted Docker) for production with Row-Level Security (RLS).
   - Security: JWT Bearer auth, Argon2/bcrypt password hashing, per-endpoint rate limiting, strict server-side RBAC for admin routes, zero secrets in client bundles.

3. **Admin Dashboard (`admin/`)**
   - Framework: React 18 + TypeScript + Vite + Tailwind CSS + Recharts.
   - Modules (Stages 1–8): Overview, Users, Food DB, Recipes, Exercises, AI Management, Analytics, Content, System Settings.
   - Security: Admin-only JWT login; never ships Supabase `service_role` keys to the browser.

## 2. External Integrations & Deterministic Fallbacks

| Integration | Purpose | Auth | Fallback Strategy |
|---|---|---|---|
| **ICMR-NIN IFCT** | Verified Indian food composition data | Local dataset | Bundled verified local database in PostgreSQL/SQLite |
| **Open Food Facts API** | Packaged Indian/global barcode & food lookup | None (User-Agent required) | Local DB search + graceful degradation on timeout/429 |
| **wger Exercise API** | Open-source exercise definitions & muscle mapping | Public GET / optional token | Local verified exercise + anatomy seed table |
| **Gemini API (Free Tier)** | Multilingual (`en`, `te`, `hi`) coaching responses | Backend `GEMINI_API_KEY` | Deterministic Python nutrition/workout calculator + localized template responses on quota exhaustion (`429`) or offline |

## 3. Core Design Rules
- Calculations (BMR, TDEE, macros, nutrient gaps, recipe totals, meal optimization, workout volume) are **always** computed deterministically in backend Python services.
- Raw vs. cooked food values are strictly separated (`raw_or_cooked` enum) and never blended.
- No fabricated precision: missing micronutrient values remain `null` and are surfaced transparently.
