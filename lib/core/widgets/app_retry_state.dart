import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';

class AppRetryState extends StatelessWidget {
  const AppRetryState({
    super.key,
    required this.message,
    required this.onRetry,
    this.title,
    this.actionLabel,
    this.icon = Icons.refresh_rounded,
  });

  final String? title;
  final String message;
  final String? actionLabel;
  final IconData icon;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String resolvedTitle = title ?? l10n.unableToLoadThisScreenLabel;
    final String resolvedActionLabel = actionLabel ?? l10n.retryLabel;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 34, color: scheme.primary),
          const SizedBox(height: 12),
          Text(
            resolvedTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              onRetry();
            },
            icon: const Icon(Icons.refresh_rounded),
            label: Text(resolvedActionLabel),
          ),
        ],
      ),
    );
  }
}
