import 'package:flutter/material.dart';

import '../../../../core/widgets/hover_clear_suffix.dart';
import '../../../../l10n/app_localizations.dart';

class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hintText,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? hintText;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  @override
  Widget build(BuildContext context) {
    final AppLocalizations? l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final InputDecorationThemeData base = theme.inputDecorationTheme;
    return SizedBox(
      height: 44,
      child: AppHoverClearTextField(
        controller: widget.controller,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: widget.hintText ?? l10n?.searchDefaultHintLabel,
          prefixIcon: const Icon(Icons.search_rounded),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          fillColor: base.fillColor,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(
              color:
                  base.enabledBorder?.borderSide.color ??
                  theme.colorScheme.outlineVariant,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(
              color:
                  base.focusedBorder?.borderSide.color ??
                  theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}
