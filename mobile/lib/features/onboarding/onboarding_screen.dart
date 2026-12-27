import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '25');
  final _heightCtrl = TextEditingController(text: '170');
  final _weightCtrl = TextEditingController(text: '68');
  final _targetWeightCtrl = TextEditingController(text: '65');
  final _allergiesCtrl = TextEditingController();
  final _restrictionsCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController(text: '250');
  final _equipmentCtrl = TextEditingController(text: 'Dumbbells, Mat');

  String _sex = 'male';
  String _activity = 'moderately_active';
  String _experience = 'beginner';
  int _workoutDays = 4;
  String _goal = 'fat_loss_muscle_retention';
  String _diet = 'vegetarian';
  String _language = 'en';
  String _location = 'home';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _targetWeightCtrl.dispose();
    _allergiesCtrl.dispose();
    _restrictionsCtrl.dispose();
    _budgetCtrl.dispose();
    _equipmentCtrl.dispose();
    super.dispose();
  }

  List<String> _splitTags(String raw) {
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final payload = OnboardingPayload(
      displayName: _nameCtrl.text.trim(),
      age: int.parse(_ageCtrl.text.trim()),
      heightCm: double.parse(_heightCtrl.text.trim()),
      currentWeightKg: double.parse(_weightCtrl.text.trim()),
      targetWeightKg: double.parse(_targetWeightCtrl.text.trim()),
      biologicalSex: _sex,
      activityLevel: _activity,
      experienceLevel: _experience,
      workoutDaysPerWeek: _workoutDays,
      goalType: _goal,
      dietaryPreference: _diet,
      foodAllergies: _splitTags(_allergiesCtrl.text),
      foodRestrictions: _splitTags(_restrictionsCtrl.text),
      preferredLanguage: _language,
      dailyFoodBudgetInr: double.tryParse(_budgetCtrl.text.trim()),
      workoutLocation: _location,
      availableEquipment: _splitTags(_equipmentCtrl.text),
    );

    final result = await ref.read(authProvider.notifier).completeOnboarding(payload);
    if (!mounted || result?.activeGoal == null) return;

    final goal = result!.activeGoal!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your Personalized Initial Plan'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(goal.recommendationSummary),
              const SizedBox(height: 12),
              Text(
                goal.disclaimer,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Continue to Dashboard'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Personalize FitLife AI'),
        actions: [
          TextButton(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            child: const Text('Sign Out'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Tell us about yourself so we can calculate conservative, transparent targets.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            if (authState.errorMessage != null) ...[
              Text(
                authState.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Name / Display Name', border: OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter at least 2 characters' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Age', border: OutlineInputBorder()),
                    validator: (v) => (int.tryParse(v ?? '') == null) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _heightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Height (cm)', border: OutlineInputBorder()),
                    validator: (v) => (double.tryParse(v ?? '') == null) ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _weightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Current Weight (kg)', border: OutlineInputBorder()),
                    validator: (v) => (double.tryParse(v ?? '') == null) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _targetWeightCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Target Weight (kg)', border: OutlineInputBorder()),
                    validator: (v) => (double.tryParse(v ?? '') == null) ? 'Required' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _sex,
              decoration: const InputDecoration(
                labelText: 'Biological Sex (for BMR formula)',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'male', child: Text('Male')),
                DropdownMenuItem(value: 'female', child: Text('Female')),
                DropdownMenuItem(value: 'prefer_not_to_say', child: Text('Prefer not to say (midpoint estimate)')),
              ],
              onChanged: (v) => setState(() => _sex = v ?? _sex),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _goal,
              decoration: const InputDecoration(labelText: 'Fitness Goal', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'weight_gain', child: Text('Weight Gain')),
                DropdownMenuItem(value: 'weight_loss', child: Text('Weight Loss')),
                DropdownMenuItem(value: 'maintenance', child: Text('Weight Maintenance')),
                DropdownMenuItem(value: 'muscle_building', child: Text('Muscle Building')),
                DropdownMenuItem(value: 'fat_loss_muscle_retention', child: Text('Fat Loss with Muscle Retention')),
              ],
              onChanged: (v) => setState(() => _goal = v ?? _goal),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _activity,
              decoration: const InputDecoration(labelText: 'Activity Level', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'sedentary', child: Text('Sedentary (desk job)')),
                DropdownMenuItem(value: 'lightly_active', child: Text('Lightly Active')),
                DropdownMenuItem(value: 'moderately_active', child: Text('Moderately Active')),
                DropdownMenuItem(value: 'very_active', child: Text('Very Active')),
                DropdownMenuItem(value: 'extra_active', child: Text('Extra Active')),
              ],
              onChanged: (v) => setState(() => _activity = v ?? _activity),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _experience,
                    decoration: const InputDecoration(labelText: 'Experience', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'beginner', child: Text('Beginner')),
                      DropdownMenuItem(value: 'intermediate', child: Text('Intermediate')),
                      DropdownMenuItem(value: 'advanced', child: Text('Advanced')),
                    ],
                    onChanged: (v) => setState(() => _experience = v ?? _experience),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _workoutDays,
                    decoration: const InputDecoration(labelText: 'Workout Days / Wk', border: OutlineInputBorder()),
                    items: [2, 3, 4, 5, 6]
                        .map((d) => DropdownMenuItem(value: d, child: Text('$d days')))
                        .toList(),
                    onChanged: (v) => setState(() => _workoutDays = v ?? _workoutDays),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _diet,
              decoration: const InputDecoration(labelText: 'Dietary Preference', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'vegetarian', child: Text('Vegetarian')),
                DropdownMenuItem(value: 'eggetarian', child: Text('Eggetarian')),
                DropdownMenuItem(value: 'non_vegetarian', child: Text('Non-Vegetarian')),
                DropdownMenuItem(value: 'vegan', child: Text('Vegan')),
                DropdownMenuItem(value: 'jain', child: Text('Jain')),
              ],
              onChanged: (v) => setState(() => _diet = v ?? _diet),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _allergiesCtrl,
              decoration: const InputDecoration(
                labelText: 'Food Allergies (comma-separated, optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _restrictionsCtrl,
              decoration: const InputDecoration(
                labelText: 'Food Restrictions (comma-separated, optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _language,
                    decoration: const InputDecoration(labelText: 'Language', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'te', child: Text('తెలుగు')),
                      DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                    ],
                    onChanged: (v) => setState(() => _language = v ?? _language),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _budgetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily Food Budget (INR)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _location,
              decoration: const InputDecoration(labelText: 'Workout Preference', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'home', child: Text('Home')),
                DropdownMenuItem(value: 'gym', child: Text('Gym')),
                DropdownMenuItem(value: 'both', child: Text('Both Home & Gym')),
              ],
              onChanged: (v) => setState(() => _location = v ?? _location),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _equipmentCtrl,
              decoration: const InputDecoration(
                labelText: 'Available Equipment (comma-separated)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: authState.isBusy ? null : _submit,
              child: authState.isBusy
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Generate My Plan'),
            ),
          ],
        ),
      ),
    );
  }
}
