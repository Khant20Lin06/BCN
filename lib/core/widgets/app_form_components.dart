import 'package:flutter/material.dart';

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
                    : const Text('Save'),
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

class AppSearchableMenuField extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: controller.text,
      validator: (_) => validator?.call(controller.text),
      builder: (FormFieldState<String> field) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            return DropdownMenu<String>(
              controller: controller,
              width: width,
              requestFocusOnTap: true,
              enableFilter: true,
              enableSearch: true,
              expandedInsets: EdgeInsets.zero,
              hintText: hintText,
              trailingIcon: showTrailingIcon ? null : const SizedBox.shrink(),
              selectedTrailingIcon: showTrailingIcon
                  ? null
                  : const SizedBox.shrink(),
              errorText: field.errorText,
              menuStyle: MenuStyle(
                maximumSize: WidgetStateProperty.all<Size>(
                  const Size.fromHeight(280),
                ),
              ),
              dropdownMenuEntries: options
                  .map(
                    (String option) => DropdownMenuEntry<String>(
                      value: option,
                      label: option,
                    ),
                  )
                  .toList(growable: false),
              onSelected: (String? value) {
                controller.text = value ?? '';
                field.didChange(value);
                onSelected?.call(value);
              },
            );
          },
        );
      },
    );
  }
}

class AppSearchableValueField extends StatelessWidget {
  const AppSearchableValueField({
    super.key,
    required this.value,
    required this.hintText,
    required this.entries,
    this.showTrailingIcon = false,
    this.enabled = true,
    this.validator,
    this.onSelected,
  });

  final String? value;
  final String hintText;
  final List<AppMenuEntry> entries;
  final bool showTrailingIcon;
  final bool enabled;
  final String? Function(String?)? validator;
  final ValueChanged<String?>? onSelected;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: value,
      validator: validator,
      builder: (FormFieldState<String> field) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            return DropdownMenu<String>(
              initialSelection: field.value,
              width: width,
              enabled: enabled,
              requestFocusOnTap: true,
              enableFilter: true,
              enableSearch: true,
              expandedInsets: EdgeInsets.zero,
              hintText: hintText,
              trailingIcon: showTrailingIcon ? null : const SizedBox.shrink(),
              selectedTrailingIcon: showTrailingIcon
                  ? null
                  : const SizedBox.shrink(),
              errorText: field.errorText,
              menuStyle: MenuStyle(
                maximumSize: WidgetStateProperty.all<Size>(
                  const Size.fromHeight(280),
                ),
              ),
              dropdownMenuEntries: entries
                  .map(
                    (AppMenuEntry entry) => DropdownMenuEntry<String>(
                      value: entry.value,
                      label: entry.label,
                    ),
                  )
                  .toList(growable: false),
              onSelected: (String? selectedValue) {
                field.didChange(selectedValue);
                onSelected?.call(selectedValue);
              },
            );
          },
        );
      },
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
