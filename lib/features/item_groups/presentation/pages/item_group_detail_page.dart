import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/item_group_entity.dart';
import '../controllers/item_groups_controller.dart';

class ItemGroupDetailPage extends ConsumerWidget {
  const ItemGroupDetailPage({super.key, required this.itemGroupId});

  final String itemGroupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.itemGroups,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.itemGroups,
      PermissionAction.delete,
    );

    final AsyncValue<ItemGroupEntity> itemGroupAsync = ref.watch(
      itemGroupDetailProvider(itemGroupId),
    );

    return itemGroupAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) => AppLoadErrorReporter(
        message: error.toString(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(error.toString()),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(itemGroupDetailProvider(itemGroupId)),
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (ItemGroupEntity itemGroup) {
        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.detailTitle(l10n.itemGroupLabel),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (canWrite)
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final bool? changed = await context.push<bool>(
                          '/item-groups/${Uri.encodeComponent(itemGroup.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(itemGroupDetailProvider(itemGroup.id));
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.editLabel),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _ReadOnlyField(label: l10n.codeLabel, value: itemGroup.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.itemGroupNameLabel,
                      value: itemGroup.displayName,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.parentItemGroupLabel,
                      value: itemGroup.parentItemGroup,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: l10n.typeLabel, value: itemGroup.typeLabel),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.creationLabel,
                      value: _formatDate(itemGroup.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.modifiedLabel,
                      value: _formatDate(itemGroup.modified),
                    ),
                    const SizedBox(height: 20),
                    if (canDelete)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, itemGroup),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: Text(l10n.deleteTitle(l10n.itemGroupLabel)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ItemGroupEntity itemGroup,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.itemGroupLabel)),
          content: Text(l10n.deleteConfirmationMessage(itemGroup.displayName)),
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
        .read(itemGroupsControllerProvider.notifier)
        .deleteItemGroup(itemGroup.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(
        l10n.deletedSuccessfullyMessage(l10n.itemGroupLabel),
      );
      context.pop();
      return;
    }

    context.showAppFailure(failure);
  }

  String _formatDate(DateTime? value) {
    return AppDateFormat.formatDisplayDateTime(value, fallback: '-');
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.35,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Text(value.trim().isEmpty ? '-' : value.trim()),
        ),
      ],
    );
  }
}
