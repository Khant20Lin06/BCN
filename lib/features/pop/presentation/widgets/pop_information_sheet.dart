import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import '../../domain/entities/pop_models.dart';
import '../controllers/pop_checkout_draft_controller.dart';

class PopInformationSheet extends ConsumerStatefulWidget {
  const PopInformationSheet({
    super.key,
    required this.initialDraft,
    required this.totalAmount,
    this.title = 'User Information',
    this.submitLabel = 'Save Information',
  });

  final PopCheckoutDraft initialDraft;
  final double totalAmount;
  final String title;
  final String submitLabel;

  @override
  ConsumerState<PopInformationSheet> createState() =>
      _PopInformationSheetState();
}

class _PopInformationSheetState extends ConsumerState<PopInformationSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyController;
  late final TextEditingController _warehouseController;
  late final TextEditingController _currencyController;
  late final TextEditingController _postingDateController;
  late final TextEditingController _dueDateController;
  String? _selectedSupplier;
  String _selectedSupplierLabel = '';

  List<String> _companyOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _currencyOptions = const <String>[];
  bool _loadingCompanies = true;
  bool _loadingWarehouses = true;
  bool _loadingCurrencies = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedSupplier = widget.initialDraft.supplier.trim().isEmpty
        ? null
        : widget.initialDraft.supplier.trim();
    _selectedSupplierLabel = _selectedSupplier ?? '';
    _companyController = TextEditingController(
      text: widget.initialDraft.company,
    );
    _warehouseController = TextEditingController(
      text: widget.initialDraft.warehouse,
    );
    _currencyController = TextEditingController(
      text: widget.initialDraft.currency,
    );
    _postingDateController = TextEditingController(
      text: _displayDate(widget.initialDraft.postingDate),
    );
    _dueDateController = TextEditingController(
      text: _displayDate(widget.initialDraft.dueDate),
    );
    unawaited(_bootstrapLookups());
  }

  @override
  void dispose() {
    _companyController.dispose();
    _warehouseController.dispose();
    _currencyController.dispose();
    _postingDateController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, insets.bottom + 16),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              AppRemoteSearchValueField(
                value: _selectedSupplier,
                displayText: _selectedSupplierLabel,
                hintText: 'Search supplier',
                searchTitle: 'Select supplier',
                searchHintText: 'Search supplier...',
                search: _searchSupplierEntries,
                validator: (String? value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Supplier is required';
                  }
                  return null;
                },
                onSelected: (AppMenuEntry? entry) {
                  setState(() {
                    _selectedSupplier = entry?.value.trim().isEmpty ?? true
                        ? null
                        : entry!.value.trim();
                    _selectedSupplierLabel = entry?.label.trim() ?? '';
                  });
                },
              ),
              const SizedBox(height: 12),
              if (_loadingCompanies && _companyOptions.isEmpty)
                const AppLoadingValueField(label: 'Loading companies...')
              else
                AppSearchableMenuField(
                  controller: _companyController,
                  hintText: 'Search company',
                  options: _companyOptions,
                  validator: (String? value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Company is required';
                    }
                    return null;
                  },
                  onSelected: (String? value) {
                    _companyController.text = (value ?? '').trim();
                  },
                ),
              const SizedBox(height: 12),
              if (_loadingWarehouses && _warehouseOptions.isEmpty)
                const AppLoadingValueField(label: 'Loading warehouses...')
              else
                AppSearchableMenuField(
                  controller: _warehouseController,
                  hintText: 'Search warehouse',
                  options: _warehouseOptions,
                  validator: (String? value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Warehouse is required';
                    }
                    return null;
                  },
                  onSelected: (String? value) {
                    _warehouseController.text = (value ?? '').trim();
                  },
                ),
              const SizedBox(height: 12),
              if (_loadingCurrencies && _currencyOptions.isEmpty)
                const AppLoadingValueField(label: 'Loading currencies...')
              else
                AppSearchableMenuField(
                  controller: _currencyController,
                  hintText: 'Search currency',
                  options: _currencyOptions,
                  validator: (String? value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Currency is required';
                    }
                    return null;
                  },
                  onSelected: (String? value) {
                    _currencyController.text = (value ?? '').trim();
                  },
                ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                controller: _postingDateController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Posting Date',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today_rounded),
                ),
                validator: (String? value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Posting date is required';
                  }
                  return null;
                },
                onTap: () => _pickDate(_postingDateController),
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                controller: _dueDateController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Due Date',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today_rounded),
                ),
                validator: (String? value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Due date is required';
                  }
                  return null;
                },
                onTap: () => _pickDate(_dueDateController),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey<String>('pop-info-submit-button'),
                  onPressed: _isBusy ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Text(widget.submitLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _isBusy =>
      _loadingCompanies ||
      _loadingWarehouses ||
      _loadingCurrencies ||
      _submitting;

  Future<void> _bootstrapLookups() async {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';

    PosProfileEntity? posProfile;
    if (username.isNotEmpty) {
      try {
        posProfile = await ref
            .read(posProfilesControllerProvider.notifier)
            .getDefaultPosProfileForUser(username);
      } catch (_) {
        posProfile = null;
      }
    }

    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      () async {
        try {
          return await controller.fetchCompanyOptions();
        } catch (_) {
          return const <String>[];
        }
      }(),
      () async {
        try {
          return await controller.fetchWarehouseOptions();
        } catch (_) {
          return const <String>[];
        }
      }(),
      () async {
        try {
          return await controller.fetchCurrencyOptions();
        } catch (_) {
          return const <String>[];
        }
      }(),
    ]);

    if (!mounted) {
      return;
    }

    setState(() {
      if (_companyController.text.trim().isEmpty) {
        _companyController.text = posProfile?.company.trim() ?? '';
      }
      if (_warehouseController.text.trim().isEmpty) {
        _warehouseController.text = posProfile?.warehouse.trim() ?? '';
      }
      if (_currencyController.text.trim().isEmpty) {
        _currencyController.text = posProfile?.currency.trim() ?? '';
      }
      _companyOptions = _mergeStringOptions(
        results[0] as List<String>? ?? const <String>[],
        _companyController.text,
      );
      _warehouseOptions = _mergeStringOptions(
        results[1] as List<String>? ?? const <String>[],
        _warehouseController.text,
      );
      _currencyOptions = _mergeStringOptions(
        results[2] as List<String>? ?? const <String>[],
        _currencyController.text,
      );
      _loadingCompanies = false;
      _loadingWarehouses = false;
      _loadingCurrencies = false;
    });
  }

  Future<List<AppMenuEntry>> _searchSupplierEntries(String query) async {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final List<PurchaseInvoiceSupplierOption> options = query.trim().isEmpty
        ? await controller.fetchInitialSupplierOptions()
        : await controller.searchSupplierOptions(query: query);
    return options
        .map(
          (PurchaseInvoiceSupplierOption option) =>
              AppMenuEntry(value: option.value, label: option.label),
        )
        .toList(growable: false);
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final DateTime initialDate =
        AppDateFormat.parseFlexibleDate(controller.text.trim()) ??
        DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted || picked == null) {
      return;
    }
    controller.text = AppDateFormat.formatDisplayDate(picked);
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final PopCheckoutDraft draft = widget.initialDraft.copyWith(
      supplier: (_selectedSupplier ?? '').trim(),
      company: _companyController.text.trim(),
      warehouse: _warehouseController.text.trim(),
      postingDate: AppDateFormat.toServerDateString(
        _postingDateController.text.trim(),
        fallback: widget.initialDraft.postingDate.trim(),
      ),
      dueDate: AppDateFormat.toServerDateString(
        _dueDateController.text.trim(),
        fallback: widget.initialDraft.dueDate.trim(),
      ),
      currency: _currencyController.text.trim(),
      status: PopCheckoutStatus.open,
      serverInvoiceId: '',
    );
    setState(() => _submitting = true);
    try {
      await ref
          .read(popCheckoutDraftProvider.notifier)
          .saveUserInfo(
            supplier: draft.supplier,
            company: draft.company,
            warehouse: draft.warehouse,
            postingDate: draft.postingDate,
            dueDate: draft.dueDate,
            currency: draft.currency,
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(draft);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _displayDate(String raw) {
    final DateTime? parsed = AppDateFormat.parseFlexibleDate(raw.trim());
    if (parsed == null) {
      return raw.trim();
    }
    return AppDateFormat.formatDisplayDate(parsed);
  }

  List<String> _mergeStringOptions(List<String> source, String current) {
    final Set<String> merged = <String>{
      ...source
          .map((String value) => value.trim())
          .where((String value) => value.isNotEmpty),
    };
    final String normalizedCurrent = current.trim();
    if (normalizedCurrent.isNotEmpty) {
      merged.add(normalizedCurrent);
    }
    final List<String> sorted = merged.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }
}
