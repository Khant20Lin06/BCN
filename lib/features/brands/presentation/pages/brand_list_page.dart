import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/brand_entity.dart';
import '../controllers/brands_controller.dart';
import '../state/brands_state.dart';

class BrandListPage extends ConsumerStatefulWidget {
  const BrandListPage({super.key});

  @override
  ConsumerState<BrandListPage> createState() => _BrandListPageState();
}

class _BrandListPageState extends ConsumerState<BrandListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(brandsControllerProvider.notifier).loadBrands();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final BrandsState state = ref.watch(brandsControllerProvider);
    final BrandsController controller = ref.read(
      brandsControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.brands,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.brands,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.brands,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.brands,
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
                  l10n.brandsLabel,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/brands/new'),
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
            onChanged: controller.onSearchChanged,
            hintText: l10n.searchBrandsHint,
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
    BrandsState state, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) {
    final BrandsController controller = ref.read(
      brandsControllerProvider.notifier,
    );

    if (state.status == BrandsStatus.loading && state.brands.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == BrandsStatus.error && state.brands.isEmpty) {
      final String message =
          state.errorMessage ?? AppLocalizations.of(context)!.failedToLoadBrandsMessage;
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
                  onPressed: controller.loadBrands,
                  child: Text(AppLocalizations.of(context)!.retryLabel),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.brands.isEmpty) {
      final String message = state.hasActiveFilters
          ? AppLocalizations.of(context)!.noBrandsMatchSearchMessage
          : AppLocalizations.of(context)!.noBrandsFoundMessage;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadBrands,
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
                const _BrandTableHeader(),
                ...List<Widget>.generate(state.brands.length, (int index) {
                  final BrandEntity brand = state.brands[index];
                  return Column(
                    children: <Widget>[
                      _BrandListRow(
                        brand: brand,
                        canRead: canRead,
                        canWrite: canWrite,
                        canDelete: canDelete,
                        onTap: canRead
                            ? () => context.push(
                                '/brands/${Uri.encodeComponent(brand.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          brand,
                          canRead: canRead,
                          canWrite: canWrite,
                          canDelete: canDelete,
                        ),
                      ),
                      if (index != state.brands.length - 1)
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
    BrandEntity brand, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push('/brands/${Uri.encodeComponent(brand.id)}');
        }
        return;
      case 'edit':
        if (canWrite) {
          context.push('/brands/${Uri.encodeComponent(brand.id)}/edit');
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(context, brand);
        }
        return;
    }
  }

  Future<void> _confirmDelete(BuildContext context, BrandEntity brand) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.brandLabel)),
          content: Text(l10n.deleteConfirmationMessage(brand.displayName)),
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
        .read(brandsControllerProvider.notifier)
        .deleteBrand(brand.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.deletedSuccessfullyMessage(l10n.brandLabel));
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _BrandTableHeader extends StatelessWidget {
  const _BrandTableHeader();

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
          Expanded(flex: 4, child: Text(l10n.brandLabel, style: headerStyle)),
          Expanded(flex: 5, child: Text(l10n.descriptionLabel, style: headerStyle)),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _BrandListRow extends StatelessWidget {
  const _BrandListRow({
    required this.brand,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
    this.onTap,
  });

  final BrandEntity brand;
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
    final TextStyle secondaryStyle = theme.textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final TextStyle valueStyle = theme.textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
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
                    brand.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    brand.id.trim() == brand.displayName.trim()
                        ? l10n.brandLabel
                        : brand.id.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: secondaryStyle,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(
                brand.description.trim().isEmpty
                    ? '-'
                    : brand.description.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
            SizedBox(
              width: 32,
              child: _BrandActionButton(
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

class _BrandActionButton extends StatelessWidget {
  const _BrandActionButton({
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
