import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../stock_balances/presentation/controllers/stock_balances_controller.dart';
import '../../domain/entities/item_entity.dart';
import '../../domain/entities/item_uom_row.dart';
import '../controllers/item_form_controller.dart';
import '../controllers/items_controller.dart';
import '../state/item_form_state.dart';
import '../utils/item_form_visibility.dart';
import 'item_scan_page.dart';

class ItemFormPage extends ConsumerStatefulWidget {
  const ItemFormPage({super.key, this.itemId});

  final String? itemId;

  bool get isEdit => itemId != null;

  @override
  ConsumerState<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends ConsumerState<ItemFormPage> {
  static const Set<String> _systemDefaultUoms = <String>{
    'box',
    'case',
    'day',
    'g',
    'gram',
    'hour',
    'kg',
    'kilogram',
    'litre',
    'ltr',
    'm',
    'meter',
    'month',
    'nos',
    'pack',
    'pair',
    'pcs',
    'piece',
    'set',
    'unit',
    'week',
    'year',
  };

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _itemCodeController;
  late final TextEditingController _itemNameController;
  late final TextEditingController _itemGroupController;
  late final TextEditingController _brandController;
  late final TextEditingController _uomController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _warehouseController;
  late final TextEditingController _actualQtyController;
  late final TextEditingController _openingStockController;
  late final TextEditingController _valuationController;
  late final TextEditingController _standardRateController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _shelfLifeDaysController;
  late final ImagePicker _imagePicker;
  DoctypeLiveRefreshBinding? _liveRefreshBinding;
  ProviderSubscription<ItemFormState>? _itemFormSubscription;

  bool _hydratedFromItem = false;
  bool _uploadingImage = false;
  bool _disabled = false;
  bool _hasVariants = false;
  bool _maintainStock = true;
  bool _hasBatchNo = false;
  bool _createNewBatch = false;
  bool _hasSerialNo = false;
  bool _hasExpiryDate = false;
  String? _existingImage;
  String? _pickedImagePath;
  bool _removeImageRequested = false;
  bool _inventorySnapshotLoaded = false;
  bool _hasLocalChanges = false;
  bool _suspendDirtyTracking = false;
  bool _seededCreateDefaults = false;
  String _lastSyncedStockUom = '';
  List<String> _brandOptions = const <String>[];
  List<_ItemUomRowDraft> _uomRows = <_ItemUomRowDraft>[];

  @override
  void initState() {
    super.initState();
    _itemCodeController = TextEditingController();
    _itemNameController = TextEditingController();
    _itemGroupController = TextEditingController();
    _brandController = TextEditingController();
    _uomController = TextEditingController();
    _barcodeController = TextEditingController();
    _warehouseController = TextEditingController();
    _actualQtyController = TextEditingController();
    _openingStockController = TextEditingController();
    _valuationController = TextEditingController();
    _standardRateController = TextEditingController();
    _descriptionController = TextEditingController();
    _shelfLifeDaysController = TextEditingController();
    _imagePicker = ImagePicker();
    _attachDirtyListeners();
    _itemFormSubscription = ref.listenManual<ItemFormState>(
      itemFormControllerProvider,
      (ItemFormState? previous, ItemFormState next) {
        _handleCreateDefaults(next);
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(itemFormControllerProvider.notifier)
          .initialize(itemId: widget.itemId);
      _attachLiveRefreshBinding();
    });
  }

  @override
  void dispose() {
    _itemFormSubscription?.close();
    _liveRefreshBinding?.dispose();
    _itemCodeController.dispose();
    _itemNameController.dispose();
    _itemGroupController.dispose();
    _brandController.dispose();
    _uomController.dispose();
    _barcodeController.dispose();
    _warehouseController.dispose();
    _actualQtyController.dispose();
    _openingStockController.dispose();
    _valuationController.dispose();
    _standardRateController.dispose();
    _descriptionController.dispose();
    _shelfLifeDaysController.dispose();
    _disposeUomRows();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ItemFormPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemId == widget.itemId) {
      return;
    }
    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = null;
    _hydratedFromItem = false;
    _inventorySnapshotLoaded = false;
    _hasLocalChanges = false;
    _seededCreateDefaults = false;
    _resetUomRows();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(itemFormControllerProvider.notifier)
          .initialize(itemId: widget.itemId);
      _attachLiveRefreshBinding();
    });
  }

  void _attachDirtyListeners() {
    for (final TextEditingController controller in <TextEditingController>[
      _itemNameController,
      _itemGroupController,
      _brandController,
      _uomController,
      _barcodeController,
      _openingStockController,
      _valuationController,
      _standardRateController,
      _descriptionController,
      _shelfLifeDaysController,
    ]) {
      controller.addListener(_markDirty);
    }
  }

  void _disposeUomRows() {
    for (final _ItemUomRowDraft row in _uomRows) {
      row.dispose();
    }
  }

  void _resetUomRows() {
    _disposeUomRows();
    _uomRows = <_ItemUomRowDraft>[];
    _lastSyncedStockUom = '';
  }

  void _markDirty() {
    if (_suspendDirtyTracking || !widget.isEdit) {
      return;
    }
    _hasLocalChanges = true;
  }

  Future<void> _attachLiveRefreshBinding() async {
    if (!mounted || !widget.isEdit || widget.itemId == null) {
      return;
    }
    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = DoctypeLiveRefreshBinding(
      ref: ref,
      session: ref.read(authControllerProvider).session,
      doctype: 'Item',
      onRefresh: _handleLiveRefresh,
    );
    await _liveRefreshBinding?.attach();
  }

  Future<void> _handleLiveRefresh() async {
    if (!mounted || !widget.isEdit || widget.itemId == null) {
      return;
    }
    if (_uploadingImage) {
      return;
    }
    final ItemFormState formState = ref.read(itemFormControllerProvider);
    if (formState.status == ItemFormStatus.loading ||
        formState.status == ItemFormStatus.submitting ||
        _hasLocalChanges) {
      return;
    }
    _hydratedFromItem = false;
    _inventorySnapshotLoaded = false;
    await ref.read(itemFormControllerProvider.notifier).initialize(
          itemId: widget.itemId,
        );
    ref.invalidate(itemDetailProvider(widget.itemId!));
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? picked = await _imagePicker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (!mounted || picked == null) {
      return;
    }

    setState(() {
      _pickedImagePath = picked.path;
      _removeImageRequested = false;
    });
    _markDirty();
  }

  void _removeImage() {
    setState(() {
      _pickedImagePath = null;
      _existingImage = null;
      _removeImageRequested = true;
    });
    _markDirty();
  }

  Future<void> _scanBarcode() async {
    final String? value = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => const ItemScanPage(),
      ),
    );
    if (!mounted || value == null || value.trim().isEmpty) {
      return;
    }

    setState(() {
      _barcodeController.text = value.trim();
    });

    if (!widget.isEdit) {
      if (!mounted) {
        return;
      }
      context.showAppSuccess('Barcode scanned. Save the item to store it.');
      return;
    }

    final Failure? failure = await ref
        .read(itemFormControllerProvider.notifier)
        .persistScannedBarcode(id: widget.itemId!, barcode: value.trim());

    if (!mounted) {
      return;
    }

    if (failure != null) {
      context.showAppFailure(failure);
      return;
    }

    _hasLocalChanges = false;
    ref.invalidate(itemDetailProvider(widget.itemId!));
    await ref.read(itemsControllerProvider.notifier).refresh();
    if (!mounted) {
      return;
    }
    context.showAppSuccess('Barcode scanned and saved.');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final String itemName = _itemNameController.text.trim();
    final String itemGroup = _itemGroupController.text.trim();
    final String? brand = _normalizedOrNull(_brandController.text);
    final String stockUom = _uomController.text.trim();
    final String? barcode = _normalizedOrNull(_barcodeController.text);
    final bool showOpeningStockField = shouldShowOpeningStockField(
      maintainStock: _maintainStock,
      hasBatchNo: _hasBatchNo,
      hasSerialNo: _hasSerialNo,
      hasExpiryDate: _hasExpiryDate,
    );
    final double? openingStock = showOpeningStockField
        ? _parseNullableNumber(_openingStockController.text)
        : null;
    final double? valuationRate = _parseNullableNumber(_valuationController.text);
    final double? standardRate = _parseNullableNumber(
      _standardRateController.text,
    );

    if (showOpeningStockField &&
        _openingStockController.text.trim().isNotEmpty &&
        openingStock == null) {
      context.showAppError('Enter a valid opening stock value.');
      return;
    }
    if (_valuationController.text.trim().isNotEmpty && valuationRate == null) {
      context.showAppError('Enter a valid valuation rate.');
      return;
    }
    if (_standardRateController.text.trim().isNotEmpty &&
        standardRate == null) {
      context.showAppError('Enter a valid standard selling price.');
      return;
    }

    final int? shelfLifeInDays = _hasExpiryDate
        ? _parsePositiveWholeNumber(_shelfLifeDaysController.text)
        : null;
    final bool createNewBatch = _hasBatchNo && _createNewBatch;
    if (_hasExpiryDate && shelfLifeInDays == null) {
      context.showAppError('Shelf life days must be a positive whole number.');
      return;
    }

    final List<ItemUomRow>? uomRows = _collectValidatedUomRows();
    if (uomRows == null) {
      return;
    }

    final itemController = ref.read(itemFormControllerProvider.notifier);
    String? imageValue;

    if (_pickedImagePath != null) {
      setState(() {
        _uploadingImage = true;
      });

      final upload = await itemController.uploadItemImage(
        filePath: _pickedImagePath!,
        itemId: widget.itemId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _uploadingImage = false;
      });

      final Failure? uploadFailure = upload.leftOrNull;
      if (uploadFailure != null) {
        context.showAppFailure(uploadFailure);
        return;
      }
      imageValue = upload.rightOrNull;
    } else if (_removeImageRequested) {
      imageValue = '';
    }

    final Failure? failure = widget.isEdit
        ? await itemController.submitUpdate(
            id: widget.itemId!,
            itemName: itemName,
            itemGroup: itemGroup,
            brand: brand,
            stockUom: stockUom,
            barcode: barcode ?? '',
            image: imageValue,
            description: _normalizedOrNull(_descriptionController.text),
            disabled: _disabled,
            hasVariants: _hasVariants,
            maintainStock: _maintainStock,
            hasBatchNo: _hasBatchNo,
            createNewBatch: createNewBatch,
            hasSerialNo: _hasSerialNo,
            hasExpiryDate: _hasExpiryDate,
            shelfLifeInDays: shelfLifeInDays,
            uomRows: uomRows,
            openingStock: openingStock,
            valuationRate: valuationRate,
            standardRate: standardRate,
          )
        : await itemController.submitCreate(
            itemCode: null,
            itemName: itemName,
            itemGroup: itemGroup,
            brand: brand,
            stockUom: stockUom,
            barcode: barcode,
            image: imageValue,
            description: _normalizedOrNull(_descriptionController.text),
            disabled: _disabled,
            hasVariants: _hasVariants,
            maintainStock: _maintainStock,
            hasBatchNo: _hasBatchNo,
            createNewBatch: createNewBatch,
            hasSerialNo: _hasSerialNo,
            hasExpiryDate: _hasExpiryDate,
            shelfLifeInDays: shelfLifeInDays,
            uomRows: uomRows,
            openingStock: openingStock,
            valuationRate: valuationRate,
            standardRate: standardRate,
          );

    if (!mounted) {
      return;
    }

    if (failure != null) {
      context.showAppFailure(failure);
      return;
    }

    _hasLocalChanges = false;
    if (widget.isEdit) {
      ref.invalidate(itemDetailProvider(widget.itemId!));
    }
    await ref.read(itemsControllerProvider.notifier).refresh();
    if (!mounted) {
      return;
    }

    context.showAppSuccess(widget.isEdit ? 'Item updated.' : 'Item created.');
    context.pop(true);
  }

  void _hydrate(ItemEntity item) {
    _suspendDirtyTracking = true;
    _itemCodeController.text = (item.itemCode ?? '').trim();
    _itemNameController.text = item.itemName;
    _itemGroupController.text = item.itemGroup;
    _brandController.text = (item.brand ?? '').trim();
    _uomController.text = item.stockUom;
    _barcodeController.text = (item.barcode ?? '').trim();
    _warehouseController.text = '-';
    _actualQtyController.text = _formatNumber(item.stockQty) == ''
        ? '0'
        : _formatNumber(item.stockQty);
    _openingStockController.text = _formatNumber(item.openingStock);
    _valuationController.text = _formatNumber(item.valuationRate);
    _standardRateController.text = _formatNumber(item.standardRate);
    _descriptionController.text = (item.description ?? '').trim();
    _shelfLifeDaysController.text = item.shelfLifeInDays?.toString() ?? '';
    _existingImage = item.image;
    _disabled = item.disabled;
    _hasVariants = item.hasVariants;
    _maintainStock = item.maintainStock;
    _hasBatchNo = item.hasBatchNo;
    _createNewBatch = item.hasBatchNo ? item.createNewBatch : false;
    _hasSerialNo = item.hasSerialNo;
    _hasExpiryDate = item.hasExpiryDate;
    _pickedImagePath = null;
    _removeImageRequested = false;
    _resetUomRows();
    _uomRows = _buildUomDraftRows(item);
    _lastSyncedStockUom = item.stockUom.trim();
    _syncManagedStockUomRow();
    _hydratedFromItem = true;
    _hasLocalChanges = false;
    _suspendDirtyTracking = false;
  }

  Future<void> _loadInventorySnapshot(ItemEntity item) async {
    if (!widget.isEdit || _inventorySnapshotLoaded) {
      return;
    }
    _inventorySnapshotLoaded = true;

    try {
      final stock = await ref
          .read(stockBalancesControllerProvider.notifier)
          .findFirstStockBalanceForItem(
            itemCodes: <String>[
              item.id,
              item.itemCode ?? '',
              item.itemName,
            ],
          );
      if (!mounted || stock == null) {
        return;
      }
      setState(() {
        _warehouseController.text = stock.warehouse.trim().isEmpty
            ? '-'
            : stock.warehouse.trim();
        _actualQtyController.text = _formatNumber(stock.actualQty).isEmpty
            ? '0'
            : _formatNumber(stock.actualQty);
      });
    } catch (_) {
      // Keep fallback values when stock snapshot is unavailable.
    }
  }

  void _syncManagedStockUomRow() {
    final String currentStockUom = _uomController.text.trim();
    if (currentStockUom.isEmpty) {
      return;
    }

    _ItemUomRowDraft? managedRow;
    for (final _ItemUomRowDraft row in _uomRows) {
      if (row.autoManagedStockRow) {
        managedRow = row;
        break;
      }
    }

    if (managedRow == null) {
      for (final _ItemUomRowDraft row in _uomRows) {
        if (row.uomController.text.trim().toLowerCase() ==
            currentStockUom.toLowerCase()) {
          managedRow = row;
          break;
        }
      }
      if (managedRow != null) {
        managedRow.autoManagedStockRow = true;
      } else {
        managedRow = _createUomRowDraft(
          uom: currentStockUom,
          conversionFactor: 1,
          autoManagedStockRow: true,
        );
        _uomRows.insert(0, managedRow);
      }
    }

    if (_lastSyncedStockUom.isNotEmpty &&
        _lastSyncedStockUom.toLowerCase() != currentStockUom.toLowerCase() &&
        managedRow.uomController.text.trim().toLowerCase() ==
            _lastSyncedStockUom.toLowerCase()) {
      managedRow.uomController.text = currentStockUom;
    }

    managedRow.autoManagedStockRow = true;
    managedRow.uomController.text = currentStockUom;
    managedRow.conversionFactorController.text = '1.0';

    for (final _ItemUomRowDraft row in _uomRows) {
      if (!identical(row, managedRow)) {
        row.autoManagedStockRow = false;
      }
    }

    _lastSyncedStockUom = currentStockUom;
  }

  void _handleCreateDefaults(ItemFormState formState) {
    if (widget.isEdit ||
        _seededCreateDefaults ||
        formState.status != ItemFormStatus.ready) {
      return;
    }

    final String defaultStockUom = (formState.defaultStockUom ?? '').trim();
    if (defaultStockUom.isEmpty || _uomController.text.trim().isNotEmpty) {
      return;
    }

    _seededCreateDefaults = true;
    if (!mounted) {
      return;
    }
    setState(() {
      _suspendDirtyTracking = true;
      _uomController.text = defaultStockUom;
      _syncManagedStockUomRow();
      _suspendDirtyTracking = false;
    });
  }

  _ItemUomRowDraft _createUomRowDraft({
    required String uom,
    required double conversionFactor,
    required bool autoManagedStockRow,
  }) {
    final _ItemUomRowDraft row = _ItemUomRowDraft(
      uomController: TextEditingController(text: uom),
      conversionFactorController: TextEditingController(
        text: conversionFactor == conversionFactor.truncateToDouble()
            ? conversionFactor.toStringAsFixed(1)
            : conversionFactor.toString(),
      ),
      autoManagedStockRow: autoManagedStockRow,
    );
    row.uomController.addListener(_markDirty);
    row.conversionFactorController.addListener(_markDirty);
    return row;
  }

  List<_ItemUomRowDraft> _buildUomDraftRows(ItemEntity item) {
    final List<_ItemUomRowDraft> rows = item.uomRows
        .map(
          (ItemUomRow row) => _createUomRowDraft(
            uom: row.uom,
            conversionFactor: row.conversionFactor,
            autoManagedStockRow: false,
          ),
        )
        .toList(growable: true);

    for (final _ItemUomRowDraft row in rows) {
      if (row.uomController.text.trim().toLowerCase() ==
          item.stockUom.trim().toLowerCase()) {
        row.autoManagedStockRow = true;
        row.conversionFactorController.text = '1.0';
        break;
      }
    }

    if (!rows.any((_ItemUomRowDraft row) => row.autoManagedStockRow) &&
        item.stockUom.trim().isNotEmpty) {
      rows.insert(
        0,
        _createUomRowDraft(
          uom: item.stockUom,
          conversionFactor: 1,
          autoManagedStockRow: true,
        ),
      );
    }

    return rows;
  }

  void _addUomRow() {
    setState(() {
      _syncManagedStockUomRow();
      _uomRows.add(
        _createUomRowDraft(
          uom: '',
          conversionFactor: 1,
          autoManagedStockRow: false,
        ),
      );
    });
    _markDirty();
  }

  void _removeUomRow(_ItemUomRowDraft row) {
    if (row.autoManagedStockRow) {
      return;
    }
    setState(() {
      _uomRows.remove(row);
      row.dispose();
      _syncManagedStockUomRow();
    });
    _markDirty();
  }

  int? _parsePositiveWholeNumber(String value) {
    final String normalized = value.trim();
    if (normalized.isEmpty) {
      return null;
    }
    final int? parsed = int.tryParse(normalized);
    if (parsed == null || parsed <= 0) {
      return null;
    }
    return parsed;
  }

  List<ItemUomRow>? _collectValidatedUomRows() {
    _syncManagedStockUomRow();

    final Set<String> seen = <String>{};
    final List<ItemUomRow> rows = <ItemUomRow>[];
    for (final _ItemUomRowDraft row in _uomRows) {
      final String uom = row.uomController.text.trim();
      if (uom.isEmpty) {
        context.showAppError('Each UOM row needs a unit of measure.');
        return null;
      }

      final String key = uom.toLowerCase();
      if (!seen.add(key)) {
        context.showAppError('Duplicate UOM rows are not allowed.');
        return null;
      }

      final double? factor = row.autoManagedStockRow
          ? 1
          : _parseNullableNumber(row.conversionFactorController.text);
      if (factor == null || factor <= 0) {
        context.showAppError(
          'Each UOM row needs a conversion factor greater than 0.',
        );
        return null;
      }

      rows.add(ItemUomRow(uom: uom, conversionFactor: factor));
    }

    final String stockUom = _uomController.text.trim();
    if (stockUom.isNotEmpty &&
        !rows.any(
          (ItemUomRow row) =>
              row.uom.trim().toLowerCase() == stockUom.toLowerCase(),
        )) {
      rows.insert(0, ItemUomRow(uom: stockUom, conversionFactor: 1));
    }

    return rows;
  }

  void _adjustOpeningStock(int delta) {
    final double current = _parseNullableNumber(_openingStockController.text) ?? 0;
    final double nextValue = (current + delta).clamp(0, 999999999).toDouble();
    _openingStockController.text = _formatNumber(nextValue);
    setState(() {});
    _markDirty();
  }

  List<String> _preferredUomOptions(
    List<String> options, {
    required String selectedValue,
  }) {
    final Set<String> values = options
        .map((String option) => option.trim())
        .where((String option) => option.isNotEmpty)
        .toSet();
    final String current = selectedValue.trim();
    if (current.isNotEmpty) {
      values.add(current);
    }
    final List<String> all = values.toList(growable: false)
      ..sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final List<String> custom = all
        .where(
          (String option) =>
              !_systemDefaultUoms.contains(option.trim().toLowerCase()),
        )
        .toList(growable: false);
    if (custom.length != 1) {
      return all;
    }

    final Set<String> focused = <String>{custom.first};
    if (current.isNotEmpty) {
      focused.add(current);
    }
    return focused.toList(growable: false)
      ..sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  List<String> _preferredTextOptions(
    List<String> options, {
    required String selectedValue,
  }) {
    final Set<String> values = options
        .map((String option) => option.trim())
        .where((String option) => option.isNotEmpty)
        .toSet();
    final String current = selectedValue.trim();
    if (current.isNotEmpty) {
      values.add(current);
    }
    return values.toList(growable: false)
      ..sort((String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  Future<List<AppMenuEntry>> _searchBrandEntries(String query) async {
    try {
      final List<String> options = query.trim().isEmpty
          ? await ref
                .read(itemFormControllerProvider.notifier)
                .fetchInitialBrandOptions()
          : await ref
                .read(itemFormControllerProvider.notifier)
                .fetchBrandOptions(query: query);
      if (!mounted) {
        return const <AppMenuEntry>[];
      }
      setState(() {
        _brandOptions = options;
      });
      return options
          .map((String option) => AppMenuEntry(value: option, label: option))
          .toList(growable: false);
    } catch (_) {
      return const <AppMenuEntry>[];
    }
  }

  double? _parseNullableNumber(String value) {
    final String normalized = value.replaceAll(',', '').trim();
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }

  String? _normalizedOrNull(String value) {
    final String normalized = value.trim();
    return normalized.isEmpty ? null : normalized;
  }

  String _formatNumber(double? value) {
    if (value == null) {
      return '';
    }
    if (value == value.truncateToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  String _resolveImageUrl(String? path, String? baseUrl) {
    final String normalized = (path ?? '').trim();
    if (normalized.isEmpty) {
      return '';
    }
    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      return normalized;
    }
    final String base = (baseUrl ?? '').trim();
    if (base.isEmpty) {
      return normalized;
    }
    if (normalized.startsWith('/')) {
      return '$base$normalized';
    }
    return '$base/$normalized';
  }

  @override
  Widget build(BuildContext context) {
    final ItemFormState formState = ref.watch(itemFormControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.items,
      isEdit: widget.isEdit,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.items,
      PermissionAction.delete,
    );
    final bool showOpeningStockField = shouldShowOpeningStockField(
      maintainStock: _maintainStock,
      hasBatchNo: _hasBatchNo,
      hasSerialNo: _hasSerialNo,
      hasExpiryDate: _hasExpiryDate,
    );
    final bool isBusy =
        formState.status == ItemFormStatus.loading ||
        formState.status == ItemFormStatus.submitting ||
        _uploadingImage;

    if (formState.item != null && !_hydratedFromItem) {
      final ItemEntity item = formState.item!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _hydratedFromItem) {
          return;
        }
        setState(() {
          _hydrate(item);
        });
        unawaited(_loadInventorySnapshot(item));
      });
    }

    if (widget.isEdit &&
        formState.status == ItemFormStatus.error &&
        formState.item == null) {
      return Column(
        children: <Widget>[
          _FormHeader(
            title: 'Edit Item',
            busy: false,
            canSubmit: false,
            onBack: () => context.pop(),
            onSave: () {},
          ),
          Expanded(
            child: AppLoadErrorReporter(
              message: formState.errorMessage ?? 'Unable to load item.',
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(formState.errorMessage ?? 'Unable to load item.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          ref
                              .read(itemFormControllerProvider.notifier)
                              .initialize(itemId: widget.itemId);
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    final List<String> brandOptions = _preferredTextOptions(
      _brandOptions.isEmpty ? formState.brands : _brandOptions,
      selectedValue: _brandController.text,
    );
    final List<String> uomOptions = _preferredUomOptions(
      formState.uoms,
      selectedValue: _uomController.text,
    );
    final List<AppMenuEntry> uomEntries = uomOptions
        .map(
          (String option) => AppMenuEntry(
            value: option,
            label: option,
          ),
        )
        .toList(growable: false);

    return Column(
      children: <Widget>[
        _FormHeader(
          title: widget.isEdit ? 'Edit Item' : 'Create Item',
          busy: isBusy,
          canSubmit: canSubmit,
          onBack: () => context.pop(),
          onSave: _save,
        ),
        Expanded(
          child: formState.status == ItemFormStatus.loading && !_hydratedFromItem
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: IgnorePointer(
                    ignoring: !canSubmit || isBusy,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (formState.errorMessage != null)
                            AppLoadErrorReporter(
                              message: formState.errorMessage!,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  formState.errorMessage!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          if (!canSubmit)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'You have read-only permission for Item.',
                              ),
                            ),
                          _ItemImageSection(
                            imagePath: _pickedImagePath,
                            imageUrl: _resolveImageUrl(
                              _existingImage,
                              session?.baseUrl,
                            ),
                            isUploading: _uploadingImage,
                            onPickFromGallery: () => _pickImage(ImageSource.gallery),
                            onPickFromCamera: () => _pickImage(ImageSource.camera),
                            onRemoveImage:
                                _pickedImagePath != null ||
                                    (_existingImage ?? '').trim().isNotEmpty
                                ? _removeImage
                                : null,
                          ),
                          const SizedBox(height: 20),
                          const _SectionTitle(title: 'Basic Information'),
                          if (widget.isEdit) ...<Widget>[
                            const _FieldLabel(label: 'Item Code'),
                            AppHoverClearTextFormField(
                              controller: _itemCodeController,
                              readOnly: true,
                              decoration: const InputDecoration(),
                            ),
                            const SizedBox(height: 14),
                          ],
                          const _FieldLabel(label: 'Item Name *'),
                          AppHoverClearTextFormField(
                            controller: _itemNameController,
                            decoration: const InputDecoration(
                              hintText: 'Item name',
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Item Name is required.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel(label: 'Barcode'),
                          AppHoverClearTextFormField(
                            controller: _barcodeController,
                            decoration: InputDecoration(
                              hintText: 'Type or scan barcode',
                              suffixIcon: IconButton(
                                onPressed: isBusy ? null : _scanBarcode,
                                icon: const Icon(Icons.qr_code_scanner_rounded),
                                tooltip: 'Scan barcode',
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const _SectionTitle(title: 'Classification'),
                          const _FieldLabel(label: 'Item Group *'),
                          _SearchableMenuField(
                            controller: _itemGroupController,
                            hintText: 'Search item group',
                            options: formState.itemGroups,
                            showTrailingIcon: false,
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Item Group is required.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel(label: 'Brand'),
                          AppSearchableValueField(
                            value: _brandController.text.trim().isEmpty
                                ? null
                                : _brandController.text.trim(),
                            displayText: _brandController.text.trim(),
                            hintText: 'Search brand',
                            entries: brandOptions
                                .map(
                                  (String option) => AppMenuEntry(
                                    value: option,
                                    label: option,
                                  ),
                                )
                                .toList(growable: false),
                            search: _searchBrandEntries,
                            onSelected: (String? value) {
                              setState(() {
                                _brandController.text = (value ?? '').trim();
                              });
                              _markDirty();
                            },
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel(label: 'Default Unit of Measure *'),
                          AppSearchableValueField(
                            value: _uomController.text.trim().isEmpty
                                ? null
                                : _uomController.text.trim(),
                            displayText: _uomController.text.trim(),
                            hintText: 'Select unit of measure',
                            entries: uomEntries,
                            onSelected: (String? value) {
                              setState(() {
                                _uomController.text = (value ?? '').trim();
                                _syncManagedStockUomRow();
                              });
                              _markDirty();
                            },
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'UOM is required.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          const _SectionTitle(title: 'Tracking'),
                          _InlineCheckboxField(
                            label: 'Has Batch No',
                            value: _hasBatchNo,
                            onChanged: (bool value) {
                              setState(() {
                                _hasBatchNo = value;
                                if (value) {
                                  _createNewBatch = true;
                                } else {
                                  _createNewBatch = false;
                                }
                              });
                              _markDirty();
                            },
                          ),
                          if (_hasBatchNo) ...<Widget>[
                            const SizedBox(height: 8),
                            _InlineCheckboxField(
                              label: 'Automatically Create New Batch',
                              value: _createNewBatch,
                              onChanged: (bool value) {
                                setState(() {
                                  _createNewBatch = value;
                                });
                                _markDirty();
                              },
                            ),
                          ],
                          const SizedBox(height: 8),
                          _InlineCheckboxField(
                            label: 'Has Serial No',
                            value: _hasSerialNo,
                            onChanged: (bool value) {
                              setState(() {
                                _hasSerialNo = value;
                              });
                              _markDirty();
                            },
                          ),
                          const SizedBox(height: 8),
                          _InlineCheckboxField(
                            label: 'Has Expiry Date',
                            value: _hasExpiryDate,
                            onChanged: (bool value) {
                              setState(() {
                                _hasExpiryDate = value;
                                if (!value) {
                                  _shelfLifeDaysController.clear();
                                }
                              });
                              _markDirty();
                            },
                          ),
                          if (_hasExpiryDate) ...<Widget>[
                            const SizedBox(height: 14),
                            const _FieldLabel(label: 'Shelf Life (Days) *'),
                            AppHoverClearTextFormField(
                              controller: _shelfLifeDaysController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'e.g. 30',
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          const _SectionTitle(title: 'Multi-UOM'),
                          const SizedBox(height: 12),
                          if (_uomRows.isNotEmpty)
                            Column(
                              children: _uomRows
                                  .map(
                                    (_ItemUomRowDraft row) => Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: _ItemUomRowCard(
                                        row: row,
                                        uomOptions: uomOptions,
                                        onChanged: _markDirty,
                                        onRemove: row.autoManagedStockRow
                                            ? null
                                            : () => _removeUomRow(row),
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: _uomController.text.trim().isEmpty
                                  ? null
                                  : _addUomRow,
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add UOM Row'),
                            ),
                          ),
                          if (!widget.isEdit) ...<Widget>[
                            const SizedBox(height: 20),
                            const _SectionTitle(title: 'Inventory & Pricing'),
                            _InlineCheckboxField(
                              label: 'Maintain Stock',
                              value: _maintainStock,
                              onChanged: (bool value) {
                                setState(() {
                                  _maintainStock = value;
                                  if (!value) {
                                    _openingStockController.clear();
                                  }
                                });
                                _markDirty();
                              },
                            ),
                            const SizedBox(height: 12),
                            if (showOpeningStockField) ...<Widget>[
                              const _FieldLabel(label: 'Opening Stock'),
                              _StepperNumberField(
                                controller: _openingStockController,
                                hintText: '0',
                                onDecrease: () => _adjustOpeningStock(-1),
                                onIncrease: () => _adjustOpeningStock(1),
                              ),
                              const SizedBox(height: 14),
                            ],
                            const _FieldLabel(label: 'Valuation Rate'),
                            AppHoverClearTextFormField(
                              controller: _valuationController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                hintText: '0.00',
                              ),
                            ),
                            const SizedBox(height: 14),
                            const _FieldLabel(label: 'Standard Selling Price'),
                            AppHoverClearTextFormField(
                              controller: _standardRateController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                hintText: '0.00',
                              ),
                            ),
                          ],
                          if (widget.isEdit && canDelete) ...<Widget>[
                            const SizedBox(height: 20),
                            const _SectionTitle(title: 'Status'),
                            AppFormSwitchTile(
                              title: 'Inactive',
                              subtitle:
                                  'Turn this on to set the item inactive without permanently deleting it.',
                              value: _disabled,
                              onChanged: (bool value) {
                                setState(() {
                                  _disabled = value;
                                });
                                _markDirty();
                              },
                            ),
                          ],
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

class _FormHeader extends StatelessWidget {
  const _FormHeader({
    required this.title,
    required this.busy,
    required this.canSubmit,
    required this.onBack,
    required this.onSave,
  });

  final String title;
  final bool busy;
  final bool canSubmit;
  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return AppFormHeader(
      title: title,
      busy: busy,
      canSubmit: canSubmit,
      onBack: onBack,
      onSave: onSave,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return AppSectionTitle(title: title);
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppFieldLabel(label: label);
  }
}

class _SearchableMenuField extends StatelessWidget {
  const _SearchableMenuField({
    required this.controller,
    required this.hintText,
    required this.options,
    this.showTrailingIcon = true,
    this.validator,
    this.onSelected,
  });

  final TextEditingController controller;
  final String hintText;
  final List<String> options;
  final bool showTrailingIcon;
  final String? Function(String?)? validator;
  final ValueChanged<String?>? onSelected;

  @override
  Widget build(BuildContext context) {
    return AppSearchableMenuField(
      controller: controller,
      hintText: hintText,
      options: options,
      showTrailingIcon: showTrailingIcon,
      validator: validator,
      onSelected: onSelected,
    );
  }
}

class _ItemUomRowDraft {
  _ItemUomRowDraft({
    required this.uomController,
    required this.conversionFactorController,
    required this.autoManagedStockRow,
  });

  final TextEditingController uomController;
  final TextEditingController conversionFactorController;
  bool autoManagedStockRow;

  void dispose() {
    uomController.dispose();
    conversionFactorController.dispose();
  }
}

class _ItemUomRowCard extends StatelessWidget {
  const _ItemUomRowCard({
    required this.row,
    required this.uomOptions,
    required this.onChanged,
    this.onRemove,
  });

  final _ItemUomRowDraft row;
  final List<String> uomOptions;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isManagedStockRow = row.autoManagedStockRow;

    final Widget uomField = isManagedStockRow
        ? AppHoverClearTextFormField(
            controller: row.uomController,
            readOnly: true,
            decoration: const InputDecoration(
              hintText: 'Unit of measure',
            ),
          )
        : _SearchableMenuField(
            controller: row.uomController,
            hintText: 'Select unit of measure',
            options: uomOptions,
            showTrailingIcon: false,
            onSelected: (_) => onChanged(),
          );

    final Widget conversionField = AppHoverClearTextFormField(
      controller: row.conversionFactorController,
      readOnly: isManagedStockRow,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        hintText: isManagedStockRow ? '1.0' : 'e.g. 12',
      ),
      onChanged: (_) => onChanged(),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                isManagedStockRow ? 'Stock UOM' : 'Conversion Row',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (isManagedStockRow) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Fixed 1.0',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: 'Remove UOM row',
                ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool compact = constraints.maxWidth < 420;
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const _FieldLabel(label: 'UOM *'),
                    uomField,
                    const SizedBox(height: 12),
                    const _FieldLabel(label: 'Conversion Factor *'),
                    conversionField,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const _FieldLabel(label: 'UOM *'),
                        uomField,
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const _FieldLabel(label: 'Conversion Factor *'),
                        conversionField,
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InlineCheckboxField extends StatelessWidget {
  const _InlineCheckboxField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Checkbox(
            value: value,
            onChanged: (bool? next) => onChanged(next ?? false),
            visualDensity: VisualDensity.compact,
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperNumberField extends StatelessWidget {
  const _StepperNumberField({
    required this.controller,
    required this.hintText,
    required this.onDecrease,
    required this.onIncrease,
  });

  final TextEditingController controller;
  final String hintText;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        color: Theme.of(context).colorScheme.surface,
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: onDecrease,
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: AppHoverClearTextFormField(
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                isDense: true,
              ),
            ),
          ),
          IconButton(
            onPressed: onIncrease,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

class _ItemImageSection extends StatelessWidget {
  const _ItemImageSection({
    required this.imagePath,
    required this.imageUrl,
    required this.isUploading,
    required this.onPickFromGallery,
    required this.onPickFromCamera,
    this.onRemoveImage,
  });

  final String? imagePath;
  final String imageUrl;
  final bool isUploading;
  final VoidCallback onPickFromGallery;
  final VoidCallback onPickFromCamera;
  final VoidCallback? onRemoveImage;

  @override
  Widget build(BuildContext context) {
    final Widget preview;
    if ((imagePath ?? '').trim().isNotEmpty) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.file(
          File(imagePath!),
          width: 116,
          height: 116,
          fit: BoxFit.cover,
        ),
      );
    } else if (imageUrl.trim().isNotEmpty) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.network(
          imageUrl,
          width: 116,
          height: 116,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _placeholder(context),
        ),
      );
    } else {
      preview = _placeholder(context);
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < 420;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Center(child: preview),
                    const SizedBox(height: 14),
                    _ImageSectionContent(
                      isUploading: isUploading,
                      onPickFromGallery: onPickFromGallery,
                      onPickFromCamera: onPickFromCamera,
                      onRemoveImage: onRemoveImage,
                    ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    preview,
                    const SizedBox(width: 14),
                    Expanded(
                      child: _ImageSectionContent(
                        isUploading: isUploading,
                        onPickFromGallery: onPickFromGallery,
                        onPickFromCamera: onPickFromCamera,
                        onRemoveImage: onRemoveImage,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(Icons.image_outlined, size: 32),
          SizedBox(height: 6),
          Text('No Photo'),
        ],
      ),
    );
  }
}

class _ImageSectionContent extends StatelessWidget {
  const _ImageSectionContent({
    required this.isUploading,
    required this.onPickFromGallery,
    required this.onPickFromCamera,
    required this.onRemoveImage,
  });

  final bool isUploading;
  final VoidCallback onPickFromGallery;
  final VoidCallback onPickFromCamera;
  final VoidCallback? onRemoveImage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Item Photo',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'Add a product image so the item is easier to recognize.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.icon(
              onPressed: isUploading ? null : onPickFromGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(isUploading ? 'Uploading...' : 'Upload'),
            ),
            OutlinedButton.icon(
              onPressed: isUploading ? null : onPickFromCamera,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Camera'),
            ),
            if (onRemoveImage != null)
              OutlinedButton.icon(
                onPressed: isUploading ? null : onRemoveImage,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Remove'),
              ),
          ],
        ),
      ],
    );
  }
}
