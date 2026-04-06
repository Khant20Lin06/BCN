import 'dart:async';

import 'package:flutter/material.dart';

enum AppMessageType { success, warning, error, info }

@immutable
class AppMessage {
  const AppMessage({
    required this.id,
    required this.message,
    required this.type,
    required this.sticky,
    required this.duration,
    this.actionLabel,
    this.onAction,
  });

  final String id;
  final String message;
  final AppMessageType type;
  final bool sticky;
  final Duration duration;
  final String? actionLabel;
  final Future<void> Function()? onAction;
}
