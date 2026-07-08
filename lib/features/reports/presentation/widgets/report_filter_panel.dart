import 'package:flutter/material.dart';

import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';

class ReportFilterPanel extends StatelessWidget {
  const ReportFilterPanel({
    super.key,
    required this.showCompany,
    required this.showWarehouse,
    this.warehouseMultiSelect = false,
    required this.showItemGroup,
    this.showItemCode = false,
    this.showItem = false,
    this.showWarehouseType = false,
    this.showBatchNo = false,
    this.showIncludeExpiredBatches = false,
    this.includeExpiredBatches = false,
    this.showShowItemName = false,
    this.showItemNameValue = false,
    this.showCustomerGroup = false,
    this.showCustomer = false,
    this.showSellingPriceList = false,
    this.showBuyingPriceList = false,
    this.showShowItemsWithStockBalanceOnly = false,
    this.showItemsWithStockBalanceOnly = false,
    this.showOptions = false,
    this.showFieldValueSelector = false,
    required this.showDate,
    required this.showFromDate,
    required this.showToDate,
    required this.companyController,
    required this.companyOptions,
    required this.warehouseController,
    required this.warehouseOptions,
    this.selectedWarehouses = const <String>[],
    this.itemGroupOptions = const <String>[],
    this.selectedItemGroups = const <String>[],
    this.itemCodeOptions = const <String>[],
    this.selectedItemCodes = const <String>[],
    this.itemOptions = const <String>[],
    this.itemController,
    this.warehouseTypeOptions = const <String>[],
    this.warehouseTypeController,
    this.batchNoOptions = const <String>[],
    this.batchNoController,
    this.customerGroupOptions = const <String>[],
    this.selectedCustomerGroups = const <String>[],
    this.customerOptions = const <String>[],
    this.selectedCustomers = const <String>[],
    this.sellingPriceListOptions = const <String>[],
    this.buyingPriceListOptions = const <String>[],
    this.sellingPriceListController,
    this.buyingPriceListController,
    this.filterFieldOptions = const <String>[],
    this.filterValueOptionsByField = const <String, List<String>>{},
    this.filterFieldController,
    this.filterValueController,
    this.optionsController,
    this.dateController,
    this.fromDateController,
    this.toDateController,
    required this.onCompanySelected,
    required this.onWarehouseSelected,
    this.onWarehousesChanged,
    this.onItemGroupChanged,
    this.onItemCodeChanged,
    this.onItemSelected,
    this.onWarehouseTypeSelected,
    this.onBatchNoSelected,
    this.onIncludeExpiredBatchesChanged,
    this.onShowItemNameChanged,
    this.onCustomerGroupChanged,
    this.onCustomerChanged,
    this.onSellingPriceListSelected,
    this.onBuyingPriceListSelected,
    this.onShowItemsWithStockBalanceOnlyChanged,
    this.onFilterFieldChanged,
    this.onFilterValueChanged,
    this.onOptionsSelected,
    this.onDateTap,
    this.onFromDateTap,
    this.onToDateTap,
  });

