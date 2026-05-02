import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/app_localizations_x.dart';
import '../thermal_printer_config.dart';
import '../thermal_printer_device.dart';

class ThermalPrinterPickerRefreshResult {
  const ThermalPrinterPickerRefreshResult({
    required this.printers,
    this.helperMessage,
  });

  final List<ThermalPrinterDevice> printers;
  final String? helperMessage;
}

Future<ThermalPrinterConfig?> showThermalPrinterPickerSheet(
  BuildContext context, {
  required List<ThermalPrinterDevice> printers,
  ThermalPrinterConfig? savedPrinter,
  ThermalPrinterPaperSize? initialPaperSize,
  String? helperMessage,
  Future<bool> Function(ThermalPrinterDevice printer)? onPair,
  Future<ThermalPrinterPickerRefreshResult> Function()? onRefreshPrinters,
  bool autoRefresh = false,
}) {
  return showModalBottomSheet<ThermalPrinterConfig>(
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
      final List<ThermalPrinterDevice> modalPrinters =
          List<ThermalPrinterDevice>.of(printers);
      String? statusMessage = helperMessage == null
          ? null
          : l10n.localizedPrinterSetupMessage(helperMessage);
      String? pairingAddress;
      bool isLoading = false;
      bool hasStartedRefresh = false;

      return StatefulBuilder(
        builder: (
          BuildContext context,
          void Function(void Function()) setModalState,
        ) {
          Future<void> refreshPrinters() async {
            if (onRefreshPrinters == null || isLoading) {
              return;
            }
            setModalState(() {
              isLoading = true;
              statusMessage = l10n.searchingBluetoothPrintersMessage;
            });

            try {
              final ThermalPrinterPickerRefreshResult refreshed =
                  await onRefreshPrinters();
              if (!context.mounted) {
                return;
              }
              setModalState(() {
                modalPrinters
                  ..clear()
                  ..addAll(refreshed.printers);
                isLoading = false;
                statusMessage = refreshed.helperMessage == null
                    ? null
                    : l10n.localizedPrinterSetupMessage(
                        refreshed.helperMessage!,
                      );
              });
            } catch (_) {
              if (!context.mounted) {
                return;
              }
              setModalState(() {
                isLoading = false;
                statusMessage = modalPrinters.isEmpty
                    ? l10n.unableToSearchBluetoothPrintersMessage
                    : l10n.unableToRefreshBluetoothPrintersMessage;
              });
            }
          }

          if (autoRefresh && !hasStartedRefresh && onRefreshPrinters != null) {
            hasStartedRefresh = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              refreshPrinters();
            });
          }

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
                      icon: Icons.bluetooth_searching_rounded,
                      title: l10n.chooseBluetoothPrinterTitle,
                      description:
                          l10n.selectNearbyBluetoothPrinterDescription,
                      trailing: onRefreshPrinters == null
                          ? null
                          : IconButton.filledTonal(
                              onPressed: isLoading ? null : refreshPrinters,
                              icon: isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.refresh_rounded),
                            ),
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
                    if (statusMessage?.trim().isNotEmpty == true) ...<Widget>[
                      const SizedBox(height: 12),
                      _PickerStatusBanner(
                        message: statusMessage!,
                        isLoading: isLoading,
                      ),
                    ],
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
                          '${modalPrinters.length}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Flexible(
                      child: modalPrinters.isEmpty
                          ? _PickerEmptyState(
                              icon: Icons.print_disabled_outlined,
                              title: l10n.noBluetoothPrintersFoundLabel,
                              description:
                                  l10n.noBluetoothPrintersFoundMessage,
                            )
                          : ListView.builder(
                              padding: EdgeInsets.zero,
                              itemCount: modalPrinters.length,
                              itemBuilder: (BuildContext context, int index) {
                                final ThermalPrinterDevice printer =
                                    modalPrinters[index];
                                final bool isSaved =
                                    savedPrinter != null &&
                                    printer.macAddress ==
                                        savedPrinter.macAddress;
                                final bool isPairing =
                                    pairingAddress == printer.macAddress;
                                final String stateLabel = printer.isPaired
                                    ? l10n.pairedLabel
                                    : l10n.tapToPairLabel;

                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom:
                                        index == modalPrinters.length - 1 ? 0 : 10,
                                  ),
                                  child: _PickerOptionCard(
                                    leading: printer.isPaired
                                        ? Icons.bluetooth_connected_rounded
                                        : Icons.bluetooth_searching_rounded,
                                    title: printer.displayName,
                                    subtitle: printer.macAddress,
                                    details: <Widget>[
                                      _PickerTag(
                                        icon: printer.isPaired
                                            ? Icons.link_rounded
                                            : Icons.touch_app_rounded,
                                        label: stateLabel,
                                      ),
                                      if (isSaved)
                                        _PickerTag(
                                          icon: Icons.check_circle_rounded,
                                          label: l10n.savedLabel,
                                        ),
                                    ],
                                    selected: isSaved,
                                    trailing: isPairing
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.4,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.chevron_right_rounded,
                                          ),
                                    onTap: () async {
                                      if (printer.isPaired || onPair == null) {
                                        Navigator.of(context).pop(
                                          printer.toConfig(
                                            paperSize: selectedPaperSize,
                                          ),
                                        );
                                        return;
                                      }

                                      setModalState(() {
                                        pairingAddress = printer.macAddress;
                                        statusMessage = l10n
                                            .pairingPrinterMessage(
                                              printer.displayName,
                                            );
                                      });

                                      final bool paired = await onPair(printer);
                                      if (!context.mounted) {
                                        return;
                                      }

                                      if (!paired) {
                                        setModalState(() {
                                          pairingAddress = null;
                                          statusMessage = l10n
                                              .unableToPairPrinterMessage(
                                                printer.displayName,
                                              );
                                        });
                                        return;
                                      }

                                      Navigator.of(context).pop(
                                        printer.copyWith(isPaired: true).toConfig(
                                          paperSize: selectedPaperSize,
                                        ),
                                      );
                                    },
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
    },
  );
}

class _PickerHeroCard extends StatelessWidget {
  const _PickerHeroCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget child;
  final Widget? trailing;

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
              if (trailing case final Widget trailingWidget) trailingWidget,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PickerStatusBanner extends StatelessWidget {
  const _PickerStatusBanner({
    required this.message,
    required this.isLoading,
  });

  final String message;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isLoading ? Icons.radar_rounded : Icons.info_outline_rounded,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall,
            ),
          ),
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
    this.trailing,
  });

  final IconData leading;
  final String title;
  final String subtitle;
  final List<Widget> details;
  final VoidCallback onTap;
  final bool selected;
  final Widget? trailing;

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
                trailing ??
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
