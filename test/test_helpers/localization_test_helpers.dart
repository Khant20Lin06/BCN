import 'package:flutter/material.dart';
import 'package:erpnext_mobile/l10n/app_localizations.dart';

/// Wraps [child] in a [MaterialApp] with localization delegates so that
/// widgets using [AppLocalizations.of(context)!] work in widget tests.
Widget buildLocalizedHarness({
  required Widget child,
  ThemeData? theme,
}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: theme,
    home: child,
  );
}
