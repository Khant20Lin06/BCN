import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/batch_entity.dart';
import '../controllers/batches_controller.dart';

class BatchFormPage extends ConsumerStatefulWidget {
  const BatchFormPage({super.key, this.batchId});

  final String? batchId;

  bool get isEdit => batchId != null;

  @override
  ConsumerState<BatchFormPage> createState() => _BatchFormPageState();
}

class _BatchFormPageState extends ConsumerState<BatchFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _batchIdController;
  late final TextEditingController _itemController;
  late final TextEditingController _manufacturingDateController;
  late final TextEditingController _expiryDateController;

  List<BatchItemOption> _itemOptions = const <BatchItemOption>[];
  String? _selectedItemId;
  String _selectedItemLabel = '';
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _batchIdController = TextEditingController();
    _itemController = TextEditingController();
    _manufacturingDateController = TextEditingController();
    _expiryDateController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _batchIdController.dispose();
    _itemController.dispose();
    _manufacturingDateController.dispose();
    _expiryDateController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    List<BatchItemOption> itemOptions = const <BatchItemOption>[];
    BatchEntity? batch;
    String? errorMessage;

    try {
      itemOptions = await ref
          .read(batchesControllerProvider.notifier)
          .fetchInitialItemOptions();
    } catch (_) {
      itemOptions = const <BatchItemOption>[];
    }

    if (widget.isEdit) {
      try {
        batch = await ref
            .read(batchesControllerProvider.notifier)
            .getBatchDetail(widget.batchId!);
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _itemOptions = itemOptions;
      if (batch != null) {
        _batchIdController.text = batch.displayBatchId;
        _itemController.text = batch.item;
        _selectedItemId = batch.item.trim().isEmpty ? null : batch.item.trim();
        _selectedItemLabel = batch.item.trim();
        _manufacturingDateController.text = AppDateFormat.formatDisplayDate(
          batch.manufacturingDate,
        );
        _expiryDateController.text = AppDateFormat.formatDisplayDate(
          batch.expiryDate,
        );
      }
      _loading = false;
      _errorMessage = errorMessage;
    });
  }

  Future<List<AppMenuEntry>> _searchBatchItemEntries(String query) async {
    try {
      final List<BatchItemOption> options = query.trim().isEmpty
          ? await ref.read(batchesControllerProvider.notifier).fetchInitialItemOptions()
          : await ref
                .read(batchesControllerProvider.notifier)
                .fetchItemOptions(query: query);
      if (!mounted) {
        return const <AppMenuEntry>[];
      }
      setState(() {
        _itemOptions = options;
      });
      return options
          .map(
            (BatchItemOption option) =>
                AppMenuEntry(value: option.value, label: option.label),
          )
          .toList(growable: false);
    } catch (_) {
      return const <AppMenuEntry>[];
    }
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final DateTime now = DateTime.now();
    final DateTime initial =
        AppDateFormat.parseFlexibleDate(controller.text.trim()) ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 30),
      lastDate: DateTime(now.year + 30),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      controller.text = AppDateFormat.formatDisplayDate(picked);
    });
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final BatchesController controller = ref.read(
      batchesControllerProvider.notifier,
    );
    final failure = widget.isEdit
        ? await controller.updateBatch(
            id: widget.batchId!,
            manufacturingDate: AppDateFormat.toServerDateString(
              _manufacturingDateController.text.trim(),
            ),
            expiryDate: AppDateFormat.toServerDateString(
              _expiryDateController.text.trim(),
            ),
          )
        : await controller.createBatch(
            batchId: _batchIdController.text,
            item: _selectedItemId ?? '',
            manufacturingDate: AppDateFormat.toServerDateString(
              _manufacturingDateController.text.trim(),
            ),
            expiryDate: AppDateFormat.toServerDateString(
              _expiryDateController.text.trim(),
            ),
          );

    if (!mounted) {
      return;
    }

    setState(() {
      _submitting = false;
    });

    if (failure != null) {
      context.showAppFailure(failure);
      return;
    }

    context.showAppSuccess(
      widget.isEdit ? l10n.batchUpdatedMessage : l10n.batchCreatedMessage,
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.batches,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit ? l10n.editBatchTitle : l10n.createBatchTitle,
          busy: isBusy,
          canSubmit: canSubmit,
          onBack: () => context.pop(),
          onSave: _save,
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: IgnorePointer(
                    ignoring: !canSubmit || isBusy,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (_errorMessage != null)
                            AppLoadErrorReporter(
                              message: _errorMessage!,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          AppFieldLabel(label: '${l10n.batchIdLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _batchIdController,
                            readOnly: widget.isEdit,
                            decoration: const InputDecoration(
                              hintText: 'BATCH-0001',
                            ),
                            validator: (String? value) {
                              if ((value ?? '').trim().isEmpty) {
                                return l10n.batchIdRequiredMessage;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: '${l10n.itemLabel} *'),
                          if (widget.isEdit)
                            AppHoverClearTextFormField(
                              controller: _itemController,
                              readOnly: true,
                              decoration: InputDecoration(
                                hintText: l10n.itemLabel,
                              ),
                              validator: (String? value) {
                                if ((value ?? '').trim().isEmpty) {
                                  return l10n.itemRequiredMessage;
                                }
                                return null;
                              },
                            )
                          else
                            AppSearchableValueField(
                              key: ValueKey<String>(
                                'batch-item-${_selectedItemId ?? ''}',
                              ),
                              value: _selectedItemId,
                              displayText: _selectedItemLabel,
                              hintText: l10n.searchBatchItemsHint,
                              entries: _itemOptions
                                  .map(
                                    (BatchItemOption option) => AppMenuEntry(
                                      value: option.value,
                                      label: option.label,
                                    ),
                                  )
                                  .toList(growable: false),
                              search: _searchBatchItemEntries,
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      final String normalized =
                                          (value ?? '').trim();
                                      final BatchItemOption? selected = _itemOptions
                                          .cast<BatchItemOption?>()
                                          .firstWhere(
                                            (BatchItemOption? option) =>
                                                option?.value == normalized,
                                            orElse: () => null,
                                          );
                                      setState(() {
                                        _selectedItemId = normalized.isEmpty
                                            ? null
                                            : normalized;
                                        _selectedItemLabel =
                                            selected?.label.trim() ?? '';
                                        _itemController.text =
                                            selected?.label.trim() ?? '';
                                      });
                                    },
                              validator: (String? value) {
                                if ((_selectedItemId ?? '').trim().isEmpty) {
                                  return l10n.itemRequiredMessage;
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.manufacturingDateLabel),
                          AppHoverClearTextFormField(
                            controller: _manufacturingDateController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: AppDateFormat.currentFrappeDateFormat,
                              suffixIcon: IconButton(
                                onPressed: isBusy
                                    ? null
                                    : () => _pickDate(
                                          _manufacturingDateController,
                                        ),
                                icon: const Icon(Icons.calendar_today_outlined),
                              ),
                            ),
                            validator: (String? value) {
                              final String text = (value ?? '').trim();
                              if (text.isNotEmpty &&
                                  AppDateFormat.parseFlexibleDate(text) == null) {
                                return l10n.manufacturingDateMustBeValidMessage;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.expiryDateLabel),
                          AppHoverClearTextFormField(
                            controller: _expiryDateController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: AppDateFormat.currentFrappeDateFormat,
                              suffixIcon: IconButton(
                                onPressed: isBusy
                                    ? null
                                    : () => _pickDate(_expiryDateController),
                                icon: const Icon(Icons.calendar_today_outlined),
                              ),
                            ),
                            validator: (String? value) {
                              final String text = (value ?? '').trim();
                              if (text.isNotEmpty &&
                                  AppDateFormat.parseFlexibleDate(text) == null) {
                                return l10n.expiryDateMustBeValidMessage;
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

}
