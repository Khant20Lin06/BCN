import 'dart:convert';

import 'package:talker_flutter/talker_flutter.dart';

enum AppTraceDomain { auth, pos, item, print, report }

extension AppTraceDomainLabel on AppTraceDomain {
  String get label => switch (this) {
    AppTraceDomain.auth => 'AUTH',
    AppTraceDomain.pos => 'POS',
    AppTraceDomain.item => 'ITEM',
    AppTraceDomain.print => 'PRINT',
    AppTraceDomain.report => 'REPORT',
  };
}

void appTraceInfo(
  Talker? logger,
  AppTraceDomain domain, {
  required String stage,
  String? scope,
  Map<String, dynamic>? details,
}) {
  if (logger == null) {
    return;
  }
  logger.info(_formatTrace(domain, stage: stage, scope: scope, details: details));
}

void appTraceWarning(
  Talker? logger,
  AppTraceDomain domain, {
  required String stage,
  String? scope,
  Map<String, dynamic>? details,
}) {
  if (logger == null) {
    return;
  }
  logger.warning(
    _formatTrace(domain, stage: stage, scope: scope, details: details),
  );
}

void appTraceError(
  Talker? logger,
  AppTraceDomain domain, {
  required String stage,
  String? scope,
  Map<String, dynamic>? details,
  Object? error,
  StackTrace? stackTrace,
}) {
  if (logger == null) {
    return;
  }
  logger.error(
    _formatTrace(domain, stage: stage, scope: scope, details: details),
    error,
    stackTrace,
  );
}

String _formatTrace(
  AppTraceDomain domain, {
  required String stage,
  String? scope,
  Map<String, dynamic>? details,
}) {
  final String prefix = scope?.trim().isNotEmpty == true
      ? '${domain.label} TRACE [${scope!.trim()}]'
      : '${domain.label} TRACE';
  return '$prefix stage=$stage details=${_encodeDetails(details)}';
}

String _encodeDetails(Map<String, dynamic>? details) {
  if (details == null || details.isEmpty) {
    return '{}';
  }
  try {
    return jsonEncode(details);
  } catch (_) {
    return details.toString();
  }
}
