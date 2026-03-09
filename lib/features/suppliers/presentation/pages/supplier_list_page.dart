import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/supplier_entity.dart';
import '../controllers/suppliers_controller.dart';
import '../state/suppliers_state.dart';

class SupplierListPage extends ConsumerStatefulWidget {
  const SupplierListPage({super.key});

  @override
  ConsumerState<SupplierListPage> createState() => _SupplierListPageState();
}

class _SupplierListPageState extends ConsumerState<SupplierListPage> {
  static const String _allStatusValue = '__all_status__';
  static const String _allGroupValue = '__all_group__';

  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(suppliersControllerProvider.notifier)
          .loadSuppliers(refreshGroups: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SuppliersState state = ref.watch(suppliersControllerProvider);
    final SuppliersController controller = ref.read(
      suppliersControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.suppliers,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.suppliers,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.suppliers,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.suppliers,
      PermissionAction.delete,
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
                  'Suppliers',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/suppliers/new'),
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
            onChanged: controller.onSearchChanged,
            hintText: 'Search by supplier code, name, or group...',
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _FilterSection(
            selectedStatus: state.selectedStatus ?? _allStatusValue,
            selectedSupplierGroup:
                state.selectedSupplierGroup ?? _allGroupValue,
            supplierGroups: state.supplierGroups,
            onStatusChanged: (String? value) {
              controller.onStatusChanged(
                value == null || value == _allStatusValue ? null : value,
              );
            },
            onSupplierGroupChanged: (String? value) {
              controller.onSupplierGroupChanged(
                value == null || value == _allGroupValue ? null : value,
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildBody(
            context,
            state,
            canRead: canRead,
            canWrite: canWrite,
            canDelete: canDelete,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    SuppliersState state, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) {
    final SuppliersController controller = ref.read(
      suppliersControllerProvider.notifier,
    );

    if (state.status == SuppliersStatus.loading && state.suppliers.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == SuppliersStatus.error && state.suppliers.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? 'Failed to load suppliers',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(state.errorMessage ?? 'Failed to load suppliers'),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      controller.loadSuppliers(refreshGroups: true),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.suppliers.isEmpty) {
      final String message = state.hasActiveFilters
          ? 'No suppliers match the current filters.'
          : 'No suppliers found. Tap Add to create your first supplier.';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.loadSuppliers(refreshGroups: true),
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
                const _SupplierTableHeader(),
                ...List<Widget>.generate(state.suppliers.length, (int index) {
                  final SupplierEntity supplier = state.suppliers[index];
                  return Column(
                    children: <Widget>[
                      _SupplierListRow(
                        supplier: supplier,
                        canRead: canRead,
                        canWrite: canWrite,
                        canDelete: canDelete,
                        onTap: canRead
                            ? () => context.push(
                                '/suppliers/${Uri.encodeComponent(supplier.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          supplier,
                          canRead: canRead,
                          canWrite: canWrite,
                          canDelete: canDelete,
                        ),
                      ),
                      if (index != state.suppliers.length - 1)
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
        ],
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    String action,
    SupplierEntity supplier, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push('/suppliers/${Uri.encodeComponent(supplier.id)}');
        }
        return;
      case 'edit':
        if (canWrite) {
          context.push('/suppliers/${Uri.encodeComponent(supplier.id)}/edit');
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(context, supplier);
        }
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SupplierEntity supplier,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Supplier'),
          content: Text('Delete ${supplier.displayName}?'),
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
        .read(suppliersControllerProvider.notifier)
        .deleteSupplier(supplier.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Supplier deleted.');
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({
    required this.selectedStatus,
    required this.selectedSupplierGroup,
    required this.supplierGroups,
    required this.onStatusChanged,
    required this.onSupplierGroupChanged,
  });

  static const String _allStatusValue = '__all_status__';
  static const String _allGroupValue = '__all_group__';

  final String selectedStatus;
  final String selectedSupplierGroup;
  final List<String> supplierGroups;
  final ValueChanged<String?> onStatusChanged;
  final ValueChanged<String?> onSupplierGroupChanged;

  @override
  Widget build(BuildContext context) {
    final List<DropdownMenuItem<String>> statusItems =
        const <DropdownMenuItem<String>>[
          DropdownMenuItem<String>(
            value: _allStatusValue,
            child: Text('All Statuses'),
          ),
          DropdownMenuItem<String>(value: 'Active', child: Text('Active')),
          DropdownMenuItem<String>(value: 'Inactive', child: Text('Inactive')),
        ];
    final List<DropdownMenuItem<String>> groupItems =
        <DropdownMenuItem<String>>[
          const DropdownMenuItem<String>(
            value: _allGroupValue,
            child: Text('All Groups'),
          ),
          ...supplierGroups.map(
            (String group) =>
                DropdownMenuItem<String>(value: group, child: Text(group)),
          ),
        ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool singleColumn = constraints.maxWidth < 560;
        if (singleColumn) {
          return Column(
            children: <Widget>[
              _FilterDropdown(
                label: 'Status',
                value: selectedStatus,
                items: statusItems,
                onChanged: onStatusChanged,
              ),
              const SizedBox(height: 10),
              _FilterDropdown(
                label: 'Supplier Group',
                value: selectedSupplierGroup,
                items: groupItems,
                onChanged: onSupplierGroupChanged,
              ),
            ],
          );
        }

        return Row(
          children: <Widget>[
            Expanded(
              child: _FilterDropdown(
                label: 'Status',
                value: selectedStatus,
                items: statusItems,
                onChanged: onStatusChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _FilterDropdown(
                label: 'Supplier Group',
                value: selectedSupplierGroup,
                items: groupItems,
                onChanged: onSupplierGroupChanged,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      items: items,
      onChanged: onChanged,
    );
  }
}

class _SupplierTableHeader extends StatelessWidget {
  const _SupplierTableHeader();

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
          Expanded(flex: 5, child: Text('Supplier', style: headerStyle)),
          Expanded(flex: 3, child: Text('Group', style: headerStyle)),
          Expanded(flex: 3, child: Text('Status', style: headerStyle)),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _SupplierListRow extends StatelessWidget {
  const _SupplierListRow({
    required this.supplier,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
    this.onTap,
  });

  final SupplierEntity supplier;
  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final VoidCallback? onTap;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle titleStyle = theme.textTheme.titleSmall!.copyWith(
      fontWeight: FontWeight.w800,
      height: 1.1,
    );
    final TextStyle idStyle = theme.textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurfaceVariant,
      letterSpacing: 0.2,
    );
    final TextStyle valueStyle = theme.textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    final TextStyle secondaryStyle = theme.textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    supplier.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    supplier.id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: idStyle,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: _InfoCell(
                primary: supplier.supplierGroup.trim().isEmpty
                    ? '-'
                    : supplier.supplierGroup.trim(),
                secondary: 'Supplier Group',
                valueStyle: valueStyle,
                secondaryStyle: secondaryStyle,
              ),
            ),
            Expanded(
              flex: 3,
              child: _InfoCell(
                icon: supplier.disabled
                    ? Icons.block_outlined
                    : Icons.check_circle_outline_rounded,
                primary: supplier.statusLabel,
                secondary: supplier.disabled ? 'Disabled' : 'Enabled',
                valueStyle: valueStyle.copyWith(
                  color: supplier.disabled
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                secondaryStyle: secondaryStyle,
              ),
            ),
            SizedBox(
              width: 32,
              child: _SupplierActionButton(
                canRead: canRead,
                canWrite: canWrite,
                canDelete: canDelete,
                onAction: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCell extends StatelessWidget {
  const _InfoCell({
    required this.primary,
    required this.valueStyle,
    required this.secondaryStyle,
    this.icon,
    this.secondary,
  });

  final IconData? icon;
  final String primary;
  final String? secondary;
  final TextStyle valueStyle;
  final TextStyle secondaryStyle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                icon,
                size: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          if (icon != null) const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  primary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: valueStyle,
                ),
                if (secondary != null && secondary!.trim().isNotEmpty)
                  Text(
                    secondary!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: secondaryStyle,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SupplierActionButton extends StatelessWidget {
  const _SupplierActionButton({
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
  });

  final bool canRead;
  final bool canWrite;
  final bool canDelete;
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
