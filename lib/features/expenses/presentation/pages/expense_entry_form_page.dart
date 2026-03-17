import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../controllers/expense_entries_controller.dart';
import '../controllers/expense_api_providers.dart';

final Map<String, DateTime> _recentlySubmittedExpenseEntries =
    <String, DateTime>{};

class ExpenseEntryFormPage extends ConsumerStatefulWidget {
  const ExpenseEntryFormPage({
    super.key,
    this.expenseEntryId,
    this.readOnly = false,
    this.initialDocument,
  });

  final String? expenseEntryId;
  final bool readOnly;
  final Map<String, dynamic>? initialDocument;

  bool get isCreate => expenseEntryId == null;
  bool get isEdit => expenseEntryId != null && !readOnly;
  bool get isView => expenseEntryId != null && readOnly;

  @override
  ConsumerState<ExpenseEntryFormPage> createState() =>
      _ExpenseEntryFormPageState();
}

class _ExpenseEntryFormPageState extends ConsumerState<ExpenseEntryFormPage> {
  static const String _doctype = 'BCN Expense Entry';
  static const String _doctypePath = '/api/resource/BCN Expense Entry';
  static const String _doctypeMetaPath =
      '/api/resource/DocType/BCN Expense Entry';
  static const List<String> _amountCandidates = <String>[
    'amount',
    'expense_amount',
    'total_amount',
    'paid_amount',
  ];
  static const List<String> _currencyCandidates = <String>['currency'];
  static const List<String> _dateCandidates = <String>[
    'entry_date',
    'posting_date',
    'expense_date',
    'date',
  ];
  static const List<String> _expenseTypeCandidates = <String>[
    'expense_type',
    'bcn_expense_type',
    'type',
  ];
  static const List<String> _paymentModeCandidates = <String>[
    'mode_of_payment',
    'payment_mode',
  ];
  static const List<String> _remarkCandidates = <String>[
    'remark',
    'remarks',
    'description',
    'note',
    'notes',
  ];

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _remarkController = TextEditingController();
  final DateFormat _longDateFormat = DateFormat('MMM d, yyyy');
  final DateFormat _serverDateFormat = DateFormat('yyyy-MM-dd');

  bool _loading = true;
  bool _busy = false;
  bool _forceReadOnly = false;
  String? _errorMessage;
  _ExpenseEntryFieldMap? _fieldMap;
  String? _currentId;
  String _status = 'Draft';
  int _docstatus = 0;
  DateTime _selectedDate = DateTime.now();
  String? _selectedCurrency;
  String? _selectedExpenseType;
  String? _selectedPaymentMode;
  List<_SelectableFieldOption> _currencyOptions =
      const <_SelectableFieldOption>[];
  List<_SelectableFieldOption> _expenseTypeOptions =
      const <_SelectableFieldOption>[];
  List<_SelectableFieldOption> _paymentModeOptions =
      const <_SelectableFieldOption>[];

  FrappeApiClient get _apiClient => ref.read(expenseApiClientProvider);

  bool get _isReadOnlyDocument =>
      widget.readOnly || _forceReadOnly || _docstatus != 0;

  bool get _isDraft => _docstatus == 0;

  bool get _canCreate => AppPermissionResolver.can(
    ref.read(authControllerProvider).session,
    AppModule.expenseEntries,
    PermissionAction.create,
  );

  bool get _canWrite => AppPermissionResolver.can(
    ref.read(authControllerProvider).session,
    AppModule.expenseEntries,
    PermissionAction.write,
  );

  bool get _canRead => AppPermissionResolver.can(
    ref.read(authControllerProvider).session,
    AppModule.expenseEntries,
    PermissionAction.read,
  );

  bool get _canSubmit => AppPermissionResolver.can(
    ref.read(authControllerProvider).session,
    AppModule.expenseEntries,
    PermissionAction.submit,
  );

  bool get _canSaveAction {
    if (_isReadOnlyDocument || _busy || _fieldMap == null) {
      return false;
    }
    return widget.isCreate ? _canCreate : _canWrite;
  }

  bool get _canSubmitAction {
    return !_isReadOnlyDocument &&
        _currentId != null &&
        _isDraft &&
        _canSubmit &&
        _fieldMap != null &&
        !_busy;
  }

