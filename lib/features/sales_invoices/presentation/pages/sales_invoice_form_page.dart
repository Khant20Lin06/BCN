import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/sales_invoices_controller.dart';

class SalesInvoiceFormPage extends ConsumerStatefulWidget {
  const SalesInvoiceFormPage({
    super.key,
    this.salesInvoiceId,
    this.amendedFromInvoiceId,
  });

  final String? salesInvoiceId;
  final String? amendedFromInvoiceId;

  bool get isEdit => salesInvoiceId != null;
  bool get isAmend =>
      salesInvoiceId == null &&
      (amendedFromInvoiceId?.trim().isNotEmpty ?? false);

  @override
  ConsumerState<SalesInvoiceFormPage> createState() =>
      _SalesInvoiceFormPageState();
}

class _SalesInvoiceFormPageState extends ConsumerState<SalesInvoiceFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _customerController;
  late final TextEditingController _postingDateController;
  late final TextEditingController _currencyController;
  late final TextEditingController _priceListController;
  late final TextEditingController _sourceWarehouseController;
  late final TextEditingController _modeOfPaymentController;
  late final TextEditingController _grandTotalController;

  List<SalesInvoiceCustomerOption> _customerOptions =
      const <SalesInvoiceCustomerOption>[];
  List<String> _currencyOptions = const <String>[];
  List<String> _priceListOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _modeOfPaymentOptions = const <String>[];
  Map<String, String> _priceListCurrencyMap = const <String, String>{};
  List<SalesInvoiceItemOption> _itemOptions = const <SalesInvoiceItemOption>[];
  bool _itemOptionsLoading = false;
  bool _itemOptionsLoadedOnce = false;
  final List<_SalesInvoiceLineDraft> _lines = <_SalesInvoiceLineDraft>[];
  DoctypeLiveRefreshBinding? _liveRefreshBinding;

  String? _selectedCustomer;
  String? _selectedCurrency;
  String? _selectedPriceList;
  String? _selectedModeOfPayment;
  String? _lastAutoSyncedCurrency;
  bool _updateStock = true;
  bool _isPos = false;
  bool _loading = false;
  bool _submitting = false;
  bool _hasLocalChanges = false;
  bool _suspendDirtyTracking = false;
  String? _errorMessage;
  int? _loadedDocstatus;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _customerController = TextEditingController();
    _postingDateController = TextEditingController();
    _currencyController = TextEditingController();
    _priceListController = TextEditingController();
    _sourceWarehouseController = TextEditingController();
    _modeOfPaymentController = TextEditingController();
    _grandTotalController = TextEditingController();

    _postingDateController.text = DateFormat(
      'yyyy-MM-dd',
    ).format(DateTime.now());
    final _SalesInvoiceLineDraft initialLine = _SalesInvoiceLineDraft();
    _lines.add(initialLine);
    _attachDirtyListeners();
    _attachLineDirtyListeners(initialLine);
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _liveRefreshBinding?.dispose();
    _nameController.dispose();
    _customerController.dispose();
    _postingDateController.dispose();
    _currencyController.dispose();
    _priceListController.dispose();
    _sourceWarehouseController.dispose();
    _modeOfPaymentController.dispose();
    _grandTotalController.dispose();
    for (final _SalesInvoiceLineDraft line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SalesInvoiceFormPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool routeChanged =
        oldWidget.salesInvoiceId != widget.salesInvoiceId ||
        oldWidget.amendedFromInvoiceId != widget.amendedFromInvoiceId;
    if (!routeChanged) {
      return;
    }
    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = null;
    _hasLocalChanges = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  void _attachDirtyListeners() {
    for (final TextEditingController controller in <TextEditingController>[
      _customerController,
      _postingDateController,
      _currencyController,
      _priceListController,
      _sourceWarehouseController,
      _modeOfPaymentController,
    ]) {
      controller.addListener(_markDirty);
    }
  }

  void _attachLineDirtyListeners(_SalesInvoiceLineDraft line) {
    for (final TextEditingController controller in <TextEditingController>[
      line.itemCodeController,
      line.qtyController,
      line.rateController,
    ]) {
      controller.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (_suspendDirtyTracking || !widget.isEdit) {
      return;
    }
    _hasLocalChanges = true;
  }

  Future<void> _attachLiveRefreshBinding() async {
    if (!mounted || !widget.isEdit || widget.salesInvoiceId == null) {
      return;
    }
    if (_liveRefreshBinding != null) {
      return;
    }
    _liveRefreshBinding = DoctypeLiveRefreshBinding(
      ref: ref,
      session: ref.read(authControllerProvider).session,
      doctype: 'Sales Invoice',
      onRefresh: _handleLiveRefresh,
    );
    await _liveRefreshBinding?.attach();
  }

  Future<void> _handleLiveRefresh() async {
    if (!mounted || !widget.isEdit || widget.salesInvoiceId == null) {
      return;
    }
    if (_loading || _submitting || _hasLocalChanges) {
      return;
    }
    await _initialize();
  }

  Future<void> _initialize() async {
    _suspendDirtyTracking = true;
    _itemOptionsLoadedOnce = false;
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';

    String? errorMessage;
    List<SalesInvoiceCustomerOption> customerOptions =
        const <SalesInvoiceCustomerOption>[];
    List<String> currencyOptions = const <String>[];
    List<String> priceListOptions = const <String>[];
    List<String> warehouseOptions = const <String>[];
    List<String> modeOfPaymentOptions = const <String>[];
    Map<String, String> priceListCurrencyMap = const <String, String>{};

    String id = '';
    String customer = '';
    String postingDate = _postingDateController.text;
    String currency = '';
    String priceList = '';
    String sourceWarehouse = '';
    bool updateStock = true;
    bool isPos = false;
    String paymentMode = '';
    String grandTotal = '';
    int? loadedDocstatus;
    List<_SalesInvoiceLineDraft> loadedLines = <_SalesInvoiceLineDraft>[
      _SalesInvoiceLineDraft(),
    ];

    final List<Object?> bootstrapResults = await Future.wait<Object?>(
      <Future<Object?>>[
        () async {
          try {
            return await controller.fetchCustomerOptions();
          } catch (_) {
            return null;
          }
        }(),
        () async {
          try {
            return await controller.fetchCurrencyOptions();
          } catch (_) {
            return null;
          }
        }(),
        () async {
          try {
            return await controller.fetchPriceListOptions();
          } catch (_) {
            return null;
          }
        }(),
        () async {
          try {
            return await controller.fetchPriceListCurrencyMap();
          } catch (_) {
            return null;
          }
        }(),
        () async {
          try {
            return await controller.fetchWarehouseOptions();
          } catch (_) {
            return null;
          }
        }(),
        () async {
          try {
            return await controller.fetchModeOfPaymentOptions();
          } catch (_) {
            return null;
          }
        }(),
        () async {
          try {
            if (widget.isEdit || widget.isAmend) {
              final String sourceInvoiceId = widget.isEdit
                  ? widget.salesInvoiceId!
                  : widget.amendedFromInvoiceId!;
              return await controller.getSalesInvoiceDetail(sourceInvoiceId);
            }
            if (username.isNotEmpty) {
              return await ref
                  .read(posProfilesControllerProvider.notifier)
                  .getDefaultPosProfileForUser(username);
            }
            return null;
          } catch (_) {
            return null;
          }
        }(),
      ],
    );
    customerOptions =
        bootstrapResults[0] as List<SalesInvoiceCustomerOption>? ??
        const <SalesInvoiceCustomerOption>[];
    currencyOptions =
        bootstrapResults[1] as List<String>? ?? const <String>[];
    priceListOptions =
        bootstrapResults[2] as List<String>? ?? const <String>[];
    priceListCurrencyMap =
        bootstrapResults[3] as Map<String, String>? ??
        const <String, String>{};
    warehouseOptions =
        bootstrapResults[4] as List<String>? ?? const <String>[];
    modeOfPaymentOptions =
        bootstrapResults[5] as List<String>? ?? const <String>[];

    final Object? documentBootstrap = bootstrapResults[6];
    if (documentBootstrap is SalesInvoiceEntity) {
      try {
        final SalesInvoiceEntity invoice = documentBootstrap;
        if (widget.isEdit) {
          id = invoice.id;
        }
        loadedDocstatus = invoice.docstatus;
        customer = invoice.customer.trim();
        postingDate = invoice.postingDate == null
            ? ''
            : DateFormat('yyyy-MM-dd').format(invoice.postingDate!);
        currency = invoice.currency.trim();
        priceList = invoice.priceList.trim();
        sourceWarehouse = invoice.sourceWarehouse.trim();
        updateStock = true;
        isPos = invoice.isPos;
        paymentMode = invoice.paymentMode.trim();
        grandTotal = invoice.grandTotal.toStringAsFixed(2);

        if (invoice.items.isNotEmpty) {
          loadedLines = invoice.items
              .map(
                (line) => _SalesInvoiceLineDraft(
                  itemCode: line.itemCode,
                  qty: NumberDisplay.decimal(line.qty),
                  rate: line.rate == null
                      ? ''
                      : NumberDisplay.decimal(line.rate),
                ),
              )
              .toList(growable: false);
        }
      } catch (error) {
        errorMessage = error.toString();
      }
    } else if (documentBootstrap is PosProfileEntity) {
      customer = documentBootstrap.customer.trim();
      currency = documentBootstrap.currency.trim();
      priceList = documentBootstrap.priceList.trim();
      sourceWarehouse = documentBootstrap.warehouse.trim();
      paymentMode = documentBootstrap.modeOfPayment.trim();
      isPos = paymentMode.isNotEmpty;
    } else if ((widget.isEdit || widget.isAmend) && documentBootstrap != null) {
      errorMessage = documentBootstrap.toString();
    }

    if (!mounted) {
      for (final _SalesInvoiceLineDraft line in loadedLines) {
        line.dispose();
      }
      return;
    }

    final List<SalesInvoiceCustomerOption> mergedCustomerOptions =
        _mergeCustomerOptionsWithCurrent(
      customerOptions,
      customer,
    );
    final List<String> mergedCurrencyOptions = _mergeWithCurrent(
      currencyOptions,
      currency,
    );
    final List<String> mergedPriceListOptions = _mergeWithCurrent(
      priceListOptions,
      priceList,
    );
    final List<String> mergedWarehouseOptions = _mergeWithCurrent(
      warehouseOptions,
      sourceWarehouse,
    );
    final List<String> mergedModeOfPaymentOptions = _mergeWithCurrent(
      modeOfPaymentOptions,
      paymentMode,
    );

    for (final _SalesInvoiceLineDraft line in loadedLines) {
      if (line.qtyController.text.trim().isEmpty) {
        line.qtyController.text = '1';
      }
      _attachLineDirtyListeners(line);
    }

    for (final _SalesInvoiceLineDraft line in _lines) {
      line.dispose();
    }

    setState(() {
      _lines
        ..clear()
        ..addAll(loadedLines);

      _customerOptions = mergedCustomerOptions;
      _currencyOptions = mergedCurrencyOptions;
      _priceListOptions = mergedPriceListOptions;
      _warehouseOptions = mergedWarehouseOptions;
      _modeOfPaymentOptions = mergedModeOfPaymentOptions;
      _priceListCurrencyMap = priceListCurrencyMap;
      _itemOptions = _mergeItemOptionsWithLines(_itemOptions, loadedLines);

      if (widget.isEdit && errorMessage == null) {
        _nameController.text = id;
        _customerController.text = customer;
        _postingDateController.text = postingDate;
        _currencyController.text = currency;
        _priceListController.text = priceList;
        _sourceWarehouseController.text = sourceWarehouse;
        _modeOfPaymentController.text = paymentMode;
        _grandTotalController.text = grandTotal;
      } else if (widget.isAmend && errorMessage == null) {
        _customerController.text = customer;
        _postingDateController.text = postingDate;
        _currencyController.text = currency;
        _priceListController.text = priceList;
        _sourceWarehouseController.text = sourceWarehouse;
        _modeOfPaymentController.text = paymentMode;
        _grandTotalController.text = grandTotal;
      } else if (!widget.isEdit) {
        _customerController.text = customer;
        _currencyController.text = currency;
        _priceListController.text = priceList;
        _sourceWarehouseController.text = sourceWarehouse;
        _modeOfPaymentController.text = paymentMode;
      }
      if ((widget.isEdit || widget.isAmend) &&
          _customerController.text.trim().isEmpty &&
          _customerOptions.isNotEmpty) {
        _customerController.text = _customerOptions.first.value;
      }
      if (_currencyController.text.trim().isEmpty &&
          _currencyOptions.isNotEmpty) {
        _currencyController.text = _currencyOptions.first;
      }
      if (_priceListController.text.trim().isEmpty &&
          _priceListOptions.isNotEmpty) {
        _priceListController.text = _priceListOptions.first;
      }
      _syncCurrencyWithSelectedPriceList(
        force: _currencyController.text.trim().isEmpty,
      );
      if ((widget.isEdit || widget.isAmend) &&
          _sourceWarehouseController.text.trim().isEmpty &&
          _warehouseOptions.isNotEmpty) {
        _sourceWarehouseController.text = _warehouseOptions.first;
      }
      if ((widget.isEdit || widget.isAmend) &&
          isPos &&
          _modeOfPaymentController.text.trim().isEmpty &&
          _modeOfPaymentOptions.isNotEmpty) {
        _modeOfPaymentController.text = _modeOfPaymentOptions.first;
      }

      _selectedCurrency = _currencyController.text.trim().isEmpty
          ? null
          : _currencyController.text.trim();
      _selectedCustomer = _customerController.text.trim().isEmpty
          ? null
          : _customerController.text.trim();
      _selectedPriceList = _priceListController.text.trim().isEmpty
          ? null
          : _priceListController.text.trim();
      _selectedModeOfPayment = _modeOfPaymentController.text.trim().isEmpty
          ? null
          : _modeOfPaymentController.text.trim();

      _syncCurrencyWithSelectedPriceList(
        force: _currencyController.text.trim().isEmpty,
      );

      _updateStock = updateStock;
      _isPos = isPos;
      _errorMessage = errorMessage;
      _loadedDocstatus = loadedDocstatus;
      _loading = false;
      _hasLocalChanges = false;
    });

    unawaited(_ensureItemOptionsLoaded());
    try {
      await _hydrateAllLineRates(force: !widget.isEdit && !widget.isAmend);
    } finally {
      _hasLocalChanges = false;
      _suspendDirtyTracking = false;
    }
    await _attachLiveRefreshBinding();
  }

  Future<void> _ensureItemOptionsLoaded({bool force = false}) async {
    if (!mounted) {
      return;
    }
    if (_itemOptionsLoading) {
      return;
    }
    if (!force && (_itemOptionsLoadedOnce || _itemOptions.isNotEmpty)) {
      return;
    }

    setState(() {
      _itemOptionsLoading = true;
    });

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );

    try {
      final List<SalesInvoiceItemOption> itemOptions =
          await controller.fetchItemOptions();
      if (!mounted) {
        return;
      }
      setState(() {
        _itemOptions = _mergeItemOptionsWithLines(itemOptions, _lines);
        _itemOptionsLoadedOnce = true;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _itemOptionsLoadedOnce = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _itemOptionsLoading = false;
        });
      }
    }
  }

  Future<void> _pickPostingDate() async {
    final DateTime initialDate =
        DateTime.tryParse(_postingDateController.text.trim()) ?? DateTime.now();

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
      _postingDateController.text = DateFormat(
        'yyyy-MM-dd',
      ).format(selectedDate);
    });
    _markDirty();
  }

  void _addItemLine() {
    late final _SalesInvoiceLineDraft draft;
    setState(() {
      draft = _SalesInvoiceLineDraft();
      _attachLineDirtyListeners(draft);
      _lines.add(draft);
    });
    _markDirty();
    unawaited(_ensureItemOptionsLoaded());
    unawaited(_hydrateLineRate(draft, force: true));
  }

  void _removeItemLine(int index) {
    if (_lines.length <= 1) {
      return;
    }

    setState(() {
      final _SalesInvoiceLineDraft removed = _lines.removeAt(index);
      removed.dispose();
    });
    _markDirty();
  }

  Future<void> _hydrateAllLineRates({bool force = false}) async {
    final String priceList = (_selectedPriceList ?? _priceListController.text)
        .trim();
    final List<String> itemCodes = _lines
        .map(
          (_SalesInvoiceLineDraft line) =>
              (line.selectedItemCode ?? line.itemCodeController.text).trim(),
        )
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);

    if (priceList.isEmpty || itemCodes.isEmpty) {
      return;
    }

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final Map<String, double> rates = await controller.fetchItemRateMap(
      priceList: priceList,
      itemCodes: itemCodes,
    );
    if (!mounted || rates.isEmpty) {
      return;
    }

    for (final _SalesInvoiceLineDraft line in _lines) {
      final String itemCode =
          (line.selectedItemCode ?? line.itemCodeController.text).trim();
      final double? rate = rates[itemCode];
      if (rate == null) {
        continue;
      }
      if (!force && line.rateController.text.trim().isNotEmpty) {
        continue;
      }
      line.rateController.text = NumberDisplay.decimal(rate);
    }
  }

  Future<void> _hydrateLineRate(
    _SalesInvoiceLineDraft line, {
    bool force = false,
  }) async {
    final String itemCode =
        (line.selectedItemCode ?? line.itemCodeController.text).trim();
    final String priceList = (_selectedPriceList ?? _priceListController.text)
        .trim();
    if (itemCode.isEmpty || priceList.isEmpty) {
      return;
    }

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final Map<String, double> rates = await controller.fetchItemRateMap(
      priceList: priceList,
      itemCodes: <String>[itemCode],
    );
    if (!mounted) {
      return;
    }

    final double? rate = rates[itemCode];
    if (rate == null) {
      return;
    }
    if (!force && line.rateController.text.trim().isNotEmpty) {
      return;
    }
    setState(() {
      line.rateController.text = NumberDisplay.decimal(rate);
    });
  }

  Future<void> _scanBarcodeForLine(
    int index,
    _SalesInvoiceLineDraft line,
  ) async {
    await _ensureItemOptionsLoaded();
    if (!mounted) {
      return;
    }
    final String? scannedValue = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || scannedValue == null || scannedValue.trim().isEmpty) {
      return;
    }

    final String normalized = scannedValue.trim();
    final SalesInvoiceItemOption? matched = _findItemOptionByBarcode(normalized);
    if (matched == null) {
      context.showAppError('No item found for barcode $normalized.');
      return;
    }

    final bool appendBlankLine = index == _lines.length - 1;
    setState(() {
      line.selectedItemCode = matched.itemCode;
      line.itemCodeController.text = matched.itemCode;
      if ((line.qtyController.text.trim()).isEmpty ||
          (_parseNullableAmount(line.qtyController.text) ?? 0) <= 0) {
        line.qtyController.text = '1';
      }
      if (appendBlankLine) {
        final _SalesInvoiceLineDraft draft = _SalesInvoiceLineDraft();
        _attachLineDirtyListeners(draft);
        _lines.add(draft);
      }
    });
    _markDirty();

    await _hydrateLineRate(line, force: true);
  }

  Future<void> _save() async {
    if (widget.isEdit && (_loadedDocstatus ?? 0) != 0) {
      context.showAppError(
        'Only draft sales invoices can be edited. Cancelled invoices must be amended to continue.',
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final List<SalesInvoiceLineInput> lines = <SalesInvoiceLineInput>[];
    for (int i = 0; i < _lines.length; i++) {
      final _SalesInvoiceLineDraft line = _lines[i];
      final String itemCode =
          (line.selectedItemCode ?? line.itemCodeController.text).trim();
      final double? qty = _parseNullableAmount(line.qtyController.text);
      final String rateText = line.rateController.text.trim();
      final double? rate = _parseNullableAmount(rateText);

      if (itemCode.isEmpty) {
        context.showAppError('Item is required in line ${i + 1}.');
        return;
      }

      if (qty == null || qty <= 0) {
        context.showAppError('Qty must be greater than 0 in line ${i + 1}.');
        return;
      }

      if (rateText.isNotEmpty && rate == null) {
        context.showAppError('Item Price must be valid in line ${i + 1}.');
        return;
      }

      lines.add(
        SalesInvoiceLineInput(itemCode: itemCode, qty: qty, rate: rate),
      );
    }

    if (lines.isEmpty) {
      context.showAppError('At least one item line is required.');
      return;
    }

    final String normalizedWarehouse = _sourceWarehouseController.text.trim();
    if (normalizedWarehouse.isEmpty) {
      context.showAppError('Source Warehouse is required.');
      return;
    }

    final String paymentMode = _normalizedModeOfPayment();
    final double paymentAmount = _resolvedGrandTotalAmount(
      _invoicePreviewTotal(),
    );

    if (_isPos) {
      if (paymentMode.isEmpty) {
        context.showAppError('Mode of Payment is required for POS invoices.');
        return;
      }
      if (paymentAmount <= 0) {
        context.showAppError(
          'Payment Amount must be greater than 0 for POS invoices.',
        );
        return;
      }
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );

    final SalesInvoiceStockValidationResult stockValidation =
        await controller.validateStockAvailability(
          warehouse: normalizedWarehouse,
          lines: lines,
        );
    if (!mounted) {
      return;
    }
    if (!stockValidation.isValid) {
      setState(() {
        _submitting = false;
      });
      context.showAppError(stockValidation.message ?? 'Insufficient stock.');
      return;
    }

    final Failure? failure = widget.isEdit
        ? await controller.updateSalesInvoice(
            id: widget.salesInvoiceId!,
            customer: _customerController.text,
            postingDate: _postingDateController.text,
            currency: _currencyController.text,
            priceList: _priceListController.text,
            sourceWarehouse: normalizedWarehouse,
            updateStock: _updateStock,
            isPos: _isPos,
            paymentMode: paymentMode,
            paymentAmount: _isPos ? paymentAmount : null,
            lines: lines,
          )
        : await controller.createSalesInvoice(
            salesInvoiceId: _nameController.text,
            amendedFrom: widget.amendedFromInvoiceId,
            customer: _customerController.text,
            postingDate: _postingDateController.text,
            currency: _currencyController.text,
            priceList: _priceListController.text,
            sourceWarehouse: normalizedWarehouse,
            updateStock: _updateStock,
            isPos: _isPos,
            paymentMode: paymentMode,
            paymentAmount: _isPos ? paymentAmount : null,
            lines: lines,
          );

    if (!mounted) {
      return;
    }

    setState(() {
      _submitting = false;
    });

    if (failure != null) {
      context.showAppFailure(failure);
      return;
    }

    _hasLocalChanges = false;
    context.showAppSuccess(
      widget.isEdit
          ? 'Sales invoice saved as draft.'
          : widget.isAmend
          ? 'Amended sales invoice created and saved as draft.'
          : 'Sales invoice created and saved as draft.',
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final ThemeData theme = Theme.of(context);
    final bool isBusy = _loading || _submitting;
    final bool baseCanSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.salesInvoices,
      isEdit: widget.isEdit,
    );
    final bool canSubmit = widget.isEdit
        ? baseCanSubmit && (_loadedDocstatus ?? 0) == 0
        : baseCanSubmit;
    final double previewGrandTotal = _invoicePreviewTotal();
    final String displayGrandTotal = _resolvedGrandTotalText(previewGrandTotal);
    final List<String> availableCurrencyOptions =
        _availableCurrencyOptionsForInvoice();
    final bool isReadOnlyNonDraftEdit =
        widget.isEdit && (_loadedDocstatus ?? 0) != 0;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? 'Edit Sales Invoice'
              : widget.isAmend
              ? 'Amend Sales Invoice'
              : 'Create Sales Invoice',
          busy: isBusy,
          canSubmit: canSubmit,
          onBack: () => context.pop(),
          onSave: _save,
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: IgnorePointer(
                        ignoring: !canSubmit || isBusy,
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              if (_errorMessage != null)
                                AppLoadErrorReporter(
                                  message: _errorMessage!,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      _errorMessage!,
                                      style: TextStyle(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.error,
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
                                    color: theme.colorScheme
                                        .surfaceContainerHighest
                                        .withValues(alpha: 0.35),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    isReadOnlyNonDraftEdit
                                        ? 'Only draft sales invoices can be edited. Cancelled invoices must be amended to continue.'
                                        : widget.isEdit
                                        ? 'You have read-only permission for Sales Invoice.'
                                        : widget.isAmend
                                        ? 'You do not have permission to amend sales invoices.'
                                        : 'You do not have permission to create sales invoices.',
                                  ),
                                ),
                              const AppSectionTitle(title: 'Invoice Information'),
                              const _FieldLabel(label: 'Customer *'),
                              if (_customerOptions.isNotEmpty)
                                AppSearchableValueField(
                                  value: _selectedCustomer,
                                  hintText: 'Search customer name',
                                  entries: _customerOptions
                                      .map(
                                        (SalesInvoiceCustomerOption option) =>
                                            AppMenuEntry(
                                              value: option.value,
                                              label: option.label,
                                            ),
                                      )
                                      .toList(growable: false),
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Customer is required';
                                    }
                                    return null;
                                  },
                                  onSelected: (String? value) {
                                    setState(() {
                                      final String normalized =
                                          (value ?? '').trim();
                                      _selectedCustomer = normalized.isEmpty
                                          ? null
                                          : normalized;
                                      _customerController.text = normalized;
                                    });
                                  },
                                )
                              else
                                TextFormField(
                                  controller: _customerController,
                                  decoration: const InputDecoration(
                                    hintText: 'Customer',
                                  ),
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Customer is required';
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: 14),
                              const _FieldLabel(label: 'Posting Date *'),
                              TextFormField(
                                controller: _postingDateController,
                                readOnly: true,
                                decoration: InputDecoration(
                                  hintText: 'YYYY-MM-DD',
                                  suffixIcon: IconButton(
                                    onPressed: _pickPostingDate,
                                    icon: const Icon(
                                      Icons.calendar_today_outlined,
                                    ),
                                  ),
                                ),
                                validator: (String? value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Posting date is required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              const _FieldLabel(label: 'Currency *'),
                              if (availableCurrencyOptions.isNotEmpty)
                                AppSearchableMenuField(
                                  controller: _currencyController,
                                  hintText: 'Search currency',
                                  options: availableCurrencyOptions,
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Currency is required';
                                    }
                                    return null;
                                  },
                                  onSelected: (String? value) {
                                    setState(() {
                                      final String normalized =
                                          (value ?? '').trim();
                                      _selectedCurrency = normalized.isEmpty
                                          ? null
                                          : normalized;
                                      _currencyController.text = normalized;
                                      _lastAutoSyncedCurrency = null;
                                    });
                                  },
                                )
                              else
                                TextFormField(
                                  controller: _currencyController,
                                  decoration: const InputDecoration(
                                    hintText: 'Currency',
                                  ),
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Currency is required';
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: 14),
                              const _FieldLabel(label: 'Price List *'),
                              if (_priceListOptions.isNotEmpty)
                                AppSearchableMenuField(
                                  controller: _priceListController,
                                  hintText: 'Search price list',
                                  options: _priceListOptions,
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Price List is required';
                                    }
                                    return null;
                                  },
                                  onSelected: (String? value) {
                                    setState(() {
                                      final String normalized =
                                          (value ?? '').trim();
                                      _selectedPriceList = normalized.isEmpty
                                          ? null
                                          : normalized;
                                      _priceListController.text = normalized;
                                      _syncCurrencyWithSelectedPriceList();
                                    });
                                    unawaited(
                                      _hydrateAllLineRates(force: true),
                                    );
                                  },
                                )
                              else
                                TextFormField(
                                  controller: _priceListController,
                                  decoration: const InputDecoration(
                                    hintText: 'Price List',
                                  ),
                                  onChanged: (_) {
                                    setState(() {
                                      _selectedPriceList =
                                          _priceListController.text
                                              .trim()
                                              .isEmpty
                                          ? null
                                          : _priceListController.text.trim();
                                      _syncCurrencyWithSelectedPriceList();
                                    });
                                    unawaited(
                                      _hydrateAllLineRates(force: true),
                                    );
                                  },
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Price List is required';
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: 14),
                              const _FieldLabel(label: 'Source Warehouse'),
                              if (_warehouseOptions.isNotEmpty)
                                AppSearchableMenuField(
                                  controller: _sourceWarehouseController,
                                  hintText: 'Search source warehouse',
                                  options: _warehouseOptions,
                                  onSelected: (String? value) {
                                    setState(() {
                                      final String normalized =
                                          (value ?? '').trim();
                                      _sourceWarehouseController.text =
                                          normalized;
                                    });
                                  },
                                )
                              else
                                TextFormField(
                                  controller: _sourceWarehouseController,
                                  decoration: const InputDecoration(
                                    hintText: 'Source Warehouse',
                                  ),
                                ),
                              const SizedBox(height: 14),
                              const SizedBox(height: 20),
                              LayoutBuilder(
                                builder: (
                                  BuildContext context,
                                  BoxConstraints constraints,
                                ) {
                                  final bool compact = constraints.maxWidth < 420;
                                  final Widget title = Text(
                                    'Items',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  );
                                  final Widget action = OutlinedButton.icon(
                                    onPressed: isBusy ? null : _addItemLine,
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('Add Line'),
                                  );
                                  if (compact) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        title,
                                        const SizedBox(height: 12),
                                        action,
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: <Widget>[
                                      Expanded(child: title),
                                      const SizedBox(width: 12),
                                      action,
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              ..._buildItemLines(isBusy),
                              const SizedBox(height: 20),
                              const AppSectionTitle(title: 'Payment & Summary'),
                              const _FieldLabel(label: 'Grand Total'),
                              TextFormField(
                                key: ValueKey<String>(
                                  'grand-total-$displayGrandTotal',
                                ),
                                initialValue: displayGrandTotal,
                                readOnly: true,
                                decoration: const InputDecoration(),
                              ),
                              const SizedBox(height: 14),
                              AppFormSwitchTile(
                                title: 'Collect Payment Now',
                                subtitle:
                                    'Turn this on only when the customer pays now.',
                                value: _isPos,
                                onChanged: isBusy
                                    ? null
                                    : (bool value) {
                                        setState(() {
                                          _isPos = value;
                                          if (value &&
                                              _modeOfPaymentController.text
                                                  .trim()
                                                  .isEmpty &&
                                              _modeOfPaymentOptions.isNotEmpty) {
                                            final String first =
                                                _modeOfPaymentOptions.first;
                                            _selectedModeOfPayment = first;
                                            _modeOfPaymentController.text =
                                                first;
                                          }
                                          if (!value) {
                                            _selectedModeOfPayment = null;
                                            _modeOfPaymentController.clear();
                                          }
                                        });
                                        _markDirty();
                                      },
                              ),
                              if (_isPos) ...<Widget>[
                                const SizedBox(height: 14),
                                const _FieldLabel(label: 'Mode of Payment *'),
                                const SizedBox(height: 8),
                                Builder(
                                  builder: (BuildContext context) {
                                    final List<String> paymentModeChoices =
                                        _paymentModeChoices();
                                    final String selectedValue =
                                        _normalizedModeOfPayment();
                                    if (paymentModeChoices.isEmpty) {
                                      return Text(
                                        'No payment modes available.',
                                        style:
                                            theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                      );
                                    }
                                    return SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: paymentModeChoices
                                            .map((String option) {
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 10,
                                                ),
                                                child: _ModeOfPaymentChip(
                                                  label: option,
                                                  icon: _iconForPaymentMode(
                                                    option,
                                                  ),
                                                  selected:
                                                      selectedValue == option,
                                                  readOnly:
                                                      isBusy || !canSubmit,
                                                  onTap: () {
                                                    setState(() {
                                                      _selectedModeOfPayment =
                                                          option;
                                                      _modeOfPaymentController
                                                          .text = option;
                                                    });
                                                    _markDirty();
                                                  },
                                                ),
                                              );
                                            })
                                            .toList(growable: false),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  void _adjustLineQty(_SalesInvoiceLineDraft line, double delta) {
    final double current = _parseAmount(line.qtyController.text);
    final double next = (current + delta).clamp(0, 999999);
    if (next <= 0) {
      return;
    }

    setState(() {
      line.qtyController.text = _formatEditableNumber(next);
    });
  }

  double _parseAmount(String text) {
    return _parseNullableAmount(text) ?? 0;
  }

  double? _parseNullableAmount(String? text) {
    final String normalized = (text ?? '').trim().replaceAll(',', '');
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }

  String _formatEditableNumber(double value) {
    return NumberDisplay.decimal(value);
  }

  double _lineSubtotal(_SalesInvoiceLineDraft line) {
    final double qty = _parseAmount(line.qtyController.text);
    final double rate = _parseAmount(line.rateController.text);
    if (qty <= 0 || rate <= 0) {
      return 0;
    }
    return qty * rate;
  }

  double _invoicePreviewTotal() {
    double total = 0;
    for (final _SalesInvoiceLineDraft line in _lines) {
      total += _lineSubtotal(line);
    }
    return total;
  }

  double _resolvedGrandTotalAmount(double previewTotal) {
    if (previewTotal > 0) {
      return previewTotal;
    }
    final double savedTotal = _parseAmount(_grandTotalController.text);
    return savedTotal > 0 ? savedTotal : previewTotal;
  }

  String _resolvedGrandTotalText(double previewTotal) {
    return NumberDisplay.amount(_resolvedGrandTotalAmount(previewTotal));
  }

  String _normalizedModeOfPayment() {
    final String paymentMode = _modeOfPaymentController.text.trim().isNotEmpty
        ? _modeOfPaymentController.text.trim()
        : (_selectedModeOfPayment ?? '').trim();
    return paymentMode;
  }

  List<String> _paymentModeChoices() {
    return _mergeWithCurrent(
      _modeOfPaymentOptions,
      _normalizedModeOfPayment(),
    );
  }

  String? _currencyForSelectedPriceList() {
    final String priceList = _priceListController.text.trim().isNotEmpty
        ? _priceListController.text.trim()
        : (_selectedPriceList ?? '').trim();
    if (priceList.isEmpty) {
      return null;
    }
    final String? currency = _priceListCurrencyMap[priceList];
    if (currency == null || currency.trim().isEmpty) {
      return null;
    }
    return currency.trim();
  }

  List<String> _availableCurrencyOptionsForInvoice() {
    final String? suggestedCurrency = _currencyForSelectedPriceList();
    if (suggestedCurrency != null) {
      final String currentValue = _currencyController.text.trim().isNotEmpty
          ? _currencyController.text.trim()
          : (_selectedCurrency ?? '').trim();
      final List<String> options = _mergeWithCurrent(
        _currencyOptions,
        currentValue,
      );
      return <String>[
        suggestedCurrency,
        ...options.where((String option) => option != suggestedCurrency),
      ];
    }
    final String currentValue = _currencyController.text.trim().isNotEmpty
        ? _currencyController.text.trim()
        : (_selectedCurrency ?? '').trim();
    return _mergeWithCurrent(_currencyOptions, currentValue);
  }

  void _syncCurrencyWithSelectedPriceList({bool force = false}) {
    final String? suggestedCurrency = _currencyForSelectedPriceList();
    if (suggestedCurrency == null) {
      return;
    }
    final String currentCurrency = _currencyController.text.trim();
    final bool shouldSync =
        force ||
        currentCurrency.isEmpty ||
        (_lastAutoSyncedCurrency != null &&
            currentCurrency == _lastAutoSyncedCurrency);
    if (!shouldSync) {
      return;
    }
    _selectedCurrency = suggestedCurrency;
    _currencyController.text = suggestedCurrency;
    _lastAutoSyncedCurrency = suggestedCurrency;
  }

  List<Widget> _buildItemLines(bool isBusy) {
    final List<Widget> widgets = <Widget>[];
    final ThemeData theme = Theme.of(context);
    final List<AppMenuEntry> itemEntries = _itemOptions
        .map(
          (SalesInvoiceItemOption option) =>
              AppMenuEntry(value: option.value, label: option.label),
        )
        .toList(growable: false);

    for (int index = 0; index < _lines.length; index++) {
      final _SalesInvoiceLineDraft line = _lines[index];
      final double subtotal = _lineSubtotal(line);

      widgets.add(
        Container(
          margin: EdgeInsets.only(bottom: index == _lines.length - 1 ? 0 : 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.3,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Line ${index + 1}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: isBusy
                        ? null
                        : () => _scanBarcodeForLine(index, line),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    tooltip: 'Scan barcode',
                  ),
                  if (_lines.length > 1)
                    IconButton(
                      onPressed: isBusy ? null : () => _removeItemLine(index),
                      icon: const Icon(Icons.delete_outline_rounded),
                      tooltip: 'Remove line',
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const _FieldLabel(label: 'Item *'),
              if (_itemOptions.isNotEmpty)
                AppSearchableValueField(
                  key: ValueKey<String>(
                    'sales-invoice-item-$index-${line.selectedItemCode ?? ''}',
                  ),
                  value: line.selectedItemCode,
                  hintText: 'Search item',
                  entries: itemEntries,
                  showTrailingIcon: false,
                  enabled: !isBusy,
                  onSelected: (String? value) {
                    setState(() {
                      final String normalized = (value ?? '').trim();
                      line.selectedItemCode = normalized.isEmpty
                          ? null
                          : normalized;
                      line.itemCodeController.text = normalized;
                    });
                    unawaited(_hydrateLineRate(line, force: true));
                  },
                )
              else if (_itemOptionsLoading)
                TextFormField(
                  controller: line.itemCodeController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    hintText: 'Loading items...',
                    suffixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                )
              else
                TextFormField(
                  controller: line.itemCodeController,
                  decoration: const InputDecoration(hintText: 'Item code'),
                  onChanged: (_) {
                    setState(() {});
                    unawaited(_hydrateLineRate(line, force: true));
                  },
                ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bool compact = constraints.maxWidth < 560;
                  final Widget qtyField = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _FieldLabel(label: 'Qty *'),
                      Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            IconButton(
                              onPressed: isBusy
                                  ? null
                                  : () => _adjustLineQty(line, -1),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.remove_rounded),
                            ),
                            Expanded(
                              child: TextFormField(
                                controller: line.qtyController,
                                textAlign: TextAlign.center,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  hintText: '1',
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  isDense: true,
                                ),
                                onChanged: (_) {
                                  setState(() {});
                                },
                                onEditingComplete: () {
                                  final double? value = _parseNullableAmount(
                                    line.qtyController.text,
                                  );
                                  setState(() {
                                    line.qtyController.text = value == null
                                        ? '1'
                                        : NumberDisplay.decimal(value);
                                  });
                                },
                              ),
                            ),
                            IconButton(
                              onPressed: isBusy
                                  ? null
                                  : () => _adjustLineQty(line, 1),
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                  final Widget rateField = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _FieldLabel(label: 'Item Price'),
                      TextFormField(
                        controller: line.rateController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Auto filled from Item Price',
                        ),
                        onChanged: (_) {
                          setState(() {});
                        },
                        onEditingComplete: () {
                          final double? value = _parseNullableAmount(
                            line.rateController.text,
                          );
                          setState(() {
                            line.rateController.text = value == null
                                ? ''
                                : NumberDisplay.decimal(value);
                          });
                        },
                      ),
                    ],
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        qtyField,
                        const SizedBox(height: 12),
                        rateField,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: qtyField),
                      const SizedBox(width: 10),
                      Expanded(child: rateField),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(
                'Line Total ${NumberDisplay.amount(subtotal)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return widgets;
  }

  List<String> _mergeWithCurrent(List<String> source, String currentValue) {
    final String normalizedCurrent = currentValue.trim();
    if (normalizedCurrent.isEmpty || source.contains(normalizedCurrent)) {
      return source;
    }
    return <String>[normalizedCurrent, ...source];
  }

  List<SalesInvoiceCustomerOption> _mergeCustomerOptionsWithCurrent(
    List<SalesInvoiceCustomerOption> source,
    String currentValue,
  ) {
    final String normalizedCurrent = currentValue.trim();
    if (normalizedCurrent.isEmpty) {
      return source;
    }

    final bool exists = source.any(
      (SalesInvoiceCustomerOption option) => option.value == normalizedCurrent,
    );
    if (exists) {
      return source;
    }

    return <SalesInvoiceCustomerOption>[
      SalesInvoiceCustomerOption(
        value: normalizedCurrent,
        label: normalizedCurrent,
      ),
      ...source,
    ];
  }

  List<SalesInvoiceItemOption> _mergeItemOptionsWithLines(
    List<SalesInvoiceItemOption> source,
    List<_SalesInvoiceLineDraft> lines,
  ) {
    final Map<String, SalesInvoiceItemOption> byValue =
        <String, SalesInvoiceItemOption>{
          for (final SalesInvoiceItemOption option in source)
            option.value: option,
        };

    for (final _SalesInvoiceLineDraft line in lines) {
      final String value =
          (line.selectedItemCode ?? line.itemCodeController.text).trim();
      if (value.isNotEmpty && !byValue.containsKey(value)) {
        byValue[value] = SalesInvoiceItemOption(
          value: value,
          label: value,
          itemCode: value,
        );
      }
    }

    final List<SalesInvoiceItemOption> merged = byValue.values.toList(
      growable: false,
    );
    merged.sort(
      (SalesInvoiceItemOption a, SalesInvoiceItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return merged;
  }

  SalesInvoiceItemOption? _findItemOptionByBarcode(String rawBarcode) {
    final String normalized = rawBarcode.trim().toLowerCase();
    if (normalized.isEmpty) {
      return null;
    }

    for (final SalesInvoiceItemOption option in _itemOptions) {
      final String barcode = (option.barcode ?? '').trim().toLowerCase();
      final String itemCode = option.itemCode.trim().toLowerCase();
      final String value = option.value.trim().toLowerCase();
      if (barcode == normalized || itemCode == normalized || value == normalized) {
        return option;
      }
    }
    return null;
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
}

class _SalesInvoiceLineDraft {
  _SalesInvoiceLineDraft({String? itemCode, String qty = '1', String rate = ''})
    : itemCodeController = TextEditingController(text: itemCode ?? ''),
      qtyController = TextEditingController(text: qty),
      rateController = TextEditingController(text: rate),
      selectedItemCode = (itemCode ?? '').trim().isEmpty
          ? null
          : (itemCode ?? '').trim();

  final TextEditingController itemCodeController;
  final TextEditingController qtyController;
  final TextEditingController rateController;
  String? selectedItemCode;

  void dispose() {
    itemCodeController.dispose();
    qtyController.dispose();
    rateController.dispose();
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

class _ModeOfPaymentChip extends StatelessWidget {
  const _ModeOfPaymentChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.readOnly,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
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
              label,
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
