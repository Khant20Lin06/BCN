import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/stock_taking_entity.dart';
import '../controllers/stock_taking_controller.dart';

class StockTakingDetailPage extends ConsumerWidget {
  const StockTakingDetailPage({super.key, required this.stockTakingId});

  static final NumberFormat _numberFormat = NumberFormat('#,##0.##');

  final String stockTakingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
      PermissionAction.delete,
    );
    final bool canSubmit = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
      PermissionAction.submit,
    );
    final bool canCancel = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
      PermissionAction.cancel,
    );

    final AsyncValue<StockTakingEntity> stockTakingAsync = ref.watch(
      stockTakingDetailProvider(stockTakingId),
    );

    return stockTakingAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) => AppLoadErrorReporter(
        message: error.toString(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(error.toString()),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(stockTakingDetailProvider(stockTakingId)),
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (StockTakingEntity stockTaking) {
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
                      l10n.detailTitle(l10n.stockTakingTitle),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (canWrite)
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final bool? changed = await context.push<bool>(
                          '/stock-taking/${Uri.encodeComponent(stockTaking.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(stockTakingDetailProvider(stockTaking.id));
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.editLabel),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _ReadOnlyField(label: l10n.idLabel, value: stockTaking.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.statusLabel,
                      value: _statusLabel(l10n, stockTaking),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.warehouseLabel,
                      value: stockTaking.warehouse,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.itemCodeLabel,
                      value: stockTaking.itemCode,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.uomLabel,
                      value: stockTaking.uom.trim().isEmpty ? '-' : stockTaking.uom,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.stockBalanceLabel,
                      value: _formatNumber(stockTaking.stockBalance),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.groundQtyLabel,
                      value: _formatNumber(stockTaking.groundQty),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.creationLabel,
                      value: AppDateFormat.formatDisplayDateTime(
                        stockTaking.creation,
                        fallback: '-',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.modifiedLabel,
                      value: AppDateFormat.formatDisplayDateTime(
                        stockTaking.modified,
                        fallback: '-',
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (stockTaking.isDraft && canSubmit) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _confirmSubmit(context, ref, stockTaking),
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: Text(l10n.stockTakingSubmitActionLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (stockTaking.isSubmitted && canCancel) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _confirmCancel(context, ref, stockTaking),
                          icon: const Icon(Icons.undo_rounded),
                          label: Text(l10n.stockTakingCancelActionLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canDelete)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _confirmDelete(context, ref, stockTaking),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: Text(l10n.deleteStockTakingTitle),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _statusLabel(AppLocalizations l10n, StockTakingEntity entity) {
    if (entity.isSubmitted) {
      return l10n.submittedLabel;
    }
    if (entity.isCancelled) {
      return l10n.cancelledLabel;
    }
    return l10n.draftLabel;
  }

  String _formatNumber(double? value) {
    if (value == null) {
      return '-';
    }
    return _numberFormat.format(value);
  }

  Future<void> _confirmSubmit(
    BuildContext context,
    WidgetRef ref,
    StockTakingEntity stockTaking,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!stockTaking.isDraft) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.stockTakingSubmitActionLabel),
          content: Text(l10n.stockTakingSubmitConfirmationMessage(stockTaking.id)),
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

    if (confirmed != true || !context.mounted) return;

    final Failure? failure = await ref
        .read(stockTakingControllerProvider)
        .submitStockTaking(stockTaking.id);
    if (!context.mounted) return;

    if (failure == null) {
      ref.invalidate(stockTakingDetailProvider(stockTaking.id));
      context.showAppSuccess(l10n.stockTakingSubmittedMessage);
    } else {
      context.showAppFailure(failure);
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    StockTakingEntity stockTaking,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!stockTaking.isSubmitted) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.stockTakingCancelActionLabel),
          content: Text(l10n.stockTakingCancelConfirmationMessage(stockTaking.id)),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.keepSubmittedLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.stockTakingCancelActionLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final Failure? failure = await ref
        .read(stockTakingControllerProvider)
        .cancelStockTaking(stockTaking.id);
    if (!context.mounted) return;

    if (failure == null) {
      ref.invalidate(stockTakingDetailProvider(stockTaking.id));
      context.showAppSuccess(l10n.stockTakingCancelledMessage);
    } else {
      context.showAppFailure(failure);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    StockTakingEntity stockTaking,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteStockTakingTitle),
          content: Text(
            l10n.deleteStockTakingConfirmationMessage(stockTaking.id),
          ),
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

    final Failure? failure = await ref
        .read(stockTakingControllerProvider)
        .deleteStockTaking(stockTaking.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.stockTakingDeletedMessage);
      context.pop(true);
      return;
    }

    context.showAppFailure(failure);
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.35,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Text(value.trim().isEmpty ? '-' : value.trim()),
        ),
      ],
    );
  }
}
