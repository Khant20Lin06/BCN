import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/user_entity.dart';
import '../controllers/users_controller.dart';

final _defaultPosProfileForUserProvider =
    FutureProvider.family<PosProfileEntity?, String>((Ref ref, String username) {
      final String normalized = username.trim();
      if (normalized.isEmpty) {
        return Future<PosProfileEntity?>.value(null);
      }
      return ref
          .watch(posProfilesControllerProvider.notifier)
          .getDefaultPosProfileForUser(normalized);
    });

class UserDetailPage extends ConsumerWidget {
  const UserDetailPage({
    super.key,
    required this.userId,
    this.isProfileMode = false,
  });

  final String userId;
  final bool isProfileMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canWriteProfile = AppPermissionResolver.can(
      session,
      AppModule.profile,
      PermissionAction.write,
    );

    final AsyncValue<UserEntity> userAsync = ref.watch(userDetailProvider(userId));
    final UsersController controller = ref.read(usersControllerProvider.notifier);

    return userAsync.when(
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
                  onPressed: () => ref.invalidate(userDetailProvider(userId)),
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (UserEntity user) {
        final String imageUrl = controller.resolveImageUrl(user.userImage);
        final String profileUsername = (session?.username.trim().isNotEmpty ?? false)
            ? session!.username.trim()
            : (user.username.trim().isNotEmpty ? user.username.trim() : user.id.trim());
        final AsyncValue<PosProfileEntity?>? posProfileAsync =
            isProfileMode && profileUsername.isNotEmpty
            ? ref.watch(_defaultPosProfileForUserProvider(profileUsername))
            : null;

        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () {
                      if (isProfileMode) {
                        Scaffold.of(context).openDrawer();
                        return;
                      }
                      context.pop();
                    },
                    icon: Icon(
                      isProfileMode
                          ? Icons.menu_rounded
                          : Icons.arrow_back_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isProfileMode
                          ? l10n.profileLabel
                          : l10n.detailTitle(l10n.userLabel),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (canWriteProfile)
                    FilledButton.tonalIcon(
                      onPressed: () => context.push(
                        isProfileMode
                            ? '/profile/edit'
                            : '/users/${Uri.encodeComponent(user.id)}/edit',
                      ),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.editLabel),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _ProfileHeroCard(
                      user: user,
                      imageUrl: imageUrl,
                      posProfileAsync: posProfileAsync,
                    ),
                    const SizedBox(height: 20),
                    _SectionTitle(
                      title: l10n.accountOverviewTitle,
                      subtitle: l10n.accountOverviewSubtitle,
                    ),
                    const SizedBox(height: 10),
                    _SectionCard(
                      children: <Widget>[
                        _InfoRow(
                          icon: Icons.badge_outlined,
                          label: l10n.userIdLabel,
                          value: user.id,
                        ),
                        _InfoRow(
                          icon: Icons.alternate_email_rounded,
                          label: l10n.emailLabel,
                          value: user.email,
                        ),
                        _InfoRow(
                          icon: Icons.person_outline_rounded,
                          label: l10n.usernameLabel,
                          value: user.username,
                        ),
                        _InfoRow(
                          icon: Icons.assignment_ind_outlined,
                          label: l10n.userTypeLabel,
                          value: user.userType,
                        ),
                        _InfoRow(
                          icon: Icons.person_rounded,
                          label: l10n.firstNameLabel,
                          value: user.firstName,
                        ),
                        _InfoRow(
                          icon: Icons.person_2_outlined,
                          label: l10n.lastNameLabel,
                          value: user.lastName,
                        ),
                      ],
                    ),
                    if (isProfileMode) ...<Widget>[
                      const SizedBox(height: 22),
                      _SectionTitle(
                        title: l10n.posWorkspaceTitle,
                        subtitle: l10n.posWorkspaceSubtitle,
                      ),
                      const SizedBox(height: 10),
                      if (posProfileAsync == null)
                        _SectionCard(
                          children: <Widget>[
                            _EmptyStateBlock(
                              icon: Icons.point_of_sale_outlined,
                              title: l10n.posProfileUnavailableTitle,
                              message: l10n.posProfileUnavailableMessage,
                            ),
                          ],
                        )
                      else
                        posProfileAsync.when(
                          loading: () => const _SectionCard(
                            children: <Widget>[
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            ],
                          ),
                          error: (Object error, StackTrace stackTrace) =>
                              _SectionCard(
                                children: <Widget>[
                                  _EmptyStateBlock(
                                    icon: Icons.error_outline_rounded,
                                    title: l10n.unableToLoadPosProfileTitle,
                                    message: error.toString(),
                                  ),
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: FilledButton.tonal(
                                      onPressed: () => ref.invalidate(
                                        _defaultPosProfileForUserProvider(
                                          profileUsername,
                                        ),
                                      ),
                                      child: Text(l10n.retryLabel),
                                    ),
                                  ),
                                ],
                              ),
                          data: (PosProfileEntity? posProfile) {
                            if (posProfile == null) {
                              return _SectionCard(
                                children: <Widget>[
                                  _EmptyStateBlock(
                                    icon: Icons.point_of_sale_outlined,
                                    title: l10n.noPosProfileAssignedTitle,
                                    message: l10n.noPosProfileAssignedMessage,
                                  ),
                                ],
                              );
                            }
                            return _SectionCard(
                              children: <Widget>[
                                _PosProfileBanner(profile: posProfile),
                                const SizedBox(height: 16),
                                _InfoRow(
                                  icon: Icons.storefront_outlined,
                                  label: l10n.posProfileLabel,
                                  value: posProfile.displayName,
                                ),
                                _InfoRow(
                                  icon: Icons.apartment_rounded,
                                  label: l10n.companyLabel,
                                  value: posProfile.company,
                                ),
                                _InfoRow(
                                  icon: Icons.warehouse_outlined,
                                  label: l10n.warehouseLabel,
                                  value: posProfile.warehouse,
                                ),
                                _InfoRow(
                                  icon: Icons.sell_outlined,
                                  label: l10n.priceListLabel,
                                  value: posProfile.priceList,
                                ),
                                _InfoRow(
                                  icon: Icons.payments_outlined,
                                  label: l10n.modeOfPaymentLabel,
                                  value: posProfile.modeOfPayment,
                                ),
                                _InfoRow(
                                  icon: Icons.currency_exchange_outlined,
                                  label: l10n.currencyLabel,
                                  value: posProfile.currency,
                                ),
                                _InfoRow(
                                  icon: Icons.groups_rounded,
                                  label: l10n.customerLabel,
                                  value: posProfile.customer,
                                ),
                                _InfoRow(
                                  icon: Icons.person_pin_circle_outlined,
                                  label: l10n.defaultUserLabel,
                                  value: posProfile.defaultUserFor(profileUsername),
                                ),
                                _InfoRow(
                                  icon: Icons.receipt_long_outlined,
                                  label: l10n.writeOffAccountLabel,
                                  value: posProfile.writeOffAccount,
                                ),
                                _InfoRow(
                                  icon: Icons.account_tree_outlined,
                                  label: l10n.costCenterLabel,
                                  value: posProfile.writeOffCostCenter,
                                ),
                                _InfoRow(
                                  icon: Icons.percent_rounded,
                                  label: l10n.writeOffLimitLabel,
                                  value: posProfile.writeOffLimit.toStringAsFixed(2),
                                ),
                                _InfoRow(
                                  icon: Icons.update_rounded,
                                  label: l10n.updatedLabel,
                                  value: _formatDateTime(posProfile.modified),
                                  isLast: true,
                                ),
                              ],
                            );
                          },
                        ),
                    ],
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

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.user,
    required this.imageUrl,
    required this.posProfileAsync,
  });

