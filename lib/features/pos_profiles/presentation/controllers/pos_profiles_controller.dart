import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/pos_profile_entity.dart';
import '../state/pos_profiles_state.dart';

final posProfilesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final posProfilesControllerProvider =
    StateNotifierProvider<PosProfilesController, PosProfilesState>((Ref ref) {
      return PosProfilesController(ref.watch(posProfilesApiClientProvider));
    });

final posProfileDetailProvider =
    FutureProvider.family<PosProfileEntity, String>((Ref ref, String id) async {
      return ref
          .watch(posProfilesControllerProvider.notifier)
          .getPosProfileDetail(id);
    });

class PosProfilesController extends StateNotifier<PosProfilesState> {
  PosProfilesController(this._apiClient)
    : super(const PosProfilesState.initial());

  static const String _defaultStockUomField = 'default_stock_uom';
  static final List<String> _posProfileFieldsWithoutDefaultStockUom =
      List<String>.unmodifiable(
        ApiConstants.posProfileFields.where(
          (String field) => field != _defaultStockUomField,
        ),
      );
  static final List<String> _posProfileDetailFieldsWithoutDefaultStockUom =
      List<String>.unmodifiable(
        ApiConstants.posProfileDetailFields.where(
          (String field) => field != _defaultStockUomField,
        ),
      );

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;
  String? _defaultUsernameFilter;
  bool? _supportsDefaultStockUomField;

  bool get supportsDefaultStockUomField => _supportsDefaultStockUomField != false;

  Future<void> loadPosProfiles({
    bool refreshFilters = false,
    String? username,
  }) async {
    if (username != null) {
      final String normalized = username.trim();
      _defaultUsernameFilter = normalized.isEmpty ? null : normalized;
    }

    state = state.copyWith(
      status: PosProfilesStatus.loading,
      errorMessage: null,
    );

    try {
      List<String> companies = state.companies;
      List<String> warehouses = state.warehouses;

      if (companies.isEmpty || refreshFilters) {
        try {
          companies = await fetchCompanies();
        } catch (_) {
          companies = state.companies;
        }
      }

      if (warehouses.isEmpty || refreshFilters) {
        try {
          warehouses = await fetchWarehouses();
        } catch (_) {
          warehouses = state.warehouses;
        }
      }

      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.posProfileFields),
        'order_by': 'modified desc',
        'limit_page_length': 200,
      };

