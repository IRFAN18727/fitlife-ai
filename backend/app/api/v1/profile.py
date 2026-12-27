"""User onboarding, profile editing, notification settings, data export, and account deletion."""

import json
from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import get_current_user
from app.core.database import get_db
from app.models.foundation import AuditLog
from app.models.user import (
    FitnessGoal,
    NotificationPreference,
    User,
    UserConsent,
    UserPreference,
    UserProfile,
)
from app.schemas.auth import UserSummary
from app.schemas.profile import (
    ConsentExportItem,
    FitnessGoalSchema,
    FullProfileResponse,
    NotificationPreferencesSchema,
    NotificationPreferencesUpdate,
    OnboardingRequest,
    ProfileUpdateRequest,
    UserDataExportResponse,
    UserPreferenceSchema,
    UserProfileSchema,
)
from app.services.goal_calculator import DISCLAIMER_TEXT, calculate_initial_targets

router = APIRouter(prefix="/profile", tags=["profile"])


def _load_json_list(raw: str | None) -> list[str]:
    if not raw:
        return []
    try:
        parsed = json.loads(raw)
        return [str(item) for item in parsed] if isinstance(parsed, list) else []
    except json.JSONDecodeError:
        return []


def _clean_tags(items: list[str]) -> list[str]:
    seen: set[str] = set()
    cleaned: list[str] = []
    for item in items:
        normalized = item.strip()
        if normalized and normalized.lower() not in seen:
            seen.add(normalized.lower())
            cleaned.append(normalized)
    return cleaned


def _serialize_goal(goal: FitnessGoal) -> FitnessGoalSchema:
    return FitnessGoalSchema(
        id=goal.id,
        goal_type=goal.goal_type,  # type: ignore[arg-type]
        bmr_estimate=goal.bmr_estimate,
        tdee_estimate=goal.tdee_estimate,
        calorie_target=goal.calorie_target,
        calorie_range_min=goal.calorie_range_min,
        calorie_range_max=goal.calorie_range_max,
        protein_g=goal.protein_g,
        carbs_g=goal.carbs_g,
        fat_g=goal.fat_g,
        fibre_g=goal.fibre_g,
        water_ml_target=goal.water_ml_target,
        recommendation_summary=goal.recommendation_summary,
        disclaimer=DISCLAIMER_TEXT,
        created_at=goal.created_at,
    )


def _build_full_profile(db: Session, user: User) -> FullProfileResponse:
    profile = db.get(UserProfile, user.id)
    pref = db.get(UserPreference, user.id)
    notif = db.get(NotificationPreference, user.id)
    active_goal = db.scalar(
        select(FitnessGoal)
        .where(FitnessGoal.user_id == user.id, FitnessGoal.is_active.is_(True))
        .order_by(FitnessGoal.created_at.desc())
    )

    return FullProfileResponse(
        user=UserSummary(
            id=user.id,
            email=user.email,
            is_active=user.is_active,
            onboarding_completed=user.onboarding_completed,
            created_at=user.created_at,
        ),
        profile=(
            UserProfileSchema(
                display_name=profile.display_name,
                age=profile.age,
                height_cm=profile.height_cm,
                current_weight_kg=profile.current_weight_kg,
                target_weight_kg=profile.target_weight_kg,
                biological_sex=profile.biological_sex,  # type: ignore[arg-type]
                activity_level=profile.activity_level,  # type: ignore[arg-type]
                experience_level=profile.experience_level,  # type: ignore[arg-type]
                workout_days_per_week=profile.workout_days_per_week,
                updated_at=profile.updated_at,
            )
            if profile
            else None
        ),
        preferences=(
            UserPreferenceSchema(
                dietary_preference=pref.dietary_preference,  # type: ignore[arg-type]
                food_allergies=_load_json_list(pref.allergies_json),
                food_restrictions=_load_json_list(pref.restrictions_json),
                preferred_language=pref.preferred_language,  # type: ignore[arg-type]
                daily_food_budget_inr=pref.daily_food_budget_inr,
                workout_location=pref.workout_location,  # type: ignore[arg-type]
                available_equipment=_load_json_list(pref.available_equipment_json),
                updated_at=pref.updated_at,
            )
            if pref
            else None
        ),
        active_goal=_serialize_goal(active_goal) if active_goal else None,
        notification_preferences=(
            NotificationPreferencesSchema(
                water_reminders_enabled=notif.water_reminders_enabled,
                workout_reminders_enabled=notif.workout_reminders_enabled,
                meal_reminders_enabled=notif.meal_reminders_enabled,
                updated_at=notif.updated_at,
            )
            if notif
            else None
        ),
    )


def _deactivate_prior_goals(db: Session, user_id: str) -> None:
    existing_goals = db.scalars(
        select(FitnessGoal).where(FitnessGoal.user_id == user_id, FitnessGoal.is_active.is_(True))
    ).all()
    for goal in existing_goals:
        goal.is_active = False


