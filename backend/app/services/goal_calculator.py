"""Deterministic Mifflin-St Jeor BMR/TDEE, macro, fibre, and water target calculator."""

from dataclasses import dataclass

from app.schemas.profile import ActivityLevel, BiologicalSex, GoalType

DISCLAIMER_TEXT = (
    "These estimates use the Mifflin-St Jeor equation and general wellness reference ranges. "
    "They are educational targets, not medical prescriptions."
)

ACTIVITY_MULTIPLIERS: dict[ActivityLevel, float] = {
    "sedentary": 1.2,
    "lightly_active": 1.375,
    "moderately_active": 1.55,
    "very_active": 1.725,
    "extra_active": 1.9,
}

ACTIVITY_WATER_BONUS_ML: dict[ActivityLevel, int] = {
    "sedentary": 0,
    "lightly_active": 250,
    "moderately_active": 450,
    "very_active": 700,
    "extra_active": 900,
}

GOAL_CALORIE_DELTA: dict[GoalType, int] = {
    "weight_loss": -350,
    "fat_loss_muscle_retention": -300,
    "maintenance": 0,
    "muscle_building": 250,
    "weight_gain": 300,
}

PROTEIN_PER_KG: dict[GoalType, float] = {
    "weight_loss": 1.5,
    "fat_loss_muscle_retention": 1.8,
    "maintenance": 1.4,
    "muscle_building": 1.8,
    "weight_gain": 1.6,
}


@dataclass(frozen=True)
class GoalCalculationResult:
    """Deterministic nutrition and hydration recommendation bundle."""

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


def calculate_initial_targets(
    *,
    age: int,
    height_cm: float,
    current_weight_kg: float,
    target_weight_kg: float,
    biological_sex: BiologicalSex,
    activity_level: ActivityLevel,
    goal_type: GoalType,
    workout_days_per_week: int,
) -> GoalCalculationResult:
    """Compute conservative daily energy, macro, fibre, and water targets."""
    sex_constant = {"male": 5, "female": -161, "prefer_not_to_say": -78}[biological_sex]
    raw_bmr = (10.0 * current_weight_kg) + (6.25 * height_cm) - (5.0 * age) + sex_constant
    bmr_estimate = max(900, round(raw_bmr))

    multiplier = ACTIVITY_MULTIPLIERS[activity_level]
    tdee_estimate = round(bmr_estimate * multiplier)

    safety_floor = 1400 if biological_sex == "male" else 1200
    delta = GOAL_CALORIE_DELTA[goal_type]
    calorie_target = max(safety_floor, tdee_estimate + delta)
    calorie_range_min = max(safety_floor, calorie_target - 100)
    calorie_range_max = calorie_target + 100

    # For higher body weights, anchor protein to a conservative reference weight to avoid excess.
    height_m = height_cm / 100.0
    healthy_upper_weight = 25.0 * (height_m * height_m)
    protein_ref_weight = min(current_weight_kg, max(healthy_upper_weight, target_weight_kg))
    protein_g = max(45, round(protein_ref_weight * PROTEIN_PER_KG[goal_type]))

    fat_calories = calorie_target * 0.25
    fat_g = max(round(current_weight_kg * 0.6), round(fat_calories / 9.0))

    remaining_calories = max(200, calorie_target - (protein_g * 4) - (fat_g * 9))
    carbs_g = max(50, round(remaining_calories / 4.0))

    fibre_g = max(25, round((calorie_target / 1000.0) * 14.0))

    raw_water_ml = round(current_weight_kg * 35.0) + ACTIVITY_WATER_BONUS_ML[activity_level]
    water_ml_target = max(1800, min(4500, raw_water_ml))

    sex_note = (
        " Using the sex-neutral midpoint constant (-78) because biological sex was not specified."
        if biological_sex == "prefer_not_to_say"
        else ""
    )
    goal_label = goal_type.replace("_", " ")
    summary = (
        f"Estimated BMR is ~{bmr_estimate} kcal/day and TDEE is ~{tdee_estimate} kcal/day "
        f"({activity_level.replace('_', ' ')}). For {goal_label} across {workout_days_per_week} "
        f"training days/week, a conservative target of {calorie_target} kcal/day "
        f"({calorie_range_min}–{calorie_range_max} kcal) is set with {protein_g} g protein, "
        f"{carbs_g} g carbs, {fat_g} g fat, {fibre_g} g fibre, and {water_ml_target} ml water/day."
        f"{sex_note}"
    )

    return GoalCalculationResult(
        bmr_estimate=bmr_estimate,
        tdee_estimate=tdee_estimate,
        calorie_target=calorie_target,
        calorie_range_min=calorie_range_min,
        calorie_range_max=calorie_range_max,
        protein_g=protein_g,
        carbs_g=carbs_g,
        fat_g=fat_g,
        fibre_g=fibre_g,
        water_ml_target=water_ml_target,
        recommendation_summary=summary,
    )
