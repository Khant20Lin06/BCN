import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/mode_of_payment_entity.dart';
import '../controllers/mode_of_payments_controller.dart';
import '../state/mode_of_payments_state.dart';

class ModeOfPaymentListPage extends ConsumerStatefulWidget {
  const ModeOfPaymentListPage({super.key});

  @override
  ConsumerState<ModeOfPaymentListPage> createState() =>
      _ModeOfPaymentListPageState();
}

class _ModeOfPaymentListPageState extends ConsumerState<ModeOfPaymentListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(modeOfPaymentsControllerProvider.notifier).loadModeOfPayments();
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
    final ModeOfPaymentsState state = ref.watch(
      modeOfPaymentsControllerProvider,
    );
    final ModeOfPaymentsController controller = ref.read(
      modeOfPaymentsControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.modeOfPayments,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.modeOfPayments,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.modeOfPayments,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.modeOfPayments,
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
                  l10n.modeOfPaymentsLabel,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/mode-of-payments/new'),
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
            hintText: l10n.searchModeOfPaymentsHint,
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
    ModeOfPaymentsState state, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) {
    final ModeOfPaymentsController controller = ref.read(
      modeOfPaymentsControllerProvider.notifier,
    );

    if (state.status == ModeOfPaymentsStatus.loading &&
        state.modeOfPayments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == ModeOfPaymentsStatus.error &&
        state.modeOfPayments.isEmpty) {
      final String message =
          state.errorMessage ??
          AppLocalizations.of(context)!.failedToLoadModeOfPaymentsMessage;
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
                  onPressed: controller.loadModeOfPayments,
                  child: Text(AppLocalizations.of(context)!.retryLabel),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.modeOfPayments.isEmpty) {
      final String message = state.hasActiveFilters
          ? AppLocalizations.of(context)!.noModeOfPaymentsMatchSearchMessage
          : AppLocalizations.of(context)!.noModeOfPaymentsFoundMessage;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadModeOfPayments,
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
                const _ModeOfPaymentTableHeader(),
                ...List<Widget>.generate(state.modeOfPayments.length, (
                  int index,
                ) {
                  final ModeOfPaymentEntity modeOfPayment =
                      state.modeOfPayments[index];
                  return Column(
                    children: <Widget>[
                      _ModeOfPaymentListRow(
                        modeOfPayment: modeOfPayment,
                        canRead: canRead,
                        canWrite: canWrite,
                        canDelete: canDelete,
                        onTap: canRead
                            ? () => context.push(
                                '/mode-of-payments/${Uri.encodeComponent(modeOfPayment.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          modeOfPayment,
                          canRead: canRead,
                          canWrite: canWrite,
                          canDelete: canDelete,
                        ),
                      ),
                      if (index != state.modeOfPayments.length - 1)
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
    ModeOfPaymentEntity modeOfPayment, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push(
            '/mode-of-payments/${Uri.encodeComponent(modeOfPayment.id)}',
          );
        }
        return;
      case 'edit':
        if (canWrite) {
          context.push(
            '/mode-of-payments/${Uri.encodeComponent(modeOfPayment.id)}/edit',
          );
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(context, modeOfPayment);
        }
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ModeOfPaymentEntity modeOfPayment,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.modeOfPaymentLabel)),
          content: Text(
            l10n.deleteConfirmationMessage(modeOfPayment.displayName),
          ),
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
        .read(modeOfPaymentsControllerProvider.notifier)
        .deleteModeOfPayment(modeOfPayment.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(
        l10n.deletedSuccessfullyMessage(l10n.modeOfPaymentLabel),
      );
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _ModeOfPaymentTableHeader extends StatelessWidget {
  const _ModeOfPaymentTableHeader();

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
          Expanded(flex: 4, child: Text(l10n.nameLabel, style: headerStyle)),
          Expanded(flex: 2, child: Text(l10n.typeLabel, style: headerStyle)),
          Expanded(flex: 3, child: Text(l10n.statusLabel, style: headerStyle)),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _ModeOfPaymentListRow extends StatelessWidget {
  const _ModeOfPaymentListRow({
    required this.modeOfPayment,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
    this.onTap,
  });

  final ModeOfPaymentEntity modeOfPayment;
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
    final TextStyle statusStyle = valueStyle.copyWith(
      color: modeOfPayment.enabled
          ? theme.colorScheme.primary
          : theme.colorScheme.error,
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
                    modeOfPayment.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    modeOfPayment.id.trim() == modeOfPayment.displayName.trim()
                        ? l10n.modeOfPaymentLabel
                        : modeOfPayment.id.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: secondaryStyle,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: _InfoCell(
                primary: modeOfPayment.type.trim().isEmpty
                    ? '-'
                    : modeOfPayment.type.trim(),
                valueStyle: valueStyle,
              ),
            ),
            Expanded(
              flex: 3,
              child: _InfoCell(
                primary: modeOfPayment.enabled
                    ? l10n.enabledLabel
                    : l10n.disabledLabel,
                icon: modeOfPayment.enabled
                    ? Icons.check_circle_outline_rounded
                    : Icons.block_outlined,
                valueStyle: statusStyle,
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
  const _InfoCell({required this.primary, required this.valueStyle, this.icon});

  final String primary;
  final TextStyle valueStyle;
  final IconData? icon;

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
            child: Text(
              primary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: valueStyle,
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<PopupMenuEntry<String>> entries = <PopupMenuEntry<String>>[];
    if (canRead) {
      entries.add(
        PopupMenuItem<String>(value: 'view', child: Text(l10n.viewLabel)),
      );
    }
    if (canWrite) {
      entries.add(
        PopupMenuItem<String>(value: 'edit', child: Text(l10n.editLabel)),
      );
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
