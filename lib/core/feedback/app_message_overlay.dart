import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import 'app_message.dart';
import 'app_message_controller.dart';

class AppMessageOverlay extends ConsumerWidget {
  const AppMessageOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppMessage? message = ref.watch(appMessageControllerProvider);
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: IgnorePointer(
        ignoring: message == null,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder:
                  (Widget? currentChild, List<Widget> previousChildren) {
                    return Stack(
                      alignment: Alignment.topCenter,
                      fit: StackFit.loose,
                      children: <Widget>[
                        ...previousChildren,
                        if (currentChild case final Widget child) child,
                      ],
                    );
                  },
              transitionBuilder: (Widget child, Animation<double> animation) {
                final Animation<Offset> offset = Tween<Offset>(
                  begin: const Offset(0, -0.08),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: offset, child: child),
                );
              },
              child: message == null
                  ? const SizedBox.shrink(key: ValueKey<String>('empty'))
                  : _MessageCard(
                      key: ValueKey<String>(message.id),
                      message: message,
                      theme: theme,
                      onClose: () => ref
                          .read(appMessageControllerProvider.notifier)
                          .dismiss(),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    super.key,
    required this.message,
    required this.theme,
    required this.onClose,
  });

  final AppMessage message;
  final ThemeData theme;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final bool hasAction =
        message.actionLabel != null && message.onAction != null;
    final _MessageVisuals visuals = _visualsFor(message.type, theme);
    final double width = MediaQuery.sizeOf(context).width;
    final bool compact = width < 380;
    final double gap = compact ? 10 : 12;
    final double iconSize = compact ? 20 : 22;

    return UnconstrainedBox(
      alignment: Alignment.topCenter,
      constrainedAxis: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Material(
          key: const ValueKey<String>('app-message-card'),
          color: visuals.background,
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: visuals.border),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 32,
                  child: Icon(
                    visuals.icon,
                    color: visuals.foreground,
                    size: iconSize,
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        message.message,
                        textAlign: TextAlign.left,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: visuals.foreground,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (hasAction) ...<Widget>[
                        const SizedBox(height: 10),
                        _MessageActionButton(
                          label: message.actionLabel!,
                          onAction: message.onAction!,
                          onClose: onClose,
                          foregroundColor: visuals.foreground,
                          borderColor: visuals.border,
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: gap),
                SizedBox(
                  width: 32,
                  child: IconButton(
                    onPressed: onClose,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 32,
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      color: visuals.foreground,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _MessageVisuals _visualsFor(AppMessageType type, ThemeData theme) {
    final ColorScheme scheme = theme.colorScheme;
    final BcnThemePalette palette = theme.bcnPalette;
    switch (type) {
      case AppMessageType.success:
        return _MessageVisuals(
          background: Color.alphaBlend(
            palette.success.withValues(alpha: 0.14),
            scheme.surface,
          ),
          border: palette.success.withValues(alpha: 0.38),
          foreground: palette.success,
          icon: Icons.check_circle_rounded,
        );
      case AppMessageType.warning:
        return _MessageVisuals(
          background: Color.alphaBlend(
            palette.warning.withValues(alpha: 0.14),
            scheme.surface,
          ),
          border: palette.warning.withValues(alpha: 0.38),
          foreground: palette.warning,
          icon: Icons.warning_rounded,
        );
      case AppMessageType.error:
        return _MessageVisuals(
          background: scheme.errorContainer,
          border: scheme.error.withValues(alpha: 0.35),
          foreground: scheme.onErrorContainer,
          icon: Icons.error_rounded,
        );
      case AppMessageType.info:
        return _MessageVisuals(
          background: scheme.secondaryContainer,
          border: scheme.primary.withValues(alpha: 0.22),
          foreground: scheme.onSecondaryContainer,
          icon: Icons.info_rounded,
        );
    }
  }
}

class _MessageActionButton extends StatefulWidget {
  const _MessageActionButton({
    required this.label,
    required this.onAction,
    required this.onClose,
    required this.foregroundColor,
    required this.borderColor,
  });

  final String label;
  final Future<void> Function() onAction;
  final VoidCallback onClose;
  final Color foregroundColor;
  final Color borderColor;

  @override
  State<_MessageActionButton> createState() => _MessageActionButtonState();
}

class _MessageActionButtonState extends State<_MessageActionButton> {
  bool _running = false;

  Future<void> _handleTap() async {
    if (_running) {
      return;
    }
    setState(() => _running = true);
    widget.onClose();
    try {
      await widget.onAction();
    } finally {
      if (mounted) {
        setState(() => _running = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _running ? null : _handleTap,
      style: TextButton.styleFrom(
        foregroundColor: widget.foregroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(color: widget.borderColor),
      ),
      child: _running
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  widget.foregroundColor,
                ),
              ),
            )
          : Text(
              widget.label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: widget.foregroundColor,
                    fontWeight: FontWeight.w800,
                  ),
            ),
    );
  }
}

class _MessageVisuals {
  const _MessageVisuals({
    required this.background,
    required this.border,
    required this.foreground,
    required this.icon,
  });

  final Color background;
  final Color border;
  final Color foreground;
  final IconData icon;
}
