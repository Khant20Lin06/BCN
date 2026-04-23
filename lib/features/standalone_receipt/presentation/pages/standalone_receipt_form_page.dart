import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/printing/app_receipt_form_input.dart';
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

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: 'POS Receipt');
    _subtitleController = TextEditingController(
      text: 'Create a standalone receipt from this form.',
    );
    _footerController = TextEditingController(text: 'Thank you');
    _metadataDrafts.addAll(<StandaloneReceiptMetaDraft>[
      StandaloneReceiptMetaDraft(label: 'Invoice', value: 'ACC-SINV-2026-0001'),
      StandaloneReceiptMetaDraft(label: 'Date', value: '22/04/2026'),
      StandaloneReceiptMetaDraft(label: 'Customer', value: 'Walk In'),
    ]);
    _itemDrafts.add(
      StandaloneReceiptItemDraft(
        title: 'Spicy noodles',
        quantityLabel: 'Qty 2 Nos',
        amountLabel: 'MMK 4,000.00',
        subtitle: 'Unit MMK 2,000.00',
      ),
    );
    _totalDrafts.addAll(<StandaloneReceiptTotalDraft>[
      StandaloneReceiptTotalDraft(
        label: 'Grand Total',
        value: 'MMK 4,000.00',
        emphasize: true,
      ),
      StandaloneReceiptTotalDraft(
        label: 'Paid Amount',
        value: 'MMK 4,000.00',
      ),
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPrinterStatus();
    });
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
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      context.showAppError('Enter a receipt title before printing.');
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
        context.showAppSuccess(result.message);
        return;
      }
      context.showAppError(result.message);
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
      context.showAppError('Unable to print the receipt right now.');
    } finally {
      if (mounted) {
        setState(() {
          _isPrinting = false;
        });
      }
    }
  }

  void _showPrintingDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const AlertDialog(
          content: Row(
            children: <Widget>[
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
              SizedBox(width: 14),
              Expanded(child: Text('Preparing and sending receipt to printer...')),
            ],
          ),
        );
      },
    );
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
                    'Receipt Form',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _isPrinting ? null : _printReceipt,
                  icon: const Icon(Icons.print_rounded),
                  label: Text(_isPrinting ? 'Printing...' : 'Print'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                Text(
                  'This is a standalone receipt builder. It does not depend on Sales Invoice data and prints directly using the saved printer setup.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                StandaloneReceiptSectionCard(
                  title: 'Current Printer',
                  subtitle:
                      'Direct print uses the saved setup. Change the printer once in Printer Setup if needed.',
                  trailing: FilledButton.tonal(
                    onPressed: () => context.go(AppNavigationConfig.printerSetupRoute),
                    child: const Text('Open Setup'),
                  ),
                  child: _isLoadingPrinter
                      ? const Center(child: CircularProgressIndicator())
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _printerStatus?.summary ??
                                  'Printer setup is loading...',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: _loadPrinterStatus,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Refresh Printer Status'),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                StandaloneReceiptSectionCard(
                  title: 'Header',
                  subtitle: 'Main title and optional subtitle.',
                  child: Column(
                    children: <Widget>[
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Receipt title',
                          hintText: 'POS Receipt',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _subtitleController,
                        decoration: const InputDecoration(
                          labelText: 'Subtitle',
                          hintText: 'ACC-SINV-2026-0001',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StandaloneReceiptSectionCard(
                  title: 'Metadata',
                  subtitle: 'Label/value rows shown under the title.',
                  trailing: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() {
                        _metadataDrafts.add(StandaloneReceiptMetaDraft());
                      });
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Row'),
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
                  title: 'Items',
                  subtitle: 'Each row prints as a receipt item.',
                  trailing: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() {
                        _itemDrafts.add(StandaloneReceiptItemDraft());
                      });
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Item'),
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
                  title: 'Totals',
                  subtitle: 'Summary rows shown near the bottom.',
                  trailing: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() {
                        _totalDrafts.add(StandaloneReceiptTotalDraft());
                      });
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Total'),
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
                  title: 'Footer',
                  subtitle: 'One line per footer row.',
                  child: TextField(
                    controller: _footerController,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Footer lines',
                      hintText: 'Thank you\nVisit again',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isPrinting ? null : _printReceipt,
                  icon: const Icon(Icons.print_rounded),
                  label: const Text('Print Receipt'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
