import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:talker_flutter/talker_flutter.dart';

class LoggingInterceptor extends Interceptor {
  LoggingInterceptor(this._talker);

  final Talker _talker;

  // Header keys whose values must never appear in logs.
  static const Set<String> _sensitiveHeaders = <String>{
    'authorization',
    'cookie',
    'set-cookie',
    'x-api-key',
  };

  // Query parameter keys whose values must be redacted in logs.
  static const Set<String> _sensitiveQueryKeys = <String>{
    'pwd',
    'password',
    'token',
    'api_key',
    'api_secret',
  };

  Map<String, dynamic> _sanitizeHeaders(Map<String, dynamic> raw) {
    return raw.map((String k, dynamic v) {
      final String lower = k.toLowerCase();
      return MapEntry<String, dynamic>(
        k,
        _sensitiveHeaders.contains(lower) ? '[REDACTED]' : v,
      );
    });
  }

  Map<String, dynamic> _sanitizeQuery(Map<String, dynamic> raw) {
    return raw.map((String k, dynamic v) {
      return MapEntry<String, dynamic>(
        k,
        _sensitiveQueryKeys.contains(k.toLowerCase()) ? '[REDACTED]' : v,
      );
    });
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Skip verbose request logging in release builds to avoid leaking
    // request metadata into device logs or crash-reporting breadcrumbs.
    if (!kDebugMode) {
      handler.next(options);
      return;
    }
    final Map<String, dynamic> safeHeaders =
        _sanitizeHeaders(Map<String, dynamic>.from(options.headers));
    final Map<String, dynamic> safeQuery =
        _sanitizeQuery(Map<String, dynamic>.from(options.queryParameters));
    _talker.debug(
      'REQUEST ${options.method} ${options.uri} '
      'headers=$safeHeaders query=$safeQuery',
    );
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      _talker.info(
        'RESPONSE ${response.statusCode} ${response.requestOptions.uri}',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Always log errors but strip the URI query string in release mode to
    // avoid leaking filter/search parameters in production error traces.
    final String uri = kDebugMode
        ? err.requestOptions.uri.toString()
        : err.requestOptions.uri.replace(queryParameters: <String, dynamic>{}).toString();
    _talker.error(
      'NETWORK ERROR ${err.response?.statusCode} $uri',
      err,
      err.stackTrace,
    );
    handler.next(err);
  }
}