  String get _screenTitle {
    if (_currentId == null && !widget.readOnly) {
      return 'Expense Entry Add';
    }
    return 'Expense Entry';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void didUpdateWidget(covariant ExpenseEntryFormPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool routeChanged =
        oldWidget.expenseEntryId != widget.expenseEntryId ||
        oldWidget.readOnly != widget.readOnly;
    if (!routeChanged) {
      return;
    }

    _resetForRouteChange();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _amountController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  void _resetForRouteChange() {
    _loading = true;
    _busy = false;
    _errorMessage = null;
    _currentId = widget.expenseEntryId;
    _status = 'Draft';
    _docstatus = 0;
    _forceReadOnly = false;
    _selectedDate = DateTime.now();
    _amountController.clear();
    _remarkController.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (!_canRead && !_canCreate) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'You do not have permission to access expense entries.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_fieldMap == null) {
      return AppLoadErrorReporter(
        message: _errorMessage ?? 'Failed to load expense entry form.',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  _errorMessage ?? 'Failed to load expense entry form.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _initialize,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final BcnThemePalette palette = theme.bcnPalette;
    final _StatusTone statusTone = _statusToneFor(theme, _status);
    final bool showMenuButton = widget.isCreate;

    return AppLoadErrorReporter(
      message: _errorMessage ?? '',
      child: Container(
        color: scheme.surfaceContainer,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Builder(
                      builder: (BuildContext context) => IconButton(
                        onPressed: _busy
                            ? null
                            : () {
                                if (showMenuButton) {
                                  final ScaffoldState? scaffold =
                                      Scaffold.maybeOf(context);
                                  if (scaffold != null && scaffold.hasDrawer) {
                                    scaffold.openDrawer();
                                    return;
                                  }
                                }
                                context.go('/expense-entries');
                              },
                        icon: Icon(
                          showMenuButton
                              ? Icons.menu_rounded
                              : Icons.arrow_back_rounded,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _screenTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (_canSubmitAction)
                      _HeaderActionChip(
                        label: _busy ? '...' : 'Submit',
                        selected: false,
                        onTap: _busy ? null : _handleSubmit,
                      ),
                    if (_canSaveAction) ...<Widget>[
                      if (_canSubmitAction) const SizedBox(width: 8),
                      _HeaderActionChip(
                        label: _busy ? 'Saving' : 'Save',
                        selected: true,
                        onTap: _busy ? null : _handleSave,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    if (_currentId != null)
                      _MetaPill(
                        label: _currentId!,
                        foreground: scheme.onSurface,
                        background: scheme.surface,
                      ),
                    _MetaPill(
                      label: _status,
                      foreground: statusTone.foreground,
                      background: statusTone.background,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionTitle(title: 'Amount'),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: _isReadOnlyDocument
                        ? null
                        : () => _openPicker(_PickerKind.currency),
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            _selectedCurrency?.trim().isNotEmpty == true
                                ? _selectedCurrency!
                                : 'Currency',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.swap_horiz_rounded,
                            color: scheme.primary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: palette.navigation,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _isReadOnlyDocument
                      ? Text(
                          _amountController.text.trim().isEmpty
                              ? NumberDisplay.amount(0)
                              : _formattedAmountDisplay,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: palette.onNavigation,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : Theme(
                          data: theme.copyWith(
                            inputDecorationTheme: const InputDecorationTheme(
                              filled: false,
                              fillColor: Colors.transparent,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              isCollapsed: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          child: TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            cursorColor: palette.onNavigation,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: palette.onNavigation,
                              fontWeight: FontWeight.w800,
                            ),
                            decoration: const InputDecoration(
                              filled: false,
                              fillColor: Colors.transparent,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              isCollapsed: true,
                              contentPadding: EdgeInsets.zero,
                              hintText: '0.00',
                              hintStyle: TextStyle(color: Colors.white70),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: 'Date'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    _DateChip(
                      label: _longDateFormat.format(_selectedDate),
                      icon: Icons.calendar_month_outlined,
                      selected: false,
                      onTap: _isReadOnlyDocument ? null : _pickDate,
                    ),
                    _DateChip(
                      label: 'Yesterday',
                      selected: _isSameDay(
                        _selectedDate,
                        DateTime.now().subtract(const Duration(days: 1)),
                      ),
                      onTap: _isReadOnlyDocument
                          ? null
                          : () => setState(() {
                              _selectedDate = DateTime.now().subtract(
                                const Duration(days: 1),
                              );
                            }),
                    ),
                    _DateChip(
                      label: 'Today',
                      selected: _isSameDay(_selectedDate, DateTime.now()),
                      onTap: _isReadOnlyDocument
                          ? null
                          : () => setState(() {
                              _selectedDate = DateTime.now();
                            }),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: 'Expense Type'),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _expenseTypeOptions.isEmpty
                        ? <Widget>[
                            Text(
                              'No expense types available.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ]
                        : _expenseTypeOptions
                              .map(
                                (_SelectableFieldOption option) => Padding(
                                  padding: const EdgeInsets.only(right: 14),
                                  child: _ExpenseTypeBubble(
                                    option: option,
                                    selected:
                                        option.value == _selectedExpenseType,
                                    icon: _iconForExpenseType(option.label),
                                    readOnly: _isReadOnlyDocument,
                                    onTap: () => setState(() {
                                      _selectedExpenseType = option.value;
                                    }),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                  ),
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: 'Mode of Payment'),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _paymentModeOptions.isEmpty
                        ? <Widget>[
                            Text(
                              'No payment modes available.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ]
                        : _paymentModeOptions
                              .map(
                                (_SelectableFieldOption option) => Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: _PaymentChip(
                                    option: option,
                                    selected:
                                        option.value == _selectedPaymentMode,
                                    icon: _iconForPaymentMode(option.label),
                                    readOnly: _isReadOnlyDocument,
                                    onTap: () => setState(() {
                                      _selectedPaymentMode = option.value;
                                    }),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                  ),
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: 'Remark'),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _SquareIconButton(
                      icon: Icons.camera_alt_outlined,
                      onTap: () => context.showAppInfo(
                        'Image capture is not connected for expense entries.',
                      ),
                    ),
                    const SizedBox(width: 12),
                    _SquareIconButton(
                      icon: Icons.mic_none_rounded,
                      onTap: () => context.showAppInfo(
                        'Voice input is not connected for expense entries.',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: _isReadOnlyDocument
                            ? Text(
                                _remarkController.text.trim().isEmpty
                                    ? '-'
                                    : _remarkController.text.trim(),
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                  height: 1.3,
                                ),
                              )
                            : Theme(
                                data: theme.copyWith(
                                  inputDecorationTheme: const InputDecorationTheme(
                                    filled: false,
                                    fillColor: Colors.transparent,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    disabledBorder: InputBorder.none,
                                    errorBorder: InputBorder.none,
                                    focusedErrorBorder: InputBorder.none,
                                    isCollapsed: true,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                                child: TextField(
                                  controller: _remarkController,
                                  minLines: 1,
                                  maxLines: 2,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                    height: 1.3,
                                  ),
                                  decoration: InputDecoration(
                                    filled: false,
                                    fillColor: Colors.transparent,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    disabledBorder: InputBorder.none,
                                    errorBorder: InputBorder.none,
                                    focusedErrorBorder: InputBorder.none,
                                    isCollapsed: true,
                                    contentPadding: EdgeInsets.zero,
                                    hintText: 'Write a remark',
                                    hintStyle: theme.textTheme.bodyLarge
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant
                                              .withValues(alpha: 0.7),
                                        ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _initialize() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    _ExpenseEntryFieldMap fieldMap = _fallbackFieldMap();
    _ExpenseEntrySelectableOptions options = _fallbackSelectableOptions();

    try {
      try {
        final List<_ExpenseFieldMeta> metas = await _fetchDoctypeFieldMeta();
        fieldMap = _resolveFieldMap(metas);
      } catch (_) {
        fieldMap = _fallbackFieldMap();
      }
      try {
        options = await _loadSelectableOptions(fieldMap);
      } catch (_) {
        options = _fallbackSelectableOptions();
      }
      final String username =
          ref.read(authControllerProvider).session?.username.trim() ?? '';
      String defaultCurrency = '';
      String defaultPaymentMode = '';

      if (widget.isCreate && username.isNotEmpty) {
        try {
          final defaultPosProfile = await ref
              .read(posProfilesControllerProvider.notifier)
              .getDefaultPosProfileForUser(username);
          if (defaultPosProfile != null) {
            defaultCurrency = defaultPosProfile.currency.trim();
            defaultPaymentMode = defaultPosProfile.modeOfPayment.trim();
          }
        } catch (_) {
          // Ignore missing POS Profile defaults and keep form-local defaults.
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _fieldMap = fieldMap;
        _currencyOptions = options.currency;
        _expenseTypeOptions = options.expenseTypes;
        _paymentModeOptions = options.paymentModes;
        _selectedCurrency = defaultCurrency.isNotEmpty
            ? _normalizeSelection(
                defaultCurrency,
                _currencyOptions,
                kind: _PickerKind.currency,
              )
            : _firstValueOrNull(_currencyOptions);
        _selectedExpenseType = _firstValueOrNull(_expenseTypeOptions);
        _selectedPaymentMode = defaultPaymentMode.isNotEmpty
            ? _normalizeSelection(
                defaultPaymentMode,
                _paymentModeOptions,
                kind: _PickerKind.paymentMode,
              )
            : _firstValueOrNull(_paymentModeOptions);
        _errorMessage = null;
      });

      if (widget.expenseEntryId != null) {
        final Map<String, dynamic>? initialDocument = _initialDocumentForRoute();
        if (initialDocument != null) {
          setState(() {
            _applyDocument(initialDocument);
          });
          if (_isSubmittedDocument(initialDocument)) {
            return;
          }
        }

        final Map<String, dynamic> document = await _fetchExpenseEntryForDisplay(
          widget.expenseEntryId!,
        );
        if (!mounted) {
          return;
        }
        setState(() {
          _applyDocument(document);
        });
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _fieldMap ??= fieldMap;
        _currencyOptions = _currencyOptions.isEmpty
            ? options.currency
            : _currencyOptions;
        _expenseTypeOptions = _expenseTypeOptions.isEmpty
            ? options.expenseTypes
            : _expenseTypeOptions;
        _paymentModeOptions = _paymentModeOptions.isEmpty
            ? options.paymentModes
            : _paymentModeOptions;
        _selectedCurrency ??= _firstValueOrNull(_currencyOptions);
        _selectedExpenseType ??= _firstValueOrNull(_expenseTypeOptions);
        _selectedPaymentMode ??= _firstValueOrNull(_paymentModeOptions);
        _errorMessage = _extractServerMessage(error) ??
            'Failed to load expense entry form.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<List<_ExpenseFieldMeta>> _fetchDoctypeFieldMeta() async {
    final Map<String, dynamic> response = await _apiClient.get(_doctypeMetaPath);
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final List<dynamic> rawFields =
        (data['fields'] as List<dynamic>?) ?? const <dynamic>[];
    return rawFields.whereType<Map<String, dynamic>>().map((Map<String, dynamic> rawField) {
      return _ExpenseFieldMeta(
        fieldName: (rawField['fieldname'] as String? ?? '').trim(),
        fieldType: (rawField['fieldtype'] as String? ?? '').trim(),
        options: (rawField['options'] as String? ?? '').trim(),
      );
    }).where((_ExpenseFieldMeta meta) => meta.fieldName.isNotEmpty).toList(
      growable: false,
    );
  }

  _ExpenseEntryFieldMap _resolveFieldMap(List<_ExpenseFieldMeta> metas) {
    final String amountField = _pickFieldName(metas, _amountCandidates);
    final String currencyField = _pickFieldName(metas, _currencyCandidates);
    final String dateField = _pickFieldName(metas, _dateCandidates);
    final String expenseTypeField = _pickFieldName(
      metas,
      _expenseTypeCandidates,
    );
    final String paymentModeField = _pickFieldName(
      metas,
      _paymentModeCandidates,
    );
    final String? remarkField = _pickOptionalFieldName(metas, _remarkCandidates);

    return _ExpenseEntryFieldMap(
      amountField: amountField,
      currencyField: currencyField,
      dateField: dateField,
      expenseTypeField: expenseTypeField,
      paymentModeField: paymentModeField,
      remarkField: remarkField,
      currencyMeta: _pickMeta(metas, currencyField),
      expenseTypeMeta: _pickMeta(metas, expenseTypeField),
      paymentModeMeta: _pickMeta(metas, paymentModeField),
    );
  }

  Future<_ExpenseEntrySelectableOptions> _loadSelectableOptions(
    _ExpenseEntryFieldMap fieldMap,
  ) async {
    final List<_SelectableFieldOption> currency = await _loadCurrencyOptions(
      fieldMap.currencyMeta,
    );
    final List<_SelectableFieldOption> expenseTypes =
        await _loadExpenseTypeOptions(fieldMap.expenseTypeMeta);
    final List<_SelectableFieldOption> paymentModes =
        await _loadPaymentModeOptions(fieldMap.paymentModeMeta);
    return _ExpenseEntrySelectableOptions(
      currency: currency,
      expenseTypes: expenseTypes,
      paymentModes: paymentModes,
    );
  }

  _ExpenseEntrySelectableOptions _fallbackSelectableOptions() {
    return const _ExpenseEntrySelectableOptions(
      currency: <_SelectableFieldOption>[
        _SelectableFieldOption(value: 'MMK', label: 'MMK'),
      ],
      expenseTypes: <_SelectableFieldOption>[],
      paymentModes: <_SelectableFieldOption>[],
    );
  }

  Future<List<_SelectableFieldOption>> _loadCurrencyOptions(
    _ExpenseFieldMeta? meta,
  ) async {
    if (meta != null && meta.fieldType.toLowerCase() == 'select') {
      final List<_SelectableFieldOption> selectOptions = _parseSelectOptions(
        meta.options,
      );
      if (selectOptions.isNotEmpty) {
        return selectOptions;
      }
    }

    final List<_SelectableFieldOption> options = await _fetchKnownDoctypeOptions(
      doctype: 'Currency',
      fieldSets: const <List<String>>[
        <String>['name', 'enabled'],
        <String>['name'],
      ],
      labelFields: const <String>['name'],
      includeWhen: (Map<String, dynamic> row) {
        final dynamic enabled = row['enabled'];
        if (enabled == null) {
          return true;
        }
        return _toBool(enabled);
      },
    );
    if (options.isNotEmpty) {
      return options;
    }
    return const <_SelectableFieldOption>[
      _SelectableFieldOption(value: 'MMK', label: 'MMK'),
    ];
  }

  Future<List<_SelectableFieldOption>> _loadExpenseTypeOptions(
    _ExpenseFieldMeta? meta,
  ) async {
    if (meta != null && meta.fieldType.toLowerCase() == 'select') {
      final List<_SelectableFieldOption> selectOptions = _parseSelectOptions(
        meta.options,
      );
      if (selectOptions.isNotEmpty) {
        return selectOptions;
      }
    }

    return _fetchKnownDoctypeOptions(
      doctype: 'BCN Expense Type',
      fieldSets: const <List<String>>[
        <String>['name', 'expense_type', 'disabled'],
        <String>['name', 'expense_type'],
        <String>['name'],
      ],
      labelFields: const <String>['expense_type', 'name'],
      includeWhen: (Map<String, dynamic> row) => !_toBool(row['disabled']),
    );
  }

  Future<List<_SelectableFieldOption>> _loadPaymentModeOptions(
    _ExpenseFieldMeta? meta,
  ) async {
    if (meta != null && meta.fieldType.toLowerCase() == 'select') {
      final List<_SelectableFieldOption> selectOptions = _parseSelectOptions(
        meta.options,
      );
      if (selectOptions.isNotEmpty) {
        return selectOptions;
      }
    }

    return _fetchKnownDoctypeOptions(
      doctype: 'Mode of Payment',
      fieldSets: const <List<String>>[
        <String>['name', 'mode_of_payment', 'enabled'],
        <String>['name', 'mode_of_payment'],
        <String>['name'],
      ],
      labelFields: const <String>['mode_of_payment', 'name'],
      includeWhen: (Map<String, dynamic> row) {
        final dynamic enabled = row['enabled'];
        if (enabled == null) {
          return true;
        }
        return _toBool(enabled);
      },
    );
  }

  List<_SelectableFieldOption> _parseSelectOptions(String rawOptions) {
    return rawOptions
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .map(
          (String value) => _SelectableFieldOption(value: value, label: value),
        )
        .toList(growable: false);
  }

  Future<List<_SelectableFieldOption>> _fetchKnownDoctypeOptions({
    required String doctype,
    required List<List<String>> fieldSets,
    required List<String> labelFields,
    required bool Function(Map<String, dynamic> row) includeWhen,
  }) async {
    Object? lastError;

    for (final List<String> fieldSet in fieldSets) {
      try {
        final Map<String, dynamic> response = await _apiClient.get(
          '/api/resource/${Uri.encodeComponent(doctype)}',
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(fieldSet),
            'order_by': 'modified desc',
            'limit_page_length': 200,
          },
        );
        final List<dynamic> data =
            (response['data'] as List<dynamic>?) ?? const <dynamic>[];
        final List<_SelectableFieldOption> options = data
            .whereType<Map<String, dynamic>>()
            .where(includeWhen)
            .map((Map<String, dynamic> row) {
              final String value = (row['name'] as String? ?? '').trim();
              if (value.isEmpty) {
                return null;
              }
              String label = value;
              for (final String field in labelFields) {
                final String candidate = (row[field] as String? ?? '').trim();
                if (candidate.isNotEmpty) {
                  label = candidate;
                  break;
                }
              }
              return _SelectableFieldOption(value: value, label: label);
            })
            .whereType<_SelectableFieldOption>()
            .toList(growable: false);
        if (options.isNotEmpty) {
          return options;
        }
      } catch (error) {
        lastError = error;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
    return const <_SelectableFieldOption>[];
  }

  bool _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final String normalized = value.trim().toLowerCase();
      return normalized == '1' ||
          normalized == 'true' ||
          normalized == 'yes' ||
          normalized == 'enabled';
    }
    return false;
  }

  _ExpenseEntryFieldMap _fallbackFieldMap() {
    return const _ExpenseEntryFieldMap(
      amountField: 'amount',
      currencyField: 'currency',
      dateField: 'entry_date',
      expenseTypeField: 'expense_type',
      paymentModeField: 'mode_of_payment',
      remarkField: 'remark',
      currencyMeta: _ExpenseFieldMeta(
        fieldName: 'currency',
        fieldType: 'Link',
        options: 'Currency',
      ),
      expenseTypeMeta: _ExpenseFieldMeta(
        fieldName: 'expense_type',
        fieldType: 'Link',
        options: 'BCN Expense Type',
      ),
      paymentModeMeta: _ExpenseFieldMeta(
        fieldName: 'mode_of_payment',
        fieldType: 'Link',
        options: 'Mode of Payment',
      ),
    );
  }

  Future<Map<String, dynamic>> _fetchExpenseEntryDocument(String id) async {
    final Map<String, dynamic> response = await _apiClient.get(
      '$_doctypePath/${Uri.encodeComponent(id)}',
    );
    return (response['data'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
  }

  Future<Map<String, dynamic>?> _fetchExpenseEntryStatusSnapshot(
    String id,
  ) async {
    final Map<String, dynamic> response = await _apiClient.get(
      _doctypePath,
      queryParameters: <String, dynamic>{
        'fields': jsonEncode(<String>['name', 'status', 'docstatus']),
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['name', '=', id],
        ]),
        'limit_page_length': 1,
      },
    );
    final List<dynamic> data =
        (response['data'] as List<dynamic>?) ?? const <dynamic>[];
    if (data.isEmpty || data.first is! Map<String, dynamic>) {
      return null;
    }
    return data.first as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _fetchExpenseEntryForDisplay(String id) async {
    final Map<String, dynamic> document = await _fetchExpenseEntryDocument(id);
    try {
      final Map<String, dynamic>? snapshot = await _fetchExpenseEntryStatusSnapshot(
        id,
      );
      if (snapshot == null) {
        return _applyRecentSubmittedOverride(id, document);
      }
      final Map<String, dynamic> merged = <String, dynamic>{
        ...document,
        if (snapshot['status'] != null) 'status': snapshot['status'],
        if (snapshot['docstatus'] != null) 'docstatus': snapshot['docstatus'],
      };
      return _applyRecentSubmittedOverride(id, merged);
    } catch (_) {
      return _applyRecentSubmittedOverride(id, document);
    }
  }

  Map<String, dynamic> _applyRecentSubmittedOverride(
    String id,
    Map<String, dynamic> document,
  ) {
    if (_isSubmittedDocument(document)) {
      _recentlySubmittedExpenseEntries.remove(id);
      return document;
    }

    final DateTime? submittedAt = _recentlySubmittedExpenseEntries[id];
    if (submittedAt == null) {
      return document;
    }

    final Duration age = DateTime.now().difference(submittedAt);
    if (age > const Duration(minutes: 1)) {
      _recentlySubmittedExpenseEntries.remove(id);
      return document;
    }

    return <String, dynamic>{
      ...document,
      'docstatus': 1,
      'status': 'Submitted',
    };
  }

  Map<String, dynamic>? _initialDocumentForRoute() {
    final Map<String, dynamic>? initialDocument = widget.initialDocument;
    final String routeId = (widget.expenseEntryId ?? '').trim();
    if (initialDocument == null || routeId.isEmpty) {
      return null;
    }

    final String documentId = (initialDocument['name'] as String? ?? '').trim();
    if (documentId != routeId) {
      return null;
    }

    return _applyRecentSubmittedOverride(routeId, initialDocument);
  }

  void _applyDocument(Map<String, dynamic> document) {
    final _ExpenseEntryFieldMap fieldMap = _fieldMap!;
    final String resolvedId =
        (document['name'] as String? ?? widget.expenseEntryId ?? '').trim();
    final Map<String, dynamic> effectiveDocument = resolvedId.isEmpty
        ? document
        : _applyRecentSubmittedOverride(resolvedId, document);

    _currentId = resolvedId;
    _docstatus = _toInt(effectiveDocument['docstatus']) ?? 0;
    _status = _resolveStatus(effectiveDocument);
    _selectedCurrency = _normalizeSelection(
      (effectiveDocument[fieldMap.currencyField] as String? ?? '').trim(),
      _currencyOptions,
      kind: _PickerKind.currency,
    );
    _selectedExpenseType = _normalizeSelection(
      (effectiveDocument[fieldMap.expenseTypeField] as String? ?? '').trim(),
      _expenseTypeOptions,
      kind: _PickerKind.expenseType,
    );
    _selectedPaymentMode = _normalizeSelection(
      (effectiveDocument[fieldMap.paymentModeField] as String? ?? '').trim(),
      _paymentModeOptions,
      kind: _PickerKind.paymentMode,
    );
    _selectedDate =
        _parseDate(effectiveDocument[fieldMap.dateField]) ?? DateTime.now();
    _amountController.text = _formatEditableAmount(
      _toDouble(effectiveDocument[fieldMap.amountField]) ?? 0,
    );
    _remarkController.text = fieldMap.remarkField == null
        ? ''
        : (effectiveDocument[fieldMap.remarkField] as String? ?? '').trim();
    _forceReadOnly = _docstatus != 0;
  }

  String _normalizeSelection(
    String value,
    List<_SelectableFieldOption> options, {
    required _PickerKind kind,
  }) {
    if (value.isEmpty) {
      return _firstValueOrNull(options) ?? '';
    }
    if (options.any((_SelectableFieldOption option) => option.value == value)) {
      return value;
    }
    final _SelectableFieldOption option = _SelectableFieldOption(
      value: value,
      label: value,
    );
    switch (kind) {
      case _PickerKind.currency:
        _currencyOptions = <_SelectableFieldOption>[..._currencyOptions, option];
      case _PickerKind.expenseType:
        _expenseTypeOptions = <_SelectableFieldOption>[
          ..._expenseTypeOptions,
          option,
        ];
      case _PickerKind.paymentMode:
        _paymentModeOptions = <_SelectableFieldOption>[
          ..._paymentModeOptions,
          option,
        ];
    }
    return value;
  }

  Future<void> _pickDate() async {
    final DateTime? result = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _selectedDate = result;
    });
  }

  Future<void> _openPicker(_PickerKind kind) async {
    if (_isReadOnlyDocument) {
      return;
    }

    final List<_SelectableFieldOption> options;
    final String title;
    final String? currentValue;
    switch (kind) {
      case _PickerKind.currency:
        options = _currencyOptions;
        title = 'Select Currency';
        currentValue = _selectedCurrency;
      case _PickerKind.expenseType:
        options = _expenseTypeOptions;
        title = 'Select Expense Type';
        currentValue = _selectedExpenseType;
      case _PickerKind.paymentMode:
        options = _paymentModeOptions;
        title = 'Select Mode of Payment';
        currentValue = _selectedPaymentMode;
    }

    final _SelectableFieldOption? picked =
        await showModalBottomSheet<_SelectableFieldOption>(
          context: context,
          showDragHandle: true,
          builder: (BuildContext context) {
            return SafeArea(
              child: Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: options.length,
                      itemBuilder: (BuildContext context, int index) {
                        final _SelectableFieldOption option = options[index];
                        final bool selected = option.value == currentValue;
                        return ListTile(
                          title: Text(option.label),
                          trailing: selected
                              ? Icon(
                                  Icons.check_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(option),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );

    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      switch (kind) {
        case _PickerKind.currency:
          _selectedCurrency = picked.value;
          break;
        case _PickerKind.expenseType:
          _selectedExpenseType = picked.value;
          break;
        case _PickerKind.paymentMode:
          _selectedPaymentMode = picked.value;
          break;
      }
    });
  }

  Future<void> _handleSave() async {
    final Failure? validationFailure = _validateForm();
    if (validationFailure != null) {
      context.showAppFailure(validationFailure);
      return;
    }
    await _persistDraft(showSuccess: true);
  }

  Future<void> _handleSubmit() async {
    final Failure? validationFailure = _validateForm();
    if (validationFailure != null) {
      context.showAppFailure(validationFailure);
      return;
    }

    final String? id = await _persistDraft(
      showSuccess: false,
      navigateOnCreate: false,
    );
    if (id == null || !mounted) {
      return;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      await _submitDraft(id);
      final Map<String, dynamic> submittedDocument =
          await _fetchExpenseEntryDocumentUntilSubmitted(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _applyDocument(submittedDocument);
      });
      _recentlySubmittedExpenseEntries[id] = DateTime.now();
      ref.read(expenseEntriesControllerProvider.notifier).markSubmitted(id);
      context.showAppSuccess('Expense entry submitted.');
      if (widget.isCreate && context.canPop()) {
        context.pop(true);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      final String message = _extractServerMessage(error) ??
          'Failed to submit expense entry.';
      setState(() {
        _errorMessage = message;
      });
      context.showAppError(message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<String?> _persistDraft({
    required bool showSuccess,
    bool navigateOnCreate = true,
  }) async {
    if (_fieldMap == null) {
      return null;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final Map<String, dynamic> payload = _buildPayload();
      String id = _currentId ?? '';

      if (widget.isCreate || _currentId == null) {
        final Map<String, dynamic> response = await _apiClient.post(
          _doctypePath,
          data: payload,
        );
        id = _extractDocumentId(response) ?? '';
      } else {
        await _apiClient.put(
          '$_doctypePath/${Uri.encodeComponent(_currentId!)}',
          data: payload,
        );
        id = _currentId!;
      }

      if (id.isEmpty) {
        throw const ValidationFailure(message: 'Expense entry ID is missing.');
      }

      final Map<String, dynamic> document = await _fetchExpenseEntryForDisplay(id);
      if (!mounted) {
        return id;
      }

      setState(() {
        _applyDocument(document);
      });

      if (showSuccess) {
        context.showAppSuccess('Expense entry saved as draft.');
      }

      if (widget.isCreate && navigateOnCreate && context.canPop()) {
        context.pop(true);
      }
      return id;
    } catch (error) {
      if (!mounted) {
        return null;
      }
      final String message = _extractServerMessage(error) ??
          'Failed to save expense entry.';
      setState(() {
        _errorMessage = message;
      });
      context.showAppError(message);
      return null;
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _submitDraft(String id) async {
    try {
      await _apiClient.postRaw(
        '$_doctypePath/${Uri.encodeComponent(id)}',
        data: <String, dynamic>{'run_method': 'submit'},
      );
      final Map<String, dynamic> document = await _fetchExpenseEntryForDisplay(id);
      if (_isSubmittedDocument(document)) {
        return;
      }
    } on DioException catch (error) {
      final int? statusCode = error.response?.statusCode;
      final String payload = _toText(error.response?.data).toLowerCase();
      final bool shouldFallback =
          statusCode == 404 ||
          statusCode == 405 ||
          payload.contains('run_method') ||
          payload.contains('unknown method') ||
          payload.contains('not permitted in resource');
      if (!shouldFallback) {
        rethrow;
      }
    }

    final Map<String, dynamic> doc = await _fetchExpenseEntryForDisplay(id);

    try {
      await _apiClient.postRaw(
        '/api/method/frappe.desk.form.save.savedocs',
        data: <String, dynamic>{
          'doc': jsonEncode(doc),
          'action': 'Submit',
        },
      );
      final Map<String, dynamic> document = await _fetchExpenseEntryForDisplay(id);
      if (_isSubmittedDocument(document)) {
        return;
      }
    } on DioException catch (error) {
      final int? statusCode = error.response?.statusCode;
      final String payload = _toText(error.response?.data).toLowerCase();
      final bool shouldFallback =
          statusCode == 404 ||
          statusCode == 405 ||
          payload.contains('frappe.desk.form.save') ||
          payload.contains('not whitelisted') ||
          payload.contains('unknown method') ||
          payload.contains('has no attribute') ||
          payload.contains('not found');
      if (!shouldFallback) {
        rethrow;
      }
    }

    try {
      await _apiClient.postRaw(
        '/api/method/frappe.client.submit',
        data: <String, dynamic>{'doc': doc},
      );
    } on DioException {
      await _apiClient.postRaw(
        '/api/method/frappe.client.submit',
        data: <String, dynamic>{'doc': jsonEncode(doc)},
      );
    }

    final Map<String, dynamic> document = await _fetchExpenseEntryForDisplay(id);
    if (_isSubmittedDocument(document)) {
      return;
    }

    throw const ValidationFailure(
      message:
          'Expense entry submit did not change the document to Submitted.',
    );
  }

  Future<Map<String, dynamic>> _fetchExpenseEntryDocumentUntilSubmitted(
    String id,
  ) async {
    Map<String, dynamic> latest = await _fetchExpenseEntryForDisplay(id);
    if (_isSubmittedDocument(latest)) {
      return latest;
    }

    for (int attempt = 0; attempt < 5; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      latest = await _fetchExpenseEntryForDisplay(id);
      if (_isSubmittedDocument(latest)) {
        return latest;
      }
    }

    throw const ValidationFailure(
      message:
          'Expense entry submit did not change the document to Submitted.',
    );
  }

  Failure? _validateForm() {
    final double? amount = _parseAmountValue();
    if (amount == null || amount <= 0) {
      return const ValidationFailure(
        message: 'Enter an amount greater than zero.',
      );
    }
    if ((_selectedCurrency ?? '').trim().isEmpty) {
      return const ValidationFailure(message: 'Select a currency.');
    }
    if ((_selectedExpenseType ?? '').trim().isEmpty) {
      return const ValidationFailure(message: 'Select an expense type.');
    }
    if ((_selectedPaymentMode ?? '').trim().isEmpty) {
      return const ValidationFailure(message: 'Select a mode of payment.');
    }
    return null;
  }

  Map<String, dynamic> _buildPayload() {
    final _ExpenseEntryFieldMap fieldMap = _fieldMap!;
    final Map<String, dynamic> payload = <String, dynamic>{
      'doctype': _doctype,
      fieldMap.amountField: _parseAmountValue() ?? 0,
      fieldMap.currencyField: (_selectedCurrency ?? '').trim(),
      fieldMap.dateField: _serverDateFormat.format(_selectedDate),
      fieldMap.expenseTypeField: (_selectedExpenseType ?? '').trim(),
      fieldMap.paymentModeField: (_selectedPaymentMode ?? '').trim(),
    };
    if (fieldMap.remarkField != null) {
      payload[fieldMap.remarkField!] = _remarkController.text.trim();
    }
    return payload;
  }

  String? _extractDocumentId(Map<String, dynamic> response) {
    final Map<String, dynamic> data =
        (response['data'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final String id = (data['name'] as String? ?? '').trim();
    if (id.isNotEmpty) {
      return id;
    }
    final dynamic message = response['message'];
    if (message is Map<String, dynamic>) {
      final String messageId = (message['name'] as String? ?? '').trim();
      if (messageId.isNotEmpty) {
        return messageId;
      }
    }
    return null;
  }

  String _resolveStatus(Map<String, dynamic> document) {
    switch (_toInt(document['docstatus']) ?? 0) {
      case 1:
        return 'Submitted';
      case 2:
        return 'Cancelled';
    }

    final String status = (document['status'] as String? ?? '').trim();
    if (status.isNotEmpty) {
      return status;
    }
    return 'Draft';
  }

  bool _isSubmittedDocument(Map<String, dynamic> document) {
    if ((_toInt(document['docstatus']) ?? 0) == 1) {
      return true;
    }
    final String status = (document['status'] as String? ?? '')
        .trim()
        .toLowerCase();
    return status == 'submitted' || status == 'paid';
  }

  String _pickFieldName(
    List<_ExpenseFieldMeta> metas,
    List<String> candidates,
  ) {
    final String? field = _pickOptionalFieldName(metas, candidates);
    if (field != null) {
      return field;
    }
    throw ValidationFailure(
      message: 'Required $_doctype field is missing: ${candidates.join(', ')}.',
    );
  }

  String? _pickOptionalFieldName(
    List<_ExpenseFieldMeta> metas,
    List<String> candidates,
  ) {
    for (final String candidate in candidates) {
      final String normalizedCandidate = candidate.trim().toLowerCase();
      for (final _ExpenseFieldMeta meta in metas) {
        if (meta.fieldName.trim().toLowerCase() == normalizedCandidate) {
          return meta.fieldName;
        }
      }
    }
    return null;
  }

  _ExpenseFieldMeta? _pickMeta(
    List<_ExpenseFieldMeta> metas,
    String fieldName,
  ) {
    for (final _ExpenseFieldMeta meta in metas) {
      if (meta.fieldName == fieldName) {
        return meta;
      }
    }
    return null;
  }

  DateTime? _parseDate(dynamic value) {
    if (value is DateTime) {
      return value;
    }
    final String text = (value?.toString() ?? '').trim();
    if (text.isEmpty) {
      return null;
    }
    return DateTime.tryParse(text);
  }

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse((value?.toString() ?? '').trim());
  }

  double? _toDouble(dynamic value) {
    if (value is double) {
      return value;
    }
    if (value is num) {
      return value.toDouble();
    }
    final String text = (value?.toString() ?? '').trim().replaceAll(',', '');
    if (text.isEmpty) {
      return null;
    }
    return double.tryParse(text);
  }

  double? _parseAmountValue() => _toDouble(_amountController.text);

  String _formatEditableAmount(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  String get _formattedAmountDisplay =>
      NumberDisplay.amount(_parseAmountValue() ?? 0);

  String? _firstValueOrNull(List<_SelectableFieldOption> options) {
    if (options.isEmpty) {
      return null;
    }
    return options.first.value;
  }

  String? _extractServerMessage(Object error) {
    if (error is Failure) {
      final String message = error.message.trim();
      return message.isEmpty ? null : message;
    }
    if (error is DioException) {
      final dynamic data = error.response?.data;
      final List<String?> candidates = <String?>[
        if (data is Map<String, dynamic>) data['exception'] as String?,
        if (data is Map<String, dynamic>) data['message'] as String?,
        error.message,
      ];
      for (final String? candidate in candidates) {
        final String message = (candidate ?? '').trim();
        if (message.isNotEmpty &&
            !message.toLowerCase().contains('status code of')) {
          return message;
        }
      }
    }
    final String fallback = mapExceptionToFailure(error).message.trim();
    return fallback.isEmpty ? null : fallback;
  }

  bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  IconData _iconForExpenseType(String label) {
    final String normalized = label.toLowerCase();
    if (normalized.contains('food') || normalized.contains('drink')) {
      return Icons.lunch_dining_outlined;
    }
    if (normalized.contains('transport') || normalized.contains('travel')) {
      return Icons.directions_car_filled_outlined;
    }
    if (normalized.contains('grocery') || normalized.contains('shop')) {
      return Icons.shopping_cart_checkout_outlined;
    }
    if (normalized.contains('coffee') || normalized.contains('tea')) {
      return Icons.local_cafe_outlined;
    }
    if (normalized.contains('bill') || normalized.contains('utility')) {
      return Icons.receipt_long_outlined;
    }
    return Icons.category_outlined;
  }

  IconData _iconForPaymentMode(String label) {
    final String normalized = label.toLowerCase();
    if (normalized.contains('card')) {
      return Icons.credit_card_rounded;
    }
    if (normalized.contains('cash')) {
      return Icons.payments_outlined;
    }
    if (normalized.contains('digital') ||
        normalized.contains('wallet') ||
        normalized.contains('mobile')) {
      return Icons.smartphone_outlined;
    }
    if (normalized.contains('bank')) {
      return Icons.account_balance_outlined;
    }
    return Icons.wallet_outlined;
  }

  _StatusTone _statusToneFor(ThemeData theme, String status) {
    final ColorScheme scheme = theme.colorScheme;
    final String normalized = status.trim().toLowerCase();
    if (normalized == 'submitted' || normalized == 'paid') {
      const Color success = Color(0xFF1E8E5A);
      return _StatusTone(
        background: success.withValues(alpha: 0.16),
        foreground: success,
      );
    }
    if (normalized == 'cancelled' || normalized == 'canceled') {
      return _StatusTone(
        background: scheme.errorContainer,
        foreground: scheme.onErrorContainer,
      );
    }
    if (normalized == 'draft') {
      return _StatusTone(
        background: scheme.secondaryContainer,
        foreground: scheme.onSecondaryContainer,
      );
    }
    return _StatusTone(
      background: scheme.surfaceContainerHighest,
      foreground: scheme.onSurfaceVariant,
    );
  }

  String _toText(dynamic value) {
    if (value == null) {
      return '';
    }
    if (value is String) {
      return value;
    }
    try {
      return jsonEncode(value);
    } catch (_) {
      return value.toString();
    }
  }
}

enum _PickerKind { currency, expenseType, paymentMode }

class _ExpenseEntrySelectableOptions {
  const _ExpenseEntrySelectableOptions({
    required this.currency,
    required this.expenseTypes,
    required this.paymentModes,
  });

  final List<_SelectableFieldOption> currency;
  final List<_SelectableFieldOption> expenseTypes;
  final List<_SelectableFieldOption> paymentModes;
}

class _SelectableFieldOption {
  const _SelectableFieldOption({required this.value, required this.label});

  final String value;
  final String label;
}

class _ExpenseFieldMeta {
  const _ExpenseFieldMeta({
    required this.fieldName,
    required this.fieldType,
    required this.options,
  });

  final String fieldName;
  final String fieldType;
  final String options;
}

class _ExpenseEntryFieldMap {
  const _ExpenseEntryFieldMap({
    required this.amountField,
    required this.currencyField,
    required this.dateField,
    required this.expenseTypeField,
    required this.paymentModeField,
    required this.remarkField,
    required this.currencyMeta,
    required this.expenseTypeMeta,
    required this.paymentModeMeta,
  });

  final String amountField;
  final String currencyField;
  final String dateField;
  final String expenseTypeField;
  final String paymentModeField;
  final String? remarkField;
  final _ExpenseFieldMeta? currencyMeta;
  final _ExpenseFieldMeta? expenseTypeMeta;
  final _ExpenseFieldMeta? paymentModeMeta;
}

class _StatusTone {
  const _StatusTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _HeaderActionChip extends StatelessWidget {
  const _HeaderActionChip({
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BcnThemePalette palette = theme.bcnPalette;
    final Color foreground = selected ? palette.onButton : palette.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? palette.button : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? palette.button : palette.primary.withValues(alpha: 0.22),
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    required this.foreground,
    required this.background,
  });

  final String label;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color background = selected ? scheme.secondaryContainer : scheme.surface;
    final Color foreground = selected ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 10),
            ],
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseTypeBubble extends StatelessWidget {
  const _ExpenseTypeBubble({
    required this.option,
    required this.selected,
    required this.icon,
    required this.readOnly,
    required this.onTap,
  });

  final _SelectableFieldOption option;
  final bool selected;
  final IconData icon;
  final bool readOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color bubbleColor = selected
        ? scheme.secondaryContainer
        : scheme.surfaceContainerHighest;
    final Color foreground = selected ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      onTap: readOnly ? null : onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 76,
        child: Column(
          children: <Widget>[
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: bubbleColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: foreground, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              option.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentChip extends StatelessWidget {
  const _PaymentChip({
    required this.option,
    required this.selected,
    required this.icon,
    required this.readOnly,
    required this.onTap,
  });

  final _SelectableFieldOption option;
  final bool selected;
  final IconData icon;
  final bool readOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: readOnly ? null : onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.secondaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 20,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Text(
              option.label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: selected ? scheme.primary : scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Icon(icon, color: scheme.primary, size: 22),
      ),
    );
  }
}
