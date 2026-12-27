"""Pydantic schemas for user onboarding, profile editing, and data portability."""

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field

from app.schemas.auth import UserSummary

BiologicalSex = Literal["male", "female", "prefer_not_to_say"]
ActivityLevel = Literal[
    "sedentary",
    "lightly_active",
    "moderately_active",
    "very_active",
    "extra_active",
]
ExperienceLevel = Literal["beginner", "intermediate", "advanced"]
DietaryPreference = Literal[
    "vegetarian",
    "eggetarian",
    "non_vegetarian",
    "vegan",
    "jain",
]
GoalType = Literal[
    "weight_gain",
    "weight_loss",
    "maintenance",
    "muscle_building",
    "fat_loss_muscle_retention",
]
WorkoutLocation = Literal["gym", "home", "both"]
LanguageCode = Literal["en", "te", "hi"]


class OnboardingRequest(BaseModel):
    """Complete Module A onboarding questionnaire payload."""

    display_name: str = Field(min_length=2, max_length=100)
    age: int = Field(ge=13, le=100)
    height_cm: float = Field(ge=100.0, le=250.0)
    current_weight_kg: float = Field(ge=25.0, le=300.0)
    target_weight_kg: float = Field(ge=25.0, le=300.0)
    biological_sex: BiologicalSex
    activity_level: ActivityLevel
    experience_level: ExperienceLevel
    workout_days_per_week: int = Field(ge=2, le=6)
    goal_type: GoalType

    dietary_preference: DietaryPreference
    food_allergies: list[str] = Field(default_factory=list, max_length=30)
    food_restrictions: list[str] = Field(default_factory=list, max_length=30)
    preferred_language: LanguageCode = "en"
    daily_food_budget_inr: float | None = Field(default=None, ge=50.0, le=5000.0)
    workout_location: WorkoutLocation = "home"
    available_equipment: list[str] = Field(default_factory=list, max_length=30)


class ProfileUpdateRequest(BaseModel):
    """Partial profile and preference update payload."""

    display_name: str | None = Field(default=None, min_length=2, max_length=100)
    age: int | None = Field(default=None, ge=13, le=100)
    height_cm: float | None = Field(default=None, ge=100.0, le=250.0)
    current_weight_kg: float | None = Field(default=None, ge=25.0, le=300.0)
    target_weight_kg: float | None = Field(default=None, ge=25.0, le=300.0)
    biological_sex: BiologicalSex | None = None
    activity_level: ActivityLevel | None = None
    experience_level: ExperienceLevel | None = None
    workout_days_per_week: int | None = Field(default=None, ge=2, le=6)
    goal_type: GoalType | None = None

    dietary_preference: DietaryPreference | None = None
    food_allergies: list[str] | None = Field(default=None, max_length=30)
    food_restrictions: list[str] | None = Field(default=None, max_length=30)
    preferred_language: LanguageCode | None = None
    daily_food_budget_inr: float | None = Field(default=None, ge=50.0, le=5000.0)
    workout_location: WorkoutLocation | None = None
    available_equipment: list[str] | None = Field(default=None, max_length=30)


class NotificationPreferencesUpdate(BaseModel):
    """User-controllable reminder toggles."""

    water_reminders_enabled: bool | None = None
    workout_reminders_enabled: bool | None = None
    meal_reminders_enabled: bool | None = None


class UserProfileSchema(BaseModel):
    """Serialized user biometric profile."""

    display_name: str
    age: int
    height_cm: float
    current_weight_kg: float
    target_weight_kg: float
    biological_sex: BiologicalSex
    activity_level: ActivityLevel
    experience_level: ExperienceLevel
    workout_days_per_week: int
    updated_at: datetime


class UserPreferenceSchema(BaseModel):
    """Serialized dietary, budget, language, and equipment preferences."""

    dietary_preference: DietaryPreference
    food_allergies: list[str]
    food_restrictions: list[str]
    preferred_language: LanguageCode
    daily_food_budget_inr: float | None
    workout_location: WorkoutLocation
    available_equipment: list[str]
    updated_at: datetime


class FitnessGoalSchema(BaseModel):
    """Serialized personalized fitness goal & daily nutrition targets."""

    id: str
    goal_type: GoalType
    bmr_estimate: int
    tdee_estimate: int
    calorie_target: int
    calorie_range_min: int
    calorie_range_max: int
    protein_g: int
    carbs_g: int
    fat_g: int
    fibre_g: int
    water_ml_target: int
    recommendation_summary: str
    disclaimer: str
    created_at: datetime


class NotificationPreferencesSchema(BaseModel):
    """Serialized reminder settings."""

    water_reminders_enabled: bool
    workout_reminders_enabled: bool
    meal_reminders_enabled: bool
    updated_at: datetime


class FullProfileResponse(BaseModel):
    """Combined user account, profile, preferences, active goal, and reminders."""

    user: UserSummary
    profile: UserProfileSchema | None
    preferences: UserPreferenceSchema | None
    active_goal: FitnessGoalSchema | None
    notification_preferences: NotificationPreferencesSchema | None


class ConsentExportItem(BaseModel):
    """Non-sensitive consent history record for export."""

    consent_type: str
    policy_version: str
    accepted_at: datetime


class UserDataExportResponse(BaseModel):
    """Portable JSON export of all personal user data (excluding password/token hashes)."""

    exported_at: datetime
    user: UserSummary
    profile: UserProfileSchema | None
    preferences: UserPreferenceSchema | None
    goals_history: list[FitnessGoalSchema]
    notification_preferences: NotificationPreferencesSchema | None
    consents: list[ConsentExportItem]
