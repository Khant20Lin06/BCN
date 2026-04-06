class FrappeReportFilterSeed {
  const FrappeReportFilterSeed({
    required this.companyOptions,
    this.defaultCompany,
    this.defaultDate,
    this.defaultFromDate,
    this.defaultToDate,
    this.showCompany = false,
    this.showDate = false,
    this.showFromDate = false,
    this.showToDate = false,
  });

  final List<String> companyOptions;
  final String? defaultCompany;
  final DateTime? defaultDate;
  final DateTime? defaultFromDate;
  final DateTime? defaultToDate;
  final bool showCompany;
  final bool showDate;
  final bool showFromDate;
  final bool showToDate;
}
