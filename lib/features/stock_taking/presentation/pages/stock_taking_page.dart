import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../stock_balances/domain/entities/stock_balance_entity.dart';
import '../../../stock_balances/presentation/controllers/stock_balances_controller.dart';
import '../../domain/entities/stock_taking_entity.dart';
import '../controllers/stock_taking_controller.dart';

class StockTakingFormPage extends ConsumerStatefulWidget {
  const StockTakingFormPage({super.key, this.stockTakingId});

  final String? stockTakingId;

  bool get isEdit => stockTakingId != null;

  @override
  ConsumerState<StockTakingFormPage> createState() => _StockTakingFormPageState();
}

class _StockTakingFormPageState extends ConsumerState<StockTakingFormPage> {
  static final DateFormat _serverTimeFormat = DateFormat('HH:mm:ss');
  static const String _timezoneName = 'Asia/Bangkok';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _itemCodeController = TextEditingController();
  final TextEditingController _uomController = TextEditingController();
  final TextEditingController _groundUomController = TextEditingController();
  final TextEditingController _stockBalanceController = TextEditingController();
  final TextEditingController _groundQtyController = TextEditingController();
  final TextEditingController _transactionDateController =
      TextEditingController();
  final TextEditingController _transactionTimeController =
      TextEditingController();

  List<String> _warehouseOptions = const <String>[];
  List<String> _groundUomOptions = const <String>[];
  List<AppMenuEntry> _itemEntries = const <AppMenuEntry>[];
  Map<String, StockBalanceEntity> _searchedStocksByCode =
      <String, StockBalanceEntity>{};
  String? _selectedWarehouse;
  String? _loadErrorMessage;
  StockBalanceEntity? _resolvedStock;
  DateTime _recordedAt = DateTime.now();
  bool _loading = true;
  bool _lookupBusy = false;
  bool _saving = false;

  bool get _busy => _loading || _lookupBusy || _saving;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  @override
  void dispose() {
    _itemCodeController.dispose();
    _uomController.dispose();
    _groundUomController.dispose();
    _stockBalanceController.dispose();
    _groundQtyController.dispose();
    _transactionDateController.dispose();
    _transactionTimeController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final DateTime now = DateTime.now();
    final StockBalancesController stockController = ref.read(
      stockBalancesControllerProvider.notifier,
    );
    final StockTakingController takingController = ref.read(
      stockTakingControllerProvider,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';

    List<String> warehouseOptions = const <String>[];
    String? selectedWarehouse;
    StockTakingEntity? loadedStockTaking;
    String? loadErrorMessage;

    _recordedAt = now;
    _transactionDateController.text = AppDateFormat.formatDisplayDate(now);
    _transactionTimeController.text = _serverTimeFormat.format(now);

    try {
      warehouseOptions = await stockController.fetchWarehouseOptions();
      if (username.isNotEmpty) {
        try {
          final dynamic defaultPosProfile = await ref
              .read(posProfilesControllerProvider.notifier)
              .getDefaultPosProfileForUser(username);
          selectedWarehouse = (defaultPosProfile?.warehouse as String? ?? '')
              .trim();
        } catch (_) {
          // Keep warehouse unset when the POS Profile context is unavailable.
        }
      }
      if (widget.isEdit) {
        loadedStockTaking = await takingController.getStockTakingDetail(
          widget.stockTakingId!,
        );
        selectedWarehouse = loadedStockTaking.warehouse.trim().isNotEmpty
            ? loadedStockTaking.warehouse.trim()
            : selectedWarehouse;
      }
    } catch (error) {
      loadErrorMessage = error.toString().trim();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _warehouseOptions = _mergeWarehouseOptions(
        warehouseOptions,
        selectedWarehouse,
      );
      _selectedWarehouse =
          (selectedWarehouse ?? '').trim().isEmpty ? null : selectedWarehouse;
      _loading = false;
      _loadErrorMessage = loadErrorMessage;
    });

    if (loadedStockTaking != null) {
      _applyLoadedStockTaking(loadedStockTaking);
    }
    unawaited(_refreshWarehouseItemEntries());
  }

