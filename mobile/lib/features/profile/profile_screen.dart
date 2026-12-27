import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitlife_ai/app/theme.dart';
import 'package:fitlife_ai/core/l10n/app_localizations.dart';
import 'package:fitlife_ai/features/auth/providers/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _openEditDialog(BuildContext context, WidgetRef ref) async {
    final full = ref.read(authProvider).profile;
    final profile = full?.profile;
    final pref = full?.preferences;
    final goal = full?.activeGoal;
    if (profile == null || pref == null || goal == null) return;

    final weightCtrl = TextEditingController(text: profile.currentWeightKg.toString());
    final targetCtrl = TextEditingController(text: profile.targetWeightKg.toString());
    final budgetCtrl = TextEditingController(
      text: pref.dailyFoodBudgetInr?.toString() ?? '',
    );
    var selectedGoal = goal.goalType;
    var selectedDiet = pref.dietaryPreference;
    var selectedDays = profile.workoutDaysPerWeek;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Edit Profile & Goal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: weightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Current Weight (kg)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Target Weight (kg)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedGoal,
                  decoration: const InputDecoration(labelText: 'Fitness Goal'),
                  items: const [
                    DropdownMenuItem(value: 'weight_gain', child: Text('Weight Gain')),
                    DropdownMenuItem(value: 'weight_loss', child: Text('Weight Loss')),
                    DropdownMenuItem(value: 'maintenance', child: Text('Maintenance')),
                    DropdownMenuItem(value: 'muscle_building', child: Text('Muscle Building')),
                    DropdownMenuItem(
                      value: 'fat_loss_muscle_retention',
                      child: Text('Fat Loss / Muscle Retention'),
                    ),
                  ],
                  onChanged: (v) => setModalState(() => selectedGoal = v ?? selectedGoal),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedDiet,
                  decoration: const InputDecoration(labelText: 'Dietary Preference'),
                  items: const [
                    DropdownMenuItem(value: 'vegetarian', child: Text('Vegetarian')),
                    DropdownMenuItem(value: 'eggetarian', child: Text('Eggetarian')),
                    DropdownMenuItem(value: 'non_vegetarian', child: Text('Non-Vegetarian')),
                    DropdownMenuItem(value: 'vegan', child: Text('Vegan')),
                    DropdownMenuItem(value: 'jain', child: Text('Jain')),
                  ],
                  onChanged: (v) => setModalState(() => selectedDiet = v ?? selectedDiet),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: selectedDays,
                  decoration: const InputDecoration(labelText: 'Workout Days / Week'),
                  items: [2, 3, 4, 5, 6]
                      .map((d) => DropdownMenuItem(value: d, child: Text('$d days')))
                      .toList(),
                  onChanged: (v) => setModalState(() => selectedDays = v ?? selectedDays),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: budgetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Daily Budget (INR)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );

    if (saved == true) {
      await ref.read(authProvider.notifier).updateProfile({
        if (double.tryParse(weightCtrl.text) != null)
          'current_weight_kg': double.parse(weightCtrl.text),
        if (double.tryParse(targetCtrl.text) != null)
          'target_weight_kg': double.parse(targetCtrl.text),
        'goal_type': selectedGoal,
        'dietary_preference': selectedDiet,
        'workout_days_per_week': selectedDays,
        if (double.tryParse(budgetCtrl.text) != null)
          'daily_food_budget_inr': double.parse(budgetCtrl.text),
      });
    }

    weightCtrl.dispose();
    targetCtrl.dispose();
    budgetCtrl.dispose();
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    final data = await ref.read(authProvider.notifier).exportData();
    if (!context.mounted || data == null) return;
    final pretty = const JsonEncoder.withIndent('  ').convert(data);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your Exported Data'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(child: SelectableText(pretty)),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This permanently removes your profile, goals, and personal records. This action cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).deleteAccount();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLang = ref.watch(appLanguageProvider);
    final currentTheme = ref.watch(themeModeProvider);
    final authState = ref.watch(authProvider);
    final full = authState.profile;
    final profile = full?.profile;
    final pref = full?.preferences;
    final notif = full?.notificationPreferences;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Profile & Preferences',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (profile != null)
              FilledButton.tonalIcon(
                onPressed: () => _openEditDialog(context, ref),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (profile != null)
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
              title: Text(profile.displayName),
              subtitle: Text(
                '${full?.user.email ?? ''}\n'
                '${profile.currentWeightKg} kg → Target ${profile.targetWeightKg} kg • '
                '${pref?.dietaryPreference ?? ''}',
              ),
              isThreeLine: true,
            ),
          ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Language', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: AppLanguage.values.map((lang) {
                    return ChoiceChip(
                      label: Text(lang.nativeName),
                      selected: currentLang == lang,
                      onSelected: (_) => ref.read(authProvider.notifier).updateLanguage(lang),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {currentTheme},
                  onSelectionChanged: (selection) {
                    ref.read(themeModeProvider.notifier).state = selection.first;
                  },
                ),
              ],
            ),
          ),
        ),
        if (notif != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Water Reminders'),
                  value: notif.waterRemindersEnabled,
                  onChanged: (v) =>
                      ref.read(authProvider.notifier).updateNotifications(waterRemindersEnabled: v),
                ),
                SwitchListTile(
                  title: const Text('Workout Reminders'),
                  value: notif.workoutRemindersEnabled,
                  onChanged: (v) => ref
                      .read(authProvider.notifier)
                      .updateNotifications(workoutRemindersEnabled: v),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _exportData(context, ref),
          icon: const Icon(Icons.download_rounded),
          label: const Text('Export My Data (JSON)'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => ref.read(authProvider.notifier).logout(),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Log Out'),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => _confirmDelete(context, ref),
          icon: Icon(Icons.delete_forever_rounded, color: Theme.of(context).colorScheme.error),
          label: Text(
            'Delete Account',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
    );
  }
}
