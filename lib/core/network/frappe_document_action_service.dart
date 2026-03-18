import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../error/failure.dart';
import 'frappe_api_client.dart';

typedef FrappeDocumentFetcher = Future<Map<String, dynamic>> Function(String id);
typedef FrappeDocumentActionVerifier =
    bool Function(Map<String, dynamic> document);

class FrappeDocumentActionService {
  FrappeDocumentActionService(this._apiClient);

  final FrappeApiClient _apiClient;

  Future<void> applyDocAction({
    required String resourcePath,
    required String id,
    required String action,
    required FrappeDocumentFetcher fetchDocument,
    bool enableDeskFallback = false,
    FrappeDocumentFetcher? fetchVerificationDocument,
    FrappeDocumentActionVerifier? isActionApplied,
    String? verificationFailureMessage,
    int retryCount = 3,
    int verificationAttempts = 5,
    Duration verificationDelay = const Duration(milliseconds: 250),
  }) async {
    final String normalizedId = id.trim();
    if (normalizedId.isEmpty) {
      throw const ValidationFailure(message: 'Document ID is missing.');
    }

    final FrappeDocumentFetcher verifyFetcher =
        fetchVerificationDocument ?? fetchDocument;

    try {
      await _postResourceDocAction(
        resourcePath: resourcePath,
        id: normalizedId,
        action: action,
      );
      if (await _verifyActionApplied(
        id: normalizedId,
        verifyFetcher: verifyFetcher,
        isActionApplied: isActionApplied,
        verificationAttempts: verificationAttempts,
        verificationDelay: verificationDelay,
      )) {
        return;
      }
    } on DioException catch (error) {
      if (!_shouldFallbackToClientDocAction(error)) {
        rethrow;
      }
    }

    if (enableDeskFallback) {
      for (int attempt = 0; attempt < retryCount; attempt++) {
        final Map<String, dynamic> doc = await fetchDocument(normalizedId);
        try {
          await _postDeskDocAction(action: action, doc: doc);
          if (await _verifyActionApplied(
            id: normalizedId,
            verifyFetcher: verifyFetcher,
            isActionApplied: isActionApplied,
            verificationAttempts: verificationAttempts,
            verificationDelay: verificationDelay,
          )) {
            return;
          }
        } on DioException catch (error) {
          if (_isStaleDocumentError(error) && attempt < retryCount - 1) {
            continue;
          }
          if (!_shouldFallbackFromDeskDocAction(error)) {
            rethrow;
          }
          break;
        }
      }
    }

    final String method = action == 'submit'
        ? '/api/method/frappe.client.submit'
        : '/api/method/frappe.client.cancel';

    for (int attempt = 0; attempt < retryCount; attempt++) {
      final Map<String, dynamic> doc = await fetchDocument(normalizedId);
      try {
        await _postClientDocAction(method, doc);
        if (await _verifyActionApplied(
          id: normalizedId,
          verifyFetcher: verifyFetcher,
          isActionApplied: isActionApplied,
          verificationAttempts: verificationAttempts,
          verificationDelay: verificationDelay,
        )) {
          return;
        }
      } on DioException catch (error) {
        if (_isStaleDocumentError(error) && attempt < retryCount - 1) {
          continue;
        }
        rethrow;
      }
    }

    if (isActionApplied != null) {
      throw ValidationFailure(
        message:
            verificationFailureMessage ??
            'Document action did not change the document state.',
      );
    }
  }

  Future<void> deleteDocument({
    required String resourcePath,
    required String id,
  }) async {
    final String normalizedId = id.trim();
    if (normalizedId.isEmpty) {
      throw const ValidationFailure(message: 'Document ID is missing.');
    }
    await _apiClient.delete('$resourcePath/${Uri.encodeComponent(normalizedId)}');
  }

  Future<bool> _verifyActionApplied({
    required String id,
    required FrappeDocumentFetcher verifyFetcher,
    required FrappeDocumentActionVerifier? isActionApplied,
    required int verificationAttempts,
    required Duration verificationDelay,
  }) async {
    if (isActionApplied == null) {
      return true;
    }

    Map<String, dynamic> latest = await verifyFetcher(id);
    if (isActionApplied(latest)) {
      return true;
    }

    for (int attempt = 0; attempt < verificationAttempts; attempt++) {
      await Future<void>.delayed(verificationDelay);
      latest = await verifyFetcher(id);
      if (isActionApplied(latest)) {
        return true;
      }
    }

    return false;
  }

  Future<void> _postResourceDocAction({
    required String resourcePath,
    required String id,
    required String action,
  }) async {
    await _apiClient.postRaw(
      '$resourcePath/${Uri.encodeComponent(id)}',
      data: <String, dynamic>{'run_method': action},
    );
  }

  Future<void> _postClientDocAction(
    String method,
    Map<String, dynamic> doc,
  ) async {
    try {
      await _apiClient.postRaw(method, data: <String, dynamic>{'doc': doc});
    } on DioException {
      await _apiClient.postRaw(
        method,
        data: <String, dynamic>{'doc': jsonEncode(doc)},
      );
    }
  }

  Future<void> _postDeskDocAction({
    required String action,
    required Map<String, dynamic> doc,
  }) async {
    if (action == 'cancel') {
      await _apiClient.postRaw(
        '/api/method/frappe.desk.form.save.cancel',
        data: <String, dynamic>{'docs': jsonEncode(doc)},
      );
      return;
    }

    await _apiClient.postRaw(
      '/api/method/frappe.desk.form.save.savedocs',
      data: <String, dynamic>{
        'doc': jsonEncode(doc),
        'action': 'Submit',
      },
    );
  }

  bool _shouldFallbackToClientDocAction(DioException error) {
    final int? statusCode = error.response?.statusCode;
    if (statusCode == 404 || statusCode == 405) {
      return true;
    }

    final String payload = <String>[
      error.message ?? '',
      _toText(error.response?.data),
    ].join(' ').toLowerCase();
    return payload.contains('run_method') ||
        payload.contains('unknown method') ||
        payload.contains('not permitted in resource');
  }

  bool _shouldFallbackFromDeskDocAction(DioException error) {
    final int? statusCode = error.response?.statusCode;
    if (statusCode == 404 || statusCode == 405) {
      return true;
    }

    final String payload = <String>[
      error.message ?? '',
      _toText(error.response?.data),
    ].join(' ').toLowerCase();
    return payload.contains('frappe.desk.form.save') ||
        payload.contains('not whitelisted') ||
        payload.contains('unknown method') ||
        payload.contains('module has no attribute') ||
        payload.contains('has no attribute') ||
        payload.contains('not found');
  }

  bool _isStaleDocumentError(DioException error) {
    final String payload = <String>[
      error.message ?? '',
      _toText(error.response?.data),
    ].join(' ').toLowerCase();
    return payload.contains(
      'document has been modified after you have opened it',
    );
  }

  String _toText(dynamic value) {
    if (value == null) {
      return '';
    }
    if (value is String) {
      return value;
    }
    try {
      return jsonEncode(value);
    } catch (_) {
      return value.toString();
    }
  }
}
