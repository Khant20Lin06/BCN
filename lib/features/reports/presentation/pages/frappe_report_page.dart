import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_retry_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../data/datasources/frappe_report_remote_ds.dart';
import '../../domain/entities/app_report_definition.dart';
import '../../domain/entities/frappe_report_filter_seed.dart';
import '../../domain/entities/frappe_report_result.dart';
import '../controllers/frappe_report_controller.dart';
import '../services/report_excel_export_service.dart';
import '../services/report_pdf_export_service.dart';
import '../state/frappe_report_state.dart';
import '../widgets/report_empty_state.dart';
import '../widgets/report_filter_panel.dart';
import '../widgets/report_table_view.dart';

class FrappeReportPage extends ConsumerStatefulWidget {
  const FrappeReportPage({super.key, required this.definition});

  final AppReportDefinition definition;

  @override
  ConsumerState<FrappeReportPage> createState() => _FrappeReportPageState();
}

class _FrappeReportPageState extends ConsumerState<FrappeReportPage> {
  late final TextEditingController _searchController;
  late final TextEditingController _companyController;
  late final TextEditingController _warehouseController;
  late final TextEditingController _itemGroupController;
  late final TextEditingController _dateController;
  late final TextEditingController _fromDateController;
  late final TextEditingController _toDateController;
  bool _filtersLoading = true;
  bool _exporting = false;
  FrappeReportFilterSeed? _filterSeed;
  List<String> _companyOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _itemGroupOptions = const <String>[];
  final List<DoctypeLiveRefreshBinding> _liveRefreshBindings =
      <DoctypeLiveRefreshBinding>[];

