import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../customers/presentation/controllers/customers_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../../domain/entities/pos_cart_models.dart';
import '../controllers/pos_checkout_draft_controller.dart';

class PosInformationSheet extends ConsumerStatefulWidget {
  const PosInformationSheet({
    super.key,
    required this.initialDraft,
    this.title = 'Check Out',
    this.submitLabel = 'Process To Payment',
  });

  final PosCheckoutDraft initialDraft;
  final String title;
  final String submitLabel;

  @override
  ConsumerState<PosInformationSheet> createState() =>
      _PosInformationSheetState();
}

class _PosInformationSheetState extends ConsumerState<PosInformationSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _warehouseController;
  late final TextEditingController _priceListController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneNumberController;
  late final TextEditingController _dateController;
  late String? _selectedCustomer;
  late DateTime _selectedDate;
  List<SalesInvoiceCustomerOption> _customerOptions =
      const <SalesInvoiceCustomerOption>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _priceListOptions = const <String>[];
  bool _loadingCustomers = true;
  bool _loadingWarehouses = true;
  bool _loadingPriceLists = true;
  bool _loadingCustomerDetails = false;
  bool _submitting = false;
  bool _priceListSeededFromPosProfile = false;
  String _posProfilePriceList = '';
  int _customerPrefillRequestId = 0;

  @override
  void initState() {
    super.initState();
    _selectedDate = _parseStoredDate(widget.initialDraft.date);
    _selectedCustomer = widget.initialDraft.customer.trim().isEmpty
        ? null
        : widget.initialDraft.customer.trim();
    _warehouseController = TextEditingController(
      text: widget.initialDraft.warehouse,
    );
    _priceListController = TextEditingController(
      text: widget.initialDraft.priceList,
    );
    _emailController = TextEditingController(text: widget.initialDraft.email);
    _phoneNumberController = TextEditingController(
      text: widget.initialDraft.phoneNumber,
    );
    _dateController = TextEditingController(
      text: widget.initialDraft.date.trim().isEmpty
          ? AppDateFormat.formatDisplayDate(_selectedDate)
          : _displayDate(widget.initialDraft.date),
    );
    unawaited(_bootstrapLookups());
  }

  @override
  void dispose() {
    _warehouseController.dispose();
    _priceListController.dispose();
    _emailController.dispose();
    _phoneNumberController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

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
              if (_loadingCustomers && _customerOptions.isEmpty)
                AppLoadingValueField(label: l10n.loadingCustomersLabel)
              else
                AppSearchableValueField(
                  value: _selectedCustomer,
                  hintText: l10n.searchCustomerNameHint,
                  entries: _customerOptions
                      .map(
                        (SalesInvoiceCustomerOption option) => AppMenuEntry(
                          value: option.value,
                          label: option.label,
                        ),
                      )
                      .toList(growable: false),
                  validator: (String? value) {
                    if ((value ?? '').trim().isEmpty) {
                      return l10n.customerRequiredMessage;
                    }
                    return null;
                  },
                  onSelected: (String? value) {
                    setState(() {
                      final String normalized = (value ?? '').trim();
                      _selectedCustomer = normalized.isEmpty
                          ? null
                          : normalized;
                    });
                    final String normalized = (value ?? '').trim();
                    if (normalized.isEmpty) {
                      setState(() {
                        _loadingCustomerDetails = false;
                        _priceListController.clear();
                        _emailController.clear();
                        _phoneNumberController.clear();
                      });
                      return;
                    }
                    unawaited(
                      _autoFillCustomerDetails(
                        normalized,
                        overwriteExistingValues: true,
                      ),
                    );
                  },
                  search: _searchCustomerEntries,
                ),
              const SizedBox(height: 12),
              if (_loadingWarehouses && _warehouseOptions.isEmpty)
                AppLoadingValueField(label: l10n.loadingWarehousesLabel)
              else
                AppSearchableMenuField(
                  controller: _warehouseController,
                  hintText: l10n.searchWarehouseHint,
                  options: _warehouseOptions,
                  validator: (String? value) {
                    if ((value ?? '').trim().isEmpty) {
                      return l10n.warehouseRequiredMessage;
                    }
                    return null;
                  },
                  onSelected: (String? value) {
                    _warehouseController.text = (value ?? '').trim();
                  },
                ),
              const SizedBox(height: 12),
              if (_loadingPriceLists && _priceListOptions.isEmpty)
                AppLoadingValueField(label: l10n.loadingPriceListsLabel)
              else if (_loadingCustomerDetails)
                AppLoadingValueField(label: l10n.updatingCustomerDetailsLabel)
              else if (_priceListOptions.isNotEmpty)
                AppSearchableMenuField(
                  controller: _priceListController,
                  hintText: l10n.searchPriceListHint,
                  options: _priceListOptions,
                  onSelected: (String? value) {
                    _priceListController.text = (value ?? '').trim();
                    _priceListSeededFromPosProfile = false;
                  },
                )
              else
                AppHoverClearTextFormField(
                  controller: _priceListController,
                  decoration: InputDecoration(
                    labelText: l10n.priceListLabel,
                    hintText: l10n.enterPriceListHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
              const SizedBox(height: 12),
              if (_loadingCustomerDetails)
                AppLoadingValueField(label: l10n.updatingEmailLabel)
              else
                AppHoverClearTextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: l10n.emailLabel,
                    hintText: l10n.enterEmailAddressHint,
                    border: const OutlineInputBorder(),
                  ),
                  validator: _validateEmail,
                ),
              const SizedBox(height: 12),
              if (_loadingCustomerDetails)
                AppLoadingValueField(label: l10n.updatingPhoneNumberLabel)
              else
                AppHoverClearTextFormField(
                  controller: _phoneNumberController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: l10n.phoneNumberLabel,
                    hintText: l10n.enterPhoneNumberHint,
                    border: const OutlineInputBorder(),
                  ),
                ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                controller: _dateController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: l10n.dateLabel,
                  border: const OutlineInputBorder(),
                  suffixIcon: const Icon(Icons.calendar_today_rounded),
                ),
                onTap: _pickDate,
                validator: (String? value) {
                  if ((value ?? '').trim().isEmpty) {
                    return l10n.dateRequiredMessage;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey<String>('pos-info-submit-button'),
                  onPressed: (_formBusy || _submitting) ? null : _submit,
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

  Future<void> _bootstrapLookups() async {
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    try {
      final List<Object?> results = await Future.wait<Object?>(
        <Future<Object?>>[
          () async {
            final String username =
                ref.read(authControllerProvider).session?.username.trim() ?? '';
            if (username.isEmpty) {
              return null;
            }
            try {
              return await ref
                  .read(posProfilesControllerProvider.notifier)
                  .getDefaultPosProfileForUser(username);
            } catch (_) {
              return null;
            }
          }(),
          () async {
            try {
              return await controller.fetchInitialCustomerOptions();
            } catch (_) {
              return null;
            }
          }(),
          () async {
            try {
              return await controller.fetchWarehouseOptions();
            } catch (_) {
              return null;
            }
          }(),
          () async {
            try {
              return await controller.fetchPriceListOptions();
            } catch (_) {
              return null;
            }
          }(),
        ],
      );
      if (!mounted) {
        return;
      }
      final posProfile = results[0] as dynamic;
      final List<SalesInvoiceCustomerOption> customerOptions =
          results[1] as List<SalesInvoiceCustomerOption>? ??
          const <SalesInvoiceCustomerOption>[];
      final List<String> warehouseOptions =
          results[2] as List<String>? ?? const <String>[];
      final List<String> priceListOptions =
          results[3] as List<String>? ?? const <String>[];
      final String seededCustomer = (posProfile?.customer as String? ?? '')
          .trim();
      final String seededPriceList = (posProfile?.priceList as String? ?? '')
          .trim();
      setState(() {
        if ((_selectedCustomer ?? '').trim().isEmpty &&
            seededCustomer.isNotEmpty) {
          _selectedCustomer = seededCustomer;
        }
        _posProfilePriceList = seededPriceList;
        if (_warehouseController.text.trim().isEmpty) {
          _warehouseController.text = (posProfile?.warehouse as String? ?? '')
              .trim();
        }
        if (_priceListController.text.trim().isEmpty) {
          _priceListController.text = seededPriceList;
          _priceListSeededFromPosProfile = seededPriceList.isNotEmpty;
        }
        _customerOptions = _mergeCustomerOptions(
          customerOptions,
          selectedCustomer: _selectedCustomer,
        );
        _warehouseOptions = _mergeWarehouseOptions(
          warehouseOptions,
          selectedWarehouse: _warehouseController.text,
        );
        _priceListOptions = _mergeStringOptions(
          priceListOptions,
          selectedValue: _priceListController.text,
        );
        _loadingCustomers = false;
        _loadingWarehouses = false;
        _loadingPriceLists = false;
      });
      final bool needsCustomerPrefill =
          (_selectedCustomer ?? '').trim().isNotEmpty &&
          (_priceListController.text.trim().isEmpty ||
              _emailController.text.trim().isEmpty ||
              _phoneNumberController.text.trim().isEmpty);
      if (needsCustomerPrefill) {
        unawaited(
          _autoFillCustomerDetails(
            _selectedCustomer!.trim(),
            overwriteExistingValues: false,
          ),
        );
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _customerOptions = _mergeCustomerOptions(
          const <SalesInvoiceCustomerOption>[],
          selectedCustomer: _selectedCustomer,
        );
        _warehouseOptions = _mergeWarehouseOptions(
          const <String>[],
          selectedWarehouse: _warehouseController.text,
        );
        _priceListOptions = _mergeStringOptions(
          const <String>[],
          selectedValue: _priceListController.text,
        );
        _loadingCustomers = false;
        _loadingWarehouses = false;
        _loadingPriceLists = false;
      });
    }
  }

  Future<List<AppMenuEntry>> _searchCustomerEntries(String query) async {
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    List<SalesInvoiceCustomerOption> options =
        const <SalesInvoiceCustomerOption>[];
    try {
      options = query.trim().isEmpty
          ? await controller.fetchInitialCustomerOptions()
          : await controller.searchCustomerOptions(query: query.trim());
    } catch (_) {
      options = _customerOptions;
    }
    if (mounted) {
      setState(() {
        _customerOptions = _mergeCustomerOptions(
          options,
          selectedCustomer: _selectedCustomer,
        );
      });
    }
    return options
        .map(
          (SalesInvoiceCustomerOption option) =>
              AppMenuEntry(value: option.value, label: option.label),
        )
        .toList(growable: false);
  }

  Future<void> _autoFillCustomerDetails(
    String customerId, {
    required bool overwriteExistingValues,
  }) async {
    final String normalizedCustomerId = customerId.trim();
    if (normalizedCustomerId.isEmpty) {
      return;
    }
    final int requestId = ++_customerPrefillRequestId;
    if (mounted) {
      setState(() {
        _loadingCustomerDetails = true;
      });
    }
    try {
      final customer = await ref
          .read(customersControllerProvider.notifier)
          .getCustomerDetail(normalizedCustomerId);
      if (!mounted ||
          requestId != _customerPrefillRequestId ||
          _selectedCustomer?.trim() != normalizedCustomerId) {
        return;
      }

      final String nextPriceList = customer.defaultPriceList.trim();
      final String nextEmail = customer.email.trim();
      final String nextPhoneNumber = customer.phoneNumber.trim();
      final String fallbackPriceList = nextPriceList.isNotEmpty
          ? nextPriceList
          : _posProfilePriceList.trim();

      setState(() {
        final bool shouldOverwritePriceList =
            overwriteExistingValues ||
            _priceListController.text.trim().isEmpty ||
            _priceListSeededFromPosProfile;
        if (shouldOverwritePriceList) {
          _priceListController.text = fallbackPriceList;
          _priceListSeededFromPosProfile =
              fallbackPriceList.isNotEmpty && nextPriceList.isEmpty;
        }
        if (overwriteExistingValues || _emailController.text.trim().isEmpty) {
          _emailController.text = nextEmail;
        }
        if (overwriteExistingValues ||
            _phoneNumberController.text.trim().isEmpty) {
          _phoneNumberController.text = nextPhoneNumber;
        }
        _priceListOptions = _mergeStringOptions(
          _priceListOptions,
          selectedValue: _priceListController.text,
        );
        _loadingCustomerDetails = false;
      });
    } catch (_) {
      if (!mounted || requestId != _customerPrefillRequestId) {
        return;
      }
      setState(() {
        _loadingCustomerDetails = false;
      });
      // Keep manually entered values if detail lookup fails.
    }
  }

  List<SalesInvoiceCustomerOption> _mergeCustomerOptions(
    List<SalesInvoiceCustomerOption> options, {
    required String? selectedCustomer,
  }) {
    final Map<String, SalesInvoiceCustomerOption> merged =
        <String, SalesInvoiceCustomerOption>{
          for (final SalesInvoiceCustomerOption option in options)
            option.value.trim(): option,
        };
    final String normalizedSelected = (selectedCustomer ?? '').trim();
    if (normalizedSelected.isNotEmpty &&
        !merged.containsKey(normalizedSelected)) {
      merged[normalizedSelected] = SalesInvoiceCustomerOption(
        value: normalizedSelected,
        label: normalizedSelected,
      );
    }
    return merged.values.toList(growable: false);
  }

  List<String> _mergeWarehouseOptions(
    List<String> options, {
    required String selectedWarehouse,
  }) {
    return _mergeStringOptions(options, selectedValue: selectedWarehouse);
  }

  List<String> _mergeStringOptions(
    List<String> options, {
    required String selectedValue,
  }) {
    final Set<String> merged = options
        .map((String option) => option.trim())
        .where((String option) => option.isNotEmpty)
        .toSet();
    final String normalizedSelected = selectedValue.trim();
    if (normalizedSelected.isNotEmpty) {
      merged.add(normalizedSelected);
    }
    return merged.toList(growable: false);
  }

  DateTime _parseStoredDate(String value) {
    return AppDateFormat.parseFlexibleDate(value.trim()) ?? DateTime.now();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _selectedDate = picked;
      _dateController.text = AppDateFormat.formatDisplayDate(picked);
    });
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final PosCheckoutDraft updatedDraft = widget.initialDraft.copyWith(
      customer: (_selectedCustomer ?? '').trim(),
      warehouse: _warehouseController.text.trim(),
      priceList: _priceListController.text.trim(),
      email: _emailController.text.trim(),
      phoneNumber: _phoneNumberController.text.trim(),
      date: AppDateFormat.toServerDateString(
        _dateController.text.trim(),
        fallback: AppDateFormat.formatServerDate(_selectedDate),
      ),
    );
    setState(() => _submitting = true);
    try {
      await ref
          .read(posCheckoutDraftProvider.notifier)
          .saveInfo(
            customer: updatedDraft.customer,
            warehouse: updatedDraft.warehouse,
            priceList: updatedDraft.priceList,
            email: updatedDraft.email,
            phoneNumber: updatedDraft.phoneNumber,
            date: updatedDraft.date,
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(updatedDraft);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String? _validateEmail(String? value) {
    final String normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return null;
    }
    final bool isValid = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(normalized);
    if (!isValid) {
      return AppLocalizations.of(context)!.validEmailAddressMessage;
    }
    return null;
  }

  String _displayDate(String raw) {
    final DateTime? parsed = AppDateFormat.parseFlexibleDate(raw.trim());
    if (parsed == null) {
      return raw.trim();
    }
    return AppDateFormat.formatDisplayDate(parsed);
  }

  bool get _formBusy =>
      _loadingCustomers ||
      _loadingWarehouses ||
      _loadingPriceLists ||
      _loadingCustomerDetails;
}
