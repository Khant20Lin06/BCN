import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/hover_clear_suffix.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../controllers/expense_entry_form_controller.dart';
import '../controllers/expense_entries_controller.dart';
import '../state/expense_entry_form_state.dart';

typedef _ExpenseEntryFieldMap = ExpenseEntryFieldMap;
typedef _ExpenseEntrySelectableOptions = ExpenseEntrySelectableOptions;
typedef _SelectableFieldOption = ExpenseEntrySelectableOption;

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

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _remarkController = TextEditingController();
  DoctypeLiveRefreshBinding? _liveRefreshBinding;

  bool _loading = true;
  bool _busy = false;
  bool _forceReadOnly = false;
  bool _hasLocalChanges = false;
  bool _suspendDirtyTracking = false;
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

  ExpenseEntryFormController get _formController =>
      ref.read(expenseEntryFormControllerProvider);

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

  bool get _canDelete => AppPermissionResolver.can(
    ref.read(authControllerProvider).session,
    AppModule.expenseEntries,
    PermissionAction.delete,
  );

  bool get _canCancel => AppPermissionResolver.can(
    ref.read(authControllerProvider).session,
    AppModule.expenseEntries,
    PermissionAction.cancel,
  );

  bool get _canSaveAction {
    if (_isReadOnlyDocument || _busy || _fieldMap == null) {
      return false;
    }
    return widget.isCreate ? _canCreate : _canWrite;
  }

  bool get _canSubmitAction {
    return _currentId != null &&
        _isDraft &&
        _canSubmit &&
        _fieldMap != null &&
        !_busy;
  }

  bool get _canCancelAction {
    return _currentId != null &&
        _docstatus == 1 &&
        _canCancel &&
        _fieldMap != null &&
        !_busy;
  }

  bool get _canDeleteAction {
    return _currentId != null &&
        (_docstatus == 0 || _docstatus == 2) &&
        _canDelete &&
        !_busy;
  }

  String get _screenTitle {
    if (_currentId == null && !widget.readOnly) {
      return AppLocalizations.of(context)!.createTitle(
        AppLocalizations.of(context)!.expenseEntryLabel,
      );
    }
    return AppLocalizations.of(context)!.expenseEntryLabel;
  }

  @override
  void initState() {
    super.initState();
    _attachDirtyListeners();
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

    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = null;
    _resetForRouteChange();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _liveRefreshBinding?.dispose();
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
    _hasLocalChanges = false;
    _suspendDirtyTracking = false;
    _selectedDate = DateTime.now();
    _amountController.clear();
    _remarkController.clear();
  }

  void _attachDirtyListeners() {
    _amountController.addListener(_markDirty);
    _remarkController.addListener(_markDirty);
  }

  void _markDirty() {
    if (_suspendDirtyTracking || !widget.isEdit || _isReadOnlyDocument) {
      return;
    }
    _hasLocalChanges = true;
  }

  Future<void> _attachLiveRefreshBinding() async {
    if (!mounted || _currentId == null) {
      return;
    }
    if (_liveRefreshBinding != null) {
      return;
    }
    _liveRefreshBinding = DoctypeLiveRefreshBinding(
      ref: ref,
      session: ref.read(authControllerProvider).session,
      doctype: _doctype,
      onRefresh: _handleLiveRefresh,
    );
    await _liveRefreshBinding?.attach();
  }

  Future<void> _syncLiveRefreshBinding() async {
    if (_currentId == null) {
      _liveRefreshBinding?.dispose();
      _liveRefreshBinding = null;
      return;
    }
    await _attachLiveRefreshBinding();
  }

  Future<void> _handleLiveRefresh() async {
    if (!mounted || _currentId == null) {
      return;
    }
    if (_loading || _busy) {
      return;
    }
    if (_hasLocalChanges && _docstatus == 0) {
      return;
    }
    await _initialize();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_canRead && !_canCreate) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.noPermissionExpenseEntriesAccessMessage,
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
        message: _errorMessage ?? l10n.failedToLoadExpenseEntryFormMessage,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  _errorMessage ?? l10n.failedToLoadExpenseEntryFormMessage,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _initialize,
                  child: Text(l10n.retryLabel),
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
                        label: _busy ? '...' : l10n.submitLabel,
                        selected: false,
                        onTap: _busy ? null : _handleSubmit,
                      ),
                    if (_canSaveAction) ...<Widget>[
                      if (_canSubmitAction) const SizedBox(width: 8),
                      _HeaderActionChip(
                        label: _busy ? '...' : l10n.saveLabel,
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
                      label: _status == 'Draft'
                          ? l10n.draftLabel
                          : _status,
                      foreground: statusTone.foreground,
                      background: statusTone.background,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionTitle(title: l10n.amountLabel),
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
                                : l10n.currencyLabel,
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
                          child: AppHoverClearTextField(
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
                _SectionTitle(title: l10n.dateLabel),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    _DateChip(
                      label: AppDateFormat.formatDisplayDate(
                        _selectedDate,
                        fallback: '-',
                      ),
                      icon: Icons.calendar_month_outlined,
                      selected: false,
                      onTap: _isReadOnlyDocument ? null : _pickDate,
                    ),
                    _DateChip(
                      label: l10n.yesterdayLabel,
                      selected: _isSameDay(
                        _selectedDate,
                        DateTime.now().subtract(const Duration(days: 1)),
                      ),
                      onTap: _isReadOnlyDocument
                          ? null
                          : () {
                              setState(() {
                                _selectedDate = DateTime.now().subtract(
                                  const Duration(days: 1),
                                );
                              });
                              _markDirty();
                            },
                    ),
                    _DateChip(
                      label: l10n.todayLabel,
                      selected: _isSameDay(_selectedDate, DateTime.now()),
                      onTap: _isReadOnlyDocument
                          ? null
                          : () {
                              setState(() {
                                _selectedDate = DateTime.now();
                              });
                              _markDirty();
                            },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: l10n.expenseTypeLabel),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _expenseTypeOptions.isEmpty
                        ? <Widget>[
                            Text(
                              l10n.noExpenseTypesAvailableMessage,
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
                                    onTap: () {
                                      setState(() {
                                        _selectedExpenseType = option.value;
                                      });
                                      _markDirty();
                                    },
                                  ),
                                ),
                              )
                              .toList(growable: false),
                  ),
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: l10n.modeOfPaymentLabel),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _paymentModeOptions.isEmpty
                        ? <Widget>[
                            Text(
                              l10n.noPaymentModesAvailableMessage,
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
                                    onTap: () {
                                      setState(() {
                                        _selectedPaymentMode = option.value;
                                      });
                                      _markDirty();
                                    },
                                  ),
                                ),
                              )
                              .toList(growable: false),
                  ),
                ),
                const SizedBox(height: 18),
                _SectionTitle(title: l10n.remarkLabel),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _SquareIconButton(
                      icon: Icons.camera_alt_outlined,
                      onTap: () => context.showAppInfo(
                        l10n.cameraNotConnectedExpenseEntriesMessage,
                      ),
                    ),
                    const SizedBox(width: 12),
                    _SquareIconButton(
                      icon: Icons.mic_none_rounded,
                      onTap: () => context.showAppInfo(
                        l10n.voiceInputNotConnectedExpenseEntriesMessage,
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
                                child: AppHoverClearTextField(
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
                                    hintText: l10n.writeRemarkHint,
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
                if (_canCancelAction || _canDeleteAction) ...<Widget>[
                  const SizedBox(height: 18),
                  if (_canCancelAction) ...<Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _handleCancel,
                        icon: const Icon(Icons.undo_rounded),
                        label: Text(l10n.cancelEntryLabel),
                      ),
                    ),
                    if (_canDeleteAction) const SizedBox(height: 12),
                  ],
                  if (_canDeleteAction)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _handleDelete,
                        icon: const Icon(Icons.delete_forever_rounded),
                        label: Text(l10n.deleteTitle(l10n.expenseEntryLabel)),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _initialize() async {
    _suspendDirtyTracking = true;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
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

      final ExpenseEntryFormLoadData loadData = await _formController.loadForm(
        expenseEntryId: widget.expenseEntryId,
        initialDocument: widget.initialDocument,
        defaults: ExpenseEntryFormDefaults(
          currency: defaultCurrency,
          paymentMode: defaultPaymentMode,
        ),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _fieldMap = loadData.fieldMap;
        _currencyOptions = loadData.currencyOptions;
        _expenseTypeOptions = loadData.expenseTypeOptions;
        _paymentModeOptions = loadData.paymentModeOptions;
        _selectedCurrency = loadData.defaultCurrency.isNotEmpty
            ? _normalizeSelection(
                loadData.defaultCurrency,
                _currencyOptions,
                kind: _PickerKind.currency,
              )
            : _formController.firstValueOrNull(_currencyOptions);
        _selectedExpenseType = _formController.firstValueOrNull(
          _expenseTypeOptions,
        );
        _selectedPaymentMode = loadData.defaultPaymentMode.isNotEmpty
            ? _normalizeSelection(
                loadData.defaultPaymentMode,
                _paymentModeOptions,
                kind: _PickerKind.paymentMode,
              )
            : _formController.firstValueOrNull(_paymentModeOptions);
        _errorMessage = null;
        _hasLocalChanges = false;
      });

      if (loadData.document != null) {
        setState(() {
          _applyDocument(loadData.document!);
        });
      }

      await _syncLiveRefreshBinding();
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _fieldMap ??= _formController.fallbackFieldMap();
        final _ExpenseEntrySelectableOptions fallbackOptions =
            _formController.fallbackSelectableOptions();
        _currencyOptions = _currencyOptions.isEmpty
            ? fallbackOptions.currency
            : _currencyOptions;
        _expenseTypeOptions = _expenseTypeOptions.isEmpty
            ? fallbackOptions.expenseTypes
            : _expenseTypeOptions;
        _paymentModeOptions = _paymentModeOptions.isEmpty
            ? fallbackOptions.paymentModes
            : _paymentModeOptions;
        _selectedCurrency ??= _formController.firstValueOrNull(_currencyOptions);
        _selectedExpenseType ??= _formController.firstValueOrNull(
          _expenseTypeOptions,
        );
        _selectedPaymentMode ??= _formController.firstValueOrNull(
          _paymentModeOptions,
        );
        _errorMessage =
            _formController.extractServerMessage(error) ??
            AppLocalizations.of(context)!.failedToLoadExpenseEntryFormMessage;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _hasLocalChanges = false;
        });
      }
      _suspendDirtyTracking = false;
    }
  }

  void _applyDocument(Map<String, dynamic> document) {
    _suspendDirtyTracking = true;
    final _ExpenseEntryFieldMap fieldMap = _fieldMap!;
    final String resolvedId =
        (document['name'] as String? ?? widget.expenseEntryId ?? '').trim();
    final Map<String, dynamic> effectiveDocument = resolvedId.isEmpty
        ? document
        : _formController.applyRecentSubmittedOverride(resolvedId, document);

    _currentId = resolvedId;
    _docstatus = _formController.toInt(effectiveDocument['docstatus']) ?? 0;
    _status = _formController.resolveStatus(effectiveDocument);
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
    _selectedDate = _formController.parseDate(effectiveDocument[fieldMap.dateField]) ??
        DateTime.now();
    _amountController.text = _formatEditableAmount(
      _formController.toDouble(effectiveDocument[fieldMap.amountField]) ?? 0,
    );
    _remarkController.text = fieldMap.remarkField == null
        ? ''
        : (effectiveDocument[fieldMap.remarkField] as String? ?? '').trim();
    _forceReadOnly = _docstatus != 0;
    _hasLocalChanges = false;
    _suspendDirtyTracking = false;
  }

  String _normalizeSelection(
    String value,
    List<_SelectableFieldOption> options, {
    required _PickerKind kind,
  }) {
    if (value.isEmpty) {
      return _formController.firstValueOrNull(options) ?? '';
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
    _markDirty();
  }

  Future<void> _openPicker(_PickerKind kind) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (_isReadOnlyDocument) {
      return;
    }

    final List<_SelectableFieldOption> options;
    final String title;
    final String? currentValue;
    switch (kind) {
      case _PickerKind.currency:
        options = _currencyOptions;
        title = l10n.selectCurrencyTitle;
        currentValue = _selectedCurrency;
      case _PickerKind.expenseType:
        options = _expenseTypeOptions;
        title = l10n.selectExpenseTypeTitle;
        currentValue = _selectedExpenseType;
      case _PickerKind.paymentMode:
        options = _paymentModeOptions;
        title = l10n.selectModeOfPaymentTitle;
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
    _markDirty();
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
      final Map<String, dynamic> submittedDocument = await _submitDraft(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _applyDocument(submittedDocument);
      });
      await _syncLiveRefreshBinding();
      if (!mounted) {
        return;
      }
      _formController.rememberSubmitted(id);
      ref.read(expenseEntriesControllerProvider.notifier).markSubmitted(id);
      context.showAppSuccess(l10n.expenseEntrySubmittedMessage);
      if (widget.isCreate && context.canPop()) {
        context.pop(true);
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      final String message = _formController.extractServerMessage(error) ??
          l10n.failedToSubmitExpenseEntryMessage;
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

  Future<void> _handleCancel() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String id = (_currentId ?? '').trim();
    if (id.isEmpty || !_canCancelAction) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.cancelEntryLabel),
          content: Text('${l10n.cancelEntryLabel} $id?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.keepSubmittedLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.cancelEntryLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final Failure? failure = await ref
          .read(expenseEntriesControllerProvider.notifier)
          .cancelEntry(id);
      if (!mounted) {
        return;
      }
      if (failure != null) {
        context.showAppFailure(failure);
        return;
      }

      _formController.clearRememberedSubmitted(id);
      setState(() {
        _docstatus = 2;
        _status = 'Cancelled';
        _forceReadOnly = true;
      });

      try {
        final Map<String, dynamic> document = await _fetchExpenseEntryForDisplay(
          id,
        );
        if (mounted) {
          setState(() {
            _applyDocument(document);
          });
        }
      } catch (_) {
        // Local cancelled state above keeps UI consistent if re-fetch lags.
      }

      if (!mounted) {
        return;
      }
      context.showAppSuccess(l10n.expenseEntryCancelledMessage);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _handleDelete() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String id = (_currentId ?? '').trim();
    if (id.isEmpty || !_canDeleteAction) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.expenseEntryLabel)),
          content: Text(l10n.deleteConfirmationMessage(id)),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.deleteLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final Failure? failure = await ref
          .read(expenseEntriesControllerProvider.notifier)
          .deleteEntry(id);
      if (!mounted) {
        return;
      }
      if (failure != null) {
        context.showAppFailure(failure);
        return;
      }

      _formController.clearRememberedSubmitted(id);
      context.showAppSuccess(l10n.expenseEntryDeletedMessage);
      context.go('/expense-entries');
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (_fieldMap == null) {
      return null;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final ExpenseEntryPersistResult result = await _formController.persistDraft(
        isCreate: widget.isCreate,
        currentId: _currentId,
        fieldMap: _fieldMap!,
        amount: _parseAmountValue() ?? 0,
        selectedDate: _selectedDate,
        currency: _selectedCurrency ?? '',
        expenseType: _selectedExpenseType ?? '',
        paymentMode: _selectedPaymentMode ?? '',
        remark: _remarkController.text,
      );
      final String id = result.id;
      if (!mounted) {
        return id;
      }

      setState(() {
        _applyDocument(result.document);
      });
      await _syncLiveRefreshBinding();
      if (!mounted) {
        return id;
      }

      if (showSuccess) {
        context.showAppSuccess(l10n.expenseEntrySavedDraftMessage);
      }

      if (widget.isCreate && navigateOnCreate && context.canPop()) {
        context.pop(true);
      }
      return id;
    } catch (error) {
      if (!mounted) {
        return null;
      }
      final String message = _formController.extractServerMessage(error) ??
          l10n.failedToSaveExpenseEntryMessage;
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

  Failure? _validateForm() {
    return _formController.validateForm(
      amount: _parseAmountValue(),
      currency: _selectedCurrency ?? '',
      expenseType: _selectedExpenseType ?? '',
      paymentMode: _selectedPaymentMode ?? '',
    );
  }

  Future<Map<String, dynamic>> _submitDraft(String id) =>
      _formController.submitDraft(id);

  Future<Map<String, dynamic>> _fetchExpenseEntryForDisplay(String id) =>
      _formController.fetchExpenseEntryForDisplay(id);

  double? _parseAmountValue() => _formController.toDouble(_amountController.text);

  String _formatEditableAmount(double value) {
    return _formController.formatEditableAmount(value);
  }

  String get _formattedAmountDisplay =>
      NumberDisplay.amount(_parseAmountValue() ?? 0);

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

}

enum _PickerKind { currency, expenseType, paymentMode }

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
