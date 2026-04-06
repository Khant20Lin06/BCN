import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/frappe_error_message.dart';
import '../../data/datasources/available_batch_report_remote_ds.dart';
import '../../domain/entities/frappe_report_result.dart';
import '../state/frappe_report_state.dart';

final availableBatchReportControllerProvider = StateNotifierProvider.autoDispose<
    AvailableBatchReportController,
    FrappeReportState>((Ref ref) {
  return AvailableBatchReportController(
    dataSource: ref.watch(availableBatchReportRemoteDataSourceProvider),
  );
});

class AvailableBatchReportController extends StateNotifier<FrappeReportState> {
  AvailableBatchReportController({
    required AvailableBatchReportRemoteDataSource dataSource,
  }) : _dataSource = dataSource,
       super(const FrappeReportState.initial());

  final AvailableBatchReportRemoteDataSource _dataSource;

  Future<void> loadWithFilters({
    bool forceRefresh = false,
    Map<String, dynamic>? filters,
  }) async {
    if (state.status == FrappeReportStatus.loading && !forceRefresh) {
      return;
    }

    final FrappeReportResult? currentResult = state.result;
    state = state.copyWith(
      status: FrappeReportStatus.loading,
      errorMessage: null,
    );

    try {
      final FrappeReportResult result = await _dataSource.fetchReport(
        forceRefresh: forceRefresh,
        overrideFilters: filters,
      );
      state = state.copyWith(
        status: result.rows.isEmpty
            ? FrappeReportStatus.empty
            : FrappeReportStatus.success,
        result: result,
        errorMessage: null,
      );
    } catch (error) {
      state = state.copyWith(
        status: currentResult == null
            ? FrappeReportStatus.error
            : FrappeReportStatus.success,
        errorMessage: _toFriendlyReportError(
          error,
          fallback:
              'Unable to load the report from the server. Please try again.',
        ),
      );
    }
  }

  Future<void> refresh(Map<String, dynamic>? filters) async {
    await loadWithFilters(
      forceRefresh: true,
      filters: filters,
    );
  }

  String _toFriendlyReportError(
    Object error, {
    required String fallback,
  }) {
    final String message = toUserVisibleFailure(error).message.trim();
    if (message.isEmpty || isGenericServerMessage(message)) {
      return fallback;
    }
    return message;
  }
}
