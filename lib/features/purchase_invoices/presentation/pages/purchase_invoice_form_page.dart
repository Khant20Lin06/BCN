import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_batch_option.dart';
import '../../../items/domain/entities/item_transaction_meta.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../../items/domain/utils/item_uom_support.dart';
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
    this.returnAgainstInvoiceId,
  });

  final String? purchaseInvoiceId;
  final String? amendedFromInvoiceId;
  final String? returnAgainstInvoiceId;

  bool get isEdit => purchaseInvoiceId != null;
  bool get isAmend =>
      purchaseInvoiceId == null &&
      (amendedFromInvoiceId?.trim().isNotEmpty ?? false);
  bool get isReturn =>
      purchaseInvoiceId == null &&
      (returnAgainstInvoiceId?.trim().isNotEmpty ?? false);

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
  final TextEditingController _modeOfPaymentController =
      TextEditingController();
  final TextEditingController _cashBankAccountController =
      TextEditingController();

  List<PurchaseInvoiceSupplierOption> _supplierOptions =
      const <PurchaseInvoiceSupplierOption>[];
  List<String> _companyOptions = const <String>[];
  List<String> _currencyOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _modeOfPaymentOptions = const <String>[];
  List<String> _cashBankAccountOptions = const <String>[];
  List<PurchaseInvoiceItemOption> _itemOptions =
      const <PurchaseInvoiceItemOption>[];
  final List<_PurchaseLineFormData> _lines = <_PurchaseLineFormData>[];

  String? _selectedSupplier;
  String? _selectedCompany;
  String? _selectedCurrency;
  String? _selectedWarehouse;
  String? _selectedModeOfPayment;
  String? _selectedCashBankAccount;
  String? _returnAgainstValue;
  String? _errorMessage;
  bool _loading = true;
  bool _submitting = false;
  bool _isPaid = false;
  bool _returnSourceEligible = true;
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
    _modeOfPaymentController.dispose();
    _cashBankAccountController.dispose();
    for (final _PurchaseLineFormData line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _initialize() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';
    String? errorMessage;

    List<PurchaseInvoiceSupplierOption> supplierOptions =
        const <PurchaseInvoiceSupplierOption>[];
    List<String> companyOptions = const <String>[];
    List<String> currencyOptions = const <String>[];
    List<String> warehouseOptions = const <String>[];
    List<String> modeOfPaymentOptions = const <String>[];
    List<String> cashBankAccountOptions = const <String>[];
    List<PurchaseInvoiceItemOption> initialItemOptions =
        const <PurchaseInvoiceItemOption>[];

    final List<Object?> bootstrap = await Future.wait<Object?>(<Future<Object?>>[
      () async {
        try {
          return await Future.wait<Object>(<Future<Object>>[
            controller.fetchInitialSupplierOptions(),
            controller.fetchCompanyOptions(),
            controller.fetchCurrencyOptions(),
            controller.fetchWarehouseOptions(),
            controller.fetchModeOfPaymentOptions(),
            controller.fetchCashBankAccountOptions(),
          ]);
        } catch (_) {
          return null;
        }
      }(),
      () async {
        try {
          return await _loadInitialItemOptions(controller);
        } catch (error) {
          return _PurchaseInvoiceItemOptionsLoadResult(
            const <PurchaseInvoiceItemOption>[],
            _describeItemOptionsError(error),
          );
        }
      }(),
      () async {
        if (widget.isEdit || widget.isAmend || widget.isReturn) {
          try {
            return await controller.getPurchaseInvoiceDetail(
              widget.isEdit
                  ? widget.purchaseInvoiceId!
                  : widget.isAmend
                  ? widget.amendedFromInvoiceId!
                  : widget.returnAgainstInvoiceId!,
            );
          } catch (error) {
            return error;
          }
        }
        if (!widget.isEdit &&
            !widget.isAmend &&
            !widget.isReturn &&
            username.isNotEmpty) {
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
      supplierOptions = optionResults[0] as List<PurchaseInvoiceSupplierOption>;
      companyOptions = optionResults[1] as List<String>;
      currencyOptions = optionResults[2] as List<String>;
      warehouseOptions = optionResults[3] as List<String>;
      modeOfPaymentOptions = optionResults[4] as List<String>;
      cashBankAccountOptions = optionResults[5] as List<String>;
    }
    final Object? itemOptionsBootstrap = bootstrap[1];
    if (itemOptionsBootstrap is _PurchaseInvoiceItemOptionsLoadResult) {
      initialItemOptions = itemOptionsBootstrap.options;
    } else {
      initialItemOptions = const <PurchaseInvoiceItemOption>[];
    }

    PurchaseInvoiceEntity? invoice;
    String defaultCompany = '';
    String defaultCurrency = '';
    String defaultWarehouse = '';

    final Object? bootstrapResult = bootstrap[2];
    if (bootstrapResult is PurchaseInvoiceEntity) {
      invoice = bootstrapResult;
    } else if (bootstrapResult is PosProfileEntity) {
      defaultCompany = bootstrapResult.company.trim();
      defaultCurrency = bootstrapResult.currency.trim();
      defaultWarehouse = bootstrapResult.warehouse.trim();
    } else if (bootstrapResult != null &&
        (widget.isEdit || widget.isAmend || widget.isReturn)) {
      errorMessage = bootstrapResult.toString();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _supplierOptions = _mergeSupplierOptionsWithCurrent(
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
      _modeOfPaymentOptions = _mergeStrings(
        modeOfPaymentOptions,
        invoice?.paymentMode ?? '',
      );
      _cashBankAccountOptions = _mergeStrings(
        cashBankAccountOptions,
        invoice?.cashBankAccount ?? '',
      );
      _itemOptions = _mergeItems(initialItemOptions, invoice?.items);

      _returnSourceEligible = true;
      _returnAgainstValue = widget.returnAgainstInvoiceId?.trim();

      if (invoice != null) {
        _supplierController.text = invoice.supplier;
        _companyController.text = invoice.company;
        _postingDateController.text = _formatDate(invoice.postingDate);
        _dueDateController.text = _formatDate(invoice.dueDate);
        _currencyController.text = invoice.currency;
        _warehouseController.text = invoice.warehouse;
        _modeOfPaymentController.text = invoice.paymentMode;
        _cashBankAccountController.text = invoice.cashBankAccount;
        _isPaid = invoice.isPaid;
        if (widget.isReturn) {
          _returnAgainstValue = invoice.id;
          if (!invoice.canCreateReturn) {
            _returnSourceEligible = false;
            errorMessage ??=
                AppLocalizations.of(context)!.purchaseInvoiceReturnNotAllowedMessage;
          }
        }

        final Iterable<PurchaseInvoiceLineEntity> sourceLines =
            widget.isReturn
            ? invoice.items.where((PurchaseInvoiceLineEntity line) => line.qty != 0)
            : invoice.items;
        for (final PurchaseInvoiceLineEntity line in sourceLines) {
          _lines.add(
            _PurchaseLineFormData(
              id: _nextLineId++,
              itemCode: line.itemCode,
              itemLabel: line.itemCode,
              qty: widget.isReturn ? -line.qty.abs() : line.qty,
              rate: line.rate,
              batchNo: line.batchNo,
              serialNo: line.serialNo,
              expiryDate: line.expiryDate == null
                  ? ''
                  : _formatDate(line.expiryDate),
              uom: line.uom,
              conversionFactor: line.conversionFactor,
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
        _modeOfPaymentController.clear();
        _cashBankAccountController.clear();
        _isPaid = false;
      }

      if (_lines.isEmpty) {
        _lines.add(
          _PurchaseLineFormData(
            id: _nextLineId++,
            qty: widget.isReturn ? -1 : null,
          ),
        );
      }

      _selectedSupplier = _normalize(_supplierController.text);
      _selectedCompany = _normalize(_companyController.text);
      _selectedCurrency = _normalize(_currencyController.text);
      _selectedWarehouse = _normalize(_warehouseController.text);
      _selectedModeOfPayment = _normalize(_modeOfPaymentController.text);
      _selectedCashBankAccount = _normalize(_cashBankAccountController.text);
      _loadedDocStatus = invoice?.docStatus;
      _errorMessage = errorMessage;
      _loading = false;
    });

    await _hydrateAllLineUoms();
    await _refreshAllLineBatchOptions();
  }

  Future<_PurchaseInvoiceItemOptionsLoadResult> _loadInitialItemOptions(
    PurchaseInvoicesController controller,
  ) async {
    try {
      final List<PurchaseInvoiceItemOption> initial =
          await controller.fetchInitialItemOptions();
      if (initial.isNotEmpty) {
        return _PurchaseInvoiceItemOptionsLoadResult(initial, null);
      }
    } catch (error) {
      return _PurchaseInvoiceItemOptionsLoadResult(
        const <PurchaseInvoiceItemOption>[],
        _describeItemOptionsError(error),
      );
    }

    try {
      final List<PurchaseInvoiceItemOption> fallback = await controller
          .fetchItemOptions(query: '');
      if (fallback.isNotEmpty) {
        return _PurchaseInvoiceItemOptionsLoadResult(fallback, null);
      }
    } catch (error) {
      return _PurchaseInvoiceItemOptionsLoadResult(
        const <PurchaseInvoiceItemOption>[],
        _describeItemOptionsError(error),
      );
    }

    return const _PurchaseInvoiceItemOptionsLoadResult(
      <PurchaseInvoiceItemOption>[],
      null,
    );
  }

  void _applyBatchSelection(
    _PurchaseLineFormData line,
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

  Future<void> _refreshLineBatchOptions(_PurchaseLineFormData line) async {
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
    final String warehouse = _warehouseController.text.trim();
    final String postingDate = AppDateFormat.toServerDateString(
      _postingDateController.text.trim(),
    );
    final double qty = (_parseInputNumber(line.qtyController.text) ?? 0).abs();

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

    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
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

  String _describeItemOptionsError(Object error) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (error is Failure) {
      return error.message;
    }
    final String raw = error.toString().trim();
    if (raw.isEmpty) {
      return l10n.purchaseInvoiceFailedToLoadItemsMessage;
    }
    return raw.startsWith('Exception: ')
        ? raw.substring('Exception: '.length).trim()
        : raw;
  }

  Future<List<AppMenuEntry>> _searchPurchaseItemEntries(String query) async {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    try {
      final List<PurchaseInvoiceItemOption> options = query.trim().isEmpty
          ? await controller.fetchInitialItemOptions()
          : await controller.fetchItemOptions(query: query);
      if (!mounted) {
        return const <AppMenuEntry>[];
      }
      setState(() {
        _itemOptions = _mergeItems(options, _currentLineEntities());
      });
      return options
          .map(
            (PurchaseInvoiceItemOption option) =>
                AppMenuEntry(value: option.value, label: option.label),
          )
          .toList(growable: false);
    } catch (_) {
      return const <AppMenuEntry>[];
    }
  }

  Future<List<AppMenuEntry>> _searchPurchaseSupplierEntries(String query) async {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    try {
      final List<PurchaseInvoiceSupplierOption> options = query.trim().isEmpty
          ? await controller.fetchInitialSupplierOptions()
          : await controller.searchSupplierOptions(query: query);
      if (!mounted) {
        return const <AppMenuEntry>[];
      }
      final String currentSupplier =
          (_selectedSupplier ?? _supplierController.text).trim();
      setState(() {
        _supplierOptions = _mergeSupplierOptionsWithCurrent(
          options,
          currentSupplier,
        );
      });
      return options
          .map(
            (PurchaseInvoiceSupplierOption option) =>
                AppMenuEntry(value: option.value, label: option.label),
          )
          .toList(growable: false);
    } catch (_) {
      return const <AppMenuEntry>[];
    }
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (widget.isReturn && !_returnSourceEligible) {
      context.showAppError(l10n.returnNotAllowedForPurchaseInvoiceMessage);
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final List<PurchaseInvoiceLineInput>? lines = _buildLines();
    if (lines == null) {
      return;
    }

    final String normalizedWarehouse = _warehouseController.text.trim();
    if (normalizedWarehouse.isEmpty) {
      context.showAppError(l10n.fieldRequiredMessage(l10n.warehouseLabel));
      return;
    }

    final double paymentAmount = _invoicePreviewTotal();
    final String normalizedReturnAgainst = (_returnAgainstValue ?? '').trim();
    final String normalizedPaymentMode = _normalizedModeOfPayment();
    final String normalizedCashBankAccount = _normalizedCashBankAccount();
    if (widget.isReturn && normalizedReturnAgainst.isEmpty) {
      context.showAppError(l10n.purchaseInvoiceReturnAgainstRequiredMessage);
      return;
    }
    if (_isPaid && normalizedPaymentMode.isEmpty) {
      context.showAppError(
        l10n.purchaseInvoiceModeOfPaymentRequiredWhenPaidMessage,
      );
      return;
    }
    if (_isPaid && normalizedCashBankAccount.isEmpty) {
      context.showAppError(
        l10n.purchaseInvoiceCashBankAccountRequiredWhenPaidMessage,
      );
      return;
    }
    if (_isPaid &&
        ((!widget.isReturn && paymentAmount <= 0) ||
            (widget.isReturn && paymentAmount == 0))) {
      context.showAppError(
        widget.isReturn
            ? l10n.purchaseInvoicePaymentAmountCannotBeZeroWhenPaidMessage
            : l10n.purchaseInvoicePaymentAmountMustBePositiveWhenPaidMessage,
      );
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
            postingDate: AppDateFormat.toServerDateString(
              _postingDateController.text.trim(),
            ),
            dueDate: AppDateFormat.toServerDateString(
              _dueDateController.text.trim(),
            ),
            currency: _currencyController.text,
            isPaid: _isPaid,
            isReturn: widget.isReturn,
            paymentMode: normalizedPaymentMode,
            cashBankAccount: normalizedCashBankAccount,
            paymentAmount: _isPaid ? paymentAmount : null,
            warehouse: normalizedWarehouse,
            returnAgainst: normalizedReturnAgainst,
            lines: lines,
          )
        : await controller.createPurchaseInvoice(
            amendedFrom: widget.amendedFromInvoiceId,
            supplier: _supplierController.text,
            company: _companyController.text,
            postingDate: AppDateFormat.toServerDateString(
              _postingDateController.text.trim(),
            ),
            dueDate: AppDateFormat.toServerDateString(
              _dueDateController.text.trim(),
            ),
            currency: _currencyController.text,
            isPaid: _isPaid,
            isReturn: widget.isReturn || normalizedReturnAgainst.isNotEmpty,
            paymentMode: normalizedPaymentMode,
            cashBankAccount: normalizedCashBankAccount,
            paymentAmount: _isPaid ? paymentAmount : null,
            warehouse: normalizedWarehouse,
            returnAgainst: normalizedReturnAgainst,
            lines: lines,
          );

    if (!mounted) {
      return;
    }

    setState(() {
      _submitting = false;
    });

    if (failure != null) {
      context.showAppFailure(l10n.localizedPurchaseInvoiceFailure(failure));
      return;
    }

    context.showAppSuccess(
      widget.isEdit
          ? l10n.purchaseInvoiceSavedDraftMessage
          : widget.isReturn
          ? l10n.purchaseInvoiceReturnDraftMessage
          : widget.isAmend
          ? l10n.purchaseInvoiceAmendedDraftMessage
          : l10n.purchaseInvoiceCreatedDraftMessage,
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
        : baseCanSubmit && (!widget.isReturn || _returnSourceEligible);
    final bool isBusy = _loading || _submitting;
    final bool isReadOnlyNonDraftEdit =
        widget.isEdit && (_loadedDocStatus ?? 0) != 0;
    final double previewTotal = _invoicePreviewTotal();
    final String displayGrandTotal = NumberDisplay.amount(previewTotal);
    final String displayPaymentAmount = NumberDisplay.amount(previewTotal);

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.purchaseInvoiceLabel)
              : widget.isReturn
              ? '${l10n.returnLabel} ${l10n.purchaseInvoiceLabel}'
              : widget.isAmend
              ? '${l10n.amendLabel} ${l10n.purchaseInvoiceLabel}'
              : l10n.createTitle(l10n.purchaseInvoiceLabel),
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
                                            ? l10n.purchaseInvoiceOnlyDraftEditCancelledMessage
                                            : l10n.purchaseInvoiceOnlyDraftEditSubmittedMessage)
                                      : widget.isReturn &&
                                            !_returnSourceEligible
                                      ? l10n.purchaseInvoiceReturnNotAllowedMessage
                                      : widget.isEdit
                                      ? l10n.purchaseInvoiceReadOnlyPermissionMessage
                                      : widget.isAmend
                                      ? l10n.purchaseInvoiceNoAmendPermissionMessage
                                      : widget.isReturn
                                      ? l10n.purchaseInvoiceNoReturnPermissionMessage
                                      : l10n.purchaseInvoiceNoCreatePermissionMessage,
                                ),
                              ),
                            ),
                          if ((_returnAgainstValue ?? '').trim().isNotEmpty) ...<Widget>[
                            AppSectionTitle(title: l10n.returnDetailsLabel),
                            _FormReadOnlyField(
                              label: l10n.returnAgainstLabel,
                              value: _returnAgainstValue!,
                            ),
                            const SizedBox(height: 14),
                          ],
                          _FieldLabel('${l10n.supplierLabel} *'),
                          AppSearchableValueField(
                            value: _selectedSupplier,
                            hintText: l10n.searchSupplierHint,
                            entries: _supplierOptions
                                .map(
                                  (PurchaseInvoiceSupplierOption option) =>
                                      AppMenuEntry(
                                        value: option.value,
                                        label: option.label,
                                      ),
                                )
                                .toList(growable: false),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.supplierLabel,
                                );
                              }
                              return null;
                            },
                            onSelected: (String? value) {
                              setState(() {
                                final String normalized =
                                    (value ?? '').trim();
                                _selectedSupplier = normalized.isEmpty
                                    ? null
                                    : normalized;
                                _supplierController.text = normalized;
                              });
                            },
                            search: _searchPurchaseSupplierEntries,
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel('${l10n.companyLabel} *'),
                          _stringField(
                            keyPrefix: 'company',
                            controller: _companyController,
                            value: _selectedCompany,
                            options: _companyOptions,
                            hintText: l10n.selectCompanyHint,
                            validatorText: l10n.fieldRequiredMessage(
                              l10n.companyLabel,
                            ),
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
                                  '${l10n.postingDateLabel} *',
                                  _postingDateController,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _dateField(
                                  '${l10n.dueDateLabel} *',
                                  _dueDateController,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              _FieldLabel('${l10n.currencyLabel} *'),
                              _stringField(
                                keyPrefix: 'currency',
                                controller: _currencyController,
                                value: _selectedCurrency,
                                options: _currencyOptions,
                                hintText: l10n.selectCurrencyHint,
                                validatorText: l10n.fieldRequiredMessage(
                                  l10n.currencyLabel,
                                ),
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
                          _FieldLabel('${l10n.warehouseLabel} *'),
                          _stringField(
                            keyPrefix: 'warehouse',
                            controller: _warehouseController,
                            value: _selectedWarehouse,
                            options: _warehouseOptions,
                            hintText: l10n.selectWarehouseHint,
                            validatorText: l10n.fieldRequiredMessage(
                              l10n.warehouseLabel,
                            ),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedWarehouse = value;
                                _warehouseController.text = (value ?? '')
                                    .trim();
                              });
                              unawaited(_refreshAllLineBatchOptions());
                            },
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  l10n.itemsLabel,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _addLine,
                                icon: const Icon(Icons.add_rounded),
                                label: Text(l10n.addLineLabel),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ..._lines.map(_buildLineCard),
                          const SizedBox(height: 20),
                          AppSectionTitle(title: l10n.paymentSummaryLabel),
                          _FieldLabel(l10n.grandTotalLabel),
                          AppHoverClearTextFormField(
                            key: ValueKey<String>(
                              'purchase-grand-total-$displayGrandTotal',
                            ),
                            initialValue: displayGrandTotal,
                            readOnly: true,
                            decoration: const InputDecoration(),
                          ),
                          const SizedBox(height: 14),
                          _InlineCheckboxField(
                            label: l10n.isPaidLabel,
                            value: _isPaid,
                            onChanged: isBusy || !canSubmit
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _isPaid = value;
                                      if (value &&
                                          _modeOfPaymentController.text
                                              .trim()
                                              .isEmpty &&
                                          _modeOfPaymentOptions.isNotEmpty) {
                                        final String first =
                                            _modeOfPaymentOptions.first;
                                        _selectedModeOfPayment = first;
                                        _modeOfPaymentController.text = first;
                                      }
                                      if (value &&
                                          _cashBankAccountController.text
                                              .trim()
                                              .isEmpty) {
                                        _selectDefaultCashBankAccount(
                                          paymentMode:
                                              _modeOfPaymentController.text,
                                        );
                                      }
                                      if (!value) {
                                        _selectedModeOfPayment = null;
                                        _modeOfPaymentController.clear();
                                        _selectedCashBankAccount = null;
                                        _cashBankAccountController.clear();
                                      }
                                    });
                                  },
                          ),
                          if (_isPaid) ...<Widget>[
                            const SizedBox(height: 14),
                            _FieldLabel('${l10n.modeOfPaymentLabel} *'),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (BuildContext context) {
                                final List<String> paymentModeChoices =
                                    _paymentModeChoices();
                                final String selectedValue =
                                    _normalizedModeOfPayment();
                                if (paymentModeChoices.isEmpty) {
                                  return Text(
                                    l10n.noPaymentModesAvailableMessage,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Theme.of(context)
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
                                              icon: _iconForPaymentMode(option),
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
                                                  if (_cashBankAccountController
                                                      .text
                                                      .trim()
                                                      .isEmpty) {
                                                    _selectDefaultCashBankAccount(
                                                      paymentMode: option,
                                                    );
                                                  }
                                                });
                                              },
                                            ),
                                          );
                                        })
                                        .toList(growable: false),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            _FieldLabel('${l10n.cashBankAccountLabel} *'),
                            _stringField(
                              keyPrefix: 'cash-bank-account',
                              controller: _cashBankAccountController,
                              value: _selectedCashBankAccount,
                              options: _cashBankAccountOptions,
                              hintText: l10n.searchCashBankAccountHint,
                              validatorText: _isPaid
                                  ? l10n.fieldRequiredMessage(
                                      l10n.cashBankAccountLabel,
                                    )
                                  : null,
                              onChanged: (String? value) {
                                setState(() {
                                  _selectedCashBankAccount = value;
                                  _cashBankAccountController.text =
                                      (value ?? '').trim();
                                });
                              },
                            ),
                            const SizedBox(height: 14),
                            _FieldLabel(l10n.paymentAmountLabel),
                            AppHoverClearTextFormField(
                              key: ValueKey<String>(
                                'purchase-payment-amount-$displayPaymentAmount',
                              ),
                              readOnly: true,
                              initialValue: displayPaymentAmount,
                              decoration: const InputDecoration(),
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

  Widget _dateField(String label, TextEditingController controller) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _FieldLabel(label),
        AppHoverClearTextFormField(
          controller: controller,
          readOnly: true,
          decoration: InputDecoration(
            hintText: AppDateFormat.currentFrappeDateFormat,
            suffixIcon: IconButton(
              onPressed: () => _pickDate(controller),
              icon: const Icon(Icons.calendar_today_rounded),
            ),
          ),
          validator: (String? value) => value == null || value.trim().isEmpty
              ? l10n.fieldRequiredMessage(label.replaceAll(' *', ''))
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
    return AppHoverClearTextFormField(
      controller: controller,
      decoration: InputDecoration(hintText: hintText),
      validator: validatorText == null
          ? null
          : (String? value) =>
                value == null || value.trim().isEmpty ? validatorText : null,
    );
  }

  Widget _buildLineCard(_PurchaseLineFormData line) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<String> batchChoices = line.batchOptions
        .map((ItemBatchOption option) => option.batchNo.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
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
                    '${l10n.lineLabel} ${line.id}',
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
                  tooltip: l10n.scanBarcodeTooltip,
                ),
                if (_lines.length > 1)
                  IconButton(
                    onPressed: () => _removeLine(line.id),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            _FieldLabel('${l10n.itemLabel} *'),
            AppSearchableValueField(
              key: ValueKey<String>(
                'item-${line.id}-${line.selectedItem ?? ''}',
              ),
              value: line.selectedItem,
              displayText: _displayItemLabel(line),
              hintText: l10n.selectItemLabel,
              enabled: !(_submitting || _loading),
              entries: _itemOptions
                  .map(
                    (PurchaseInvoiceItemOption option) => AppMenuEntry(
                      value: option.value,
                      label: option.label,
                    ),
                  )
                  .toList(growable: false),
              search: _searchPurchaseItemEntries,
              onSelected: (String? value) {
                final String normalized = (value ?? '').trim();
                if (normalized.isEmpty) {
                  setState(() {
                    line.selectedItem = null;
                    line.selectedItemLabel = null;
                    line.uomRows = const <ItemUomRow>[];
                    line.selectedUom = null;
                    line.conversionFactor = 1;
                    line.hasBatchNo = false;
                    line.hasSerialNo = false;
                    line.hasExpiryDate = false;
                    _clearLineTracking(line);
                  });
                  return;
                }
                unawaited(
                  _applyItemSelection(
                    line,
                    normalized,
                    preferredLabel: _itemOptions
                        .firstWhere(
                          (PurchaseInvoiceItemOption option) =>
                              option.value == normalized,
                          orElse: () => PurchaseInvoiceItemOption(
                            value: normalized,
                            label: normalized,
                            itemCode: normalized,
                          ),
                        )
                        .label,
                  ),
                );
              },
              validator: (String? value) =>
                  value == null || value.trim().isEmpty
                  ? l10n.fieldRequiredMessage(l10n.itemLabel)
                  : null,
            ),
            const SizedBox(height: 12),
            _FieldLabel('${l10n.uomLabel} *'),
            if (line.uomRows.isNotEmpty)
              AppSearchableValueField(
                key: ValueKey<String>(
                  'purchase-uom-${line.id}-${line.selectedUom ?? ''}-${line.uomRows.length}',
                ),
                value: line.selectedUom,
                hintText: l10n.selectUomLabel,
                entries: line.uomRows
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
                    line.selectedUom = normalized;
                    line.conversionFactor = resolveItemConversionFactor(
                      line.uomRows,
                      normalized,
                      fallback: line.conversionFactor,
                    );
                  });
                  unawaited(_hydrateLineRate(line, force: true));
                },
                validator: (String? value) =>
                    value == null || value.trim().isEmpty
                    ? l10n.fieldRequiredMessage(l10n.uomLabel)
                    : null,
              )
            else
              AppHoverClearTextFormField(
                initialValue: line.selectedUom ?? '',
                readOnly: true,
                decoration: InputDecoration(hintText: l10n.selectItemFirstHint),
              ),
            if (line.hasBatchNo || line.hasSerialNo || line.hasExpiryDate) ...<
              Widget
            >[
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final List<Widget> trackingFields = <Widget>[
                    if (line.hasBatchNo)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _FieldLabel(
                            widget.isReturn
                                ? l10n.batchNoLabel
                                : '${l10n.batchNoLabel} *',
                          ),
                          if (widget.isReturn)
                            AppHoverClearTextFormField(
                              controller: line.batchNoController,
                              readOnly: true,
                              decoration: InputDecoration(
                                hintText:
                                    l10n.originalPurchaseInvoiceAutofillHint,
                              ),
                            )
                          else if (line.batchOptionsLoading)
                            AppLoadingValueField(
                              label: l10n.loadingValidBatchesLabel,
                            )
                          else if (batchChoices.length > 1)
                            AppSearchableMenuField(
                              controller: line.batchNoController,
                              hintText: l10n.chooseBatchNumberHint,
                              options: batchChoices,
                              onSelected: (String? value) {
                                final String normalized =
                                    (value ?? '').trim();
                                if (normalized.isEmpty) {
                                  return;
                                }
                                final ItemBatchOption? selected =
                                    line.batchOptions
                                        .cast<ItemBatchOption?>()
                                        .firstWhere(
                                          (ItemBatchOption? option) =>
                                              option?.batchNo == normalized,
                                          orElse: () => null,
                                        );
                                if (selected == null) {
                                  return;
                                }
                                setState(() {
                                  _applyBatchSelection(line, selected);
                                });
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: line.batchNoController,
                              readOnly: batchChoices.length == 1,
                              decoration: InputDecoration(
                                hintText: batchChoices.length == 1
                                    ? l10n.autoFilledFromAvailableBatchHint
                                    : l10n.enterBatchNumberHint,
                              ),
                            ),
                        ],
                      ),
                    if (line.hasSerialNo)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _FieldLabel(l10n.serialNoLabel),
                          AppHoverClearTextFormField(
                            controller: line.serialNoController,
                            decoration: InputDecoration(
                              hintText: l10n.enterSerialNumberHint,
                            ),
                            minLines: 1,
                            maxLines: 3,
                          ),
                        ],
                      ),
                    if (line.hasExpiryDate)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _FieldLabel(l10n.expiryDateLabel),
                          AppHoverClearTextFormField(
                            controller: line.expiryDateController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: AppDateFormat.currentFrappeDateFormat,
                              suffixIcon: Icon(Icons.calendar_today_outlined),
                            ),
                            onTap: () => _pickDate(line.expiryDateController),
                          ),
                        ],
                      ),
                  ];

                  if (trackingFields.length == 1 ||
                      constraints.maxWidth < 560) {
                    final List<Widget> stackedFields = trackingFields
                        .expand<Widget>((Widget field) sync* {
                          yield field;
                          yield const SizedBox(height: 12);
                        })
                        .toList();
                    if (stackedFields.isNotEmpty) {
                      stackedFields.removeLast();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: stackedFields,
                    );
                  }

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: trackingFields
                        .map(
                          (Widget field) => SizedBox(
                            width: (constraints.maxWidth - 12) / 2,
                            child: field,
                          ),
                        )
                        .toList(growable: false),
                  );
                },
              ),
            ],
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool compact = constraints.maxWidth < 560;
                final ThemeData theme = Theme.of(context);
                final Widget qtyField = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _FieldLabel('${l10n.qtyLabel} *'),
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
                            key: ValueKey<String>(
                              'purchase-invoice-line-${line.id}-qty-decrement',
                            ),
                            onPressed: () => _adjustLineQty(line, -1),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          Expanded(
                            child: AppHoverClearTextFormField(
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
                              validator: (String? value) {
                                final double? parsed = _parseInputNumber(value);
                                if (parsed == null) {
                                  return widget.isReturn
                                      ? l10n.enterNegativeQtyMessage
                                      : l10n.enterValidQtyMessage;
                                }
                                if (!widget.isReturn && parsed <= 0) {
                                  return l10n.enterValidQtyMessage;
                                }
                                if (widget.isReturn && parsed >= 0) {
                                  return l10n.enterNegativeQtyMessage;
                                }
                                return null;
                              },
                              onChanged: (_) {
                                setState(() {});
                                unawaited(_refreshLineBatchOptions(line));
                              },
                              onEditingComplete: () {
                                final double? value = _parseInputNumber(
                                  line.qtyController.text,
                                );
                                setState(() {
                                  line.qtyController.text = value == null
                                      ? (widget.isReturn ? '-1' : '1')
                                      : _formatEditableNumber(value);
                                });
                                unawaited(_refreshLineBatchOptions(line));
                              },
                            ),
                          ),
                          IconButton(
                            key: ValueKey<String>(
                              'purchase-invoice-line-${line.id}-qty-increment',
                            ),
                            onPressed: () => _adjustLineQty(line, 1),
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
                    _FieldLabel(l10n.rateLabel),
                    AppHoverClearTextFormField(
                      controller: line.rateController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.enterRateHint,
                      ),
                      validator: (String? value) {
                        final String normalized = (value ?? '').trim();
                        return normalized.isNotEmpty &&
                                _parseInputNumber(normalized) == null
                            ? l10n.enterValidRateMessage
                            : null;
                      },
                      onChanged: (_) => setState(() {}),
                      onEditingComplete: () {
                        final double? value = _parseInputNumber(
                          line.rateController.text,
                        );
                        setState(() {
                          line.rateController.text = value == null
                              ? ''
                              : _formatEditableNumber(value);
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
                    const SizedBox(width: 12),
                    Expanded(child: rateField),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Text(
              '${l10n.lineTotalLabel} ${NumberDisplay.amount(line.lineTotal)}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          AppDateFormat.parseFlexibleDate(controller.text.trim()) ??
          DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    final bool refreshBatchOptions = identical(controller, _postingDateController);
    setState(() {
      controller.text = _formatDate(picked);
    });
    if (refreshBatchOptions) {
      unawaited(_refreshAllLineBatchOptions());
    }
  }

  void _addLine() {
    setState(() {
      _lines.add(
        _PurchaseLineFormData(
          id: _nextLineId++,
          qty: widget.isReturn ? -1 : null,
        ),
      );
    });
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

    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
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
      for (final _PurchaseLineFormData line in _lines) {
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
    _PurchaseLineFormData line,
    String itemCode, {
    String? preferredLabel,
    String? preferredUom,
    double? preferredConversionFactor,
  }) async {
    final String normalizedItemCode = itemCode.trim();
    if (normalizedItemCode.isEmpty) {
      if (!mounted) {
        return;
      }
      setState(() {
        line.selectedItem = null;
        line.selectedItemLabel = null;
        line.uomRows = const <ItemUomRow>[];
        line.selectedUom = null;
        line.conversionFactor = 1;
        line.hasBatchNo = false;
        line.hasSerialNo = false;
        line.hasExpiryDate = false;
        _clearLineTracking(line);
      });
      return;
    }

    final bool itemChanged = _lineItemCode(line) != normalizedItemCode;

    if (mounted) {
      setState(() {
        line.selectedItem = normalizedItemCode;
        line.selectedItemLabel =
            (preferredLabel ?? normalizedItemCode).trim().isEmpty
            ? normalizedItemCode
            : (preferredLabel ?? normalizedItemCode).trim();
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

    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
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
    await _hydrateLineRate(line);
  }

  Future<void> _hydrateLineRate(
    _PurchaseLineFormData line, {
    bool force = false,
  }) async {
    final String itemCode = _lineItemCode(line);
    if (itemCode.isEmpty) {
      return;
    }
    if (!force && line.rateController.text.trim().isNotEmpty) {
      return;
    }

    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final Map<String, Map<String, double>> rates = await controller
        .fetchItemRateMap(itemCodes: <String>[itemCode]);
    if (!mounted || !_lines.contains(line)) {
      return;
    }
    if (!force && line.rateController.text.trim().isNotEmpty) {
      return;
    }

    final Map<String, double>? ratesByUom = rates[itemCode];
    final double? rate = _resolveRateForUom(
      ratesByUom,
      line.selectedUom,
      uomRows: line.uomRows,
    );

    setState(() {
      if (rate != null) {
        line.rateController.text = NumberDisplay.decimal(rate);
      } else if (force &&
          ratesByUom != null &&
          ratesByUom.isNotEmpty &&
          line.rateController.text.trim().isNotEmpty) {
        line.rateController.text = NumberDisplay.decimal(0);
      }
    });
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

  void _applyFetchedItemMeta(
    _PurchaseLineFormData line,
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
    _PurchaseLineFormData line,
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
    final PurchaseInvoiceItemOption? option = _itemOptions
        .cast<PurchaseInvoiceItemOption?>()
        .firstWhere(
          (PurchaseInvoiceItemOption? value) =>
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
    _PurchaseLineFormData? line,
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

  void _clearLineTracking(_PurchaseLineFormData line) {
    line.batchOptionsRequestId++;
    line.batchOptions = const <ItemBatchOption>[];
    line.batchOptionsLoading = false;
    line.batchNoController.clear();
    line.serialNoController.clear();
    line.expiryDateController.clear();
  }

  String _lineItemCode(_PurchaseLineFormData line) {
    return (line.selectedItem ?? '').trim();
  }

  Future<void> _scanBarcodeForLine(
    int index,
    _PurchaseLineFormData line,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String? scannedValue = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || scannedValue == null || scannedValue.trim().isEmpty) {
      return;
    }

    final String normalized = scannedValue.trim();
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final PurchaseInvoiceItemOption? matched = await controller
        .findItemOptionByBarcode(normalized);
    if (!mounted) {
      return;
    }
    if (matched == null) {
      context.showAppError(
        l10n.purchaseInvoiceBarcodeNotFoundMessage(normalized),
      );
      return;
    }

    final bool appendBlankLine = index == _lines.length - 1;
    setState(() {
      _itemOptions = _mergeItems(
        <PurchaseInvoiceItemOption>[matched, ..._itemOptions],
        _currentLineEntities(),
      );
      final double currentQty =
          _parseInputNumber(line.qtyController.text) ?? 0;
      if ((line.qtyController.text.trim()).isEmpty ||
          (!widget.isReturn && currentQty <= 0) ||
          (widget.isReturn && currentQty >= 0)) {
        line.qtyController.text = widget.isReturn ? '-1' : '1';
      }
      if (appendBlankLine) {
        _lines.add(
          _PurchaseLineFormData(
            id: _nextLineId++,
            qty: widget.isReturn ? -1 : null,
          ),
        );
      }
    });
    await _applyItemSelection(
      line,
      matched.itemCode,
      preferredLabel: matched.label,
    );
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<PurchaseInvoiceLineInput> result = <PurchaseInvoiceLineInput>[];
    for (int i = 0; i < _lines.length; i++) {
      final _PurchaseLineFormData line = _lines[i];
      final String itemCode = (line.selectedItem ?? '').trim();
      final String selectedUom = (line.selectedUom ?? '').trim();
      final double? qty = _parseInputNumber(line.qtyController.text);
      final String rateText = line.rateController.text.trim();
      final double? rate = rateText.isEmpty
          ? null
          : _parseInputNumber(rateText);
      if (itemCode.isEmpty || qty == null) {
        context.showAppError(
          l10n.purchaseInvoiceLineItemQtyRequiredMessage,
          sticky: false,
        );
        return null;
      }
      if (!widget.isReturn && qty <= 0) {
        context.showAppError(
          l10n.purchaseInvoiceLineQtyPositiveMessage,
          sticky: false,
        );
        return null;
      }
      if (widget.isReturn && qty >= 0) {
        context.showAppError(
          l10n.purchaseInvoiceLineQtyNegativeForReturnMessage,
          sticky: false,
        );
        return null;
      }
      if (rateText.isNotEmpty && rate == null) {
        context.showAppError(
          l10n.purchaseInvoiceLineValidRateMessage,
          sticky: false,
        );
        return null;
      }
      if (selectedUom.isEmpty) {
        context.showAppError(
          l10n.purchaseInvoiceLineValidUomMessage,
          sticky: false,
        );
        return null;
      }
      final String batchNo = line.batchNoController.text.trim();
      if (line.hasBatchNo && batchNo.isEmpty) {
        context.showAppError(
          l10n.purchaseInvoiceBatchRequiredInLineMessage(i + 1),
          sticky: false,
        );
        return null;
      }
      final String expiryDate = line.expiryDateController.text.trim();
      if (expiryDate.isNotEmpty &&
          AppDateFormat.parseFlexibleDate(expiryDate) == null) {
        context.showAppError(
          l10n.validExpiryDateMessage,
          sticky: false,
        );
        return null;
      }
      final double conversionFactor = resolveItemConversionFactor(
        line.uomRows,
        selectedUom,
        fallback: line.conversionFactor,
      );
      result.add(
        PurchaseInvoiceLineInput(
          itemCode: itemCode,
          qty: qty,
          uom: selectedUom,
          conversionFactor: conversionFactor,
          rate: rate,
          warehouse: _warehouseController.text.trim(),
          batchNo: batchNo,
          serialNo: line.serialNoController.text.trim(),
          expiryDate: expiryDate.isEmpty
              ? null
              : AppDateFormat.toServerDateString(expiryDate),
        ),
      );
    }
    if (result.isEmpty) {
      context.showAppError(
        l10n.purchaseInvoiceAtLeastOneLineMessage,
        sticky: false,
      );
      return null;
    }
    return result;
  }

  void _adjustLineQty(_PurchaseLineFormData line, double delta) {
    final double current =
        _parseInputNumber(line.qtyController.text) ??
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

    final double next = (current + delta).clamp(0, 999999).toDouble();
    if (next <= 0) {
      return;
    }
    setState(() {
      line.qtyController.text = _formatEditableNumber(next);
    });
    unawaited(_refreshLineBatchOptions(line));
  }

  static List<String> _mergeStrings(List<String> source, String current) {
    final String normalized = current.trim();
    if (normalized.isEmpty || source.contains(normalized)) {
      return source;
    }
    return <String>[normalized, ...source];
  }

  static List<PurchaseInvoiceSupplierOption> _mergeSupplierOptionsWithCurrent(
    List<PurchaseInvoiceSupplierOption> source,
    String current,
  ) {
    final String normalized = current.trim();
    if (normalized.isEmpty) {
      return source;
    }

    final bool exists = source.any(
      (PurchaseInvoiceSupplierOption option) => option.value == normalized,
    );
    if (exists) {
      return source;
    }

    return <PurchaseInvoiceSupplierOption>[
      PurchaseInvoiceSupplierOption(value: normalized, label: normalized),
      ...source,
    ];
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
    return AppDateFormat.formatDisplayDate(value ?? DateTime.now());
  }

  static double? _parseInputNumber(String? value) {
    final String normalized = (value ?? '').trim().replaceAll(',', '');
    if (normalized.isEmpty) {
      return null;
    }
    return double.tryParse(normalized);
  }

  String _formatEditableNumber(double value) {
    return NumberDisplay.decimal(value);
  }

  List<PurchaseInvoiceLineEntity> _currentLineEntities() {
    return _lines
        .map(
          (_PurchaseLineFormData line) => PurchaseInvoiceLineEntity(
            itemCode: _lineItemCode(line),
            qty: _parseInputNumber(line.qtyController.text) ?? 0,
            rate: _parseInputNumber(line.rateController.text),
            uom: line.selectedUom ?? '',
            conversionFactor: line.conversionFactor,
            batchNo: line.batchNoController.text.trim(),
            serialNo: line.serialNoController.text.trim(),
            expiryDate: AppDateFormat.parseFlexibleDate(
              line.expiryDateController.text.trim(),
            ),
          ),
        )
        .where((PurchaseInvoiceLineEntity line) => line.itemCode.isNotEmpty)
        .toList(growable: false);
  }

  String _displayItemLabel(_PurchaseLineFormData line) {
    final String explicitLabel = (line.selectedItemLabel ?? '').trim();
    if (explicitLabel.isNotEmpty) {
      return explicitLabel;
    }
    final String itemCode = _lineItemCode(line);
    if (itemCode.isEmpty) {
      return '';
    }
    final PurchaseInvoiceItemOption? option = _itemOptions
        .cast<PurchaseInvoiceItemOption?>()
        .firstWhere(
          (PurchaseInvoiceItemOption? value) => value?.itemCode.trim() == itemCode,
          orElse: () => null,
        );
    return (option?.label ?? itemCode).trim();
  }

  double _invoicePreviewTotal() {
    double total = 0;
    for (final _PurchaseLineFormData line in _lines) {
      total += line.lineTotal;
    }
    return total;
  }

  String _normalizedModeOfPayment() {
    final String paymentMode = _modeOfPaymentController.text.trim().isNotEmpty
        ? _modeOfPaymentController.text.trim()
        : (_selectedModeOfPayment ?? '').trim();
    return paymentMode;
  }

  String _normalizedCashBankAccount() {
    final String account = _cashBankAccountController.text.trim().isNotEmpty
        ? _cashBankAccountController.text.trim()
        : (_selectedCashBankAccount ?? '').trim();
    return account;
  }

  List<String> _paymentModeChoices() {
    return _mergeStrings(
      _modeOfPaymentOptions,
      _normalizedModeOfPayment(),
    );
  }

  void _selectDefaultCashBankAccount({required String paymentMode}) {
    final String normalizedMode = paymentMode.trim().toLowerCase();
    final List<String> options = _cashBankAccountOptions;
    if (options.isEmpty) {
      return;
    }

    String? match;
    if (normalizedMode.contains('cash')) {
      match = options.cast<String?>().firstWhere(
        (String? option) => (option ?? '').toLowerCase().contains('cash'),
        orElse: () => null,
      );
    } else if (normalizedMode.contains('bank')) {
      match = options.cast<String?>().firstWhere(
        (String? option) => (option ?? '').toLowerCase().contains('bank'),
        orElse: () => null,
      );
    }

    match ??= options.cast<String?>().firstWhere(
      (String? option) {
        final String normalized = (option ?? '').toLowerCase();
        return normalized.contains('cash') || normalized.contains('bank');
      },
      orElse: () => options.first,
    );

    _selectedCashBankAccount = match;
    _cashBankAccountController.text = (match ?? '').trim();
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

class _PurchaseInvoiceItemOptionsLoadResult {
  const _PurchaseInvoiceItemOptionsLoadResult(this.options, this.errorMessage);

  final List<PurchaseInvoiceItemOption> options;
  final String? errorMessage;
}

class _PurchaseLineFormData {
  _PurchaseLineFormData({
    required this.id,
    String? itemCode,
    String? itemLabel,
    double? qty,
    double? rate,
    String batchNo = '',
    String serialNo = '',
    String expiryDate = '',
    String? uom,
    double conversionFactor = 1,
    bool hasBatchNo = false,
    bool hasSerialNo = false,
    bool hasExpiryDate = false,
    List<ItemUomRow> uomRows = const <ItemUomRow>[],
    List<ItemBatchOption> batchOptions = const <ItemBatchOption>[],
  }) : selectedItem = (itemCode ?? '').trim().isEmpty ? null : itemCode!.trim(),
       selectedItemLabel = (itemLabel ?? '').trim().isEmpty
           ? ((itemCode ?? '').trim().isEmpty ? null : (itemCode ?? '').trim())
           : (itemLabel ?? '').trim(),
       selectedUom = (uom ?? '').trim().isEmpty ? null : uom!.trim(),
       conversionFactor = conversionFactor > 0 ? conversionFactor : 1,
       uomRows = List<ItemUomRow>.from(uomRows, growable: false),
       batchOptions = List<ItemBatchOption>.from(
         batchOptions,
         growable: false,
       ),
       batchNoController = TextEditingController(text: batchNo),
       serialNoController = TextEditingController(text: serialNo),
       expiryDateController = TextEditingController(text: expiryDate),
       hasBatchNo = hasBatchNo || batchNo.trim().isNotEmpty,
       hasSerialNo = hasSerialNo || serialNo.trim().isNotEmpty,
       hasExpiryDate = hasExpiryDate || expiryDate.trim().isNotEmpty,
       qtyController = TextEditingController(
         text: qty == null ? '1' : NumberDisplay.decimal(qty),
       ),
       rateController = TextEditingController(
         text: rate == null ? '' : NumberDisplay.decimal(rate),
       );

  final int id;
  String? selectedItem;
  String? selectedItemLabel;
  String? selectedUom;
  double conversionFactor;
  List<ItemUomRow> uomRows;
  List<ItemBatchOption> batchOptions;
  final TextEditingController batchNoController;
  final TextEditingController serialNoController;
  final TextEditingController expiryDateController;
  bool hasBatchNo;
  bool hasSerialNo;
  bool hasExpiryDate;
  bool batchOptionsLoading = false;
  int batchOptionsRequestId = 0;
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
    batchNoController.dispose();
    serialNoController.dispose();
    expiryDateController.dispose();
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

class _InlineCheckboxField extends StatelessWidget {
  const _InlineCheckboxField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Checkbox(
            value: value,
            onChanged: onChanged == null
                ? null
                : (bool? next) => onChanged!(next ?? false),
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

class _FormReadOnlyField extends StatelessWidget {
  const _FormReadOnlyField({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppFieldLabel(label: label),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Text(value.trim().isEmpty ? '-' : value.trim()),
        ),
      ],
    );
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
