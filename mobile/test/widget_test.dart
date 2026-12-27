import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fitlife_ai/app/app.dart';
import 'package:fitlife_ai/core/network/api_client.dart';
import 'package:fitlife_ai/features/auth/models/auth_models.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient({this.authenticated = true, this.onboardingCompleted = true})
      : super(tokenStore: _PreseededTokenStore(authenticated));

  final bool authenticated;
  final bool onboardingCompleted;

  @override
  Future<BackendHealthStatus> checkHealth() async {
    return const BackendHealthStatus(
      isHealthy: true,
      message: 'Connected to FitLife AI API',
      version: '0.1.0',
    );
  }

  @override
  Future<FullProfileData> fetchProfile() async {
    if (!authenticated) {
      throw const ApiException('Not signed in', statusCode: 401);
    }
    return FullProfileData(
      user: UserSummary(
        id: 'user-1',
        email: 'asha@example.com',
        isActive: true,
        onboardingCompleted: onboardingCompleted,
      ),
      profile: onboardingCompleted
          ? const UserProfileData(
              displayName: 'Asha',
              age: 26,
              heightCm: 164,
              currentWeightKg: 60,
              targetWeightKg: 57,
              biologicalSex: 'female',
              activityLevel: 'moderately_active',
              experienceLevel: 'beginner',
              workoutDaysPerWeek: 4,
            )
          : null,
      preferences: const UserPreferencesData(
        dietaryPreference: 'vegetarian',
        foodAllergies: [],
        foodRestrictions: [],
        preferredLanguage: 'en',
        dailyFoodBudgetInr: 250,
        workoutLocation: 'home',
        availableEquipment: ['Dumbbells'],
      ),
      activeGoal: onboardingCompleted
          ? const FitnessGoalData(
              id: 'goal-1',
              goalType: 'fat_loss_muscle_retention',
              bmrEstimate: 1334,
              tdeeEstimate: 2068,
              calorieTarget: 1768,
              calorieRangeMin: 1668,
              calorieRangeMax: 1868,
              proteinG: 108,
              carbsG: 222,
              fatG: 49,
              fibreG: 25,
              waterMlTarget: 2550,
              recommendationSummary: 'Conservative deficit of 300 kcal/day.',
              disclaimer: 'Educational targets, not medical prescriptions.',
            )
          : null,
      notificationPreferences: const NotificationPreferencesData(
        waterRemindersEnabled: true,
        workoutRemindersEnabled: true,
        mealRemindersEnabled: false,
      ),
    );
  }
}

class _PreseededTokenStore extends MemoryTokenStore {
  _PreseededTokenStore(bool seeded) {
    if (seeded) {
      saveTokens(accessToken: 'fake-access', refreshToken: 'fake-refresh');
    }
  }
}

void main() {
  testWidgets('Unauthenticated user lands on Login screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(_FakeApiClient(authenticated: false)),
        ],
        child: const FitLifeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('New to FitLife AI? Create an account'), findsOneWidget);
  });

  testWidgets('Authenticated user without onboarding lands on Onboarding screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(
            _FakeApiClient(authenticated: true, onboardingCompleted: false),
          ),
        ],
        child: const FitLifeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Personalize FitLife AI'), findsOneWidget);
    expect(find.text('Name / Display Name'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Generate My Plan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Generate My Plan'), findsOneWidget);
  });

  testWidgets('Onboarded user sees Dashboard targets and 5-tab navigation', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(_FakeApiClient()),
        ],
        child: const FitLifeApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Namaste, Asha'), findsOneWidget);
    expect(find.text('1768 kcal'), findsOneWidget);
    expect(find.text('108 g'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Nutrition'), findsOneWidget);
    expect(find.text('Workout'), findsOneWidget);
    expect(find.text('AI Coach'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
