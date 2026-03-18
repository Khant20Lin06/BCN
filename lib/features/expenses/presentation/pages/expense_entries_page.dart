import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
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
  DoctypeLiveRefreshBinding? _liveRefreshBinding;
  int _visibleCount = _pageSize;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(expenseEntriesControllerProvider.notifier).loadEntries();
      _liveRefreshBinding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: ref.read(authControllerProvider).session,
        doctype: 'BCN Expense Entry',
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await ref.read(expenseEntriesControllerProvider.notifier).loadEntries();
        },
      );
      unawaited(_liveRefreshBinding?.attach());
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
    final bool canSubmit = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.submit,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.delete,
    );
    final bool canCancel = AppPermissionResolver.can(
      session,
      AppModule.expenseEntries,
      PermissionAction.cancel,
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
            canSubmit: canSubmit,
            canDelete: canDelete,
            canCancel: canCancel,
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
    required bool canSubmit,
    required bool canDelete,
    required bool canCancel,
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
                        canSubmit: canSubmit && item.isDraft,
                        canDelete: canDelete && item.canDeleteDirectly,
                        canCancel: canCancel && item.isSubmitted,
                        onTap: () => _openEntry(item, canWrite: canWrite),
                        onAction: (String action) => _onAction(
                          action,
                          item,
                          canRead: canRead,
                          canWrite: canWrite && item.isDraft,
                          canSubmit: canSubmit && item.isDraft,
                          canDelete: canDelete && item.canDeleteDirectly,
                          canCancel: canCancel && item.isSubmitted,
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
    required bool canSubmit,
    required bool canDelete,
    required bool canCancel,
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
      case 'submit':
        if (canSubmit) {
          await _confirmSubmit(item);
        }
        return;
      case 'cancel':
        if (canCancel) {
          await _confirmCancel(item);
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(item);
        }
        return;
    }
  }

  Future<void> _confirmSubmit(ExpenseEntryEntity item) async {
    if (!item.isDraft) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Submit Expense Entry'),
          content: Text('Submit ${item.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Keep Draft'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final Failure? failure = await ref
        .read(expenseEntriesControllerProvider.notifier)
        .submitEntry(item.id);
    if (!mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Expense entry submitted.');
    } else {
      context.showAppFailure(failure);
    }
  }

  Future<void> _confirmCancel(ExpenseEntryEntity item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancel Expense Entry'),
          content: Text('Cancel ${item.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Keep Submitted'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Cancel Entry'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final Failure? failure = await ref
        .read(expenseEntriesControllerProvider.notifier)
        .cancelEntry(item.id);
    if (!mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(
        'Expense entry cancelled. You can delete it now.',
      );
    } else {
      context.showAppFailure(failure);
    }
  }

  Future<void> _confirmDelete(ExpenseEntryEntity item) async {
    if (!item.canDeleteDirectly) {
      context.showAppError(
        'Submitted expense entries must be cancelled before deletion.',
      );
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Expense Entry'),
          content: Text('Delete ${item.id}?'),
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

    if (confirmed != true || !mounted) {
      return;
    }

    final Failure? failure = await ref
        .read(expenseEntriesControllerProvider.notifier)
        .deleteEntry(item.id);
    if (!mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Expense entry deleted.');
    } else {
      context.showAppFailure(failure);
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
    required this.canSubmit,
    required this.canDelete,
    required this.canCancel,
    required this.onTap,
    required this.onAction,
  });

  final ExpenseEntryEntity item;
  final bool canRead;
  final bool canWrite;
  final bool canSubmit;
  final bool canDelete;
  final bool canCancel;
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
                    item.statusLabel,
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
                canSubmit: canSubmit,
                canDelete: canDelete,
                canCancel: canCancel,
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
    required this.canSubmit,
    required this.canDelete,
    required this.canCancel,
    required this.onAction,
  });

  final bool canRead;
  final bool canWrite;
  final bool canSubmit;
  final bool canDelete;
  final bool canCancel;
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
    if (canSubmit) {
      entries.add(
        const PopupMenuItem<String>(value: 'submit', child: Text('Submit')),
      );
    }
    if (canCancel) {
      entries.add(
        const PopupMenuItem<String>(value: 'cancel', child: Text('Cancel')),
      );
    }
    if (canDelete) {
      entries.add(
        const PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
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
