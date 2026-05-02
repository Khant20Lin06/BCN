import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';
import '../state/purchase_invoices_state.dart';
import '../widgets/purchase_invoice_payment_sheet.dart';

class PurchaseInvoiceListPage extends ConsumerStatefulWidget {
  const PurchaseInvoiceListPage({super.key});

  @override
  ConsumerState<PurchaseInvoiceListPage> createState() =>
      _PurchaseInvoiceListPageState();
}

class _PurchaseInvoiceListPageState
    extends ConsumerState<PurchaseInvoiceListPage> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  DoctypeLiveRefreshBinding? _liveRefreshBinding;
  bool _idlePrefetchScheduled = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(purchaseInvoicesControllerProvider.notifier)
          .loadPurchaseInvoices();
      _scheduleIdleItemPrefetch();
      _liveRefreshBinding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: ref.read(authControllerProvider).session,
        doctype: 'Purchase Invoice',
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await ref
              .read(purchaseInvoicesControllerProvider.notifier)
              .loadPurchaseInvoices();
        },
      );
      unawaited(_liveRefreshBinding?.attach());
    });
  }

  void _scheduleIdleItemPrefetch() {
    if (_idlePrefetchScheduled) {
      return;
    }
    _idlePrefetchScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 900), () async {
      if (!mounted) {
        return;
      }
      await ref
          .read(purchaseInvoicesControllerProvider.notifier)
          .prefetchItemOptions();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _liveRefreshBinding?.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final double threshold = _scrollController.position.maxScrollExtent - 160;
    if (_scrollController.position.pixels >= threshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    await ref
        .read(purchaseInvoicesControllerProvider.notifier)
        .loadMorePurchaseInvoices();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final PurchaseInvoicesState state = ref.watch(
      purchaseInvoicesControllerProvider,
    );
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.delete,
    );
    final bool canSubmit = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.submit,
    );
    final bool canCancel = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.cancel,
    );
    final bool canAmend = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.amend,
    );

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.purchaseInvoicesLabel,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/purchase-invoices/new'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.addLabel),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: (String value) {
              controller.onSearchChanged(value);
            },
            hintText: l10n.searchPurchaseInvoicesHint,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildBody(
            context,
            state,
            canRead: canRead,
            canCreate: canCreate,
            canWrite: canWrite,
            canDelete: canDelete,
            canSubmit: canSubmit,
            canCancel: canCancel,
            canAmend: canAmend,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    PurchaseInvoicesState state, {
    required bool canRead,
    required bool canCreate,
    required bool canWrite,
    required bool canDelete,
    required bool canSubmit,
    required bool canCancel,
    required bool canAmend,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );

    if (state.status == PurchaseInvoicesStatus.loading &&
        state.purchaseInvoices.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == PurchaseInvoicesStatus.error &&
        state.purchaseInvoices.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? l10n.failedToLoadPurchaseInvoicesMessage,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  state.errorMessage ?? l10n.failedToLoadPurchaseInvoicesMessage,
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: controller.loadPurchaseInvoices,
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.purchaseInvoices.isEmpty) {
      final String message = state.hasActiveFilters
          ? l10n.noPurchaseInvoicesMatchSearchMessage
          : l10n.noPurchaseInvoicesFoundMessage;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    final List<PurchaseInvoiceEntity> pageItems = state.purchaseInvoices;

    return RefreshIndicator(
      onRefresh: () async {
        await controller.loadPurchaseInvoices();
        _scheduleIdleItemPrefetch();
      },
      child: ListView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              children: <Widget>[
                const _PurchaseInvoiceTableHeader(),
                ...List<Widget>.generate(pageItems.length, (
                  int index,
                ) {
                  final PurchaseInvoiceEntity invoice = pageItems[index];
                  return Column(
                    children: <Widget>[
                      _PurchaseInvoiceListRow(
                        purchaseInvoice: invoice,
                        canRead: canRead,
                        canWrite: canWrite && invoice.isDraft,
                        canDelete: canDelete && invoice.canDeleteDirectly,
                        canSubmit: canSubmit && invoice.isDraft,
                        canCancel: canCancel && invoice.isSubmitted,
                        canAmend:
                            canCreate && canAmend && invoice.isCancelled,
                        canReturn: canCreate && invoice.canCreateReturn,
                        canPay: canCreate && invoice.canPayNow,
                        onTap: canRead
                            ? () => context.push(
                                '/purchase-invoices/${Uri.encodeComponent(invoice.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          invoice,
                          canRead: canRead,
                          canCreate: canCreate,
                          canWrite: canWrite,
                          canDelete: canDelete,
                          canSubmit: canSubmit,
                          canCancel: canCancel,
                          canAmend: canAmend,
                        ),
                      ),
                      if (index != pageItems.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Theme.of(
                            context,
                          ).colorScheme.outlineVariant.withValues(alpha: 0.75),
                        ),
                    ],
                  );
                }),
              ],
            ),
          ),
          if (state.isLoadingMore)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    String action,
    PurchaseInvoiceEntity purchaseInvoice, {
    required bool canRead,
    required bool canCreate,
    required bool canWrite,
    required bool canDelete,
    required bool canSubmit,
    required bool canCancel,
    required bool canAmend,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push(
            '/purchase-invoices/${Uri.encodeComponent(purchaseInvoice.id)}',
          );
        }
        return;
      case 'edit':
        if (canWrite && purchaseInvoice.isDraft) {
          context.push(
            '/purchase-invoices/${Uri.encodeComponent(purchaseInvoice.id)}/edit',
          );
        }
        return;
      case 'submit':
        if (canSubmit && purchaseInvoice.isDraft) {
          await _confirmSubmit(context, purchaseInvoice);
        }
        return;
      case 'cancel':
        if (canCancel && purchaseInvoice.isSubmitted) {
          await _confirmCancel(context, purchaseInvoice);
        }
        return;
      case 'amend':
        if (canCreate && canAmend && purchaseInvoice.isCancelled) {
          context.push('/purchase-invoices/new', extra: purchaseInvoice.id);
        }
        return;
      case 'return':
        if (canCreate && purchaseInvoice.canCreateReturn) {
          context.push(
            '/purchase-invoices/new',
            extra: <String, String>{
              'returnAgainstInvoiceId': purchaseInvoice.id,
            },
          );
        }
        return;
      case 'payment':
        if (canCreate && purchaseInvoice.canPayNow) {
          await _openPaymentSheet(context, purchaseInvoice);
        }
        return;
      case 'delete':
        if (canDelete && purchaseInvoice.canDeleteDirectly) {
          await _confirmDelete(context, purchaseInvoice);
        }
        return;
    }
  }

  Future<void> _openPaymentSheet(
    BuildContext context,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PurchaseInvoicePaymentSheet(
        purchaseInvoice: purchaseInvoice,
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!purchaseInvoice.canDeleteDirectly) {
      context.showAppError(
        l10n.submittedPurchaseInvoicesMustBeCancelledBeforeDeletionMessage,
      );
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.purchaseInvoiceLabel)),
          content: Text(l10n.deleteConfirmationMessage(purchaseInvoice.id)),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.deleteLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final failure = await ref
        .read(purchaseInvoicesControllerProvider.notifier)
        .deletePurchaseInvoice(purchaseInvoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.purchaseInvoiceDeletedMessage);
    } else {
      context.showAppFailure(l10n.localizedPurchaseInvoiceFailure(failure));
    }
  }

  Future<void> _confirmSubmit(
    BuildContext context,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('${l10n.submitLabel} ${l10n.purchaseInvoiceLabel}'),
          content: Text('${l10n.submitLabel} ${purchaseInvoice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.submitLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final failure = await ref
        .read(purchaseInvoicesControllerProvider.notifier)
        .submitPurchaseInvoice(purchaseInvoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.purchaseInvoiceSubmittedMessage);
    } else {
      context.showAppFailure(l10n.localizedPurchaseInvoiceFailure(failure));
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.cancelInvoiceLabel),
          content: Text('${l10n.cancelInvoiceLabel} ${purchaseInvoice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.keepSubmittedLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.cancelInvoiceLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final failure = await ref
        .read(purchaseInvoicesControllerProvider.notifier)
        .cancelPurchaseInvoice(purchaseInvoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.purchaseInvoiceCancelledMessage);
    } else {
      context.showAppFailure(l10n.localizedPurchaseInvoiceFailure(failure));
    }
  }
}

