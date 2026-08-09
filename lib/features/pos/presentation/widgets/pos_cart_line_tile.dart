import 'package:flutter/material.dart';

import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../domain/entities/pos_cart_models.dart';

class PosCartLineTile extends StatelessWidget {
  const PosCartLineTile({
    super.key,
    required this.entry,
    required this.baseUrl,
    required this.onIncrease,
    required this.onDecrease,
  });

  final PosCartEntry entry;
  final String baseUrl;
  final Future<void> Function() onIncrease;
  final Future<void> Function() onDecrease;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ItemEntity item = entry.item;
    final String imageUrl = _resolveImageUrl(item.image);
    final String priceText = NumberDisplay.amount(entry.price);
    final String subtotalText = NumberDisplay.amount(entry.total);
    final String currencyCode = (item.currency ?? '').trim();
    final String expiryDisplay = AppDateFormat.formatDisplayDate(
      AppDateFormat.parseFlexibleDate(entry.expiryDate),
    );
    final List<String> meta = <String>[
      if (entry.uom.trim().isNotEmpty) '${l10n.uomLabel} ${entry.uom.trim()}',
      if (entry.batchNo.trim().isNotEmpty)
        '${l10n.batchLabel} ${entry.batchNo.trim()}',
      if (entry.serialNo.trim().isNotEmpty)
        '${l10n.serialLabel} ${entry.serialNo.trim()}',
      if (expiryDisplay.isNotEmpty)
        '${l10n.expiryDateLabel} $expiryDisplay',
    ];

    String money(String value) =>
        currencyCode.isEmpty || value == '-' ? value : '$currencyCode $value';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.45,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl.isEmpty
                ? const Icon(Icons.inventory_2_outlined, size: 24)
                : Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.inventory_2_outlined, size: 24),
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
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (meta.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    meta.join(' | '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                if (entry.hasDiscount) ...<Widget>[
                  Text(
                    '${l10n.unitPriceLabel}: ${money(NumberDisplay.amount(entry.originalPrice!))}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  Text(
                    '${money(priceText)} (${entry.discountPercentage!.toStringAsFixed(0)}% off)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ] else
                  Text(
                    '${l10n.unitPriceLabel}: ${money(priceText)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 3),
                Text(
                  '${l10n.subtotalLabel}: ${money(subtotalText)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if ((entry.stockWarning ?? '').trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer.withValues(
                        alpha: 0.52,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 16,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            entry.stockWarning!.trim(),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if ((entry.revalidationWarning ?? '').trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer.withValues(
                        alpha: 0.65,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            entry.revalidationWarning!.trim(),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.55,
              ),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  onPressed: onDecrease,
                  icon: const Icon(Icons.remove_rounded),
                  visualDensity: VisualDensity.compact,
                ),
                Text(
                  NumberDisplay.decimal(entry.qty),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                IconButton(
                  onPressed: onIncrease,
                  icon: const Icon(Icons.add_rounded),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ],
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
