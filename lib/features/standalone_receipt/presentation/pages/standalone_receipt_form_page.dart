import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/printing/app_receipt_form_input.dart';
import '../../../../core/printing/printer_interface.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../application/standalone_receipt_print_service.dart';
import '../models/standalone_receipt_draft.dart';
import '../widgets/standalone_receipt_item_editor.dart';
import '../widgets/standalone_receipt_meta_row_editor.dart';
import '../widgets/standalone_receipt_section_card.dart';
import '../widgets/standalone_receipt_total_row_editor.dart';

class StandaloneReceiptFormPage extends ConsumerStatefulWidget {
  const StandaloneReceiptFormPage({super.key});

  @override
  ConsumerState<StandaloneReceiptFormPage> createState() =>
      _StandaloneReceiptFormPageState();
}

class _StandaloneReceiptFormPageState
    extends ConsumerState<StandaloneReceiptFormPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _footerController;

  final List<StandaloneReceiptMetaDraft> _metadataDrafts =
      <StandaloneReceiptMetaDraft>[];
  final List<StandaloneReceiptItemDraft> _itemDrafts =
      <StandaloneReceiptItemDraft>[];
  final List<StandaloneReceiptTotalDraft> _totalDrafts =
      <StandaloneReceiptTotalDraft>[];

  StandaloneReceiptPrinterStatus? _printerStatus;
  bool _isLoadingPrinter = true;
  bool _isPrinting = false;
  bool _didSeedDefaults = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _subtitleController = TextEditingController();
    _footerController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPrinterStatus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didSeedDefaults) {
      return;
    }
    _didSeedDefaults = true;
    _seedDefaultDrafts(AppLocalizations.of(context)!);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _footerController.dispose();
    for (final StandaloneReceiptMetaDraft draft in _metadataDrafts) {
      draft.dispose();
    }
    for (final StandaloneReceiptItemDraft draft in _itemDrafts) {
      draft.dispose();
    }
    for (final StandaloneReceiptTotalDraft draft in _totalDrafts) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPrinterStatus() async {
    setState(() {
      _isLoadingPrinter = true;
    });
    final StandaloneReceiptPrinterStatus status = await ref
        .read(standaloneReceiptPrintServiceProvider)
        .getPrinterStatus();
    if (!mounted) {
      return;
    }
    setState(() {
      _printerStatus = status;
      _isLoadingPrinter = false;
    });
  }

  Future<void> _printReceipt() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      context.showAppError(l10n.standaloneReceiptPrintTitleRequiredMessage);
      return;
    }

    final AppReceiptFormInput input = _buildInput();
    setState(() {
      _isPrinting = true;
    });

    _showPrintingDialog();

    try {
      final StandaloneReceiptPrintResult result = await ref
          .read(standaloneReceiptPrintServiceProvider)
          .printReceipt(input);
      if (!mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
      if (result.isSuccess) {
        context.showAppSuccess(l10n.localizedStandaloneReceiptMessage(result.message));
        return;
      }
      context.showAppError(l10n.localizedStandaloneReceiptMessage(result.message));
      if (result.needsPrinterSetup) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        if (!mounted) {
          return;
        }
        context.go(AppNavigationConfig.printerSetupRoute);
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      Navigator.of(context, rootNavigator: true).pop();
      context.showAppError(l10n.standaloneReceiptUnableToPrintMessage);
    } finally {
      if (mounted) {
        setState(() {
          _isPrinting = false;
        });
      }
    }
  }

  void _showPrintingDialog() {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: <Widget>[
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(l10n.standaloneReceiptPreparingToPrintMessage)),
            ],
          ),
        );
      },
    );
  }

  void _seedDefaultDrafts(AppLocalizations l10n) {
    _titleController.text = l10n.receiptTitleHint;
    _subtitleController.text = l10n.standaloneReceiptDefaultSubtitle;
    _footerController.text = l10n.footerLinesHint.split('\n').first;

    _metadataDrafts.addAll(<StandaloneReceiptMetaDraft>[
      StandaloneReceiptMetaDraft(
        label: l10n.salesInvoiceLabel,
        value: l10n.standaloneReceiptSampleInvoiceValue,
      ),
      StandaloneReceiptMetaDraft(label: l10n.dateLabel, value: '22/04/2026'),
      StandaloneReceiptMetaDraft(
        label: l10n.customerLabel,
        value: l10n.standaloneReceiptSampleCustomerValue,
      ),
    ]);
    _itemDrafts.add(
      StandaloneReceiptItemDraft(
        title: l10n.standaloneReceiptSampleItemTitle,
        quantityLabel: l10n.standaloneReceiptSampleQuantityLabel,
        amountLabel: l10n.standaloneReceiptSampleAmountValue,
        subtitle: l10n.standaloneReceiptSampleItemSubtitle,
      ),
    );
    _totalDrafts.addAll(<StandaloneReceiptTotalDraft>[
      StandaloneReceiptTotalDraft(
        label: l10n.grandTotalLabel,
        value: l10n.standaloneReceiptSampleAmountValue,
        emphasize: true,
      ),
      StandaloneReceiptTotalDraft(
        label: l10n.paidAmountLabel,
        value: l10n.standaloneReceiptSampleAmountValue,
      ),
    ]);
  }

  String _printerStatusSummary(AppLocalizations l10n) {
    final StandaloneReceiptPrinterStatus? status = _printerStatus;
    if (status == null) {
      return l10n.printerSetupLoadingMessage;
    }
    if (!status.isConfigured) {
      return l10n.standaloneReceiptPrinterNotConfiguredMessage(
        _printerInterfaceLabel(l10n, status.interface),
      );
    }
    return l10n.standaloneReceiptPrinterSummaryMessage(
      _printerInterfaceLabel(l10n, status.interface),
      status.printerName!,
      status.paperSize!.label,
    );
  }

  String _printerInterfaceLabel(
    AppLocalizations l10n,
    PrinterInterface interface,
  ) {
    return switch (interface) {
      PrinterInterface.bluetooth => l10n.bluetoothLabel,
      PrinterInterface.usb => l10n.usbLabel,
      PrinterInterface.wifi => 'Wi-Fi',
    };
  }

  AppReceiptFormInput _buildInput() {
    return AppReceiptFormInput(
      title: _titleController.text,
      subtitle: _subtitleController.text,
      metadata: _metadataDrafts
          .map((StandaloneReceiptMetaDraft draft) => draft.toInput())
          .toList(growable: false),
      items: _itemDrafts
          .map((StandaloneReceiptItemDraft draft) => draft.toInput())
          .toList(growable: false),
      totals: _totalDrafts
          .map((StandaloneReceiptTotalDraft draft) => draft.toInput())
          .toList(growable: false),
      footerLines: _footerController.text
          .split('\n')
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList(growable: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return ColoredBox(
      color: theme.colorScheme.surfaceContainer,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: <Widget>[
                Builder(
                  builder: (BuildContext drawerContext) {
                    return IconButton(
                      onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                      icon: const Icon(Icons.menu_rounded),
                    );
                  },
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.receiptFormTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _isPrinting ? null : _printReceipt,
                  icon: const Icon(Icons.print_rounded),
                  label: Text(_isPrinting ? l10n.printingLabel : l10n.printLabel),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                Text(
                  l10n.standaloneReceiptIntroMessage,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                StandaloneReceiptSectionCard(
                  title: l10n.currentPrinterLabel,
                  subtitle: l10n.standaloneReceiptCurrentPrinterDescription,
                  trailing: FilledButton.tonal(
                    onPressed: () => context.go(AppNavigationConfig.printerSetupRoute),
                    child: Text(l10n.openSetupLabel),
                  ),
                  child: _isLoadingPrinter
                      ? const Center(child: CircularProgressIndicator())
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _printerStatusSummary(l10n),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: _loadPrinterStatus,
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(l10n.refreshPrinterStatusLabel),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                StandaloneReceiptSectionCard(
                  title: l10n.headerLabel,
                  subtitle: l10n.standaloneReceiptHeaderDescription,
                  child: Column(
                    children: <Widget>[
                      TextField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText: l10n.receiptTitleLabel,
                          hintText: l10n.receiptTitleHint,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _subtitleController,
                        decoration: InputDecoration(
                          labelText: l10n.subtitleLabel,
                          hintText: l10n.subtitleHint,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StandaloneReceiptSectionCard(
                  title: l10n.metadataLabel,
                  subtitle: l10n.standaloneReceiptMetadataDescription,
                  trailing: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() {
                        _metadataDrafts.add(StandaloneReceiptMetaDraft());
                      });
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addRowLabel),
                  ),
                  child: Column(
                    children: <Widget>[
                      for (int index = 0; index < _metadataDrafts.length; index++)
                        StandaloneReceiptMetaRowEditor(
                          index: index,
                          draft: _metadataDrafts[index],
                          onRemove: () {
                            setState(() {
                              final StandaloneReceiptMetaDraft removed =
                                  _metadataDrafts.removeAt(index);
                              removed.dispose();
                            });
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StandaloneReceiptSectionCard(
                  title: l10n.itemsLabel,
                  subtitle: l10n.standaloneReceiptItemsDescription,
                  trailing: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() {
                        _itemDrafts.add(StandaloneReceiptItemDraft());
                      });
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addItemLabel),
                  ),
                  child: Column(
                    children: <Widget>[
                      for (int index = 0; index < _itemDrafts.length; index++)
                        StandaloneReceiptItemEditor(
                          index: index,
                          draft: _itemDrafts[index],
                          onRemove: () {
                            setState(() {
                              final StandaloneReceiptItemDraft removed =
                                  _itemDrafts.removeAt(index);
                              removed.dispose();
                            });
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StandaloneReceiptSectionCard(
                  title: l10n.totalsLabel,
                  subtitle: l10n.standaloneReceiptTotalsDescription,
                  trailing: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() {
                        _totalDrafts.add(StandaloneReceiptTotalDraft());
                      });
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.addTotalLabel),
                  ),
                  child: Column(
                    children: <Widget>[
                      for (int index = 0; index < _totalDrafts.length; index++)
                        StandaloneReceiptTotalRowEditor(
                          index: index,
                          draft: _totalDrafts[index],
                          onRemove: () {
                            setState(() {
                              final StandaloneReceiptTotalDraft removed =
                                  _totalDrafts.removeAt(index);
                              removed.dispose();
                            });
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StandaloneReceiptSectionCard(
                  title: l10n.footerLabel,
                  subtitle: l10n.standaloneReceiptFooterDescription,
                  child: TextField(
                    controller: _footerController,
                    minLines: 2,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: l10n.footerLinesLabel,
                      hintText: l10n.footerLinesHint,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isPrinting ? null : _printReceipt,
                  icon: const Icon(Icons.print_rounded),
                  label: Text(l10n.printReceiptLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
