import 'dart:convert';

import 'package:dio/dio.dart';

import '../../error/app_exception.dart';

class ErrorInterceptor extends Interceptor {
  ErrorInterceptor({this.onUnauthorized});

  /// Called when the server returns 401. Use this to trigger a global
  /// logout / redirect-to-login without creating a circular dependency
  /// between the network layer and the auth controller.
  final void Function()? onUnauthorized;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final dynamic rawData = err.response?.data;
    String message = _extractMessage(
      rawData,
      _fallbackMessageForStatus(err.response?.statusCode, err.message),
    );
    String? code;

    if (rawData is Map<String, dynamic>) {
      code = rawData['exc_type'] as String?;
    }

    final int? statusCode = err.response?.statusCode;

    final AppException appException;
    if (statusCode == 401) {
      appException = UnauthorizedException(
        message: message,
        code: code,
        statusCode: statusCode,
      );
      onUnauthorized?.call();
    } else if (statusCode == 403) {
      appException = ForbiddenException(
        message: message,
        code: code,
        statusCode: statusCode,
      );
    } else if (statusCode == 417) {
      appException = ValidationException(
        message: message,
        code: code,
        statusCode: statusCode,
      );
    } else if (statusCode == 404) {
      appException = NotFoundException(
        message: message,
        code: code,
        statusCode: statusCode,
      );
    } else if (statusCode == 409) {
      appException = ConflictException(
        message: message,
        code: code,
        statusCode: statusCode,
      );
    } else if (statusCode != null && statusCode >= 500) {
      appException = ServerException(
        message: message,
        code: code,
        statusCode: statusCode,
      );
    } else {
      appException = AppException(
        message: message,
        code: code,
        statusCode: statusCode,
      );
    }

