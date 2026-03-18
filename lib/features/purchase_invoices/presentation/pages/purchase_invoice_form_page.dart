import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';

class PurchaseInvoiceFormPage extends ConsumerStatefulWidget {
  const PurchaseInvoiceFormPage({
    super.key,
    this.purchaseInvoiceId,
    this.amendedFromInvoiceId,
  });

  final String? purchaseInvoiceId;
  final String? amendedFromInvoiceId;

  bool get isEdit => purchaseInvoiceId != null;
  bool get isAmend =>
      purchaseInvoiceId == null &&
      (amendedFromInvoiceId?.trim().isNotEmpty ?? false);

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
  List<PurchaseInvoiceItemOption> _itemOptions =
      const <PurchaseInvoiceItemOption>[];
  final List<_PurchaseLineFormData> _lines = <_PurchaseLineFormData>[];

  String? _selectedSupplier;
  String? _selectedCompany;
  String? _selectedCurrency;
  String? _selectedWarehouse;
  String? _errorMessage;
  bool _loading = true;
  bool _submitting = false;
  int? _loadedDocStatus;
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
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';
    String? errorMessage;

    List<String> supplierOptions = const <String>[];
    List<String> companyOptions = const <String>[];
    List<String> currencyOptions = const <String>[];
    List<String> warehouseOptions = const <String>[];
    List<PurchaseInvoiceItemOption> itemOptions =
        const <PurchaseInvoiceItemOption>[];

    final List<Object?> bootstrap = await Future.wait<Object?>(<Future<Object?>>[
      () async {
        try {
          return await Future.wait<Object>(<Future<Object>>[
            controller.fetchSupplierOptions(),
            controller.fetchCompanyOptions(),
            controller.fetchCurrencyOptions(),
            controller.fetchWarehouseOptions(),
            controller.fetchItemOptions(),
          ]);
        } catch (_) {
          return null;
        }
      }(),
      () async {
        if (widget.isEdit || widget.isAmend) {
          try {
            return await controller.getPurchaseInvoiceDetail(
              widget.isEdit
                  ? widget.purchaseInvoiceId!
                  : widget.amendedFromInvoiceId!,
            );
          } catch (error) {
            return error;
          }
        }
        if (!widget.isEdit && !widget.isAmend && username.isNotEmpty) {
          try {
            return await ref
                .read(posProfilesControllerProvider.notifier)
                .getDefaultPosProfileForUser(username);
          } catch (_) {
            return null;
          }
        }
        return null;
      }(),
    ]);

    final List<Object>? optionResults = bootstrap[0] as List<Object>?;
    if (optionResults != null) {
      supplierOptions = optionResults[0] as List<String>;
      companyOptions = optionResults[1] as List<String>;
      currencyOptions = optionResults[2] as List<String>;
      warehouseOptions = optionResults[3] as List<String>;
      itemOptions = optionResults[4] as List<PurchaseInvoiceItemOption>;
    }

    PurchaseInvoiceEntity? invoice;
    String defaultCompany = '';
    String defaultCurrency = '';
    String defaultWarehouse = '';

