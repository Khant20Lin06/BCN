import 'package:flutter/material.dart';

import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../items/domain/entities/item_entity.dart';

class PosItemTile extends StatelessWidget {
  const PosItemTile({
    super.key,
    required this.item,
    required this.baseUrl,
    required this.cartQuantity,
    required this.onAddTap,
  });

  final ItemEntity item;
  final String baseUrl;
  final double cartQuantity;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String imageUrl = _resolveImageUrl(item.image);
    final String qtyText = NumberDisplay.integer(item.stockQty);
    final String priceText = NumberDisplay.amount(item.standardRate);
    final String currencyCode = (item.currency ?? '').trim();
    final String displayPrice = priceText == '-'
        ? priceText
        : currencyCode.isEmpty
        ? priceText
        : '$currencyCode $priceText';

    return InkWell(
      onTap: null,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.48,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              clipBehavior: Clip.antiAlias,
              child: imageUrl.isEmpty
                  ? const Icon(Icons.inventory_2_outlined, size: 28)
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.inventory_2_outlined, size: 28),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.itemName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.qtyLabel.toUpperCase()}: $qtyText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          displayPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: onAddTap,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.addLabel),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(84, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (cartQuantity > 0) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    l10n.posInCartLabel(NumberDisplay.decimal(cartQuantity)),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _resolveImageUrl(String? value) {
    final String normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return '';
    }
    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      return normalized;
    }
    if (baseUrl.trim().isEmpty) {
      return '';
    }
    return '${baseUrl.trim()}$normalized';
  }
}
