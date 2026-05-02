import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../error/failure.dart';
import 'app_message_controller.dart';

extension AppFeedbackBuildContextX on BuildContext {
  AppMessageController get _appMessageController =>
      ProviderScope.containerOf(this, listen: false).read(
        appMessageControllerProvider.notifier,
      );

  void showAppSuccess(String message) {
    _appMessageController.showSuccess(message);
  }

  void showAppError(String message, {bool sticky = true}) {
    _appMessageController.showError(message, sticky: sticky);
  }

  void showAppErrorAction(
    String message, {
    required String actionLabel,
    required Future<void> Function() onAction,
    bool sticky = true,
  }) {
    _appMessageController.showError(
      message,
      sticky: sticky,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  void showAppRetryError(
    String message, {
    required Future<void> Function() onRetry,
    String? actionLabel,
    bool sticky = true,
  }) {
    showAppErrorAction(
      message,
      actionLabel: actionLabel ?? AppLocalizations.of(this)!.retryLabel,
      onAction: onRetry,
      sticky: sticky,
    );
  }

  void showAppWarning(String message) {
    _appMessageController.showWarning(message);
  }

  void showAppFailure(Failure failure, {bool sticky = true}) {
    _appMessageController.showFailure(failure, sticky: sticky);
  }

  void showAppFailureAction(
    Failure failure, {
    required String actionLabel,
    required Future<void> Function() onAction,
    bool sticky = true,
  }) {
    _appMessageController.showFailure(
      failure,
      sticky: sticky,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  void showAppRetryFailure(
    Failure failure, {
    required Future<void> Function() onRetry,
    String? actionLabel,
    bool sticky = true,
  }) {
    showAppFailureAction(
      failure,
      actionLabel: actionLabel ?? AppLocalizations.of(this)!.retryLabel,
      onAction: onRetry,
      sticky: sticky,
    );
  }

  void showAppInfo(String message) {
    _appMessageController.showInfo(message);
  }

  void dismissAppMessage() {
    _appMessageController.dismiss();
  }
}
