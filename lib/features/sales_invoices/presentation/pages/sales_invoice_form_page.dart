import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_batch_option.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../../items/domain/entities/item_transaction_meta.dart';
import '../../../items/domain/utils/item_uom_support.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/sales_invoices_controller.dart';

part 'sales_invoice_form_models.dart';
part 'sales_invoice_form_line_section.dart';

class SalesInvoiceFormPage extends ConsumerStatefulWidget {
  const SalesInvoiceFormPage({
    super.key,
    this.salesInvoiceId,
    this.amendedFromInvoiceId,
    this.returnAgainstInvoiceId,
  });

  final String? salesInvoiceId;
  final String? amendedFromInvoiceId;
  final String? returnAgainstInvoiceId;

  bool get isEdit => salesInvoiceId != null;
  bool get isAmend =>
      salesInvoiceId == null &&
      (amendedFromInvoiceId?.trim().isNotEmpty ?? false);
  bool get isReturn =>
      salesInvoiceId == null &&
      (returnAgainstInvoiceId?.trim().isNotEmpty ?? false);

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
  String? _returnAgainstValue;
  bool _returnSourceEligible = true;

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

    _postingDateController.text = AppDateFormat.formatDisplayDate(
      DateTime.now(),
    );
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
        oldWidget.amendedFromInvoiceId != widget.amendedFromInvoiceId ||
        oldWidget.returnAgainstInvoiceId != widget.returnAgainstInvoiceId;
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
      line.batchNoController,
      line.serialNoController,
      line.expiryDateController,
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