  void _applyLoadedStockTaking(StockTakingEntity entity) {
    _recordedAt = entity.creation ?? DateTime.now();
    final DateTime effectiveTransactionDate =
        entity.transactionDate ?? entity.creation ?? DateTime.now();
    _itemCodeController.text = entity.itemCode;
    _uomController.text = entity.uom;
    _groundUomController.text = entity.groundUom;
    _groundUomOptions = entity.groundUom.trim().isNotEmpty
        ? <String>[entity.groundUom.trim()]
        : const <String>[];
    _stockBalanceController.text = NumberDisplay.decimal(entity.stockBalance);
    _groundQtyController.text = NumberDisplay.decimal(entity.groundQty);
    _transactionDateController.text =
        AppDateFormat.formatDisplayDate(effectiveTransactionDate);
    _transactionTimeController.text =
        (entity.transactionTime ?? '').trim().isNotEmpty
        ? entity.transactionTime!.trim()
        : _serverTimeFormat.format(effectiveTransactionDate);
    _resolvedStock = StockBalanceEntity(
      id: entity.id,
      itemCode: entity.itemCode,
      itemName: entity.itemCode,
      warehouse: entity.warehouse,
      actualQty: entity.stockBalance,
      uom: entity.uom,
      valuationRate: null,
      creation: entity.creation,
      modified: entity.modified,
    );
    _searchedStocksByCode = <String, StockBalanceEntity>{
      entity.itemCode.trim(): _resolvedStock!,
    };
    _itemEntries = <AppMenuEntry>[
      AppMenuEntry(
        value: entity.itemCode.trim(),
        label: entity.itemCode.trim(),
      ),
    ];
  }

  List<String> _mergeWarehouseOptions(
    List<String> options,
    String? selectedWarehouse,
  ) {
    final Set<String> merged = <String>{...options};
    final String normalized = (selectedWarehouse ?? '').trim();
    if (normalized.isNotEmpty) {
      merged.add(normalized);
    }
    final List<String> values = merged.toList(growable: false);
    values.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return values;
  }

  Future<void> _scanBarcodeOrQr() async {
    if (!_ensureWarehouseSelected()) {
      return;
    }

    final String? code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || code == null || code.trim().isEmpty) {
      return;
    }