@router.get("", response_model=FullProfileResponse)
def get_profile(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
) -> FullProfileResponse:
    """Fetch the authenticated user's profile, preferences, and active goal."""
    return _build_full_profile(db=db, user=current_user)


@router.put("/onboarding", response_model=FullProfileResponse)
def complete_onboarding(
    payload: OnboardingRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
) -> FullProfileResponse:
    """Save complete onboarding profile and generate initial personalized recommendations."""
    profile = db.get(UserProfile, current_user.id)
    if profile is None:
        profile = UserProfile(
            user_id=current_user.id,
            display_name=payload.display_name.strip(),
            age=payload.age,
            height_cm=payload.height_cm,
            current_weight_kg=payload.current_weight_kg,
            target_weight_kg=payload.target_weight_kg,
            biological_sex=payload.biological_sex,
            activity_level=payload.activity_level,
            experience_level=payload.experience_level,
            workout_days_per_week=payload.workout_days_per_week,
        )
        db.add(profile)
    else:
        profile.display_name = payload.display_name.strip()
        profile.age = payload.age
        profile.height_cm = payload.height_cm
        profile.current_weight_kg = payload.current_weight_kg
        profile.target_weight_kg = payload.target_weight_kg
        profile.biological_sex = payload.biological_sex
        profile.activity_level = payload.activity_level
        profile.experience_level = payload.experience_level
        profile.workout_days_per_week = payload.workout_days_per_week

    pref = db.get(UserPreference, current_user.id)
    if pref is None:
        pref = UserPreference(user_id=current_user.id, dietary_preference=payload.dietary_preference)
        db.add(pref)

    pref.dietary_preference = payload.dietary_preference
    pref.allergies_json = json.dumps(_clean_tags(payload.food_allergies))
    pref.restrictions_json = json.dumps(_clean_tags(payload.food_restrictions))
    pref.preferred_language = payload.preferred_language
    pref.daily_food_budget_inr = payload.daily_food_budget_inr
    pref.workout_location = payload.workout_location
    pref.available_equipment_json = json.dumps(_clean_tags(payload.available_equipment))

    if db.get(NotificationPreference, current_user.id) is None:
        db.add(NotificationPreference(user_id=current_user.id))

    calc = calculate_initial_targets(
        age=payload.age,
        height_cm=payload.height_cm,
        current_weight_kg=payload.current_weight_kg,
        target_weight_kg=payload.target_weight_kg,
        biological_sex=payload.biological_sex,
        activity_level=payload.activity_level,
        goal_type=payload.goal_type,
        workout_days_per_week=payload.workout_days_per_week,
    )

    _deactivate_prior_goals(db, current_user.id)
    db.add(
        FitnessGoal(
            user_id=current_user.id,
            goal_type=payload.goal_type,
            bmr_estimate=calc.bmr_estimate,
            tdee_estimate=calc.tdee_estimate,
            calorie_target=calc.calorie_target,
            calorie_range_min=calc.calorie_range_min,
            calorie_range_max=calc.calorie_range_max,
            protein_g=calc.protein_g,
            carbs_g=calc.carbs_g,
            fat_g=calc.fat_g,
            fibre_g=calc.fibre_g,
            water_ml_target=calc.water_ml_target,
            recommendation_summary=calc.recommendation_summary,
            is_active=True,
        )
    )
    current_user.onboarding_completed = True
    db.commit()
    db.refresh(current_user)
    return _build_full_profile(db=db, user=current_user)


