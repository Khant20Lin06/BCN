import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../items/domain/entities/item_batch_option.dart';
import '../../../items/domain/entities/item_transaction_meta.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../../items/domain/utils/item_uom_support.dart';
import '../../../purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import '../../domain/entities/pop_models.dart';
import '../controllers/pop_cart_controller.dart';

class PopAddToCartSheet extends ConsumerStatefulWidget {
  const PopAddToCartSheet({super.key, required this.item});

  final PopCatalogItem item;

  @override
  ConsumerState<PopAddToCartSheet> createState() => _PopAddToCartSheetState();
}

class _PopBatchChoice {
  const _PopBatchChoice({
    required this.batchNo,
    required this.label,
    required this.isNew,
    this.expiryDate,
  });

  final String batchNo;
  final String label;
  final bool isNew;
  final DateTime? expiryDate;
}

class _PopAddToCartSheetState extends ConsumerState<PopAddToCartSheet> {
  static const ValueKey<String> _qtyDecrementKey = ValueKey<String>(
    'pop-add-to-cart-qty-decrement',
  );
  static const ValueKey<String> _qtyIncrementKey = ValueKey<String>(
    'pop-add-to-cart-qty-increment',
  );
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _batchController;
  late final TextEditingController _serialController;
  late final TextEditingController _expiryController;
  late final TextEditingController _qtyController;
  late final TextEditingController _rateController;
  late final TextEditingController _totalController;
  List<ItemUomRow> _uomRows = const <ItemUomRow>[];
  List<ItemBatchOption> _batchOptions = const <ItemBatchOption>[];
  List<_PopBatchChoice> _batchChoices = const <_PopBatchChoice>[];
  String _selectedUom = '';
  double _conversionFactor = 1;
  bool _hasBatchNo = false;
  bool _selectedBatchIsNew = false;
  bool _hasSerialNo = false;
  bool _hasExpiryDate = false;
  bool _hydratingMeta = true;
  final bool _hydratingBatches = false;
  bool _hydratingRate = false;
  bool _suppressRateListener = false;
  String _generatedBatchNo = '';

