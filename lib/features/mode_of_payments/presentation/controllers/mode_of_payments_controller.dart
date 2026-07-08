import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/mode_of_payment_entity.dart';
import '../state/mode_of_payments_state.dart';

const List<String> kModeOfPaymentTypes = <String>['Cash', 'Bank', 'General'];

final modeOfPaymentsApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final modeOfPaymentsControllerProvider =
    StateNotifierProvider<ModeOfPaymentsController, ModeOfPaymentsState>((
      Ref ref,
    ) {
      return ModeOfPaymentsController(
        ref.watch(modeOfPaymentsApiClientProvider),
      );
    });

final modeOfPaymentDetailProvider =
    FutureProvider.family<ModeOfPaymentEntity, String>((Ref ref, String id) {
      return ref
          .watch(modeOfPaymentsControllerProvider.notifier)
          .getModeOfPaymentDetail(id);
    });

class ModeOfPaymentsController extends StateNotifier<ModeOfPaymentsState> {
  ModeOfPaymentsController(this._apiClient)
    : super(
        const ModeOfPaymentsState.initial().copyWith(
          types: kModeOfPaymentTypes,
        ),
      );

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

  Future<void> loadModeOfPayments({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    state = state.copyWith(
      status: ModeOfPaymentsStatus.loading,
      errorMessage: null,
    );

    try {
      final Map<String, dynamic> params = <String, dynamic>{
        'fields': jsonEncode(ApiConstants.modeOfPaymentFields),
        'order_by': 'modified desc',
        'limit_page_length': 200,
      };

      final String search = state.searchQuery.trim();
      if (search.isNotEmpty) {
        params['or_filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['name', 'like', '%$search%'],
          <dynamic>['mode_of_payment', 'like', '%$search%'],
          <dynamic>['type', 'like', '%$search%'],
        ]);
      }

      final String? selectedType = state.selectedType?.trim();
      if (selectedType != null && selectedType.isNotEmpty) {
        params['filters'] = jsonEncode(<List<dynamic>>[
          <dynamic>['type', '=', selectedType],
        ]);
      }

      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.modeOfPaymentPath,
        queryParameters: params,
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<ModeOfPaymentEntity> modeOfPayments = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapModeOfPayment)
          .toList(growable: false);

      state = state.copyWith(
        status: modeOfPayments.isEmpty
            ? ModeOfPaymentsStatus.empty
            : ModeOfPaymentsStatus.success,
        modeOfPayments: modeOfPayments,
        types: _mergeTypes(modeOfPayments, selectedType),
      );
    } catch (error) {
      state = state.copyWith(
        status: ModeOfPaymentsStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadModeOfPayments(resetSearch: false));
    });
  }

  void onTypeChanged(String? value) {
    final String? normalized = (value?.trim().isEmpty ?? true)
        ? null
        : value!.trim();
    state = state.copyWith(selectedType: normalized);
    unawaited(loadModeOfPayments(resetSearch: false));
  }

  Future<ModeOfPaymentEntity> getModeOfPaymentDetail(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '${ApiConstants.modeOfPaymentPath}/${Uri.encodeComponent(id)}',
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(ApiConstants.modeOfPaymentFields),
      },
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapModeOfPayment(data);
  }

  Future<Failure?> createModeOfPayment({
    required String id,
    required String type,
    required bool enabled,
  }) async {
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'mode_of_payment': id.trim(),
        'type': type.trim(),
        'enabled': enabled ? 1 : 0,
      };
      await _apiClient.post(ApiConstants.modeOfPaymentPath, data: payload);
      await loadModeOfPayments(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateModeOfPayment({
    required String id,
    required String type,
    required bool enabled,
  }) async {
    try {
      final Map<String, dynamic> payload = <String, dynamic>{
        'type': type.trim(),
        'enabled': enabled ? 1 : 0,
      };
      await _apiClient.put(
        '${ApiConstants.modeOfPaymentPath}/${Uri.encodeComponent(id)}',
        data: payload,
      );
      await loadModeOfPayments(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteModeOfPayment(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.modeOfPaymentPath}/${Uri.encodeComponent(id)}',
      );
      await loadModeOfPayments(resetSearch: false);
      return null;
    } catch (error) {
      final Failure failure = _toFailure(error);
      if (failure is ForbiddenFailure) {
        return ForbiddenFailure(
          message:
              'You do not have permission to delete Mode of Payment "$id". Disable it instead or update server permissions.',
          code: failure.code,
        );
      }
      return failure;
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

  List<String> _mergeTypes(
    List<ModeOfPaymentEntity> modeOfPayments,
    String? selectedType,
  ) {
    final Set<String> values = <String>{...kModeOfPaymentTypes};
    for (final ModeOfPaymentEntity modeOfPayment in modeOfPayments) {
      final String type = modeOfPayment.type.trim();
      if (type.isNotEmpty) {
        values.add(type);
      }
    }
    if (selectedType != null && selectedType.isNotEmpty) {
      values.add(selectedType);
    }
    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }
}

ModeOfPaymentEntity _mapModeOfPayment(Map<String, dynamic> data) {
  return ModeOfPaymentEntity(
    id: (data['name'] as String? ?? '').trim(),
    modeOfPayment: (data['mode_of_payment'] as String? ?? '').trim(),
    type: (data['type'] as String? ?? '').trim(),
    enabled: _toBool(data['enabled']),
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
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
