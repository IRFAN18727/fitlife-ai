"""Stage 2 auth, session, profile, preferences, goals, and consent tables.

Revision ID: 0002_stage2_auth_profiles
Revises: 0001_stage1_foundation
Create Date: 2026-12-27
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "0002_stage2_auth_profiles"
down_revision: Union[str, None] = "0001_stage1_foundation"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

USER_OWNED_TABLES = (
    "user_sessions",
    "user_profiles",
    "user_preferences",
    "fitness_goals",
    "notification_preferences",
    "user_consents",
)


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", sa.String(length=36), primary_key=True),
        sa.Column("email", sa.String(length=255), nullable=False),
        sa.Column("password_hash", sa.String(length=255), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("is_verified", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("onboarding_completed", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("deleted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_users_email", "users", ["email"], unique=True)

    op.create_table(
        "user_sessions",
        sa.Column("id", sa.String(length=36), primary_key=True),
        sa.Column("user_id", sa.String(length=36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("refresh_token_hash", sa.String(length=64), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("user_agent", sa.String(length=255), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_user_sessions_user_id", "user_sessions", ["user_id"])

    op.create_table(
        "user_profiles",
        sa.Column("user_id", sa.String(length=36), sa.ForeignKey("users.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("display_name", sa.String(length=100), nullable=False),
        sa.Column("age", sa.Integer(), nullable=False),
        sa.Column("height_cm", sa.Float(), nullable=False),
        sa.Column("current_weight_kg", sa.Float(), nullable=False),
        sa.Column("target_weight_kg", sa.Float(), nullable=False),
        sa.Column("biological_sex", sa.String(length=32), nullable=False),
        sa.Column("activity_level", sa.String(length=32), nullable=False),
        sa.Column("experience_level", sa.String(length=32), nullable=False),
        sa.Column("workout_days_per_week", sa.Integer(), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "user_preferences",
        sa.Column("user_id", sa.String(length=36), sa.ForeignKey("users.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("dietary_preference", sa.String(length=32), nullable=False),
        sa.Column("allergies_json", sa.Text(), nullable=False, server_default="[]"),
        sa.Column("restrictions_json", sa.Text(), nullable=False, server_default="[]"),
        sa.Column("preferred_language", sa.String(length=8), nullable=False, server_default="en"),
        sa.Column("daily_food_budget_inr", sa.Float(), nullable=True),
        sa.Column("workout_location", sa.String(length=16), nullable=False, server_default="home"),
        sa.Column("available_equipment_json", sa.Text(), nullable=False, server_default="[]"),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "fitness_goals",
        sa.Column("id", sa.String(length=36), primary_key=True),
        sa.Column("user_id", sa.String(length=36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("goal_type", sa.String(length=40), nullable=False),
        sa.Column("bmr_estimate", sa.Integer(), nullable=False),
        sa.Column("tdee_estimate", sa.Integer(), nullable=False),
        sa.Column("calorie_target", sa.Integer(), nullable=False),
        sa.Column("calorie_range_min", sa.Integer(), nullable=False),
        sa.Column("calorie_range_max", sa.Integer(), nullable=False),
        sa.Column("protein_g", sa.Integer(), nullable=False),
        sa.Column("carbs_g", sa.Integer(), nullable=False),
        sa.Column("fat_g", sa.Integer(), nullable=False),
        sa.Column("fibre_g", sa.Integer(), nullable=False),
        sa.Column("water_ml_target", sa.Integer(), nullable=False),
        sa.Column("recommendation_summary", sa.Text(), nullable=False),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_fitness_goals_user_active", "fitness_goals", ["user_id", "is_active"])

    op.create_table(
        "notification_preferences",
        sa.Column("user_id", sa.String(length=36), sa.ForeignKey("users.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("water_reminders_enabled", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("workout_reminders_enabled", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("meal_reminders_enabled", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("quiet_hours_json", sa.Text(), nullable=False, server_default="{}"),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "user_consents",
        sa.Column("id", sa.String(length=36), primary_key=True),
        sa.Column("user_id", sa.String(length=36), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("consent_type", sa.String(length=64), nullable=False),
        sa.Column("policy_version", sa.String(length=32), nullable=False),
        sa.Column("accepted_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ip_hash", sa.String(length=64), nullable=True),
    )
    op.create_index("ix_user_consents_user_id", "user_consents", ["user_id"])

    # Enforce database-level Row-Level Security on PostgreSQL/Supabase deployments.
    if op.get_bind().dialect.name == "postgresql":
        op.execute("ALTER TABLE users ENABLE ROW LEVEL SECURITY;")
        op.execute(
            "CREATE POLICY users_self_isolation ON users "
            "USING (id = current_setting('app.current_user_id', true));"
        )
        for table_name in USER_OWNED_TABLES:
            op.execute(f"ALTER TABLE {table_name} ENABLE ROW LEVEL SECURITY;")
            op.execute(
                f"CREATE POLICY {table_name}_owner_isolation ON {table_name} "
                "USING (user_id = current_setting('app.current_user_id', true));"
            )


def downgrade() -> None:
    if op.get_bind().dialect.name == "postgresql":
        for table_name in USER_OWNED_TABLES:
            op.execute(f"DROP POLICY IF EXISTS {table_name}_owner_isolation ON {table_name};")
            op.execute(f"ALTER TABLE {table_name} DISABLE ROW LEVEL SECURITY;")
        op.execute("DROP POLICY IF EXISTS users_self_isolation ON users;")
        op.execute("ALTER TABLE users DISABLE ROW LEVEL SECURITY;")

    op.drop_index("ix_user_consents_user_id", table_name="user_consents")
    op.drop_table("user_consents")
    op.drop_table("notification_preferences")
    op.drop_index("ix_fitness_goals_user_active", table_name="fitness_goals")
    op.drop_table("fitness_goals")
    op.drop_table("user_preferences")
    op.drop_table("user_profiles")
    op.drop_index("ix_user_sessions_user_id", table_name="user_sessions")
    op.drop_table("user_sessions")
    op.drop_index("ix_users_email", table_name="users")
    op.drop_table("users")
