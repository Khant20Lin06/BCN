import '../../domain/entities/frappe_report_result.dart';

enum FrappeReportStatus { idle, loading, success, empty, error }

class FrappeReportState {
  const FrappeReportState({
    required this.status,
    this.result,
    this.errorMessage,
  });

  const FrappeReportState.initial()
    : this(status: FrappeReportStatus.idle);

  final FrappeReportStatus status;
  final FrappeReportResult? result;
  final String? errorMessage;

  FrappeReportState copyWith({
    FrappeReportStatus? status,
    FrappeReportResult? result,
    bool clearResult = false,
    String? errorMessage,
  }) {
    return FrappeReportState(
      status: status ?? this.status,
      result: clearResult ? null : (result ?? this.result),
      errorMessage: errorMessage,
    );
  }
}
