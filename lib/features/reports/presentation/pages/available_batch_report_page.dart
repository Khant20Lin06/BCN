import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_retry_state.dart';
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
  late final TextEditingController _itemGroupController;
  late final TextEditingController _dateController;
  late final ScrollController _rowsScrollController;
  bool _filtersLoading = true;
  bool _isLoadingMoreRows = false;
  bool _exporting = false;
  int _visibleRowCount = _pageSize;
  int _currentRowCount = 0;
  List<String> _companyOptions = const <String>[];
  final List<DoctypeLiveRefreshBinding> _liveRefreshBindings =
      <DoctypeLiveRefreshBinding>[];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _companyController = TextEditingController();
    _warehouseController = TextEditingController();
    _itemGroupController = TextEditingController();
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
    _itemGroupController.dispose();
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
      _companyController.text = seed.defaultCompany ?? '';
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
    setState(() => _exporting = true);
    try {
      final exportResult = await ref
          .read(reportExcelExportServiceProvider)
          .export(
            title: availableBatchReportDefinition.title,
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
        context.showAppSuccess('Excel exported successfully.');
      } else {
        context.showAppSuccess('Excel exported to ${exportResult.filePath}.');
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      context.showAppError('Unable to export this report to Excel.');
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
    final FrappeReportState state = ref.watch(
      availableBatchReportControllerProvider,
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
            hintText:
                availableBatchReportDefinition.searchHintText ??
                'Search in ${availableBatchReportDefinition.title}',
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
              availableBatchReportDefinition.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Export to Excel',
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
            tooltip: 'Refresh',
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
      showWarehouse: false,
      showItemGroup: false,
      showDate: true,
      showFromDate: false,
      showToDate: false,
      companyController: _companyController,
      companyOptions: _companyOptions,
      warehouseController: _warehouseController,
      warehouseOptions: const <String>[],
      itemGroupController: _itemGroupController,
      itemGroupOptions: const <String>[],
      dateController: _dateController,
      onCompanySelected: (_) => _loadReport(forceRefresh: true),
      onWarehouseSelected: (_) {},
      onItemGroupSelected: (_) {},
      onDateTap: _pickDate,
    );
  }

  Widget _buildBody(BuildContext context, FrappeReportState state) {
    final FrappeReportResult? result = state.result;

    if ((_filtersLoading || state.status == FrappeReportStatus.loading) &&
        result == null) {
      return const ReportEmptyState(child: CircularProgressIndicator());
    }

    if (state.status == FrappeReportStatus.error && result == null) {
      final String message =
          state.errorMessage ??
          'Unable to load the report from the server. Please try again.';
      return AppLoadErrorReporter(
        message: message,
        actionLabel: 'Retry',
        onAction: () => _loadReport(forceRefresh: true),
        child: ReportEmptyState(
          child: AppRetryState(
            title: 'Unable to load report',
            message: message,
            onRetry: () => _loadReport(forceRefresh: true),
          ),
        ),
      );
    }

    if (result == null) {
      return const ReportEmptyState(
        child: Text('No report data available yet.'),
      );
    }

    if (result.rows.isEmpty) {
      return ReportEmptyState(
        child: Text(result.statusMessage ?? 'No data found.'),
      );
    }

    final List<List<dynamic>> filteredRows = _filteredRows(result);
    if (filteredRows.isEmpty) {
      return const ReportEmptyState(child: Text('No rows match your search.'));
    }

    final Widget content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      child: Column(
        children: <Widget>[
          if (result.statusMessage case final String message)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                message,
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
        actionLabel: 'Retry',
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
    _currentRowCount = rows.length;
    final int visibleCount = math.min(_visibleRowCount, rows.length);
    final bool hasMoreRows = visibleCount < rows.length;
    final List<List<dynamic>> visibleRows = rows
        .take(visibleCount)
        .toList(growable: false);
    return ReportTableView(
      columns: result.columns,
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
