import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/pop_models.dart';
import '../controllers/pop_cart_controller.dart';
import '../controllers/pop_checkout_draft_controller.dart';
import '../controllers/pop_checkout_flow_controller.dart';
import '../widgets/pop_cart_line_tile.dart';
import '../widgets/pop_information_sheet.dart';
import '../widgets/pop_payment_sheet.dart';

class PopCartPage extends ConsumerStatefulWidget {
  const PopCartPage({super.key});

  @override
  ConsumerState<PopCartPage> createState() => _PopCartPageState();
}

class _PopCartPageState extends ConsumerState<PopCartPage> {
  _PopCartFooterAction? _busyFooterAction;

  Future<void> _removeEntry(
    PopCartController controller,
    PopCartEntry entry,
  ) async {
    await controller.removeEntry(entry.id);
    if (!mounted) {
      return;
    }
    context.showAppSuccess('${entry.item.displayName} removed from cart.');
  }

  bool get _footerActionInProgress => _busyFooterAction != null;

  Future<void> _runFooterAction(
    _PopCartFooterAction action,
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

  bool _hasRequiredCheckoutInfo(PopCheckoutDraft draft) {
    return draft.supplier.trim().isNotEmpty &&
        draft.company.trim().isNotEmpty &&
        draft.warehouse.trim().isNotEmpty &&
        draft.postingDate.trim().isNotEmpty &&
        draft.dueDate.trim().isNotEmpty &&
        draft.currency.trim().isNotEmpty;
  }

  double _totalAmount(List<PopCartEntry> entries) {
    return entries.fold<double>(
      0,
      (double sum, PopCartEntry entry) => sum + entry.total,
    );
  }

  Future<PopCheckoutDraft?> _openInformationSheet(
    PopCheckoutDraft initialDraft,
    List<PopCartEntry> cartEntries,
  ) async {
    return showModalBottomSheet<PopCheckoutDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PopInformationSheet(
        initialDraft: initialDraft,
        totalAmount: _totalAmount(cartEntries),
        title: 'User Information',
        submitLabel: 'Process To Payment',
      ),
    );
  }

  Future<void> _openPaymentSheet(
    PopCheckoutDraft checkoutDraft,
    List<PopCartEntry> cartEntries,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PopPaymentSheet(
        cartEntries: cartEntries,
        checkoutDraft: checkoutDraft,
      ),
    );
  }

  Future<void> _retrySubmit(PopCheckoutDraft checkoutDraft) async {
    final PopCheckoutFlowResult result = await ref
        .read(popCheckoutFlowControllerProvider)
        .retryPendingSubmit(checkoutDraft);
    if (!mounted) {
      return;
    }
    switch (result.type) {
      case PopCheckoutFlowResultType.success:
        context.showAppSuccess(
          'Purchase Invoice ${result.invoiceId} submitted successfully.',
        );
        context.go('/pop');
      case PopCheckoutFlowResultType.validationError:
        context.showAppError(
          result.message ?? 'No draft purchase invoice found.',
        );
      case PopCheckoutFlowResultType.failure:
        context.showAppRetryFailure(
          result.failure ?? const ValidationFailure(message: 'Submit failed.'),
          onRetry: () => _retrySubmit(checkoutDraft),
        );
      case PopCheckoutFlowResultType.draftCreatedPendingSubmit:
        context.showAppRetryError(
          result.message ?? 'Draft purchase invoice is waiting to submit.',
          onRetry: () => _retrySubmit(checkoutDraft),
        );
    }
  }

  Future<void> _startCheckout(
    PopCheckoutDraft checkoutDraft,
    List<PopCartEntry> cartEntries,
  ) async {
    PopCheckoutDraft effectiveDraft = checkoutDraft;
    if (!_hasRequiredCheckoutInfo(effectiveDraft)) {
      final PopCheckoutDraft? updatedDraft = await _openInformationSheet(
        effectiveDraft,
        cartEntries,
      );
      if (!mounted || updatedDraft == null) {
        return;
      }
      effectiveDraft = updatedDraft;
      if (!_hasRequiredCheckoutInfo(effectiveDraft)) {
        return;
      }
    }
    await _openPaymentSheet(effectiveDraft, cartEntries);
  }

  @override
  Widget build(BuildContext context) {
    final List<PopCartEntry> cartEntries = ref.watch(popCartControllerProvider);
    final PopCheckoutDraft checkoutDraft = ref.watch(popCheckoutDraftProvider);
    final PopCartController controller = ref.read(
      popCartControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final String baseUrl = session?.baseUrl.trim() ?? '';
    final double total = _totalAmount(cartEntries);
    final String totalText = NumberDisplay.amount(total);
    final String displayTotal = checkoutDraft.currency.trim().isEmpty
        ? totalText
        : '${checkoutDraft.currency} $totalText';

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
              const Expanded(
                child: Text(
                  'Cart',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: cartEntries.isEmpty
              ? const Center(child: Text('Cart is empty. Add items from POP.'))
              : IgnorePointer(
                  ignoring: _footerActionInProgress,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    children: <Widget>[
                      ...cartEntries.map(
                        (PopCartEntry entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Dismissible(
                            key: ValueKey<String>('pop-cart-entry-${entry.id}'),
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
                            child: PopCartLineTile(
                              entry: entry,
                              currencyCode: checkoutDraft.currency.trim(),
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
                                    PopCheckoutStatus.submitFailed
                                ? 'Purchase Invoice submit did not finish.'
                                : 'Draft Purchase Invoice is waiting to submit.',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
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
                              onPressed: _footerActionInProgress
                                  ? null
                                  : () => _runFooterAction(
                                      _PopCartFooterAction.retry,
                                      () => _retrySubmit(checkoutDraft),
                                    ),
                              child:
                                  _busyFooterAction ==
                                      _PopCartFooterAction.retry
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : const Text('Retry Submit'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Total: $displayTotal',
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
                            _PopCartFooterAction.clear,
                            () async {
                              await controller.clear();
                              await ref
                                  .read(popCheckoutDraftProvider.notifier)
                                  .clear();
                            },
                          ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _busyFooterAction == _PopCartFooterAction.clear
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : const Text('Clear Cart'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _footerActionInProgress
                        ? null
                        : checkoutDraft.hasPendingSubmit
                        ? () => _runFooterAction(
                            _PopCartFooterAction.retry,
                            () => _retrySubmit(checkoutDraft),
                          )
                        : () => _runFooterAction(
                            _PopCartFooterAction.checkout,
                            () => _startCheckout(checkoutDraft, cartEntries),
                          ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child:
                        (_busyFooterAction == _PopCartFooterAction.checkout ||
                            _busyFooterAction == _PopCartFooterAction.retry)
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : Text(
                            checkoutDraft.hasPendingSubmit
                                ? 'Retry Submit'
                                : 'Check Out',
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

enum _PopCartFooterAction { clear, checkout, retry }
