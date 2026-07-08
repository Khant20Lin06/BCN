class FrappeReportFilterSeed {
  const FrappeReportFilterSeed({
    required this.companyOptions,
    this.warehouseOptions = const <String>[],
    this.itemGroupOptions = const <String>[],
    this.itemCodeOptions = const <String>[],
    this.itemOptions = const <String>[],
    this.warehouseTypeOptions = const <String>[],
    this.batchNoOptions = const <String>[],
    this.customerGroupOptions = const <String>[],
    this.customerOptions = const <String>[],
    this.sellingPriceListOptions = const <String>[],
    this.buyingPriceListOptions = const <String>[],
    this.filterFieldOptions = const <String>[],
    this.filterValueOptionsByField = const <String, List<String>>{},
    this.defaultCompany,
    this.defaultWarehouse,
    this.defaultItemGroup,
    this.defaultSellingPriceList,
    this.defaultBuyingPriceList,
    this.defaultFilterField,
    this.defaultItem,
    this.defaultWarehouseType,
    this.defaultBatchNo,
    this.defaultIncludeExpiredBatches = false,
    this.defaultShowItemName = false,
    this.defaultShowItemsWithStockBalanceOnly = false,
    this.defaultDate,
    this.defaultFromDate,
    this.defaultToDate,
    this.showCompany = false,
    this.showWarehouse = false,
    this.warehouseMultiSelect = false,
    this.showItemGroup = false,
    this.showItemCode = false,
    this.showItem = false,
    this.showWarehouseType = false,
    this.showBatchNo = false,
    this.showIncludeExpiredBatches = false,
    this.showShowItemName = false,
    this.showCustomerGroup = false,
    this.showCustomer = false,
    this.showSellingPriceList = false,
    this.showBuyingPriceList = false,
    this.showShowItemsWithStockBalanceOnly = false,
    this.showOptions = false,
    this.showFieldValueSelector = false,
    this.showDate = false,
    this.showFromDate = false,
    this.showToDate = false,
  });

  final List<String> companyOptions;
  final List<String> warehouseOptions;
  final List<String> itemGroupOptions;
  final List<String> itemCodeOptions;
  final List<String> itemOptions;
  final List<String> warehouseTypeOptions;
  final List<String> batchNoOptions;
  final List<String> customerGroupOptions;
  final List<String> customerOptions;
  final List<String> sellingPriceListOptions;
  final List<String> buyingPriceListOptions;
  final List<String> filterFieldOptions;
  final Map<String, List<String>> filterValueOptionsByField;
  final String? defaultCompany;
  final String? defaultWarehouse;
  final String? defaultItemGroup;
  final String? defaultSellingPriceList;
  final String? defaultBuyingPriceList;
  final String? defaultFilterField;
  final String? defaultItem;
  final String? defaultWarehouseType;
  final String? defaultBatchNo;
  final bool defaultIncludeExpiredBatches;
  final bool defaultShowItemName;
  final bool defaultShowItemsWithStockBalanceOnly;
  final DateTime? defaultDate;
  final DateTime? defaultFromDate;
  final DateTime? defaultToDate;
  final bool showCompany;
  final bool showWarehouse;
  final bool warehouseMultiSelect;
  final bool showItemGroup;
  final bool showItemCode;
  final bool showItem;
  final bool showWarehouseType;
  final bool showBatchNo;
  final bool showIncludeExpiredBatches;
  final bool showShowItemName;
  final bool showCustomerGroup;
  final bool showCustomer;
  final bool showSellingPriceList;
  final bool showBuyingPriceList;
  final bool showShowItemsWithStockBalanceOnly;
  final bool showOptions;
  final bool showFieldValueSelector;
  final bool showDate;
  final bool showFromDate;
  final bool showToDate;
}