      final String search = state.searchQuery.trim();
      if (search.isNotEmpty) {
        params['or_filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['name', 'like', '%$search%'],
          <dynamic>['company', 'like', '%$search%'],
          <dynamic>['warehouse', 'like', '%$search%'],
          <dynamic>['currency', 'like', '%$search%'],
          <dynamic>['selling_price_list', 'like', '%$search%'],
          <dynamic>['customer', 'like', '%$search%'],
        ]);
      }

      final List<List<dynamic>> filters = <List<dynamic>>[];
      final String? selectedStatus = state.selectedStatus;
      if (selectedStatus == 'Enabled') {
        filters.add(<dynamic>['disabled', '=', 0]);
      } else if (selectedStatus == 'Disabled') {
        filters.add(<dynamic>['disabled', '=', 1]);
      }

      final String? selectedCompany = state.selectedCompany?.trim();
      if (selectedCompany != null && selectedCompany.isNotEmpty) {
        filters.add(<dynamic>['company', '=', selectedCompany]);
      }

      final String? selectedWarehouse = state.selectedWarehouse?.trim();
      if (selectedWarehouse != null && selectedWarehouse.isNotEmpty) {
        filters.add(<dynamic>['warehouse', '=', selectedWarehouse]);
      }

      if (filters.isNotEmpty) {
        params['filters'] = jsonEncode(filters);
      }

      final Map<String, dynamic> json = await _getPosProfileCollection(params);

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      List<PosProfileEntity> posProfiles = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapPosProfile)
          .toList(growable: false);

      if (_defaultUsernameFilter?.isNotEmpty ?? false) {
        posProfiles = await _loadProfilesForDefaultUser(
          posProfiles,
          _defaultUsernameFilter!,
        );
      }

      companies = _mergeOptions(
        baseValues: companies,
        rowValues: posProfiles.map((PosProfileEntity row) => row.company),
        selectedValue: selectedCompany,
      );
      warehouses = _mergeOptions(
        baseValues: warehouses,
        rowValues: posProfiles.map((PosProfileEntity row) => row.warehouse),
        selectedValue: selectedWarehouse,
      );

      state = state.copyWith(
        status: posProfiles.isEmpty
            ? PosProfilesStatus.empty
            : PosProfilesStatus.success,
        posProfiles: posProfiles,
        companies: companies,
        warehouses: warehouses,
      );
    } catch (error) {
      state = state.copyWith(
        status: PosProfilesStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  Future<List<PosProfileEntity>> _loadProfilesForDefaultUser(
    List<PosProfileEntity> rawProfiles,
    String username,
  ) async {
    final List<PosProfileEntity> matchingRawProfiles = rawProfiles
        .where((PosProfileEntity profile) => profile.hasDefaultUser(username))
        .toList(growable: false);

    if (matchingRawProfiles.isNotEmpty) {
      return matchingRawProfiles;
    }

    final List<PosProfileEntity> detailedProfiles = await Future.wait(
      rawProfiles.map((PosProfileEntity profile) => getPosProfileDetail(profile.id)),
    );

    return detailedProfiles
        .where((PosProfileEntity profile) => profile.hasDefaultUser(username))
        .toList(growable: false);
  }

  Future<PosProfileEntity?> getDefaultPosProfileForUser(String username) async {
    final String normalizedUsername = username.trim();
    if (normalizedUsername.isEmpty) {
      return null;
    }

    const int pageSize = 200;
    int offset = 0;
    final List<PosProfileEntity> rawProfiles = <PosProfileEntity>[];

    while (true) {
      final Map<String, dynamic> json = await _getPosProfileCollection(
        <String, dynamic>{
          'order_by': 'modified desc',
          'limit_start': offset,
          'limit_page_length': pageSize,
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<PosProfileEntity> rows = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapPosProfile)
          .toList(growable: false);
      rawProfiles.addAll(rows);

      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final PosProfileEntity? matchedRaw = rawProfiles.cast<PosProfileEntity?>()
        .firstWhere(
          (PosProfileEntity? profile) =>
              profile?.hasDefaultUser(normalizedUsername) ?? false,
          orElse: () => null,
        );
    if (matchedRaw != null) {
      return getPosProfileDetail(matchedRaw.id);
    }

    for (final PosProfileEntity profile in rawProfiles) {
      final PosProfileEntity detailed = await getPosProfileDetail(profile.id);
      if (detailed.hasDefaultUser(normalizedUsername)) {
        return detailed;
      }
    }

    return null;
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadPosProfiles());
    });
  }

  void onStatusChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedStatus: normalized);
    unawaited(loadPosProfiles());
  }

  void onCompanyChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedCompany: normalized);
    unawaited(loadPosProfiles());
  }

  void onWarehouseChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedWarehouse: normalized);
    unawaited(loadPosProfiles());
  }

  Future<PosProfileEntity> getPosProfileDetail(String id) async {
    final Map<String, dynamic> json = await _getPosProfileDetailJson(id);
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapPosProfile(data);
  }

  Future<List<String>> fetchCompanies() async {
    return _fetchAllNameOptions(ApiConstants.companyPath);
  }

  Future<List<String>> fetchWarehouses() async {
    return _fetchAllNameOptions(ApiConstants.warehousePath);
  }

  Future<List<String>> fetchUoms() async {
    return _fetchAllNameOptions(ApiConstants.uomPath);
  }

  Future<List<String>> fetchPriceLists() async {
    return _fetchAllNameOptions(ApiConstants.priceListPath);
  }

  Future<List<String>> fetchCurrencies() async {
    try {
      return _fetchAllNameOptions(
        ApiConstants.currencyPath,
        filters: const <List<dynamic>>[
          <dynamic>['Currency', 'enabled', '=', 1],
        ],
      );
    } catch (_) {
      return _fetchAllNameOptions(ApiConstants.currencyPath);
    }
  }

  Future<List<String>> fetchCustomers() async {
    return _fetchAllNameOptions(ApiConstants.customerPath);
  }

  Future<List<String>> fetchModeOfPayments() async {
    return _fetchAllNameOptions(ApiConstants.modeOfPaymentPath);
  }

  Future<List<String>> fetchAccounts() async {
    return _fetchAllNameOptions(
      ApiConstants.accountPath,
      filters: <List<dynamic>>[
        <dynamic>['is_group', '=', 0],
      ],
    );
  }

  Future<List<String>> fetchCostCenters() async {
    return _fetchAllNameOptions(
      ApiConstants.costCenterPath,
      filters: <List<dynamic>>[
        <dynamic>['is_group', '=', 0],
      ],
    );
  }

  Future<Failure?> createPosProfile({
    required String id,
    required String company,
    required String warehouse,
    required String defaultStockUom,
    required String priceList,
    required String currency,
    required String customer,
    required String modeOfPayment,
    required String writeOffAccount,
    required String writeOffCostCenter,
    required bool disabled,
  }) async {
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'name': id.trim(),
        'company': company.trim(),
        'warehouse': warehouse.trim(),
        if (defaultStockUom.trim().isNotEmpty)
          'default_stock_uom': defaultStockUom.trim(),
        'selling_price_list': priceList.trim(),
        'currency': currency.trim(),
        if (customer.trim().isNotEmpty) 'customer': customer.trim(),
        'write_off_account': writeOffAccount.trim(),
        'write_off_cost_center': writeOffCostCenter.trim(),
        'write_off_limit': 1,
        'payments': _buildPaymentRows(modeOfPayment),
        'disabled': disabled ? 1 : 0,
      };
      await _createOrUpdatePosProfile(
        data: payload,
        isEdit: false,
        id: id.trim(),
      );
      await loadPosProfiles(refreshFilters: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updatePosProfile({
    required String id,
    required String company,
    required String warehouse,
    required String defaultStockUom,
    required String priceList,
    required String currency,
    required String customer,
    required String modeOfPayment,
    required String writeOffAccount,
    required String writeOffCostCenter,
    required bool disabled,
  }) async {
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'company': company.trim(),
        'warehouse': warehouse.trim(),
        'default_stock_uom': defaultStockUom.trim(),
        'selling_price_list': priceList.trim(),
        'currency': currency.trim(),
        'customer': customer.trim(),
        'write_off_account': writeOffAccount.trim(),
        'write_off_cost_center': writeOffCostCenter.trim(),
        'write_off_limit': 1,
        'payments': _buildPaymentRows(modeOfPayment),
        'disabled': disabled ? 1 : 0,
      };
      await _createOrUpdatePosProfile(
        data: payload,
        isEdit: true,
        id: id.trim(),
      );
      await loadPosProfiles(refreshFilters: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deletePosProfile(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.posProfilePath}/${Uri.encodeComponent(id)}',
      );
      await loadPosProfiles(refreshFilters: true);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Failure _toFailure(Object error) {
    return toUserVisibleFailure(error);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<List<String>> _fetchAllNameOptions(
    String endpoint, {
    List<List<dynamic>>? filters,
  }) async {
    const int pageSize = 200;
    int offset = 0;
    final Set<String> values = <String>{};

    while (true) {
      final Map<String, dynamic> json = await _apiClient.get(
        endpoint,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name']),
          'order_by': 'name asc',
          'limit_start': offset,
          'limit_page_length': pageSize,
          if (filters != null && filters.isNotEmpty)
            'filters': jsonEncode(filters),
        },
      );

      final List<String> batch = _extractNameList(json);
      values.addAll(batch);
      if (batch.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }

  List<String> _mergeOptions({
    required List<String> baseValues,
    required Iterable<String> rowValues,
    required String? selectedValue,
  }) {
    final Set<String> values = <String>{...baseValues};
    for (final String value in rowValues) {
      final String normalized = value.trim();
      if (normalized.isNotEmpty) {
        values.add(normalized);
      }
    }
    if (selectedValue != null && selectedValue.isNotEmpty) {
      values.add(selectedValue);
    }
    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }

  Future<Map<String, dynamic>> _getPosProfileCollection(
    Map<String, dynamic> queryParameters,
  ) async {
    final bool includeOptionalField = supportsDefaultStockUomField;
    try {
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.posProfilePath,
        queryParameters: <String, dynamic>{
          ...queryParameters,
          'fields': jsonEncode(
            includeOptionalField
                ? ApiConstants.posProfileFields
                : _posProfileFieldsWithoutDefaultStockUom,
          ),
        },
      );
      if (includeOptionalField) {
        _supportsDefaultStockUomField = true;
      }
      return json;
    } catch (error) {
      if (!includeOptionalField || !_shouldRetryWithoutDefaultStockUom(error)) {
        rethrow;
      }
      _supportsDefaultStockUomField = false;
      return _apiClient.get(
        ApiConstants.posProfilePath,
        queryParameters: <String, dynamic>{
          ...queryParameters,
          'fields': jsonEncode(_posProfileFieldsWithoutDefaultStockUom),
        },
      );
    }
  }

  Future<Map<String, dynamic>> _getPosProfileDetailJson(String id) async {
    final String path =
        '${ApiConstants.posProfilePath}/${Uri.encodeComponent(id)}';
    final bool includeOptionalField = supportsDefaultStockUomField;

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        path,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(
            includeOptionalField
                ? ApiConstants.posProfileDetailFields
                : _posProfileDetailFieldsWithoutDefaultStockUom,
          ),
        },
      );
      if (includeOptionalField) {
        _supportsDefaultStockUomField = true;
      }
      return json;
    } catch (error) {
      if (!includeOptionalField || !_shouldRetryWithoutDefaultStockUom(error)) {
        rethrow;
      }
      _supportsDefaultStockUomField = false;
      return _apiClient.get(
        path,
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(_posProfileDetailFieldsWithoutDefaultStockUom),
        },
      );
    }
  }

  Future<void> _createOrUpdatePosProfile({
    required Map<String, dynamic> data,
    required bool isEdit,
    required String id,
  }) async {
    final bool includeOptionalField =
        supportsDefaultStockUomField && data.containsKey(_defaultStockUomField);
    final Map<String, dynamic> payload = includeOptionalField
        ? data
        : _stripDefaultStockUom(data);

    try {
      if (isEdit) {
        await _apiClient.put(
          '${ApiConstants.posProfilePath}/${Uri.encodeComponent(id)}',
          data: payload,
        );
      } else {
        await _apiClient.post(ApiConstants.posProfilePath, data: payload);
      }
      if (includeOptionalField) {
        _supportsDefaultStockUomField = true;
      }
    } catch (error) {
      if (!includeOptionalField || !_shouldRetryWithoutDefaultStockUom(error)) {
        rethrow;
      }

      _supportsDefaultStockUomField = false;
      final Map<String, dynamic> fallbackPayload = _stripDefaultStockUom(data);
      if (isEdit) {
        await _apiClient.put(
          '${ApiConstants.posProfilePath}/${Uri.encodeComponent(id)}',
          data: fallbackPayload,
        );
      } else {
        await _apiClient.post(
          ApiConstants.posProfilePath,
          data: fallbackPayload,
        );
      }
    }
  }

  Map<String, dynamic> _stripDefaultStockUom(Map<String, dynamic> data) {
    final Map<String, dynamic> payload = <String, dynamic>{...data};
    payload.remove(_defaultStockUomField);
    return payload;
  }

  bool _shouldRetryWithoutDefaultStockUom(Object error) {
    final String message =
        (extractUsefulServerMessage(error) ?? error.toString()).toLowerCase();
    if (message.contains(_defaultStockUomField) ||
        message.contains('default stock uom') ||
        message.contains('unknown column') ||
        message.contains('no such column') ||
        message.contains('field not permitted') ||
        message.contains('invalid field')) {
      return true;
    }

    if (error is ValidationFailure) {
      return true;
    }
    if (error is ValidationException) {
      return true;
    }
    if (error is AppException && error.statusCode == 417) {
      return true;
    }
    return false;
  }
}

