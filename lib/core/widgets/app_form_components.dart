import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'hover_clear_suffix.dart';

export 'hover_clear_suffix.dart';

class AppMenuEntry {
  const AppMenuEntry({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;
}

class AppFormHeader extends StatelessWidget {
  const AppFormHeader({
    super.key,
    required this.title,
    required this.busy,
    required this.canSubmit,
    required this.onBack,
    required this.onSave,
  });

  final String title;
  final bool busy;
  final bool canSubmit;
  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < 360;
        final Widget? saveButton = canSubmit
            ? FilledButton(
                onPressed: !busy ? onSave : null,
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.saveLabel),
              )
            : null;

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: onBack,
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (saveButton case final saveAction?) ...<Widget>[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: saveAction,
                      ),
                    ],
                  ],
                )
              : Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    ?saveButton,
                  ],
                ),
        );
      },
    );
  }
}

class AppSectionTitle extends StatelessWidget {
  const AppSectionTitle({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class AppFieldLabel extends StatelessWidget {
  const AppFieldLabel({
    super.key,
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

const ValueKey<String> _appFieldClearButtonKey =
    ValueKey<String>('app-field-clear-button');

class _AppFieldClearButton extends StatelessWidget {
  const _AppFieldClearButton({
    required this.onPressed,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: _appFieldClearButtonKey,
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

Widget? _buildInputActionIcons({
  required bool hovering,
  required bool enabled,
  required bool hasValue,
  required VoidCallback onClear,
  Widget? fallbackIcon,
}) {
  final List<Widget> children = <Widget>[];
  if (enabled && hasValue) {
    children.add(_AppFieldClearButton(onPressed: onClear));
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

class AppSearchableMenuField extends StatefulWidget {
  const AppSearchableMenuField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.options,
    this.showTrailingIcon = false,
    this.validator,
    this.onSelected,
  });

  final TextEditingController controller;
  final String hintText;
  final List<String> options;
  final bool showTrailingIcon;
  final String? Function(String?)? validator;
  final ValueChanged<String?>? onSelected;

  @override
  State<AppSearchableMenuField> createState() => _AppSearchableMenuFieldState();
}

class _AppSearchableMenuFieldState extends State<AppSearchableMenuField> {
  bool _hovering = false;

  Widget _buildTrailingIcons(FormFieldState<String> field) {
    final Widget? icons = _buildInputActionIcons(
      hovering: _hovering,
      enabled: true,
      hasValue: widget.controller.text.trim().isNotEmpty,
      onClear: () {
        widget.controller.clear();
        field.didChange(null);
        widget.onSelected?.call(null);
      },
      fallbackIcon: widget.showTrailingIcon
          ? const Icon(Icons.arrow_drop_down_rounded)
          : null,
    );
    return icons ?? const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return FormField<String>(
      initialValue: widget.controller.text,
      validator: (_) => widget.validator?.call(widget.controller.text),
      builder: (FormFieldState<String> field) {
        return MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.controller,
            builder: (
              BuildContext context,
              TextEditingValue _,
              Widget? child,
            ) {
              return LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double width = constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : MediaQuery.sizeOf(context).width;
                  final Widget trailingIcons = _buildTrailingIcons(field);
                  return DropdownMenu<String>(
                    controller: widget.controller,
                    width: width,
                    inputDecorationTheme: _dropdownInputDecorationTheme(theme),
                    requestFocusOnTap: true,
                    enableFilter: true,
                    enableSearch: true,
                    expandedInsets: EdgeInsets.zero,
                    hintText: widget.hintText,
                    trailingIcon: trailingIcons,
                    selectedTrailingIcon: trailingIcons,
                    errorText: field.errorText,
                    menuStyle: MenuStyle(
                      maximumSize: WidgetStateProperty.all<Size>(
                        const Size.fromHeight(280),
                      ),
                    ),
                    dropdownMenuEntries: widget.options
                        .map(
                          (String option) => DropdownMenuEntry<String>(
                            value: option,
                            label: option,
                          ),
                        )
                        .toList(growable: false),
                    onSelected: (String? value) {
                      widget.controller.text = value ?? '';
                      field.didChange(value);
                      widget.onSelected?.call(value);
                    },
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

class AppSearchableValueField extends StatefulWidget {
  const AppSearchableValueField({
    super.key,
    required this.value,
    required this.hintText,
    required this.entries,
    this.displayText,
    this.labelText,
    this.showTrailingIcon = false,
    this.enabled = true,
    this.validator,
    this.onSelected,
    this.search,
  });

  final String? value;
  final String hintText;
  final List<AppMenuEntry> entries;
  final String? displayText;
  final String? labelText;
  final bool showTrailingIcon;
  final bool enabled;
  final String? Function(String?)? validator;
  final ValueChanged<String?>? onSelected;
  final Future<List<AppMenuEntry>> Function(String query)? search;

  @override
  State<AppSearchableValueField> createState() => _AppSearchableValueFieldState();
}

class AppLoadingValueField extends StatelessWidget {
  const AppLoadingValueField({
    super.key,
    required this.label,
    this.enabled = true,
  });

  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return IgnorePointer(
      ignoring: true,
      child: InputDecorator(
        isEmpty: true,
        isFocused: false,
        decoration: InputDecoration(
          hintText: label,
          hintStyle: theme.textTheme.titleMedium?.copyWith(
            color: theme.hintColor,
            fontWeight: FontWeight.w500,
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: enabled
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
              ),
            ),
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.hintColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _AppSearchableValueFieldState extends State<AppSearchableValueField> {
  static const Duration _searchDebounce = Duration(milliseconds: 250);
  static const String _loadingEntryValue = '__loading__';
  static const String _emptyEntryValue = '__empty__';

  final GlobalKey _fieldKey = GlobalKey();
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  late final LayerLink _layerLink;
  late List<AppMenuEntry> _entries;
  Timer? _debounce;
  Timer? _hideSuggestionsTimer;
  OverlayEntry? _overlayEntry;
  FormFieldState<String>? _activeFieldState;
  bool _suppressTextListener = false;
  bool _showSuggestions = false;
  String _activeQuery = '';
  bool _hovering = false;

  @override
  void initState() {
    super.initState();
    _entries = widget.entries;
    _layerLink = LayerLink();
    _focusNode = FocusNode()..addListener(_handleFocusChanged);
    _controller = TextEditingController(text: _resolveDisplayText());
    _controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(covariant AppSearchableValueField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_activeQuery.trim().isEmpty) {
      _entries = widget.entries;
    }
    final bool shouldSyncDisplayText =
        !_focusNode.hasFocus || _activeQuery.trim().isEmpty;
    if (shouldSyncDisplayText &&
        (widget.value != oldWidget.value ||
            widget.displayText != oldWidget.displayText ||
            widget.entries != oldWidget.entries)) {
      _setControllerText(_resolveDisplayText());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _hideSuggestionsTimer?.cancel();
    _removeOverlay();
    _focusNode
      ..removeListener(_handleFocusChanged)
      ..dispose();
    _controller
      ..removeListener(_handleTextChanged)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChanged() {
    if (widget.search == null) {
      return;
    }
    _hideSuggestionsTimer?.cancel();
    if (_focusNode.hasFocus) {
      setState(() {
        _showSuggestions = true;
        if (_controller.text.trim().isEmpty) {
          _entries = widget.entries;
        }
      });
      if (_controller.text.trim().isEmpty && _entries.isEmpty) {
        unawaited(_loadRemoteEntries(''));
      }
      _scheduleOverlaySync();
      return;
    }
    _hideSuggestionsTimer = Timer(const Duration(milliseconds: 150), () {
      if (!mounted || _focusNode.hasFocus) {
        return;
      }
      setState(() {
        _showSuggestions = false;
      });
      _scheduleOverlaySync();
    });
  }

  void _handleTextChanged() {
    if (_suppressTextListener) {
      return;
    }
    final Future<List<AppMenuEntry>> Function(String query)? search =
        widget.search;
    if (search == null) {
      return;
    }

    final String query = _controller.text.trim();
    _activeQuery = query;
    if (_focusNode.hasFocus && !_showSuggestions) {
      setState(() {
        _showSuggestions = true;
      });
      _scheduleOverlaySync();
    }
    _debounce?.cancel();
    _debounce = Timer(_searchDebounce, () async {
      if (!mounted) {
        return;
      }
      if (query.isEmpty) {
        if (widget.entries.isNotEmpty) {
          setState(() {
            _entries = widget.entries;
            _showSuggestions = _focusNode.hasFocus;
          });
          _scheduleOverlaySync();
        } else {
          await _loadRemoteEntries('');
        }
        return;
      }
      await _loadRemoteEntries(query);
    });
  }

  Future<void> _loadRemoteEntries(String query) async {
    final Future<List<AppMenuEntry>> Function(String query)? search =
        widget.search;
    if (search == null) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    final String normalizedQuery = query.trim();
    setState(() {
      _entries = <AppMenuEntry>[
        AppMenuEntry(
          value: _loadingEntryValue,
          label: normalizedQuery.isEmpty
              ? l10n.loadingItemsLabel
              : l10n.searchingLabel,
        ),
      ];
      _showSuggestions = _focusNode.hasFocus;
    });
    _scheduleOverlaySync();

    try {
      final List<AppMenuEntry> results = await search(normalizedQuery);
      if (!mounted || _controller.text.trim() != normalizedQuery) {
        return;
      }

      setState(() {
        _entries = results.isEmpty
            ? <AppMenuEntry>[
                AppMenuEntry(
                  value: _emptyEntryValue,
                  label: l10n.noItemsFoundLabel,
                ),
              ]
            : results;
        _showSuggestions = _focusNode.hasFocus;
      });
      _scheduleOverlaySync();
    } catch (_) {
      if (!mounted || _controller.text.trim() != normalizedQuery) {
        return;
      }
      setState(() {
        _entries = <AppMenuEntry>[
          AppMenuEntry(
            value: _emptyEntryValue,
            label: l10n.noItemsFoundLabel,
          ),
        ];
        _showSuggestions = _focusNode.hasFocus;
      });
      _scheduleOverlaySync();
    }
  }

  String _resolveDisplayText() {
    final String explicit = (widget.displayText ?? '').trim();
    if (explicit.isNotEmpty) {
      return explicit;
    }
    final String value = (widget.value ?? '').trim();
    if (value.isEmpty) {
      return '';
    }
    for (final AppMenuEntry entry in <AppMenuEntry>[...widget.entries, ..._entries]) {
      if (entry.value.trim() == value) {
        return entry.label;
      }
    }
    return value;
  }

  void _setControllerText(String text) {
    _suppressTextListener = true;
    _controller
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    _suppressTextListener = false;
  }

  void _selectEntry(FormFieldState<String> field, AppMenuEntry entry) {
    field.didChange(entry.value);
    _activeQuery = '';
    _setControllerText(entry.label);
    setState(() {
      _showSuggestions = false;
      _entries = widget.entries;
    });
    _removeOverlay();
    _focusNode.unfocus();
    widget.onSelected?.call(entry.value);
  }

  void _clearSelection(FormFieldState<String> field) {
    field.didChange(null);
    _activeQuery = '';
    _setControllerText('');
    setState(() {
      _showSuggestions = false;
      _entries = widget.entries;
    });
    _removeOverlay();
    _focusNode.unfocus();
    widget.onSelected?.call(null);
  }

  void _scheduleOverlaySync() {
    _removeOverlay();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  TextStyle? _resolvedInputTextStyle(ThemeData theme) {
    return theme.textTheme.titleMedium?.copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w500,
    );
  }

  TextStyle? _resolvedHintTextStyle(ThemeData theme) {
    return theme.textTheme.titleMedium?.copyWith(
      color: theme.hintColor,
      fontWeight: FontWeight.w500,
    );
  }

  bool _isSelectedEntry(AppMenuEntry entry) {
    final String selectedValue = (widget.value ?? '').trim();
    if (selectedValue.isEmpty) {
      return false;
    }
    return entry.value.trim() == selectedValue;
  }

  Widget _buildRemoteSearchField(
    BuildContext context,
    FormFieldState<String> field,
  ) {
    final ThemeData theme = Theme.of(context);
    _activeFieldState = field;
    final bool showPanel =
        widget.enabled && _showSuggestions && _entries.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CompositedTransformTarget(
          link: _layerLink,
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovering = true),
            onExit: (_) => setState(() => _hovering = false),
            child: TextField(
              key: _fieldKey,
              controller: _controller,
              focusNode: _focusNode,
              enabled: widget.enabled,
              decoration: InputDecoration(
                labelText: widget.labelText,
                hintText: widget.hintText,
                hintStyle: _resolvedHintTextStyle(theme),
                errorText: field.errorText,
                suffixIcon: _buildInputActionIcons(
                  hovering: _hovering,
                  enabled: widget.enabled,
                  hasValue: _controller.text.trim().isNotEmpty,
                  onClear: () => _clearSelection(field),
                  fallbackIcon: widget.showTrailingIcon
                      ? const Icon(Icons.arrow_drop_down_rounded)
                      : null,
                ),
              ),
              style: _resolvedInputTextStyle(theme),
              onTap: () {
                setState(() {
                  _entries = widget.entries;
                  _showSuggestions = true;
                });
                if (widget.entries.isEmpty) {
                  unawaited(_loadRemoteEntries(_controller.text));
                }
              },
            ),
          ),
        ),
        if (showPanel) ...<Widget>[
          const SizedBox(height: 2),
          Material(
            elevation: 6,
            color: Colors.transparent,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(14),
              bottomRight: Radius.circular(14),
            ),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 240),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(14),
                ),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Scrollbar(
                thumbVisibility: true,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shrinkWrap: true,
                  itemCount: _entries.length,
                  itemBuilder: (BuildContext context, int index) {
                    final AppMenuEntry entry = _entries[index];
                    final bool actionable =
                        entry.value != _loadingEntryValue &&
                        entry.value != _emptyEntryValue;
                    final bool selected = actionable && _isSelectedEntry(entry);
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: InkWell(
                        onTap: actionable
                            ? () {
                                final FormFieldState<String>? activeField =
                                    _activeFieldState;
                                if (activeField == null) {
                                  return;
                                }
                                _selectEntry(activeField, entry);
                              }
                            : null,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? theme.colorScheme.surfaceContainerHighest
                                      .withValues(alpha: 0.8)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            entry.label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: actionable
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.value,
      validator: widget.validator,
      builder: (FormFieldState<String> field) {
        final ThemeData theme = Theme.of(context);
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            if (widget.search != null) {
              return _buildRemoteSearchField(context, field);
            }
            if (_entries.isEmpty) {
              final String text = _controller.text.trim();
              final bool showHint = text.isEmpty;
              return IgnorePointer(
                ignoring: true,
                child: InputDecorator(
                  isEmpty: showHint,
                  isFocused: false,
                  decoration: InputDecoration(
                    labelText: widget.labelText,
                    hintText: widget.hintText,
                    hintStyle: _resolvedHintTextStyle(theme),
                    errorText: field.errorText,
                  ),
                  child: Text(
                    showHint ? widget.hintText : text,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: showHint
                          ? theme.hintColor
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              );
            }
            return MouseRegion(
              onEnter: (_) => setState(() => _hovering = true),
              onExit: (_) => setState(() => _hovering = false),
              child: DropdownMenu<String>(
                controller: _controller,
                initialSelection: field.value,
                width: width,
                inputDecorationTheme: _dropdownInputDecorationTheme(theme),
                enabled: widget.enabled,
                requestFocusOnTap: true,
                enableFilter: widget.search == null,
                enableSearch: true,
                expandedInsets: EdgeInsets.zero,
                label: widget.labelText == null ? null : Text(widget.labelText!),
                hintText: widget.hintText,
                trailingIcon: _buildInputActionIcons(
                      hovering: _hovering,
                      enabled: widget.enabled,
                      hasValue: _controller.text.trim().isNotEmpty,
                      onClear: () => _clearSelection(field),
                      fallbackIcon: widget.showTrailingIcon
                          ? const Icon(Icons.arrow_drop_down_rounded)
                          : null,
                    ) ??
                    const SizedBox.shrink(),
                selectedTrailingIcon: _buildInputActionIcons(
                      hovering: _hovering,
                      enabled: widget.enabled,
                      hasValue: _controller.text.trim().isNotEmpty,
                      onClear: () => _clearSelection(field),
                      fallbackIcon: widget.showTrailingIcon
                          ? const Icon(Icons.arrow_drop_down_rounded)
                          : null,
                    ) ??
                    const SizedBox.shrink(),
                errorText: field.errorText,
                menuStyle: MenuStyle(
                  maximumSize: WidgetStateProperty.all<Size>(
                    const Size.fromHeight(280),
                  ),
                ),
                dropdownMenuEntries: _entries
                    .map(
                      (AppMenuEntry entry) => DropdownMenuEntry<String>(
                        value: entry.value,
                        label: entry.label,
                      ),
                    )
                    .toList(growable: false),
                onSelected: (String? selectedValue) {
                  if (selectedValue == _loadingEntryValue ||
                      selectedValue == _emptyEntryValue) {
                    return;
                  }
                  field.didChange(selectedValue);
                  _activeQuery = '';
                  if (selectedValue == null || selectedValue.trim().isEmpty) {
                    _setControllerText('');
                  } else {
                    final AppMenuEntry? match = _entries
                        .cast<AppMenuEntry?>()
                        .firstWhere(
                          (AppMenuEntry? entry) => entry?.value == selectedValue,
                          orElse: () => null,
                        );
                    _setControllerText(match?.label ?? selectedValue);
                  }
                  widget.onSelected?.call(selectedValue);
                },
              ),
            );
          },
        );
      },
    );
  }
}

InputDecorationThemeData _dropdownInputDecorationTheme(ThemeData theme) {
  final InputDecorationThemeData base = theme.inputDecorationTheme;
  return base.copyWith(
    filled: true,
    fillColor: base.fillColor ?? theme.colorScheme.surface,
    border: base.border,
    enabledBorder: base.enabledBorder,
    focusedBorder: base.focusedBorder,
    disabledBorder: base.disabledBorder,
    errorBorder: base.errorBorder,
    focusedErrorBorder: base.focusedErrorBorder,
    contentPadding:
        base.contentPadding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
  );
}

class AppRemoteSearchValueField extends StatefulWidget {
  const AppRemoteSearchValueField({
    super.key,
    required this.value,
    required this.displayText,
    required this.hintText,
    required this.search,
    required this.onSelected,
    this.enabled = true,
    this.validator,
    this.searchTitle = 'Select item',
    this.searchHintText = 'Search...',
    this.emptyMessage = 'No results found.',
  });

  final String? value;
  final String displayText;
  final String hintText;
  final Future<List<AppMenuEntry>> Function(String query) search;
  final ValueChanged<AppMenuEntry?> onSelected;
  final bool enabled;
  final String? Function(String?)? validator;
  final String searchTitle;
  final String searchHintText;
  final String emptyMessage;

  @override
  State<AppRemoteSearchValueField> createState() =>
      _AppRemoteSearchValueFieldState();
}

class _AppRemoteSearchValueFieldState extends State<AppRemoteSearchValueField> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.value,
      validator: widget.validator,
      builder: (FormFieldState<String> field) {
        final AppLocalizations? l10n = AppLocalizations.of(context);
        final ThemeData theme = Theme.of(context);
        final String normalizedDisplay = widget.displayText.trim();
        final bool isEmpty = normalizedDisplay.isEmpty;
        final String searchTitle = widget.searchTitle == 'Select item'
            ? (l10n?.selectItemTitle ?? widget.searchTitle)
            : widget.searchTitle;
        final String searchHintText = widget.searchHintText == 'Search...'
            ? (l10n?.searchHintLabel ?? widget.searchHintText)
            : widget.searchHintText;
        final String emptyMessage = widget.emptyMessage == 'No results found.'
            ? (l10n?.noResultsFoundLabel ?? widget.emptyMessage)
            : widget.emptyMessage;

        return MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          child: InkWell(
            onTap: !widget.enabled
              ? null
              : () async {
                  final AppMenuEntry? selection = await showModalBottomSheet<AppMenuEntry>(
                    context: context,
                    isScrollControlled: true,
                    builder: (BuildContext context) {
                      return _RemoteSearchPickerSheet(
                        title: searchTitle,
                        hintText: searchHintText,
                        emptyMessage: emptyMessage,
                        search: widget.search,
                      );
                    },
                  );
                  if (selection == null) {
                    return;
                  }
                  field.didChange(selection.value);
                  widget.onSelected(selection);
                },
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              isEmpty: isEmpty,
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: theme.textTheme.titleMedium?.copyWith(
                  color: theme.hintColor,
                  fontWeight: FontWeight.w500,
                ),
                errorText: field.errorText,
                suffixIcon: _buildInputActionIcons(
                  hovering: _hovering,
                  enabled: widget.enabled,
                  hasValue: normalizedDisplay.isNotEmpty,
                  onClear: () {
                    field.didChange(null);
                    widget.onSelected(null);
                  },
                  fallbackIcon: const Icon(Icons.search_rounded),
                ),
              ),
              child: Text(
                isEmpty ? widget.hintText : normalizedDisplay,
                style: isEmpty
                    ? theme.textTheme.titleMedium?.copyWith(
                        color: theme.hintColor,
                        fontWeight: FontWeight.w500,
                      )
                    : theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RemoteSearchPickerSheet extends StatefulWidget {
  const _RemoteSearchPickerSheet({
    required this.title,
    required this.hintText,
    required this.emptyMessage,
    required this.search,
  });

  final String title;
  final String hintText;
  final String emptyMessage;
  final Future<List<AppMenuEntry>> Function(String query) search;

  @override
  State<_RemoteSearchPickerSheet> createState() =>
      _RemoteSearchPickerSheetState();
}

class _RemoteSearchPickerSheetState extends State<_RemoteSearchPickerSheet> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<AppMenuEntry> _results = const <AppMenuEntry>[];
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadResults('');
    _controller.addListener(_handleQueryChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.removeListener(_handleQueryChanged);
    _controller.dispose();
    super.dispose();
  }

  void _handleQueryChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _loadResults(_controller.text);
    });
  }

  Future<void> _loadResults(String query) async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final List<AppMenuEntry> results = await widget.search(query);
      if (!mounted) {
        return;
      }
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _results = const <AppMenuEntry>[];
        _errorMessage =
            AppLocalizations.of(context)!.failedToLoadResultsMessage;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AppHoverClearTextField(
                controller: _controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                    ? Center(child: Text(_errorMessage!))
                    : _results.isEmpty
                    ? Center(child: Text(widget.emptyMessage))
                    : ListView.separated(
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (BuildContext context, int index) {
                          final AppMenuEntry entry = _results[index];
                          return ListTile(
                            title: Text(entry.label),
                            onTap: () => Navigator.of(context).pop(entry),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppFormSwitchTile extends StatelessWidget {
  const AppFormSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = constraints.maxWidth < 360;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Switch.adaptive(
                          value: value,
                          onChanged: onChanged,
                        ),
                      ],
                    ),
                    if ((subtitle ?? '').trim().isNotEmpty)
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if ((subtitle ?? '').trim().isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              subtitle!,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch.adaptive(
                      value: value,
                      onChanged: onChanged,
                    ),
                  ],
                ),
        );
      },
    );
  }
}
