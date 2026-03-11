import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/pos_profile_entity.dart';
import '../controllers/pos_profiles_controller.dart';

class PosProfileDetailPage extends ConsumerWidget {
  const PosProfileDetailPage({super.key, required this.posProfileId});

  final String posProfileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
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

    final AsyncValue<PosProfileEntity> posProfileAsync = ref.watch(
      posProfileDetailProvider(posProfileId),
    );

    return posProfileAsync.when(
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
                      ref.invalidate(posProfileDetailProvider(posProfileId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (PosProfileEntity posProfile) {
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
                  const Expanded(
                    child: Text(
                      'POS Profile Detail',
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
                          '/pos-profiles/${Uri.encodeComponent(posProfile.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(
                            posProfileDetailProvider(posProfile.id),
                          );
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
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
                    _ReadOnlyField(label: 'Name', value: posProfile.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: 'Company', value: posProfile.company),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Warehouse',
                      value: posProfile.warehouse,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Price List',
                      value: posProfile.priceList,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Currency',
                      value: posProfile.currency,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Customer',
                      value: posProfile.customer,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Mode of Payment',
                      value: posProfile.modeOfPayment,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Write Off Account',
                      value: posProfile.writeOffAccount,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Write Off Cost Center',
                      value: posProfile.writeOffCostCenter,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Write Off Limit',
                      value: _formatLimit(posProfile.writeOffLimit),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Status',
                      value: posProfile.statusLabel,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Creation',
                      value: _formatDate(posProfile.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Modified',
                      value: _formatDate(posProfile.modified),
                    ),
                    const SizedBox(height: 20),
                    if (canDelete)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, posProfile),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: const Text('Delete POS Profile'),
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
      context.pop();
      return;
    }

    context.showAppFailure(failure);
  }

  String _formatDate(DateTime? value) {
    if (value == null) {
      return '-';
    }
    return DateFormat('yyyy-MM-dd HH:mm').format(value.toLocal());
  }

  String _formatLimit(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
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
