import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/pos_cart_models.dart';
import '../controllers/pos_cart_controller.dart';
import '../controllers/pos_checkout_draft_controller.dart';
import '../controllers/pos_checkout_flow_controller.dart';
import '../utils/pos_checkout_success.dart';
import '../widgets/pos_cart_line_tile.dart';
import '../widgets/pos_information_sheet.dart';
import '../widgets/pos_payment_sheet.dart';

class PosCartPage extends ConsumerStatefulWidget {
  const PosCartPage({super.key});

  @override
  ConsumerState<PosCartPage> createState() => _PosCartPageState();
}

class _PosCartPageState extends ConsumerState<PosCartPage> {
  String _lastStockPreviewSignature = '';
  bool _stockPreviewScheduled = false;

  Future<void> _removeEntry(
    PosCartController controller,
    PosCartEntry entry,
  ) async {
    await controller.removeEntry(entry.id);
    if (!mounted) {
      return;
    }
    context.showAppSuccess('${entry.item.itemName} removed from cart.');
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
      builder: (BuildContext context) =>
          PosInformationSheet(
            initialDraft: initialDraft,
            title: initialDraft.isReturnMode
                ? 'Return Information'
                : 'Check Out',
            submitLabel: initialDraft.isReturnMode
                ? 'Process Return'
                : 'Process To Payment',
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
        context.showAppError(result.message ?? 'No draft invoice found to retry.');
      case PosCheckoutFlowResultType.failure:
        context.showAppRetryFailure(
          result.failure ?? const ValidationFailure(message: 'Submit failed.'),
          onRetry: () => _retrySubmit(context, ref, checkoutDraft),
        );
      case PosCheckoutFlowResultType.draftCreatedPendingSubmit:
        context.showAppRetryError(
          result.message ?? 'Invoice submit did not finish.',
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
      return const PosCartStockPreview(entries: <PosCartEntry>[], hasIssues: false);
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
      await ref.read(posCartControllerProvider.notifier).replaceEntries(
            preview.entries,
            markOpen: false,
          );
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
    final List<PosCartEntry> effectiveEntries = ref.read(posCartControllerProvider);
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
    final PosCartController controller =
        ref.read(posCartControllerProvider.notifier);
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
                  checkoutDraft.isReturnMode ? 'Return Cart' : 'Cart',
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
                        ? 'Return cart is empty. Go back to Sales Invoice and start the return again.'
                        : 'Cart is empty. Add items from POS.',
                  ),
                )
              : ListView(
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
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              color: Theme.of(context).colorScheme.onErrorContainer,
                            ),
                          ),
                          onDismissed: (_) => _removeEntry(controller, entry),
                          child: PosCartLineTile(
                            entry: entry,
                            baseUrl: baseUrl,
                            onIncrease: () => controller.changeQty(entry.id, 1),
                            onDecrease: () => controller.changeQty(entry.id, -1),
                          ),
                        ),
                      ),
                    ),
                  ],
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
                        color: Theme.of(context)
                            .colorScheme
                            .primaryContainer
                            .withValues(alpha: 0.5),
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
                            checkoutDraft.status == PosCheckoutStatus.submitFailed
                                ? 'Invoice submit did not finish.'
                                : 'Draft invoice is waiting to submit.',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Invoice: ${checkoutDraft.serverInvoiceId}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.tonal(
                              onPressed: () => _retrySubmit(
                                context,
                                ref,
                                checkoutDraft,
                              ),
                              child: const Text('Retry Submit'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    checkoutDraft.isReturnMode
                        ? 'Refund Total: $displayTotal'
                        : 'Total: $displayTotal',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () async {
                      await controller.clear();
                      await ref.read(posCheckoutDraftProvider.notifier).clear();
                      if (!mounted) {
                        return;
                      }
                      setState(() {
                        _lastStockPreviewSignature = '';
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      checkoutDraft.isReturnMode ? 'Cancel Return' : 'Clear Cart',
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: () => _startCheckout(
                      context,
                      checkoutDraft,
                      cartEntries,
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      checkoutDraft.isReturnMode ? 'Process Return' : 'Check Out',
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
