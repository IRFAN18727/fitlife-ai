import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

class ApiClient {
  ApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 5),
                receiveTimeout: const Duration(seconds: 8),
                headers: const {'Accept': 'application/json'},
              ),
            );

  final Dio _dio;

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
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final backendHealthProvider = FutureProvider<BackendHealthStatus>((ref) async {
  return ref.read(apiClientProvider).checkHealth();
});
