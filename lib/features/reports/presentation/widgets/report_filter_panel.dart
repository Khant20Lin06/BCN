import 'package:flutter/material.dart';

import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';

class ReportFilterPanel extends StatelessWidget {
  const ReportFilterPanel({
    super.key,
    required this.showCompany,
    required this.showWarehouse,
    required this.showItemGroup,
    required this.showDate,
    required this.showFromDate,
    required this.showToDate,
    required this.companyController,
    required this.companyOptions,
    required this.warehouseController,
    required this.warehouseOptions,
    required this.itemGroupController,
    required this.itemGroupOptions,
    this.dateController,
    this.fromDateController,
    this.toDateController,
    required this.onCompanySelected,
    required this.onWarehouseSelected,
    required this.onItemGroupSelected,
    this.onDateTap,
    this.onFromDateTap,
    this.onToDateTap,
  });

  final bool showCompany;
  final bool showWarehouse;
  final bool showItemGroup;
  final bool showDate;
  final bool showFromDate;
  final bool showToDate;
  final TextEditingController companyController;
  final List<String> companyOptions;
  final TextEditingController warehouseController;
  final List<String> warehouseOptions;
  final TextEditingController itemGroupController;
  final List<String> itemGroupOptions;
  final TextEditingController? dateController;
  final TextEditingController? fromDateController;
  final TextEditingController? toDateController;
  final ValueChanged<String> onCompanySelected;
  final ValueChanged<String> onWarehouseSelected;
  final ValueChanged<String> onItemGroupSelected;
  final VoidCallback? onDateTap;
  final VoidCallback? onFromDateTap;
  final VoidCallback? onToDateTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Column(
        children: <Widget>[
          if (showCompany) ...<Widget>[
            AppSearchableMenuField(
              controller: companyController,
              hintText: l10n.companyLabel,
              options: companyOptions,
              onSelected: (String? value) => onCompanySelected(value ?? ''),
            ),
            const SizedBox(height: 10),
          ],
          if (showDate) ...<Widget>[
            _ReportDateField(
              controller: dateController!,
              label: l10n.dateLabel,
              onTap: onDateTap!,
            ),
            const SizedBox(height: 10),
          ],
          if (showWarehouse || showItemGroup) ...<Widget>[
            Row(
              children: <Widget>[
                if (showWarehouse)
                  Expanded(
                    child: AppSearchableMenuField(
                      controller: warehouseController,
                      hintText: l10n.warehouseLabel,
                      options: warehouseOptions,
                      onSelected: (String? value) =>
                          onWarehouseSelected(value ?? ''),
                    ),
                  ),
                if (showWarehouse && showItemGroup) const SizedBox(width: 10),
                if (showItemGroup)
                  Expanded(
                    child: AppSearchableMenuField(
                      controller: itemGroupController,
                      hintText: l10n.itemGroupLabel,
                      options: itemGroupOptions,
                      onSelected: (String? value) =>
                          onItemGroupSelected(value ?? ''),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (showFromDate || showToDate)
            Row(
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
            ),
        ],
      ),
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