  final bool showCompany;
  final bool showWarehouse;
  final bool warehouseMultiSelect;
  final bool showItemGroup;
  final bool showItemCode;
  final bool showItem;
  final bool showWarehouseType;
  final bool showBatchNo;
  final bool showIncludeExpiredBatches;
  final bool includeExpiredBatches;
  final bool showShowItemName;
  final bool showItemNameValue;
  final bool showCustomerGroup;
  final bool showCustomer;
  final bool showSellingPriceList;
  final bool showBuyingPriceList;
  final bool showShowItemsWithStockBalanceOnly;
  final bool showItemsWithStockBalanceOnly;
  final bool showOptions;
  final bool showFieldValueSelector;
  final bool showDate;
  final bool showFromDate;
  final bool showToDate;
  final TextEditingController companyController;
  final List<String> companyOptions;
  final TextEditingController warehouseController;
  final List<String> warehouseOptions;
  final List<String> selectedWarehouses;
  final List<String> itemGroupOptions;
  final List<String> selectedItemGroups;
  final List<String> itemCodeOptions;
  final List<String> selectedItemCodes;
  final List<String> itemOptions;
  final TextEditingController? itemController;
  final List<String> warehouseTypeOptions;
  final TextEditingController? warehouseTypeController;
  final List<String> batchNoOptions;
  final TextEditingController? batchNoController;
  final List<String> customerGroupOptions;
  final List<String> selectedCustomerGroups;
  final List<String> customerOptions;
  final List<String> selectedCustomers;
  final List<String> sellingPriceListOptions;
  final List<String> buyingPriceListOptions;
  final TextEditingController? sellingPriceListController;
  final TextEditingController? buyingPriceListController;
  final List<String> filterFieldOptions;
  final Map<String, List<String>> filterValueOptionsByField;
  final TextEditingController? filterFieldController;
  final TextEditingController? filterValueController;
  final TextEditingController? optionsController;
  final TextEditingController? dateController;
  final TextEditingController? fromDateController;
  final TextEditingController? toDateController;
  final ValueChanged<String> onCompanySelected;
  final ValueChanged<String> onWarehouseSelected;
  final ValueChanged<List<String>>? onWarehousesChanged;
  final ValueChanged<List<String>>? onItemGroupChanged;
  final ValueChanged<List<String>>? onItemCodeChanged;
  final ValueChanged<String?>? onItemSelected;
  final ValueChanged<String?>? onWarehouseTypeSelected;
  final ValueChanged<String?>? onBatchNoSelected;
  final ValueChanged<bool>? onIncludeExpiredBatchesChanged;
  final ValueChanged<bool>? onShowItemNameChanged;
  final ValueChanged<List<String>>? onCustomerGroupChanged;
  final ValueChanged<List<String>>? onCustomerChanged;
  final ValueChanged<String?>? onSellingPriceListSelected;
  final ValueChanged<String?>? onBuyingPriceListSelected;
  final ValueChanged<bool>? onShowItemsWithStockBalanceOnlyChanged;
  final ValueChanged<String?>? onFilterFieldChanged;
  final ValueChanged<String?>? onFilterValueChanged;
  final ValueChanged<String>? onOptionsSelected;
  final VoidCallback? onDateTap;
  final VoidCallback? onFromDateTap;
  final VoidCallback? onToDateTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    // Build ordered list of individual filter widgets.
    // From/To Date is a special paired row — excluded from this list and
    // appended at the end as its own row.
    final List<Widget> items = <Widget>[];

    if (showCompany) {
      items.add(AppSearchableMenuField(
        controller: companyController,
        hintText: l10n.companyLabel,
        options: companyOptions,
        onSelected: (String? value) => onCompanySelected(value ?? ''),
      ));
    }

    if (showDate) {
      items.add(_ReportDateField(
        controller: dateController!,
        label: l10n.dateLabel,
        onTap: onDateTap!,
      ));
    }

    if (showWarehouse) {
      items.add(warehouseMultiSelect
          ? _MultiSelectField(
              label: l10n.warehouseLabel,
              options: warehouseOptions,
              selectedValues: selectedWarehouses,
              onChanged: onWarehousesChanged ?? (_) {},
            )
          : AppSearchableMenuField(
              controller: warehouseController,
              hintText: l10n.warehouseLabel,
              options: warehouseOptions,
              onSelected: (String? value) => onWarehouseSelected(value ?? ''),
            ));
    }

    if (showItemGroup) {
      items.add(_MultiSelectField(
        label: l10n.itemGroupLabel,
        options: itemGroupOptions,
        selectedValues: selectedItemGroups,
        onChanged: onItemGroupChanged ?? (_) {},
      ));
    }

    if (showItemCode) {
      items.add(_MultiSelectField(
        label: l10n.itemCodeLabel,
        options: itemCodeOptions,
        selectedValues: selectedItemCodes,
        onChanged: onItemCodeChanged ?? (_) {},
      ));
    }

    if (showItem) {
      items.add(AppSearchableMenuField(
        controller: itemController!,
        hintText: l10n.itemLabel,
        options: itemOptions,
        onSelected: onItemSelected,
      ));
    }

    if (showWarehouseType) {
      items.add(AppSearchableMenuField(
        controller: warehouseTypeController!,
        hintText: l10n.warehouseTypeLabel,
        options: warehouseTypeOptions,
        onSelected: onWarehouseTypeSelected,
      ));
    }

    if (showBatchNo) {
      items.add(AppSearchableMenuField(
        controller: batchNoController!,
        hintText: l10n.batchNoLabel,
        options: batchNoOptions,
        onSelected: onBatchNoSelected,
      ));
    }

