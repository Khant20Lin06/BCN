import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/pos_profile_entity.dart';
import '../controllers/pos_profiles_controller.dart';
import '../state/pos_profiles_state.dart';

class PosProfileListPage extends ConsumerStatefulWidget {
  const PosProfileListPage({super.key});

  @override
  ConsumerState<PosProfileListPage> createState() => _PosProfileListPageState();
}

class _PosProfileListPageState extends ConsumerState<PosProfileListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(posProfilesControllerProvider.notifier)
          .loadPosProfiles(refreshFilters: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PosProfilesState state = ref.watch(posProfilesControllerProvider);
    final PosProfilesController controller = ref.read(
      posProfilesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.posProfiles,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.posProfiles,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.posProfiles,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.posProfiles,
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
                  'POS Profiles',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/pos-profiles/new'),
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
            hintText: 'Search by profile, company, warehouse, currency...',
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
    PosProfilesState state, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) {
    final PosProfilesController controller = ref.read(
      posProfilesControllerProvider.notifier,
    );

    if (state.status == PosProfilesStatus.loading &&
        state.posProfiles.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == PosProfilesStatus.error && state.posProfiles.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? 'Failed to load POS profiles',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(state.errorMessage ?? 'Failed to load POS profiles'),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      controller.loadPosProfiles(refreshFilters: true),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.posProfiles.isEmpty) {
      final String message = state.hasActiveFilters
          ? 'No POS profiles match the current filters.'
          : 'No POS profiles found. Tap Add to create your first POS profile.';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => controller.loadPosProfiles(refreshFilters: true),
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
                const _PosProfileTableHeader(),
                ...List<Widget>.generate(state.posProfiles.length, (int index) {
                  final PosProfileEntity posProfile = state.posProfiles[index];
                  return Column(
                    children: <Widget>[
                      _PosProfileListRow(
                        posProfile: posProfile,
                        canRead: canRead,
                        canWrite: canWrite,
                        canDelete: canDelete,
                        onTap: canRead
                            ? () => context.push(
                                '/pos-profiles/${Uri.encodeComponent(posProfile.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          posProfile,
                          canRead: canRead,
                          canWrite: canWrite,
                          canDelete: canDelete,
                        ),
                      ),
                      if (index != state.posProfiles.length - 1)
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
    PosProfileEntity posProfile, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push('/pos-profiles/${Uri.encodeComponent(posProfile.id)}');
        }
        return;
      case 'edit':
        if (canWrite) {
          context.push(
            '/pos-profiles/${Uri.encodeComponent(posProfile.id)}/edit',
          );
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(context, posProfile);
        }
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    PosProfileEntity posProfile,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete POS Profile'),
          content: Text('Delete ${posProfile.displayName}?'),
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
        .read(posProfilesControllerProvider.notifier)
        .deletePosProfile(posProfile.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('POS profile deleted.');
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _PosProfileTableHeader extends StatelessWidget {
  const _PosProfileTableHeader();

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
          Expanded(flex: 4, child: Text('Profile', style: headerStyle)),
          Expanded(flex: 3, child: Text('Company', style: headerStyle)),
          Expanded(flex: 3, child: Text('Warehouse', style: headerStyle)),
          Expanded(flex: 2, child: Text('Status', style: headerStyle)),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _PosProfileListRow extends StatelessWidget {
  const _PosProfileListRow({
    required this.posProfile,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
    this.onTap,
  });

  final PosProfileEntity posProfile;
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
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    posProfile.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    posProfile.priceList.trim().isEmpty
                        ? posProfile.currency
                        : posProfile.priceList,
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
                primary: posProfile.company.trim().isEmpty
                    ? '-'
                    : posProfile.company.trim(),
                secondary: posProfile.currency.trim().isEmpty
                    ? 'Currency not set'
                    : posProfile.currency.trim(),
                valueStyle: valueStyle,
                secondaryStyle: secondaryStyle,
              ),
            ),
            Expanded(
              flex: 3,
              child: _InfoCell(
                primary: posProfile.warehouse.trim().isEmpty
                    ? '-'
                    : posProfile.warehouse.trim(),
                secondary: posProfile.customer.trim().isEmpty
                    ? 'No customer'
                    : posProfile.customer.trim(),
                valueStyle: valueStyle,
                secondaryStyle: secondaryStyle,
              ),
            ),
            Expanded(
              flex: 2,
              child: _InfoCell(
                icon: posProfile.disabled
                    ? Icons.block_outlined
                    : Icons.check_circle_outline_rounded,
                primary: posProfile.statusLabel,
                valueStyle: valueStyle.copyWith(
                  color: posProfile.disabled
                      ? theme.colorScheme.error
                      : theme.colorScheme.primary,
                ),
                secondaryStyle: secondaryStyle,
              ),
            ),
            SizedBox(
              width: 32,
              child: _ActionButton(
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({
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