class _PurchaseInvoiceTableHeader extends StatelessWidget {
  const _PurchaseInvoiceTableHeader();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final TextStyle headerStyle = theme.textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w800,
      color: theme.colorScheme.onSecondaryContainer,
      letterSpacing: 0.2,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(flex: 4, child: Text(l10n.supplierLabel, style: headerStyle)),
          Expanded(flex: 3, child: Text(l10n.amountLabel, style: headerStyle)),
          Expanded(flex: 2, child: Text(l10n.statusLabel, style: headerStyle)),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _PurchaseInvoiceListRow extends StatelessWidget {
  const _PurchaseInvoiceListRow({
    required this.purchaseInvoice,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.canSubmit,
    required this.canCancel,
    required this.canAmend,
    required this.canReturn,
    required this.canPay,
    required this.onAction,
    this.onTap,
  });

  final PurchaseInvoiceEntity purchaseInvoice;
  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final bool canSubmit;
  final bool canCancel;
  final bool canAmend;
  final bool canReturn;
  final bool canPay;
  final VoidCallback? onTap;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 4,
              child: _ColumnText(
                title: purchaseInvoice.supplier,
                subtitle: purchaseInvoice.company,
              ),
            ),
            Expanded(
              flex: 3,
              child: _ColumnText(
                title:
                    '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.grandTotal)}',
                subtitle: purchaseInvoice.warehouse.isEmpty
                    ? '-'
                    : purchaseInvoice.warehouse,
                titleStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.topLeft,
                child: _PurchaseInvoiceStatusChip(
                  status: purchaseInvoice.statusLabel,
                  textStyle: theme.textTheme.labelMedium,
                ),
              ),
            ),
            SizedBox(
              width: 32,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                itemBuilder: (BuildContext context) {
                  return <PopupMenuEntry<String>>[
                    if (canRead)
                      PopupMenuItem<String>(
                        value: 'view',
                        child: Text(l10n.viewLabel),
                      ),
                    if (canWrite)
                      PopupMenuItem<String>(
                        value: 'edit',
                        child: Text(l10n.editLabel),
                      ),
                    if (canSubmit)
                      PopupMenuItem<String>(
                        value: 'submit',
                        child: Text(l10n.submitLabel),
                      ),
                    if (canCancel)
                      PopupMenuItem<String>(
                        value: 'cancel',
                        child: Text(l10n.cancelLabel),
                      ),
                    if (canAmend)
                      PopupMenuItem<String>(
                        value: 'amend',
                        child: Text(l10n.amendLabel),
                      ),
                    if (canReturn)
                      PopupMenuItem<String>(
                        value: 'return',
                        child: Text(l10n.returnLabel),
                      ),
                    if (canPay)
                      PopupMenuItem<String>(
                        value: 'payment',
                        child: Text(l10n.paymentLabel),
                      ),
                    if (canDelete)
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Text(l10n.deleteLabel),
                      ),
                  ];
                },
                onSelected: onAction,
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}

