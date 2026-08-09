import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../logging/app_logger.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/retry_interceptor.dart';

/// Shared factory wired with a global 401 → logout handler.
/// All authenticated API client providers should use this instead of
/// constructing a bare DioFactory(talker) themselves.
final dioFactoryProvider = Provider<DioFactory>((Ref ref) {
  return DioFactory(
    ref.watch(appLoggerProvider),
    onUnauthorized: () =>
        ref.read(authControllerProvider.notifier).setUnauthenticated(
          message: 'Session expired. Please log in again.',
        ),
  );
});

class DioFactory {
  DioFactory(this._talker, {this.onUnauthorized});

  final Talker _talker;

  /// Called on any 401 response — use to trigger global logout / login redirect.
  final void Function()? onUnauthorized;

  Dio create({
    required String baseUrl,
    Map<String, String>? headers,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout ?? const Duration(seconds: 15),
        receiveTimeout: receiveTimeout ?? const Duration(seconds: 20),
        headers: <String, String>{'Accept': 'application/json', ...?headers},
      ),
    );

    dio.interceptors.addAll(<Interceptor>[
      LoggingInterceptor(_talker),
      RetryInterceptor(dio),
      ErrorInterceptor(onUnauthorized: onUnauthorized),
    ]);

    return dio;
  }
}