  List<String> get _liveRefreshDoctypes {
    switch (widget.definition.dataMode) {
      case AppReportDataMode.salesSummaryByItemList:
        return const <String>['Sales Invoice', 'Sales Invoice Item'];
      case AppReportDataMode.salesTotalByCustomerWithInvoiceList:
        return const <String>['Sales Invoice'];
      case AppReportDataMode.stockBalanceWithPricesList:
        return const <String>['Stock Ledger Entry', 'Bin', 'Item Price'];
      case AppReportDataMode.availableBatchList:
      case AppReportDataMode.paymentLedgerList:
        return const <String>[];
    }
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _companyController = TextEditingController();
    _warehouseController = TextEditingController();
    _itemGroupController = TextEditingController();
    _dateController = TextEditingController();
    _fromDateController = TextEditingController();
    _toDateController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeReport();
    });
  }

  @override
  void dispose() {
    for (final DoctypeLiveRefreshBinding binding in _liveRefreshBindings) {
      binding.dispose();
    }
    _searchController.dispose();
    _companyController.dispose();
    _warehouseController.dispose();
    _itemGroupController.dispose();
    _dateController.dispose();
    _fromDateController.dispose();
    _toDateController.dispose();
    super.dispose();
  }

  Future<void> _initializeReport() async {
    setState(() => _filtersLoading = true);
    try {
      final FrappeReportFilterSeed seed = await ref
          .read(frappeReportRemoteDataSourceProvider)
          .fetchFilterSeed(widget.definition);
      if (!mounted) {
        return;
      }
      _filterSeed = seed;
      _companyOptions = seed.companyOptions;
      _warehouseOptions = seed.warehouseOptions;
      _itemGroupOptions = seed.itemGroupOptions;
      _companyController.text = seed.defaultCompany ?? '';
      _warehouseController.text = seed.defaultWarehouse ?? '';
      _itemGroupController.text = seed.defaultItemGroup ?? '';
      _dateController.text = AppDateFormat.formatDisplayDate(seed.defaultDate);
      _fromDateController.text = AppDateFormat.formatDisplayDate(
        seed.defaultFromDate,
      );
      _toDateController.text = AppDateFormat.formatDisplayDate(
        seed.defaultToDate,
      );
      setState(() => _filtersLoading = false);
      await _loadReport();
      await _attachLiveRefreshBindings();
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _filtersLoading = false);
      await _loadReport();
      await _attachLiveRefreshBindings();
    }
  }

  Future<void> _attachLiveRefreshBindings() async {
    if (_liveRefreshBindings.isNotEmpty || _liveRefreshDoctypes.isEmpty) {
      return;
    }

    final session = ref.read(authControllerProvider).session;
    for (final String doctype in _liveRefreshDoctypes) {
      _liveRefreshBindings.add(
        DoctypeLiveRefreshBinding(
          ref: ref,
          session: session,
          doctype: doctype,
          onRefresh: () => _loadReport(forceRefresh: true),
        ),
      );
    }

    await Future.wait<void>(
      _liveRefreshBindings.map((DoctypeLiveRefreshBinding binding) {
        return binding.attach();
      }),
    );
  }

  Map<String, dynamic> _buildFilters() {
    return <String, dynamic>{
      if ((_companyController.text).trim().isNotEmpty)
        'company': _companyController.text.trim(),
      if ((_warehouseController.text).trim().isNotEmpty)
        'warehouse': _warehouseController.text.trim(),
      if ((_itemGroupController.text).trim().isNotEmpty)
        'item_group': _itemGroupController.text.trim(),
      if ((_dateController.text).trim().isNotEmpty)
        'date': AppDateFormat.toServerDateString(
          _dateController.text.trim(),
          fallback: _dateController.text.trim(),
        ),
      if ((_fromDateController.text).trim().isNotEmpty)
        'from_date': AppDateFormat.toServerDateString(
          _fromDateController.text.trim(),
          fallback: _fromDateController.text.trim(),
        ),
      if ((_toDateController.text).trim().isNotEmpty)
        'to_date': AppDateFormat.toServerDateString(
          _toDateController.text.trim(),
          fallback: _toDateController.text.trim(),
        ),
    };
  }

  Future<void> _loadReport({bool forceRefresh = false}) async {
    await ref
        .read(frappeReportControllerProvider(widget.definition.slug).notifier)
        .loadWithFilters(forceRefresh: forceRefresh, filters: _buildFilters());
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final DateTime initialDate =
        AppDateFormat.parseFlexibleDate(controller.text) ?? DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    controller.text = AppDateFormat.formatDisplayDate(picked);
    setState(() {});
    await _loadReport(forceRefresh: true);
  }

  Future<void> _exportReport(FrappeReportResult result) async {
    final List<List<dynamic>> rows = _filteredRows(result);
    if (rows.isEmpty || _exporting) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    setState(() => _exporting = true);
    try {
      final exportResult = await ref
          .read(reportExcelExportServiceProvider)
          .export(
            title: l10n.reportTitleForDefinition(widget.definition),
            reportName: widget.definition.reportName,
            filters: _buildFilters(),
            preferServerExport: _searchController.text.trim().isEmpty,
            columns: result.columns,
            rows: rows,
            summary: result.summary,
          );
      if (!mounted) {
        return;
      }
      if (exportResult.opened) {
        context.showAppSuccess(l10n.reportExcelExportedSuccessfullyMessage);
      } else {
        context.showAppSuccess(
          l10n.reportExcelExportedToMessage(exportResult.filePath),
        );
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      context.showAppError(l10n.unableToExportReportToExcelMessage);
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _exportPdfReport(FrappeReportResult result) async {
    final List<List<dynamic>> rows = _filteredRows(result);
    if (rows.isEmpty || _exporting) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    setState(() => _exporting = true);
    try {
      final exportResult = await ref
          .read(reportPdfExportServiceProvider)
          .export(
            title: l10n.reportTitleForDefinition(widget.definition),
            columns: result.columns,
            rows: rows,
            summary: result.summary,
            filters: _buildFilters(),
          );
      if (!mounted) {
        return;
      }
      if (exportResult.opened) {
        context.showAppSuccess(l10n.reportPdfExportedSuccessfullyMessage);
      } else {
        context.showAppSuccess(
          l10n.reportPdfExportedToMessage(exportResult.filePath),
        );
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      context.showAppError(l10n.unableToExportReportToPdfMessage);
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  List<List<dynamic>> _filteredRows(FrappeReportResult result) {
    final String query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return result.rows;
    }

    return result.rows
        .where((List<dynamic> row) {
          for (
            int columnIndex = 0;
            columnIndex < result.columns.length && columnIndex < row.length;
            columnIndex++
          ) {
            final String value = _formatValue(row[columnIndex]).toLowerCase();
            if (value.contains(query)) {
              return true;
            }
          }
          return false;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final FrappeReportState state = ref.watch(
      frappeReportControllerProvider(widget.definition.slug),
    );
    final String localizedTitle = l10n.reportTitleForDefinition(
      widget.definition,
    );

    return Column(
      children: <Widget>[
        _buildHeader(context, state),
        if (_hasVisibleFilters) _buildVisibleFilters(context),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            hintText: l10n.searchInLabel(localizedTitle),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref
                .read(
                  frappeReportControllerProvider(
                    widget.definition.slug,
                  ).notifier,
                )
                .refresh(),
            child: _buildBody(context, state),
          ),
        ),
      ],
    );
  }

  bool get _hasVisibleFilters {
    final FrappeReportFilterSeed? seed = _filterSeed;
    if (seed == null) {
      return false;
    }
    return seed.showCompany ||
        seed.showWarehouse ||
        seed.showItemGroup ||
        seed.showDate ||
        seed.showFromDate ||
        seed.showToDate;
  }

  Widget _buildHeader(BuildContext context, FrappeReportState state) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool showSpinner =
        _filtersLoading || state.status == FrappeReportStatus.loading;
    final bool canExport =
        (state.result?.rows.isNotEmpty ?? false) && !_exporting;
    final String reportName = widget.definition.reportName.trim();
    final bool useOverflowExportMenu =
        reportName == 'BCN Sales Analysis by Qty' ||
        reportName == 'BCN Sales Summary V2';
    final bool swapHeaderActions = useOverflowExportMenu;

    final Widget exportButton = IconButton(
      tooltip: l10n.excelLabel,
      onPressed: canExport ? () => _exportReport(state.result!) : null,
      icon: _exporting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            )
          : const Icon(Icons.table_view_rounded),
    );
    final Widget refreshButton = IconButton(
      tooltip: l10n.refreshLabel,
      onPressed: showSpinner ? null : () => _loadReport(forceRefresh: true),
      icon: showSpinner
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            )
          : const Icon(Icons.refresh_rounded),
    );
    final Widget exportMenuButton = _exporting
        ? const SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ),
          )
        : PopupMenuButton<String>(
            tooltip: l10n.exportOptionsLabel,
            enabled: canExport,
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (String value) {
              if (value == 'excel') {
                _exportReport(state.result!);
                return;
              }
              if (value == 'pdf') {
                _exportPdfReport(state.result!);
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'excel',
                child: Text(l10n.excelLabel),
              ),
              PopupMenuItem<String>(
                value: 'pdf',
                child: Text(l10n.pdfLabel),
              ),
            ],
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Row(
        children: <Widget>[
          Builder(
            builder: (BuildContext context) => IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l10n.reportTitleForDefinition(widget.definition),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (swapHeaderActions) ...<Widget>[
            refreshButton,
            useOverflowExportMenu ? exportMenuButton : exportButton,
          ],
          if (!swapHeaderActions) ...<Widget>[
            useOverflowExportMenu ? exportMenuButton : exportButton,
            refreshButton,
          ],
        ],
      ),
    );
  }

  Widget _buildVisibleFilters(BuildContext context) {
    final FrappeReportFilterSeed? seed = _filterSeed;
    if (seed == null) {
      return const SizedBox.shrink();
    }

    return ReportFilterPanel(
      showCompany: seed.showCompany,
      showWarehouse: seed.showWarehouse,
      showItemGroup: seed.showItemGroup,
      showDate: seed.showDate,
      showFromDate: seed.showFromDate,
      showToDate: seed.showToDate,
      companyController: _companyController,
      companyOptions: _companyOptions,
      warehouseController: _warehouseController,
      warehouseOptions: _warehouseOptions,
      itemGroupController: _itemGroupController,
      itemGroupOptions: _itemGroupOptions,
      dateController: _dateController,
      fromDateController: _fromDateController,
      toDateController: _toDateController,
      onCompanySelected: (_) => _loadReport(forceRefresh: true),
      onWarehouseSelected: (_) => _loadReport(forceRefresh: true),
      onItemGroupSelected: (_) => _loadReport(forceRefresh: true),
      onDateTap: () => _pickDate(_dateController),
      onFromDateTap: () => _pickDate(_fromDateController),
      onToDateTap: () => _pickDate(_toDateController),
    );
  }

  Widget _buildBody(BuildContext context, FrappeReportState state) {
    final FrappeReportResult? result = state.result;

    if ((_filtersLoading || state.status == FrappeReportStatus.loading) &&
        result == null) {
      return const ReportEmptyState(child: CircularProgressIndicator());
    }

    if (state.status == FrappeReportStatus.error && result == null) {
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      final String message =
          state.errorMessage ??
          l10n.unableToLoadReportMessage;
      return AppLoadErrorReporter(
        message: message,
        actionLabel: l10n.retryLabel,
        onAction: () => _loadReport(forceRefresh: true),
        child: ReportEmptyState(
          child: AppRetryState(
            title: l10n.unableToLoadReportLabel,
            message: message,
            onRetry: () => _loadReport(forceRefresh: true),
          ),
        ),
      );
    }

    if (result == null) {
      return ReportEmptyState(
        child: Text(AppLocalizations.of(context)!.noReportDataAvailableYetLabel),
      );
    }

    if (result.rows.isEmpty) {
      return ReportEmptyState(
        child: Text(
          AppLocalizations.of(context)!.localizedReportStatusMessage(
            result.statusMessage ?? AppLocalizations.of(context)!.noDataFoundLabel,
          ),
        ),
      );
    }

    final List<List<dynamic>> filteredRows = _filteredRows(result);
    if (filteredRows.isEmpty) {
      return ReportEmptyState(
        child: Text(AppLocalizations.of(context)!.noRowsMatchSearchLabel),
      );
    }

    final Widget content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      child: Column(
        children: <Widget>[
          if (result.statusMessage case final String message)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                AppLocalizations.of(context)!.localizedReportStatusMessage(
                  message,
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Expanded(child: _buildTableList(context, result, filteredRows)),
        ],
      ),
    );

    if (state.errorMessage case final String errorMessage) {
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      return AppLoadErrorReporter(
        message: errorMessage,
        sticky: false,
        actionLabel: l10n.retryLabel,
        onAction: () => _loadReport(forceRefresh: true),
        child: content,
      );
    }

    return content;
  }

  Widget _buildTableList(
    BuildContext context,
    FrappeReportResult result,
    List<List<dynamic>> rows,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ReportTableView(
      columns: _localizedColumns(l10n, result.columns),
      rows: rows,
      formatValue: _formatValue,
      formatCell: _formatCellValue,
    );
  }

  List<FrappeReportColumn> _localizedColumns(
    AppLocalizations l10n,
    List<FrappeReportColumn> columns,
  ) {
    return columns
        .map(
          (FrappeReportColumn column) => FrappeReportColumn(
            label: l10n.localizedReportColumnLabel(
              fieldname: column.fieldname,
              fallback: column.label,
            ),
            fieldname: column.fieldname,
            fieldtype: column.fieldtype,
            options: column.options,
          ),
        )
        .toList(growable: false);
  }

  String _formatCellValue(FrappeReportColumn column, dynamic value) {
    if (_looksLikeDateColumn(column)) {
      if (value == null) {
        return '-';
      }
      final String text = value.toString().trim();
      if (text.isEmpty) {
        return '-';
      }
      final DateTime? parsed = AppDateFormat.parseFlexibleDate(text);
      if (parsed != null) {
        return AppDateFormat.formatDisplayDate(parsed, fallback: text);
      }
    }
    return _formatValue(value);
  }

  String _formatValue(dynamic value) {
    if (value == null) {
      return '-';
    }
    if (value is num) {
      return NumberFormat('#,##0.##').format(value);
    }
    final String text = value.toString().trim();
    if (text.isEmpty) {
      return '-';
    }
    return text;
  }

  bool _looksLikeDateColumn(FrappeReportColumn column) {
    final String fieldType = (column.fieldtype ?? '').trim().toLowerCase();
    if (fieldType == 'date') {
      return true;
    }
    final String fieldName = column.fieldname.trim().toLowerCase();
    return fieldName == 'date' ||
        fieldName.endsWith('_date') ||
        fieldName.startsWith('date_') ||
        fieldName == 'posting_date' ||
        fieldName == 'from_date' ||
        fieldName == 'to_date' ||
        fieldName == 'as_on_date';
  }
}