  @override
  void initState() {
    super.initState();
    _batchController = TextEditingController();
    _serialController = TextEditingController();
    _expiryController = TextEditingController();
    _qtyController = TextEditingController(text: '1');
    _rateController = TextEditingController();
    _totalController = TextEditingController();
    _seedFallbackState();
    _qtyController.addListener(_handleQtyChanged);
    _rateController.addListener(_handleRateChanged);
    _expiryController.addListener(_handleExpiryChanged);
    _updateTotal();
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    _batchController.dispose();
    _serialController.dispose();
    _expiryController.dispose();
    _qtyController.dispose();
    _rateController.dispose();
    _totalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final bool showBatchField = _showBatchField;
    final bool showExpiryField = _showExpiryField;
    final bool expiryReadOnly =
        showBatchField &&
        (_hydratingBatches ||
            (!_selectedBatchIsNew && _batchController.text.trim().isNotEmpty));
    final String? batchHelperText = _buildBatchHelperText();
    final List<AppMenuEntry> batchEntries = _batchChoices
        .map(
          (_PopBatchChoice choice) =>
              AppMenuEntry(value: choice.batchNo, label: choice.label),
        )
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
                'Add Purchase Item',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                readOnly: true,
                initialValue: widget.item.label,
                decoration: const InputDecoration(
                  labelText: 'Item',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (_uomRows.isNotEmpty)
                AppSearchableValueField(
                  key: ValueKey<String>(
                    'pop-uom-${widget.item.id}-${_selectedUom.trim()}-${_uomRows.length}',
                  ),
                  value: _selectedUom.trim().isEmpty ? null : _selectedUom,
                  hintText: _hydratingMeta ? 'Loading UOM...' : 'Select UOM',
                  labelText: 'UOM',
                  entries: _uomRows
                      .map(
                        (ItemUomRow row) =>
                            AppMenuEntry(value: row.uom, label: row.uom),
                      )
                      .toList(growable: false),
                  enabled: !_hydratingMeta,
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
                    unawaited(_hydrateSuggestedRate());
                  },
                )
              else
                AppHoverClearTextFormField(
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'UOM',
                    hintText: _hydratingMeta ? 'Loading UOM...' : 'No UOM available',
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
              if (showBatchField) ...<Widget>[
                const SizedBox(height: 12),
                if (batchEntries.length > 1)
                  AppSearchableValueField(
                    key: ValueKey<String>(
                      'pop-batch-${widget.item.id}-${_batchChoices.length}-${_batchController.text.trim()}-${_selectedBatchIsNew ? 'new' : 'old'}',
                    ),
                    value: _batchController.text.trim().isEmpty
                        ? null
                        : _batchController.text.trim(),
                    displayText: _selectedBatchChoice?.label,
                    hintText: _hydratingBatches
                        ? 'Loading valid batches...'
                        : 'Choose batch number',
                    labelText: 'Batch *',
                    entries: batchEntries,
                    enabled: !_hydratingBatches,
                    validator: (_) => _validateBatch(),
                    onSelected: (String? value) {
                      final String normalized = (value ?? '').trim();
                      if (normalized.isEmpty) {
                        return;
                      }
                      final _PopBatchChoice? selected = _findBatchChoice(
                        normalized,
                      );
                      if (selected == null) {
                        return;
                      }
                      setState(() => _applyBatchChoice(selected));
                    },
                  )
                else
                  AppHoverClearTextFormField(
                    controller: _batchController,
                    readOnly:
                        !_supportsBatchTracking ||
                        (_batchChoices.length == 1 && !_selectedBatchIsNew),
                    decoration: InputDecoration(
                      labelText: 'Batch *',
                      border: const OutlineInputBorder(),
                      hintText: _hydratingMeta
                          ? 'Checking batch setup...'
                          : !_supportsBatchTracking
                              ? 'Batch tracking is not enabled for this item'
                              : _batchChoices.length == 1 && !_selectedBatchIsNew
                                  ? 'Auto-filled from available batch'
                                  : _canCreateNewBatch
                                      ? 'Auto-created new batch'
                                      : 'Enter batch number',
                      helperText: batchHelperText,
                      suffixIcon: (_hydratingMeta || _hydratingBatches)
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
                    validator: (_) => _validateBatch(),
                  ),
                if (batchEntries.length > 1 && batchHelperText != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      batchHelperText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
              if (_hasSerialNo) ...<Widget>[
                const SizedBox(height: 12),
                AppHoverClearTextFormField(
                  controller: _serialController,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Serial *',
                    border: OutlineInputBorder(),
                    helperText: 'Required for this item',
                  ),
                  validator: (String? value) {
                    if (_hasSerialNo && (value ?? '').trim().isEmpty) {
                      return 'Serial is required';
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
                    labelText: 'Expiry Date',
                    border: const OutlineInputBorder(),
                    hintText: expiryReadOnly
                        ? 'Auto-filled from batch'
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
                      controller: _rateController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Rate',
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
                          return 'Enter rate';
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
                decoration: const InputDecoration(
                  labelText: 'Total',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text('Add To POP Cart'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bootstrap() async {
    await _hydrateItemMeta();
    await _hydrateSuggestedRate();
  }

  void _seedFallbackState() {
    final List<ItemUomRow> rows = <ItemUomRow>[
      ItemUomRow(
        uom: widget.item.stockUom.trim().isEmpty ? 'Unit' : widget.item.stockUom,
        conversionFactor: 1,
      ),
    ];
    _applyFetchedItemMeta(
      ItemTransactionMeta(
        itemCode: widget.item.itemCode.trim(),
        uomRows: rows,
        hasBatchNo: widget.item.hasBatchNo,
        createNewBatch: widget.item.createNewBatch,
        hasSerialNo: widget.item.hasSerialNo,
        hasExpiryDate: widget.item.hasExpiryDate,
      ),
    );
    _setRateText(widget.item.suggestedRate ?? 0);
  }

  Future<void> _hydrateItemMeta() async {
    setState(() => _hydratingMeta = true);
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    try {
      final ItemTransactionMeta meta = await controller.fetchItemTransactionMeta(
        widget.item.itemCode,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _applyFetchedItemMeta(meta);
        _hydratingMeta = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _hydratingMeta = false);
    }
  }

  Future<void> _hydrateSuggestedRate() async {
    final String itemCode = widget.item.itemCode.trim();
    if (itemCode.isEmpty) {
      return;
    }
    setState(() => _hydratingRate = true);
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    try {
      final Map<String, Map<String, double>> rates = await controller
          .fetchItemRateMap(itemCodes: <String>[itemCode]);
      if (!mounted) {
        return;
      }
      final Map<String, double>? ratesByUom = rates[itemCode];
      final double? rate = _resolveRateForUom(
        ratesByUom,
        _selectedUom,
        uomRows: _uomRows,
      );
      if (rate != null && rate >= 0) {
        _setRateText(rate);
      } else if (ratesByUom != null &&
          ratesByUom.isNotEmpty &&
          _rateController.text.trim().isNotEmpty) {
        _setRateText(0);
      }
    } catch (_) {
      // Keep fallback rate.
    } finally {
      if (mounted) {
        setState(() => _hydratingRate = false);
      }
    }
  }

  void _applyFetchedItemMeta(ItemTransactionMeta meta) {
    final List<ItemUomRow> mergedRows = mergeItemUomRows(
      meta.uomRows,
      currentUom: _selectedUom.isEmpty ? widget.item.stockUom : _selectedUom,
      currentConversionFactor: _conversionFactor,
    );
    final String resolvedUom = resolveSelectedItemUom(
      mergedRows,
      preferredUom: _selectedUom.isEmpty ? widget.item.stockUom : _selectedUom,
    );
    _uomRows = mergedRows;
    _selectedUom = resolvedUom.isEmpty ? widget.item.stockUom : resolvedUom;
    _conversionFactor = resolveItemConversionFactor(
      mergedRows,
      _selectedUom,
      fallback: 1,
    );
    _hasBatchNo = meta.hasBatchNo || widget.item.hasBatchNo;
    _hasSerialNo = meta.hasSerialNo || widget.item.hasSerialNo;
    _hasExpiryDate = meta.hasExpiryDate || widget.item.hasExpiryDate;
    _primeNewBatchDraft();
    _batchOptions = _mergeBatchOptions(const <ItemBatchOption>[]);
    _syncBatchChoices();
  }

  bool get _showBatchField => false;

  bool get _showExpiryField => false;

  bool get _supportsBatchTracking =>
      _hasBatchNo || widget.item.hasBatchNo || _batchOptions.isNotEmpty;

  bool get _canCreateNewBatch => _supportsBatchTracking;

  _PopBatchChoice? get _selectedBatchChoice {
    final String normalized = _batchController.text.trim().toLowerCase();
    if (normalized.isEmpty) {
      return null;
    }
    for (final _PopBatchChoice choice in _batchChoices) {
      if (choice.batchNo.trim().toLowerCase() == normalized) {
        return choice;
      }
    }
    return null;
  }

  _PopBatchChoice? _findBatchChoice(String batchNo) {
    final String normalized = batchNo.trim().toLowerCase();
    for (final _PopBatchChoice choice in _batchChoices) {
      if (choice.batchNo.trim().toLowerCase() == normalized) {
        return choice;
      }
    }
    return null;
  }

  void _applyBatchChoice(_PopBatchChoice choice) {
    final bool wasNew = _selectedBatchIsNew;
    _selectedBatchIsNew = choice.isNew;
    _batchController.text = choice.batchNo;
    if (choice.isNew) {
      _generatedBatchNo = choice.batchNo.trim();
      if (!wasNew) {
        _expiryController.clear();
      }
      return;
    }
    final DateTime? expiry = choice.expiryDate;
    if (expiry != null) {
      _expiryController.text = AppDateFormat.formatDisplayDate(expiry);
    } else {
      _expiryController.clear();
    }
  }

  List<ItemBatchOption> _mergeBatchOptions(List<ItemBatchOption> serverOptions) {
    final List<ItemBatchOption> merged = <ItemBatchOption>[];
    final Map<String, int> indexByBatch = <String, int>{};

    void append(ItemBatchOption option) {
      final String batchNo = option.batchNo.trim();
      if (batchNo.isEmpty) {
        return;
      }
      final String key = batchNo.toLowerCase();
      final int? existingIndex = indexByBatch[key];
      if (existingIndex != null) {
        final ItemBatchOption existing = merged[existingIndex];
        if (existing.expiryDate == null && option.expiryDate != null) {
          merged[existingIndex] = ItemBatchOption(
            batchNo: existing.batchNo,
            expiryDate: option.expiryDate,
          );
        }
        return;
      }
      indexByBatch[key] = merged.length;
      merged.add(option);
    }

    for (final ItemBatchOption option in _cartBatchOptionsForItem()) {
      append(option);
    }
    for (final ItemBatchOption option in serverOptions) {
      append(option);
    }
    return List<ItemBatchOption>.unmodifiable(merged);
  }

  List<ItemBatchOption> _cartBatchOptionsForItem() {
    final List<PopCartEntry> entries = ref.read(popCartControllerProvider);
    return entries
        .where(_matchesCurrentItem)
        .map((PopCartEntry entry) {
          final DateTime? expiry = AppDateFormat.parseFlexibleDate(
            entry.expiryDate.trim(),
          );
          return ItemBatchOption(
            batchNo: entry.batchNo.trim(),
            expiryDate: expiry,
          );
        })
        .where((ItemBatchOption option) => option.batchNo.trim().isNotEmpty)
        .toList(growable: false);
  }

  bool _matchesCurrentItem(PopCartEntry entry) {
    final String currentId = widget.item.id.trim().toLowerCase();
    final String currentCode = widget.item.itemCode.trim().toLowerCase();
    return entry.item.id.trim().toLowerCase() == currentId ||
        entry.item.itemCode.trim().toLowerCase() == currentCode;
  }

  void _syncBatchChoices() {
    final String previousBatchNo = _batchController.text.trim();
    final bool preferredNew = _selectedBatchIsNew;
    final List<_PopBatchChoice> nextChoices = _batchOptions
        .map(
          (ItemBatchOption option) => _PopBatchChoice(
            batchNo: option.batchNo,
            label: 'Existing Batch - ${option.batchNo}',
            isNew: false,
            expiryDate: option.expiryDate,
          ),
        )
        .toList(growable: true);

    if (_canCreateNewBatch) {
      final String newBatchNo = _resolveGeneratedBatchNo(
        preferredBatchNo: previousBatchNo,
        preferredNew: preferredNew,
      );
      nextChoices.add(
        _PopBatchChoice(
          batchNo: newBatchNo,
          label: 'New Batch - $newBatchNo',
          isNew: true,
        ),
      );
    }

    _batchChoices = List<_PopBatchChoice>.unmodifiable(nextChoices);

    _PopBatchChoice? selected;
    if (previousBatchNo.isNotEmpty) {
      selected = _findChoiceIn(nextChoices, previousBatchNo);
    }
    selected ??= _firstExistingBatchChoice(nextChoices);
    selected ??= _firstNewBatchChoice(nextChoices);
    selected ??= nextChoices.isNotEmpty ? nextChoices.first : null;

    if (selected != null) {
      _applyBatchChoice(selected);
      return;
    }

    _selectedBatchIsNew = false;
    _batchController.clear();
    if (!_hasExpiryDate) {
      _expiryController.clear();
    }
  }

  void _primeNewBatchDraft() {
    if (!_canCreateNewBatch) {
      return;
    }
    if (_generatedBatchNo.trim().isEmpty) {
      _generatedBatchNo = _buildAutoCreatedBatchNumber();
    }
  }

  _PopBatchChoice? _firstExistingBatchChoice(List<_PopBatchChoice> choices) {
    for (final _PopBatchChoice choice in choices) {
      if (!choice.isNew) {
        return choice;
      }
    }
    return null;
  }

  _PopBatchChoice? _firstNewBatchChoice(List<_PopBatchChoice> choices) {
    for (final _PopBatchChoice choice in choices) {
      if (choice.isNew) {
        return choice;
      }
    }
    return null;
  }

  _PopBatchChoice? _findChoiceIn(
    List<_PopBatchChoice> choices,
    String batchNo,
  ) {
    final String normalized = batchNo.trim().toLowerCase();
    for (final _PopBatchChoice choice in choices) {
      if (choice.batchNo.trim().toLowerCase() == normalized) {
        return choice;
      }
    }
    return null;
  }

  String _resolveGeneratedBatchNo({
    required String preferredBatchNo,
    required bool preferredNew,
  }) {
    if (preferredNew && preferredBatchNo.trim().isNotEmpty) {
      _generatedBatchNo = preferredBatchNo.trim();
      return _generatedBatchNo;
    }
    if (_generatedBatchNo.trim().isEmpty) {
      _generatedBatchNo = _buildAutoCreatedBatchNumber();
    }
    return _generatedBatchNo;
  }

  String? _buildBatchHelperText() {
    if (_hydratingMeta) {
      return 'Checking item batch configuration...';
    }
    if (!_supportsBatchTracking) {
      return 'This item is not configured for batch tracking on the server, so New Batch is unavailable.';
    }
    final bool hasExistingBatch = _batchChoices.any(
      (_PopBatchChoice choice) => !choice.isNew,
    );
    final bool hasNewBatch = _batchChoices.any(
      (_PopBatchChoice choice) => choice.isNew,
    );
    if (hasNewBatch && !hasExistingBatch) {
      return 'No existing batch found. A new batch will be created automatically.';
    }
    if (hasNewBatch && hasExistingBatch) {
      return 'Choose an existing batch or create a new batch.';
    }
    return null;
  }

  void _handleQtyChanged() {
    _updateTotal();
  }

  void _handleRateChanged() {
    if (_suppressRateListener) {
      return;
    }
    _updateTotal();
  }

  void _handleExpiryChanged() {
    if (!_selectedBatchIsNew) {
      return;
    }
    _refreshGeneratedBatchFromExpiry();
  }

  Widget _buildQtyField() {
    final double currentQty = _currentQtyValue;
    return TextFormField(
      controller: _qtyController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        labelText: 'Qty',
        border: const OutlineInputBorder(),
        prefixIcon: IconButton(
          key: _qtyDecrementKey,
          onPressed: currentQty <= 1 ? null : _decrementQty,
          tooltip: 'Decrease quantity',
          icon: const Icon(Icons.remove_rounded),
        ),
        suffixIcon: IconButton(
          key: _qtyIncrementKey,
          onPressed: _incrementQty,
          tooltip: 'Increase quantity',
          icon: const Icon(Icons.add_rounded),
        ),
      ),
      validator: (String? value) {
        final double? parsed = _parseNumber(value);
        if (parsed == null || parsed <= 0) {
          return 'Enter qty';
        }
        return null;
      },
    );
  }

  void _setRateText(double value) {
    _suppressRateListener = true;
    _rateController.text = NumberDisplay.amount(value);
    _suppressRateListener = false;
    _updateTotal();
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

  void _updateTotal() {
    final double qty = _parseNumber(_qtyController.text) ?? 0;
    final double rate = _parseNumber(_rateController.text) ?? 0;
    _totalController.text = NumberDisplay.amount(qty * rate);
  }

  Future<void> _pickExpiryDate() async {
    final DateTime initialDate =
        AppDateFormat.parseFlexibleDate(_expiryController.text.trim()) ??
        DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted || picked == null) {
      return;
    }
    _expiryController.text = AppDateFormat.formatDisplayDate(picked);
  }

  String? _validateBatch() {
    if (_supportsBatchTracking && _batchController.text.trim().isEmpty) {
      return 'Batch is required';
    }
    return null;
  }

  String _buildAutoCreatedBatchNumber() {
    final String base = _buildDateBasedBatchNumber();
    final Set<String> reserved = <String>{
      ..._batchOptions
          .map((ItemBatchOption option) => option.batchNo.trim().toLowerCase())
          .where((String value) => value.isNotEmpty),
      ..._cartBatchOptionsForItem()
          .map((ItemBatchOption option) => option.batchNo.trim().toLowerCase())
          .where((String value) => value.isNotEmpty),
    };

    if (!reserved.contains(base.toLowerCase())) {
      return base;
    }

    for (int suffix = 1; suffix < 100; suffix++) {
      final String candidate = '$base-${suffix.toString().padLeft(2, '0')}';
      if (!reserved.contains(candidate.toLowerCase())) {
        return candidate;
      }
    }

    final String timestampSuffix =
        (DateTime.now().millisecondsSinceEpoch % 1000).toString().padLeft(
          3,
          '0',
        );
    return '$base-$timestampSuffix';
  }

  String _buildDateBasedBatchNumber() {
    final DateTime date =
        AppDateFormat.parseFlexibleDate(_expiryController.text.trim()) ??
        DateTime.now();
    return '${date.year.toString().padLeft(4, '0')}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';
  }

  void _refreshGeneratedBatchFromExpiry() {
    final String previousGenerated = _generatedBatchNo.trim();
    final String currentBatch = _batchController.text.trim();
    if (currentBatch.isNotEmpty &&
        previousGenerated.isNotEmpty &&
        currentBatch != previousGenerated) {
      return;
    }

    final String nextGenerated = _buildAutoCreatedBatchNumber();
    _generatedBatchNo = nextGenerated;
    if (currentBatch != nextGenerated) {
      _batchController.text = nextGenerated;
    }
  }

  String? _validateExpiryDate(String? value) {
    final String normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return null;
    }
    if (AppDateFormat.parseFlexibleDate(normalized) == null) {
      return 'Enter a valid expiry date';
    }
    return null;
  }

  double? _parseNumber(String? value) {
    final String normalized = (value ?? '').trim().replaceAll(',', '');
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final double? qty = _parseNumber(_qtyController.text);
    final double? rate = _parseNumber(_rateController.text);
    if (qty == null || qty <= 0 || rate == null || rate < 0) {
      return;
    }
    final String selectedUom = _selectedUom.trim();
    if (selectedUom.isEmpty) {
      return;
    }
    Navigator.of(context).pop(
      PopCartDraft(
        uom: selectedUom,
        conversionFactor: _conversionFactor,
        batchNo: '',
        serialNo: _serialController.text.trim(),
        expiryDate: '',
        qty: qty,
        rate: rate,
      ),
    );
  }
}
