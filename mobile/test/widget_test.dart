import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fitlife_ai/app/app.dart';
import 'package:fitlife_ai/core/network/api_client.dart';

class _FakeApiClient extends ApiClient {
  @override
  Future<BackendHealthStatus> checkHealth() async {
    return const BackendHealthStatus(
      isHealthy: true,
      message: 'Connected to FitLife AI API',
      version: '0.1.0',
    );
  }
}

void main() {
  testWidgets('FitLife AI renders 5-tab navigation shell and dashboard', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(_FakeApiClient()),
        ],
        child: const FitLifeApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome to FitLife AI'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Nutrition'), findsOneWidget);
    expect(find.text('Workout'), findsOneWidget);
    expect(find.text('AI Coach'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
