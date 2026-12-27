import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../models/auth_models.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  needsOnboarding,
  authenticated,
}

class AuthState {
  const AuthState({
    required this.status,
    this.profile,
    this.isBusy = false,
    this.errorMessage,
  });

  final AuthStatus status;
  final FullProfileData? profile;
  final bool isBusy;
  final String? errorMessage;

  AuthState copyWith({
    AuthStatus? status,
    FullProfileData? profile,
    bool clearProfile = false,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      profile: clearProfile ? null : (profile ?? this.profile),
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._apiClient, this._ref)
      : super(const AuthState(status: AuthStatus.initializing)) {
    restoreSession();
  }

  final ApiClient _apiClient;
  final Ref _ref;

  Future<void> restoreSession() async {
    final tokens = await _apiClient.tokenStore.readTokens();
    if (tokens.accessToken == null || tokens.accessToken!.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      final profile = await _apiClient.fetchProfile();
      _syncLanguageFromProfile(profile);
      state = AuthState(
        status: profile.user.onboardingCompleted
            ? AuthStatus.authenticated
            : AuthStatus.needsOnboarding,
        profile: profile,
      );
    } on ApiException {
      await _apiClient.tokenStore.clearTokens();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required bool consentAccepted,
    required AppLanguage language,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _apiClient.register(
        email: email,
        password: password,
        consentAccepted: consentAccepted,
        preferredLanguage: language.code,
      );
      final profile = await _apiClient.fetchProfile();
      _ref.read(appLanguageProvider.notifier).state = language;
      state = AuthState(
        status: AuthStatus.needsOnboarding,
        profile: profile,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isBusy: false,
        errorMessage: e.message,
      );
      return false;
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _apiClient.login(email: email, password: password);
      final profile = await _apiClient.fetchProfile();
      _syncLanguageFromProfile(profile);
      state = AuthState(
        status: profile.user.onboardingCompleted
            ? AuthStatus.authenticated
            : AuthStatus.needsOnboarding,
        profile: profile,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isBusy: false,
        errorMessage: e.message,
      );
      return false;
    }
  }

  Future<FullProfileData?> completeOnboarding(OnboardingPayload payload) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final profile = await _apiClient.completeOnboarding(payload);
      _syncLanguageFromProfile(profile);
      state = AuthState(
        status: AuthStatus.authenticated,
        profile: profile,
      );
      return profile;
    } on ApiException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return null;
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final profile = await _apiClient.updateProfile(updates);
      _syncLanguageFromProfile(profile);
      state = state.copyWith(
        status: profile.user.onboardingCompleted
            ? AuthStatus.authenticated
            : AuthStatus.needsOnboarding,
        profile: profile,
        isBusy: false,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> updateLanguage(AppLanguage language) async {
    _ref.read(appLanguageProvider.notifier).state = language;
    if (state.status == AuthStatus.authenticated || state.status == AuthStatus.needsOnboarding) {
      await updateProfile({'preferred_language': language.code});
    }
  }

  Future<void> updateNotifications({
    bool? waterRemindersEnabled,
    bool? workoutRemindersEnabled,
    bool? mealRemindersEnabled,
  }) async {
    try {
      final updated = await _apiClient.updateNotifications(
        waterRemindersEnabled: waterRemindersEnabled,
        workoutRemindersEnabled: workoutRemindersEnabled,
        mealRemindersEnabled: mealRemindersEnabled,
      );
      final current = state.profile;
      if (current != null) {
        state = state.copyWith(
          profile: FullProfileData(
            user: current.user,
            profile: current.profile,
            preferences: current.preferences,
            activeGoal: current.activeGoal,
            notificationPreferences: updated,
          ),
        );
      }
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
    }
  }

  Future<Map<String, dynamic>?> exportData() async {
    try {
      return await _apiClient.exportUserData();
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return null;
    }
  }

  Future<bool> deleteAccount() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _apiClient.deleteAccount();
      state = const AuthState(status: AuthStatus.unauthenticated);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> logout() async {
    await _apiClient.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void _syncLanguageFromProfile(FullProfileData profile) {
    final code = profile.preferences?.preferredLanguage;
    if (code == null) return;
    final match = AppLanguage.values.where((l) => l.code == code).firstOrNull;
    if (match != null) {
      _ref.read(appLanguageProvider.notifier).state = match;
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(apiClientProvider), ref);
});

class AuthRouterListenable extends ChangeNotifier {
  AuthRouterListenable(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
}

final authRouterListenableProvider = Provider<AuthRouterListenable>((ref) {
  return AuthRouterListenable(ref);
});
