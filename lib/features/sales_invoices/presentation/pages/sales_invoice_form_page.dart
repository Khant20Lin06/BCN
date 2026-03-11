import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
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

  List<SalesInvoiceCustomerOption> _customerOptions =
      const <SalesInvoiceCustomerOption>[];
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
    List<SalesInvoiceCustomerOption> customerOptions =
        const <SalesInvoiceCustomerOption>[];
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
      customerOptions = const <SalesInvoiceCustomerOption>[];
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
    }

    if (!mounted) {
      for (final _SalesInvoiceLineDraft line in loadedLines) {
        line.dispose();
      }
      return;
    }

    itemOptions = _mergeItemOptionsWithLines(itemOptions, loadedLines);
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

      if (_statusController.text.trim().isEmpty && _statusOptions.isNotEmpty) {
        _statusController.text = _statusOptions.first;
      }
      if (widget.isEdit &&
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
      _syncCurrencyWithSelectedPriceList();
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

  Future<void> _save() async {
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

    final String paymentMode = _normalizedModeOfPayment();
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
    final bool isBusy = _loading || _submitting;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.salesInvoices,
      isEdit: widget.isEdit,
    );
    final double previewGrandTotal = _invoicePreviewTotal();
    final String displayGrandTotal = _resolvedGrandTotalText(previewGrandTotal);
    final List<String> availableCurrencyOptions =
        _availableCurrencyOptionsForInvoice();
    final bool hasLockedCurrency = availableCurrencyOptions.length == 1;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit ? 'Edit Sales Invoice' : 'Create Sales Invoice',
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
                                    widget.isEdit
                                        ? 'You have read-only permission for Sales Invoice.'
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
                              if (hasLockedCurrency)
                                TextFormField(
                                  controller: _currencyController,
                                  readOnly: true,
                                  decoration: const InputDecoration(),
                                  validator: (String? value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Currency is required';
                                    }
                                    return null;
                                  },
                                )
                              else if (availableCurrencyOptions.isNotEmpty)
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
                                      },
                              ),
                              if (_isPos) ...<Widget>[
                                const SizedBox(height: 14),
                                const _FieldLabel(label: 'Mode of Payment *'),
                                if (_modeOfPaymentOptions.isNotEmpty)
                                  AppSearchableMenuField(
                                    controller: _modeOfPaymentController,
                                    hintText: 'Search mode of payment',
                                    options: _modeOfPaymentOptions,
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
                                    onSelected: (String? value) {
                                      setState(() {
                                        final String normalized =
                                            (value ?? '').trim();
                                        _selectedModeOfPayment =
                                            normalized.isEmpty
                                            ? null
                                            : normalized;
                                        _modeOfPaymentController.text =
                                            normalized;
                                      });
                                    },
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
                              ],
                              const SizedBox(height: 14),
                              const _FieldLabel(label: 'Status'),
                              if (_statusOptions.isNotEmpty)
                                AppSearchableMenuField(
                                  controller: _statusController,
                                  hintText: 'Search status',
                                  options: _statusOptions,
                                  onSelected: (String? value) {
                                    setState(() {
                                      final String normalized =
                                          (value ?? '').trim();
                                      _selectedStatus = normalized.isEmpty
                                          ? null
                                          : normalized;
                                      _statusController.text = normalized;
                                    });
                                  },
                                )
                              else
                                TextFormField(
                                  controller: _statusController,
                                  decoration: const InputDecoration(
                                    hintText: 'Status',
                                  ),
                                  onChanged: (_) {
                                    setState(() {});
                                  },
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
    final double savedTotal = _parseAmount(_grandTotalController.text);
    return savedTotal > 0 ? savedTotal : previewTotal;
  }

  String _resolvedGrandTotalText(double previewTotal) {
    return NumberDisplay.amount(_resolvedGrandTotalAmount(previewTotal));
  }

  String _normalizedRequestedStatus() {
    final String status = _statusController.text.trim().isNotEmpty
        ? _statusController.text.trim()
        : (_selectedStatus ?? '').trim();
    if (status.isEmpty) {
      return 'Draft';
    }
    return status;
  }

  String _normalizedModeOfPayment() {
    final String paymentMode = _modeOfPaymentController.text.trim().isNotEmpty
        ? _modeOfPaymentController.text.trim()
        : (_selectedModeOfPayment ?? '').trim();
    return paymentMode;
  }

  bool _statusRequiresPaidFlow(String status) {
    return status.trim().toLowerCase() == 'paid';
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
    final String? lockedCurrency = _currencyForSelectedPriceList();
    if (lockedCurrency != null) {
      return <String>[lockedCurrency];
    }
    final String currentValue = _currencyController.text.trim().isNotEmpty
        ? _currencyController.text.trim()
        : (_selectedCurrency ?? '').trim();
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
                  value: line.selectedItemCode,
                  hintText: 'Search item',
                  entries: itemEntries,
                  enabled: !isBusy,
                  onSelected: (String? value) {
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
    return AppFieldLabel(label: label);
  }
}
