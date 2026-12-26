# FitLife AI — Database Schema Specification

## Design Principles
- **30 normalized tables** covering identity, nutrition, tracking, workouts, AI coaching, and admin governance.
- **UUID primary keys** for user/operational entities; integer or UUID surrogate IDs for catalog tables.
- **Strict isolation:** User-owned tables reference `users.id` with composite indexes on `(user_id, log_date)` or `(user_id, created_at)` and PostgreSQL Row-Level Security (RLS) policies in production.
- **Stage-by-stage migrations:** Alembic manages incremental schema evolution (`0001_stage1_foundation` creates initial governance/health tables; subsequent stages add domain tables cleanly without rewriting existing data).

## Complete Table Catalog

### A. Users, Onboarding & Compliance (Stage 2)
- `users` (`id`, `email` UNIQUE, `password_hash`, `is_active`, `is_verified`, `deleted_at`, `created_at`, `updated_at`)
- `user_profiles` (`user_id` PK/FK, `display_name`, `age`, `height_cm`, `current_weight_kg`, `target_weight_kg`, `biological_sex`, `activity_level`, `experience_level`, `workout_days_per_week`)
- `user_preferences` (`user_id` PK/FK, `dietary_preference`, `allergies_json`, `restrictions_json`, `preferred_language`, `daily_food_budget_inr`, `workout_location`, `available_equipment_json`)
- `fitness_goals` (`id`, `user_id` FK, `goal_type`, `calorie_target`, `protein_g`, `carbs_g`, `fat_g`, `fibre_g`, `water_ml_target`, `is_active`, `created_at`)
- `notification_preferences` (`user_id` PK/FK, `water_reminders_enabled`, `workout_reminders_enabled`, `meal_reminders_enabled`, `quiet_hours_json`)
- `user_consents` (`id`, `user_id` FK, `consent_type`, `policy_version`, `accepted_at`, `ip_hash`)

### B. Indian Food & Recipes (Stage 3)
- `food_items` (`id`, `canonical_name`, `category`, `raw_or_cooked`, `serving_unit`, `serving_weight_g`, `household_units_json`, `data_source`, `confidence_level`, `is_verified`)
- `food_nutrients` (`food_id` PK/FK, `per_100g_calories`, `protein_g`, `carbs_g`, `fat_g`, `fibre_g`, `sugar_g`, `calcium_mg`, `iron_mg`, `sodium_mg`, `potassium_mg`, `vitamin_c_mg`, `vitamin_d_mcg`)
- `food_translations` (`id`, `food_id` FK, `language_code`, `localized_name`, `regional_aliases_json`, UNIQUE `(food_id, language_code)`)
- `recipes` (`id`, `author_user_id` FK nullable, `name`, `category`, `servings`, `is_published`, `dietary_tags_json`)
- `recipe_ingredients` (`id`, `recipe_id` FK, `food_id` FK, `quantity`, `unit`, `grams_equivalent`)

### C. Nutrition, Water & Body Progress Logs (Stages 3–4)
- `meal_logs` (`id`, `user_id` FK, `log_date`, `meal_type`, `notes`)
- `meal_log_items` (`id`, `meal_log_id` FK, `food_id` FK nullable, `recipe_id` FK nullable, `quantity`, `unit`, `grams_equivalent`, `calories_snapshot`, `protein_snapshot`, `carbs_snapshot`, `fat_snapshot`, `fibre_snapshot`)
- `water_logs` (`id`, `user_id` FK, `log_date`, `amount_ml`, `logged_at`)
- `weight_logs` (`id`, `user_id` FK, `log_date`, `weight_kg`, `notes`)
- `body_measurements` (`id`, `user_id` FK, `log_date`, `waist_cm`, `chest_cm`, `arms_cm`, `thighs_cm`, `hips_cm`)

### D. Exercise Library & Workouts (Stage 5)
- `muscle_groups` (`id`, `major_group`, `subdivision`, UNIQUE `(major_group, subdivision)`)
- `exercises` (`id`, `name`, `movement_pattern`, `equipment`, `difficulty`, `location_type`, `instructions_json`, `safety_notes`, `source`, `license_info`, `media_url`)
- `exercise_muscles` (`id`, `exercise_id` FK, `muscle_group_id` FK, `role`)
- `workout_splits` (`id`, `name`, `days_per_week`, `experience_level`, `structure_json`)
- `workout_plans` (`id`, `user_id` FK, `split_id` FK, `goal_type`, `is_active`, `created_at`)
- `workout_days` (`id`, `plan_id` FK, `day_number`, `day_label`, `is_rest_day`)
- `workout_exercises` (`id`, `workout_day_id` FK, `exercise_id` FK, `order_index`, `target_sets`, `rep_min`, `rep_max`, `rest_seconds`, `alternative_exercise_ids_json`)
- `workout_sessions` (`id`, `user_id` FK, `workout_day_id` FK, `started_at`, `ended_at`, `duration_minutes`, `status`)
- `workout_sets` (`id`, `session_id` FK, `exercise_id` FK, `set_number`, `reps_completed`, `weight_kg`, `rpe`)
- `personal_records` (`id`, `user_id` FK, `exercise_id` FK, `max_weight_kg`, `best_reps`, `achieved_at`)

### E. AI Coach & Administration (Stages 1, 6, 8)
- `chat_conversations` (`id`, `user_id` FK, `title`, `language_code`, `created_at`)
- `chat_messages` (`id`, `conversation_id` FK, `sender`, `intent`, `content`, `structured_actions_json`, `is_fallback`, `created_at`)
- `admin_roles` (`id`, `user_id` FK UNIQUE, `role_name`, `granted_by`)
- `audit_logs` (`id`, `actor_user_id`, `action`, `target_type`, `target_id`, `metadata_json`, `created_at`)
- `feature_flags` (`key` PK, `is_enabled`, `description`, `config_json`, `updated_at`)
