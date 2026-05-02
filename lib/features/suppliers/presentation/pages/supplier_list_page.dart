import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../l10n/app_localizations.dart';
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
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  DoctypeLiveRefreshBinding? _liveRefreshBinding;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(suppliersControllerProvider.notifier)
          .loadSuppliers(refreshGroups: true);
      _liveRefreshBinding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: ref.read(authControllerProvider).session,
        doctype: 'Supplier',
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await ref
              .read(suppliersControllerProvider.notifier)
              .loadSuppliers(refreshGroups: true);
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
    await ref.read(suppliersControllerProvider.notifier).loadMoreSuppliers();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
              Expanded(
                child: Text(
                  l10n.suppliersLabel,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/suppliers/new'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.addLabel),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: (String value) {
              controller.onSearchChanged(value);
            },
            hintText: l10n.searchSuppliersHint,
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
      final String message =
          state.errorMessage ?? AppLocalizations.of(context)!.failedToLoadSuppliersMessage;
      return AppLoadErrorReporter(
        message: message,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(message),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      controller.loadSuppliers(refreshGroups: true),
                  child: Text(AppLocalizations.of(context)!.retryLabel),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.suppliers.isEmpty) {
      final String message = state.hasActiveFilters
          ? AppLocalizations.of(context)!.noSuppliersMatchSearchMessage
          : AppLocalizations.of(context)!.noSuppliersFoundMessage;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    final List<SupplierEntity> pageItems = state.suppliers;

    return RefreshIndicator(
      onRefresh: () async {
        await controller.loadSuppliers(refreshGroups: true);
      },
      child: ListView(
        controller: _scrollController,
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
                ...List<Widget>.generate(pageItems.length, (int index) {
                  final SupplierEntity supplier = pageItems[index];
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
                      if (index != pageItems.length - 1)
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
          if (state.isLoadingMore)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Center(child: CircularProgressIndicator()),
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.supplierLabel)),
          content: Text(l10n.deleteConfirmationMessage(supplier.displayName)),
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

    final failure = await ref
        .read(suppliersControllerProvider.notifier)
        .deleteSupplier(supplier.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.deletedSuccessfullyMessage(l10n.supplierLabel));
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _SupplierTableHeader extends StatelessWidget {
  const _SupplierTableHeader();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
          Expanded(flex: 5, child: Text(l10n.supplierLabel, style: headerStyle)),
          Expanded(flex: 3, child: Text(l10n.groupLabel, style: headerStyle)),
          Expanded(flex: 3, child: Text(l10n.statusLabel, style: headerStyle)),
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
                secondary: l10n.supplierGroupLabel,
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
                secondary: supplier.disabled
                    ? l10n.disabledLabel
                    : l10n.enabledLabel,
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<PopupMenuEntry<String>> entries = <PopupMenuEntry<String>>[];
    if (canRead) {
      entries.add(PopupMenuItem<String>(value: 'view', child: Text(l10n.viewLabel)));
    }
    if (canWrite) {
      entries.add(PopupMenuItem<String>(value: 'edit', child: Text(l10n.editLabel)));
    }
    if (canDelete) {
      entries.add(
        PopupMenuItem<String>(value: 'delete', child: Text(l10n.deleteLabel)),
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
