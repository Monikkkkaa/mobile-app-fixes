import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/provider/auth_provider.dart';
import '../services/secure_token_store.dart';
import 'api_endpoints.dart';

final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: dotenv.env['API_BASE_URL'] ?? ApiEndpoints.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        // Automatically inject the authorization token for every request
        // Read synchronously from memory to prevent blocking disk I/O on every request
        // Using SecureTokenStore bypasses Riverpod CircularDependencyError during state transitions
        final token = SecureTokenStore.instance.inMemoryToken;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException e, handler) async {
        // Global error handling, e.g., token refresh logic
        final path = e.requestOptions.path;
        final isAuthRequest = path.contains('/api/v1/refresh') || 
                              path.contains('/api/v1/auth/user/otp-verify') ||
                              path.contains('/api/v1/auth/user/otp-send');
        
        if (e.response?.statusCode == 401 && !isAuthRequest) {
          // Token expired or invalid, attempt refresh
          final success = await ref.read(authProvider.notifier).refreshToken();
          if (success) {
            // Retry the request with the new token
            final newOpts = e.requestOptions;
            final token = SecureTokenStore.instance.inMemoryToken;
            if (token != null) {
              newOpts.headers['Authorization'] = 'Bearer $token';
            }
            try {
              final response = await dio.fetch(newOpts);
              return handler.resolve(response);
            } on DioException catch (retryErr) {
              return handler.next(retryErr);
            }
          }
          // If refresh fails, authProvider logs out automatically
        }
        return handler.next(e);
      },
    ),
  );

  // Add logging in debug mode
  dio.interceptors.add(LogInterceptor(
    request: true,
    requestHeader: true,
    requestBody: true,
    responseHeader: true,
    responseBody: true,
    error: true,
  ));

  return dio;
});
