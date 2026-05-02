import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/app_localizations_x.dart';
import '../thermal_printer_config.dart';
import '../usb_printer_config.dart';
import '../usb_printer_device.dart';

Future<UsbPrinterConfig?> showUsbPrinterPickerSheet(
  BuildContext context, {
  required List<UsbPrinterDevice> printers,
  UsbPrinterConfig? savedPrinter,
  ThermalPrinterPaperSize? initialPaperSize,
}) {
  return showModalBottomSheet<UsbPrinterConfig>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) {
      final ThemeData theme = Theme.of(context);
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      final ThermalPrinterPaperSize selectedPaperSize =
          initialPaperSize ??
          savedPrinter?.paperSize ??
          ThermalPrinterPaperSize.mm58;

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.82,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _PickerHeroCard(
                  icon: Icons.usb_rounded,
                  title: l10n.chooseUsbPrinterTitle,
                  description: l10n.selectUsbPrinterDescription,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _PickerTag(
                        icon: Icons.straighten_rounded,
                        label: l10n.localizedPrinterPaperSizeProfileTitle(
                          selectedPaperSize,
                        ),
                      ),
                      _PickerTag(
                        icon: Icons.settings_suggest_rounded,
                        label: l10n.localizedPrinterPaperSizeProfileBadge(
                          selectedPaperSize,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.availablePrintersLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${printers.length}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: printers.isEmpty
                      ? _PickerEmptyState(
                          icon: Icons.usb_off_rounded,
                          title: l10n.noUsbPrintersFoundLabel,
                          description: l10n.connectPrinterAndOpenAgainMessage,
                        )
                      : ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: printers.length,
                          itemBuilder: (BuildContext context, int index) {
                            final UsbPrinterDevice printer = printers[index];
                            final bool isSaved =
                                savedPrinter != null &&
                                printer.vendorId == savedPrinter.vendorId &&
                                printer.productId == savedPrinter.productId &&
                                printer.address == savedPrinter.address;
                            final String idLine =
                                'VID ${printer.vendorId.isEmpty ? '-' : printer.vendorId} | '
                                'PID ${printer.productId.isEmpty ? '-' : printer.productId}';

                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: index == printers.length - 1 ? 0 : 10,
                              ),
                              child: _PickerOptionCard(
                                leading: Icons.usb_rounded,
                                title: printer.displayName,
                                subtitle: idLine,
                                extraLine: printer.address.trim().isEmpty
                                    ? null
                                    : printer.address.trim(),
                                details: <Widget>[
                                  _PickerTag(
                                    icon: Icons.usb_rounded,
                                    label: l10n.usbDeviceLabel,
                                  ),
                                  if (isSaved)
                                    _PickerTag(
                                      icon: Icons.check_circle_rounded,
                                      label: l10n.savedLabel,
                                    ),
                                ],
                                selected: isSaved,
                                onTap: () => Navigator.of(context).pop(
                                  printer.toConfig(
                                    paperSize: selectedPaperSize,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _PickerHeroCard extends StatelessWidget {
  const _PickerHeroCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PickerEmptyState extends StatelessWidget {
  const _PickerEmptyState({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: 28,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerOptionCard extends StatelessWidget {
  const _PickerOptionCard({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.details,
    required this.onTap,
    required this.selected,
    this.extraLine,
  });

  final IconData leading;
  final String title;
  final String subtitle;
  final String? extraLine;
  final List<Widget> details;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
            color: selected
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.24)
                : theme.colorScheme.surface,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(leading, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (extraLine?.trim().isNotEmpty == true)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            extraLine!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: details,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerTag extends StatelessWidget {
  const _PickerTag({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
