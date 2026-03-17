import 'dart:math' as math;

import 'package:flutter/material.dart';

class AppPaginationHelper {
  const AppPaginationHelper._();

  static int totalPages(int totalItems, int pageSize) {
    if (totalItems <= 0 || pageSize <= 0) {
      return 1;
    }
    return (totalItems / pageSize).ceil();
  }

  static int clampPage(int currentPage, int totalPages) {
    if (totalPages <= 0) {
      return 1;
    }
    return currentPage.clamp(1, totalPages);
  }

  static List<T> pageItems<T>(List<T> items, int currentPage, int pageSize) {
    if (items.isEmpty || pageSize <= 0) {
      return <T>[];
    }
    final int totalPages = AppPaginationHelper.totalPages(items.length, pageSize);
    final int safePage = AppPaginationHelper.clampPage(currentPage, totalPages);
    final int start = (safePage - 1) * pageSize;
    final int end = math.min(start + pageSize, items.length);
    return items.sublist(start, end);
  }

  static String rangeLabel({
    required int currentPage,
    required int pageSize,
    required int totalItems,
    String suffix = '',
  }) {
    if (totalItems <= 0) {
      return '0 items';
    }
    final int totalPages = AppPaginationHelper.totalPages(totalItems, pageSize);
    final int safePage = AppPaginationHelper.clampPage(currentPage, totalPages);
    final int start = ((safePage - 1) * pageSize) + 1;
    final int end = math.min(safePage * pageSize, totalItems);
    final String totalText = suffix.isEmpty ? '$totalItems' : '$totalItems$suffix';
    return '$start-$end of $totalText';
  }
}

class AppPaginationBar extends StatelessWidget {
  const AppPaginationBar({
    super.key,
    required this.currentPage,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    required this.summaryText,
    this.pageLabel,
  });

  final int currentPage;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final String summaryText;
  final String? pageLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              summaryText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (pageLabel != null) ...<Widget>[
            Text(
              pageLabel!,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 10),
          ],
          OutlinedButton.icon(
            onPressed: canGoPrevious ? onPrevious : null,
            icon: const Icon(Icons.chevron_left_rounded),
            label: const Text('Prev'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: canGoNext ? onNext : null,
            icon: const Icon(Icons.chevron_right_rounded),
            label: const Text('Next'),
          ),
        ],
      ),
    );
  }
}
