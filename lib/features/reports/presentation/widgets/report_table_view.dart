import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/entities/frappe_report_result.dart';

class ReportTableView extends StatelessWidget {
  const ReportTableView({
    super.key,
    required this.columns,
    required this.rows,
    required this.formatValue,
    this.formatCell,
    this.rowsScrollController,
    this.footer,
    this.columnWidth = defaultColumnWidth,
    this.horizontalPadding = defaultHorizontalPadding,
    this.isEmphasizedValue,
  });

  static const double defaultColumnWidth = 170;
  static const double defaultHorizontalPadding = 12;

  final List<FrappeReportColumn> columns;
  final List<List<dynamic>> rows;
  final String Function(dynamic) formatValue;
  final String Function(FrappeReportColumn column, dynamic value)? formatCell;
  final ScrollController? rowsScrollController;
  final Widget? footer;
  final double columnWidth;
  final double horizontalPadding;
  final bool Function(FrappeReportColumn column, dynamic value)?
  isEmphasizedValue;

  @override
  Widget build(BuildContext context) {
    final double viewportWidth = MediaQuery.sizeOf(context).width - 24;
    final double tableContentWidth =
        (columns.length * columnWidth) + (horizontalPadding * 2);
    final double tableWidth = math.max(viewportWidth, tableContentWidth);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            height: constraints.maxHeight,
            child: Column(
              children: <Widget>[
                _ReportTableHeader(
                  columns: columns,
                  columnWidth: columnWidth,
                  horizontalPadding: horizontalPadding,
                ),
                Expanded(
                  child: ListView.builder(
                    controller: rowsScrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: rows.length + (footer != null ? 1 : 0),
                    itemBuilder: (BuildContext context, int index) {
                      if (index >= rows.length) {
                        return footer!;
                      }
                      return _ReportTableRow(
                        columns: columns,
                        row: rows[index],
                        formatValue: formatValue,
                        formatCell: formatCell,
                        showDivider: index != rows.length - 1 || footer != null,
                        columnWidth: columnWidth,
                        horizontalPadding: horizontalPadding,
                        isEmphasizedValue:
                            isEmphasizedValue ?? _defaultIsEmphasizedValue,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static bool _defaultIsEmphasizedValue(
    FrappeReportColumn column,
    dynamic value,
  ) {
    if (value is num) {
      return true;
    }
    final String key = '${column.fieldname} ${column.label}'.toLowerCase();
    return key.contains('qty') ||
        key.contains('amount') ||
        key.contains('total') ||
        key.contains('balance') ||
        key.contains('price') ||
        key.contains('rate');
  }
}

class _ReportTableHeader extends StatelessWidget {
  const _ReportTableHeader({
    required this.columns,
    required this.columnWidth,
    required this.horizontalPadding,
  });

  final List<FrappeReportColumn> columns;
  final double columnWidth;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BcnThemePalette palette = theme.bcnPalette;
    final TextStyle? headerStyle = theme.textTheme.labelSmall?.copyWith(
      color: palette.onTableHeader,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    );

    return Container(
      decoration: BoxDecoration(
        color: palette.tableHeader,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: EdgeInsets.fromLTRB(horizontalPadding, 10, horizontalPadding, 10),
      child: Row(
        children: columns
            .map(
              (FrappeReportColumn column) => SizedBox(
                width: columnWidth,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    column.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: headerStyle,
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}

class _ReportTableRow extends StatelessWidget {
  const _ReportTableRow({
    required this.columns,
    required this.row,
    required this.formatValue,
    required this.formatCell,
    required this.showDivider,
    required this.columnWidth,
    required this.horizontalPadding,
    required this.isEmphasizedValue,
  });

  final List<FrappeReportColumn> columns;
  final List<dynamic> row;
  final String Function(dynamic) formatValue;
  final String Function(FrappeReportColumn column, dynamic value)? formatCell;
  final bool showDivider;
  final double columnWidth;
  final double horizontalPadding;
  final bool Function(FrappeReportColumn column, dynamic value)
  isEmphasizedValue;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        12,
        horizontalPadding,
        12,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: showDivider
                ? theme.colorScheme.outlineVariant
                : Colors.transparent,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List<Widget>.generate(columns.length, (int columnIndex) {
          final FrappeReportColumn column = columns[columnIndex];
          final dynamic rawValue = columnIndex < row.length
              ? row[columnIndex]
              : null;
          final bool emphasized = isEmphasizedValue(column, rawValue);
          return SizedBox(
            width: columnWidth,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                formatCell?.call(column, rawValue) ?? formatValue(rawValue),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                  color: emphasized
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                  height: 1.2,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
