import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/models/auth_models.dart';
import '../config/app_config.dart';

class BackendHealthStatus {
  const BackendHealthStatus({
    required this.isHealthy,
    required this.message,
    this.version,
  });

  final bool isHealthy;
  final String message;
  final String? version;
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

abstract class TokenStore {
  Future<({String? accessToken, String? refreshToken})> readTokens();
  Future<void> saveTokens({required String accessToken, required String refreshToken});
  Future<void> clearTokens();
}

class SharedPrefsTokenStore implements TokenStore {
  static const _accessKey = 'fitlife_access_token';
  static const _refreshKey = 'fitlife_refresh_token';

  @override
  Future<({String? accessToken, String? refreshToken})> readTokens() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      accessToken: prefs.getString(_accessKey),
      refreshToken: prefs.getString(_refreshKey),
    );
  }

  @override
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessKey, accessToken);
    await prefs.setString(_refreshKey, refreshToken);
  }

  @override
  Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
  }
}

class MemoryTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<({String? accessToken, String? refreshToken})> readTokens() async {
    return (accessToken: _access, refreshToken: _refresh);
  }

  @override
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    _access = null;
    _refresh = null;
  }
}

class ApiClient {
  ApiClient({Dio? dio, TokenStore? tokenStore})
      : _tokenStore = tokenStore ?? SharedPrefsTokenStore(),
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 10),
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            );

  final Dio _dio;
  final TokenStore _tokenStore;

  TokenStore get tokenStore => _tokenStore;

  Future<BackendHealthStatus> checkHealth() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/health');
      final data = response.data ?? <String, dynamic>{};
      final ok = response.statusCode == 200 && data['status'] == 'ok';
      return BackendHealthStatus(
        isHealthy: ok,
        message: ok ? 'Connected to FitLife AI API' : 'Unexpected server status',
        version: data['version']?.toString(),
      );
    } on DioException catch (e) {
      return BackendHealthStatus(
        isHealthy: false,
        message: e.type == DioExceptionType.connectionTimeout
            ? 'Connection timed out'
            : 'Offline or backend unavailable',
      );
    }
  }

  Future<AuthTokens> register({
    required String email,
    required String password,
    required bool consentAccepted,
    required String preferredLanguage,
  }) async {
    final data = await _send(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/register',
        data: {
          'email': email.trim(),
          'password': password,
          'consent_accepted': consentAccepted,
          'preferred_language': preferredLanguage,
        },
      ),
    );
    final tokens = AuthTokens.fromJson(data);
    await _tokenStore.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return tokens;
  }

  Future<AuthTokens> login({required String email, required String password}) async {
    final data = await _send(
      () => _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/login',
        data: {'email': email.trim(), 'password': password},
      ),
    );
    final tokens = AuthTokens.fromJson(data);
    await _tokenStore.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    return tokens;
  }

  Future<void> logout() async {
    final stored = await _tokenStore.readTokens();
    try {
      if (stored.accessToken != null) {
        await _dio.post<Map<String, dynamic>>(
          '/api/v1/auth/logout',
          data: {'refresh_token': stored.refreshToken},
          options: Options(headers: {'Authorization': 'Bearer ${stored.accessToken}'}),
        );
      }
    } catch (_) {
      // Clear local session even if server/network is unreachable.
    } finally {
      await _tokenStore.clearTokens();
    }
  }

  Future<FullProfileData> fetchProfile() async {
    final data = await _sendAuthorized(
      (token) => _dio.get<Map<String, dynamic>>(
        '/api/v1/profile',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      ),
    );
    return FullProfileData.fromJson(data);
  }

  Future<FullProfileData> completeOnboarding(OnboardingPayload payload) async {
    final data = await _sendAuthorized(
      (token) => _dio.put<Map<String, dynamic>>(
        '/api/v1/profile/onboarding',
        data: payload.toJson(),
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      ),
    );
    return FullProfileData.fromJson(data);
  }

  Future<FullProfileData> updateProfile(Map<String, dynamic> updates) async {
    final data = await _sendAuthorized(
      (token) => _dio.patch<Map<String, dynamic>>(
        '/api/v1/profile',
        data: updates,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      ),
    );
    return FullProfileData.fromJson(data);
  }

  Future<NotificationPreferencesData> updateNotifications({
    bool? waterRemindersEnabled,
    bool? workoutRemindersEnabled,
    bool? mealRemindersEnabled,
  }) async {
    final data = await _sendAuthorized(
      (token) => _dio.patch<Map<String, dynamic>>(
        '/api/v1/profile/notifications',
        data: {
          if (waterRemindersEnabled != null) 'water_reminders_enabled': waterRemindersEnabled,
          if (workoutRemindersEnabled != null) 'workout_reminders_enabled': workoutRemindersEnabled,
          if (mealRemindersEnabled != null) 'meal_reminders_enabled': mealRemindersEnabled,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      ),
    );
    return NotificationPreferencesData.fromJson(data);
  }

  Future<Map<String, dynamic>> exportUserData() async {
    return _sendAuthorized(
      (token) => _dio.get<Map<String, dynamic>>(
        '/api/v1/profile/export',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      ),
    );
  }

  Future<void> deleteAccount() async {
    await _sendAuthorized(
      (token) => _dio.delete<Map<String, dynamic>>(
        '/api/v1/profile/account',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      ),
    );
    await _tokenStore.clearTokens();
  }

  Future<Map<String, dynamic>> _sendAuthorized(
    Future<Response<Map<String, dynamic>>> Function(String accessToken) call,
  ) async {
    final tokens = await _tokenStore.readTokens();
    final accessToken = tokens.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      throw const ApiException('Please sign in to continue.', statusCode: 401);
    }

    try {
      return await _send(() => call(accessToken));
    } on ApiException catch (err) {
      if (err.statusCode == 401 && tokens.refreshToken != null) {
        final refreshed = await _tryRefresh(tokens.refreshToken!);
        if (refreshed != null) {
          return _send(() => call(refreshed.accessToken));
        }
      }
      rethrow;
    }
  }

  Future<AuthTokens?> _tryRefresh(String refreshToken) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final body = response.data;
      if (response.statusCode == 200 && body != null) {
        final rotated = AuthTokens.fromJson(body);
        await _tokenStore.saveTokens(
          accessToken: rotated.accessToken,
          refreshToken: rotated.refreshToken,
        );
        return rotated;
      }
    } catch (_) {
      await _tokenStore.clearTokens();
    }
    return null;
  }

  Future<Map<String, dynamic>> _send(
    Future<Response<Map<String, dynamic>>> Function() requestFn,
  ) async {
    try {
      final response = await requestFn();
      return response.data ?? <String, dynamic>{};
    } on DioException catch (e) {
      final detail = _extractErrorDetail(e.response?.data);
      throw ApiException(
        detail ??
            (e.type == DioExceptionType.connectionTimeout
                ? 'Connection timed out. Please check your internet.'
                : 'Unable to reach FitLife AI server.'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  String? _extractErrorDetail(dynamic data) {
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty && detail.first is Map) {
        return detail.first['msg']?.toString();
      }
    }
    return null;
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final backendHealthProvider = FutureProvider<BackendHealthStatus>((ref) async {
  return ref.read(apiClientProvider).checkHealth();
});
