import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/expense_entry_entity.dart';
import '../controllers/expense_entries_controller.dart';
import '../state/expense_entries_state.dart';

class ExpenseEntriesPage extends ConsumerStatefulWidget {
  const ExpenseEntriesPage({super.key});

  @override
  ConsumerState<ExpenseEntriesPage> createState() => _ExpenseEntriesPageState();
}

class _ExpenseEntriesPageState extends ConsumerState<ExpenseEntriesPage> {
  static const int _pageSize = 10;
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  int _visibleCount = _pageSize;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(expenseEntriesControllerProvider.notifier).loadEntries();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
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
    if (_isLoadingMore) {
      return;
    }
    final int totalCount = ref
        .read(expenseEntriesControllerProvider)
        .visibleItems
        .length;
    if (_visibleCount >= totalCount) {
      return;
    }
    _isLoadingMore = true;
    try {
      setState(() {
        _visibleCount += _pageSize;
      });
    } finally {
      _isLoadingMore = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ExpenseEntriesState state = ref.watch(expenseEntriesControllerProvider);
    final ExpenseEntriesController controller = ref.read(
      expenseEntriesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.write,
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
              const Expanded(
                child: Text(
                  'Expense Entries',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: _openCreate,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add'),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: (String value) {
              setState(() {
                _visibleCount = _pageSize;
              });
              controller.onSearchChanged(value);
            },
            hintText: 'Search by ID or entry date...',
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildBody(
            context,
            state,
            canRead: canRead,
            canWrite: canWrite,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    ExpenseEntriesState state, {
    required bool canRead,
    required bool canWrite,
  }) {
    final ExpenseEntriesController controller = ref.read(
      expenseEntriesControllerProvider.notifier,
    );

    if (!canRead) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'You do not have permission to view expense entries.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (state.status == ExpenseEntriesStatus.loading &&
        state.visibleItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == ExpenseEntriesStatus.error &&
        state.visibleItems.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? 'Failed to load expense entries.',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(state.errorMessage ?? 'Failed to load expense entries.'),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: controller.loadEntries,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.visibleItems.isEmpty) {
      final String message = state.search.trim().isNotEmpty
          ? 'No expense entries match the current search.'
          : 'No expense entries found.';
      return RefreshIndicator(
        onRefresh: controller.loadEntries,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            const SizedBox(height: 80),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    final List<ExpenseEntryEntity> pageItems = state.visibleItems
        .take(_visibleCount)
        .toList(growable: false);

    return RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _visibleCount = _pageSize;
        });
        await controller.loadEntries();
      },
      child: ListView(
        controller: _scrollController,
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
                const _ExpenseEntryTableHeader(),
                ...List<Widget>.generate(pageItems.length, (int index) {
                  final ExpenseEntryEntity item = pageItems[index];
                  return Column(
                    children: <Widget>[
                      _ExpenseEntryListRow(
                        item: item,
                        canRead: canRead,
                        canWrite: canWrite && item.isDraft,
                        onTap: () => _openEntry(item, canWrite: canWrite),
                        onAction: (String action) => _onAction(
                          action,
                          item,
                          canRead: canRead,
                          canWrite: canWrite && item.isDraft,
                        ),
                      ),
                      if (index != pageItems.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Theme.of(context).colorScheme.outlineVariant
                              .withValues(alpha: 0.75),
                        ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreate() async {
    final Object? result = await context.push('/expenses');
    if (result == true && mounted) {
      await ref.read(expenseEntriesControllerProvider.notifier).loadEntries();
    }
  }

  Future<void> _openEntry(
    ExpenseEntryEntity item, {
    required bool canWrite,
  }) async {
    final bool editable = item.isDraft && canWrite;
    final String route = editable
        ? '/expenses/${Uri.encodeComponent(item.id)}/edit'
        : '/expenses/${Uri.encodeComponent(item.id)}';
    final Object? result = await context.push(route);
    if (result == true && mounted) {
      await ref.read(expenseEntriesControllerProvider.notifier).loadEntries();
    }
  }

  Future<void> _onAction(
    String action,
    ExpenseEntryEntity item, {
    required bool canRead,
    required bool canWrite,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          await _openEntry(item, canWrite: false);
        }
        return;
      case 'edit':
        if (canWrite) {
          await _openEntry(item, canWrite: true);
        }
        return;
    }
  }
}

class _ExpenseEntryTableHeader extends StatelessWidget {
  const _ExpenseEntryTableHeader();

  @override
  Widget build(BuildContext context) {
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
          Expanded(flex: 5, child: Text('ID', style: headerStyle)),
          Expanded(flex: 3, child: Text('Status', style: headerStyle)),
          Expanded(flex: 3, child: Text('Entry Date', style: headerStyle)),
          const SizedBox(width: 36),
        ],
      ),
    );
  }
}

class _ExpenseEntryListRow extends StatelessWidget {
  const _ExpenseEntryListRow({
    required this.item,
    required this.canRead,
    required this.canWrite,
    required this.onTap,
    required this.onAction,
  });

  final ExpenseEntryEntity item;
  final bool canRead;
  final bool canWrite;
  final VoidCallback onTap;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _StatusTone tone = _resolveStatusTone(theme, item.status);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Text(
                item.id,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tone.background,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.status,
                    style: theme.textTheme.labelMedium!.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tone.foreground,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                item.entryDate,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium!.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 32,
              child: _ExpenseEntryActionButton(
                canRead: canRead,
                canWrite: canWrite,
                onAction: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _StatusTone _resolveStatusTone(ThemeData theme, String status) {
    final String normalized = status.trim().toLowerCase();
    if (normalized.contains('submit') || normalized.contains('paid')) {
      return const _StatusTone(
        background: Color(0xFFE8F3FF),
        foreground: Color(0xFF1976D2),
      );
    }
    if (normalized.contains('cancel')) {
      return _StatusTone(
        background: theme.colorScheme.errorContainer,
        foreground: theme.colorScheme.onErrorContainer,
      );
    }
    return _StatusTone(
      background: theme.colorScheme.secondaryContainer,
      foreground: theme.colorScheme.onSecondaryContainer,
    );
  }
}

class _ExpenseEntryActionButton extends StatelessWidget {
  const _ExpenseEntryActionButton({
    required this.canRead,
    required this.canWrite,
    required this.onAction,
  });

  final bool canRead;
  final bool canWrite;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final List<PopupMenuEntry<String>> entries = <PopupMenuEntry<String>>[];
    if (canRead) {
      entries.add(
        const PopupMenuItem<String>(value: 'view', child: Text('View')),
      );
    }
    if (canWrite) {
      entries.add(
        const PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
      );
    }

    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      onSelected: onAction,
      itemBuilder: (BuildContext context) => entries,
      icon: Icon(
        Icons.more_vert_rounded,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _StatusTone {
  const _StatusTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}
