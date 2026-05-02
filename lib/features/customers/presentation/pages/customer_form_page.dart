import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/customer_entity.dart';
import '../controllers/customers_controller.dart';

class CustomerFormPage extends ConsumerStatefulWidget {
  const CustomerFormPage({super.key, this.customerId});

  final String? customerId;

  bool get isEdit => customerId != null;

  @override
  ConsumerState<CustomerFormPage> createState() => _CustomerFormPageState();
}

class _CustomerFormPageState extends ConsumerState<CustomerFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _customerIdController;
  late final TextEditingController _customerNameController;
  late final TextEditingController _customerTypeController;
  late final TextEditingController _customerGroupController;
  late final TextEditingController _territoryController;
  late final TextEditingController _defaultPriceListController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneNumberController;

  List<String> _customerGroupOptions = const <String>[];
  List<String> _territoryOptions = const <String>[];
  List<String> _defaultPriceListOptions = const <String>[];
  String? _customerType;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _customerIdController = TextEditingController();
    _customerNameController = TextEditingController();
    _customerTypeController = TextEditingController();
    _customerGroupController = TextEditingController();
    _territoryController = TextEditingController();
    _defaultPriceListController = TextEditingController();
    _emailController = TextEditingController();
    _phoneNumberController = TextEditingController();
    _customerType = 'Company';
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _customerIdController.dispose();
    _customerNameController.dispose();
    _customerTypeController.dispose();
    _customerGroupController.dispose();
    _territoryController.dispose();
    _defaultPriceListController.dispose();
    _emailController.dispose();
    _phoneNumberController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final CustomersController controller = ref.read(
      customersControllerProvider.notifier,
    );

    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      () async {
        try {
          return await controller.fetchCustomerGroups();
        } catch (_) {
          return const <String>[];
        }
      }(),
      () async {
        try {
          return await controller.fetchTerritories();
        } catch (_) {
          return const <String>[];
        }
      }(),
      () async {
        try {
          return await controller.fetchPriceLists();
        } catch (_) {
          return const <String>[];
        }
      }(),
      if (widget.isEdit)
        () async {
          try {
            return await controller.getCustomerDetail(widget.customerId!);
          } catch (error) {
            return error;
          }
        }()
      else
        Future<Object?>.value(null),
    ]);

    List<String> customerGroups =
        (results[0] as List<String>?) ?? const <String>[];
    List<String> territories =
        (results[1] as List<String>?) ?? const <String>[];
    List<String> priceLists =
        (results[2] as List<String>?) ?? const <String>[];
    String? errorMessage;

    String customerId = '';
    String customerName = '';
    String customerType = _customerType ?? 'Company';
    String customerGroup = '';
    String territory = '';
    String defaultPriceList = '';
    String email = '';
    String phoneNumber = '';

    if (widget.isEdit) {
      final Object? detailResult = results[3];
      if (detailResult is CustomerEntity) {
        final CustomerEntity customer = detailResult;
        customerId = customer.id;
        customerName = customer.customerName;
        customerType = customer.customerType.trim().isEmpty
            ? 'Company'
            : customer.customerType.trim();
        customerGroup = customer.customerGroup.trim();
        territory = customer.territory.trim();
        defaultPriceList = customer.defaultPriceList.trim();
        email = customer.email.trim();
        phoneNumber = customer.phoneNumber.trim();
      } else if (detailResult != null) {
        errorMessage = detailResult.toString();
      }
    }

    if (!mounted) {
      return;
    }

    final List<String> mergedGroups = _mergeWithCurrent(
      customerGroups,
      customerGroup,
    );
    final List<String> mergedTerritories = _mergeWithCurrent(
      territories,
      territory,
    );
    final List<String> mergedPriceLists = _mergeWithCurrent(
      priceLists,
      defaultPriceList,
    );

    setState(() {
      _customerGroupOptions = mergedGroups;
      _territoryOptions = mergedTerritories;
      _defaultPriceListOptions = mergedPriceLists;

      if (widget.isEdit && errorMessage == null) {
        _customerIdController.text = customerId;
        _customerNameController.text = customerName;
        _customerType = customerType;
        _customerTypeController.text = customerType;
        _customerGroupController.text = customerGroup;
        _territoryController.text = territory;
        _defaultPriceListController.text = defaultPriceList;
        _emailController.text = email;
        _phoneNumberController.text = phoneNumber;
      }
      if (!widget.isEdit) {
        _customerTypeController.text = _customerType ?? 'Company';
      }

      if (widget.isEdit &&
          _customerGroupController.text.trim().isEmpty &&
          _customerGroupOptions.isNotEmpty) {
        _customerGroupController.text = _customerGroupOptions.first;
      }
      if (widget.isEdit &&
          _territoryController.text.trim().isEmpty &&
          _territoryOptions.isNotEmpty) {
        _territoryController.text = _territoryOptions.first;
      }

      _loading = false;
      _errorMessage = errorMessage;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final String selectedType = (_customerType ?? '').trim();
    final failure = widget.isEdit
        ? await ref
              .read(customersControllerProvider.notifier)
              .updateCustomer(
                id: widget.customerId!,
                customerName: _customerNameController.text,
                customerType: selectedType,
                customerGroup: _customerGroupController.text,
                territory: _territoryController.text,
                defaultPriceList: _defaultPriceListController.text,
                email: _emailController.text,
                phoneNumber: _phoneNumberController.text,
              )
        : await ref
              .read(customersControllerProvider.notifier)
              .createCustomer(
                customerId: _customerIdController.text,
                customerName: _customerNameController.text,
                customerType: selectedType,
                customerGroup: _customerGroupController.text,
                territory: _territoryController.text,
                defaultPriceList: _defaultPriceListController.text,
                email: _emailController.text,
                phoneNumber: _phoneNumberController.text,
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

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    context.showAppSuccess(widget.isEdit
        ? l10n.updatedSuccessfullyMessage(l10n.customerLabel)
        : l10n.createdSuccessfullyMessage(l10n.customerLabel));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.customers,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;
    final List<String> customerTypeOptions = _customerTypeOptions();

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.customerLabel)
              : l10n.createTitle(l10n.customerLabel),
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
                          AppFieldLabel(label: '${l10n.customerNameLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _customerNameController,
                            decoration: InputDecoration(
                              hintText: l10n.customerNameLabel,
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.customerNameLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: '${l10n.customerTypeLabel} *'),
                          AppSearchableMenuField(
                            controller: _customerTypeController,
                            hintText: l10n.customerTypeLabel,
                            options: customerTypeOptions,
                            onSelected: isBusy
                                ? null
                                : (String? value) {
                                    setState(() {
                                      _customerType = value;
                                      _customerTypeController.text =
                                          (value ?? '').trim();
                                    });
                                  },
                            validator: (String? value) {
                              if ((_customerType ?? '').trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.customerTypeLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: '${l10n.customerGroupLabel} *'),
                          if (_customerGroupOptions.isNotEmpty)
                            AppSearchableMenuField(
                              controller: _customerGroupController,
                              hintText: l10n.customerGroupLabel,
                              options: _customerGroupOptions,
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _customerGroupController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                              validator: (String? value) {
                                if (_customerGroupController.text.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.customerGroupLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _customerGroupController,
                              decoration: InputDecoration(
                                hintText: l10n.customerGroupLabel,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.customerGroupLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: '${l10n.territoryLabel} *'),
                          if (_territoryOptions.isNotEmpty)
                            AppSearchableMenuField(
                              controller: _territoryController,
                              hintText: l10n.territoryLabel,
                              options: _territoryOptions,
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _territoryController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                              validator: (String? value) {
                                if (_territoryController.text.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.territoryLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _territoryController,
                              decoration: InputDecoration(
                                hintText: l10n.territoryLabel,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.territoryLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.defaultPriceListLabel),
                          if (_defaultPriceListOptions.isNotEmpty)
                            AppSearchableMenuField(
                              controller: _defaultPriceListController,
                              hintText: l10n.defaultPriceListLabel,
                              options: _defaultPriceListOptions,
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _defaultPriceListController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _defaultPriceListController,
                              decoration: InputDecoration(
                                hintText: l10n.defaultPriceListLabel,
                              ),
                            ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.emailLabel),
                          AppHoverClearTextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              hintText: l10n.emailLabel,
                            ),
                            validator: _validateEmail,
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.phoneNumberLabel),
                          AppHoverClearTextFormField(
                            controller: _phoneNumberController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              hintText: l10n.phoneNumberLabel,
                            ),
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

  List<String> _customerTypeOptions() {
    const List<String> defaults = <String>['Company', 'Individual'];
    final String current = (_customerType ?? '').trim();
    if (current.isEmpty || defaults.contains(current)) {
      return defaults;
    }
    return <String>[current, ...defaults];
  }

  List<String> _mergeWithCurrent(List<String> source, String currentValue) {
    final String normalizedCurrent = currentValue.trim();
    if (normalizedCurrent.isEmpty || source.contains(normalizedCurrent)) {
      return source;
    }
    return <String>[normalizedCurrent, ...source];
  }

  String? _validateEmail(String? value) {
    final String normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return null;
    }
    final bool isValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(
      normalized,
    );
    if (!isValid) {
      return 'Enter a valid email address';
    }
    return null;
  }
}
