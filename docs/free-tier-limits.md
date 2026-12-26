# FitLife AI — Free-Tier Constraints & Mitigation Plan

This project operates with **zero recurring financial spend**.

1. **Supabase Free Tier:**
   - 500 MB PostgreSQL storage, 50,000 Monthly Active Users, up to 2 active free projects, inactivity auto-pause after 7 days.
   - Mitigation: Lean normalized schema, local SQLite default, and Docker Compose PostgreSQL support for self-hosting.
2. **Gemini API Free Tier:**
   - Strict requests-per-minute (RPM) and requests-per-day (RPD) limits; free-tier usage is subject to Google's API terms.
   - Mitigation: Backend-only API proxy, per-user rate limits, compact structured prompts, deterministic fallback on quota exhaustion (`429`) or offline mode, and zero silent upgrades to paid models.
3. **Free Backend Hosting (Render / Koyeb / Fly free allowances):**
   - Cold starts / sleep after inactivity, constrained memory (e.g., 512 MB), no uptime SLA.
   - Mitigation: Stateless FastAPI workers, low memory footprint, and offline-first Flutter caching.
4. **Static Admin Hosting (GitHub Pages / Cloudflare Pages / Vercel Hobby):**
   - Hobby/non-commercial limits or monthly bandwidth caps.
   - Mitigation: Standard Vite static build (`admin/dist`) portable across any static host.
5. **External Nutrition & Exercise APIs (Open Food Facts, wger):**
   - Rate limits and variable completeness.
   - Mitigation: Local verified Indian food & exercise datasets, source/confidence metadata, and explicit error handling.
6. **Google Play Store (Stage 10 Note):**
   - Generating signed `.aab` builds and testing on physical Android devices costs **nothing**.
   - Publishing to Google Play requires a mandatory one-time **USD 25** Google Play Console registration fee (will be documented separately in Stage 10; no payment will be initiated without explicit user approval).
