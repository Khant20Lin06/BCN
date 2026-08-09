import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos/domain/entities/pos_cart_models.dart';
import '../../../pos/presentation/widgets/pos_cart_line_tile.dart';
import '../../../pos/presentation/widgets/pos_information_sheet.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../controllers/sales_orders_controller.dart';

class SaleOrderCartPage extends ConsumerStatefulWidget {
  const SaleOrderCartPage({
    super.key,
    required this.initialEntries,
    required this.initialCustomerId,
    required this.initialCustomerName,
    required this.initialReferenceCode,
    required this.initialNote,
    required this.initialWarehouse,
    required this.initialPriceList,
  });

  final List<PosCartEntry> initialEntries;
  final String initialCustomerId;
  final String initialCustomerName;
  final String initialReferenceCode;
  final String initialNote;
  final String initialWarehouse;
  final String initialPriceList;

  @override
  ConsumerState<SaleOrderCartPage> createState() => _SaleOrderCartPageState();
}

class _SaleOrderCartPageState extends ConsumerState<SaleOrderCartPage> {
  late final List<PosCartEntry> _entries;
  late PosCheckoutDraft _checkoutDraft;
  late String _customerLabel;
  late String _referenceCode;
  late String _note;
  String _company = '';
  String _currency = '';
  bool _bootstrapping = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _entries = widget.initialEntries
        .map((PosCartEntry entry) => entry.copyWith())
        .toList(growable: true);
    _checkoutDraft = PosCheckoutDraft.initial().copyWith(
      customer: widget.initialCustomerId.trim(),
      warehouse: widget.initialWarehouse.trim(),
      priceList: widget.initialPriceList.trim(),
    );
    _customerLabel = widget.initialCustomerName.trim();
    _referenceCode = widget.initialReferenceCode.trim();
    _note = widget.initialNote.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrapDefaults();
    });
  }

  double get _total => _entries.fold<double>(
    0,
    (double sum, PosCartEntry entry) => sum + entry.total,
  );

  Future<void> _bootstrapDefaults() async {
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';
    if (username.isEmpty) {
      if (mounted) {
        setState(() {
          _bootstrapping = false;
        });
      }
      return;
    }
    try {
      final dynamic posProfile = await ref
          .read(posProfilesControllerProvider.notifier)
          .getDefaultPosProfileForUser(username);
      if (!mounted) {
        return;
      }
      setState(() {
        _company = (posProfile?.company as String? ?? '').trim();
        _currency = (posProfile?.currency as String? ?? '').trim();
        _checkoutDraft = _checkoutDraft.copyWith(
          warehouse: _checkoutDraft.warehouse.trim().isEmpty
              ? (posProfile?.warehouse as String? ?? '').trim()
              : _checkoutDraft.warehouse,
          priceList: _checkoutDraft.priceList.trim().isEmpty
              ? (posProfile?.priceList as String? ?? '').trim()
              : _checkoutDraft.priceList,
        );
        _bootstrapping = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _bootstrapping = false;
      });
    }
  }

  void _incrementEntry(PosCartEntry entry) {
    setState(() {
      final int index = _entries.indexWhere(
        (PosCartEntry item) => item.id == entry.id,
      );
      if (index < 0) {
        return;
      }
      _entries[index] = _entries[index].copyWith(qty: _entries[index].qty + 1);
    });
  }

  void _decrementEntry(PosCartEntry entry) {
    setState(() {
      final int index = _entries.indexWhere(
        (PosCartEntry item) => item.id == entry.id,
      );
      if (index < 0) {
        return;
      }
      final PosCartEntry current = _entries[index];
      if (current.qty <= 1) {
        _entries.removeAt(index);
        return;
      }
      _entries[index] = current.copyWith(qty: current.qty - 1);
    });
  }

  void _removeEntry(PosCartEntry entry) {
    setState(() {
      _entries.removeWhere((PosCartEntry item) => item.id == entry.id);
    });
    context.showAppSuccess(
      AppLocalizations.of(context)!.saleOrderRemovedFromCartMessage(
        entry.item.itemName,
      ),
    );
  }

  void _clearCart() {
    setState(() {
      _entries.clear();
    });
  }

  Future<void> _openInformationSheet() async {
    final String previousCustomer = _checkoutDraft.customer.trim();
    final PosCheckoutDraft? draft =
        await showModalBottomSheet<PosCheckoutDraft>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (BuildContext context) => PosInformationSheet(
            initialDraft: _checkoutDraft,
            title: AppLocalizations.of(context)!.saleOrderInfoTitle,
            submitLabel: AppLocalizations.of(context)!.saleOrderSaveInfoLabel,
          ),
        );
    if (!mounted || draft == null) {
      return;
    }
    setState(() {
      final String normalizedCustomer = draft.customer.trim();
      _checkoutDraft = draft;
      if (normalizedCustomer.isEmpty) {
        _customerLabel = '';
      } else if (normalizedCustomer != previousCustomer || _customerLabel.isEmpty) {
        _customerLabel = normalizedCustomer;
      }
    });
  }

  bool get _hasRequiredOrderInfo =>
      _checkoutDraft.customer.trim().isNotEmpty &&
      _checkoutDraft.warehouse.trim().isNotEmpty &&
      _checkoutDraft.priceList.trim().isNotEmpty &&
      _checkoutDraft.date.trim().isNotEmpty &&
      _company.trim().isNotEmpty &&
      _currency.trim().isNotEmpty;

  String? _validateBeforeCreate() {
    if (_entries.isEmpty) {
      return AppLocalizations.of(
        context,
      )!.saleOrderAddAtLeastOneItemBeforeCreateMessage;
    }
    if (_checkoutDraft.customer.trim().isEmpty) {
      return AppLocalizations.of(context)!.customerRequiredMessage;
    }
    if (_checkoutDraft.warehouse.trim().isEmpty) {
      return AppLocalizations.of(context)!.warehouseRequiredMessage;
    }
    if (_checkoutDraft.priceList.trim().isEmpty) {
      return AppLocalizations.of(context)!.priceListRequiredMessage;
    }
    if (_company.trim().isEmpty || _currency.trim().isEmpty) {
      return AppLocalizations.of(
        context,
      )!.saleOrderDefaultPosProfileRequiredMessage;
    }
    return null;
  }

  Future<void> _startCreateFlow() async {
    if (_entries.isEmpty) {
      context.showAppError(
        AppLocalizations.of(context)!.saleOrderCartEmptyMessage,
      );
      return;
    }
    if (!_hasRequiredOrderInfo) {
      await _openInformationSheet();
      if (!mounted) {
        return;
      }
    }
    final String? validationMessage = _validateBeforeCreate();
    if (validationMessage != null) {
      context.showAppError(validationMessage);
      return;
    }
    final _SaleOrderCreateAction? action = await _pickCreateAction();
    if (!mounted || action == null) {
      return;
    }
    await _createOrder(
      submitAfterCreate: action == _SaleOrderCreateAction.submit,
    );
  }

  Future<_SaleOrderCreateAction?> _pickCreateAction() {
    return showModalBottomSheet<_SaleOrderCreateAction>(
      context: context,
      useSafeArea: true,
      builder: (BuildContext context) {
        final ThemeData theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)!.saleOrderCreateTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.saleOrderChooseFinishMessage,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(_SaleOrderCreateAction.draft),
                  icon: const Icon(Icons.save_rounded),
                  label: Text(
                    AppLocalizations.of(context)!.saleOrderCreateDraftLabel,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(_SaleOrderCreateAction.submit),
                  icon: const Icon(Icons.check_circle_rounded),
                  label: Text(
                    AppLocalizations.of(context)!.saleOrderCreateAndSubmitLabel,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _createOrder({required bool submitAfterCreate}) async {
    final String? validationMessage = _validateBeforeCreate();
    if (validationMessage != null) {
      context.showAppError(validationMessage);
      return;
    }
    setState(() {
      _submitting = true;
    });
    try {
      final SalesOrdersController controller = ref.read(
        salesOrdersControllerProvider,
      );
      final SaleOrderCreateResult createResult = await controller
          .createSalesOrderWithResult(
            customer: _checkoutDraft.customer.trim(),
            transactionDate: _checkoutDraft.date.trim(),
            deliveryDate: _checkoutDraft.date.trim(),
            company: _company,
            currency: _currency,
            priceList: _checkoutDraft.priceList.trim(),
            sourceWarehouse: _checkoutDraft.warehouse.trim(),
            referenceCode: _referenceCode,
            note: _note,
            lines: _entries
                .map(
                  (PosCartEntry entry) => SaleOrderLineInput(
                    itemCode: (entry.item.itemCode ?? entry.item.id).trim(),
                    qty: entry.qty,
                    uom: entry.uom,
                    conversionFactor: entry.conversionFactor,
                    rate: entry.price,
                    warehouse: _checkoutDraft.warehouse.trim(),
                    batchNo: entry.batchNo,
                    serialNo: entry.serialNo,
                    expiryDate: entry.expiryDate,
                  ),
                )
                .toList(growable: false),
          );
      if (!mounted) {
        return;
      }
      if (createResult.failure != null) {
        context.showAppFailure(createResult.failure!);
        return;
      }

      bool submittedOnServer = false;
      String submitFailureMessage = '';
      if (submitAfterCreate) {
        final Failure? submitFailure = await controller.submitSalesOrder(
          createResult.orderId,
        );
        if (!mounted) {
          return;
        }
        if (submitFailure == null) {
          submittedOnServer = true;
        } else {
          submitFailureMessage = submitFailure.message;
        }
      }

      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(
        _buildResult(
          createdOnServer: true,
          serverOrderId: createResult.orderId,
          submittedOnServer: submittedOnServer,
          submitFailureMessage: submitFailureMessage,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  SaleOrderCartResult _buildResult({
    required bool createdOnServer,
    String serverOrderId = '',
    bool submittedOnServer = false,
    String submitFailureMessage = '',
  }) {
    return SaleOrderCartResult(
      entries: _entries
          .map((PosCartEntry entry) => entry.copyWith())
          .toList(growable: false),
      customerId: _checkoutDraft.customer.trim(),
      customerName: _customerLabel.trim().isEmpty
          ? _checkoutDraft.customer.trim()
          : _customerLabel.trim(),
      warehouse: _checkoutDraft.warehouse.trim(),
      priceList: _checkoutDraft.priceList.trim(),
      referenceCode: _referenceCode,
      note: _note,
      createdOnServer: createdOnServer,
      serverOrderId: serverOrderId,
      submittedOnServer: submittedOnServer,
      submitFailureMessage: submitFailureMessage,
    );
  }

  String get _detailsSummary {
    final List<String> parts = <String>[
      if (_customerLabel.trim().isNotEmpty)
        '${AppLocalizations.of(context)!.customerLabel}: ${_customerLabel.trim()}',
      if (_checkoutDraft.warehouse.trim().isNotEmpty)
        '${AppLocalizations.of(context)!.warehouseLabel}: ${_checkoutDraft.warehouse.trim()}',
      if (_checkoutDraft.priceList.trim().isNotEmpty)
        '${AppLocalizations.of(context)!.priceListLabel}: ${_checkoutDraft.priceList.trim()}',
    ];
    if (parts.isEmpty) {
      return AppLocalizations.of(context)!.customerInfoNotSetYetMessage;
    }
    return parts.join(' | ');
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String baseUrl =
        ref.watch(authControllerProvider).session?.baseUrl.trim() ?? '';
    final String currencyCode = _entries
        .map((PosCartEntry entry) => (entry.item.currency ?? '').trim())
        .firstWhere((String value) => value.isNotEmpty, orElse: () => '');
    final String totalText = NumberDisplay.amount(_total);
    final String displayTotal = currencyCode.isEmpty
        ? totalText
        : '$currencyCode $totalText';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        Navigator.of(context).pop(_buildResult(createdOnServer: false));
      },
      child: Scaffold(
        body: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pop(_buildResult(createdOnServer: false)),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.saleOrderCartTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _entries.isEmpty
                  ? Center(
                      child: Text(
                        l10n.saleOrderCartEmptyMessage,
                        style: theme.textTheme.bodyLarge,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      children: <Widget>[
                        ..._entries.map(
                          (PosCartEntry entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Dismissible(
                              key: ValueKey<String>(
                                'sale-order-cart-entry-${entry.id}',
                              ),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.delete_outline_rounded,
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                              onDismissed: (_) => _removeEntry(entry),
                              child: PosCartLineTile(
                                entry: entry,
                                baseUrl: baseUrl,
                                onIncrease: () async => _incrementEntry(entry),
                                onDecrease: () async => _decrementEntry(entry),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            if (_entries.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 10,
                      offset: Offset(0, -3),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                _detailsSummary,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: (_bootstrapping || _submitting)
                                  ? null
                                  : _openInformationSheet,
                              icon: const Icon(Icons.person_outline_rounded),
                              label: Text(l10n.infoLabel),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${l10n.totalLabel}: $displayTotal',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _submitting ? null : _clearCart,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(l10n.saleOrderClearCartLabel),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: (_bootstrapping || _submitting)
                            ? null
                            : _startCreateFlow,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                ),
                              )
                            : Text(l10n.saleOrderCreateLabel),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _SaleOrderCreateAction { draft, submit }

class SaleOrderCartResult {
  const SaleOrderCartResult({
    required this.entries,
    required this.customerId,
    required this.customerName,
    required this.warehouse,
    required this.priceList,
    required this.referenceCode,
    required this.note,
    required this.createdOnServer,
    required this.serverOrderId,
    required this.submittedOnServer,
    required this.submitFailureMessage,
  });

  final List<PosCartEntry> entries;
  final String customerId;
  final String customerName;
  final String warehouse;
  final String priceList;
  final String referenceCode;
  final String note;
  final bool createdOnServer;
  final String serverOrderId;
  final bool submittedOnServer;
  final String submitFailureMessage;
}
