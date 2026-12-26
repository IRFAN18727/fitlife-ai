import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/status_views.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final healthAsync = ref.watch(backendHealthProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          strings.welcomeTitle,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Stage 1 Foundation • Personal Indian Fitness & Nutrition Coach',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 20),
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
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stage 1 Shell Active',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Profile onboarding, Indian food logging, smart workouts, and Gemini coaching will unlock progressively in Stages 2–7.',
                ),
                const SizedBox(height: 12),
                Text(
                  strings.disclaimer,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
