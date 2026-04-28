class FrappeReportFilterSeed {
  const FrappeReportFilterSeed({
    required this.companyOptions,
    this.warehouseOptions = const <String>[],
    this.itemGroupOptions = const <String>[],
    this.defaultCompany,
    this.defaultWarehouse,
    this.defaultItemGroup,
    this.defaultDate,
    this.defaultFromDate,
    this.defaultToDate,
    this.showCompany = false,
    this.showWarehouse = false,
    this.showItemGroup = false,
    this.showDate = false,
    this.showFromDate = false,
    this.showToDate = false,
  });

  final List<String> companyOptions;
  final List<String> warehouseOptions;
  final List<String> itemGroupOptions;
  final String? defaultCompany;
  final String? defaultWarehouse;
  final String? defaultItemGroup;
  final DateTime? defaultDate;
  final DateTime? defaultFromDate;
  final DateTime? defaultToDate;
  final bool showCompany;
  final bool showWarehouse;
  final bool showItemGroup;
  final bool showDate;
  final bool showFromDate;
  final bool showToDate;
}