@router.patch("", response_model=FullProfileResponse)
def update_profile(
    payload: ProfileUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
) -> FullProfileResponse:
    """Update profile, dietary/language preferences, or fitness goal at any time."""
    profile = db.get(UserProfile, current_user.id)
    pref = db.get(UserPreference, current_user.id)

    profile_fields = {
        "display_name",
        "age",
        "height_cm",
        "current_weight_kg",
        "target_weight_kg",
        "biological_sex",
        "activity_level",
        "experience_level",
        "workout_days_per_week",
    }
    updates = payload.model_dump(exclude_unset=True)

    if profile is None and any(field in updates for field in profile_fields):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Complete initial onboarding before updating biometric fields.",
        )

    recalculate_goal = False
    if profile is not None:
        for field in profile_fields:
            if field in updates and updates[field] is not None:
                val = updates[field].strip() if field == "display_name" else updates[field]
                setattr(profile, field, val)
                if field in {
                    "age",
                    "height_cm",
                    "current_weight_kg",
                    "target_weight_kg",
                    "biological_sex",
                    "activity_level",
                    "workout_days_per_week",
                }:
                    recalculate_goal = True

    if pref is None:
        pref = UserPreference(user_id=current_user.id, dietary_preference="vegetarian")
        db.add(pref)

    if "dietary_preference" in updates and updates["dietary_preference"] is not None:
        pref.dietary_preference = updates["dietary_preference"]
    if "food_allergies" in updates and updates["food_allergies"] is not None:
        pref.allergies_json = json.dumps(_clean_tags(updates["food_allergies"]))
    if "food_restrictions" in updates and updates["food_restrictions"] is not None:
        pref.restrictions_json = json.dumps(_clean_tags(updates["food_restrictions"]))
    if "preferred_language" in updates and updates["preferred_language"] is not None:
        pref.preferred_language = updates["preferred_language"]
    if "daily_food_budget_inr" in updates:
        pref.daily_food_budget_inr = updates["daily_food_budget_inr"]
    if "workout_location" in updates and updates["workout_location"] is not None:
        pref.workout_location = updates["workout_location"]
    if "available_equipment" in updates and updates["available_equipment"] is not None:
        pref.available_equipment_json = json.dumps(_clean_tags(updates["available_equipment"]))

    active_goal = db.scalar(
        select(FitnessGoal)
        .where(FitnessGoal.user_id == current_user.id, FitnessGoal.is_active.is_(True))
        .order_by(FitnessGoal.created_at.desc())
    )
    if "goal_type" in updates and updates["goal_type"] is not None:
        recalculate_goal = True

    if recalculate_goal and profile is not None:
        goal_type = updates.get("goal_type") or (active_goal.goal_type if active_goal else "maintenance")
        calc = calculate_initial_targets(
            age=profile.age,
            height_cm=profile.height_cm,
            current_weight_kg=profile.current_weight_kg,
            target_weight_kg=profile.target_weight_kg,
            biological_sex=profile.biological_sex,  # type: ignore[arg-type]
            activity_level=profile.activity_level,  # type: ignore[arg-type]
            goal_type=goal_type,  # type: ignore[arg-type]
            workout_days_per_week=profile.workout_days_per_week,
        )
        _deactivate_prior_goals(db, current_user.id)
        db.add(
            FitnessGoal(
                user_id=current_user.id,
                goal_type=goal_type,
                bmr_estimate=calc.bmr_estimate,
                tdee_estimate=calc.tdee_estimate,
                calorie_target=calc.calorie_target,
                calorie_range_min=calc.calorie_range_min,
                calorie_range_max=calc.calorie_range_max,
                protein_g=calc.protein_g,
                carbs_g=calc.carbs_g,
                fat_g=calc.fat_g,
                fibre_g=calc.fibre_g,
                water_ml_target=calc.water_ml_target,
                recommendation_summary=calc.recommendation_summary,
                is_active=True,
            )
        )

    db.commit()
    return _build_full_profile(db=db, user=current_user)


@router.patch("/notifications", response_model=NotificationPreferencesSchema)
def update_notification_preferences(
    payload: NotificationPreferencesUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
) -> NotificationPreferencesSchema:
    """Enable or disable reminder categories."""
    notif = db.get(NotificationPreference, current_user.id)
    if notif is None:
        notif = NotificationPreference(user_id=current_user.id)
        db.add(notif)

    if payload.water_reminders_enabled is not None:
        notif.water_reminders_enabled = payload.water_reminders_enabled
    if payload.workout_reminders_enabled is not None:
        notif.workout_reminders_enabled = payload.workout_reminders_enabled
    if payload.meal_reminders_enabled is not None:
        notif.meal_reminders_enabled = payload.meal_reminders_enabled

    db.commit()
    db.refresh(notif)
    return NotificationPreferencesSchema(
        water_reminders_enabled=notif.water_reminders_enabled,
        workout_reminders_enabled=notif.workout_reminders_enabled,
        meal_reminders_enabled=notif.meal_reminders_enabled,
        updated_at=notif.updated_at,
    )


@router.get("/export", response_model=UserDataExportResponse)
def export_user_data(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
) -> UserDataExportResponse:
    """Export the authenticated user's complete personal dataset."""
    full = _build_full_profile(db=db, user=current_user)
    goals = db.scalars(
        select(FitnessGoal)
        .where(FitnessGoal.user_id == current_user.id)
        .order_by(FitnessGoal.created_at.desc())
    ).all()
    consents = db.scalars(
        select(UserConsent)
        .where(UserConsent.user_id == current_user.id)
        .order_by(UserConsent.accepted_at.desc())
    ).all()

    return UserDataExportResponse(
        exported_at=datetime.now(UTC),
        user=full.user,
        profile=full.profile,
        preferences=full.preferences,
        goals_history=[_serialize_goal(goal) for goal in goals],
        notification_preferences=full.notification_preferences,
        consents=[
            ConsentExportItem(
                consent_type=c.consent_type,
                policy_version=c.policy_version,
                accepted_at=c.accepted_at,
            )
            for c in consents
        ],
    )


@router.delete("/account", status_code=status.HTTP_200_OK)
def delete_account(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
) -> dict[str, str]:
    """Permanently delete the authenticated user's account and cascade-remove personal data."""
    user_id = current_user.id
    db.add(
        AuditLog(
            actor_user_id=user_id,
            action="user_account_deleted",
            target_type="user",
            target_id=user_id,
        )
    )
    db.delete(current_user)
    db.commit()
    return {"status": "account_deleted"}
