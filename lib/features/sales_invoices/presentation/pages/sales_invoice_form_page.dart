import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/sales_invoices_controller.dart';

class SalesInvoiceFormPage extends ConsumerStatefulWidget {
  const SalesInvoiceFormPage({super.key, this.salesInvoiceId});

  final String? salesInvoiceId;

  bool get isEdit => salesInvoiceId != null;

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
  late final TextEditingController _statusController;

  List<String> _customerOptions = const <String>[];
  List<String> _currencyOptions = const <String>[];
  List<String> _priceListOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _modeOfPaymentOptions = const <String>[];
  List<String> _statusOptions = const <String>[];
  Map<String, String> _priceListCurrencyMap = const <String, String>{};
  List<SalesInvoiceItemOption> _itemOptions = const <SalesInvoiceItemOption>[];
  final List<_SalesInvoiceLineDraft> _lines = <_SalesInvoiceLineDraft>[];

  String? _selectedCustomer;
  String? _selectedCurrency;
  String? _selectedPriceList;
  String? _selectedSourceWarehouse;
  String? _selectedModeOfPayment;
  String? _selectedStatus;
  bool _isPos = false;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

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
    _statusController = TextEditingController();

    _postingDateController.text = DateFormat(
      'yyyy-MM-dd',
    ).format(DateTime.now());
    _lines.add(_SalesInvoiceLineDraft());
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customerController.dispose();
    _postingDateController.dispose();
    _currencyController.dispose();
    _priceListController.dispose();
    _sourceWarehouseController.dispose();
    _modeOfPaymentController.dispose();
    _grandTotalController.dispose();
    _statusController.dispose();
    for (final _SalesInvoiceLineDraft line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _initialize() async {
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );

    String? errorMessage;
    List<String> customerOptions = const <String>[];
    List<String> currencyOptions = const <String>[];
    List<String> priceListOptions = const <String>[];
    List<String> warehouseOptions = const <String>[];
    List<String> modeOfPaymentOptions = const <String>[];
    List<String> statusOptions = const <String>[];
    Map<String, String> priceListCurrencyMap = const <String, String>{};
    List<SalesInvoiceItemOption> itemOptions = const <SalesInvoiceItemOption>[];

    String id = '';
    String customer = '';
    String postingDate = _postingDateController.text;
    String currency = '';
    String priceList = '';
    String sourceWarehouse = '';
    bool isPos = false;
    String paymentMode = '';
    String grandTotal = '';
    String status = '';
    List<_SalesInvoiceLineDraft> loadedLines = <_SalesInvoiceLineDraft>[
      _SalesInvoiceLineDraft(),
    ];

    try {
      customerOptions = await controller.fetchCustomerOptions();
    } catch (_) {
      customerOptions = const <String>[];
    }

    try {
      currencyOptions = await controller.fetchCurrencyOptions();
    } catch (_) {
      currencyOptions = const <String>[];
    }

    try {
      priceListOptions = await controller.fetchPriceListOptions();
    } catch (_) {
      priceListOptions = const <String>[];
    }

    try {
      priceListCurrencyMap = await controller.fetchPriceListCurrencyMap();
    } catch (_) {
      priceListCurrencyMap = const <String, String>{};
    }

    try {
      warehouseOptions = await controller.fetchWarehouseOptions();
    } catch (_) {
      warehouseOptions = const <String>[];
    }

    try {
      modeOfPaymentOptions = await controller.fetchModeOfPaymentOptions();
    } catch (_) {
      modeOfPaymentOptions = const <String>[];
    }

    try {
      itemOptions = await controller.fetchItemOptions();
    } catch (_) {
      itemOptions = const <SalesInvoiceItemOption>[];
    }

    statusOptions = await controller.fetchStatusOptions();

    if (widget.isEdit) {
      try {
        final invoice = await controller.getSalesInvoiceDetail(
          widget.salesInvoiceId!,
        );
        id = invoice.id;
        customer = invoice.customer.trim();
        postingDate = invoice.postingDate == null
            ? ''
            : DateFormat('yyyy-MM-dd').format(invoice.postingDate!);
        currency = invoice.currency.trim();
        priceList = invoice.priceList.trim();
        sourceWarehouse = invoice.sourceWarehouse.trim();
        isPos = invoice.isPos;
        paymentMode = invoice.paymentMode.trim();
        grandTotal = invoice.grandTotal.toStringAsFixed(2);
        status = invoice.status.trim();

        if (invoice.items.isNotEmpty) {
          loadedLines = invoice.items
              .map(
                (line) => _SalesInvoiceLineDraft(
                  itemCode: line.itemCode,
                  qty: line.qty.toString(),
                  rate: line.rate?.toString() ?? '',
                ),
              )
              .toList(growable: false);
        }
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      for (final _SalesInvoiceLineDraft line in loadedLines) {
        line.dispose();
      }
      return;
    }

    itemOptions = _mergeItemOptionsWithLines(itemOptions, loadedLines);
    final List<String> mergedCustomerOptions = _mergeWithCurrent(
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
    final List<String> mergedStatusOptions = _mergeWithCurrent(
      statusOptions,
      status,
    );

    for (final _SalesInvoiceLineDraft line in loadedLines) {
      if (line.qtyController.text.trim().isEmpty) {
        line.qtyController.text = '1';
      }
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
      _statusOptions = mergedStatusOptions;
      _priceListCurrencyMap = priceListCurrencyMap;
      _itemOptions = itemOptions;

      if (widget.isEdit && errorMessage == null) {
        _nameController.text = id;
        _customerController.text = customer;
        _postingDateController.text = postingDate;
        _currencyController.text = currency;
        _priceListController.text = priceList;
        _sourceWarehouseController.text = sourceWarehouse;
        _modeOfPaymentController.text = paymentMode;
        _grandTotalController.text = grandTotal;
        _statusController.text = status;
      }

      if (widget.isEdit &&
          _customerController.text.trim().isEmpty &&
          _customerOptions.isNotEmpty) {
        _customerController.text = _customerOptions.first;
      }

      if (_statusController.text.trim().isEmpty && _statusOptions.isNotEmpty) {
        _statusController.text = _statusOptions.first;
      }
      if (widget.isEdit &&
          _currencyController.text.trim().isEmpty &&
          _currencyOptions.isNotEmpty) {
        _currencyController.text = _currencyOptions.first;
      }
      if (widget.isEdit &&
          _priceListController.text.trim().isEmpty &&
          _priceListOptions.isNotEmpty) {
        _priceListController.text = _priceListOptions.first;
      }
      if (widget.isEdit &&
          _sourceWarehouseController.text.trim().isEmpty &&
          _warehouseOptions.isNotEmpty) {
        _sourceWarehouseController.text = _warehouseOptions.first;
      }
      if (widget.isEdit &&
          isPos &&
          _modeOfPaymentController.text.trim().isEmpty &&
          _modeOfPaymentOptions.isNotEmpty) {
        _modeOfPaymentController.text = _modeOfPaymentOptions.first;
      }

      _selectedCustomer = _customerController.text.trim().isEmpty
          ? null
          : _customerController.text.trim();
      _selectedCurrency = _currencyController.text.trim().isEmpty
          ? null
          : _currencyController.text.trim();
      _selectedPriceList = _priceListController.text.trim().isEmpty
          ? null
          : _priceListController.text.trim();
      _selectedSourceWarehouse = _sourceWarehouseController.text.trim().isEmpty
          ? null
          : _sourceWarehouseController.text.trim();
      _selectedModeOfPayment = _modeOfPaymentController.text.trim().isEmpty
          ? null
          : _modeOfPaymentController.text.trim();
      _selectedStatus = _statusController.text.trim().isEmpty
          ? null
          : _statusController.text.trim();

      _syncCurrencyWithSelectedPriceList();

      _isPos = isPos;
      _errorMessage = errorMessage;
      _loading = false;
    });

    await _hydrateAllLineRates(force: !widget.isEdit);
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
  }

  void _addItemLine() {
    late final _SalesInvoiceLineDraft draft;
    setState(() {
      draft = _SalesInvoiceLineDraft();
      _lines.add(draft);
    });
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
      line.rateController.text = rate.toStringAsFixed(2);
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
    line.rateController.text = rate.toStringAsFixed(2);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final List<SalesInvoiceLineInput> lines = <SalesInvoiceLineInput>[];
    for (int i = 0; i < _lines.length; i++) {
      final _SalesInvoiceLineDraft line = _lines[i];
      final String itemCode =
          (line.selectedItemCode ?? line.itemCodeController.text).trim();
      final double? qty = double.tryParse(line.qtyController.text.trim());
      final String rateText = line.rateController.text.trim();
      final double? rate = rateText.isEmpty ? null : double.tryParse(rateText);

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

    final String paymentMode =
        (_selectedModeOfPayment ?? _modeOfPaymentController.text).trim();
    final String requestedStatus = _normalizedRequestedStatus();
    final double paymentAmount = _resolvedGrandTotalAmount(
      _invoicePreviewTotal(),
    );

    if (_statusRequiresPaidFlow(requestedStatus) && !_isPos) {
      context.showAppError(
        'Turn on POS payment to save this invoice with Paid status.',
      );
      return;
    }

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

    final Failure? failure = widget.isEdit
        ? await controller.updateSalesInvoice(
            id: widget.salesInvoiceId!,
            customer: _customerController.text,
            postingDate: _postingDateController.text,
            currency: _currencyController.text,
            priceList: _priceListController.text,
            sourceWarehouse: _sourceWarehouseController.text,
            isPos: _isPos,
            paymentMode: paymentMode,
            paymentAmount: _isPos ? paymentAmount : null,
            requestedStatus: requestedStatus,
            lines: lines,
          )
        : await controller.createSalesInvoice(
            salesInvoiceId: _nameController.text,
            customer: _customerController.text,
            postingDate: _postingDateController.text,
            currency: _currencyController.text,
            priceList: _priceListController.text,
            sourceWarehouse: _sourceWarehouseController.text,
            isPos: _isPos,
            paymentMode: paymentMode,
            paymentAmount: _isPos ? paymentAmount : null,
            requestedStatus: requestedStatus,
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

    context.showAppSuccess(
      widget.isEdit ? 'Sales invoice updated.' : 'Sales invoice created.',
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final ThemeData theme = Theme.of(context);
    final BcnThemePalette palette = theme.bcnPalette;
    final bool isBusy = _loading || _submitting;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.salesInvoices,
      isEdit: widget.isEdit,
    );
    final String resolvedStatus = (_selectedStatus ?? _statusController.text)
        .trim();
    final String resolvedPaymentMode =
        (_selectedModeOfPayment ?? _modeOfPaymentController.text).trim();
    final double previewGrandTotal = _invoicePreviewTotal();
    final String displayGrandTotal = _resolvedGrandTotalText(previewGrandTotal);
    final List<String> availableCurrencyOptions =
        _availableCurrencyOptionsForInvoice();
    final bool hasLockedCurrency = availableCurrencyOptions.length == 1;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.isEdit ? 'Edit Sales Invoice' : 'Create Sales Invoice',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              FilledButton(
                onPressed: canSubmit && !isBusy ? _save : null,
                child: isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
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
                                    padding: const EdgeInsets.only(bottom: 14),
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
                              _SalesInvoiceSectionCard(
                                step: '1',
                                title: 'Customer Information',
                                subtitle:
                                    'Customer, invoice date and pricing defaults.',
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    if (!widget.isEdit) ...<Widget>[
                                      const _FieldLabel(
                                        label: 'Invoice Name (optional)',
                                      ),
                                      TextFormField(
                                        controller: _nameController,
                                        decoration: const InputDecoration(
                                          hintText: 'Auto generated if blank',
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                    ],
                                    const _FieldLabel(label: 'Customer *'),
                                    if (_customerOptions.isNotEmpty)
                                      DropdownButtonFormField<String>(
                                        key: ValueKey<String>(
                                          'customer-${_selectedCustomer ?? ''}-${_customerOptions.length}',
                                        ),
                                        initialValue: _selectedCustomer,
                                        decoration: const InputDecoration(),
                                        items: _customerOptions
                                            .map(
                                              (String value) =>
                                                  DropdownMenuItem<String>(
                                                    value: value,
                                                    child: Text(value),
                                                  ),
                                            )
                                            .toList(growable: false),
                                        onChanged: isBusy
                                            ? null
                                            : (String? value) {
                                                setState(() {
                                                  _selectedCustomer = value;
                                                  _customerController.text =
                                                      (value ?? '').trim();
                                                });
                                              },
                                        validator: (String? value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Customer is required';
                                          }
                                          return null;
                                        },
                                      )
                                    else
                                      TextFormField(
                                        controller: _customerController,
                                        decoration: const InputDecoration(
                                          hintText: 'Customer',
                                        ),
                                        onChanged: (_) {
                                          setState(() {});
                                        },
                                        validator: (String? value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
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
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Posting date is required';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                    const _FieldLabel(label: 'Currency *'),
                                    if (hasLockedCurrency)
                                      TextFormField(
                                        controller: _currencyController,
                                        readOnly: true,
                                        decoration: const InputDecoration(
                                          hintText: 'Currency',
                                          suffixIcon: Icon(
                                            Icons.lock_outline_rounded,
                                          ),
                                        ),
                                        validator: (String? value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Currency is required';
                                          }
                                          return null;
                                        },
                                      )
                                    else if (availableCurrencyOptions
                                        .isNotEmpty)
                                      DropdownButtonFormField<String>(
                                        key: ValueKey<String>(
                                          'currency-${_selectedCurrency ?? ''}-${availableCurrencyOptions.length}',
                                        ),
                                        initialValue: _selectedCurrency,
                                        decoration: const InputDecoration(),
                                        items: availableCurrencyOptions
                                            .map(
                                              (String value) =>
                                                  DropdownMenuItem<String>(
                                                    value: value,
                                                    child: Text(value),
                                                  ),
                                            )
                                            .toList(growable: false),
                                        onChanged: isBusy
                                            ? null
                                            : (String? value) {
                                                setState(() {
                                                  _selectedCurrency = value;
                                                  _currencyController.text =
                                                      (value ?? '').trim();
                                                });
                                              },
                                        validator: (String? value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Currency is required';
                                          }
                                          return null;
                                        },
                                      )
                                    else
                                      TextFormField(
                                        controller: _currencyController,
                                        decoration: const InputDecoration(
                                          hintText: 'Currency',
                                        ),
                                        validator: (String? value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Currency is required';
                                          }
                                          return null;
                                        },
                                      ),
                                    const SizedBox(height: 14),
                                    const _FieldLabel(label: 'Price List *'),
                                    if (_priceListOptions.isNotEmpty)
                                      DropdownButtonFormField<String>(
                                        key: ValueKey<String>(
                                          'price-list-${_selectedPriceList ?? ''}-${_priceListOptions.length}',
                                        ),
                                        initialValue: _selectedPriceList,
                                        decoration: const InputDecoration(),
                                        items: _priceListOptions
                                            .map(
                                              (String value) =>
                                                  DropdownMenuItem<String>(
                                                    value: value,
                                                    child: Text(value),
                                                  ),
                                            )
                                            .toList(growable: false),
                                        onChanged: isBusy
                                            ? null
                                            : (String? value) {
                                                setState(() {
                                                  _selectedPriceList = value;
                                                  _priceListController.text =
                                                      (value ?? '').trim();
                                                  _syncCurrencyWithSelectedPriceList();
                                                });
                                                unawaited(
                                                  _hydrateAllLineRates(
                                                    force: true,
                                                  ),
                                                );
                                              },
                                        validator: (String? value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Price List is required';
                                          }
                                          return null;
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
                                                : _priceListController.text
                                                      .trim();
                                            _syncCurrencyWithSelectedPriceList();
                                          });
                                          unawaited(
                                            _hydrateAllLineRates(force: true),
                                          );
                                        },
                                        validator: (String? value) {
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'Price List is required';
                                          }
                                          return null;
                                        },
                                      ),
                                    const SizedBox(height: 14),
                                    const _FieldLabel(
                                      label: 'Source Warehouse',
                                    ),
                                    if (_warehouseOptions.isNotEmpty)
                                      DropdownButtonFormField<String>(
                                        key: ValueKey<String>(
                                          'source-warehouse-${_selectedSourceWarehouse ?? ''}-${_warehouseOptions.length}',
                                        ),
                                        initialValue: _selectedSourceWarehouse,
                                        decoration: const InputDecoration(),
                                        items: _warehouseOptions
                                            .map(
                                              (String value) =>
                                                  DropdownMenuItem<String>(
                                                    value: value,
                                                    child: Text(
                                                      value,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                            )
                                            .toList(growable: false),
                                        onChanged: isBusy
                                            ? null
                                            : (String? value) {
                                                setState(() {
                                                  _selectedSourceWarehouse =
                                                      value;
                                                  _sourceWarehouseController
                                                      .text = (value ?? '')
                                                      .trim();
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
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SalesInvoiceSectionCard(
                                step: '2',
                                title: 'Item Information',
                                subtitle:
                                    'Add items and adjust quantity or item price.',
                                trailing: OutlinedButton.icon(
                                  onPressed: isBusy ? null : _addItemLine,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Add Item'),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    ..._buildItemLines(isBusy),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SalesInvoiceSectionCard(
                                step: '3',
                                title: 'Total & Payment',
                                subtitle:
                                    'Review the amount, choose payment and confirm status.',
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    _SalesInvoiceSummaryBanner(
                                      totalAmount: displayGrandTotal,
                                      paymentMode: resolvedPaymentMode,
                                      status: resolvedStatus,
                                      palette: palette,
                                    ),
                                    const SizedBox(height: 14),
                                    _SalesInvoicePaymentToggleCard(
                                      value: _isPos,
                                      onChanged: isBusy
                                          ? null
                                          : (bool value) {
                                              setState(() {
                                                _isPos = value;
                                                if (value &&
                                                    _modeOfPaymentController
                                                        .text
                                                        .trim()
                                                        .isEmpty &&
                                                    _modeOfPaymentOptions
                                                        .isNotEmpty) {
                                                  final String first =
                                                      _modeOfPaymentOptions
                                                          .first;
                                                  _selectedModeOfPayment =
                                                      first;
                                                  _modeOfPaymentController
                                                          .text =
                                                      first;
                                                }
                                                if (!value) {
                                                  _selectedModeOfPayment = null;
                                                  _modeOfPaymentController
                                                      .clear();
                                                }
                                              });
                                            },
                                    ),
                                    if (_isPos) ...<Widget>[
                                      const SizedBox(height: 8),
                                      const _FieldLabel(
                                        label: 'Mode of Payment *',
                                      ),
                                      if (_modeOfPaymentOptions.isNotEmpty)
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 10,
                                          children: _modeOfPaymentOptions
                                              .map(
                                                (
                                                  String value,
                                                ) => _SalesInvoicePaymentMethodTile(
                                                  icon:
                                                      _resolvePaymentMethodIcon(
                                                        value,
                                                      ),
                                                  label: value,
                                                  selected:
                                                      _selectedModeOfPayment ==
                                                      value,
                                                  onTap: isBusy
                                                      ? null
                                                      : () {
                                                          setState(() {
                                                            _selectedModeOfPayment =
                                                                value;
                                                            _modeOfPaymentController
                                                                    .text =
                                                                value;
                                                          });
                                                        },
                                                ),
                                              )
                                              .toList(growable: false),
                                        )
                                      else
                                        TextFormField(
                                          controller: _modeOfPaymentController,
                                          decoration: const InputDecoration(
                                            hintText: 'Mode of Payment',
                                          ),
                                          validator: (String? value) {
                                            if (!_isPos) {
                                              return null;
                                            }
                                            if (value == null ||
                                                value.trim().isEmpty) {
                                              return 'Mode of Payment is required';
                                            }
                                            return null;
                                          },
                                        ),
                                      const SizedBox(height: 14),
                                      const _FieldLabel(label: 'Status'),
                                      if (_statusOptions.isNotEmpty)
                                        DropdownButtonFormField<String>(
                                          key: ValueKey<String>(
                                            'status-${_selectedStatus ?? ''}-${_statusOptions.length}',
                                          ),
                                          initialValue: _selectedStatus,
                                          decoration: const InputDecoration(),
                                          items: _statusOptions
                                              .map(
                                                (String value) =>
                                                    DropdownMenuItem<String>(
                                                      value: value,
                                                      child: Text(value),
                                                    ),
                                              )
                                              .toList(growable: false),
                                          onChanged: isBusy
                                              ? null
                                              : (String? value) {
                                                  setState(() {
                                                    _selectedStatus = value;
                                                    _statusController.text =
                                                        (value ?? '').trim();
                                                  });
                                                },
                                        )
                                      else
                                        TextFormField(
                                          controller: _statusController,
                                          decoration: const InputDecoration(
                                            hintText: 'Status (optional)',
                                          ),
                                          onChanged: (_) {
                                            setState(() {});
                                          },
                                        ),
                                    ] else ...<Widget>[
                                      const SizedBox(height: 14),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: theme
                                              .colorScheme
                                              .surfaceContainerHighest
                                              .withValues(alpha: 0.4),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: theme
                                                .colorScheme
                                                .outlineVariant,
                                          ),
                                        ),
                                        child: Text(
                                          'POS payment is off. Turn it on only when the customer pays now.',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      const _FieldLabel(label: 'Status'),
                                      if (_statusOptions.isNotEmpty)
                                        DropdownButtonFormField<String>(
                                          key: ValueKey<String>(
                                            'status-${_selectedStatus ?? ''}-${_statusOptions.length}',
                                          ),
                                          initialValue: _selectedStatus,
                                          decoration: const InputDecoration(),
                                          items: _statusOptions
                                              .map(
                                                (String value) =>
                                                    DropdownMenuItem<String>(
                                                      value: value,
                                                      child: Text(value),
                                                    ),
                                              )
                                              .toList(growable: false),
                                          onChanged: isBusy
                                              ? null
                                              : (String? value) {
                                                  setState(() {
                                                    _selectedStatus = value;
                                                    _statusController.text =
                                                        (value ?? '').trim();
                                                  });
                                                },
                                        )
                                      else
                                        TextFormField(
                                          controller: _statusController,
                                          decoration: const InputDecoration(
                                            hintText: 'Status (optional)',
                                          ),
                                          onChanged: (_) {
                                            setState(() {});
                                          },
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                              if (!canSubmit)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(
                                    widget.isEdit
                                        ? 'You do not have permission to update sales invoices.'
                                        : 'You do not have permission to create sales invoices.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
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
    return double.tryParse(text.trim()) ?? 0;
  }

  String _formatEditableNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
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
    final double savedTotal = _parseAmount(_grandTotalController.text);
    return savedTotal > 0 ? savedTotal : previewTotal;
  }

  String _resolvedGrandTotalText(double previewTotal) {
    return NumberDisplay.amount(_resolvedGrandTotalAmount(previewTotal));
  }

  String _normalizedRequestedStatus() {
    final String status = (_selectedStatus ?? _statusController.text).trim();
    if (status.isEmpty) {
      return 'Draft';
    }
    return status;
  }

  bool _statusRequiresPaidFlow(String status) {
    return status.trim().toLowerCase() == 'paid';
  }

  String? _currencyForSelectedPriceList() {
    final String priceList = (_selectedPriceList ?? _priceListController.text)
        .trim();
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
    final String? lockedCurrency = _currencyForSelectedPriceList();
    if (lockedCurrency != null) {
      return <String>[lockedCurrency];
    }
    final String currentValue = (_selectedCurrency ?? _currencyController.text)
        .trim();
    return _mergeWithCurrent(_currencyOptions, currentValue);
  }

  void _syncCurrencyWithSelectedPriceList() {
    final String? lockedCurrency = _currencyForSelectedPriceList();
    if (lockedCurrency == null) {
      return;
    }
    _selectedCurrency = lockedCurrency;
    _currencyController.text = lockedCurrency;
  }

  String _resolveLineItemLabel(_SalesInvoiceLineDraft line) {
    final String value = (line.selectedItemCode ?? line.itemCodeController.text)
        .trim();
    if (value.isEmpty) {
      return 'Choose Item';
    }

    for (final SalesInvoiceItemOption option in _itemOptions) {
      if (option.value == value) {
        return option.label;
      }
    }

    return value;
  }

  IconData _resolvePaymentMethodIcon(String value) {
    final String normalized = value.trim().toLowerCase();
    if (normalized.contains('cash')) {
      return Icons.payments_rounded;
    }
    if (normalized.contains('bank')) {
      return Icons.account_balance_rounded;
    }
    if (normalized.contains('card')) {
      return Icons.credit_card_rounded;
    }
    if (normalized.contains('wallet') ||
        normalized.contains('pay') ||
        normalized.contains('kpay') ||
        normalized.contains('wave')) {
      return Icons.account_balance_wallet_rounded;
    }
    return Icons.local_atm_rounded;
  }

  List<Widget> _buildItemLines(bool isBusy) {
    final List<Widget> widgets = <Widget>[];
    final ThemeData theme = Theme.of(context);

    for (int index = 0; index < _lines.length; index++) {
      final _SalesInvoiceLineDraft line = _lines[index];
      final double subtotal = _lineSubtotal(line);

      widgets.add(
        Container(
          margin: EdgeInsets.only(bottom: index == _lines.length - 1 ? 0 : 12),
          padding: const EdgeInsets.all(14),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _resolveLineItemLabel(line),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Line ${index + 1}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (subtotal > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer.withValues(
                          alpha: 0.72,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        NumberDisplay.amount(subtotal),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  if (_lines.length > 1)
                    IconButton(
                      onPressed: isBusy ? null : () => _removeItemLine(index),
                      icon: const Icon(Icons.delete_outline_rounded),
                      tooltip: 'Remove line',
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const _FieldLabel(label: 'Item *'),
              if (_itemOptions.isNotEmpty)
                DropdownButtonFormField<String>(
                  key: ValueKey<String>(
                    'line-item-$index-${line.selectedItemCode ?? ''}-${_itemOptions.length}',
                  ),
                  initialValue: line.selectedItemCode,
                  isExpanded: true,
                  decoration: const InputDecoration(),
                  items: _itemOptions
                      .map(
                        (SalesInvoiceItemOption option) =>
                            DropdownMenuItem<String>(
                              value: option.value,
                              child: Text(
                                option.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                      )
                      .toList(growable: false),
                  onChanged: isBusy
                      ? null
                      : (String? value) {
                          setState(() {
                            line.selectedItemCode = value;
                            line.itemCodeController.text = (value ?? '').trim();
                          });
                          unawaited(_hydrateLineRate(line, force: true));
                        },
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
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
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
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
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
                        ),
                      ],
                    ),
                  ),
                ],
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
        byValue[value] = SalesInvoiceItemOption(value: value, label: value);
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).bcnPalette.primary,
          letterSpacing: 0.3,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SalesInvoiceSectionCard extends StatelessWidget {
  const _SalesInvoiceSectionCard({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  final String step;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer.withValues(
                    alpha: 0.86,
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  step,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 12),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _SalesInvoiceSummaryBanner extends StatelessWidget {
  const _SalesInvoiceSummaryBanner({
    required this.totalAmount,
    required this.paymentMode,
    required this.status,
    required this.palette,
  });

  final String totalAmount;
  final String paymentMode;
  final String status;
  final BcnThemePalette palette;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Total Amount',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            totalAmount,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: palette.button,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _SalesInvoiceStatusBadge(status: status),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Text(
                  paymentMode.isEmpty ? 'No payment selected' : paymentMode,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SalesInvoicePaymentToggleCard extends StatelessWidget {
  const _SalesInvoicePaymentToggleCard({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.34,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.point_of_sale_rounded,
              color: theme.colorScheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Collect Payment Now',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Turn on POS payment for cash, card or bank collections.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SalesInvoicePaymentMethodTile extends StatelessWidget {
  const _SalesInvoicePaymentMethodTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BcnThemePalette palette = theme.bcnPalette;
    final Color background = selected
        ? palette.button
        : theme.colorScheme.surface;
    final Color foreground = selected
        ? palette.onButton
        : theme.colorScheme.onSurface;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          width: 104,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? palette.button
                  : theme.colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, color: foreground),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SalesInvoiceStatusBadge extends StatelessWidget {
  const _SalesInvoiceStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _StatusTone tone = _resolveStatusTone(theme, status);
    final Color background = tone.background;
    final Color foreground = tone.foreground;
    final String label = status.trim().isEmpty ? 'Draft' : status.trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: foreground.withValues(alpha: 0.18)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  _StatusTone _resolveStatusTone(ThemeData theme, String status) {
    final String normalized = status.trim().toLowerCase();
    if (normalized.contains('paid') || normalized.contains('submit')) {
      return _StatusTone(
        background: const Color(0xFFDFF6E8),
        foreground: const Color(0xFF136C3E),
      );
    }
    if (normalized.contains('cancel') || normalized.contains('overdue')) {
      return _StatusTone(
        background: const Color(0xFFFBE4E2),
        foreground: const Color(0xFFB03A2E),
      );
    }
    if (normalized.contains('unpaid') || normalized.contains('pending')) {
      return _StatusTone(
        background: const Color(0xFFFFF0D9),
        foreground: const Color(0xFF9A5A00),
      );
    }
    return _StatusTone(
      background: theme.colorScheme.secondaryContainer.withValues(alpha: 0.72),
      foreground: theme.colorScheme.onSecondaryContainer,
    );
  }
}

class _StatusTone {
  const _StatusTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}
