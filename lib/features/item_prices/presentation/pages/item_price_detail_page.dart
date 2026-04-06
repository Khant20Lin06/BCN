import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/item_price_entity.dart';
import '../controllers/item_prices_controller.dart';

class ItemPriceDetailPage extends ConsumerWidget {
  const ItemPriceDetailPage({super.key, required this.itemPriceId});

  final String itemPriceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.itemPrices,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.itemPrices,
      PermissionAction.delete,
    );

    final AsyncValue<ItemPriceEntity> itemPriceAsync = ref.watch(
      itemPriceDetailProvider(itemPriceId),
    );

    return itemPriceAsync.when(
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
                      ref.invalidate(itemPriceDetailProvider(itemPriceId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (ItemPriceEntity itemPrice) {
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
                  const Expanded(
                    child: Text(
                      'Item Price Detail',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (canWrite)
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final bool? changed = await context.push<bool>(
                          '/item-prices/${Uri.encodeComponent(itemPrice.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(itemPriceDetailProvider(itemPrice.id));
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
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
                    _ReadOnlyField(label: 'ID', value: itemPrice.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Item Code',
                      value: itemPrice.itemCode,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: 'Name', value: itemPrice.itemName),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: 'UOM', value: itemPrice.uom),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Price List',
                      value: itemPrice.priceList,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Currency',
                      value: itemPrice.currency,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Valid From',
                      value: AppDateFormat.formatDisplayDate(
                        itemPrice.validFrom,
                        fallback: '-',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Rate',
                      value: NumberDisplay.amount(itemPrice.priceListRate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Creation',
                      value: _formatDateTime(itemPrice.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Modified',
                      value: _formatDateTime(itemPrice.modified),
                    ),
                    const SizedBox(height: 20),
                    if (canDelete)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, itemPrice),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: const Text('Delete Item Price'),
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

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ItemPriceEntity itemPrice,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Item Price'),
          content: Text('Delete ${itemPrice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final failure = await ref
        .read(itemPricesControllerProvider.notifier)
        .deleteItemPrice(itemPrice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Item price deleted.');
    } else {
      context.showAppFailure(failure);
    }

    if (failure == null && context.mounted) {
      context.pop();
    }
  }

  String _formatDateTime(DateTime? value) {
    return AppDateFormat.formatDisplayDateTime(value, fallback: '-');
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
