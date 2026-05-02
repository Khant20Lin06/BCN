import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/customer_entity.dart';
import '../controllers/customers_controller.dart';

class CustomerDetailPage extends ConsumerWidget {
  const CustomerDetailPage({super.key, required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.customers,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.customers,
      PermissionAction.delete,
    );

    final AsyncValue<CustomerEntity> customerAsync = ref.watch(
      customerDetailProvider(customerId),
    );

    return customerAsync.when(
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
                      ref.invalidate(customerDetailProvider(customerId)),
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (CustomerEntity customer) {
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
                      l10n.detailTitle(l10n.customerLabel),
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
                          '/customers/${Uri.encodeComponent(customer.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(customerDetailProvider(customer.id));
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
                    _ReadOnlyField(label: l10n.idLabel, value: customer.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.customerNameLabel,
                      value: customer.customerName,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.customerTypeLabel,
                      value: customer.customerType,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.customerGroupLabel,
                      value: customer.customerGroup,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.territoryLabel,
                      value: customer.territory,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.defaultPriceListLabel,
                      value: customer.defaultPriceList,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.emailLabel,
                      value: customer.email,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.phoneNumberLabel,
                      value: customer.phoneNumber,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.creationLabel,
                      value: _formatDate(customer.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.modifiedLabel,
                      value: _formatDate(customer.modified),
                    ),
                    const SizedBox(height: 20),
                    if (canDelete)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, customer),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: Text(l10n.deleteTitle(l10n.customerLabel)),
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
    CustomerEntity customer,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.customerLabel)),
          content: Text(l10n.deleteConfirmationMessage(customer.displayName)),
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
        .read(customersControllerProvider.notifier)
        .deleteCustomer(customer.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.deletedSuccessfullyMessage(l10n.customerLabel));
    } else {
      context.showAppFailure(failure);
    }

    if (failure == null && context.mounted) {
      context.pop();
    }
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
