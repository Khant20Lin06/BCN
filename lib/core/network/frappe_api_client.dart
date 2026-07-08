import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../features/auth/domain/entities/session_entity.dart';
import '../error/app_exception.dart';
import '../storage/secure_storage_service.dart';
import 'dio_factory.dart';

class FrappeApiClient {
  FrappeApiClient({
    required SecureStorageService storageService,
    required DioFactory dioFactory,
  }) : _storageService = storageService,
       _dioFactory = dioFactory;

  final SecureStorageService _storageService;
  final DioFactory _dioFactory;

  // Cache keyed by "baseUrl|cookieHeader" so authenticated and anonymous
  // instances are distinct, and a new cookie (re-login) invalidates the old one.
  final Map<String, Dio> _dioCache = <String, Dio>{};

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    SessionEntity? sessionOverride,
    bool requireAuth = true,
    String? baseUrlOverride,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) async {
    final Dio dio = await _buildDio(
      sessionOverride: sessionOverride,
      requireAuth: requireAuth,
      baseUrlOverride: baseUrlOverride,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    );
    final Response<dynamic> response = await dio.get<dynamic>(
      path,
      queryParameters: queryParameters,
    );
    return _asMap(response.data);
  }

  Future<Response<dynamic>> getRaw(
    String path, {
    Map<String, dynamic>? queryParameters,
    SessionEntity? sessionOverride,
    bool requireAuth = true,
    String? baseUrlOverride,
    Options? options,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) async {
    final Dio dio = await _buildDio(
      sessionOverride: sessionOverride,
      requireAuth: requireAuth,
      baseUrlOverride: baseUrlOverride,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    );
    return dio.get<dynamic>(
      path,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    SessionEntity? sessionOverride,
    bool requireAuth = true,
    String? baseUrlOverride,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) async {
    final Dio dio = await _buildDio(
      sessionOverride: sessionOverride,
      requireAuth: requireAuth,
      baseUrlOverride: baseUrlOverride,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    );
    final Response<dynamic> response = await dio.post<dynamic>(
      path,
      data: data,
    );
    return _asMap(response.data);
  }

  Future<Response<dynamic>> postRaw(
    String path, {
    Object? data,
    bool requireAuth = true,
    SessionEntity? sessionOverride,
    String? baseUrlOverride,
    Options? options,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) async {
    final Dio dio = await _buildDio(
      sessionOverride: sessionOverride,
      requireAuth: requireAuth,
      baseUrlOverride: baseUrlOverride,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    );
    return dio.post<dynamic>(path, data: data, options: options);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? data,
    SessionEntity? sessionOverride,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) async {
    final Dio dio = await _buildDio(
      sessionOverride: sessionOverride,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    );
    final Response<dynamic> response = await dio.put<dynamic>(path, data: data);
    return _asMap(response.data);
  }

  Future<void> delete(
    String path, {
    SessionEntity? sessionOverride,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) async {
    final Dio dio = await _buildDio(
      sessionOverride: sessionOverride,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    );
    await dio.delete<dynamic>(path);
  }

  Future<Dio> _buildDio({
    SessionEntity? sessionOverride,
    bool requireAuth = true,
    String? baseUrlOverride,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) async {
    final SessionEntity? session =
        sessionOverride ?? await _storageService.getSession();

    if (requireAuth) {
      if (session == null) {
        throw UnauthorizedException(
          message: 'Session not found',
          statusCode: 401,
        );
      }

      final String sanitizedBaseUrl = _sanitizeBaseUrl(session.baseUrl);
      _validateBaseUrl(sanitizedBaseUrl);

      // Skip cache when a custom timeout is requested — the caller needs a
      // dedicated instance with different timeout settings.
      if (connectTimeout == null && receiveTimeout == null) {
        final String cacheKey = '$sanitizedBaseUrl|${session.cookieHeader}';
        return _dioCache.putIfAbsent(
          cacheKey,
          () => _dioFactory.create(
            baseUrl: sanitizedBaseUrl,
            headers: <String, String>{'Cookie': session.cookieHeader},
          ),
        );
      }
      return _dioFactory.create(
        baseUrl: sanitizedBaseUrl,
        headers: <String, String>{'Cookie': session.cookieHeader},
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
      );
    }

    final String baseUrl = _sanitizeBaseUrl(
      (baseUrlOverride ?? session?.baseUrl ?? '').trim(),
    );
    if (baseUrl.isEmpty) {
      throw AppException(message: 'Server URL is not configured');
    }
    _validateBaseUrl(baseUrl);

    if (connectTimeout == null && receiveTimeout == null) {
      final String cacheKey = '$baseUrl|anon';
      return _dioCache.putIfAbsent(
        cacheKey,
        () => _dioFactory.create(baseUrl: baseUrl),
      );
    }
    return _dioFactory.create(
      baseUrl: baseUrl,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
    );
  }

  /// Call when the session changes (login/logout) to drop stale Dio instances.
  void clearDioCache() => _dioCache.clear();

  void _validateBaseUrl(String baseUrl) {
    final Uri uri = Uri.parse(baseUrl);
    if (kReleaseMode && uri.scheme.toLowerCase() != 'https') {
      throw AppException(message: 'HTTPS is required in production mode');
    }

    if (!kReleaseMode &&
        uri.scheme.toLowerCase() != 'https' &&
        uri.host != 'localhost') {
      throw const HttpException(
        'Non-HTTPS URL is not allowed for non-localhost targets',
      );
    }
  }

  String _sanitizeBaseUrl(String value) {
    final StringBuffer buffer = StringBuffer();
    for (final int rune in value.runes) {
      if (rune < 0x20 || rune == 0x7f) {
        continue;
      }
      buffer.writeCharCode(rune);
    }
    final String sanitized = buffer.toString().trim();
    if (sanitized.endsWith('/')) {
      return sanitized.substring(0, sanitized.length - 1);
    }
    return sanitized;
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    throw AppException(message: 'Invalid response payload type');
  }
}
