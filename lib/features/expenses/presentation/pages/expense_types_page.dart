import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/expense_type_entity.dart';
import '../controllers/expense_types_controller.dart';
import '../state/expense_types_state.dart';

class ExpenseTypesPage extends ConsumerStatefulWidget {
  const ExpenseTypesPage({super.key});

  @override
  ConsumerState<ExpenseTypesPage> createState() => _ExpenseTypesPageState();
}

class _ExpenseTypesPageState extends ConsumerState<ExpenseTypesPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(expenseTypesControllerProvider.notifier).loadExpenseTypes();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ExpenseTypesState state = ref.watch(expenseTypesControllerProvider);
    final ExpenseTypesController controller = ref.read(
      expenseTypesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.expenses,
      PermissionAction.read,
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
                  'Expense Types',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: controller.onSearchChanged,
            hintText: 'Search by expense type or ID...',
          ),
        ),
        const SizedBox(height: 10),
        Expanded(child: _buildBody(context, state, canRead: canRead)),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    ExpenseTypesState state, {
    required bool canRead,
  }) {
    final ExpenseTypesController controller = ref.read(
      expenseTypesControllerProvider.notifier,
    );

    if (!canRead) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'You do not have permission to view expense types.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (state.status == ExpenseTypesStatus.loading &&
        state.visibleItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == ExpenseTypesStatus.error &&
        state.visibleItems.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? 'Failed to load expense types.',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(state.errorMessage ?? 'Failed to load expense types.'),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: controller.loadExpenseTypes,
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
          ? 'No expense types match the current search.'
          : 'No expense types found.';
      return RefreshIndicator(
        onRefresh: controller.loadExpenseTypes,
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

    return RefreshIndicator(
      onRefresh: controller.loadExpenseTypes,
      child: ListView(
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
                const _ExpenseTypeTableHeader(),
                ...List<Widget>.generate(state.visibleItems.length, (int index) {
                  final ExpenseTypeEntity item = state.visibleItems[index];
                  return Column(
                    children: <Widget>[
                      _ExpenseTypeListRow(item: item),
                      if (index != state.visibleItems.length - 1)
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
}

class _ExpenseTypeTableHeader extends StatelessWidget {
  const _ExpenseTypeTableHeader();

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
          Expanded(flex: 7, child: Text('Expense Type', style: headerStyle)),
          Expanded(flex: 3, child: Text('Status', style: headerStyle)),
        ],
      ),
    );
  }
}

class _ExpenseTypeListRow extends StatelessWidget {
  const _ExpenseTypeListRow({required this.item});

  final ExpenseTypeEntity item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color statusColor = item.isEnabled
        ? const Color(0xFF15803D)
        : const Color(0xFFB91C1C);
    final Color statusBg = item.isEnabled
        ? const Color(0xFFDCFCE7)
        : const Color(0xFFFEE2E2);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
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
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.isEnabled ? 'Enabled' : 'Disabled',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
