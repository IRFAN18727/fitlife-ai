class UserSummary {
  const UserSummary({
    required this.id,
    required this.email,
    required this.isActive,
    required this.onboardingCompleted,
  });

  final String id;
  final String email;
  final bool isActive;
  final bool onboardingCompleted;

  factory UserSummary.fromJson(Map<String, dynamic> json) {
    return UserSummary(
      id: json['id'].toString(),
      email: json['email'].toString(),
      isActive: json['is_active'] == true,
      onboardingCompleted: json['onboarding_completed'] == true,
    );
  }
}

class UserProfileData {
  const UserProfileData({
    required this.displayName,
    required this.age,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.biologicalSex,
    required this.activityLevel,
    required this.experienceLevel,
    required this.workoutDaysPerWeek,
  });

  final String displayName;
  final int age;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final String biologicalSex;
  final String activityLevel;
  final String experienceLevel;
  final int workoutDaysPerWeek;

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    return UserProfileData(
      displayName: json['display_name'].toString(),
      age: (json['age'] as num).toInt(),
      heightCm: (json['height_cm'] as num).toDouble(),
      currentWeightKg: (json['current_weight_kg'] as num).toDouble(),
      targetWeightKg: (json['target_weight_kg'] as num).toDouble(),
      biologicalSex: json['biological_sex'].toString(),
      activityLevel: json['activity_level'].toString(),
      experienceLevel: json['experience_level'].toString(),
      workoutDaysPerWeek: (json['workout_days_per_week'] as num).toInt(),
    );
  }
}

class UserPreferencesData {
  const UserPreferencesData({
    required this.dietaryPreference,
    required this.foodAllergies,
    required this.foodRestrictions,
    required this.preferredLanguage,
    required this.dailyFoodBudgetInr,
    required this.workoutLocation,
    required this.availableEquipment,
  });

  final String dietaryPreference;
  final List<String> foodAllergies;
  final List<String> foodRestrictions;
  final String preferredLanguage;
  final double? dailyFoodBudgetInr;
  final String workoutLocation;
  final List<String> availableEquipment;

  factory UserPreferencesData.fromJson(Map<String, dynamic> json) {
    return UserPreferencesData(
      dietaryPreference: json['dietary_preference'].toString(),
      foodAllergies: List<String>.from(json['food_allergies'] as List? ?? const []),
      foodRestrictions: List<String>.from(json['food_restrictions'] as List? ?? const []),
      preferredLanguage: json['preferred_language'].toString(),
      dailyFoodBudgetInr: (json['daily_food_budget_inr'] as num?)?.toDouble(),
      workoutLocation: json['workout_location'].toString(),
      availableEquipment: List<String>.from(json['available_equipment'] as List? ?? const []),
    );
  }
}

class FitnessGoalData {
  const FitnessGoalData({
    required this.id,
    required this.goalType,
    required this.bmrEstimate,
    required this.tdeeEstimate,
    required this.calorieTarget,
    required this.calorieRangeMin,
    required this.calorieRangeMax,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fibreG,
    required this.waterMlTarget,
    required this.recommendationSummary,
    required this.disclaimer,
  });

  final String id;
  final String goalType;
  final int bmrEstimate;
  final int tdeeEstimate;
  final int calorieTarget;
  final int calorieRangeMin;
  final int calorieRangeMax;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final int fibreG;
  final int waterMlTarget;
  final String recommendationSummary;
  final String disclaimer;

  factory FitnessGoalData.fromJson(Map<String, dynamic> json) {
    return FitnessGoalData(
      id: json['id'].toString(),
      goalType: json['goal_type'].toString(),
      bmrEstimate: (json['bmr_estimate'] as num).toInt(),
      tdeeEstimate: (json['tdee_estimate'] as num).toInt(),
      calorieTarget: (json['calorie_target'] as num).toInt(),
      calorieRangeMin: (json['calorie_range_min'] as num).toInt(),
      calorieRangeMax: (json['calorie_range_max'] as num).toInt(),
      proteinG: (json['protein_g'] as num).toInt(),
      carbsG: (json['carbs_g'] as num).toInt(),
      fatG: (json['fat_g'] as num).toInt(),
      fibreG: (json['fibre_g'] as num).toInt(),
      waterMlTarget: (json['water_ml_target'] as num).toInt(),
      recommendationSummary: json['recommendation_summary'].toString(),
      disclaimer: json['disclaimer'].toString(),
    );
  }
}

