import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../error/failure.dart';
import 'app_message.dart';

final appMessageControllerProvider =
    StateNotifierProvider<AppMessageController, AppMessage?>(
      (Ref ref) => AppMessageController(),
    );

class AppMessageController extends StateNotifier<AppMessage?> {
  AppMessageController() : super(null);

  static const Duration _defaultAutoDismiss = Duration(seconds: 3);

  Timer? _dismissTimer;

  void showSuccess(String message, {Duration duration = _defaultAutoDismiss}) {
    _show(
      message: message,
      type: AppMessageType.success,
      sticky: false,
      duration: duration,
      actionLabel: null,
      onAction: null,
    );
  }

  void showError(
    String message, {
    bool sticky = true,
    String? actionLabel,
    Future<void> Function()? onAction,
  }) {
    _show(
      message: message,
      type: AppMessageType.error,
      sticky: sticky,
      duration: _defaultAutoDismiss,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  void showWarning(String message, {Duration duration = _defaultAutoDismiss}) {
    _show(
      message: message,
      type: AppMessageType.warning,
      sticky: false,
      duration: duration,
      actionLabel: null,
      onAction: null,
    );
  }

  void showFailure(
    Failure failure, {
    bool sticky = true,
    String? actionLabel,
    Future<void> Function()? onAction,
  }) {
    showError(
      failure.message,
      sticky: sticky,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  void showInfo(String message, {Duration duration = _defaultAutoDismiss}) {
    _show(
      message: message,
      type: AppMessageType.info,
      sticky: false,
      duration: duration,
      actionLabel: null,
      onAction: null,
    );
  }

  void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    state = null;
  }

  void _show({
    required String message,
    required AppMessageType type,
    required bool sticky,
    required Duration duration,
    required String? actionLabel,
    required Future<void> Function()? onAction,
  }) {
    final String normalized = message.trim();
    if (normalized.isEmpty) {
      return;
    }
    final String? normalizedActionLabel =
        actionLabel == null || actionLabel.trim().isEmpty || onAction == null
        ? null
        : actionLabel.trim();

    _dismissTimer?.cancel();
    final AppMessage next = AppMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      message: normalized,
      type: type,
      sticky: sticky,
      duration: duration,
      actionLabel: normalizedActionLabel,
      onAction: normalizedActionLabel == null ? null : onAction,
    );
    state = next;

    if (!sticky) {
      _dismissTimer = Timer(duration, () {
        if (state?.id == next.id) {
          state = null;
        }
      });
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }
}
