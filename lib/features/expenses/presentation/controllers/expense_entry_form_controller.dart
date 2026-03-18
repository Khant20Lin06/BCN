import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/network/frappe_document_action_service.dart';
import '../state/expense_entry_form_state.dart';
import 'expense_api_providers.dart';

final expenseEntryFormControllerProvider =
    Provider<ExpenseEntryFormController>((Ref ref) {
      return ExpenseEntryFormController(
        apiClient: ref.watch(expenseApiClientProvider),
      );
    });

final Map<String, DateTime> _recentlySubmittedExpenseEntries =
    <String, DateTime>{};
ExpenseEntryFieldMap? _cachedExpenseEntryFieldMap;
ExpenseEntrySelectableOptions? _cachedExpenseEntrySelectableOptions;
DateTime? _cachedExpenseEntryOptionsAt;

class ExpenseEntryFormController {
  ExpenseEntryFormController({required FrappeApiClient apiClient})
    : _apiClient = apiClient,
      _documentActionService = FrappeDocumentActionService(apiClient);

  static const String doctype = 'BCN Expense Entry';
  static const String doctypePath = '/api/resource/BCN Expense Entry';
  static const String doctypeMetaPath =
      '/api/resource/DocType/BCN Expense Entry';
  static const Duration _optionsCacheTtl = Duration(minutes: 10);

  static const List<String> _amountCandidates = <String>[
    'amount',
    'expense_amount',
    'total_amount',
    'paid_amount',
  ];
  static const List<String> _currencyCandidates = <String>['currency'];
  static const List<String> _dateCandidates = <String>[
    'entry_date',
    'posting_date',
    'expense_date',
    'date',
  ];
  static const List<String> _expenseTypeCandidates = <String>[
    'expense_type',
    'bcn_expense_type',
    'type',
  ];
  static const List<String> _paymentModeCandidates = <String>[
    'mode_of_payment',
    'payment_mode',
  ];
  static const List<String> _remarkCandidates = <String>[
    'remark',
    'remarks',
    'description',
    'note',
    'notes',
  ];

  final FrappeApiClient _apiClient;
  final FrappeDocumentActionService _documentActionService;
  final DateFormat _serverDateFormat = DateFormat('yyyy-MM-dd');

  Future<ExpenseEntryFormLoadData> loadForm({
    String? expenseEntryId,
    Map<String, dynamic>? initialDocument,
    ExpenseEntryFormDefaults defaults = const ExpenseEntryFormDefaults(),
  }) async {
    final (
      ExpenseEntryFieldMap fieldMap,
      ExpenseEntrySelectableOptions options,
    ) = await _loadCachedFormOptions();

    Map<String, dynamic>? document;
    final String normalizedId = (expenseEntryId ?? '').trim();
    if (normalizedId.isNotEmpty) {
      final Map<String, dynamic>? routeDocument = initialDocumentForRoute(
        expenseEntryId: normalizedId,
        initialDocument: initialDocument,
      );
      if (routeDocument != null) {
        document = routeDocument;
        if (isSubmittedDocument(routeDocument)) {
          return ExpenseEntryFormLoadData(
            fieldMap: fieldMap,
            currencyOptions: options.currency,
            expenseTypeOptions: options.expenseTypes,
            paymentModeOptions: options.paymentModes,
            defaultCurrency: defaults.currency,
            defaultPaymentMode: defaults.paymentMode,
            document: document,
          );
        }
      }

      document = await fetchExpenseEntryForDisplay(normalizedId);
    }

    return ExpenseEntryFormLoadData(
      fieldMap: fieldMap,
      currencyOptions: options.currency,
      expenseTypeOptions: options.expenseTypes,
      paymentModeOptions: options.paymentModes,
      defaultCurrency: defaults.currency,
      defaultPaymentMode: defaults.paymentMode,
      document: document,
    );
  }

