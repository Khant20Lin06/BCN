import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/pos_profile_entity.dart';
import '../controllers/pos_profiles_controller.dart';

class PosProfileDetailPage extends ConsumerWidget {
  const PosProfileDetailPage({
    super.key,
    required this.posProfileId,
    this.showBackButton = true,
    this.showMenuButton = false,
    this.title = 'POS Profile Detail',
  });

  final String posProfileId;
  final bool showBackButton;
  final bool showMenuButton;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String currentUsername =
        ref.watch(authControllerProvider).session?.username.trim() ?? '';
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
        if (currentUsername.isNotEmpty &&
            !posProfile.hasDefaultUser(currentUsername)) {
          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Row(
                  children: <Widget>[
                    if (showMenuButton) ...<Widget>[
                      Builder(
                        builder: (BuildContext context) {
                          return IconButton(
                            onPressed: () => Scaffold.of(context).openDrawer(),
                            icon: const Icon(Icons.menu_rounded),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (showBackButton) ...<Widget>[
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'This POS profile is not available for the logged-in default user.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: <Widget>[
                  if (showMenuButton) ...<Widget>[
                    Builder(
                      builder: (BuildContext context) {
                        return IconButton(
                          onPressed: () => Scaffold.of(context).openDrawer(),
                          icon: const Icon(Icons.menu_rounded),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (showBackButton) ...<Widget>[
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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
                      label: 'Default Stock UOM',
                      value: posProfile.defaultStockUom,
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
                      label: 'Default User',
                      value: posProfile.defaultUserFor(currentUsername),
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
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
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
