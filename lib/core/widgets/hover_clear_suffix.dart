import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';

const ValueKey<String> appFieldClearButtonKey =
    ValueKey<String>('app-field-clear-button');

class AppFieldClearButton extends StatelessWidget {
  const AppFieldClearButton({
    super.key,
    required this.onPressed,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: appFieldClearButtonKey,
      onPressed: onPressed,
      tooltip: AppLocalizations.of(context)?.clearLabel ?? 'Clear',
      icon: const Icon(Icons.close_rounded),
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      splashRadius: 18,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: 28,
        minHeight: 28,
      ),
    );
  }
}

Widget? buildHoverClearSuffix({
  required bool hovering,
  required bool enabled,
  required bool hasValue,
  required VoidCallback onClear,
  Widget? fallbackIcon,
}) {
  final List<Widget> children = <Widget>[];
  if (hovering && enabled && hasValue) {
    children.add(AppFieldClearButton(onPressed: onClear));
  }
  if (fallbackIcon != null) {
    children.add(fallbackIcon);
  }
  if (children.isEmpty) {
    return null;
  }
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: children,
  );
}

class AppHoverClearTextFormField extends StatefulWidget {
  const AppHoverClearTextFormField({
    super.key,
    this.controller,
    this.initialValue,
    this.decoration = const InputDecoration(),
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.enabled,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.focusNode,
    this.style,
    this.cursorColor,
    this.textAlign = TextAlign.start,
    this.validator,
    this.onTap,
    this.onChanged,
    this.onFieldSubmitted,
    this.onSaved,
    this.onEditingComplete,
    this.autovalidateMode,
    this.inputFormatters,
  });

  final TextEditingController? controller;
  final String? initialValue;
  final InputDecoration decoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool obscureText;
  final bool? enabled;
  final bool readOnly;
  final bool autofocus;
  final int? maxLines;
  final int? minLines;
  final bool expands;
  final FocusNode? focusNode;
  final TextStyle? style;
  final Color? cursorColor;
  final TextAlign textAlign;
  final String? Function(String?)? validator;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldSetter<String>? onSaved;
  final VoidCallback? onEditingComplete;
  final AutovalidateMode? autovalidateMode;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AppHoverClearTextFormField> createState() =>
      _AppHoverClearTextFormFieldState();
}

TextAlign _resolveEffectiveTextAlign(
  TextAlign textAlign,
  TextInputType? keyboardType,
) {
  if (textAlign != TextAlign.start) {
    return textAlign;
  }
  if (_isNumericKeyboardType(keyboardType)) {
    return TextAlign.right;
  }
  return textAlign;
}

bool _isNumericKeyboardType(TextInputType? keyboardType) {
  if (keyboardType == null) {
    return false;
  }
  return keyboardType == TextInputType.number ||
      keyboardType == const TextInputType.numberWithOptions() ||
      keyboardType == const TextInputType.numberWithOptions(decimal: true) ||
      keyboardType == const TextInputType.numberWithOptions(signed: true) ||
      keyboardType ==
          const TextInputType.numberWithOptions(decimal: true, signed: true);
}

class _AppHoverClearTextFormFieldState extends State<AppHoverClearTextFormField> {
  bool _hovering = false;

  bool get _canClear {
    final TextEditingController? controller = widget.controller;
    if (controller == null) {
      return false;
    }
    return (widget.enabled ?? true) &&
        !widget.readOnly &&
        controller.text.trim().isNotEmpty;
  }