  void _applyState(VoidCallback updates) {
    if (!mounted) {
      return;
    }
    setState(updates);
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
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
    List<SalesInvoiceItemOption> initialItemOptions =
        const <SalesInvoiceItemOption>[];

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
    String returnAgainst = widget.returnAgainstInvoiceId?.trim() ?? '';
    bool returnSourceEligible = true;
    int? loadedDocstatus;
    List<_SalesInvoiceLineDraft> loadedLines = <_SalesInvoiceLineDraft>[
      _SalesInvoiceLineDraft(qty: widget.isReturn ? '-1' : '1'),
    ];

    final List<Object?> bootstrapResults = await Future.wait<Object?>(
      <Future<Object?>>[
        () async {
          try {
            return await controller.fetchInitialCustomerOptions();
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
            return await _loadInitialItemOptions(controller);
          } catch (error) {
            return _SalesInvoiceItemOptionsLoadResult(
              const <SalesInvoiceItemOption>[],
              _describeItemOptionsError(error),
            );
          }
        }(),
        () async {
          try {
            if (widget.isEdit || widget.isAmend || widget.isReturn) {
              final String sourceInvoiceId = widget.isEdit
                  ? widget.salesInvoiceId!
                  : widget.isAmend
                  ? widget.amendedFromInvoiceId!
                  : widget.returnAgainstInvoiceId!;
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
    final Object? itemOptionsBootstrap = bootstrapResults[6];
    if (itemOptionsBootstrap is _SalesInvoiceItemOptionsLoadResult) {
      initialItemOptions = itemOptionsBootstrap.options;
    } else {
      initialItemOptions = const <SalesInvoiceItemOption>[];
    }

    final Object? documentBootstrap = bootstrapResults[7];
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
            : AppDateFormat.formatDisplayDate(invoice.postingDate!);
        currency = invoice.currency.trim();
        priceList = invoice.priceList.trim();
        sourceWarehouse = invoice.sourceWarehouse.trim();
        updateStock = true;
        isPos = invoice.isPos;
        paymentMode = invoice.paymentMode.trim();
        grandTotal = invoice.grandTotal.toStringAsFixed(2);
        returnAgainst = widget.isReturn
            ? invoice.id
            : invoice.returnAgainst.trim();
        if (widget.isReturn && !invoice.canCreateReturn) {
          returnSourceEligible = false;
          errorMessage = l10n.salesInvoiceReturnNotAllowedCreditNoteIssuedMessage;
        }

        if (invoice.items.isNotEmpty) {
          loadedLines = invoice.items
              .map(
                (line) => _SalesInvoiceLineDraft(
                  itemCode: line.itemCode,
                  itemLabel: line.itemCode,
                  qty: NumberDisplay.decimal(
                    widget.isReturn ? -line.qty.abs() : line.qty,
                  ),
                  rate: line.rate == null
                      ? ''
                      : NumberDisplay.decimal(line.rate),
                  warehouse: line.warehouse,
                  uom: line.uom,
                  conversionFactor: line.conversionFactor,
                  batchNo: line.batchNo,
                  serialNo: line.serialNo,
                  expiryDate: line.expiryDate == null
                      ? ''
                      : AppDateFormat.formatDisplayDate(line.expiryDate!),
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
    } else if ((widget.isEdit || widget.isAmend || widget.isReturn) &&
        documentBootstrap != null) {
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
      _itemOptions = _mergeItemOptionsWithLines(initialItemOptions, loadedLines);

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
      } else if (widget.isReturn && errorMessage == null) {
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
      if ((widget.isEdit || widget.isAmend || widget.isReturn) &&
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
      if ((widget.isEdit || widget.isAmend || widget.isReturn) &&
          _sourceWarehouseController.text.trim().isEmpty &&
          _warehouseOptions.isNotEmpty) {
        _sourceWarehouseController.text = _warehouseOptions.first;
      }
      if ((widget.isEdit || widget.isAmend || widget.isReturn) &&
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
      _returnAgainstValue = returnAgainst.trim().isEmpty ? null : returnAgainst;
      _returnSourceEligible = returnSourceEligible;
      _loading = false;
      _hasLocalChanges = false;
    });

    try {
      await _hydrateAllLineUoms();
      await _refreshAllLineBatchOptions();
      await _hydrateAllLineRates(force: !widget.isEdit && !widget.isAmend);
    } finally {
      _hasLocalChanges = false;
      _suspendDirtyTracking = false;
    }
    await _attachLiveRefreshBinding();
  }

  Future<_SalesInvoiceItemOptionsLoadResult> _loadInitialItemOptions(
    SalesInvoicesController controller,
  ) async {
    try {
      final List<SalesInvoiceItemOption> initial =
          await controller.fetchInitialItemOptions();
      if (initial.isNotEmpty) {
        return _SalesInvoiceItemOptionsLoadResult(initial, null);
      }
    } catch (error) {
      return _SalesInvoiceItemOptionsLoadResult(
        const <SalesInvoiceItemOption>[],
        _describeItemOptionsError(error),
      );
    }

    try {
      final List<SalesInvoiceItemOption> fallback = await controller
          .fetchItemOptions(query: '');
      if (fallback.isNotEmpty) {
        return _SalesInvoiceItemOptionsLoadResult(fallback, null);
      }
    } catch (error) {
      return _SalesInvoiceItemOptionsLoadResult(
        const <SalesInvoiceItemOption>[],
        _describeItemOptionsError(error),
      );
    }

    return const _SalesInvoiceItemOptionsLoadResult(
      <SalesInvoiceItemOption>[],
      null,
    );
  }

  String _describeItemOptionsError(Object error) {
    if (error is Failure) {
      return error.message;
    }
    final String raw = error.toString().trim();
    if (raw.isEmpty) {
      return 'Failed to load items. Check your connection and try again.';
    }
    return raw.startsWith('Exception: ')
        ? raw.substring('Exception: '.length).trim()
        : raw;
  }

  Future<List<AppMenuEntry>> _searchSalesItemEntries(String query) async {
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    try {
      final List<SalesInvoiceItemOption> options = query.trim().isEmpty
          ? await controller.fetchInitialItemOptions()
          : await controller.fetchItemOptions(query: query);
      if (!mounted) {
        return const <AppMenuEntry>[];
      }
      setState(() {
        _itemOptions = _mergeItemOptionsWithLines(options, _lines);
      });
      return options
          .map(
            (SalesInvoiceItemOption option) =>
                AppMenuEntry(value: option.value, label: option.label),
          )
          .toList(growable: false);
    } catch (_) {
      return const <AppMenuEntry>[];
    }
  }

  Future<List<AppMenuEntry>> _searchSalesCustomerEntries(String query) async {
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    try {
      final List<SalesInvoiceCustomerOption> options = query.trim().isEmpty
          ? await controller.fetchInitialCustomerOptions()
          : await controller.searchCustomerOptions(query: query);
      if (!mounted) {
        return const <AppMenuEntry>[];
      }
      final String currentCustomer =
          (_selectedCustomer ?? _customerController.text).trim();
      setState(() {
        _customerOptions = _mergeCustomerOptionsWithCurrent(
          options,
          currentCustomer,
        );
      });
      return options
          .map(
            (SalesInvoiceCustomerOption option) =>
                AppMenuEntry(value: option.value, label: option.label),
          )
          .toList(growable: false);
    } catch (_) {
      return const <AppMenuEntry>[];
    }
  }

  String _normalizedSourceWarehouse() {
    return _sourceWarehouseController.text.trim();
  }

  String _normalizedPostingDate() {
    return AppDateFormat.toServerDateString(
      _postingDateController.text.trim(),
    );
  }

  double _resolvedLineQtyForBatchLookup(_SalesInvoiceLineDraft line) {
    return (_parseNullableAmount(line.qtyController.text) ?? 0).abs();
  }

  void _applyBatchSelection(
    _SalesInvoiceLineDraft line,
    ItemBatchOption option, {
    bool overwriteBatch = true,
    bool overwriteExpiry = true,
  }) {
    if (overwriteBatch) {
      line.batchNoController.text = option.batchNo;
    }
    if (line.hasExpiryDate && overwriteExpiry) {
      final DateTime? expiryDate = option.expiryDate;
      line.expiryDateController.text = expiryDate == null
          ? ''
          : AppDateFormat.formatDisplayDate(expiryDate);
    }
  }

  Future<void> _refreshAllLineBatchOptions() async {
    final List<Future<void>> refreshes = _lines
        .map(_refreshLineBatchOptions)
        .toList(growable: false);
    await Future.wait<void>(refreshes);
  }

  Future<void> _refreshLineBatchOptions(_SalesInvoiceLineDraft line) async {
    if (!mounted || !_lines.contains(line)) {
      return;
    }
    if (widget.isReturn || !line.hasBatchNo) {
      setState(() {
        line.batchOptionsLoading = false;
        line.batchOptions = const <ItemBatchOption>[];
      });
      return;
    }

    final String itemCode = _lineItemCode(line);
    final String warehouse = _normalizedSourceWarehouse();
    final String postingDate = _normalizedPostingDate();
    final double qty = _resolvedLineQtyForBatchLookup(line);

    if (itemCode.isEmpty || warehouse.isEmpty || postingDate.isEmpty || qty <= 0) {
      setState(() {
        line.batchOptionsLoading = false;
        line.batchOptions = const <ItemBatchOption>[];
      });
      return;
    }

    final int requestId = ++line.batchOptionsRequestId;
    setState(() {
      line.batchOptionsLoading = true;
    });

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    try {
      final List<ItemBatchOption> options = await controller.fetchValidBatchOptions(
        itemCode: itemCode,
        warehouse: warehouse,
        postingDate: postingDate,
        qty: qty,
      );
      if (!mounted ||
          !_lines.contains(line) ||
          line.batchOptionsRequestId != requestId) {
        return;
      }

      setState(() {
        line.batchOptionsLoading = false;
        line.batchOptions = List<ItemBatchOption>.unmodifiable(options);
        final String currentBatch = line.batchNoController.text.trim();
        if (options.length == 1) {
          _applyBatchSelection(line, options.first);
          return;
        }
        if (currentBatch.isNotEmpty) {
          final ItemBatchOption? matched = options
              .cast<ItemBatchOption?>()
              .firstWhere(
                (ItemBatchOption? option) => option?.batchNo == currentBatch,
                orElse: () => null,
              );
          if (matched != null) {
            _applyBatchSelection(
              line,
              matched,
              overwriteBatch: false,
              overwriteExpiry: true,
            );
            return;
          }
          line.batchNoController.clear();
          if (line.hasExpiryDate) {
            line.expiryDateController.clear();
          }
        }
      });
    } catch (_) {
      if (!mounted ||
          !_lines.contains(line) ||
          line.batchOptionsRequestId != requestId) {
        return;
      }
      setState(() {
        line.batchOptionsLoading = false;
        line.batchOptions = const <ItemBatchOption>[];
      });
    }
  }

  Future<void> _pickPostingDate() async {
    final DateTime initialDate =
        AppDateFormat.parseFlexibleDate(_postingDateController.text.trim()) ??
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
      _postingDateController.text = AppDateFormat.formatDisplayDate(
        selectedDate,
      );
    });
    _markDirty();
    unawaited(_refreshAllLineBatchOptions());
  }

  Future<void> _pickLineExpiryDate(_SalesInvoiceLineDraft line) async {
    final DateTime initialDate =
        AppDateFormat.parseFlexibleDate(line.expiryDateController.text.trim()) ??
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
      line.expiryDateController.text = AppDateFormat.formatDisplayDate(
        selectedDate,
      );
    });
    _markDirty();
  }

  void _addItemLine() {
    late final _SalesInvoiceLineDraft draft;
    setState(() {
      draft = _SalesInvoiceLineDraft(qty: widget.isReturn ? '-1' : '1');
      _attachLineDirtyListeners(draft);
      _lines.add(draft);
    });
    _markDirty();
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

  Future<void> _hydrateAllLineUoms() async {
    final List<String> itemCodes = _lines
        .map(_lineItemCode)
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (itemCodes.isEmpty) {
      return;
    }

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final List<MapEntry<String, ItemTransactionMeta>> resolved =
        await Future.wait<MapEntry<String, ItemTransactionMeta>>(
          itemCodes.map((String itemCode) async {
            try {
              final ItemTransactionMeta meta =
                  await controller.fetchItemTransactionMeta(itemCode);
              return MapEntry<String, ItemTransactionMeta>(itemCode, meta);
            } catch (_) {
              return MapEntry<String, ItemTransactionMeta>(
                itemCode,
                _fallbackTransactionMetaForItem(itemCode),
              );
            }
          }),
        );
    if (!mounted) {
      return;
    }

    final Map<String, ItemTransactionMeta> metaByItem =
        <String, ItemTransactionMeta>{
          for (final MapEntry<String, ItemTransactionMeta> entry in resolved)
            entry.key: entry.value,
        };

    setState(() {
      for (final _SalesInvoiceLineDraft line in _lines) {
        final String itemCode = _lineItemCode(line);
        if (itemCode.isEmpty) {
          continue;
        }
        _applyFetchedItemMeta(
          line,
          metaByItem[itemCode] ??
              _fallbackTransactionMetaForItem(itemCode, line: line),
        );
      }
    });
  }

  Future<void> _applyItemSelection(
    _SalesInvoiceLineDraft line,
    String itemCode, {
    String? preferredLabel,
    String? preferredUom,
    double? preferredConversionFactor,
    bool forceRateHydrate = false,
  }) async {
    final String normalizedItemCode = itemCode.trim();
    if (normalizedItemCode.isEmpty) {
      if (!mounted) {
        return;
      }
      setState(() {
        line.selectedItemCode = null;
        line.selectedItemLabel = null;
        line.itemCodeController.clear();
        line.uomRows = const <ItemUomRow>[];
        line.selectedUom = null;
        line.conversionFactor = 1;
        line.hasBatchNo = false;
        line.hasSerialNo = false;
        line.hasExpiryDate = false;
        _clearLineTracking(line);
        if (forceRateHydrate) {
          line.rateController.clear();
        }
      });
      return;
    }

    final bool itemChanged = _lineItemCode(line) != normalizedItemCode;

    if (mounted) {
      setState(() {
        line.selectedItemCode = normalizedItemCode;
        line.selectedItemLabel =
            (preferredLabel ?? normalizedItemCode).trim().isEmpty
            ? normalizedItemCode
            : (preferredLabel ?? normalizedItemCode).trim();
        line.itemCodeController.text = normalizedItemCode;
        if (itemChanged) {
          _clearLineTracking(line);
        }
        _applyFetchedItemMeta(
          line,
          _fallbackTransactionMetaForItem(normalizedItemCode, line: line),
          preferredUom: preferredUom,
          preferredConversionFactor: preferredConversionFactor,
        );
      });
    }

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    try {
      final ItemTransactionMeta meta = await controller.fetchItemTransactionMeta(
        normalizedItemCode,
      );
      if (!mounted || !_lines.contains(line)) {
        return;
      }
      setState(() {
        _applyFetchedItemMeta(
          line,
          meta,
          preferredUom: preferredUom,
          preferredConversionFactor: preferredConversionFactor,
        );
      });
    } catch (_) {
      // Keep the seeded stock UOM fallback when the remote fetch fails.
    }

    await _refreshLineBatchOptions(line);
    await _hydrateLineRate(line, force: forceRateHydrate);
  }

  void _applyFetchedItemMeta(
    _SalesInvoiceLineDraft line,
    ItemTransactionMeta meta, {
    String? preferredUom,
    double? preferredConversionFactor,
  }) {
    _applyFetchedUomRows(
      line,
      meta.uomRows,
      preferredUom: preferredUom,
      preferredConversionFactor: preferredConversionFactor,
    );
    line.hasBatchNo =
        meta.hasBatchNo || line.batchNoController.text.trim().isNotEmpty;
    line.hasSerialNo =
        meta.hasSerialNo || line.serialNoController.text.trim().isNotEmpty;
    line.hasExpiryDate =
        meta.hasExpiryDate || line.expiryDateController.text.trim().isNotEmpty;
    if (!line.hasBatchNo) {
      line.batchNoController.clear();
      line.batchOptions = const <ItemBatchOption>[];
      line.batchOptionsLoading = false;
    }
    if (!line.hasSerialNo) {
      line.serialNoController.clear();
    }
    if (!line.hasExpiryDate) {
      line.expiryDateController.clear();
    }
  }

  void _applyFetchedUomRows(
    _SalesInvoiceLineDraft line,
    List<ItemUomRow> rows, {
    String? preferredUom,
    double? preferredConversionFactor,
  }) {
    final List<ItemUomRow> mergedRows = mergeItemUomRows(
      rows,
      currentUom: preferredUom ?? line.selectedUom,
      currentConversionFactor:
          preferredConversionFactor ?? line.conversionFactor,
    );
    final String resolvedUom = resolveSelectedItemUom(
      mergedRows,
      preferredUom: preferredUom ?? line.selectedUom,
    );

    line.uomRows = mergedRows;
    line.selectedUom = resolvedUom.isEmpty ? null : resolvedUom;
    line.conversionFactor = resolveItemConversionFactor(
      mergedRows,
      line.selectedUom,
      fallback:
          (preferredConversionFactor != null && preferredConversionFactor > 0)
          ? preferredConversionFactor
          : 1,
    );
  }

  List<ItemUomRow> _fallbackUomRowsForItem(String itemCode) {
    final String normalizedItemCode = itemCode.trim();
    if (normalizedItemCode.isEmpty) {
      return const <ItemUomRow>[];
    }
    final SalesInvoiceItemOption? option = _itemOptions
        .cast<SalesInvoiceItemOption?>()
        .firstWhere(
          (SalesInvoiceItemOption? value) =>
              value?.itemCode.trim() == normalizedItemCode ||
              value?.value.trim() == normalizedItemCode,
          orElse: () => null,
        );
    final String stockUom = (option?.stockUom ?? '').trim();
    if (stockUom.isEmpty) {
      return const <ItemUomRow>[];
    }
    return <ItemUomRow>[ItemUomRow(uom: stockUom, conversionFactor: 1)];
  }

  ItemTransactionMeta _fallbackTransactionMetaForItem(
    String itemCode, {
    _SalesInvoiceLineDraft? line,
  }) {
    return ItemTransactionMeta(
      itemCode: itemCode.trim(),
      uomRows: _fallbackUomRowsForItem(itemCode),
      hasBatchNo:
          line?.hasBatchNo == true ||
          (line?.batchNoController.text.trim().isNotEmpty ?? false),
      hasSerialNo:
          line?.hasSerialNo == true ||
          (line?.serialNoController.text.trim().isNotEmpty ?? false),
      hasExpiryDate:
          line?.hasExpiryDate == true ||
          (line?.expiryDateController.text.trim().isNotEmpty ?? false),
    );
  }

  void _clearLineTracking(_SalesInvoiceLineDraft line) {
    line.batchOptionsRequestId++;
    line.batchOptions = const <ItemBatchOption>[];
    line.batchOptionsLoading = false;
    line.batchNoController.clear();
    line.serialNoController.clear();
    line.expiryDateController.clear();
  }

  String _lineItemCode(_SalesInvoiceLineDraft line) {
    return (line.selectedItemCode ?? line.itemCodeController.text).trim();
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
    final Map<String, Map<String, double>> rates =
        await controller.fetchItemRateMap(
      priceList: priceList,
      itemCodes: itemCodes,
      postingDate: _normalizedPostingDate().isNotEmpty
          ? _normalizedPostingDate()
          : null,
    );
    if (!mounted || rates.isEmpty) {
      return;
    }

    bool changed = false;
    for (final _SalesInvoiceLineDraft line in _lines) {
      final String itemCode = _lineItemCode(line);
      final Map<String, double>? ratesByUom = rates[itemCode];
      final double? rate = _resolveRateForUom(
        ratesByUom,
        line.selectedUom,
        uomRows: line.uomRows,
      );
      if (rate == null) {
        if (force && ratesByUom != null && ratesByUom.isNotEmpty) {
          line.rateController.clear();
          changed = true;
        }
        continue;
      }
      if (!force && line.rateController.text.trim().isNotEmpty) {
        continue;
      }
      line.rateController.text = NumberDisplay.decimal(rate);
      changed = true;
    }

    if (mounted && changed) {
      setState(() {});
    }
  }

  Future<void> _hydrateLineRate(
    _SalesInvoiceLineDraft line, {
    bool force = false,
  }) async {
    final String itemCode = _lineItemCode(line);
    final String priceList = (_selectedPriceList ?? _priceListController.text)
        .trim();
    if (itemCode.isEmpty || priceList.isEmpty) {
      return;
    }

    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final Map<String, Map<String, double>> rates =
        await controller.fetchItemRateMap(
      priceList: priceList,
      itemCodes: <String>[itemCode],
      postingDate: _normalizedPostingDate().isNotEmpty
          ? _normalizedPostingDate()
          : null,
    );
    if (!mounted) {
      return;
    }

    final Map<String, double>? ratesByUom = rates[itemCode];
    final double? rate = _resolveRateForUom(
      ratesByUom,
      line.selectedUom,
      uomRows: line.uomRows,
    );
    if (rate == null) {
      if (force && ratesByUom != null && ratesByUom.isNotEmpty) {
        setState(() {
          line.rateController.clear();
        });
      }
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
    final String? scannedValue = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || scannedValue == null || scannedValue.trim().isEmpty) {
      return;
    }

    final String normalized = scannedValue.trim();
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final SalesInvoiceItemOption? matched = await controller
        .findItemOptionByBarcode(normalized);
    if (!mounted) {
      return;
    }
    if (matched == null) {
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      context.showAppError(
        l10n.salesInvoiceNoItemFoundForBarcodeMessage(normalized),
      );
      return;
    }

    final bool appendBlankLine = index == _lines.length - 1;
    setState(() {
      _itemOptions = _mergeItemOptionsWithLines(
        <SalesInvoiceItemOption>[matched, ..._itemOptions],
        _lines,
      );
      if ((line.qtyController.text.trim()).isEmpty ||
          (_parseNullableAmount(line.qtyController.text) ?? 0) == 0) {
        line.qtyController.text = widget.isReturn ? '-1' : '1';
      }
      if (appendBlankLine) {
        final _SalesInvoiceLineDraft draft = _SalesInvoiceLineDraft(
          qty: widget.isReturn ? '-1' : '1',
        );
        _attachLineDirtyListeners(draft);
        _lines.add(draft);
      }
    });
    _markDirty();

    await _applyItemSelection(
      line,
      matched.itemCode,
      preferredLabel: matched.label,
      forceRateHydrate: true,
    );
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (widget.isEdit && (_loadedDocstatus ?? 0) != 0) {
      context.showAppError(l10n.salesInvoiceOnlyDraftEditableMessage);
      return;
    }
    if (widget.isReturn && !_returnSourceEligible) {
      context.showAppError(
        l10n.salesInvoiceReturnNotAllowedCreditNoteIssuedMessage,
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final String normalizedWarehouse = _sourceWarehouseController.text.trim();
    final List<SalesInvoiceLineInput> lines = <SalesInvoiceLineInput>[];
    for (int i = 0; i < _lines.length; i++) {
      final _SalesInvoiceLineDraft line = _lines[i];
      final String itemCode =
          (line.selectedItemCode ?? line.itemCodeController.text).trim();
      final double? qty = _parseNullableAmount(line.qtyController.text);
      final String rateText = line.rateController.text.trim();
      final double? rate = _parseNullableAmount(rateText);

      if (itemCode.isEmpty) {
        context.showAppError(
          l10n.salesInvoiceItemRequiredInLineMessage(i + 1),
        );
        return;
      }

      if (qty == null || qty == 0) {
        context.showAppError(
          l10n.salesInvoiceQtyNotZeroInLineMessage(i + 1),
        );
        return;
      }

      if (!widget.isReturn && qty < 0) {
        context.showAppError(
          l10n.salesInvoiceQtyGreaterThanZeroInLineMessage(i + 1),
        );
        return;
      }

      if (widget.isReturn && qty > 0) {
        context.showAppError(
          l10n.salesInvoiceReturnQtyNegativeInLineMessage(i + 1),
        );
        return;
      }

      if (rateText.isNotEmpty && rate == null) {
        context.showAppError(
          l10n.salesInvoiceItemPriceValidInLineMessage(i + 1),
        );
        return;
      }

      final String selectedUom = (line.selectedUom ?? '').trim();
      if (selectedUom.isEmpty) {
        context.showAppError(
          l10n.salesInvoiceUomRequiredInLineMessage(i + 1),
        );
        return;
      }

      final String batchNo = line.batchNoController.text.trim();
      if (line.hasBatchNo && batchNo.isEmpty) {
        context.showAppError(
          l10n.salesInvoiceBatchRequiredInLineMessage(i + 1),
        );
        return;
      }

      final String expiryDate = line.expiryDateController.text.trim();
      if (expiryDate.isNotEmpty &&
          AppDateFormat.parseFlexibleDate(expiryDate) == null) {
        context.showAppError(
          l10n.salesInvoiceExpiryValidInLineMessage(i + 1),
        );
        return;
      }

      final double conversionFactor = resolveItemConversionFactor(
        line.uomRows,
        selectedUom,
        fallback: line.conversionFactor,
      );

      lines.add(
        SalesInvoiceLineInput(
          itemCode: itemCode,
          qty: qty,
          uom: selectedUom,
          conversionFactor: conversionFactor,
          rate: rate,
          warehouse: widget.isReturn && line.warehouse.trim().isNotEmpty
              ? line.warehouse.trim()
              : normalizedWarehouse,
          batchNo: batchNo,
          serialNo: line.serialNoController.text.trim(),
          expiryDate: expiryDate.isEmpty
              ? null
              : AppDateFormat.toServerDateString(expiryDate),
        ),
      );
    }

    if (lines.isEmpty) {
      context.showAppError(l10n.salesInvoiceAtLeastOneLineRequiredMessage);
      return;
    }

    if (normalizedWarehouse.isEmpty) {
      context.showAppError(
        widget.isReturn
            ? l10n.salesInvoiceTargetWarehouseRequiredMessage
            : l10n.salesInvoiceSourceWarehouseRequiredMessage,
      );
      return;
    }

    if (widget.isReturn && (_returnAgainstValue ?? '').trim().isEmpty) {
      context.showAppError(l10n.salesInvoiceReturnAgainstRequiredMessage);
      return;
    }

    final String paymentMode = _normalizedModeOfPayment();
    final double paymentAmount = _resolvedGrandTotalAmount(
      _invoicePreviewTotal(),
    );

    if (_isPos) {
      if (paymentMode.isEmpty) {
        context.showAppError(
          l10n.salesInvoiceModeOfPaymentRequiredForPosMessage,
        );
        return;
      }
      if ((!widget.isReturn && paymentAmount <= 0) ||
          (widget.isReturn && paymentAmount == 0)) {
        context.showAppError(
          widget.isReturn
              ? l10n.salesInvoicePosReturnPaymentAmountNotZeroMessage
              : l10n.salesInvoicePosPaymentAmountGreaterThanZeroMessage,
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

    if (!widget.isReturn) {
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
        context.showAppError(
          stockValidation.message ?? 'Insufficient stock.',
        );
        return;
      }
    }

    final Failure? failure = widget.isEdit
        ? await controller.updateSalesInvoice(
            id: widget.salesInvoiceId!,
            isReturn: widget.isReturn || (_returnAgainstValue ?? '').isNotEmpty,
            returnAgainst: _returnAgainstValue,
            customer: _customerController.text,
            postingDate: _normalizedPostingDate(),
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
            isReturn: widget.isReturn,
            returnAgainst: _returnAgainstValue,
            customer: _customerController.text,
            postingDate: _normalizedPostingDate(),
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
      context.showAppFailure(l10n.localizedSalesInvoiceFailure(failure));
      return;
    }

    _hasLocalChanges = false;
    context.showAppSuccess(
      widget.isEdit
          ? l10n.salesInvoiceSavedDraftMessage
          : widget.isAmend
          ? l10n.salesInvoiceAmendedSavedDraftMessage
          : widget.isReturn
          ? l10n.salesInvoiceReturnSavedDraftMessage
          : l10n.salesInvoiceCreatedSavedDraftMessage,
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool isBusy = _loading || _submitting;
    final bool baseCanSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.salesInvoices,
      isEdit: widget.isEdit,
    );
    final bool canSubmit = widget.isEdit
        ? baseCanSubmit && (_loadedDocstatus ?? 0) == 0
        : baseCanSubmit && (!widget.isReturn || _returnSourceEligible);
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
              ? l10n.salesInvoiceEditTitle
              : widget.isAmend
              ? l10n.salesInvoiceAmendTitle
              : widget.isReturn
              ? l10n.salesInvoiceReturnTitle
              : l10n.salesInvoiceCreateTitle,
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
                                        ? l10n.salesInvoiceOnlyDraftEditableMessage
                                        : widget.isEdit
                                        ? l10n.salesInvoiceReadOnlyPermissionMessage
                                        : widget.isAmend
                                        ? l10n.salesInvoiceNoAmendPermissionMessage
                                        : widget.isReturn &&
                                              !_returnSourceEligible
                                        ? l10n.salesInvoiceReturnNotAllowedCreditNoteIssuedMessage
                                        : widget.isReturn
                                        ? l10n.salesInvoiceNoReturnPermissionMessage
                                        : l10n.salesInvoiceNoCreatePermissionMessage,
                                  ),
                                ),
                              if (widget.isReturn &&
                                  (_returnAgainstValue ?? '').trim().isNotEmpty)
                                ...<Widget>[
                                  AppSectionTitle(
                                    title: l10n.returnDetailsLabel,
                                  ),
                                  _FieldLabel(label: l10n.seriesLabel),
                                  AppHoverClearTextFormField(
                                    initialValue: _returnAgainstValue,
                                    readOnly: true,
                                    decoration: const InputDecoration(),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                              AppSectionTitle(title: l10n.invoiceInformationLabel),
                              _FieldLabel(label: '${l10n.customerLabel} *'),
                              AppSearchableValueField(
                                value: _selectedCustomer,
                                hintText: l10n.searchCustomerNameHint,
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
                                    return l10n.customerRequiredMessage;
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
                                search: _searchSalesCustomerEntries,
                              ),
                              const SizedBox(height: 14),
                              _FieldLabel(label: '${l10n.postingDateLabel} *'),
                              AppHoverClearTextFormField(
                                controller: _postingDateController,
                                readOnly: true,
                                decoration: InputDecoration(
                                  hintText: AppDateFormat.currentFrappeDateFormat,
                                  suffixIcon: IconButton(
                                    onPressed: _pickPostingDate,
                                    icon: const Icon(
                                      Icons.calendar_today_outlined,
                                    ),
                                  ),
                                ),
                                validator: (String? value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return l10n.dateRequiredMessage;
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              _FieldLabel(label: '${l10n.currencyLabel} *'),
                              if (availableCurrencyOptions.isNotEmpty)
                                AppSearchableMenuField(
                                  controller: _currencyController,
                                  hintText: l10n.searchCurrencyHint,
                                  options: availableCurrencyOptions,
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return l10n.pleaseSelect(l10n.currencyLabel);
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
                                AppHoverClearTextFormField(
                                  controller: _currencyController,
                                  decoration: InputDecoration(
                                    hintText: l10n.currencyLabel,
                                  ),
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return l10n.pleaseSelect(l10n.currencyLabel);
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: 14),
                              _FieldLabel(label: '${l10n.priceListLabel} *'),
                              if (_priceListOptions.isNotEmpty)
                                AppSearchableMenuField(
                                  controller: _priceListController,
                                  hintText: l10n.searchPriceListHint,
                                  options: _priceListOptions,
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return l10n.priceListRequiredMessage;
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
                                AppHoverClearTextFormField(
                                  controller: _priceListController,
                                  decoration: InputDecoration(
                                    hintText: l10n.priceListLabel,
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
                                      return l10n.priceListRequiredMessage;
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: 14),
                              _FieldLabel(
                                label: widget.isReturn
                                    ? l10n.targetWarehouseLabel
                                    : l10n.sourceWarehouseLabel,
                              ),
                              if (_warehouseOptions.isNotEmpty)
                                AppSearchableMenuField(
                                  controller: _sourceWarehouseController,
                                  hintText: widget.isReturn
                                      ? l10n.searchTargetWarehouseHint
                                      : l10n.searchSourceWarehouseHint,
                                  options: _warehouseOptions,
                                  onSelected: (String? value) {
                                    setState(() {
                                      final String normalized =
                                          (value ?? '').trim();
                                      _sourceWarehouseController.text =
                                          normalized;
                                    });
                                    unawaited(_refreshAllLineBatchOptions());
                                  },
                                )
                              else
                                AppHoverClearTextFormField(
                                  controller: _sourceWarehouseController,
                                  decoration: InputDecoration(
                                    hintText: widget.isReturn
                                        ? l10n.targetWarehouseLabel
                                        : l10n.sourceWarehouseLabel,
                                  ),
                                  onChanged: (_) {
                                    unawaited(_refreshAllLineBatchOptions());
                                  },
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
                                    l10n.itemsLabel,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  );
                                  final Widget action = OutlinedButton.icon(
                                    onPressed: isBusy ? null : _addItemLine,
                                    icon: const Icon(Icons.add_rounded),
                                    label: Text(l10n.addLineLabel),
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
                              ..._buildSalesInvoiceItemLines(this, isBusy),
                              const SizedBox(height: 20),
                              AppSectionTitle(title: l10n.paymentSummaryLabel),
                              _FieldLabel(label: l10n.grandTotalLabel),
                              AppHoverClearTextFormField(
                                key: ValueKey<String>(
                                  'grand-total-$displayGrandTotal',
                                ),
                                initialValue: displayGrandTotal,
                                readOnly: true,
                                decoration: const InputDecoration(),
                              ),
                              const SizedBox(height: 14),
                              _InlineCheckboxField(
                                label: l10n.collectPaymentNowLabel,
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
                                _FieldLabel(
                                  label: '${l10n.modeOfPaymentLabel} *',
                                ),
                                const SizedBox(height: 8),
                                Builder(
                                  builder: (BuildContext context) {
                                    final List<String> paymentModeChoices =
                                        _paymentModeChoices();
                                    final String selectedValue =
                                        _normalizedModeOfPayment();
                                    if (paymentModeChoices.isEmpty) {
                                      return Text(
                                        l10n.noPaymentMethodsAvailableLabel,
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
                                                  icon:
                                                      _iconForSalesInvoicePaymentMode(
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
    final double current =
        _parseNullableAmount(line.qtyController.text) ??
        (widget.isReturn ? -1 : 1);
    if (widget.isReturn) {
      final double next = current + delta;
      if (next >= 0) {
        return;
      }
      setState(() {
        line.qtyController.text = _formatEditableNumber(next);
      });
      unawaited(_refreshLineBatchOptions(line));
      return;
    }

    final double next = (current + delta).clamp(0, 999999);
    if (next <= 0) {
      return;
    }

    setState(() {
      line.qtyController.text = _formatEditableNumber(next);
    });
    unawaited(_refreshLineBatchOptions(line));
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
    if (qty == 0 || rate <= 0) {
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
    if (previewTotal != 0) {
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
          label: (line.selectedItemLabel ?? value).trim().isEmpty
              ? value
              : (line.selectedItemLabel ?? value).trim(),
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

}
