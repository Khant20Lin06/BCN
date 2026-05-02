import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/supplier_entity.dart';
import '../controllers/suppliers_controller.dart';

class SupplierDetailPage extends ConsumerWidget {
  const SupplierDetailPage({super.key, required this.supplierId});

  final String supplierId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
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

    final AsyncValue<SupplierEntity> supplierAsync = ref.watch(
      supplierDetailProvider(supplierId),
    );

    return supplierAsync.when(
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
                      ref.invalidate(supplierDetailProvider(supplierId)),
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (SupplierEntity supplier) {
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
                      l10n.detailTitle(l10n.supplierLabel),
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
                          '/suppliers/${Uri.encodeComponent(supplier.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(supplierDetailProvider(supplier.id));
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
                    _ReadOnlyField(label: l10n.codeLabel, value: supplier.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.supplierNameLabel,
                      value: supplier.displayName,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.supplierGroupLabel,
                      value: supplier.supplierGroup,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.statusLabel,
                      value: supplier.statusLabel,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.creationLabel,
                      value: _formatDate(supplier.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.modifiedLabel,
                      value: _formatDate(supplier.modified),
                    ),
                    const SizedBox(height: 20),
                    if (canDelete)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, supplier),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: Text(l10n.deleteTitle(l10n.supplierLabel)),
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