class _PurchaseInvoiceStatusChip extends StatelessWidget {
  const _PurchaseInvoiceStatusChip({
    required this.status,
    this.textStyle,
  });

  final String status;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final _StatusTone tone = _resolveStatusTone(theme, status);
    final String label = status.trim().isEmpty ? l10n.draftLabel : status.trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: (textStyle ?? theme.textTheme.labelSmall)?.copyWith(
          color: tone.foreground,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  _StatusTone _resolveStatusTone(ThemeData theme, String status) {
    final String normalized = status.trim().toLowerCase();
    if (normalized.contains('paid') || normalized.contains('submit')) {
      return const _StatusTone(
        background: Color(0xFFDFF6E8),
        foreground: Color(0xFF136C3E),
      );
    }
    if (normalized.contains('cancel') || normalized.contains('overdue')) {
      return const _StatusTone(
        background: Color(0xFFFBE4E2),
        foreground: Color(0xFFB03A2E),
      );
    }
    if (normalized.contains('unpaid') || normalized.contains('pending')) {
      return const _StatusTone(
        background: Color(0xFFFFF0D9),
        foreground: Color(0xFF9A5A00),
      );
    }
    return _StatusTone(
      background: theme.colorScheme.secondaryContainer,
      foreground: theme.colorScheme.onSecondaryContainer,
    );
  }
}

class _StatusTone {
  const _StatusTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

class _ColumnText extends StatelessWidget {
  const _ColumnText({
    required this.title,
    required this.subtitle,
    this.titleStyle,
  });

  final String title;
  final String subtitle;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title.trim().isEmpty ? '-' : title.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                titleStyle ??
                theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle.trim().isEmpty ? '-' : subtitle.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