  InputDecoration _resolvedDecoration([TextEditingValue? value]) {
    final Widget? fallbackIcon = widget.decoration.suffixIcon;
    return widget.decoration.copyWith(
      suffixIcon: buildHoverClearSuffix(
        hovering: _hovering,
        enabled: widget.enabled ?? true,
        hasValue: _canClear,
        onClear: () {
          widget.controller?.clear();
          widget.onChanged?.call('');
          setState(() {});
        },
        fallbackIcon: fallbackIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextAlign effectiveTextAlign = _resolveEffectiveTextAlign(
      widget.textAlign,
      widget.keyboardType,
    );
    final Widget field = TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      decoration: _resolvedDecoration(),
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      obscureText: widget.obscureText,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      expands: widget.expands,
      focusNode: widget.focusNode,
      style: widget.style,
      cursorColor: widget.cursorColor,
      textAlign: effectiveTextAlign,
      validator: widget.validator,
      onTap: widget.onTap,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      onSaved: widget.onSaved,
      onEditingComplete: widget.onEditingComplete,
      autovalidateMode: widget.autovalidateMode,
      inputFormatters: widget.inputFormatters,
    );

    if (widget.controller == null) {
      return field;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.controller!,
        builder: (BuildContext context, TextEditingValue value, Widget? child) {
          return TextFormField(
            controller: widget.controller,
            decoration: _resolvedDecoration(value),
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            obscureText: widget.obscureText,
            enabled: widget.enabled,
            readOnly: widget.readOnly,
            autofocus: widget.autofocus,
            maxLines: widget.maxLines,
            minLines: widget.minLines,
            expands: widget.expands,
            focusNode: widget.focusNode,
            style: widget.style,
            cursorColor: widget.cursorColor,
            textAlign: effectiveTextAlign,
            validator: widget.validator,
            onTap: widget.onTap,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onFieldSubmitted,
            onSaved: widget.onSaved,
            onEditingComplete: widget.onEditingComplete,
            autovalidateMode: widget.autovalidateMode,
            inputFormatters: widget.inputFormatters,
          );
        },
      ),
    );
  }
}

class AppHoverClearTextField extends StatefulWidget {
  const AppHoverClearTextField({
    super.key,
    this.controller,
    this.decoration = const InputDecoration(),
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.expands = false,
    this.focusNode,
    this.style,
    this.cursorColor,
    this.textAlign = TextAlign.start,
    this.onTap,
    this.onChanged,
    this.onEditingComplete,
    this.inputFormatters,
  });

  final TextEditingController? controller;
  final InputDecoration decoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final int? maxLines;
  final int? minLines;
  final bool expands;
  final FocusNode? focusNode;
  final TextStyle? style;
  final Color? cursorColor;
  final TextAlign textAlign;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AppHoverClearTextField> createState() => _AppHoverClearTextFieldState();
}

class _AppHoverClearTextFieldState extends State<AppHoverClearTextField> {
  bool _hovering = false;

  bool get _canClear {
    final TextEditingController? controller = widget.controller;
    if (controller == null) {
      return false;
    }
    return widget.enabled && !widget.readOnly && controller.text.trim().isNotEmpty;
  }

  InputDecoration _resolvedDecoration() {
    return widget.decoration.copyWith(
      suffixIcon: buildHoverClearSuffix(
        hovering: _hovering,
        enabled: widget.enabled,
        hasValue: _canClear,
        onClear: () {
          widget.controller?.clear();
          widget.onChanged?.call('');
          setState(() {});
        },
        fallbackIcon: widget.decoration.suffixIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextAlign effectiveTextAlign = _resolveEffectiveTextAlign(
      widget.textAlign,
      widget.keyboardType,
    );
    final Widget field = TextField(
      controller: widget.controller,
      decoration: _resolvedDecoration(),
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      obscureText: widget.obscureText,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      expands: widget.expands,
      focusNode: widget.focusNode,
      style: widget.style,
      cursorColor: widget.cursorColor,
      textAlign: effectiveTextAlign,
      onTap: widget.onTap,
      onChanged: widget.onChanged,
      onEditingComplete: widget.onEditingComplete,
      inputFormatters: widget.inputFormatters,
    );

    if (widget.controller == null) {
      return field;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: widget.controller!,
        builder: (BuildContext context, TextEditingValue value, Widget? child) {
          return TextField(
            controller: widget.controller,
            decoration: _resolvedDecoration(),
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            obscureText: widget.obscureText,
            enabled: widget.enabled,
            readOnly: widget.readOnly,
            autofocus: widget.autofocus,
            maxLines: widget.maxLines,
            minLines: widget.minLines,
            expands: widget.expands,
            focusNode: widget.focusNode,
            style: widget.style,
            cursorColor: widget.cursorColor,
            textAlign: effectiveTextAlign,
            onTap: widget.onTap,
            onChanged: widget.onChanged,
            onEditingComplete: widget.onEditingComplete,
            inputFormatters: widget.inputFormatters,
          );
        },
      ),
    );
  }
}
