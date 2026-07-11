import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_batch_option.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../items/domain/entities/item_transaction_meta.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../../items/domain/utils/item_uom_support.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../controllers/pos_checkout_draft_controller.dart';
import '../../domain/entities/pos_cart_models.dart';

class PosAddToCartSheet extends ConsumerStatefulWidget {
  const PosAddToCartSheet({super.key, required this.item});

  final ItemEntity item;

  @override
  ConsumerState<PosAddToCartSheet> createState() => _PosAddToCartSheetState();
}

class _PosAddToCartSheetState extends ConsumerState<PosAddToCartSheet> {
  static const ValueKey<String> _qtyDecrementKey = ValueKey<String>(
    'pos-add-to-cart-qty-decrement',
  );
  static const ValueKey<String> _qtyIncrementKey = ValueKey<String>(
    'pos-add-to-cart-qty-increment',
  );
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _batchController;
  late final TextEditingController _serialController;
  late final TextEditingController _expiryController;
  late final TextEditingController _qtyController;
  late final TextEditingController _priceController;
  late final TextEditingController _totalController;
  Timer? _batchRefreshDebounce;

  List<ItemUomRow> _uomRows = const <ItemUomRow>[];
  List<ItemBatchOption> _batchOptions = const <ItemBatchOption>[];
  String _selectedUom = '';
  double _conversionFactor = 1;
  bool _hasBatchNo = false;
  bool _hasSerialNo = false;
  bool _hasExpiryDate = false;
  bool _hydratingMeta = true;
  bool _hydratingBatches = false;
  bool _hydratingRate = false;
  bool _priceManuallyEdited = false;
  bool _suppressPriceListener = false;
  String _contextHint = '';
  String _effectiveWarehouse = '';
  String _effectivePostingDate = '';
  String _effectivePriceList = '';

  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    _batchController = TextEditingController();
    _serialController = TextEditingController();
    _expiryController = TextEditingController();
    _qtyController = TextEditingController(text: '1');
    _priceController = TextEditingController();
    _totalController = TextEditingController();
    _seedFallbackState();
    _qtyController.addListener(_handleQtyChanged);
    _priceController.addListener(_handlePriceChanged);
    _updateTotal();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_bootstrapped) {
      _bootstrapped = true;
      unawaited(_bootstrap());
    }
  }

  @override
  void dispose() {
    _batchRefreshDebounce?.cancel();
    _batchController.dispose();
    _serialController.dispose();
    _expiryController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    _totalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool showExpiryField =
        _hasExpiryDate ||
        _hasBatchNo ||
        _expiryController.text.trim().isNotEmpty;
    final bool expiryReadOnly =
        _hasBatchNo && (_hydratingBatches || _batchOptions.isNotEmpty);
    final List<String> batchChoices = _batchOptions
        .map((ItemBatchOption option) => option.batchNo)
        .toList(growable: false);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, insets.bottom + 16),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.posAddToCartTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
                AppHoverClearTextFormField(
                  readOnly: true,
                  initialValue: widget.item.itemName,
                  decoration: InputDecoration(
                    labelText: l10n.itemNameLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
              const SizedBox(height: 12),
              if (_uomRows.isNotEmpty)
                AppSearchableValueField(
                  key: ValueKey<String>(
                    'pos-uom-${widget.item.id}-${_selectedUom.trim()}-${_uomRows.length}',
                  ),
                  value: _selectedUom.trim().isEmpty ? null : _selectedUom,
                  labelText: l10n.uomLabel,
                  hintText: _hydratingMeta
                      ? l10n.loadingUomLabel
                      : l10n.selectUomLabel,
                  enabled: !_hydratingMeta,
                  entries: _uomRows
                      .map(
                        (ItemUomRow row) =>
                            AppMenuEntry(value: row.uom, label: row.uom),
                      )
                      .toList(growable: false),
                  onSelected: (String? value) {
                    final String normalized = (value ?? '').trim();
                    if (normalized.isEmpty) {
                      return;
                    }
                    setState(() {
                      _selectedUom = normalized;
                      _conversionFactor = resolveItemConversionFactor(
                        _uomRows,
                        _selectedUom,
                        fallback: _conversionFactor,
                      );
                    });
                    unawaited(_hydrateRate(force: true));
                  },
                )
              else
                AppHoverClearTextFormField(
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: l10n.uomLabel,
                    hintText: _hydratingMeta
                        ? l10n.loadingUomLabel
                        : l10n.noUomAvailableLabel,
                    border: const OutlineInputBorder(),
                    suffixIcon: _hydratingMeta
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                  ),
                ),
              if (_contextHint.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.45,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Text(
                    _contextHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              if (_hasBatchNo) ...<Widget>[
                const SizedBox(height: 12),
                if (_hydratingBatches)
                  AppLoadingValueField(label: l10n.loadingValidBatchesLabel)
                else if (batchChoices.length > 1)
                  AppSearchableMenuField(
                    controller: _batchController,
                    hintText: l10n.chooseBatchNumberHint,
                    options: batchChoices,
                    validator: (_) => _validateBatch(),
                    onSelected: (String? value) {
                      final String normalized = (value ?? '').trim();
                      if (normalized.isEmpty) {
                        return;
                      }
                      final ItemBatchOption? selected = _findBatchOption(normalized);
                      if (selected == null) {
                        return;
                      }
                      setState(() => _applyBatchSelection(selected));
                    },
                  )
                else
                  AppHoverClearTextFormField(
                    controller: _batchController,
                    readOnly: batchChoices.length == 1,
                    decoration: InputDecoration(
                      labelText: '${l10n.batchLabel} *',
                      border: const OutlineInputBorder(),
                      hintText: batchChoices.length == 1
                          ? l10n.autoFilledFromAvailableBatchHint
                          : l10n.enterBatchNumberHint,
                    ),
                    validator: (_) => _validateBatch(),
                  ),
              ],
              if (_hasSerialNo) ...<Widget>[
                const SizedBox(height: 12),
                AppHoverClearTextFormField(
                  controller: _serialController,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: '${l10n.serialLabel} *',
                    border: const OutlineInputBorder(),
                    helperText: l10n.requiredForThisItemLabel,
                  ),
                  validator: (String? value) {
                    if (_hasSerialNo && (value ?? '').trim().isEmpty) {
                      return l10n.serialRequiredMessage;
                    }
                    return null;
                  },
                ),
              ],
              if (showExpiryField) ...<Widget>[
                const SizedBox(height: 12),
                AppHoverClearTextFormField(
                  controller: _expiryController,
                  readOnly: expiryReadOnly,
                  decoration: InputDecoration(
                    labelText: l10n.expiryDateLabel,
                    border: const OutlineInputBorder(),
                    hintText: expiryReadOnly
                        ? l10n.autoFilledFromBatchHint
                        : AppDateFormat.currentFrappeDateFormat,
                    suffixIcon: Icon(
                      expiryReadOnly
                          ? Icons.event_available_outlined
                          : Icons.calendar_today_outlined,
                    ),
                  ),
                  onTap: expiryReadOnly ? null : _pickExpiryDate,
                  validator: _validateExpiryDate,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _buildQtyField(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppHoverClearTextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: l10n.priceLabel,
                        border: const OutlineInputBorder(),
                        suffixIcon: _hydratingRate
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : null,
                      ),
                      validator: (String? value) {
                        final double? parsed = _parseNumber(value);
                        if (parsed == null || parsed < 0) {
                          return l10n.enterPriceMessage;
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                controller: _totalController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: l10n.totalLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: Text(l10n.posAddToCartConfirmLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bootstrap() async {
    await _resolveLookupContext();
    await _hydrateItemMeta();
    await _hydrateRate(force: false);
    await _hydrateBatchOptions();
  }

  void _seedFallbackState() {
    _applyFetchedItemMeta(_fallbackTransactionMeta(), preferredUom: widget.item.stockUom);
    _setPriceText(widget.item.standardRate ?? 0);
  }

  ItemTransactionMeta _fallbackTransactionMeta() {
    final String itemCode = (widget.item.itemCode ?? widget.item.id).trim();
    final List<ItemUomRow> rows = widget.item.uomRows.isNotEmpty
        ? mergeItemUomRows(
            widget.item.uomRows,
            currentUom: widget.item.stockUom,
            currentConversionFactor: 1,
          )
        : <ItemUomRow>[
            ItemUomRow(
              uom: widget.item.stockUom.trim().isEmpty
                  ? 'Unit'
                  : widget.item.stockUom.trim(),
              conversionFactor: 1,
            ),
          ];
    return ItemTransactionMeta(
      itemCode: itemCode,
      uomRows: rows,
      hasBatchNo: widget.item.hasBatchNo,
      hasSerialNo: widget.item.hasSerialNo,
      hasExpiryDate: widget.item.hasExpiryDate,
    );
  }

  Future<void> _resolveLookupContext() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final PosCheckoutDraft draft = ref.read(posCheckoutDraftProvider);
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';
    final posProfile = username.isEmpty
        ? null
        : await ref
              .read(posProfilesControllerProvider.notifier)
              .getDefaultPosProfileForUser(username);
    if (!mounted) {
      return;
    }

    final String warehouse = draft.warehouse.trim().isNotEmpty
        ? draft.warehouse.trim()
        : posProfile?.warehouse.trim() ?? '';
    final String date = AppDateFormat.toServerDateString(
      draft.date.trim(),
      fallback: AppDateFormat.formatServerDate(DateTime.now()),
    );
    final String priceList = draft.priceList.trim().isNotEmpty
        ? draft.priceList.trim()
        : posProfile?.priceList.trim() ?? '';
    final List<String> hints = <String>[];
    if (warehouse.isEmpty) {
      hints.add(l10n.posBatchAutofillNeedsWarehouseHint);
    }
    if (priceList.isEmpty) {
      hints.add(l10n.posPriceAutofillNeedsPriceListHint);
    }

    setState(() {
      _effectiveWarehouse = warehouse;
      _effectivePostingDate = date;
      _effectivePriceList = priceList;
      _contextHint = hints.join('\n');
    });
  }

  Future<void> _hydrateItemMeta() async {
    setState(() => _hydratingMeta = true);
    try {
      final String itemCode = (widget.item.itemCode ?? widget.item.id).trim();
      final ItemTransactionMeta meta = await ref
          .read(salesInvoicesControllerProvider.notifier)
          .fetchItemTransactionMeta(itemCode);
      if (!mounted) {
        return;
      }
      setState(() {
        _applyFetchedItemMeta(meta, preferredUom: _selectedUom);
        _hydratingMeta = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _hydratingMeta = false);
      }
    }
  }

  void _applyFetchedItemMeta(
    ItemTransactionMeta meta, {
    String? preferredUom,
  }) {
    final List<ItemUomRow> mergedRows = mergeItemUomRows(
      meta.uomRows,
      currentUom: preferredUom ?? _selectedUom,
      currentConversionFactor: _conversionFactor,
    );
    _uomRows = mergedRows.isEmpty
        ? <ItemUomRow>[
            ItemUomRow(
              uom: 'Unit',
              conversionFactor: 1,
            ),
          ]
        : mergedRows;
    _selectedUom = resolveSelectedItemUom(
      _uomRows,
      preferredUom: preferredUom ?? widget.item.stockUom,
    );
    if (_selectedUom.isEmpty) {
      _selectedUom = _uomRows.first.uom;
    }
    _conversionFactor = resolveItemConversionFactor(
      _uomRows,
      _selectedUom,
      fallback: 1,
    );
    _hasBatchNo = meta.hasBatchNo || _batchController.text.trim().isNotEmpty;
    _hasSerialNo = meta.hasSerialNo || _serialController.text.trim().isNotEmpty;
    _hasExpiryDate =
        meta.hasExpiryDate || _expiryController.text.trim().isNotEmpty;
    if (!_hasBatchNo) {
      _batchOptions = const <ItemBatchOption>[];
      _batchController.clear();
    }
    if (!_hasSerialNo) {
      _serialController.clear();
    }
    if (!_hasExpiryDate && !_hasBatchNo) {
      _expiryController.clear();
    }
  }

  Future<void> _hydrateRate({required bool force}) async {
    final String itemCode = (widget.item.itemCode ?? widget.item.id).trim();
    if (itemCode.isEmpty || _effectivePriceList.isEmpty) {
      return;
    }
    setState(() => _hydratingRate = true);
    try {
      final Map<String, Map<String, double>> rates = await ref
          .read(salesInvoicesControllerProvider.notifier)
          .fetchItemRateMap(
            priceList: _effectivePriceList,
            itemCodes: <String>[itemCode],
            postingDate: _effectivePostingDate.trim().isNotEmpty
                ? _effectivePostingDate.trim()
                : null,
          );
      if (!mounted) {
        return;
      }
      final Map<String, double>? ratesByUom = rates[itemCode];
      final double? rate = _resolveRateForUom(
        ratesByUom,
        _selectedUom,
        uomRows: _uomRows,
      );
      if (rate != null &&
          (force ||
              !_priceManuallyEdited ||
              _priceController.text.trim().isEmpty)) {
        _setPriceText(rate);
      } else if (force &&
          ratesByUom != null &&
          ratesByUom.isNotEmpty &&
          (_priceController.text.trim().isNotEmpty)) {
        _setPriceText(0);
      }
    } catch (_) {
      // Keep the current price if lookup fails.
    } finally {
      if (mounted) {
        setState(() => _hydratingRate = false);
      }
    }
  }

  Future<void> _hydrateBatchOptions() async {
    if (!_hasBatchNo) {
      if (mounted) {
        setState(() {
          _hydratingBatches = false;
          _batchOptions = const <ItemBatchOption>[];
        });
      }
      return;
    }

    final String itemCode = (widget.item.itemCode ?? widget.item.id).trim();
    final double qty = (_parseNumber(_qtyController.text) ?? 0).abs();
    if (itemCode.isEmpty ||
        _effectiveWarehouse.isEmpty ||
        _effectivePostingDate.isEmpty ||
        qty <= 0) {
      if (mounted) {
        setState(() {
          _hydratingBatches = false;
          _batchOptions = const <ItemBatchOption>[];
        });
      }
      return;
    }

    setState(() => _hydratingBatches = true);
    try {
      final List<ItemBatchOption> options = await ref
          .read(salesInvoicesControllerProvider.notifier)
          .fetchValidBatchOptions(
            itemCode: itemCode,
            warehouse: _effectiveWarehouse,
            postingDate: _effectivePostingDate,
            qty: qty,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _hydratingBatches = false;
        _batchOptions = List<ItemBatchOption>.unmodifiable(options);
        final String currentBatch = _batchController.text.trim();
        if (options.length == 1) {
          _applyBatchSelection(options.first);
          return;
        }
        if (currentBatch.isNotEmpty) {
          final ItemBatchOption? matched = _findBatchOption(currentBatch);
          if (matched != null) {
            _applyBatchSelection(
              matched,
              overwriteBatch: false,
              overwriteExpiry: true,
            );
            return;
          }
          _batchController.clear();
          _expiryController.clear();
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _hydratingBatches = false;
          _batchOptions = const <ItemBatchOption>[];
        });
      }
    }
  }

  ItemBatchOption? _findBatchOption(String batchNo) {
    return _batchOptions.cast<ItemBatchOption?>().firstWhere(
      (ItemBatchOption? option) => option?.batchNo == batchNo,
      orElse: () => null,
    );
  }

  void _applyBatchSelection(
    ItemBatchOption option, {
    bool overwriteBatch = true,
    bool overwriteExpiry = true,
  }) {
    if (overwriteBatch) {
      _batchController.text = option.batchNo;
    }
    if (overwriteExpiry) {
      _expiryController.text = option.expiryDate == null
          ? ''
          : AppDateFormat.formatDisplayDate(option.expiryDate);
    }
  }

  double? _resolveRateForUom(
    Map<String, double>? ratesByUom,
    String? uom, {
    Iterable<ItemUomRow> uomRows = const <ItemUomRow>[],
  }) {
    if (ratesByUom == null || ratesByUom.isEmpty) {
      return null;
    }
    final String normalizedUom = (uom ?? '').trim().toLowerCase();
    final Map<String, double> normalizedRates = <String, double>{};
    for (final MapEntry<String, double> entry in ratesByUom.entries) {
      final String key = entry.key.trim().toLowerCase();
      normalizedRates.putIfAbsent(key, () => entry.value);
    }

    final double? explicitRate = normalizedRates[normalizedUom];
    if (normalizedUom.isNotEmpty && explicitRate != null) {
      return explicitRate;
    }
    final double? selectedConversionFactor = _conversionFactorForUom(
      uomRows,
      normalizedUom,
    );
    if (selectedConversionFactor != null && selectedConversionFactor > 0) {
      final double? defaultRate = normalizedRates[''];
      if (defaultRate != null) {
        return defaultRate * selectedConversionFactor;
      }

      for (final MapEntry<String, double> entry in normalizedRates.entries) {
        final String sourceUom = entry.key.trim();
        if (sourceUom.isEmpty) {
          continue;
        }
        final double? sourceConversionFactor = _conversionFactorForUom(
          uomRows,
          sourceUom,
        );
        if (sourceConversionFactor == null || sourceConversionFactor <= 0) {
          continue;
        }
        final double ratePerStockUom = entry.value / sourceConversionFactor;
        return ratePerStockUom * selectedConversionFactor;
      }
    }

    final double? defaultRate = normalizedRates[''];
    if (defaultRate != null) {
      return defaultRate;
    }
    return normalizedRates.values.first;
  }

  double? _conversionFactorForUom(
    Iterable<ItemUomRow> uomRows,
    String normalizedUom,
  ) {
    if (normalizedUom.isEmpty) {
      return 1;
    }
    for (final ItemUomRow row in uomRows) {
      if (row.uom.trim().toLowerCase() == normalizedUom) {
        return row.conversionFactor > 0 ? row.conversionFactor : 1;
      }
    }
    return null;
  }

  Widget _buildQtyField() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double currentQty = _currentQtyValue;
    return TextFormField(
      controller: _qtyController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        labelText: l10n.qtyLabel,
        border: const OutlineInputBorder(),
        prefixIcon: IconButton(
          key: _qtyDecrementKey,
          onPressed: currentQty <= 1 ? null : _decrementQty,
          tooltip: l10n.posDecreaseQuantityTooltip,
          icon: const Icon(Icons.remove_rounded),
        ),
        suffixIcon: IconButton(
          key: _qtyIncrementKey,
          onPressed: _incrementQty,
          tooltip: l10n.posIncreaseQuantityTooltip,
          icon: const Icon(Icons.add_rounded),
        ),
      ),
      validator: (String? value) {
        final double? parsed = _parseNumber(value);
        if (parsed == null || parsed <= 0) {
          return l10n.enterQtyMessage;
        }
        return null;
      },
    );
  }

  void _handleQtyChanged() {
    _updateTotal();
    _batchRefreshDebounce?.cancel();
    _batchRefreshDebounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(_hydrateBatchOptions());
    });
  }

  void _handlePriceChanged() {
    if (!_suppressPriceListener) {
      _priceManuallyEdited = true;
    }
    _updateTotal();
  }

  double get _currentQtyValue {
    final double? parsed = _parseNumber(_qtyController.text);
    if (parsed == null || parsed <= 0) {
      return 1;
    }
    return parsed;
  }

  void _incrementQty() => _changeQtyBy(1);

  void _decrementQty() => _changeQtyBy(-1);

  void _changeQtyBy(double delta) {
    final double nextQty = (_currentQtyValue + delta).clamp(1, 999999999);
    final String display = _formatEditable(nextQty);
    _qtyController
      ..text = display
      ..selection = TextSelection.collapsed(offset: display.length);
  }

  Future<void> _pickExpiryDate() async {
    final DateTime initialDate =
        AppDateFormat.parseFlexibleDate(_expiryController.text.trim()) ??
        DateTime.now();
    final DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted || selectedDate == null) {
      return;
    }
    setState(() {
      _expiryController.text = AppDateFormat.formatDisplayDate(selectedDate);
    });
  }

  String? _validateBatch() {
    if (_hasBatchNo && _batchController.text.trim().isEmpty) {
      return AppLocalizations.of(context)!.batchRequiredMessage;
    }
    return null;
  }

  String? _validateExpiryDate(String? value) {
    final String normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return null;
    }
    if (AppDateFormat.parseFlexibleDate(normalized) == null) {
      return AppLocalizations.of(context)!.validExpiryDateMessage;
    }
    return null;
  }

  void _updateTotal() {
    final double qty = _parseNumber(_qtyController.text) ?? 0;
    final double price = _parseNumber(_priceController.text) ?? 0;
    _totalController.text = NumberDisplay.amount(qty * price);
    if (mounted) {
      setState(() {});
    }
  }

  void _setPriceText(double value) {
    _suppressPriceListener = true;
    _priceController.text = _formatEditable(value);
    _suppressPriceListener = false;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final double qty = _parseNumber(_qtyController.text) ?? 0;
    final double price = _parseNumber(_priceController.text) ?? 0;
    Navigator.of(context).pop(
      PosCartDraft(
        uom: _selectedUom.trim(),
        conversionFactor: _conversionFactor <= 0 ? 1 : _conversionFactor,
        batchNo: _batchController.text.trim(),
        serialNo: _serialController.text.trim(),
        expiryDate: AppDateFormat.toServerDateString(
          _expiryController.text.trim(),
          fallback: '',
        ),
        qty: qty,
        price: price,
      ),
    );
  }

  double? _parseNumber(String? value) {
    final String normalized = (value ?? '').replaceAll(',', '').trim();
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }

  String _formatEditable(num value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return NumberDisplay.decimal(value);
  }
}
