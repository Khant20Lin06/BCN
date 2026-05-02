import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/item_uom_row.dart';
import '../controllers/items_controller.dart';

class ItemDetailPage extends ConsumerStatefulWidget {
  const ItemDetailPage({
    super.key,
    required this.itemId,
    this.embedded = false,
  });

  final String itemId;
  final bool embedded;

  @override
  ConsumerState<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends ConsumerState<ItemDetailPage> {
  DoctypeLiveRefreshBinding? _liveRefreshBinding;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachLiveRefreshBinding();
    });
  }

  @override
  void didUpdateWidget(covariant ItemDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemId == widget.itemId) {
      return;
    }
    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachLiveRefreshBinding();
    });
  }

  @override
  void dispose() {
    _liveRefreshBinding?.dispose();
    super.dispose();
  }

  Future<void> _attachLiveRefreshBinding() async {
    if (!mounted) {
      return;
    }
    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = DoctypeLiveRefreshBinding(
      ref: ref,
      session: ref.read(authControllerProvider).session,
      doctype: 'Item',
      onRefresh: _handleLiveRefresh,
    );
    await _liveRefreshBinding?.attach();
  }

  Future<void> _handleLiveRefresh() async {
    if (!mounted) {
      return;
    }
    ref.invalidate(itemDetailProvider(widget.itemId));
    ref.invalidate(itemHardDeleteVisibilityProvider(widget.itemId));
    await ref.read(itemsControllerProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final itemAsync = ref.watch(itemDetailProvider(widget.itemId));
    final itemsState = ref.watch(itemsControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.items,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.items,
      PermissionAction.delete,
    );

    return itemAsync.when(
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
                        ref.invalidate(itemDetailProvider(widget.itemId)),
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (item) {
        final hardDeleteVisibilityAsync = ref.watch(
          itemHardDeleteVisibilityProvider(item.id),
        );
        final bool hardDeleteBlockedByFailure = itemsState
            .hardDeleteBlockedItemIds
            .contains(item.id);
        final bool hardDeleteVisible =
            !hardDeleteBlockedByFailure &&
            hardDeleteVisibilityAsync.maybeWhen(
              data: (bool canHardDelete) => canHardDelete,
              orElse: () => false,
            );
        final String imageUrl = _resolveImageUrl(item.image, session?.baseUrl);
        final Widget content = SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (imageUrl.isNotEmpty) ...<Widget>[
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      imageUrl,
                      width: 128,
                      height: 128,
                      fit: BoxFit.cover,
                      errorBuilder: (_, error, stackTrace) => Container(
                        width: 128,
                        height: 128,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              _ReadOnlyField(
                label: l10n.itemCodeLabel,
                value: item.itemCode?.trim().isNotEmpty == true
                    ? item.itemCode!
                    : l10n.autoGeneratedLabel,
              ),
              const SizedBox(height: 14),
              _ReadOnlyField(label: l10n.itemNameLabel, value: item.itemName),
              const SizedBox(height: 14),
              _ReadOnlyField(
                label: 'Barcode',
                value: (item.barcode ?? '').trim().isEmpty
                    ? '-'
                    : item.barcode!.trim(),
              ),
              const SizedBox(height: 14),
              _ReadOnlyField(label: l10n.itemGroupLabel, value: item.itemGroup),
              const SizedBox(height: 14),
              _ReadOnlyField(
                label: l10n.brandLabel,
                value: (item.brand ?? '').trim().isEmpty
                    ? '-'
                    : item.brand!.trim(),
              ),
              const SizedBox(height: 14),
              _ReadOnlyField(label: l10n.uomLabel, value: item.stockUom),
              const SizedBox(height: 14),
              _ReadOnlySwitchField(
                label: l10n.trackBatchNumbersLabel,
                value: item.hasBatchNo,
              ),
              if (item.hasBatchNo) ...<Widget>[
                const SizedBox(height: 14),
                _ReadOnlySwitchField(
                  label: l10n.autoCreateNewBatchLabel,
                  value: item.createNewBatch,
                ),
              ],
              const SizedBox(height: 14),
              _ReadOnlySwitchField(
                label: l10n.trackSerialNumbersLabel,
                value: item.hasSerialNo,
              ),
              const SizedBox(height: 14),
              _ReadOnlySwitchField(
                label: l10n.trackExpiryLabel,
                value: item.hasExpiryDate,
              ),
              const SizedBox(height: 14),
              _ReadOnlyField(
                label: l10n.shelfLifeDaysLabel,
                value: item.shelfLifeInDays?.toString() ?? '-',
              ),
              const SizedBox(height: 14),
              _ReadOnlyUomRowsField(
                rows: item.uomRows,
                label: l10n.multiUomLabel,
              ),
              const SizedBox(height: 14),
              _ReadOnlyField(
                label: l10n.qtyStockLabel,
                value: item.stockQty?.toStringAsFixed(2) ?? '-',
              ),
              const SizedBox(height: 14),
              _ReadOnlyField(
                label: l10n.valuationRateLabel,
                value: item.valuationRate?.toString() ?? '-',
              ),
              const SizedBox(height: 14),
              _ReadOnlyField(
                label: l10n.standardRateLabel,
                value: item.standardRate?.toString() ?? '-',
              ),
              const SizedBox(height: 14),
              _ReadOnlySwitchField(
                label: l10n.disabledLabel,
                value: item.disabled,
              ),
              const SizedBox(height: 20),
              if (canWrite || canDelete) ...<Widget>[
                Row(
                  children: <Widget>[
                    if (canWrite)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openEditForm(context, ref),
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(l10n.editLabel),
                        ),
                      ),
                    if (canWrite && canDelete) const SizedBox(width: 12),
                    if (canDelete)
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _confirmSoftDelete(context, ref, item.id),
                          icon: const Icon(Icons.block_outlined),
                          label: Text(l10n.disabledLabel),
                        ),
                      ),
                  ],
                ),
                if (canDelete && hardDeleteVisible) const SizedBox(height: 12),
                if (canDelete && hardDeleteVisible)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () =>
                          _confirmHardDelete(context, ref, item.id),
                      icon: const Icon(Icons.delete_forever_rounded),
                      label: Text(l10n.hardDeleteLabel),
                    ),
                  ),
              ] else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l10n.itemReadOnlyPermissionMessage,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
            ],
          ),
        );

        if (widget.embedded) {
          return content;
        }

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
                  Text(
                    l10n.detailTitle(l10n.itemLabel),
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            Expanded(child: content),
          ],
        );
      },
    );
  }

  String _resolveImageUrl(String? path, String? baseUrl) {
    final String normalized = (path ?? '').trim();
    if (normalized.isEmpty) {
      return '';
    }
    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      return normalized;
    }
    final String resolvedBaseUrl = (baseUrl ?? '').trim();
    if (resolvedBaseUrl.isEmpty) {
      return '';
    }
    return '$resolvedBaseUrl$normalized';
  }

  Future<void> _openEditForm(BuildContext context, WidgetRef ref) async {
    final bool? didUpdate = await context.push<bool>('/items/${widget.itemId}/edit');
    if (didUpdate != true || !context.mounted) {
      return;
    }

    ref.invalidate(itemDetailProvider(widget.itemId));
    await ref.read(itemsControllerProvider.notifier).refresh();
  }

  Future<void> _confirmSoftDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.setItemInactiveTitle),
          content: Text(l10n.setItemInactiveConfirmationMessage),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.confirmLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final Failure? failure = await ref
        .read(itemsControllerProvider.notifier)
        .softDelete(id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.itemDisabledMessage);
    } else {
      context.showAppFailure(failure);
    }

    ref.invalidate(itemDetailProvider(id));
    if (!widget.embedded) {
      await ref.read(itemsControllerProvider.notifier).refresh();
      if (context.mounted) {
        context.pop();
      }
    }
  }

  Future<void> _confirmHardDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.hardDeleteItemTitle),
          content: Text(l10n.hardDeleteItemConfirmationMessage),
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
        .read(itemsControllerProvider.notifier)
        .hardDelete(id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.deletedSuccessfullyMessage(l10n.itemLabel));
      ref.invalidate(itemDetailProvider(id));
      ref.invalidate(itemHardDeleteVisibilityProvider(id));
      await ref.read(itemsControllerProvider.notifier).refresh();
      if (!widget.embedded && context.mounted) {
        context.pop();
      }
      return;
    }

    context.showAppFailure(failure);
    ref.invalidate(itemHardDeleteVisibilityProvider(id));
  }

}

class _ReadOnlyUomRowsField extends StatelessWidget {
  const _ReadOnlyUomRowsField({
    required this.rows,
    required this.label,
  });

  final List<ItemUomRow> rows;
  final String label;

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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.35,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: rows.isEmpty
              ? const Text('-')
              : Column(
                  children: rows
                      .map(
                        (ItemUomRow row) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  row.uom,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                row.conversionFactor.toString(),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
        ),
      ],
    );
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
          child: Text(
            value.isEmpty ? '-' : value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ReadOnlySwitchField extends StatelessWidget {
  const _ReadOnlySwitchField({required this.label, required this.value});

  final String label;
  final bool value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.35,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          IgnorePointer(
            child: Switch.adaptive(value: value, onChanged: (_) {}),
          ),
        ],
      ),
    );
  }
}