class NotificationPreferencesData {
  const NotificationPreferencesData({
    required this.waterRemindersEnabled,
    required this.workoutRemindersEnabled,
    required this.mealRemindersEnabled,
  });

  final bool waterRemindersEnabled;
  final bool workoutRemindersEnabled;
  final bool mealRemindersEnabled;

  factory NotificationPreferencesData.fromJson(Map<String, dynamic> json) {
    return NotificationPreferencesData(
      waterRemindersEnabled: json['water_reminders_enabled'] == true,
      workoutRemindersEnabled: json['workout_reminders_enabled'] == true,
      mealRemindersEnabled: json['meal_reminders_enabled'] == true,
    );
  }
}

class FullProfileData {
  const FullProfileData({
    required this.user,
    this.profile,
    this.preferences,
    this.activeGoal,
    this.notificationPreferences,
  });

  final UserSummary user;
  final UserProfileData? profile;
  final UserPreferencesData? preferences;
  final FitnessGoalData? activeGoal;
  final NotificationPreferencesData? notificationPreferences;

  factory FullProfileData.fromJson(Map<String, dynamic> json) {
    return FullProfileData(
      user: UserSummary.fromJson(json['user'] as Map<String, dynamic>),
      profile: json['profile'] != null
          ? UserProfileData.fromJson(json['profile'] as Map<String, dynamic>)
          : null,
      preferences: json['preferences'] != null
          ? UserPreferencesData.fromJson(json['preferences'] as Map<String, dynamic>)
          : null,
      activeGoal: json['active_goal'] != null
          ? FitnessGoalData.fromJson(json['active_goal'] as Map<String, dynamic>)
          : null,
      notificationPreferences: json['notification_preferences'] != null
          ? NotificationPreferencesData.fromJson(
              json['notification_preferences'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final UserSummary user;

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    return AuthTokens(
      accessToken: json['access_token'].toString(),
      refreshToken: json['refresh_token'].toString(),
      user: UserSummary.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

class OnboardingPayload {
  const OnboardingPayload({
    required this.displayName,
    required this.age,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.biologicalSex,
    required this.activityLevel,
    required this.experienceLevel,
    required this.workoutDaysPerWeek,
    required this.goalType,
    required this.dietaryPreference,
    required this.foodAllergies,
    required this.foodRestrictions,
    required this.preferredLanguage,
    this.dailyFoodBudgetInr,
    required this.workoutLocation,
    required this.availableEquipment,
  });

  final String displayName;
  final int age;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final String biologicalSex;
  final String activityLevel;
  final String experienceLevel;
  final int workoutDaysPerWeek;
  final String goalType;
  final String dietaryPreference;
  final List<String> foodAllergies;
  final List<String> foodRestrictions;
  final String preferredLanguage;
  final double? dailyFoodBudgetInr;
  final String workoutLocation;
  final List<String> availableEquipment;

  Map<String, dynamic> toJson() => {
        'display_name': displayName,
        'age': age,
        'height_cm': heightCm,
        'current_weight_kg': currentWeightKg,
        'target_weight_kg': targetWeightKg,
        'biological_sex': biologicalSex,
        'activity_level': activityLevel,
        'experience_level': experienceLevel,
        'workout_days_per_week': workoutDaysPerWeek,
        'goal_type': goalType,
        'dietary_preference': dietaryPreference,
        'food_allergies': foodAllergies,
        'food_restrictions': foodRestrictions,
        'preferred_language': preferredLanguage,
        'daily_food_budget_inr': dailyFoodBudgetInr,
        'workout_location': workoutLocation,
        'available_equipment': availableEquipment,
      };
}