    if (showIncludeExpiredBatches) {
      items.add(_ReportCheckboxTile(
        value: includeExpiredBatches,
        label: l10n.includeExpiredBatchesLabel,
        onChanged: onIncludeExpiredBatchesChanged ?? (_) {},
      ));
    }

    if (showShowItemName) {
      items.add(_ReportCheckboxTile(
        value: showItemNameValue,
        label: l10n.showItemNameLabel,
        onChanged: onShowItemNameChanged ?? (_) {},
      ));
    }

    if (showCustomerGroup) {
      items.add(_MultiSelectField(
        label: l10n.customerGroupLabel,
        options: customerGroupOptions,
        selectedValues: selectedCustomerGroups,
        onChanged: onCustomerGroupChanged ?? (_) {},
      ));
    }

    if (showCustomer) {
      items.add(_MultiSelectField(
        label: l10n.customerLabel,
        options: customerOptions,
        selectedValues: selectedCustomers,
        onChanged: onCustomerChanged ?? (_) {},
      ));
    }

    if (showSellingPriceList) {
      items.add(AppSearchableMenuField(
        controller: sellingPriceListController!,
        hintText: l10n.sellingPriceListLabel,
        options: sellingPriceListOptions,
        onSelected: onSellingPriceListSelected,
      ));
    }

    if (showBuyingPriceList) {
      items.add(AppSearchableMenuField(
        controller: buyingPriceListController!,
        hintText: l10n.buyingPriceListLabel,
        options: buyingPriceListOptions,
        onSelected: onBuyingPriceListSelected,
      ));
    }

    if (showShowItemsWithStockBalanceOnly) {
      items.add(_ReportCheckboxTile(
        value: showItemsWithStockBalanceOnly,
        label: l10n.showItemsWithStockBalanceOnlyLabel,
        onChanged: onShowItemsWithStockBalanceOnlyChanged ?? (_) {},
      ));
    }

    if (showOptions) {
      items.add(AppSearchableMenuField(
        controller: optionsController!,
        hintText: l10n.optionsLabel,
        options: const <String>['All', 'Sales', 'Return'],
        onSelected: (String? value) =>
            onOptionsSelected?.call(value ?? 'All'),
      ));
    }

    // Build rows: pair items 2-per-row; last item full-width if odd count.
    final List<Widget> rows = <Widget>[];
    int i = 0;
    while (i < items.length) {
      final bool isLast = i == items.length - 1;
      final bool isOddLast = isLast && items.length.isOdd;
      if (isOddLast) {
        rows.add(items[i]);
      } else {
        rows.add(Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: items[i]),
            const SizedBox(width: 10),
            Expanded(child: items[i + 1]),
          ],
        ));
        i++;
      }
      rows.add(const SizedBox(height: 10));
      i++;
    }

    // FieldValueSelector always occupies its own full-width row (already
    // contains two side-by-side dropdowns internally).
    if (showFieldValueSelector) {
      rows.add(_FieldValueSelectorRow(
        fieldController: filterFieldController!,
        valueController: filterValueController!,
        fieldOptions: filterFieldOptions,
        valueOptionsByField: filterValueOptionsByField,
        valueHintText: l10n.selectValueLabel,
        onFieldChanged: onFilterFieldChanged ?? (_) {},
        onValueChanged: onFilterValueChanged ?? (_) {},
      ));
      rows.add(const SizedBox(height: 10));
    }

    // From/To Date pair always gets its own dedicated row at the bottom.
    if (showFromDate || showToDate) {
      rows.add(Row(
        children: <Widget>[
          if (showFromDate)
            Expanded(
              child: _ReportDateField(
                controller: fromDateController!,
                label: l10n.fromDateLabel,
                onTap: onFromDateTap!,
              ),
            ),
          if (showFromDate && showToDate) const SizedBox(width: 10),
          if (showToDate)
            Expanded(
              child: _ReportDateField(
                controller: toDateController!,
                label: l10n.toDateLabel,
                onTap: onToDateTap!,
              ),
            ),
        ],
      ));
      rows.add(const SizedBox(height: 10));
    }

    if (rows.isEmpty) {
      return const SizedBox.shrink();
    }

    // Remove trailing SizedBox(height:10) to keep spacing consistent.
    if (rows.last is SizedBox) {
      rows.removeLast();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );
  }
}

