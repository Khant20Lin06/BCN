import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../sales_invoices/domain/entities/sales_invoice_entity.dart';
import '../../../sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../../domain/entities/pos_cart_models.dart';
import '../controllers/pos_catalog_controller.dart';
import '../controllers/pos_cart_controller.dart';
import '../controllers/pos_checkout_draft_controller.dart';
import '../controllers/pos_checkout_flow_controller.dart';
import '../utils/pos_checkout_success.dart';
import '../widgets/pos_cart_line_tile.dart';
import '../widgets/pos_information_sheet.dart';
import '../widgets/pos_payment_sheet.dart';

class PosCartPage extends ConsumerStatefulWidget {
  const PosCartPage({super.key, this.returnAgainstInvoiceId});

  final String? returnAgainstInvoiceId;

  @override
  ConsumerState<PosCartPage> createState() => _PosCartPageState();
}

class _PosCartPageState extends ConsumerState<PosCartPage> {
  String _lastStockPreviewSignature = '';
  bool _stockPreviewScheduled = false;
  bool _returnInitializationInProgress = false;
  _PosCartFooterAction? _busyFooterAction;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_bootstrapReturnCart());
    });
  }

  Future<void> _bootstrapReturnCart() async {
    final String returnAgainstInvoiceId =
        widget.returnAgainstInvoiceId?.trim() ?? '';
    if (returnAgainstInvoiceId.isEmpty) {
      return;
    }
    if (mounted) {
      setState(() {
        _returnInitializationInProgress = true;
      });
    }
    await _initializeReturnMode(returnAgainstInvoiceId);
    if (!mounted) {
      return;
    }
    setState(() {
      _returnInitializationInProgress = false;
    });
  }

  Future<void> _initializeReturnMode(String returnAgainstInvoiceId) async {
    final String normalizedReturnAgainst = returnAgainstInvoiceId.trim();
    if (normalizedReturnAgainst.isEmpty) {
      return;
    }

    final PosCheckoutDraftController draftController = ref.read(
      posCheckoutDraftProvider.notifier,
    );
    final PosCartController cartController = ref.read(
      posCartControllerProvider.notifier,
    );
    await draftController.ensureReady();
    await cartController.ensureReady();
    if (!mounted) {
      return;
    }

    final PosCheckoutDraft currentDraft = ref.read(posCheckoutDraftProvider);
    final List<PosCartEntry> currentEntries = ref.read(
      posCartControllerProvider,
    );
    if (currentDraft.isReturnMode &&
        currentDraft.returnAgainstInvoiceId.trim() == normalizedReturnAgainst &&
        currentEntries.isNotEmpty) {
      return;
    }

    SalesInvoiceEntity invoice;
    try {
      invoice = await ref
          .read(salesInvoicesControllerProvider.notifier)
          .getSalesInvoiceDetail(normalizedReturnAgainst);
    } catch (_) {
      if (!mounted) {
        return;
      }
      context.showAppError(
        AppLocalizations.of(context)!.posUnableToLoadSalesInvoiceForReturnMessage,
      );
      return;
    }
    if (!mounted) {
      return;
    }
    if (!invoice.canCreateReturn) {
      context.showAppError(
        AppLocalizations.of(context)!
            .posReturnNotAllowedCreditNoteIssuedMessage,
      );
      return;
    }

    final List<PosCartEntry> returnEntries = await _buildReturnCartEntries(
      invoice,
    );
    if (!mounted) {
      return;
    }
    if (returnEntries.isEmpty) {
      context.showAppError(
        AppLocalizations.of(context)!.posNoReturnableItemsMessage,
      );
      return;
    }

    await cartController.replaceEntries(returnEntries, markOpen: false);
    await draftController.beginReturnMode(
      returnAgainstInvoiceId: invoice.id,
      customer: invoice.customer,
      warehouse: invoice.sourceWarehouse,
      priceList: invoice.priceList,
      date: invoice.postingDate == null
          ? PosCheckoutDraft.initial().date
          : _formatServerDate(invoice.postingDate!),
      paymentMode: invoice.paymentMode,
    );
  }

  Future<List<PosCartEntry>> _buildReturnCartEntries(
    SalesInvoiceEntity invoice,
  ) async {
    final PosCatalogController catalogController = ref.read(
      posCatalogControllerProvider.notifier,
    );
    final List<PosCartEntry> entries = <PosCartEntry>[];
    int index = 0;
    for (final SalesInvoiceLineEntity line in invoice.items) {
      final String itemCode = line.itemCode.trim();
      if (itemCode.isEmpty || line.qty == 0) {
        continue;
      }
      final ItemEntity item = await _resolveReturnItem(catalogController, line);
      entries.add(
        PosCartEntry(
          id: 'return-${invoice.id}-${index++}-${DateTime.now().microsecondsSinceEpoch}',
          item: item,
          uom: line.uom.trim().isEmpty ? item.stockUom : line.uom.trim(),
          conversionFactor: line.conversionFactor <= 0
              ? 1
              : line.conversionFactor,
          batchNo: line.batchNo.trim(),
          serialNo: line.serialNo.trim(),
          expiryDate: line.expiryDate == null
              ? ''
              : _formatServerDate(line.expiryDate!),
          qty: line.qty.abs(),
          price: line.rate ?? item.standardRate ?? item.valuationRate ?? 0,
        ),
      );
    }
    return entries;
  }

  Future<ItemEntity> _resolveReturnItem(
    PosCatalogController controller,
    SalesInvoiceLineEntity line,
  ) async {
    final String itemCode = line.itemCode.trim();
    final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
      itemCode,
    );
    final ItemEntity? detail = itemId == null
        ? null
        : await controller.getItemDetail(itemId);
    if (detail != null) {
      return detail.copyWith(
        hasBatchNo: detail.hasBatchNo || line.batchNo.trim().isNotEmpty,
        hasSerialNo: detail.hasSerialNo || line.serialNo.trim().isNotEmpty,
        hasExpiryDate: detail.hasExpiryDate || line.expiryDate != null,
      );
    }
    final String normalizedUom = line.uom.trim().isEmpty
        ? 'Unit'
        : line.uom.trim();
    return ItemEntity(
      id: itemCode,
      itemCode: itemCode,
      itemName: itemCode,
      itemGroup: '',
      stockUom: normalizedUom,
      description: null,
      stockQty: null,
      openingStock: null,
      disabled: false,
      hasVariants: false,
      maintainStock: true,
      hasBatchNo: line.batchNo.trim().isNotEmpty,
      hasSerialNo: line.serialNo.trim().isNotEmpty,
      hasExpiryDate: line.expiryDate != null,
      valuationRate: line.rate,
      standardRate: line.rate,
      modified: null,
    );
  }

  String _formatServerDate(DateTime value) {
    final String year = value.year.toString().padLeft(4, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<void> _removeEntry(
    PosCartController controller,
    PosCartEntry entry,
  ) async {
    await controller.removeEntry(entry.id);
    if (!mounted) {
      return;
    }
    context.showAppSuccess(
      AppLocalizations.of(context)!.posRemovedFromCartMessage(
        entry.item.itemName,
      ),
    );
  }

  bool get _footerActionInProgress => _busyFooterAction != null;

  Future<void> _runFooterAction(
    _PosCartFooterAction action,
    Future<void> Function() operation,
  ) async {
    if (_busyFooterAction != null) {
      return;
    }
    if (mounted) {
      setState(() {
        _busyFooterAction = action;
      });
    }
    try {
      await operation();
    } finally {
      if (mounted) {
        setState(() {
          _busyFooterAction = null;
        });
      }
    }
  }

  bool _hasRequiredCheckoutInfo(PosCheckoutDraft draft) {
    return draft.customer.trim().isNotEmpty &&
        draft.warehouse.trim().isNotEmpty &&
        draft.date.trim().isNotEmpty;
  }

  Future<void> _openPaymentSheet(
    BuildContext context,
    PosCheckoutDraft checkoutDraft,
    List<PosCartEntry> cartEntries,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PosPaymentSheet(
        cartEntries: cartEntries,
        checkoutDraft: checkoutDraft,
      ),
    );
  }

  Future<void> _openInformationSheetThenPayment(
    BuildContext context,
    PosCheckoutDraft initialDraft,
    List<PosCartEntry> cartEntries,
  ) async {
    final PosCheckoutDraft? info = await showModalBottomSheet<PosCheckoutDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PosInformationSheet(
        initialDraft: initialDraft,
        title: initialDraft.isReturnMode
            ? AppLocalizations.of(context)!.posReturnInformationTitle
            : AppLocalizations.of(context)!.posCheckoutTitle,
        submitLabel: initialDraft.isReturnMode
            ? AppLocalizations.of(context)!.posProcessReturnLabel
            : AppLocalizations.of(context)!.posProcessToPaymentLabel,
      ),
    );
    if (info == null || !context.mounted) {
      return;
    }
    await _openPaymentSheet(context, info, cartEntries);
  }

  Future<void> _retrySubmit(
    BuildContext context,
    WidgetRef ref,
    PosCheckoutDraft checkoutDraft,
  ) async {
    final PosCheckoutFlowResult result = await ref
        .read(posCheckoutFlowControllerProvider)
        .retryPendingSubmit(checkoutDraft);
    if (!context.mounted) {
      return;
    }
    switch (result.type) {
      case PosCheckoutFlowResultType.success:
        await showSalesInvoiceSuccessAndReturnToPos(
          context,
          ref,
          invoiceId: result.invoiceId,
        );
      case PosCheckoutFlowResultType.validationError:
        context.showAppError(
          result.message ??
              AppLocalizations.of(context)!.posNoDraftInvoiceFoundToRetryMessage,
        );
      case PosCheckoutFlowResultType.failure:
        context.showAppRetryFailure(
          result.failure ??
              ValidationFailure(
                message: AppLocalizations.of(context)!.posSubmitFailedMessage,
              ),
          onRetry: () => _retrySubmit(context, ref, checkoutDraft),
        );
      case PosCheckoutFlowResultType.draftCreatedPendingSubmit:
        context.showAppRetryError(
          result.message ??
              AppLocalizations.of(context)!.posInvoiceSubmitDidNotFinishMessage,
          onRetry: () => _retrySubmit(context, ref, checkoutDraft),
        );
    }
  }

  void _scheduleStockPreview(
    List<PosCartEntry> cartEntries,
    PosCheckoutDraft checkoutDraft,
  ) {
    final String signature = _stockPreviewSignature(cartEntries, checkoutDraft);
    if (_stockPreviewScheduled || _lastStockPreviewSignature == signature) {
      return;
    }
    _stockPreviewScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _stockPreviewScheduled = false;
      if (!mounted) {
        return;
      }
      await _refreshStockWarnings(
        cartEntries: ref.read(posCartControllerProvider),
        checkoutDraft: ref.read(posCheckoutDraftProvider),
      );
    });
  }

  Future<PosCartStockPreview> _refreshStockWarnings({
    required List<PosCartEntry> cartEntries,
    required PosCheckoutDraft checkoutDraft,
    bool showIssueMessage = false,
  }) async {
    if (cartEntries.isEmpty) {
      if (mounted) {
        setState(() {
          _lastStockPreviewSignature = '';
        });
      }
      return const PosCartStockPreview(
        entries: <PosCartEntry>[],
        hasIssues: false,
      );
    }

    _lastStockPreviewSignature = _stockPreviewSignature(
      cartEntries,
      checkoutDraft,
    );

    final PosCartStockPreview preview = await ref
        .read(posCheckoutFlowControllerProvider)
        .previewCartStockWarnings(
          cartEntries: cartEntries,
          checkoutDraft: checkoutDraft,
        );

    if (preview.hasStateChanges) {
      await ref
          .read(posCartControllerProvider.notifier)
          .replaceEntries(preview.entries, markOpen: false);
    }

    if (!mounted) {
      return preview;
    }
    setState(() {
      _lastStockPreviewSignature = _stockPreviewSignature(
        preview.entries,
        checkoutDraft,
      );
    });

    if (showIssueMessage && preview.hasIssues && preview.message != null) {
      context.showAppError(preview.message!);
    }
    return preview;
  }

  Future<void> _startCheckout(
    BuildContext context,
    PosCheckoutDraft checkoutDraft,
    List<PosCartEntry> cartEntries,
  ) async {
    if (!checkoutDraft.isReturnMode) {
      final PosCartStockPreview preview = await _refreshStockWarnings(
        cartEntries: cartEntries,
        checkoutDraft: checkoutDraft,
        showIssueMessage: true,
      );
      if (!mounted || preview.hasIssues) {
        return;
      }
    }
    final List<PosCartEntry> effectiveEntries = ref.read(
      posCartControllerProvider,
    );
    if (_hasRequiredCheckoutInfo(checkoutDraft)) {
      await _openPaymentSheet(this.context, checkoutDraft, effectiveEntries);
      return;
    }
    await _openInformationSheetThenPayment(
      this.context,
      checkoutDraft,
      effectiveEntries,
    );
  }

  String _stockPreviewSignature(
    List<PosCartEntry> entries,
    PosCheckoutDraft checkoutDraft,
  ) {
    final String lines = entries
        .map(
          (PosCartEntry entry) => <String>[
            entry.id,
            entry.item.id,
            entry.qty.toStringAsFixed(4),
            entry.uom.trim().toLowerCase(),
            entry.batchNo.trim().toLowerCase(),
          ].join(':'),
        )
        .join('|');
    return '$lines::${checkoutDraft.warehouse.trim().toLowerCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final List<PosCartEntry> cartEntries = ref.watch(posCartControllerProvider);
    final PosCheckoutDraft checkoutDraft = ref.watch(posCheckoutDraftProvider);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final PosCartController controller = ref.read(
      posCartControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final String baseUrl = session?.baseUrl.trim() ?? '';
    final double total = cartEntries.fold<double>(
      0,
      (double sum, PosCartEntry entry) => sum + entry.total,
    );
    final String currencyCode = cartEntries
        .map((PosCartEntry entry) => (entry.item.currency ?? '').trim())
        .firstWhere((String value) => value.isNotEmpty, orElse: () => '');
    final double signedTotal = checkoutDraft.isReturnMode ? -total : total;
    final String totalText = NumberDisplay.amount(signedTotal);
    final String displayTotal = currencyCode.isEmpty
        ? totalText
        : '$currencyCode $totalText';

    if (_returnInitializationInProgress) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(l10n.posLoadingReturnCartLabel),
          ],
        ),
      );
    }

    if (cartEntries.isNotEmpty &&
        !checkoutDraft.hasPendingSubmit &&
        !checkoutDraft.isReturnMode) {
      _scheduleStockPreview(cartEntries, checkoutDraft);
    }

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  checkoutDraft.isReturnMode
                      ? l10n.posReturnCartTitle
                      : l10n.cartLabel,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: cartEntries.isEmpty
              ? Center(
                  child: Text(
                    checkoutDraft.isReturnMode
                        ? l10n.posReturnCartEmptyMessage
                        : l10n.posCartEmptyMessage,
                  ),
                )
              : IgnorePointer(
                  ignoring: _footerActionInProgress,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    children: <Widget>[
                      ...cartEntries.map(
                        (PosCartEntry entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Dismissible(
                            key: ValueKey<String>('pos-cart-entry-${entry.id}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.errorContainer,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onErrorContainer,
                              ),
                            ),
                            onDismissed: (_) => _removeEntry(controller, entry),
                            child: PosCartLineTile(
                              entry: entry,
                              baseUrl: baseUrl,
                              onIncrease: () =>
                                  controller.changeQty(entry.id, 1),
                              onDecrease: () =>
                                  controller.changeQty(entry.id, -1),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        if (cartEntries.isNotEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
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
                  if (checkoutDraft.hasPendingSubmit) ...<Widget>[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primaryContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            checkoutDraft.status ==
                                    PosCheckoutStatus.submitFailed
                                ? l10n.posInvoiceSubmitDidNotFinishMessage
                                : l10n.posDraftInvoiceWaitingSubmitMessage,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${l10n.salesInvoiceLabel}: ${checkoutDraft.serverInvoiceId}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.tonal(
                              onPressed: _footerActionInProgress
                                  ? null
                                  : () => _runFooterAction(
                                      _PosCartFooterAction.retry,
                                      () => _retrySubmit(
                                        context,
                                        ref,
                                        checkoutDraft,
                                      ),
                                    ),
                              child:
                                  _busyFooterAction ==
                                      _PosCartFooterAction.retry
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : Text(l10n.posRetrySubmitLabel),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    checkoutDraft.isReturnMode
                        ? '${l10n.posRefundTotalLabel}: $displayTotal'
                        : '${l10n.totalLabel}: $displayTotal',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _footerActionInProgress
                        ? null
                        : () => _runFooterAction(
                            _PosCartFooterAction.clear,
                            () async {
                              await controller.clear();
                              await ref
                                  .read(posCheckoutDraftProvider.notifier)
                                  .clear();
                              if (!mounted) {
                                return;
                              }
                              setState(() {
                                _lastStockPreviewSignature = '';
                              });
                            },
                          ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _busyFooterAction == _PosCartFooterAction.clear
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : Text(
                            checkoutDraft.isReturnMode
                                ? l10n.posCancelReturnLabel
                                : l10n.clearLabel,
                          ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _footerActionInProgress
                        ? null
                        : () => _runFooterAction(
                            _PosCartFooterAction.checkout,
                            () => _startCheckout(
                              context,
                              checkoutDraft,
                              cartEntries,
                            ),
                          ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _busyFooterAction == _PosCartFooterAction.checkout
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : Text(
                            checkoutDraft.isReturnMode
                                ? l10n.posProcessReturnLabel
                                : l10n.posCheckoutTitle,
                          ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

enum _PosCartFooterAction { clear, checkout, retry }