  Future<List<ExpenseEntryFieldMeta>> fetchDoctypeFieldMeta() async {
    final Map<String, dynamic> response = await _apiClient.get(doctypeMetaPath);
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final List<dynamic> rawFields =
        (data['fields'] as List<dynamic>?) ?? const <dynamic>[];
    return rawFields
        .whereType<Map<String, dynamic>>()
        .map((Map<String, dynamic> rawField) {
          return ExpenseEntryFieldMeta(
            fieldName: (rawField['fieldname'] as String? ?? '').trim(),
            fieldType: (rawField['fieldtype'] as String? ?? '').trim(),
            options: (rawField['options'] as String? ?? '').trim(),
          );
        })
        .where(
          (ExpenseEntryFieldMeta meta) => meta.fieldName.isNotEmpty,
        )
        .toList(growable: false);
  }

  ExpenseEntryFieldMap resolveFieldMap(List<ExpenseEntryFieldMeta> metas) {
    final String amountField = pickFieldName(metas, _amountCandidates);
    final String currencyField = pickFieldName(metas, _currencyCandidates);
    final String dateField = pickFieldName(metas, _dateCandidates);
    final String expenseTypeField = pickFieldName(metas, _expenseTypeCandidates);
    final String paymentModeField = pickFieldName(
      metas,
      _paymentModeCandidates,
    );
    final String? remarkField = pickOptionalFieldName(metas, _remarkCandidates);

    return ExpenseEntryFieldMap(
      amountField: amountField,
      currencyField: currencyField,
      dateField: dateField,
      expenseTypeField: expenseTypeField,
      paymentModeField: paymentModeField,
      remarkField: remarkField,
      currencyMeta: pickMeta(metas, currencyField),
      expenseTypeMeta: pickMeta(metas, expenseTypeField),
      paymentModeMeta: pickMeta(metas, paymentModeField),
    );
  }

