import 'dart:convert';

import 'package:dio/dio.dart';

import 'app_exception.dart';
import 'exception_mapper.dart';
import 'failure.dart';

String? extractUsefulServerMessage(Object error) {
  final String? nested = _extractNestedMessage(error);
  if (nested != null) {
    return _toFriendlyMessage(nested);
  }

  final Failure failure = error is Failure
      ? error
      : mapExceptionToFailure(error);
  final String message = failure.message.trim();
  if (isGenericServerMessage(message)) {
    return null;
  }
  return _toFriendlyMessage(message);
}

Failure toUserVisibleFailure(Object error) {
  final Failure failure = error is Failure
      ? error
      : mapExceptionToFailure(error);
  final String? message = extractUsefulServerMessage(error);
  if (message == null) {
    return failure;
  }
  return copyFailureWithMessage(failure, message);
}

bool isGenericServerMessage(String message) {
  final String normalized = message.trim().toLowerCase();
  if (normalized.isEmpty) {
    return true;
  }
  return normalized == 'server error' ||
      normalized == 'unexpected request error' ||
      normalized == 'validationerror' ||
      normalized == 'validation error' ||
      normalized.contains('status code of 500') ||
      normalized ==
          'erpnext rejected the request. please check the submitted fields.';
}

Failure copyFailureWithMessage(Failure failure, String message) {
  final String normalized = message.trim();
  if (normalized.isEmpty) {
    return failure;
  }

  if (failure is NetworkFailure) {
    return NetworkFailure(message: normalized, code: failure.code);
  }
  if (failure is TimeoutFailure) {
    return TimeoutFailure(message: normalized, code: failure.code);
  }
  if (failure is UnauthorizedFailure) {
    return UnauthorizedFailure(message: normalized, code: failure.code);
  }
  if (failure is ForbiddenFailure) {
    return ForbiddenFailure(message: normalized, code: failure.code);
  }
  if (failure is ValidationFailure) {
    return ValidationFailure(message: normalized, code: failure.code);
  }
  if (failure is NotFoundFailure) {
    return NotFoundFailure(message: normalized, code: failure.code);
  }
  if (failure is ConflictFailure) {
    return ConflictFailure(message: normalized, code: failure.code);
  }
  if (failure is ServerFailure) {
    return ServerFailure(message: normalized, code: failure.code);
  }
  if (failure is UnknownFailure) {
    return UnknownFailure(message: normalized, code: failure.code);
  }
  return UnknownFailure(message: normalized, code: failure.code);
}

String? _extractNestedMessage(Object error) {
  if (error is DioException) {
    final Object? nestedError = error.error;
    if (nestedError is AppException) {
      final String nestedMessage = nestedError.message.trim();
      if (!isGenericServerMessage(nestedMessage)) {
        return nestedMessage;
      }
    }

    final String? responseMessage = _extractFromPayload(error.response?.data);
    if (responseMessage != null) {
      return responseMessage;
    }
  }

  if (error is AppException) {
    final String message = error.message.trim();
    if (!isGenericServerMessage(message)) {
      return message;
    }
  }

  return null;
}

String? _extractFromPayload(dynamic rawData) {
  final dynamic normalized = _normalizePayload(rawData);

  if (normalized is String) {
    final String message = _sanitizeMessage(normalized);
    return isGenericServerMessage(message) ? null : message;
  }

  if (normalized is List) {
    for (final dynamic value in normalized) {
      final String? message = _extractFromPayload(value);
      if (message != null) {
        return message;
      }
    }
    return null;
  }

  if (normalized is! Map) {
    return null;
  }

  final List<dynamic> candidates = <dynamic>[
    normalized['_server_messages'],
    normalized['message'],
    normalized['exception'],
    normalized['exc'],
    normalized['data'],
    normalized['title'],
  ];

  for (final dynamic candidate in candidates) {
    if (candidate == null) {
      continue;
    }
    if (candidate is String &&
        candidate.trim().startsWith('[') &&
        candidate.trim().endsWith(']')) {
      try {
        final dynamic decoded = jsonDecode(candidate);
        final String? message = _extractFromPayload(decoded);
        if (message != null) {
          return message;
        }
      } catch (_) {
        // Fall back to plain string handling below.
      }
    }

    final String? message = _extractFromPayload(candidate);
    if (message != null) {
      return message;
    }
  }

  return null;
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

String _sanitizeMessage(String value) {
  String text = value.trim();
  if (text.isEmpty) {
    return '';
  }

  final String? websiteMessage = _extractWebsiteResponseMessage(text);
  if (websiteMessage != null) {
    return websiteMessage;
  }

  text = text.replaceAllMapped(
    RegExp(r'<a\b[^>]*>(.*?)</a>', caseSensitive: false, dotAll: true),
    (Match match) => ' ${match.group(1) ?? ''} ',
  );
  text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
  text = text
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ');
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return text;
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

String _toFriendlyMessage(String message) {
  final String normalized = message.trim();
  final String lower = normalized.toLowerCase();

  if (lower.contains('item price appears multiple times based on price list')) {
    return 'An Item Price with the same Item, Price List, Currency, UOM, and date already exists. Open the existing Item Price and edit it instead.';
  }

  return normalized;
}
