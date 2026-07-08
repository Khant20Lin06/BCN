import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../core/widgets/app_retry_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../data/datasources/frappe_report_remote_ds.dart';
import '../../domain/entities/app_report_catalog.dart';
import '../../domain/entities/frappe_report_filter_seed.dart';
import '../../domain/entities/frappe_report_metadata.dart';
import '../../domain/entities/frappe_report_result.dart';
import '../controllers/frappe_report_controller.dart';
import '../services/report_excel_export_service.dart';
import '../services/report_pdf_export_service.dart';
import '../state/frappe_report_state.dart';
import '../widgets/report_empty_state.dart';
import '../widgets/report_table_view.dart';

class BcnPaymentLedgerReportPage extends ConsumerStatefulWidget {
  const BcnPaymentLedgerReportPage({super.key});

  static const String reportSlug = 'bcn-payment-ledger';

  @override
  ConsumerState<BcnPaymentLedgerReportPage> createState() =>
      _BcnPaymentLedgerReportPageState();
}

class _BcnPaymentLedgerReportPageState
    extends ConsumerState<BcnPaymentLedgerReportPage> {
  static final AppReportDefinition _definition = AppReportCatalog.bySlug(
    BcnPaymentLedgerReportPage.reportSlug,
  )!;
  static const List<String> _liveRefreshDoctypes = <String>[
    'GL Entry',
    'Payment Entry',
    'Sales Invoice',
  ];

  late final TextEditingController _searchController;
  late final TextEditingController _companyController;
  late final TextEditingController _primaryFilterController;
  late final TextEditingController _fromDateController;
  late final TextEditingController _toDateController;
  late final TextEditingController _viewsController;

  bool _filtersLoading = true;
  bool _exporting = false;
  String? _validationMessage;
  List<String> _companyOptions = const <String>[];
  List<String> _primaryFilterOptions = const <String>[];
  List<String> _viewsOptions = const <String>[];
  List<String> _primarySelectedValues = const <String>[];
  FrappeReportFilterMetadata? _primaryFilter;
  FrappeReportFilterMetadata? _viewsFilter;
  final List<DoctypeLiveRefreshBinding> _liveRefreshBindings =
      <DoctypeLiveRefreshBinding>[];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _companyController = TextEditingController();
    _primaryFilterController = TextEditingController();
    _fromDateController = TextEditingController();
    _toDateController = TextEditingController();
    _viewsController = TextEditingController();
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
    _primaryFilterController.dispose();
    _fromDateController.dispose();
    _toDateController.dispose();
    _viewsController.dispose();
    super.dispose();
  }

  Future<void> _initializeReport() async {
    setState(() => _filtersLoading = true);
    final FrappeReportRemoteDataSource dataSource = ref.read(
      frappeReportRemoteDataSourceProvider,
    );

    try {
      final FrappeReportFilterSeed seed = await dataSource.fetchFilterSeed(
        _definition,
      );
      _companyController.text = seed.defaultCompany ?? '';
      final FrappeReportMetadata metadata = await dataSource
          .fetchReportMetadata(_definition.reportName);
      final FrappeReportFilterMetadata? primaryFilter = _pickPrimaryFilter(
        metadata.filters,
      );
      final FrappeReportFilterMetadata? viewsFilter = _pickViewsFilter(
        metadata.filters,
        primaryFilter,
      );
      final List<String> primaryOptions = await _loadFilterOptions(
        dataSource,
        primaryFilter,
      );
      final List<String> viewOptions = _parseSelectOptions(viewsFilter);

      if (!mounted) {
        return;
      }

      _primaryFilter = primaryFilter;
      _viewsFilter = viewsFilter;
      _companyOptions = seed.companyOptions;
      _primaryFilterOptions = primaryOptions;
      _viewsOptions = viewOptions;

      _fromDateController.text = AppDateFormat.formatDisplayDate(
        seed.defaultFromDate,
      );
      _toDateController.text = AppDateFormat.formatDisplayDate(
        seed.defaultToDate,
      );
      _primarySelectedValues = _resolveInitialFilterValues(primaryFilter);
      _primaryFilterController.text = _primarySelectedValues.join(', ');
      _viewsController.text = _resolveInitialFilterValue(viewsFilter);

      setState(() => _filtersLoading = false);
      if (_missingRequiredFilterMessage() == null) {
        await _loadReport();
      } else {
        setState(() {
          _validationMessage = _missingRequiredFilterMessage();
        });
      }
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

  Future<List<String>> _loadFilterOptions(
    FrappeReportRemoteDataSource dataSource,
    FrappeReportFilterMetadata? filter,
  ) async {
    if (filter == null) {
      return const <String>[];
    }
    final String fieldType = (filter.fieldtype ?? '').trim().toLowerCase();
    if (fieldType == 'select') {
      return _parseSelectOptions(filter);
    }
    final String options = (filter.options ?? '').trim();
    if ((fieldType == 'link' || fieldType == 'multiselectlist') &&
        options.isNotEmpty) {
      return dataSource.fetchLinkOptions(
        reportName: _definition.reportName,
        doctype: options,
        company: _companyController.text.trim(),
      );
    }
    return const <String>[];
  }

  FrappeReportFilterMetadata? _pickPrimaryFilter(
    List<FrappeReportFilterMetadata> filters,
  ) {
    final List<FrappeReportFilterMetadata> extras = filters
        .where((FrappeReportFilterMetadata filter) {
          final String key = filter.fieldname.trim().toLowerCase();
          return !_isBaseFilterKey(key) && !filter.hidden;
        })
        .toList(growable: false);
    for (final String preferredKey in <String>[
      'mode_of_payment',
      'account',
      'paid_from',
      'paid_to',
      'payment_type',
    ]) {
      for (final FrappeReportFilterMetadata filter in extras) {
        if (filter.fieldname.trim().toLowerCase() == preferredKey) {
          return filter;
        }
      }
    }
    for (final FrappeReportFilterMetadata filter in extras) {
      final String fieldType = (filter.fieldtype ?? '').trim().toLowerCase();
      if (fieldType == 'link' || fieldType == 'select' || fieldType == 'data') {
        return filter;
      }
    }
    return null;
  }

  FrappeReportFilterMetadata? _pickViewsFilter(
    List<FrappeReportFilterMetadata> filters,
    FrappeReportFilterMetadata? primaryFilter,
  ) {
    final String primaryFieldName =
        primaryFilter?.fieldname.trim().toLowerCase() ?? '';
    final List<FrappeReportFilterMetadata> extras = filters
        .where((FrappeReportFilterMetadata filter) {
          final String key = filter.fieldname.trim().toLowerCase();
          return !_isBaseFilterKey(key) &&
              key != primaryFieldName &&
              !filter.hidden;
        })
        .toList(growable: false);
    for (final String preferredKey in <String>['views', 'view']) {
      for (final FrappeReportFilterMetadata filter in extras) {
        if (filter.fieldname.trim().toLowerCase() == preferredKey) {
          return filter;
        }
      }
    }
    for (final FrappeReportFilterMetadata filter in extras) {
      if ((filter.fieldtype ?? '').trim().toLowerCase() == 'select') {
        return filter;
      }
    }
    return null;
  }

  bool _isBaseFilterKey(String key) {
    return key == 'company' || key == 'from_date' || key == 'to_date';
  }

  List<String> _parseSelectOptions(FrappeReportFilterMetadata? filter) {
    final String options = (filter?.options ?? '').trim();
    if (options.isEmpty) {
      return const <String>[];
    }
    return options
        .split(RegExp(r'[\r\n]+'))
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
  }

  String _resolveInitialFilterValue(FrappeReportFilterMetadata? filter) {
    final dynamic defaultValue = filter?.defaultValue;
    if (defaultValue == null) {
      return '';
    }
    final String text = defaultValue.toString().trim();
    return text;
  }

  List<String> _resolveInitialFilterValues(FrappeReportFilterMetadata? filter) {
    final String fieldType = (filter?.fieldtype ?? '').trim().toLowerCase();
    if (fieldType != 'multiselectlist') {
      final String text = _resolveInitialFilterValue(filter);
      return text.isEmpty ? const <String>[] : <String>[text];
    }
    final dynamic defaultValue = filter?.defaultValue;
    if (defaultValue is List) {
      return defaultValue
          .map((dynamic value) => value.toString().trim())
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    }
    final String text = _resolveInitialFilterValue(filter);
    if (text.isEmpty) {
      return const <String>[];
    }
    return text
        .split(',')
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
  }

  Map<String, dynamic> _buildFilters() {
    return <String, dynamic>{
      if (_companyController.text.trim().isNotEmpty)
        'company': _companyController.text.trim(),
      if (_fromDateController.text.trim().isNotEmpty)
        'from_date': AppDateFormat.toServerDateString(
          _fromDateController.text.trim(),
          fallback: _fromDateController.text.trim(),
        ),
      if (_toDateController.text.trim().isNotEmpty)
        'to_date': AppDateFormat.toServerDateString(
          _toDateController.text.trim(),
          fallback: _toDateController.text.trim(),
        ),
      if (_primaryFilter != null &&
          _primarySelectedValues.isNotEmpty &&
          _isMultiSelectField(_primaryFilter))
        _primaryFilter!.fieldname: _primarySelectedValues,
      if (_primaryFilter != null &&
          _primaryFilterController.text.trim().isNotEmpty &&
          !_isMultiSelectField(_primaryFilter))
        _primaryFilter!.fieldname: _primaryFilterController.text.trim(),
      if (_viewsFilter != null && _viewsController.text.trim().isNotEmpty)
        _viewsFilter!.fieldname: _viewsController.text.trim(),
    };
  }

  Future<void> _loadReport({bool forceRefresh = false}) async {
    final String? requiredMessage = _missingRequiredFilterMessage();
    if (requiredMessage != null) {
      if (mounted) {
        setState(() {
          _validationMessage = requiredMessage;
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _validationMessage = null;
      });
    }
    await ref
        .read(frappeReportControllerProvider(_definition.slug).notifier)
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
            title: l10n.reportTitleForDefinition(_definition),
            reportName: _definition.reportName,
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
            title: l10n.reportTitleForDefinition(_definition),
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
            final String value = _formatCellValue(
              result.columns[columnIndex],
              row[columnIndex],
            ).toLowerCase();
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
      frappeReportControllerProvider(_definition.slug),
    );
    final String localizedTitle = l10n.reportTitleForDefinition(_definition);

    return Column(
      children: <Widget>[
        _buildHeader(context, state),
        _buildFiltersPanel(context),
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
            onRefresh: () => _loadReport(forceRefresh: true),
            child: _buildBody(context, state),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, FrappeReportState state) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool showSpinner =
        _filtersLoading || state.status == FrappeReportStatus.loading;
    final bool canExport =
        (state.result?.rows.isNotEmpty ?? false) && !_exporting;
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
              l10n.reportTitleForDefinition(_definition),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          refreshButton,
          exportMenuButton,
        ],
      ),
    );
  }

  Widget _buildFiltersPanel(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: AppSearchableMenuField(
                  controller: _companyController,
                  hintText: l10n.companyLabel,
                  options: _companyOptions,
                  onSelected: (_) => _handleCompanySelected(),
                ),
              ),
              if (_primaryFilter != null) const SizedBox(width: 10),
              if (_primaryFilter != null)
                Expanded(child: _buildPrimaryFilterField()),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _buildDateField(
                  controller: _fromDateController,
                  label: l10n.fromDateLabel,
                  onTap: () => _pickDate(_fromDateController),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDateField(
                  controller: _toDateController,
                  label: l10n.toDateLabel,
                  onTap: () => _pickDate(_toDateController),
                ),
              ),
              if (_viewsFilter != null) const SizedBox(width: 10),
              if (_viewsFilter != null)
                Expanded(child: _buildViewsFilterField()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryFilterField() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String label = _resolveFilterLabel(_primaryFilter, l10n);
    if (_isMultiSelectField(_primaryFilter)) {
      return AppHoverClearTextField(
        controller: _primaryFilterController,
        readOnly: true,
        onTap: _openPrimaryMultiSelectPicker,
        decoration: InputDecoration(
          hintText: label,
          suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
        ),
      );
    }
    if (_primaryFilterOptions.isNotEmpty) {
      return AppSearchableMenuField(
        controller: _primaryFilterController,
        hintText: label,
        options: _primaryFilterOptions,
        onSelected: (_) => _loadReport(forceRefresh: true),
      );
    }
    return AppHoverClearTextField(
      controller: _primaryFilterController,
      decoration: InputDecoration(hintText: label),
      onChanged: (_) => setState(() {}),
      onEditingComplete: () => _loadReport(forceRefresh: true),
    );
  }

  Widget _buildViewsFilterField() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String label = _resolveFilterLabel(_viewsFilter, l10n);
    if (_viewsOptions.isNotEmpty) {
      return AppSearchableMenuField(
        controller: _viewsController,
        hintText: label,
        options: _viewsOptions,
        onSelected: (_) => _loadReport(forceRefresh: true),
      );
    }
    return AppHoverClearTextField(
      controller: _viewsController,
      decoration: InputDecoration(hintText: label),
      onChanged: (_) => setState(() {}),
      onEditingComplete: () => _loadReport(forceRefresh: true),
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    required VoidCallback onTap,
  }) {
    return AppHoverClearTextField(
      controller: controller,
      readOnly: true,
      onTap: onTap,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_today_outlined),
      ),
    );
  }

  Widget _buildBody(BuildContext context, FrappeReportState state) {
    final FrappeReportResult? result = state.result;
    final String? validationMessage = _validationMessage;
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    if ((_filtersLoading || state.status == FrappeReportStatus.loading) &&
        result == null) {
      return const ReportEmptyState(child: CircularProgressIndicator());
    }

    if (validationMessage != null) {
      return ReportEmptyState(child: Text(validationMessage));
    }

    if (state.status == FrappeReportStatus.error && result == null) {
      final String message =
          state.errorMessage ?? l10n.unableToLoadReportMessage;
      return ReportEmptyState(
        child: AppRetryState(
          title: l10n.unableToLoadReportLabel,
          message: message,
          onRetry: () => _loadReport(forceRefresh: true),
        ),
      );
    }

    if (result == null) {
      return ReportEmptyState(
        child: Text(l10n.noReportDataAvailableYetLabel),
      );
    }

    final List<List<dynamic>> filteredRows = _filteredRows(result);
    final bool hasRows = filteredRows.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
      child: Column(
        children: <Widget>[
          if (result.summary.isNotEmpty) ...<Widget>[
            _buildSummaryCards(context, result.summary),
            const SizedBox(height: 12),
          ],
          if (result.statusMessage case final String message)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.localizedReportStatusMessage(_sanitizeMessage(message)),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Expanded(
            child: hasRows
                ? ReportTableView(
                    columns: _localizedColumns(l10n, result.columns),
                    rows: filteredRows,
                    formatValue: _formatValue,
                    formatCell: _formatCellValue,
                    columnWidth: 138,
                    horizontalPadding: 10,
                  )
                : ReportEmptyState(
                    child: Text(
                      _searchController.text.trim().isEmpty
                          ? l10n.localizedReportStatusMessage(
                              _sanitizeMessage(
                                result.statusMessage ?? l10n.noDataFoundLabel,
                              ),
                            )
                          : l10n.noRowsMatchSearchLabel,
                    ),
                  ),
          ),
        ],
      ),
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

  Widget _buildSummaryCards(
    BuildContext context,
    List<FrappeReportSummaryItem> summary,
  ) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < 600) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: summary
                  .map(
                    (FrappeReportSummaryItem item) => Padding(
                      padding: EdgeInsets.only(
                        right: identical(item, summary.last) ? 0 : 10,
                      ),
                      child: SizedBox(
                        width: 180,
                        child: _SummaryCard(
                          label: item.label,
                          value: _formatValue(item.value),
                          color: _summaryColor(context, item.indicator),
                          compact: true,
                        ),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          );
        }

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: summary
              .map((FrappeReportSummaryItem item) {
                final double width = constraints.maxWidth >= 900
                    ? (constraints.maxWidth - 30) / 4
                    : constraints.maxWidth >= 600
                    ? (constraints.maxWidth - 10) / 2
                    : constraints.maxWidth;
                return SizedBox(
                  width: width,
                  child: _SummaryCard(
                    label: item.label,
                    value: _formatValue(item.value),
                    color: _summaryColor(context, item.indicator),
                    compact: false,
                  ),
                );
              })
              .toList(growable: false),
        );
      },
    );
  }

  Color _summaryColor(BuildContext context, String? indicator) {
    final BcnThemePalette palette = Theme.of(context).bcnPalette;
    switch ((indicator ?? '').trim().toLowerCase()) {
      case 'green':
        return palette.success;
      case 'red':
        return palette.errorTone;
      case 'orange':
      case 'yellow':
        return palette.warning;
      case 'blue':
        return Theme.of(context).colorScheme.primary;
      default:
        return Theme.of(context).colorScheme.onSurface;
    }
  }

  String _formatCellValue(FrappeReportColumn column, dynamic value) {
    if (_looksLikeDateColumn(column)) {
      final String text = value?.toString().trim() ?? '';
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
        fieldName == 'to_date';
  }

  bool _isMultiSelectField(FrappeReportFilterMetadata? filter) {
    return (filter?.fieldtype ?? '').trim().toLowerCase() == 'multiselectlist';
  }

  String? _missingRequiredFilterMessage() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (_primaryFilter == null || !_primaryFilter!.required) {
      return null;
    }
    if (_isMultiSelectField(_primaryFilter)) {
      if (_primarySelectedValues.isNotEmpty) {
        return null;
      }
    } else if (_primaryFilterController.text.trim().isNotEmpty) {
      return null;
    }
    final String label = _resolveFilterLabel(_primaryFilter, l10n);
    final String fallback = label.trim().isEmpty ? l10n.requiredFilterLabel : label;
    return l10n.pleaseSelect(fallback);
  }

  String _resolveFilterLabel(
    FrappeReportFilterMetadata? filter,
    AppLocalizations l10n,
  ) {
    if (filter == null) {
      return l10n.filterLabel;
    }
    final String fallback = filter.label.trim().isEmpty
        ? l10n.filterLabel
        : filter.label.trim();
    return l10n.localizedReportFilterLabel(
      fieldname: filter.fieldname,
      fallback: fallback,
    );
  }

  Future<void> _handleCompanySelected() async {
    _primarySelectedValues = const <String>[];
    _primaryFilterController.clear();
    setState(() {});
    if (_primaryFilter != null) {
      final List<String> options = await _loadFilterOptions(
        ref.read(frappeReportRemoteDataSourceProvider),
        _primaryFilter,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _primaryFilterOptions = options;
        _validationMessage = _missingRequiredFilterMessage();
      });
    }
  }

  Future<void> _openPrimaryMultiSelectPicker() async {
    if (_primaryFilter == null) {
      return;
    }
    final List<String>? selected = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return _MultiSelectSheet(
          title: _resolveFilterLabel(_primaryFilter, AppLocalizations.of(context)!),
          options: _primaryFilterOptions,
          selectedValues: _primarySelectedValues,
        );
      },
    );
    if (selected == null || !mounted) {
      return;
    }
    _primarySelectedValues = selected;
    _primaryFilterController.text = selected.join(', ');
    setState(() {
      _validationMessage = _missingRequiredFilterMessage();
    });
    await _loadReport(forceRefresh: true);
  }

  String _sanitizeMessage(String value) {
    String text = value.trim();
    if (text.isEmpty) {
      return text;
    }
    text = text.replaceAllMapped(
      RegExp(r'<a\b[^>]*>(.*?)</a>', caseSensitive: false, dotAll: true),
      (Match match) => ' ${match.group(1) ?? ''} ',
    );
    text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = text
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
    required this.compact,
  });

  final String label;
  final String value;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 16,
        vertical: compact ? 14 : 18,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: compact ? 14 : null,
            ),
          ),
          SizedBox(height: compact ? 8 : 10),
          Text(
            value,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 23 : null,
            ),
          ),
        ],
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
                  onPressed: () => setState(
                    () => _selected..clear()..addAll(widget.options),
                  ),
                  child: Text(l10n.selectAllLabel),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(const <String>[]),
                  child: Text(l10n.clearLabel),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: widget.options.isEmpty
                  ? Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(l10n.noOptionsAvailableLabel),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: widget.options
                          .map((String option) {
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
                          })
                          .toList(growable: false),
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
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_selected.toList(growable: false)),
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