  Future<ExpenseEntrySelectableOptions> loadSelectableOptions(
    ExpenseEntryFieldMap fieldMap,
  ) async {
    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      loadCurrencyOptions(fieldMap.currencyMeta),
      loadExpenseTypeOptions(fieldMap.expenseTypeMeta),
      loadPaymentModeOptions(fieldMap.paymentModeMeta),
    ]);
    final List<ExpenseEntrySelectableOption> currency =
        results[0] as List<ExpenseEntrySelectableOption>;
    final List<ExpenseEntrySelectableOption> expenseTypes =
        results[1] as List<ExpenseEntrySelectableOption>;
    final List<ExpenseEntrySelectableOption> paymentModes =
        results[2] as List<ExpenseEntrySelectableOption>;
    return ExpenseEntrySelectableOptions(
      currency: currency,
      expenseTypes: expenseTypes,
      paymentModes: paymentModes,
    );
  }

  Future<(ExpenseEntryFieldMap, ExpenseEntrySelectableOptions)>
  _loadCachedFormOptions() async {
    if (_hasFreshOptionsCache()) {
      return (
        _cachedExpenseEntryFieldMap ?? fallbackFieldMap(),
        _cachedExpenseEntrySelectableOptions ?? fallbackSelectableOptions(),
      );
    }

    ExpenseEntryFieldMap fieldMap = fallbackFieldMap();
    ExpenseEntrySelectableOptions options = fallbackSelectableOptions();

    try {
      final List<ExpenseEntryFieldMeta> metas = await fetchDoctypeFieldMeta();
      fieldMap = resolveFieldMap(metas);
    } catch (_) {
      fieldMap = fallbackFieldMap();
    }

    try {
      options = await loadSelectableOptions(fieldMap);
    } catch (_) {
      options = fallbackSelectableOptions();
    }

    _cachedExpenseEntryFieldMap = fieldMap;
    _cachedExpenseEntrySelectableOptions = options;
    _cachedExpenseEntryOptionsAt = DateTime.now();
    return (fieldMap, options);
  }

  bool _hasFreshOptionsCache() {
    final DateTime? cachedAt = _cachedExpenseEntryOptionsAt;
    if (cachedAt == null ||
        _cachedExpenseEntryFieldMap == null ||
        _cachedExpenseEntrySelectableOptions == null) {
      return false;
    }
    return DateTime.now().difference(cachedAt) < _optionsCacheTtl;
  }

  ExpenseEntrySelectableOptions fallbackSelectableOptions() {
    return const ExpenseEntrySelectableOptions(
      currency: <ExpenseEntrySelectableOption>[
        ExpenseEntrySelectableOption(value: 'MMK', label: 'MMK'),
      ],
      expenseTypes: <ExpenseEntrySelectableOption>[],
      paymentModes: <ExpenseEntrySelectableOption>[],
    );
  }

  Future<List<ExpenseEntrySelectableOption>> loadCurrencyOptions(
    ExpenseEntryFieldMeta? meta,
  ) async {
    if (meta != null && meta.fieldType.toLowerCase() == 'select') {
      final List<ExpenseEntrySelectableOption> selectOptions =
          parseSelectOptions(meta.options);
      if (selectOptions.isNotEmpty) {
        return selectOptions;
      }
    }

    final List<ExpenseEntrySelectableOption> options =
        await fetchKnownDoctypeOptions(
          doctype: 'Currency',
          fieldSets: const <List<String>>[
            <String>['name', 'enabled'],
            <String>['name'],
          ],
          labelFields: const <String>['name'],
          includeWhen: (Map<String, dynamic> row) {
            final dynamic enabled = row['enabled'];
            if (enabled == null) {
              return true;
            }
            return toBool(enabled);
          },
        );
    if (options.isNotEmpty) {
      return options;
    }
    return const <ExpenseEntrySelectableOption>[
      ExpenseEntrySelectableOption(value: 'MMK', label: 'MMK'),
    ];
  }

  Future<List<ExpenseEntrySelectableOption>> loadExpenseTypeOptions(
    ExpenseEntryFieldMeta? meta,
  ) async {
    if (meta != null && meta.fieldType.toLowerCase() == 'select') {
      final List<ExpenseEntrySelectableOption> selectOptions =
          parseSelectOptions(meta.options);
      if (selectOptions.isNotEmpty) {
        return selectOptions;
      }
    }

    return fetchKnownDoctypeOptions(
      doctype: 'BCN Expense Type',
      fieldSets: const <List<String>>[
        <String>['name', 'expense_type', 'disabled'],
        <String>['name', 'expense_type'],
        <String>['name'],
      ],
      labelFields: const <String>['expense_type', 'name'],
      includeWhen: (Map<String, dynamic> row) => !toBool(row['disabled']),
    );
  }

  Future<List<ExpenseEntrySelectableOption>> loadPaymentModeOptions(
    ExpenseEntryFieldMeta? meta,
  ) async {
    if (meta != null && meta.fieldType.toLowerCase() == 'select') {
      final List<ExpenseEntrySelectableOption> selectOptions =
          parseSelectOptions(meta.options);
      if (selectOptions.isNotEmpty) {
        return selectOptions;
      }
    }

    return fetchKnownDoctypeOptions(
      doctype: 'Mode of Payment',
      fieldSets: const <List<String>>[
        <String>['name', 'mode_of_payment', 'enabled'],
        <String>['name', 'mode_of_payment'],
        <String>['name'],
      ],
      labelFields: const <String>['mode_of_payment', 'name'],
      includeWhen: (Map<String, dynamic> row) {
        final dynamic enabled = row['enabled'];
        if (enabled == null) {
          return true;
        }
        return toBool(enabled);
      },
    );
  }

  List<ExpenseEntrySelectableOption> parseSelectOptions(String rawOptions) {
    return rawOptions
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .map(
          (String value) =>
              ExpenseEntrySelectableOption(value: value, label: value),
        )
        .toList(growable: false);
  }

  Future<List<ExpenseEntrySelectableOption>> fetchKnownDoctypeOptions({
    required String doctype,
    required List<List<String>> fieldSets,
    required List<String> labelFields,
    required bool Function(Map<String, dynamic> row) includeWhen,
  }) async {
    Object? lastError;

    for (final List<String> fieldSet in fieldSets) {
      try {
        final Map<String, dynamic> response = await _apiClient.get(
          '/api/resource/${Uri.encodeComponent(doctype)}',
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(fieldSet),
            'order_by': 'modified desc',
            'limit_page_length': 200,
          },
        );
        final List<dynamic> data =
            (response['data'] as List<dynamic>?) ?? const <dynamic>[];
        final List<ExpenseEntrySelectableOption> options = data
            .whereType<Map<String, dynamic>>()
            .where(includeWhen)
            .map((Map<String, dynamic> row) {
              final String value = (row['name'] as String? ?? '').trim();
              if (value.isEmpty) {
                return null;
              }
              String label = value;
              for (final String field in labelFields) {
                final String candidate = (row[field] as String? ?? '').trim();
                if (candidate.isNotEmpty) {
                  label = candidate;
                  break;
                }
              }
              return ExpenseEntrySelectableOption(value: value, label: label);
            })
            .whereType<ExpenseEntrySelectableOption>()
            .toList(growable: false);
        if (options.isNotEmpty) {
          return options;
        }
      } catch (error) {
        lastError = error;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
    return const <ExpenseEntrySelectableOption>[];
  }

  bool toBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final String normalized = value.trim().toLowerCase();
      return normalized == '1' ||
          normalized == 'true' ||
          normalized == 'yes' ||
          normalized == 'enabled';
    }
    return false;
  }

  ExpenseEntryFieldMap fallbackFieldMap() {
    return const ExpenseEntryFieldMap(
      amountField: 'amount',
      currencyField: 'currency',
      dateField: 'entry_date',
      expenseTypeField: 'expense_type',
      paymentModeField: 'mode_of_payment',
      remarkField: 'remark',
      currencyMeta: ExpenseEntryFieldMeta(
        fieldName: 'currency',
        fieldType: 'Link',
        options: 'Currency',
      ),
      expenseTypeMeta: ExpenseEntryFieldMeta(
        fieldName: 'expense_type',
        fieldType: 'Link',
        options: 'BCN Expense Type',
      ),
      paymentModeMeta: ExpenseEntryFieldMeta(
        fieldName: 'mode_of_payment',
        fieldType: 'Link',
        options: 'Mode of Payment',
      ),
    );
  }

  Future<Map<String, dynamic>> fetchExpenseEntryDocument(String id) async {
    final Map<String, dynamic> response = await _apiClient.get(
      '$doctypePath/${Uri.encodeComponent(id)}',
    );
    return (response['data'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
  }

  Future<Map<String, dynamic>?> fetchExpenseEntryStatusSnapshot(
    String id,
  ) async {
    final Map<String, dynamic> response = await _apiClient.get(
      doctypePath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'status', 'docstatus']),
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['name', '=', id],
        ]),
        'limit_page_length': 1,
      },
    );
    final List<dynamic> data =
        (response['data'] as List<dynamic>?) ?? const <dynamic>[];
    if (data.isEmpty || data.first is! Map<String, dynamic>) {
      return null;
    }
    return data.first as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchExpenseEntryForDisplay(String id) async {
    final Map<String, dynamic> document = await fetchExpenseEntryDocument(id);
    try {
      final Map<String, dynamic>? snapshot = await fetchExpenseEntryStatusSnapshot(
        id,
      );
      if (snapshot == null) {
        return applyRecentSubmittedOverride(id, document);
      }
      final Map<String, dynamic> merged = <String, dynamic>{
        ...document,
        if (snapshot['status'] != null) 'status': snapshot['status'],
        if (snapshot['docstatus'] != null) 'docstatus': snapshot['docstatus'],
      };
      return applyRecentSubmittedOverride(id, merged);
    } catch (_) {
      return applyRecentSubmittedOverride(id, document);
    }
  }

  Map<String, dynamic> applyRecentSubmittedOverride(
    String id,
    Map<String, dynamic> document,
  ) {
    if (isSubmittedDocument(document)) {
      _recentlySubmittedExpenseEntries.remove(id);
      return document;
    }

    final DateTime? submittedAt = _recentlySubmittedExpenseEntries[id];
    if (submittedAt == null) {
      return document;
    }

    final Duration age = DateTime.now().difference(submittedAt);
    if (age > const Duration(minutes: 1)) {
      _recentlySubmittedExpenseEntries.remove(id);
      return document;
    }

    return <String, dynamic>{
      ...document,
      'docstatus': 1,
      'status': 'Submitted',
    };
  }

  Map<String, dynamic>? initialDocumentForRoute({
    required String expenseEntryId,
    required Map<String, dynamic>? initialDocument,
  }) {
    if (initialDocument == null || expenseEntryId.isEmpty) {
      return null;
    }

    final String documentId = (initialDocument['name'] as String? ?? '').trim();
    if (documentId != expenseEntryId) {
      return null;
    }

    return applyRecentSubmittedOverride(expenseEntryId, initialDocument);
  }

  ExpenseEntryPersistResult extractPersistResult(
    Map<String, dynamic> response,
    Map<String, dynamic> document,
  ) {
    final String id = extractDocumentId(response) ?? '';
    if (id.isEmpty) {
      throw const ValidationFailure(message: 'Expense entry ID is missing.');
    }
    return ExpenseEntryPersistResult(id: id, document: document);
  }

  Future<ExpenseEntryPersistResult> persistDraft({
    required bool isCreate,
    required ExpenseEntryFieldMap fieldMap,
    required double amount,
    required DateTime selectedDate,
    required String currency,
    required String expenseType,
    required String paymentMode,
    required String remark,
    String? currentId,
  }) async {
    final Map<String, dynamic> payload = buildPayload(
      fieldMap: fieldMap,
      amount: amount,
      selectedDate: selectedDate,
      currency: currency,
      expenseType: expenseType,
      paymentMode: paymentMode,
      remark: remark,
    );
    String id = (currentId ?? '').trim();

    if (isCreate || id.isEmpty) {
      final Map<String, dynamic> response = await _apiClient.post(
        doctypePath,
        data: payload,
      );
      id = extractDocumentId(response) ?? '';
    } else {
      await _apiClient.put(
        '$doctypePath/${Uri.encodeComponent(id)}',
        data: payload,
      );
    }

    if (id.isEmpty) {
      throw const ValidationFailure(message: 'Expense entry ID is missing.');
    }

    final Map<String, dynamic> document = await fetchExpenseEntryForDisplay(id);
    return ExpenseEntryPersistResult(id: id, document: document);
  }

  Future<Map<String, dynamic>> submitDraft(String id) async {
    await _documentActionService.applyDocAction(
      resourcePath: doctypePath,
      id: id,
      action: 'submit',
      fetchDocument: fetchExpenseEntryDocument,
      enableDeskFallback: true,
      fetchVerificationDocument: fetchExpenseEntryForDisplay,
      isActionApplied: isSubmittedDocument,
      verificationFailureMessage:
          'Expense entry submit did not change the document to Submitted.',
    );
    return fetchExpenseEntryForDisplay(id);
  }

  Failure? validateForm({
    required double? amount,
    required String currency,
    required String expenseType,
    required String paymentMode,
  }) {
    if (amount == null || amount <= 0) {
      return const ValidationFailure(
        message: 'Enter an amount greater than zero.',
      );
    }
    if (currency.trim().isEmpty) {
      return const ValidationFailure(message: 'Select a currency.');
    }
    if (expenseType.trim().isEmpty) {
      return const ValidationFailure(message: 'Select an expense type.');
    }
    if (paymentMode.trim().isEmpty) {
      return const ValidationFailure(message: 'Select a mode of payment.');
    }
    return null;
  }

  Map<String, dynamic> buildPayload({
    required ExpenseEntryFieldMap fieldMap,
    required double amount,
    required DateTime selectedDate,
    required String currency,
    required String expenseType,
    required String paymentMode,
    required String remark,
  }) {
    final Map<String, dynamic> payload = <String, dynamic>{
      'doctype': doctype,
      fieldMap.amountField: amount,
      fieldMap.currencyField: currency.trim(),
      fieldMap.dateField: _serverDateFormat.format(selectedDate),
      fieldMap.expenseTypeField: expenseType.trim(),
      fieldMap.paymentModeField: paymentMode.trim(),
    };
    if (fieldMap.remarkField != null) {
      payload[fieldMap.remarkField!] = remark.trim();
    }
    return payload;
  }

  String? extractDocumentId(Map<String, dynamic> response) {
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final String id = (data['name'] as String? ?? '').trim();
    if (id.isNotEmpty) {
      return id;
    }
    final dynamic message = response['message'];
    if (message is Map<String, dynamic>) {
      final String messageId = (message['name'] as String? ?? '').trim();
      if (messageId.isNotEmpty) {
        return messageId;
      }
    }
    return null;
  }

  String resolveStatus(Map<String, dynamic> document) {
    switch (toInt(document['docstatus']) ?? 0) {
      case 1:
        return 'Submitted';
      case 2:
        return 'Cancelled';
    }

    final String status = (document['status'] as String? ?? '').trim();
    if (status.isNotEmpty) {
      return status;
    }
    return 'Draft';
  }

  bool isSubmittedDocument(Map<String, dynamic> document) {
    if ((toInt(document['docstatus']) ?? 0) == 1) {
      return true;
    }
    final String status = (document['status'] as String? ?? '')
        .trim()
        .toLowerCase();
    return status == 'submitted' || status == 'paid';
  }

  void rememberSubmitted(String id) {
    _recentlySubmittedExpenseEntries[id] = DateTime.now();
  }

  void clearRememberedSubmitted(String id) {
    _recentlySubmittedExpenseEntries.remove(id);
  }

  String pickFieldName(
    List<ExpenseEntryFieldMeta> metas,
    List<String> candidates,
  ) {
    final String? field = pickOptionalFieldName(metas, candidates);
    if (field != null) {
      return field;
    }
    throw ValidationFailure(
      message:
          'Required $doctype field is missing: ${candidates.join(', ')}.',
    );
  }

  String? pickOptionalFieldName(
    List<ExpenseEntryFieldMeta> metas,
    List<String> candidates,
  ) {
    for (final String candidate in candidates) {
      final String normalizedCandidate = candidate.trim().toLowerCase();
      for (final ExpenseEntryFieldMeta meta in metas) {
        if (meta.fieldName.trim().toLowerCase() == normalizedCandidate) {
          return meta.fieldName;
        }
      }
    }
    return null;
  }

  ExpenseEntryFieldMeta? pickMeta(
    List<ExpenseEntryFieldMeta> metas,
    String fieldName,
  ) {
    for (final ExpenseEntryFieldMeta meta in metas) {
      if (meta.fieldName == fieldName) {
        return meta;
      }
    }
    return null;
  }

  DateTime? parseDate(dynamic value) {
    if (value is DateTime) {
      return value;
    }
    final String text = (value?.toString() ?? '').trim();
    if (text.isEmpty) {
      return null;
    }
    return DateTime.tryParse(text);
  }

  int? toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse((value?.toString() ?? '').trim());
  }

  double? toDouble(dynamic value) {
    if (value is double) {
      return value;
    }
    if (value is num) {
      return value.toDouble();
    }
    final String text = (value?.toString() ?? '').trim().replaceAll(',', '');
    if (text.isEmpty) {
      return null;
    }
    return double.tryParse(text);
  }

  String formatEditableAmount(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  String? firstValueOrNull(List<ExpenseEntrySelectableOption> options) {
    if (options.isEmpty) {
      return null;
    }
    return options.first.value;
  }

  String? extractServerMessage(Object error) {
    if (error is Failure) {
      final String message = error.message.trim();
      return message.isEmpty ? null : message;
    }
    if (error is DioException) {
      final dynamic data = error.response?.data;
      final List<String?> candidates = <String?>[
        if (data is Map<String, dynamic>) data['exception'] as String?,
        if (data is Map<String, dynamic>) data['message'] as String?,
        error.message,
      ];
      for (final String? candidate in candidates) {
        final String message = (candidate ?? '').trim();
        if (message.isNotEmpty &&
            !message.toLowerCase().contains('status code of')) {
          return message;
        }
      }
    }
    final String fallback = mapExceptionToFailure(error).message.trim();
    return fallback.isEmpty ? null : fallback;
  }

  String toText(dynamic value) {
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