    final String normalized = code.trim();
    _itemCodeController.text = normalized;
    await _lookupStockForQuery(normalized);
  }

  bool _ensureWarehouseSelected() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String warehouse = (_selectedWarehouse ?? '').trim();
    if (warehouse.isNotEmpty) {
      return true;
    }
    context.showAppError(l10n.stockTakingSelectWarehouseFirstMessage);
    return false;
  }

  Future<void> _lookupStockForQuery(String query) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String normalizedQuery = query.trim();
    final String warehouse = (_selectedWarehouse ?? '').trim();
    if (normalizedQuery.isEmpty || warehouse.isEmpty) {
      _ensureWarehouseSelected();
      return;
    }

    setState(() {
      _lookupBusy = true;
    });

    final StockBalanceEntity? stock = await ref
        .read(stockBalancesControllerProvider.notifier)
        .findFirstStockBalanceForBarcodeOrItemInWarehouse(
          normalizedQuery,
          warehouse: warehouse,
        );

    if (!mounted) {
      return;
    }

    setState(() {
      _lookupBusy = false;
    });

    if (stock == null) {
      _resolvedStock = null;
      _stockBalanceController.clear();
      _groundQtyController.clear();
      context.showAppError(
        l10n.stockTakingNoStockFoundMessage(normalizedQuery, warehouse),
      );
      return;
    }

    _applyResolvedStock(stock);
  }

  void _applyResolvedStock(StockBalanceEntity stock) {
    setState(() {
      _resolvedStock = stock;
      _searchedStocksByCode = <String, StockBalanceEntity>{
        ..._searchedStocksByCode,
        stock.itemCode.trim(): stock,
      };
      final AppMenuEntry selectedEntry = AppMenuEntry(
        value: stock.itemCode.trim(),
        label: _stockItemEntryLabel(stock),
      );
      final List<AppMenuEntry> remainingEntries = _itemEntries
          .where(
            (AppMenuEntry entry) => entry.value.trim() != stock.itemCode.trim(),
          )
          .toList(growable: false);
      _itemEntries = <AppMenuEntry>[selectedEntry, ...remainingEntries];
      _itemCodeController.text = stock.itemCode;
      _uomController.text = stock.uom;
      _groundUomController.clear();
      _groundUomOptions = const <String>[];
      _stockBalanceController.text = NumberDisplay.decimal(stock.actualQty);
      _groundQtyController.clear();
    });
    unawaited(_fetchAndApplyUomOptions(stock.itemCode, stock.uom));
  }

  Future<void> _fetchAndApplyUomOptions(
    String itemCode,
    String stockUom,
  ) async {
    final List<String> options = await ref
        .read(stockTakingControllerProvider)
        .fetchItemUomOptions(itemCode);
    if (!mounted) return;
    final List<String> resolved =
        options.isNotEmpty ? options : (stockUom.trim().isNotEmpty ? <String>[stockUom.trim()] : const <String>[]);
    setState(() {
      _groundUomOptions = resolved;
      if (_groundUomController.text.trim().isEmpty && resolved.isNotEmpty) {
        _groundUomController.text = resolved.first;
      }
    });
  }

  Future<void> _pickTransactionDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial =
        AppDateFormat.parseFlexibleDate(_transactionDateController.text.trim()) ??
        now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _transactionDateController.text = AppDateFormat.formatDisplayDate(picked);
    });
  }

  Future<void> _pickTransactionTime() async {
    final TimeOfDay initial = _parseTimeOfDay(
          _transactionTimeController.text.trim(),
        ) ??
        TimeOfDay.fromDateTime(DateTime.now());
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _transactionTimeController.text = _formatTimeOfDay(picked);
    });
  }

  TimeOfDay? _parseTimeOfDay(String raw) {
    final String normalized = raw.trim();
    if (normalized.isEmpty) {
      return null;
    }
    final List<String> parts = normalized.split(':');
    if (parts.length < 2) {
      return null;
    }
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTimeOfDay(TimeOfDay value) {
    final DateTime now = DateTime.now();
    final DateTime timestamp = DateTime(
      now.year,
      now.month,
      now.day,
      value.hour,
      value.minute,
    );
    return _serverTimeFormat.format(timestamp);
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final StockBalanceEntity? resolvedStock = _resolvedStock;
    if (resolvedStock == null) {
      context.showAppError(l10n.stockTakingLoadItemFirstMessage);
      return;
    }

    final String groundUom = _groundUomController.text.trim();
    if (groundUom.isEmpty) {
      context.showAppError(l10n.fieldRequiredMessage(l10n.groundUomLabel));
      return;
    }

    final double? groundQty = double.tryParse(_groundQtyController.text.trim());
    if (groundQty == null) {
      context.showAppError(l10n.fieldValidNumberMessage(l10n.groundQtyLabel));
      return;
    }
    final String transactionDate = AppDateFormat.toServerDateString(
      _transactionDateController.text.trim(),
    );
    if (transactionDate.isEmpty) {
      context.showAppError(
        l10n.fieldRequiredMessage(l10n.transactionDateLabel),
      );
      return;
    }
    final String transactionTime = _transactionTimeController.text.trim();
    if (_parseTimeOfDay(transactionTime) == null) {
      context.showAppError(
        l10n.fieldValidTimeMessage(l10n.transactionTimeLabel),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    final StockTakingController controller = ref.read(stockTakingControllerProvider);
    final Failure? failure = widget.isEdit
        ? await controller.updateStockTaking(
            id: widget.stockTakingId!,
            warehouse: (_selectedWarehouse ?? '').trim(),
            itemCode: resolvedStock.itemCode,
            uom: resolvedStock.uom,
            groundUom: groundUom,
            stockBalance: resolvedStock.actualQty ?? 0,
            groundQty: groundQty,
            transactionDate: transactionDate,
            transactionTime: transactionTime,
          )
        : (await controller.createStockTaking(
            warehouse: (_selectedWarehouse ?? '').trim(),
            itemCode: resolvedStock.itemCode,
            uom: resolvedStock.uom,
            groundUom: groundUom,
            stockBalance: resolvedStock.actualQty ?? 0,
            groundQty: groundQty,
            transactionDate: transactionDate,
            transactionTime: transactionTime,
          ))
              .failure;

    if (!mounted) {
      return;
    }

    setState(() {
      _saving = false;
    });

    if (failure != null) {
      context.showAppFailure(failure);
      return;
    }

    context.showAppSuccess(
      widget.isEdit
          ? l10n.stockTakingUpdatedMessage
          : l10n.stockTakingCreatedMessage,
    );
    context.pop(true);
  }

  void _clearResolvedItem({
    bool clearItemCode = true,
    bool clearEntries = false,
  }) {
    setState(() {
      _resolvedStock = null;
      if (clearEntries) {
        _searchedStocksByCode = <String, StockBalanceEntity>{};
        _itemEntries = const <AppMenuEntry>[];
      }
      if (clearItemCode) {
        _itemCodeController.clear();
      }
      _uomController.clear();
      _groundUomController.clear();
      _groundUomOptions = const <String>[];
      _stockBalanceController.clear();
      _groundQtyController.clear();
    });
  }

  String _stockItemFieldDisplayText() {
    final String resolvedCode = (_resolvedStock?.itemCode ?? '').trim();
    if (resolvedCode.isNotEmpty) {
      return resolvedCode;
    }
    return _itemCodeController.text.trim();
  }

  String _stockItemEntryLabel(StockBalanceEntity stock) {
    final String code = stock.itemCode.trim();
    final String name = stock.itemName.trim();
    final String qty = NumberDisplay.decimal(stock.actualQty);
    if (name.isNotEmpty && name != code) {
      return '$code - $name ($qty)';
    }
    return '$code ($qty)';
  }

  List<AppMenuEntry> _toStockItemEntries(List<StockBalanceEntity> stocks) {
    final Map<String, AppMenuEntry> byCode = <String, AppMenuEntry>{
      for (final StockBalanceEntity stock in stocks)
        stock.itemCode.trim(): AppMenuEntry(
          value: stock.itemCode.trim(),
          label: _stockItemEntryLabel(stock),
        ),
    };
    final StockBalanceEntity? resolvedStock = _resolvedStock;
    if (resolvedStock != null && resolvedStock.itemCode.trim().isNotEmpty) {
      byCode[resolvedStock.itemCode.trim()] = AppMenuEntry(
        value: resolvedStock.itemCode.trim(),
        label: _stockItemEntryLabel(resolvedStock),
      );
    }
    return byCode.values.toList(growable: false);
  }

  Future<void> _refreshWarehouseItemEntries() async {
    final String warehouse = (_selectedWarehouse ?? '').trim();
    if (warehouse.isEmpty) {
      if (!mounted) {
        return;
      }
      setState(() {
        _itemEntries = const <AppMenuEntry>[];
        _searchedStocksByCode = <String, StockBalanceEntity>{};
      });
      return;
    }

    final List<StockBalanceEntity> results = await ref
        .read(stockBalancesControllerProvider.notifier)
        .searchStockBalancesInWarehouse('', warehouse: warehouse);
    if (!mounted || (_selectedWarehouse ?? '').trim() != warehouse) {
      return;
    }

    final Map<String, StockBalanceEntity> byCode = <String, StockBalanceEntity>{
      for (final StockBalanceEntity stock in results) stock.itemCode.trim(): stock,
      ..._searchedStocksByCode,
    };
    setState(() {
      _searchedStocksByCode = byCode;
      _itemEntries = _toStockItemEntries(results);
    });
  }

  Future<List<AppMenuEntry>> _searchWarehouseItemEntries(String query) async {
    final String warehouse = (_selectedWarehouse ?? '').trim();
    if (warehouse.isEmpty) {
      return const <AppMenuEntry>[];
    }

    final String normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty && _itemEntries.isNotEmpty) {
      return _itemEntries;
    }

    final List<StockBalanceEntity> results = await ref
        .read(stockBalancesControllerProvider.notifier)
        .searchStockBalancesInWarehouse(normalizedQuery, warehouse: warehouse);
    final Map<String, StockBalanceEntity> byCode = <String, StockBalanceEntity>{
      ..._searchedStocksByCode,
      for (final StockBalanceEntity stock in results) stock.itemCode.trim(): stock,
    };
    final List<AppMenuEntry> entries = _toStockItemEntries(results);
    if (mounted) {
      setState(() {
        _searchedStocksByCode = byCode;
        if (normalizedQuery.isEmpty) {
          _itemEntries = entries;
        }
      });
    }

    return entries;
  }

  Future<void> _selectStockItem(String? value) async {
    final String normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      _clearResolvedItem();
      return;
    }

    final StockBalanceEntity? stock = _searchedStocksByCode[normalized];
    if (stock != null) {
      _applyResolvedStock(stock);
      return;
    }

    _itemCodeController.text = normalized;
    await _lookupStockForQuery(normalized);
  }

  Widget _buildSectionCard(BuildContext context, Widget child) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: child,
    );
  }

  Widget _buildDateTimeSummaryCard(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    return _buildSectionCard(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppFieldLabel(label: l10n.dateAndTimeLabel),
          AppHoverClearTextFormField(
            initialValue: AppDateFormat.formatDisplayDateTime(_recordedAt),
            readOnly: true,
            decoration: const InputDecoration(),
          ),
          const SizedBox(height: 8),
          Text(
            _timezoneName,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildFieldCard(BuildContext context, AppLocalizations l10n) {
    return _buildSectionCard(
      context,
      LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool wide = constraints.maxWidth >= 880;
          if (!wide) {
            return Column(
              children: <Widget>[
                _buildLeftColumn(context, l10n),
                const SizedBox(height: 18),
                _buildRightColumn(context, l10n),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: _buildLeftColumn(context, l10n)),
              const SizedBox(width: 28),
              Expanded(child: _buildRightColumn(context, l10n)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLeftColumn(BuildContext context, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppFieldLabel(label: '${l10n.warehouseLabel} *'),
        if (_warehouseOptions.isNotEmpty)
          AppSearchableValueField(
            key: ValueKey<String>(
              'stock-taking-warehouse-${_selectedWarehouse ?? ''}-${_warehouseOptions.length}',
            ),
            value: _selectedWarehouse,
            hintText: l10n.warehouseLabel,
            entries: _warehouseOptions
                .map(
                  (String value) => AppMenuEntry(value: value, label: value),
                )
                .toList(growable: false),
            onSelected: _busy
                ? null
                : (String? value) {
                    setState(() {
                      _selectedWarehouse = (value ?? '').trim().isEmpty
                          ? null
                          : value!.trim();
                    });
                    _clearResolvedItem(clearEntries: true);
                    unawaited(_refreshWarehouseItemEntries());
                  },
            validator: (String? value) {
              if (value == null || value.trim().isEmpty) {
                return l10n.fieldRequiredMessage(l10n.warehouseLabel);
              }
              return null;
            },
          )
        else
          AppHoverClearTextFormField(
            initialValue: _selectedWarehouse,
            readOnly: true,
            decoration: InputDecoration(hintText: l10n.warehouseLabel),
            validator: (String? value) {
              if ((value ?? '').trim().isEmpty) {
                return l10n.fieldRequiredMessage(l10n.warehouseLabel);
              }
              return null;
            },
          ),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: AppFieldLabel(label: '${l10n.itemLabel} *'),
            ),
            IconButton(
              onPressed: _busy ? null : _scanBarcodeOrQr,
              tooltip: l10n.scanBarcodeOrQrTooltip,
              visualDensity: VisualDensity.compact,
              splashRadius: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 32,
                minHeight: 32,
              ),
              icon: const Icon(Icons.qr_code_scanner_rounded),
            ),
          ],
        ),
        AppSearchableValueField(
          key: ValueKey<String>(
            'stock-taking-item-${_selectedWarehouse ?? ''}-${_stockItemFieldDisplayText()}',
          ),
          value: _itemCodeController.text.trim().isEmpty
              ? null
              : _itemCodeController.text.trim(),
          displayText: _stockItemFieldDisplayText(),
          hintText: l10n.stockTakingSearchHint,
          entries: _itemEntries,
          enabled: !_busy && (_selectedWarehouse ?? '').trim().isNotEmpty,
          search: _searchWarehouseItemEntries,
          onSelected: _busy
              ? null
              : (String? value) {
                  unawaited(_selectStockItem(value));
                },
          validator: (String? value) {
            if ((value ?? '').trim().isEmpty) {
              return l10n.fieldRequiredMessage(l10n.itemLabel);
            }
            return null;
          },
        ),
        if ((_resolvedStock?.itemName ?? '').trim().isNotEmpty &&
            _resolvedStock!.itemName.trim() != _resolvedStock!.itemCode.trim())
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _resolvedStock!.itemName.trim(),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: 18),
        AppFieldLabel(label: '${l10n.groundUomLabel} *'),
        AppSearchableValueField(
          key: ValueKey<String>(
            'stock-taking-ground-uom-${_resolvedStock?.itemCode ?? ''}-${_groundUomOptions.length}',
          ),
          value: _groundUomController.text.trim().isEmpty
              ? null
              : _groundUomController.text.trim(),
          hintText: l10n.groundUomLabel,
          entries: _groundUomOptions
              .map((String u) => AppMenuEntry(value: u, label: u))
              .toList(growable: false),
          enabled: !_busy && _groundUomOptions.isNotEmpty,
          onSelected: _busy
              ? null
              : (String? value) {
                  setState(() {
                    _groundUomController.text = (value ?? '').trim();
                  });
                },
          validator: (String? value) {
            if ((value ?? '').trim().isEmpty) {
              return l10n.fieldRequiredMessage(l10n.groundUomLabel);
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        AppFieldLabel(label: '${l10n.groundQtyLabel} *'),
        AppHoverClearTextFormField(
          controller: _groundQtyController,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: InputDecoration(hintText: l10n.groundQtyLabel),
          validator: (String? value) {
            final String text = (value ?? '').trim();
            if (text.isEmpty) {
              return l10n.fieldRequiredMessage(l10n.groundQtyLabel);
            }
            if (double.tryParse(text) == null) {
              return l10n.fieldValidNumberMessage(l10n.groundQtyLabel);
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildRightColumn(BuildContext context, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppFieldLabel(label: '${l10n.transactionDateLabel} *'),
        AppHoverClearTextFormField(
          controller: _transactionDateController,
          readOnly: true,
          onTap: _busy ? null : _pickTransactionDate,
          decoration: InputDecoration(
            hintText: l10n.transactionDateLabel,
            suffixIcon: const Icon(Icons.calendar_today_outlined),
          ),
          validator: (String? value) {
            final String text = (value ?? '').trim();
            if (text.isEmpty) {
              return l10n.fieldRequiredMessage(l10n.transactionDateLabel);
            }
            if (AppDateFormat.toServerDateString(text).isEmpty) {
              return l10n.fieldValidDateMessage(l10n.transactionDateLabel);
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        AppFieldLabel(label: '${l10n.transactionTimeLabel} *'),
        AppHoverClearTextFormField(
          controller: _transactionTimeController,
          readOnly: true,
          onTap: _busy ? null : _pickTransactionTime,
          decoration: InputDecoration(
            hintText: l10n.transactionTimeLabel,
            suffixIcon: const Icon(Icons.access_time_rounded),
          ),
          validator: (String? value) {
            final String text = (value ?? '').trim();
            if (text.isEmpty) {
              return l10n.fieldRequiredMessage(l10n.transactionTimeLabel);
            }
            if (_parseTimeOfDay(text) == null) {
              return l10n.fieldValidTimeMessage(l10n.transactionTimeLabel);
            }
            return null;
          },
        ),
        const SizedBox(height: 8),
        Text(
          _timezoneName,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.stockTaking,
      isEdit: widget.isEdit,
    );

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editStockTakingTitle
              : l10n.createStockTakingTitle,
          busy: _busy,
          canSubmit: canSubmit,
          onBack: () => context.pop(),
          onSave: _save,
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: IgnorePointer(
                    ignoring: !canSubmit || _busy,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (_loadErrorMessage != null &&
                              _loadErrorMessage!.trim().isNotEmpty)
                            AppLoadErrorReporter(
                              message: _loadErrorMessage!,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  _loadErrorMessage!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          _buildDateTimeSummaryCard(context, l10n),
                          const SizedBox(height: 16),
                          _buildFieldCard(context, l10n),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
