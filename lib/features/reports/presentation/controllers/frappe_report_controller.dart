import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/frappe_error_message.dart';
import '../../data/datasources/frappe_report_remote_ds.dart';
import '../../domain/entities/app_report_catalog.dart';
import '../../domain/entities/frappe_report_result.dart';
import '../state/frappe_report_state.dart';

final frappeReportControllerProvider = StateNotifierProvider.autoDispose
    .family<FrappeReportController, FrappeReportState, String>((
      Ref ref,
      String slug,
    ) {
      final AppReportDefinition? definition = AppReportCatalog.bySlug(slug);
      if (definition == null) {
        throw StateError('Unknown report slug: $slug');
      }
      return FrappeReportController(
        definition: definition,
        dataSource: ref.watch(frappeReportRemoteDataSourceProvider),
      );
    });

class FrappeReportController extends StateNotifier<FrappeReportState> {
  FrappeReportController({
    required AppReportDefinition definition,
    required FrappeReportRemoteDataSource dataSource,
  }) : _definition = definition,
       _dataSource = dataSource,
       super(const FrappeReportState.initial());

  final AppReportDefinition _definition;
  final FrappeReportRemoteDataSource _dataSource;

  Future<void> loadInitial({bool forceRefresh = false}) async {
    await loadWithFilters(forceRefresh: forceRefresh);
  }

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
        _definition,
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

  Future<void> refresh() async {
    await loadWithFilters(forceRefresh: true);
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
