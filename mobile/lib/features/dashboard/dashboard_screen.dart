import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitlife_ai/core/l10n/app_localizations.dart';
import 'package:fitlife_ai/core/network/api_client.dart';
import 'package:fitlife_ai/features/auth/providers/auth_provider.dart';
import 'package:fitlife_ai/shared/widgets/status_views.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final authState = ref.watch(authProvider);
    final healthAsync = ref.watch(backendHealthProvider);

    final fullProfile = authState.profile;
    final displayName = fullProfile?.profile?.displayName ?? fullProfile?.user.email ?? 'Athlete';
    final goal = fullProfile?.activeGoal;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Namaste, $displayName',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          goal != null
              ? 'Active Goal: ${goal.goalType.replaceAll('_', ' ').toUpperCase()}'
              : strings.welcomeTitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 16),
        if (goal != null) ...[
          Row(
            children: [
              Expanded(
                child: _TargetTile(
                  label: 'Daily Calories',
                  value: '${goal.calorieTarget} kcal',
                  sub: '${goal.calorieRangeMin}–${goal.calorieRangeMax} kcal',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TargetTile(
                  label: 'Protein Target',
                  value: '${goal.proteinG} g',
                  sub: 'Carbs ${goal.carbsG}g • Fat ${goal.fatG}g',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TargetTile(
                  label: 'Water Target',
                  value: '${goal.waterMlTarget} ml',
                  sub: 'Fibre target ${goal.fibreG} g',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TargetTile(
                  label: 'Training Split',
                  value: '${fullProfile?.profile?.workoutDaysPerWeek ?? 3} days/wk',
                  sub: fullProfile?.preferences?.workoutLocation.toUpperCase() ?? 'HOME',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Initial Target Explanation',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(goal.recommendationSummary),
                  const SizedBox(height: 8),
                  Text(
                    goal.disclaimer,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        healthAsync.when(
          loading: () => const LoadingStateView(message: 'Checking backend connection...'),
          error: (_, __) => ErrorStateView(
            isOffline: true,
            message: 'Offline mode active. Local features remain available.',
            onRetry: () => ref.invalidate(backendHealthProvider),
          ),
          data: (status) => Card(
            child: ListTile(
              leading: Icon(
                status.isHealthy ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                color: status.isHealthy
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.tertiary,
              ),
              title: Text(status.isHealthy ? 'Backend Connected' : 'Offline / Fallback Ready'),
              subtitle: Text(
                status.version != null
                    ? '${status.message} (v${status.version})'
                    : status.message,
              ),
              trailing: IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => ref.invalidate(backendHealthProvider),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          strings.disclaimer,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _TargetTile extends StatelessWidget {
  const _TargetTile({
    required this.label,
    required this.value,
    required this.sub,
  });

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(sub, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