class _MultiSelectField extends StatefulWidget {
  const _MultiSelectField({
    required this.label,
    required this.options,
    required this.selectedValues,
    required this.onChanged,
  });

  final String label;
  final List<String> options;
  final List<String> selectedValues;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_MultiSelectField> createState() => _MultiSelectFieldState();
}

class _MultiSelectFieldState extends State<_MultiSelectField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _displayText(AppLocalizations l10n) {
    if (widget.selectedValues.isEmpty) return '';
    if (widget.selectedValues.length == 1) return widget.selectedValues.first;
    return l10n.nValuesSelectedLabel(widget.selectedValues.length);
  }

  Future<void> _open(BuildContext context) async {
    final List<String>? result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _MultiSelectSheet(
        title: widget.label,
        options: widget.options,
        selectedValues: widget.selectedValues,
      ),
    );
    if (result == null) return;
    widget.onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    _controller.text = _displayText(l10n);
    return GestureDetector(
      onTap: () => _open(context),
      child: TextField(
        controller: _controller,
        readOnly: true,
        onTap: () => _open(context),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.label,
          suffixIcon: widget.selectedValues.isNotEmpty
              ? AppFieldClearButton(
                  onPressed: () => widget.onChanged(const <String>[]),
                )
              : null,
        ),
      ),
    );
  }
}

class _MultiSelectSheet extends StatefulWidget {
  const _MultiSelectSheet({
    required this.title,
    required this.options,
    required this.selectedValues,
  });

  final String title;
  final List<String> options;
  final List<String> selectedValues;

  @override
  State<_MultiSelectSheet> createState() => _MultiSelectSheetState();
}

class _MultiSelectSheetState extends State<_MultiSelectSheet> {
  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.selectedValues.toSet();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _selected
                    ..clear()
                    ..addAll(widget.options)),
                  child: Text(l10n.selectAllLabel),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(const <String>[]),
                  child: Text(l10n.clearLabel),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: widget.options.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(l10n.noOptionsAvailableLabel),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: widget.options.map((String option) {
                        return CheckboxListTile(
                          value: _selected.contains(option),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(option),
                          onChanged: (bool? value) {
                            setState(() {
                              if (value ?? false) {
                                _selected.add(option);
                              } else {
                                _selected.remove(option);
                              }
                            });
                          },
                        );
                      }).toList(growable: false),
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancelLabel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context)
                        .pop(_selected.toList(growable: false)),
                    child: Text(l10n.applyLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCheckboxTile extends StatelessWidget {
  const _ReportCheckboxTile({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Checkbox(
              value: value,
              onChanged: (bool? v) => onChanged(v ?? false),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldValueSelectorRow extends StatelessWidget {
  const _FieldValueSelectorRow({
    required this.fieldController,
    required this.valueController,
    required this.fieldOptions,
    required this.valueOptionsByField,
    required this.valueHintText,
    required this.onFieldChanged,
    required this.onValueChanged,
  });

  final TextEditingController fieldController;
  final TextEditingController valueController;
  final List<String> fieldOptions;
  final Map<String, List<String>> valueOptionsByField;
  final String valueHintText;
  final ValueChanged<String?> onFieldChanged;
  final ValueChanged<String?> onValueChanged;

  @override
  Widget build(BuildContext context) {
    final String currentField = fieldController.text.trim();
    final List<String> valueOptions =
        valueOptionsByField[currentField] ?? const <String>[];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: AppSearchableMenuField(
            controller: fieldController,
            hintText: fieldOptions.isNotEmpty ? fieldOptions.first : '',
            options: fieldOptions,
            onSelected: onFieldChanged,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AppSearchableMenuField(
            key: ValueKey<String>('field-value-$currentField'),
            controller: valueController,
            hintText: valueHintText,
            options: valueOptions,
            onSelected: onValueChanged,
          ),
        ),
      ],
    );
  }
}

class _ReportDateField extends StatelessWidget {
  const _ReportDateField({
    required this.controller,
    required this.label,
    required this.onTap,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppHoverClearTextField(
      controller: controller,
      readOnly: true,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        hintText: AppDateFormat.currentFrappeDateFormat,
        suffixIcon: const Icon(Icons.calendar_today_outlined),
      ),
    );
  }
}