List<String> _extractNameList(Map<String, dynamic> json) {
  final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
  final List<String> values = raw
      .whereType<Map<String, dynamic>>()
      .map((Map<String, dynamic> row) => (row['name'] as String? ?? '').trim())
      .where((String value) => value.isNotEmpty)
      .toSet()
      .toList(growable: false);
  values.sort(
    (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
  );
  return values;
}

PosProfileEntity _mapPosProfile(Map<String, dynamic> data) {
  final List<String> paymentMethods = _extractPaymentMethods(data['payments']);
  return PosProfileEntity(
    id: (data['name'] as String? ?? '').trim(),
    company: (data['company'] as String? ?? '').trim(),
    warehouse: (data['warehouse'] as String? ?? '').trim(),
    defaultStockUom: (data['default_stock_uom'] as String? ?? '').trim(),
    priceList: (data['selling_price_list'] as String? ?? '').trim(),
    currency: (data['currency'] as String? ?? '').trim(),
    customer: (data['customer'] as String? ?? '').trim(),
    defaultUsers: _extractDefaultUsers(data['applicable_for_users']),
    modeOfPayment: paymentMethods.isEmpty ? '' : paymentMethods.first,
    writeOffAccount: (data['write_off_account'] as String? ?? '').trim(),
    writeOffCostCenter: (data['write_off_cost_center'] as String? ?? '').trim(),
    writeOffLimit: _toDouble(data['write_off_limit']),
    disabled: _toBool(data['disabled']),
    itemGroups: _extractItemGroups(data['item_groups']),
    allowedPaymentMethods: _extractAllPaymentMethods(data['payments']),
    paymentAccountMap: _extractPaymentAccountMap(data['payments']),
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
}

List<String> _extractAllPaymentMethods(dynamic value) {
  final List<Map<String, dynamic>> rows = _normalizeChildTableRows(value);
  final List<String> result = <String>[];
  for (final Map<String, dynamic> row in rows) {
    final String method = (row['mode_of_payment'] as String? ?? '').trim();
    if (method.isNotEmpty) {
      result.add(method);
    }
  }
  return List<String>.unmodifiable(result);
}

Map<String, String> _extractPaymentAccountMap(dynamic value) {
  final List<Map<String, dynamic>> rows = _normalizeChildTableRows(value);
  final Map<String, String> result = <String, String>{};
  for (final Map<String, dynamic> row in rows) {
    final String method = (row['mode_of_payment'] as String? ?? '').trim();
    // Frappe POS Profile payments child table uses 'account' field name
    final String account = ((row['account'] as String?)?.trim().isNotEmpty == true
            ? row['account'] as String
            : (row['default_account'] as String? ?? ''))
        .trim();
    if (method.isNotEmpty && account.isNotEmpty) {
      result[method.toLowerCase()] = account;
    }
  }
  return Map<String, String>.unmodifiable(result);
}

List<String> _extractItemGroups(dynamic raw) {
  if (raw is! List) {
    return const <String>[];
  }
  final List<String> result = <String>[];
  for (final dynamic row in raw) {
    if (row is Map) {
      final String name = (row['item_group'] as String? ?? '').trim();
      if (name.isNotEmpty) {
        result.add(name);
      }
    }
  }
  return List<String>.unmodifiable(result);
}

List<Map<String, dynamic>> _buildPaymentRows(String modeOfPayment) {
  final String normalized = modeOfPayment.trim();
  if (normalized.isEmpty) {
    return const <Map<String, dynamic>>[];
  }
  return <Map<String, dynamic>>[
    <String, dynamic>{'mode_of_payment': normalized, 'default': 1},
  ];
}

List<String> _extractPaymentMethods(dynamic value) {
  final List<Map<String, dynamic>> rows = _normalizeChildTableRows(value);
  if (rows.isEmpty) {
    return const <String>[];
  }

  final List<String> defaultMethods = <String>[];
  final List<String> methods = <String>[];
  for (final Map<String, dynamic> row in rows) {
    final String method = (row['mode_of_payment'] as String? ?? '').trim();
    if (method.isEmpty) {
      continue;
    }
    methods.add(method);
    if (_toBool(row['default']) || _toBool(row['is_default'])) {
      defaultMethods.add(method);
    }
  }

  final List<String> resolved = defaultMethods.isNotEmpty
      ? defaultMethods
      : methods;
  return resolved.toSet().toList(growable: false);
}

List<String> _extractDefaultUsers(dynamic value) {
  final List<Map<String, dynamic>> rows = _normalizeChildTableRows(value);
  if (rows.isEmpty) {
    return const <String>[];
  }

  final List<String> users = <String>[];
  for (final Map<String, dynamic> row in rows) {
    if (_toBool(row['default']) || _toBool(row['is_default'])) {
      final String user = (row['user'] as String? ?? '').trim();
      if (user.isNotEmpty) {
        users.add(user);
      }
    }
  }

  return users.toSet().toList(growable: false);
}

List<Map<String, dynamic>> _normalizeChildTableRows(dynamic value) {
  if (value is List<dynamic>) {
    return value.whereType<Map<String, dynamic>>().toList(growable: false);
  }

  if (value is String) {
    final String normalized = value.trim();
    if (normalized.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    try {
      final dynamic decoded = jsonDecode(normalized);
      if (decoded is List<dynamic>) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);
      }
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  return const <Map<String, dynamic>>[];
}

bool _toBool(dynamic value) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    final String normalized = value.trim().toLowerCase();
    return normalized == '1' || normalized == 'true' || normalized == 'yes';
  }
  return false;
}

DateTime? _toDate(dynamic value) {
  if (value is DateTime) {
    return value;
  }
  if (value is! String) {
    return null;
  }
  final String normalized = value.trim();
  if (normalized.isEmpty) {
    return null;
  }
  return DateTime.tryParse(normalized) ??
      DateTime.tryParse(normalized.replaceFirst(' ', 'T'));
}

double _toDouble(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value.trim()) ?? 0;
  }
  return 0;
}