    handler.reject(err.copyWith(error: appException));
  }

  String _extractMessage(dynamic rawData, String fallback) {
    final dynamic normalized = _normalizePayload(rawData);

    if (normalized is String) {
      final String parsed = _extractFromExceptionText(normalized);
      if (parsed.isNotEmpty) {
        return _sanitizeMessage(parsed);
      }
      final String cleaned = _sanitizeMessage(normalized);
      return cleaned.isEmpty ? fallback : cleaned;
    }

    if (normalized is List<dynamic>) {
      for (final dynamic entry in normalized) {
        final String parsed = _extractMessage(entry, '');
        if (parsed.isNotEmpty) {
          return parsed;
        }
      }
      return fallback;
    }

    if (normalized is! Map<String, dynamic>) {
      return fallback;
    }

    final List<String> candidates = <String>[];

    final String? serverMessages = normalized['_server_messages'] as String?;
    if (serverMessages != null && serverMessages.isNotEmpty) {
      try {
        final List<dynamic> parsed =
            jsonDecode(serverMessages) as List<dynamic>;
        for (final dynamic entry in parsed) {
          final String nestedMessage = _extractMessage(entry, '');
          if (nestedMessage.isNotEmpty) {
            candidates.add(_sanitizeMessage(nestedMessage));
          }
        }
      } catch (_) {
        final String cleaned = _extractFromExceptionText(serverMessages);
        if (cleaned.isNotEmpty) {
          candidates.add(_sanitizeMessage(cleaned));
        } else {
          final String sanitized = _sanitizeMessage(serverMessages);
          if (sanitized.isNotEmpty) {
            candidates.add(sanitized);
          }
        }
      }
    }

    final String directMessage = _extractMessage(normalized['message'], '');
    if (directMessage.isNotEmpty) {
      candidates.add(directMessage);
    }

    final String exceptionText = _extractMessage(normalized['exception'], '');
    if (exceptionText.isNotEmpty) {
      candidates.add(exceptionText);
    }

    final String excText = _extractMessage(normalized['exc'], '');
    if (excText.isNotEmpty) {
      candidates.add(excText);
    }

    final String dataText = _extractMessage(normalized['data'], '');
    if (dataText.isNotEmpty) {
      candidates.add(dataText);
    }

    final String titleText = _extractMessage(normalized['title'], '');
    if (titleText.isNotEmpty) {
      candidates.add(titleText);
    }

    final String excType = (normalized['exc_type'] as String? ?? '').trim();
    if (excType.isNotEmpty) {
      candidates.add(_sanitizeMessage(excType));
    }

    final String best = _pickBestMessage(candidates);
    if (best.isNotEmpty) {
      return best;
    }

    return fallback;
  }

  dynamic _normalizePayload(dynamic rawData) {
    if (rawData is String) {
      final String trimmed = rawData.trim();
      if (trimmed.isEmpty) {
        return trimmed;
      }
      try {
        return jsonDecode(trimmed);
      } catch (_) {
        return trimmed;
      }
    }
    return rawData;
  }

  String _extractFromExceptionText(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '';
    }

    final List<String> lines = trimmed
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      return '';
    }

    for (int i = lines.length - 1; i >= 0; i--) {
      final String line = lines[i];
      if (line.startsWith('Traceback')) {
        continue;
      }
      if (line.startsWith('File ')) {
        continue;
      }
      if (line.contains(':')) {
        final List<String> parts = line.split(':');
        if (parts.length >= 2) {
          final String message = parts.sublist(1).join(':').trim();
          if (message.isNotEmpty) {
            return _sanitizeMessage(message);
          }
        }
      }
      if (line.isNotEmpty) {
        return _sanitizeMessage(line);
      }
    }
    return '';
  }

  // Map known Frappe/Python exception class names to safe, user-facing strings
  // so internal implementation details are never shown in the UI.
  static const Map<String, String> _technicalErrorMap = <String, String>{
    'IntegrityError':       'A duplicate or constraint violation occurred.',
    'PermissionError':      'You do not have permission to perform this action.',
    'LinkExistsError':      'This record is linked and cannot be removed.',
    'DoesNotExistError':    'The requested record does not exist.',
    'TimestampMismatchError': 'The record was modified by someone else. Please reload.',
    'CharacterLengthExceededError': 'A field value is too long.',
    'InvalidStatusError':   'This action is not allowed in the current status.',
    'AuthenticationError':  'Authentication failed. Please log in again.',
    'CSRFTokenError':       'Session expired. Please log in again.',
  };

  // Frappe permission message patterns that should map to a friendly string.
  static const List<(String, String)> _permissionPatterns =
      <(String, String)>[
    (
      'does not have doctype access via role permission',
      'You do not have permission to access this feature. Please contact your administrator.',
    ),
    (
      'not permitted to read',
      'You do not have permission to view this record.',
    ),
    (
      'not permitted to write',
      'You do not have permission to edit this record.',
    ),
    (
      'not permitted to create',
      'You do not have permission to create this record.',
    ),
    (
      'not permitted to delete',
      'You do not have permission to delete this record.',
    ),
    (
      'not permitted to submit',
      'You do not have permission to submit this record.',
    ),
  ];

  String _sanitizeMessage(String value) {
    String text = value.trim();
    if (text.isEmpty) {
      return '';
    }

    // Replace known technical exception class names before any other processing.
    for (final MapEntry<String, String> entry in _technicalErrorMap.entries) {
      if (text.contains(entry.key)) {
        return entry.value;
      }
    }

    // Replace verbose Frappe permission messages with friendly equivalents.
    final String lower = text.toLowerCase();
    for (final (String pattern, String friendly) in _permissionPatterns) {
      if (lower.contains(pattern)) {
        return friendly;
      }
    }

    // Check for HTML responses (login redirect, 404 pages) before any regex
    // processing — the regexes below would mangle raw HTML content.
    final String? websiteMessage = _extractWebsiteResponseMessage(text);
    if (websiteMessage != null) {
      return websiteMessage;
    }

    // Strip server-side file system paths that may reveal directory structure.
    // Only applied after confirming the text is not an HTML document.
    // e.g. "/home/frappe/apps/erpnext/foo.py, line 42"
    text = text.replaceAll(
      RegExp(
        r'(?<!\w)(?:\/[\w\-.]+){2,}(?:\.py)?(?:,\s*line\s*\d+)?',
        caseSensitive: false,
      ),
      '',
    );

    text = text.replaceAllMapped(
      RegExp(r'<a\b[^>]*>(.*?)</a>', caseSensitive: false, dotAll: true),
      (Match match) => ' ${match.group(1) ?? ''} ',
    );
    text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = text.replaceAll(RegExp(r'https?://[^\s"<>]+'), ' ');
    text = text.replaceAll(RegExp(r'//[^\s"<>]+'), ' ');
    text = text
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
    text = text.replaceAll(RegExp("^[\\'\"`>\\s]+"), '');
    text = text.replaceAll(RegExp("[\\'\"`\\s]+\$"), '');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return _normalizeLinkedMessage(text);
  }

  String? _extractWebsiteResponseMessage(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final String lower = trimmed.toLowerCase();
    final bool looksLikeWebsiteDocument =
        lower.contains('<!doctype html') ||
        lower.contains('<html') ||
        lower.contains('<body') ||
        lower.contains('window.frappe') ||
        lower.contains('frappe.ready_events') ||
        lower.contains('apps_data');
    if (!looksLikeWebsiteDocument) {
      return null;
    }

    if (lower.contains('window.is_404') ||
        lower.contains("there's nothing here") ||
        lower.contains('there is nothing here') ||
        lower.contains('<title>not found') ||
        lower.startsWith('not found')) {
      return 'The requested page was not found on the server.';
    }

    if (lower.contains('login') || lower.contains('sign in')) {
      return 'The server returned the login page instead of API data. Please sign in again and retry.';
    }

    return 'The server returned an unexpected website page instead of API data.';
  }

  String _normalizeLinkedMessage(String value) {
    final String normalized = value.trim();
    if (normalized.isEmpty) {
      return '';
    }

    final RegExp linkedPattern = RegExp(
      r'([A-Za-z0-9._@/-]+)\s+is linked with\s+([A-Za-z ]+?)\s+([A-Za-z0-9._@/-]+)',
      caseSensitive: false,
    );
    final RegExpMatch? linkedMatch = linkedPattern.firstMatch(normalized);
    if (linkedMatch != null) {
      final String source = linkedMatch.group(1)!.trim();
      final String linkedType = linkedMatch.group(2)!.trim();
      final String linkedId = linkedMatch.group(3)!.trim();
      return '$source is linked with $linkedType $linkedId. Hard delete is blocked. Remove the linked record first or set it inactive.';
    }

    if (normalized.toLowerCase().contains('is linked with')) {
      return '$normalized Hard delete is blocked.';
    }

    return normalized;
  }

  String _pickBestMessage(List<String> candidates) {
    String best = '';
    int bestScore = -1;

    for (final String candidate in candidates) {
      final String normalized = _sanitizeMessage(candidate);
      if (normalized.isEmpty) {
        continue;
      }

      final int score = _messageScore(normalized);
      if (score > bestScore) {
        best = normalized;
        bestScore = score;
      }
    }

    return best;
  }

  int _messageScore(String value) {
    final String normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) {
      return -1;
    }

    int score = normalized.length;
    score += RegExp(r'[a-z0-9]').allMatches(normalized).length;
    if (normalized.contains('default account')) {
      score += 120;
    }
    if (normalized.contains('expense claim type')) {
      score += 120;
    }
    if (normalized.contains('payable account')) {
      score += 80;
    }
    if (normalized.contains('validation')) {
      score += 20;
    }
    if (normalized.split(' ').length <= 2) {
      score -= 120;
    }
    if (normalized == 'validationerror' || normalized == 'validation error') {
      score -= 150;
    }
    return score;
  }

  String _fallbackMessageForStatus(int? statusCode, String? dioMessage) {
    switch (statusCode) {
      case 401:
        return 'Unauthorized';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'Resource not found';
      case 409:
        return 'Conflict';
      case 417:
        return 'ERPNext rejected the request. Please check the submitted fields.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'Server error';
        }
    }

    final String normalized = (dioMessage ?? '').trim();
    if (normalized.isEmpty ||
        normalized.contains('This exception was thrown because')) {
      return 'Unexpected request error';
    }
    return normalized;
  }
}
