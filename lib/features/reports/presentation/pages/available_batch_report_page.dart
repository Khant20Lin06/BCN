import 'dart:async';
import 'dart:math' as math;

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
import '../../data/datasources/available_batch_report_remote_ds.dart';
import '../../domain/definitions/available_batch_report_definition.dart';
import '../../domain/entities/frappe_report_filter_seed.dart';
import '../../domain/entities/frappe_report_result.dart';
import '../controllers/available_batch_report_controller.dart';
import '../services/report_excel_export_service.dart';
import '../state/frappe_report_state.dart';
import '../widgets/report_empty_state.dart';
import '../widgets/report_filter_panel.dart';
import '../widgets/report_table_view.dart';

class AvailableBatchReportPage extends ConsumerStatefulWidget {
  const AvailableBatchReportPage({super.key});

  @override
  ConsumerState<AvailableBatchReportPage> createState() =>
      _AvailableBatchReportPageState();
}

class _AvailableBatchReportPageState
    extends ConsumerState<AvailableBatchReportPage> {
  static const int _pageSize = 40;
  static const List<String> _liveRefreshDoctypes = <String>['Batch', 'Bin'];

  late final TextEditingController _searchController;
  late final TextEditingController _companyController;
  late final TextEditingController _warehouseController;
  late final TextEditingController _itemController;
  late final TextEditingController _warehouseTypeController;
  late final TextEditingController _batchNoController;
  late final TextEditingController _dateController;
  late final ScrollController _rowsScrollController;
  bool _filtersLoading = true;
  bool _isLoadingMoreRows = false;
  bool _exporting = false;
  bool _includeExpiredBatches = false;
  bool _showItemName = false;
  int _visibleRowCount = _pageSize;
  int _currentRowCount = 0;
  List<String> _companyOptions = const <String>[];
  List<String> _itemOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _warehouseTypeOptions = const <String>[];
  List<String> _batchNoOptions = const <String>[];
  final List<DoctypeLiveRefreshBinding> _liveRefreshBindings =
      <DoctypeLiveRefreshBinding>[];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _companyController = TextEditingController();
    _warehouseController = TextEditingController();
    _itemController = TextEditingController();
    _warehouseTypeController = TextEditingController();
    _batchNoController = TextEditingController();
    _dateController = TextEditingController();
    _rowsScrollController = ScrollController()..addListener(_handleRowsScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeReport();
    });
  }

  @override
  void dispose() {
    _rowsScrollController.removeListener(_handleRowsScroll);
    _rowsScrollController.dispose();
    for (final DoctypeLiveRefreshBinding binding in _liveRefreshBindings) {
      binding.dispose();
    }
    _searchController.dispose();
    _companyController.dispose();
    _warehouseController.dispose();
    _itemController.dispose();
    _warehouseTypeController.dispose();
    _batchNoController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _initializeReport() async {
    setState(() => _filtersLoading = true);
    try {
      final FrappeReportFilterSeed seed = await ref
          .read(availableBatchReportRemoteDataSourceProvider)
          .fetchFilterSeed();
      if (!mounted) {
        return;
      }
      _companyOptions = seed.companyOptions;
      _itemOptions = seed.itemOptions;
      _warehouseOptions = seed.warehouseOptions;
      _warehouseTypeOptions = seed.warehouseTypeOptions;
      _batchNoOptions = seed.batchNoOptions;
      _companyController.text = seed.defaultCompany ?? '';
      _itemController.text = seed.defaultItem ?? '';
      _warehouseController.text = seed.defaultWarehouse ?? '';
      _warehouseTypeController.text = seed.defaultWarehouseType ?? '';
      _batchNoController.text = seed.defaultBatchNo ?? '';
      _includeExpiredBatches = seed.defaultIncludeExpiredBatches;
      _showItemName = seed.defaultShowItemName;
      _dateController.text = AppDateFormat.formatDisplayDate(seed.defaultDate);
      setState(() => _filtersLoading = false);
      await _loadReport();
      if (_hasUsableResult) {
        await _attachLiveRefreshBindings();
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _filtersLoading = false);
      await _loadReport();
      if (_hasUsableResult) {
        await _attachLiveRefreshBindings();
      }
    }
  }

  bool get _hasUsableResult {
    final FrappeReportState state = ref.read(
      availableBatchReportControllerProvider,
    );
    return state.result != null;
  }

  Map<String, dynamic> _buildFilters() {
    return <String, dynamic>{
      if (_companyController.text.trim().isNotEmpty)
        'company': _companyController.text.trim(),
      if (_dateController.text.trim().isNotEmpty)
        'date': _dateController.text.trim(),
      if (_itemController.text.trim().isNotEmpty)
        'item_code': _itemController.text.trim(),
      if (_warehouseController.text.trim().isNotEmpty)
        'warehouse': _warehouseController.text.trim(),
      if (_warehouseTypeController.text.trim().isNotEmpty)
        'warehouse_type': _warehouseTypeController.text.trim(),
      if (_batchNoController.text.trim().isNotEmpty)
        'batch_no': _batchNoController.text.trim(),
      'include_expired_batches': _includeExpiredBatches ? 1 : 0,
      'show_item_name': _showItemName ? 1 : 0,
    };
  }

  Map<String, dynamic> _buildExportFilters() {
    return <String, dynamic>{
      if (_companyController.text.trim().isNotEmpty)
        'company': _companyController.text.trim(),
      if (_dateController.text.trim().isNotEmpty)
        'date': AppDateFormat.toServerDateString(
          _dateController.text.trim(),
          fallback: _dateController.text.trim(),
        ),
      if (_itemController.text.trim().isNotEmpty)
        'item_code': _itemController.text.trim(),
      if (_warehouseController.text.trim().isNotEmpty)
        'warehouse': _warehouseController.text.trim(),
      if (_warehouseTypeController.text.trim().isNotEmpty)
        'warehouse_type': _warehouseTypeController.text.trim(),
      if (_batchNoController.text.trim().isNotEmpty)
        'batch_no': _batchNoController.text.trim(),
      'include_expired_batches': _includeExpiredBatches ? 1 : 0,
      'show_item_name': _showItemName ? 1 : 0,
    };
  }

  Future<void> _loadReport({
    bool forceRefresh = false,
    bool resetVisibleRows = true,
  }) async {
    await ref
        .read(availableBatchReportControllerProvider.notifier)
        .loadWithFilters(forceRefresh: forceRefresh, filters: _buildFilters());
    if (!mounted) {
      return;
    }
    if (resetVisibleRows) {
      setState(() {
        _visibleRowCount = _pageSize;
        _isLoadingMoreRows = false;
      });
    } else if (_isLoadingMoreRows) {
      setState(() => _isLoadingMoreRows = false);
    }
  }

  Future<void> _pickDate() async {
    final DateTime initialDate =
        AppDateFormat.parseFlexibleDate(_dateController.text) ?? DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    _dateController.text = AppDateFormat.formatDisplayDate(picked);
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
            title: l10n.reportTitleForDefinition(availableBatchReportDefinition),
            reportName: availableBatchReportDefinition.reportName,
            filters: _buildExportFilters(),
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

  Future<void> _attachLiveRefreshBindings() async {
    if (_liveRefreshBindings.isNotEmpty) {
      return;
    }

    final session = ref.read(authControllerProvider).session;
    for (final String doctype in _liveRefreshDoctypes) {
      _liveRefreshBindings.add(
        DoctypeLiveRefreshBinding(
          ref: ref,
          session: session,
          doctype: doctype,
          onRefresh: () =>
              _loadReport(forceRefresh: true, resetVisibleRows: false),
        ),
      );
    }

    await Future.wait<void>(
      _liveRefreshBindings.map((DoctypeLiveRefreshBinding binding) {
        return binding.attach();
      }),
    );
  }

  void _handleRowsScroll() {
    if (!_rowsScrollController.hasClients || _isLoadingMoreRows) {
      return;
    }
    if (_visibleRowCount >= _currentRowCount) {
      return;
    }
    final double threshold =
        _rowsScrollController.position.maxScrollExtent - 180;
    if (_rowsScrollController.position.pixels >= threshold) {
      unawaited(_loadMoreRows());
    }
  }

  Future<void> _loadMoreRows() async {
    if (_isLoadingMoreRows || _visibleRowCount >= _currentRowCount) {
      return;
    }
    setState(() => _isLoadingMoreRows = true);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) {
      return;
    }
    setState(() {
      _visibleRowCount = math.min(
        _visibleRowCount + _pageSize,
        _currentRowCount,
      );
      _isLoadingMoreRows = false;
    });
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
      availableBatchReportControllerProvider,
    );
    final String localizedTitle = l10n.reportTitleForDefinition(
      availableBatchReportDefinition,
    );

    return Column(
      children: <Widget>[
        _buildHeader(state),
        _buildVisibleFilters(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: (_) => setState(() {
              _visibleRowCount = _pageSize;
              _isLoadingMoreRows = false;
            }),
            hintText: l10n.searchInLabel(localizedTitle),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref
                .read(availableBatchReportControllerProvider.notifier)
                .refresh(_buildFilters()),
            child: _buildBody(context, state),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(FrappeReportState state) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool showSpinner =
        _filtersLoading || state.status == FrappeReportStatus.loading;
    final bool canExport =
        (state.result?.rows.isNotEmpty ?? false) && !_exporting;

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
              l10n.reportTitleForDefinition(availableBatchReportDefinition),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.excelLabel,
            onPressed: canExport ? () => _exportReport(state.result!) : null,
            icon: _exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Icon(Icons.table_view_rounded),
          ),
          IconButton(
            tooltip: l10n.refreshLabel,
            onPressed: showSpinner
                ? null
                : () => _loadReport(forceRefresh: true),
            icon: showSpinner
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildVisibleFilters() {
    return ReportFilterPanel(
      showCompany: true,
      showWarehouse: true,
      showItemGroup: false,
      showItem: true,
      showWarehouseType: true,
      showBatchNo: true,
      showIncludeExpiredBatches: true,
      includeExpiredBatches: _includeExpiredBatches,
      showShowItemName: true,
      showItemNameValue: _showItemName,
      showDate: true,
      showFromDate: false,
      showToDate: false,
      companyController: _companyController,
      companyOptions: _companyOptions,
      warehouseController: _warehouseController,
      warehouseOptions: _warehouseOptions,
      itemController: _itemController,
      itemOptions: _itemOptions,
      warehouseTypeController: _warehouseTypeController,
      warehouseTypeOptions: _warehouseTypeOptions,
      batchNoController: _batchNoController,
      batchNoOptions: _batchNoOptions,
      dateController: _dateController,
      onCompanySelected: (_) => _loadReport(forceRefresh: true),
      onWarehouseSelected: (_) => _loadReport(forceRefresh: true),
      onItemSelected: (_) => _loadReport(forceRefresh: true),
      onWarehouseTypeSelected: (_) => _loadReport(forceRefresh: true),
      onBatchNoSelected: (_) => _loadReport(forceRefresh: true),
      onIncludeExpiredBatchesChanged: (bool value) {
        setState(() => _includeExpiredBatches = value);
        _loadReport(forceRefresh: true);
      },
      onShowItemNameChanged: (bool value) {
        setState(() => _showItemName = value);
        _loadReport(forceRefresh: true);
      },
      onDateTap: _pickDate,
    );
  }

  Widget _buildBody(BuildContext context, FrappeReportState state) {
    final FrappeReportResult? result = state.result;
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    if ((_filtersLoading || state.status == FrappeReportStatus.loading) &&
        result == null) {
      return const ReportEmptyState(child: CircularProgressIndicator());
    }

    if (state.status == FrappeReportStatus.error && result == null) {
      final String message =
          state.errorMessage ?? l10n.unableToLoadReportMessage;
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
        child: Text(l10n.noReportDataAvailableYetLabel),
      );
    }

    if (result.rows.isEmpty) {
      return ReportEmptyState(
        child: Text(
          l10n.localizedReportStatusMessage(
            result.statusMessage ?? l10n.noDataFoundLabel,
          ),
        ),
      );
    }

    final List<List<dynamic>> filteredRows = _filteredRows(result);
    if (filteredRows.isEmpty) {
      return ReportEmptyState(child: Text(l10n.noRowsMatchSearchLabel));
    }

    final Widget content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      child: Column(
        children: <Widget>[
          if (result.statusMessage case final String message)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.localizedReportStatusMessage(message),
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
    _currentRowCount = rows.length;
    final int visibleCount = math.min(_visibleRowCount, rows.length);
    final bool hasMoreRows = visibleCount < rows.length;
    final List<List<dynamic>> visibleRows = rows
        .take(visibleCount)
        .toList(growable: false);
    return ReportTableView(
      columns: _localizedColumns(l10n, result.columns),
      rows: visibleRows,
      formatValue: _formatValue,
      formatCell: _formatCellValue,
      rowsScrollController: _rowsScrollController,
      footer: hasMoreRows
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            )
          : null,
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