    final Object? bootstrapResult = bootstrap[1];
    if (bootstrapResult is PurchaseInvoiceEntity) {
      invoice = bootstrapResult;
    } else if (bootstrapResult is PosProfileEntity) {
      defaultCompany = bootstrapResult.company.trim();
      defaultCurrency = bootstrapResult.currency.trim();
      defaultWarehouse = bootstrapResult.warehouse.trim();
    } else if (bootstrapResult != null && (widget.isEdit || widget.isAmend)) {
      errorMessage = bootstrapResult.toString();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _supplierOptions = _mergeStrings(
        supplierOptions,
        invoice?.supplier ?? '',
      );
      _companyOptions = _mergeStrings(
        companyOptions,
        invoice?.company ?? defaultCompany,
      );
      _currencyOptions = _mergeStrings(
        currencyOptions,
        invoice?.currency ?? defaultCurrency,
      );
      _warehouseOptions = _mergeStrings(
        warehouseOptions,
        invoice?.warehouse ?? defaultWarehouse,
      );
      _itemOptions = _mergeItems(itemOptions, invoice?.items);

      if (invoice != null) {
        _supplierController.text = invoice.supplier;
        _companyController.text = invoice.company;
        _postingDateController.text = _formatDate(invoice.postingDate);
        _dueDateController.text = _formatDate(invoice.dueDate);
        _currencyController.text = invoice.currency;
        _warehouseController.text = invoice.warehouse;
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
        _companyController.text = defaultCompany;
        _currencyController.text = defaultCurrency;
        _warehouseController.text = defaultWarehouse;
      }

      if (_lines.isEmpty) {
        _lines.add(_PurchaseLineFormData(id: _nextLineId++));
      }

      _selectedSupplier = _normalize(_supplierController.text);
      _selectedCompany = _normalize(_companyController.text);
      _selectedCurrency = _normalize(_currencyController.text);
      _selectedWarehouse = _normalize(_warehouseController.text);
      _loadedDocStatus = invoice?.docStatus;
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

    final String normalizedWarehouse = _warehouseController.text.trim();
    if (normalizedWarehouse.isEmpty) {
      context.showAppError('Warehouse is required.');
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
            warehouse: normalizedWarehouse,
            lines: lines,
          )
        : await controller.createPurchaseInvoice(
            amendedFrom: widget.amendedFromInvoiceId,
            supplier: _supplierController.text,
            company: _companyController.text,
            postingDate: _postingDateController.text,
            dueDate: _dueDateController.text,
            currency: _currencyController.text,
            warehouse: normalizedWarehouse,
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
      widget.isEdit
          ? 'Purchase invoice saved as draft.'
          : widget.isAmend
          ? 'Amended Purchase Invoice created and saved as draft.'
          : 'Purchase invoice created and saved as draft.',
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final bool baseCanSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.purchaseInvoices,
      isEdit: widget.isEdit,
    );
    final bool canAmend = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.amend,
    );
    final bool canSubmit = widget.isEdit
        ? baseCanSubmit && (_loadedDocStatus ?? 0) == 0
        : widget.isAmend
        ? baseCanSubmit && canAmend
        : baseCanSubmit;
    final bool isBusy = _loading || _submitting;
    final bool isReadOnlyNonDraftEdit =
        widget.isEdit && (_loadedDocStatus ?? 0) != 0;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? 'Edit Purchase Invoice'
              : widget.isAmend
              ? 'Amend Purchase Invoice'
              : 'Create Purchase Invoice',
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
                child: IgnorePointer(
                    ignoring: !canSubmit || isBusy,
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
                          if (!canSubmit)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest
                                      .withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isReadOnlyNonDraftEdit
                                      ? (_loadedDocStatus == 2
                                            ? 'Only draft purchase invoices can be edited. Cancelled invoices must be amended to continue.'
                                            : 'Only draft purchase invoices can be edited. Submitted invoices must be cancelled first.')
                                      : widget.isEdit
                                      ? 'You have read-only permission for Purchase Invoice.'
                                      : widget.isAmend
                                      ? 'You do not have permission to amend purchase invoices.'
                                      : 'You do not have permission to create purchase invoices.',
                                ),
                              ),
                            ),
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
                          Column(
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
                          const SizedBox(height: 14),
                          const _FieldLabel('Warehouse *'),
                          _stringField(
                            keyPrefix: 'warehouse',
                            controller: _warehouseController,
                            value: _selectedWarehouse,
                            options: _warehouseOptions,
                            hintText: 'Select warehouse',
                            validatorText: 'Warehouse is required',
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
                IconButton(
                  onPressed: () => _scanBarcodeForLine(
                    _lines.indexOf(line),
                    line,
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  tooltip: 'Scan barcode',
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

  Future<void> _scanBarcodeForLine(
    int index,
    _PurchaseLineFormData line,
  ) async {
    final String? scannedValue = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || scannedValue == null || scannedValue.trim().isEmpty) {
      return;
    }

    final String normalized = scannedValue.trim();
    final PurchaseInvoiceItemOption? matched = _findItemOptionByBarcode(
      normalized,
    );
    if (matched == null) {
      context.showAppError('No item found for barcode $normalized.');
      return;
    }

    final bool appendBlankLine = index == _lines.length - 1;
    setState(() {
      line.selectedItem = matched.itemCode;
      if ((line.qtyController.text.trim()).isEmpty ||
          (_parseInputNumber(line.qtyController.text) ?? 0) <= 0) {
        line.qtyController.text = '1';
      }
      if (appendBlankLine) {
        _lines.add(_PurchaseLineFormData(id: _nextLineId++));
      }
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
        items[code] = PurchaseInvoiceItemOption(
          value: code,
          label: code,
          itemCode: code,
        );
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

  PurchaseInvoiceItemOption? _findItemOptionByBarcode(String rawBarcode) {
    final String normalized = rawBarcode.trim().toLowerCase();
    if (normalized.isEmpty) {
      return null;
    }
    for (final PurchaseInvoiceItemOption option in _itemOptions) {
      final String barcode = (option.barcode ?? '').trim().toLowerCase();
      final String itemCode = option.itemCode.trim().toLowerCase();
      final String value = option.value.trim().toLowerCase();
      if (barcode == normalized ||
          itemCode == normalized ||
          value == normalized) {
        return option;
      }
    }
    return null;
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
