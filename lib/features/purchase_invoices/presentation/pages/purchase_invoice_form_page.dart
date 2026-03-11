import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';

class PurchaseInvoiceFormPage extends ConsumerStatefulWidget {
  const PurchaseInvoiceFormPage({super.key, this.purchaseInvoiceId});

  final String? purchaseInvoiceId;

  bool get isEdit => purchaseInvoiceId != null;

  @override
  ConsumerState<PurchaseInvoiceFormPage> createState() =>
      _PurchaseInvoiceFormPageState();
}

class _PurchaseInvoiceFormPageState
    extends ConsumerState<PurchaseInvoiceFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _supplierController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _postingDateController = TextEditingController();
  final TextEditingController _dueDateController = TextEditingController();
  final TextEditingController _currencyController = TextEditingController();
  final TextEditingController _warehouseController = TextEditingController();

  List<String> _supplierOptions = const <String>[];
  List<String> _companyOptions = const <String>[];
  List<String> _currencyOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _statusOptions = const <String>['Draft', 'Submitted'];
  List<PurchaseInvoiceItemOption> _itemOptions =
      const <PurchaseInvoiceItemOption>[];
  final List<_PurchaseLineFormData> _lines = <_PurchaseLineFormData>[];

  String? _selectedSupplier;
  String? _selectedCompany;
  String? _selectedCurrency;
  String? _selectedWarehouse;
  String _selectedStatus = 'Draft';
  String? _errorMessage;
  bool _loading = true;
  bool _submitting = false;
  bool _lockedByDocStatus = false;
  int _nextLineId = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _supplierController.dispose();
    _companyController.dispose();
    _postingDateController.dispose();
    _dueDateController.dispose();
    _currencyController.dispose();
    _warehouseController.dispose();
    for (final _PurchaseLineFormData line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _initialize() async {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    String? errorMessage;

    List<String> supplierOptions = const <String>[];
    List<String> companyOptions = const <String>[];
    List<String> currencyOptions = const <String>[];
    List<String> warehouseOptions = const <String>[];
    List<String> statusOptions = const <String>['Draft', 'Submitted'];
    List<PurchaseInvoiceItemOption> itemOptions =
        const <PurchaseInvoiceItemOption>[];

    try {
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        controller.fetchSupplierOptions(),
        controller.fetchCompanyOptions(),
        controller.fetchCurrencyOptions(),
        controller.fetchWarehouseOptions(),
        controller.fetchStatusOptions(),
        controller.fetchItemOptions(),
      ]);
      supplierOptions = results[0] as List<String>;
      companyOptions = results[1] as List<String>;
      currencyOptions = results[2] as List<String>;
      warehouseOptions = results[3] as List<String>;
      statusOptions = results[4] as List<String>;
      itemOptions = results[5] as List<PurchaseInvoiceItemOption>;
    } catch (_) {}

    PurchaseInvoiceEntity? invoice;
    if (widget.isEdit) {
      try {
        invoice = await controller.getPurchaseInvoiceDetail(
          widget.purchaseInvoiceId!,
        );
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _supplierOptions = _mergeStrings(
        supplierOptions,
        invoice?.supplier ?? '',
      );
      _companyOptions = _mergeStrings(companyOptions, invoice?.company ?? '');
      _currencyOptions = _mergeStrings(
        currencyOptions,
        invoice?.currency ?? '',
      );
      _warehouseOptions = _mergeStrings(
        warehouseOptions,
        invoice?.warehouse ?? '',
      );
      _statusOptions = _mergeStrings(
        statusOptions,
        invoice?.status.trim().isEmpty ?? true ? 'Draft' : invoice!.status,
      );
      _itemOptions = _mergeItems(itemOptions, invoice?.items);

      if (invoice != null) {
        _supplierController.text = invoice.supplier;
        _companyController.text = invoice.company;
        _postingDateController.text = _formatDate(invoice.postingDate);
        _dueDateController.text = _formatDate(invoice.dueDate);
        _currencyController.text = invoice.currency;
        _warehouseController.text = invoice.warehouse;
        _selectedStatus = invoice.status.trim().isEmpty
            ? 'Draft'
            : invoice.status.trim();
        for (final PurchaseInvoiceLineEntity line in invoice.items) {
          _lines.add(
            _PurchaseLineFormData(
              id: _nextLineId++,
              itemCode: line.itemCode,
              qty: line.qty,
              rate: line.rate,
            ),
          );
        }
      } else {
        final DateTime now = DateTime.now();
        _postingDateController.text = _formatDate(now);
        _dueDateController.text = _formatDate(now);
      }

      if (_lines.isEmpty) {
        _lines.add(_PurchaseLineFormData(id: _nextLineId++));
      }

      _selectedSupplier = _normalize(_supplierController.text);
      _selectedCompany = _normalize(_companyController.text);
      _selectedCurrency = _normalize(_currencyController.text);
      _selectedWarehouse = _normalize(_warehouseController.text);
      _lockedByDocStatus = invoice != null && !invoice.isDraft;
      _errorMessage = errorMessage;
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final List<PurchaseInvoiceLineInput>? lines = _buildLines();
    if (lines == null) {
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final Failure? failure = widget.isEdit
        ? await controller.updatePurchaseInvoice(
            id: widget.purchaseInvoiceId!,
            supplier: _supplierController.text,
            company: _companyController.text,
            postingDate: _postingDateController.text,
            dueDate: _dueDateController.text,
            currency: _currencyController.text,
            warehouse: _warehouseController.text,
            requestedStatus: _selectedStatus,
            lines: lines,
          )
        : await controller.createPurchaseInvoice(
            supplier: _supplierController.text,
            company: _companyController.text,
            postingDate: _postingDateController.text,
            dueDate: _dueDateController.text,
            currency: _currencyController.text,
            warehouse: _warehouseController.text,
            requestedStatus: _selectedStatus,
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
      widget.isEdit ? 'Purchase Invoice updated.' : 'Purchase Invoice created.',
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.purchaseInvoices,
      isEdit: widget.isEdit,
    );
    final bool canEditDocument = canSubmit && !_lockedByDocStatus;
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? 'Edit Purchase Invoice'
              : 'Create Purchase Invoice',
          busy: isBusy,
          canSubmit: canEditDocument,
          onBack: () => context.pop(),
          onSave: _save,
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: IgnorePointer(
                    ignoring: !canEditDocument || isBusy,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (_errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          if (_lockedByDocStatus)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'Submitted purchase invoices are read-only. Cancel the document in ERPNext before editing it.',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          _summaryCard(),
                          const SizedBox(height: 18),
                          const _FieldLabel('Supplier *'),
                          _stringField(
                            keyPrefix: 'supplier',
                            controller: _supplierController,
                            value: _selectedSupplier,
                            options: _supplierOptions,
                            hintText: 'Select supplier',
                            validatorText: 'Supplier is required',
                            onChanged: (String? value) {
                              setState(() {
                                _selectedSupplier = value;
                                _supplierController.text = (value ?? '').trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel('Company *'),
                          _stringField(
                            keyPrefix: 'company',
                            controller: _companyController,
                            value: _selectedCompany,
                            options: _companyOptions,
                            hintText: 'Select company',
                            validatorText: 'Company is required',
                            onChanged: (String? value) {
                              setState(() {
                                _selectedCompany = value;
                                _companyController.text = (value ?? '').trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: _dateField(
                                  'Posting Date *',
                                  _postingDateController,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _dateField(
                                  'Due Date *',
                                  _dueDateController,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const _FieldLabel('Currency *'),
                                    _stringField(
                                      keyPrefix: 'currency',
                                      controller: _currencyController,
                                      value: _selectedCurrency,
                                      options: _currencyOptions,
                                      hintText: 'Select currency',
                                      validatorText: 'Currency is required',
                                      onChanged: (String? value) {
                                        setState(() {
                                          _selectedCurrency = value;
                                          _currencyController.text =
                                              (value ?? '').trim();
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const _FieldLabel('Status *'),
                                    AppSearchableValueField(
                                      key: ValueKey<String>(
                                        'status-$_selectedStatus-${_statusOptions.length}',
                                      ),
                                      value: _selectedStatus,
                                      hintText: 'Status',
                                      entries: _statusOptions
                                          .map(
                                            (String value) => AppMenuEntry(
                                              value: value,
                                              label: value,
                                            ),
                                          )
                                          .toList(growable: false),
                                      onSelected: (String? value) {
                                        setState(() {
                                          _selectedStatus = value ?? 'Draft';
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel('Warehouse'),
                          _stringField(
                            keyPrefix: 'warehouse',
                            controller: _warehouseController,
                            value: _selectedWarehouse,
                            options: _warehouseOptions,
                            hintText: 'Optional warehouse',
                            validatorText: null,
                            onChanged: (String? value) {
                              setState(() {
                                _selectedWarehouse = value;
                                _warehouseController.text = (value ?? '')
                                    .trim();
                              });
                            },
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  'Items',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _addLine,
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('Add Line'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ..._lines.map(_buildLineCard),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _summaryCard() {
    final double total = _lines.fold<double>(
      0,
      (double sum, _PurchaseLineFormData line) => sum + line.lineTotal,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.primaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Purchase Summary',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            '${_currencyController.text.trim().isEmpty ? '' : '${_currencyController.text.trim()} '}${NumberDisplay.amount(total)}',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text('${_lines.length} item line${_lines.length == 1 ? '' : 's'}'),
        ],
      ),
    );
  }

  Widget _dateField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _FieldLabel(label),
        TextFormField(
          controller: controller,
          readOnly: true,
          decoration: InputDecoration(
            hintText: 'YYYY-MM-DD',
            suffixIcon: IconButton(
              onPressed: () => _pickDate(controller),
              icon: const Icon(Icons.calendar_today_rounded),
            ),
          ),
          validator: (String? value) => value == null || value.trim().isEmpty
              ? '$label is required'
              : null,
          onTap: () => _pickDate(controller),
        ),
      ],
    );
  }

  Widget _stringField({
    required String keyPrefix,
    required TextEditingController controller,
    required String? value,
    required List<String> options,
    required String hintText,
    required String? validatorText,
    required ValueChanged<String?> onChanged,
  }) {
    if (options.isNotEmpty) {
      return AppSearchableMenuField(
        key: ValueKey<String>('$keyPrefix-${value ?? ''}-${options.length}'),
        controller: controller,
        hintText: hintText,
        options: options,
        onSelected: onChanged,
        validator: validatorText == null
            ? null
            : (_) => controller.text.trim().isEmpty ? validatorText : null,
      );
    }
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(hintText: hintText),
      validator: validatorText == null
          ? null
          : (String? value) =>
                value == null || value.trim().isEmpty ? validatorText : null,
    );
  }

  Widget _buildLineCard(_PurchaseLineFormData line) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Line ${line.id}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_lines.length > 1)
                  IconButton(
                    onPressed: () => _removeLine(line.id),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const _FieldLabel('Item *'),
            AppSearchableValueField(
              key: ValueKey<String>(
                'item-${line.id}-${line.selectedItem ?? ''}-${_itemOptions.length}',
              ),
              value: line.selectedItem,
              hintText: 'Select item',
              entries: _itemOptions
                  .map(
                    (PurchaseInvoiceItemOption option) => AppMenuEntry(
                      value: option.value,
                      label: option.label,
                    ),
                  )
                  .toList(growable: false),
              onSelected: (String? value) {
                setState(() {
                  line.selectedItem = value;
                });
              },
              validator: (String? value) =>
                  value == null || value.trim().isEmpty
                  ? 'Item is required'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: line.qtyController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Qty *'),
                    validator: (String? value) {
                      final double? parsed = _parseInputNumber(value);
                      return parsed == null || parsed <= 0
                          ? 'Enter valid qty'
                          : null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: line.rateController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Rate'),
                    validator: (String? value) {
                      final String normalized = (value ?? '').trim();
                      return normalized.isNotEmpty &&
                              _parseInputNumber(normalized) == null
                          ? 'Enter valid rate'
                          : null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Line Total ${NumberDisplay.amount(line.lineTotal)}'),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(controller.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      controller.text = _formatDate(picked);
    });
  }

  void _addLine() {
    setState(() {
      _lines.add(_PurchaseLineFormData(id: _nextLineId++));
    });
  }

  void _removeLine(int id) {
    if (_lines.length == 1) {
      return;
    }
    setState(() {
      final int index = _lines.indexWhere(
        (_PurchaseLineFormData line) => line.id == id,
      );
      if (index >= 0) {
        final _PurchaseLineFormData removed = _lines.removeAt(index);
        removed.dispose();
      }
    });
  }

  List<PurchaseInvoiceLineInput>? _buildLines() {
    final List<PurchaseInvoiceLineInput> result = <PurchaseInvoiceLineInput>[];
    for (final _PurchaseLineFormData line in _lines) {
      final String itemCode = (line.selectedItem ?? '').trim();
      final double? qty = _parseInputNumber(line.qtyController.text);
      final String rateText = line.rateController.text.trim();
      final double? rate = rateText.isEmpty
          ? null
          : _parseInputNumber(rateText);
      if (itemCode.isEmpty || qty == null || qty <= 0) {
        context.showAppError(
          'Each item line needs a valid item and quantity.',
          sticky: false,
        );
        return null;
      }
      if (rateText.isNotEmpty && rate == null) {
        context.showAppError('Each item rate must be valid.', sticky: false);
        return null;
      }
      result.add(
        PurchaseInvoiceLineInput(
          itemCode: itemCode,
          qty: qty,
          rate: rate,
          warehouse: _warehouseController.text.trim(),
        ),
      );
    }
    if (result.isEmpty) {
      context.showAppError('Add at least one item line.', sticky: false);
      return null;
    }
    return result;
  }

  static List<String> _mergeStrings(List<String> source, String current) {
    final String normalized = current.trim();
    if (normalized.isEmpty || source.contains(normalized)) {
      return source;
    }
    return <String>[normalized, ...source];
  }

  static List<PurchaseInvoiceItemOption> _mergeItems(
    List<PurchaseInvoiceItemOption> source,
    List<PurchaseInvoiceLineEntity>? lines,
  ) {
    final Map<String, PurchaseInvoiceItemOption> items =
        <String, PurchaseInvoiceItemOption>{
          for (final PurchaseInvoiceItemOption option in source)
            option.value: option,
        };
    for (final PurchaseInvoiceLineEntity line
        in lines ?? const <PurchaseInvoiceLineEntity>[]) {
      final String code = line.itemCode.trim();
      if (code.isNotEmpty && !items.containsKey(code)) {
        items[code] = PurchaseInvoiceItemOption(value: code, label: code);
      }
    }
    final List<PurchaseInvoiceItemOption> merged = items.values.toList(
      growable: false,
    );
    merged.sort(
      (PurchaseInvoiceItemOption a, PurchaseInvoiceItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return merged;
  }

  static String? _normalize(String value) {
    final String normalized = value.trim();
    return normalized.isEmpty ? null : normalized;
  }

  static String _formatDate(DateTime? value) {
    final DateTime target = (value ?? DateTime.now()).toLocal();
    final String month = target.month.toString().padLeft(2, '0');
    final String day = target.day.toString().padLeft(2, '0');
    return '${target.year}-$month-$day';
  }

  static double? _parseInputNumber(String? value) {
    final String normalized = (value ?? '').trim().replaceAll(',', '');
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }
}

class _PurchaseLineFormData {
  _PurchaseLineFormData({
    required this.id,
    String? itemCode,
    double? qty,
    double? rate,
  }) : selectedItem = (itemCode ?? '').trim().isEmpty ? null : itemCode!.trim(),
       qtyController = TextEditingController(
         text: qty == null ? '1' : NumberDisplay.decimal(qty),
       ),
       rateController = TextEditingController(
         text: rate == null ? '' : NumberDisplay.decimal(rate),
       );

  final int id;
  String? selectedItem;
  final TextEditingController qtyController;
  final TextEditingController rateController;

  double get lineTotal {
    final double qty =
        _PurchaseInvoiceFormPageState._parseInputNumber(qtyController.text) ??
        0;
    final double rate =
        _PurchaseInvoiceFormPageState._parseInputNumber(rateController.text) ??
        0;
    return qty * rate;
  }

  void dispose() {
    qtyController.dispose();
    rateController.dispose();
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppFieldLabel(label: label);
  }
}
