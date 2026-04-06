class FrappeReportColumn {
  const FrappeReportColumn({
    required this.label,
    required this.fieldname,
    this.fieldtype,
    this.options,
  });

  final String label;
  final String fieldname;
  final String? fieldtype;
  final String? options;
}

class FrappeReportSummaryItem {
  const FrappeReportSummaryItem({
    required this.label,
    required this.value,
    this.indicator,
  });

  final String label;
  final dynamic value;
  final String? indicator;
}

class FrappeReportResult {
  const FrappeReportResult({
    required this.columns,
    required this.rows,
    required this.summary,
    this.statusMessage,
  });

  final List<FrappeReportColumn> columns;
  final List<List<dynamic>> rows;
  final List<FrappeReportSummaryItem> summary;
  final String? statusMessage;

  FrappeReportResult copyWith({
    List<FrappeReportColumn>? columns,
    List<List<dynamic>>? rows,
    List<FrappeReportSummaryItem>? summary,
    String? statusMessage,
  }) {
    return FrappeReportResult(
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
      summary: summary ?? this.summary,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}