  final UserEntity user;
  final String imageUrl;
  final AsyncValue<PosProfileEntity?>? posProfileAsync;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final Color accent = theme.colorScheme.primary;
    final String posProfileName = posProfileAsync?.maybeWhen(
          data: (PosProfileEntity? profile) => profile?.displayName ?? '',
          orElse: () => '',
        ) ??
        '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            accent.withValues(alpha: 0.16),
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _UserHeaderAvatar(imageUrl: imageUrl, displayName: user.displayName),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user.displayName,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email.trim().isEmpty ? '-' : user.email.trim(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        _BadgeChip(
                          icon: user.enabled
                              ? Icons.verified_rounded
                              : Icons.block_rounded,
                          label: user.enabled
                              ? l10n.enabledLabel
                              : l10n.disabledLabel,
                          background: user.enabled
                              ? Colors.green.withValues(alpha: 0.14)
                              : theme.colorScheme.errorContainer,
                        ),
                        _BadgeChip(
                          icon: Icons.manage_accounts_outlined,
                          label: user.userType.trim().isEmpty
                              ? l10n.userLabel
                              : user.userType.trim(),
                        ),
                        if (posProfileName.isNotEmpty)
                          _BadgeChip(
                            icon: Icons.point_of_sale_rounded,
                            label: posProfileName,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 12,
              children: <Widget>[
                _MiniFact(label: l10n.usernameLabel, value: user.username),
                _MiniFact(label: l10n.firstNameLabel, value: user.firstName),
                _MiniFact(label: l10n.lastNameLabel, value: user.lastName),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PosProfileBanner extends StatelessWidget {
  const _PosProfileBanner({required this.profile});

  final PosProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final bool enabled = !profile.disabled;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.point_of_sale_rounded,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  profile.displayName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${profile.company.isEmpty ? '-' : profile.company}  •  ${profile.warehouse.isEmpty ? '-' : profile.warehouse}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          _BadgeChip(
            icon: enabled ? Icons.check_circle_outline : Icons.pause_circle_outline,
            label: enabled ? l10n.enabledLabel : l10n.disabledLabel,
            background: enabled
                ? Colors.green.withValues(alpha: 0.14)
                : theme.colorScheme.errorContainer,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.36),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value.trim().isEmpty ? '-' : value.trim(),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniFact extends StatelessWidget {
  const _MiniFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 104),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.trim().isEmpty ? '-' : value.trim(),
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.icon,
    required this.label,
    this.background,
  });

  final IconData icon;
  final String label;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color:
            background ??
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStateBlock extends StatelessWidget {
  const _EmptyStateBlock({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 28, color: theme.colorScheme.primary),
        const SizedBox(height: 10),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _UserHeaderAvatar extends StatelessWidget {
  const _UserHeaderAvatar({required this.imageUrl, required this.displayName});

  final String imageUrl;
  final String displayName;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Image.network(
          imageUrl,
          width: 76,
          height: 76,
          fit: BoxFit.cover,
          errorBuilder: (_, Object error, StackTrace? stackTrace) =>
              _fallbackAvatar(),
        ),
      );
    }
    return _fallbackAvatar();
  }

  Widget _fallbackAvatar() {
    final String safe = displayName.trim();
    final String first = safe.isNotEmpty ? safe[0] : 'U';
    return CircleAvatar(
      radius: 38,
      child: Text(
        first.toUpperCase(),
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
      ),
    );
  }
}

String _formatDateTime(DateTime? value) {
  if (value == null) {
    return '-';
  }
  return AppDateFormat.formatDisplayDateTime(value, fallback: '-');
}
