import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/pos_profiles_controller.dart';

class PosProfileFormPage extends ConsumerStatefulWidget {
  const PosProfileFormPage({super.key, this.posProfileId});

  final String? posProfileId;

  bool get isEdit => posProfileId != null;

  @override
  ConsumerState<PosProfileFormPage> createState() => _PosProfileFormPageState();
}

class _PosProfileFormPageState extends ConsumerState<PosProfileFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _idController;
  late final TextEditingController _companyController;
  late final TextEditingController _warehouseController;
  late final TextEditingController _defaultStockUomController;
  late final TextEditingController _priceListController;
  late final TextEditingController _currencyController;
  late final TextEditingController _customerController;
  late final TextEditingController _modeOfPaymentController;
  late final TextEditingController _writeOffAccountController;
  late final TextEditingController _writeOffCostCenterController;

  List<String> _companyOptions = const <String>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _defaultStockUomOptions = const <String>[];
  List<String> _priceListOptions = const <String>[];
  List<String> _currencyOptions = const <String>[];
  List<String> _customerOptions = const <String>[];
  List<String> _modeOfPaymentOptions = const <String>[];
  List<String> _writeOffAccountOptions = const <String>[];
  List<String> _writeOffCostCenterOptions = const <String>[];

  String? _selectedCompany;
  String? _selectedWarehouse;
  String? _selectedDefaultStockUom;
  String? _selectedPriceList;
  String? _selectedCurrency;
  String? _selectedCustomer;
  String? _selectedModeOfPayment;
  String? _selectedWriteOffAccount;
  String? _selectedWriteOffCostCenter;

  bool _disabled = false;
  bool _loading = false;
  bool _submitting = false;
  bool _supportsDefaultStockUomField = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController();
    _companyController = TextEditingController();
    _warehouseController = TextEditingController();
    _defaultStockUomController = TextEditingController();
    _priceListController = TextEditingController();
    _currencyController = TextEditingController();
    _customerController = TextEditingController();
    _modeOfPaymentController = TextEditingController();
    _writeOffAccountController = TextEditingController();
    _writeOffCostCenterController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _idController.dispose();
    _companyController.dispose();
    _warehouseController.dispose();
    _defaultStockUomController.dispose();
    _priceListController.dispose();
    _currencyController.dispose();
    _customerController.dispose();
    _modeOfPaymentController.dispose();
    _writeOffAccountController.dispose();
    _writeOffCostCenterController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final PosProfilesController controller = ref.read(
      posProfilesControllerProvider.notifier,
    );
    bool supportsDefaultStockUomField = controller.supportsDefaultStockUomField;

    List<String> companies = const <String>[];
    List<String> warehouses = const <String>[];
    List<String> uoms = const <String>[];
    List<String> priceLists = const <String>[];
    List<String> currencies = const <String>[];
    List<String> customers = const <String>[];
    List<String> modeOfPayments = const <String>[];
    List<String> writeOffAccounts = const <String>[];
    List<String> writeOffCostCenters = const <String>[];
    String? errorMessage;

    try {
      companies = await controller.fetchCompanies();
    } catch (_) {}
    try {
      warehouses = await controller.fetchWarehouses();
    } catch (_) {}
    if (supportsDefaultStockUomField) {
      try {
        uoms = await controller.fetchUoms();
      } catch (_) {}
    }
    try {
      priceLists = await controller.fetchPriceLists();
    } catch (_) {}
    try {
      currencies = await controller.fetchCurrencies();
    } catch (_) {}
    try {
      customers = await controller.fetchCustomers();
    } catch (_) {}
    try {
      modeOfPayments = await controller.fetchModeOfPayments();
    } catch (_) {}
    try {
      writeOffAccounts = await controller.fetchAccounts();
    } catch (_) {}
    try {
      writeOffCostCenters = await controller.fetchCostCenters();
    } catch (_) {}

    String id = '';
    String company = '';
    String warehouse = '';
    String defaultStockUom = '';
    String priceList = '';
    String currency = '';
    String customer = '';
    String modeOfPayment = '';
    String writeOffAccount = '';
    String writeOffCostCenter = '';
    bool disabled = false;

    if (widget.isEdit) {
      try {
        final posProfile = await controller.getPosProfileDetail(
          widget.posProfileId!,
        );
        id = posProfile.id;
        company = posProfile.company;
        warehouse = posProfile.warehouse;
        defaultStockUom = posProfile.defaultStockUom;
        priceList = posProfile.priceList;
        currency = posProfile.currency;
        customer = posProfile.customer;
        modeOfPayment = posProfile.modeOfPayment;
        writeOffAccount = posProfile.writeOffAccount;
        writeOffCostCenter = posProfile.writeOffCostCenter;
        disabled = posProfile.disabled;
        supportsDefaultStockUomField = controller.supportsDefaultStockUomField;
      } catch (error) {
        errorMessage = error.toString();
        supportsDefaultStockUomField = controller.supportsDefaultStockUomField;
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _companyOptions = _mergeWithCurrent(companies, company);
      _warehouseOptions = _mergeWithCurrent(warehouses, warehouse);
      _defaultStockUomOptions = supportsDefaultStockUomField
          ? _mergeWithCurrent(uoms, defaultStockUom)
          : const <String>[];
      _priceListOptions = _mergeWithCurrent(priceLists, priceList);
      _currencyOptions = _mergeWithCurrent(currencies, currency);
      _customerOptions = _mergeWithCurrent(customers, customer);
      _modeOfPaymentOptions = _mergeWithCurrent(modeOfPayments, modeOfPayment);
      _writeOffAccountOptions = _mergeWithCurrent(
        writeOffAccounts,
        writeOffAccount,
      );
      _writeOffCostCenterOptions = _mergeWithCurrent(
        writeOffCostCenters,
        writeOffCostCenter,
      );

      if (widget.isEdit && errorMessage == null) {
        _idController.text = id;
        _companyController.text = company;
        _warehouseController.text = warehouse;
        _defaultStockUomController.text = supportsDefaultStockUomField
            ? defaultStockUom
            : '';
        _priceListController.text = priceList;
        _currencyController.text = currency;
        _customerController.text = customer;
        _modeOfPaymentController.text = modeOfPayment;
        _writeOffAccountController.text = writeOffAccount;
        _writeOffCostCenterController.text = writeOffCostCenter;
        _disabled = disabled;
      }

      _selectedCompany = _normalizeSelection(_companyController.text);
      _selectedWarehouse = _normalizeSelection(_warehouseController.text);
      _selectedDefaultStockUom = supportsDefaultStockUomField
          ? _normalizeSelection(_defaultStockUomController.text)
          : null;
      _selectedPriceList = _normalizeSelection(_priceListController.text);
      _selectedCurrency = _normalizeSelection(_currencyController.text);
      _selectedCustomer = _normalizeSelection(_customerController.text);
      _selectedModeOfPayment = _normalizeSelection(
        _modeOfPaymentController.text,
      );
      _selectedWriteOffAccount = _normalizeSelection(
        _writeOffAccountController.text,
      );
      _selectedWriteOffCostCenter = _normalizeSelection(
        _writeOffCostCenterController.text,
      );
      _supportsDefaultStockUomField = supportsDefaultStockUomField;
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

    final failure = widget.isEdit
        ? await ref
              .read(posProfilesControllerProvider.notifier)
              .updatePosProfile(
                id: widget.posProfileId!,
                company: _companyController.text,
                warehouse: _warehouseController.text,
                defaultStockUom: _defaultStockUomController.text,
                priceList: _priceListController.text,
                currency: _currencyController.text,
                customer: _customerController.text,
                modeOfPayment: _modeOfPaymentController.text,
                writeOffAccount: _writeOffAccountController.text,
                writeOffCostCenter: _writeOffCostCenterController.text,
                disabled: _disabled,
              )
        : await ref
              .read(posProfilesControllerProvider.notifier)
              .createPosProfile(
                id: _idController.text,
                company: _companyController.text,
                warehouse: _warehouseController.text,
                defaultStockUom: _defaultStockUomController.text,
                priceList: _priceListController.text,
                currency: _currencyController.text,
                customer: _customerController.text,
                modeOfPayment: _modeOfPaymentController.text,
                writeOffAccount: _writeOffAccountController.text,
                writeOffCostCenter: _writeOffCostCenterController.text,
                disabled: _disabled,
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
      widget.isEdit ? 'POS profile updated.' : 'POS profile created.',
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.posProfiles,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit ? 'Edit POS Profile' : 'Create POS Profile',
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
                          if (!widget.isEdit) ...<Widget>[
                            const AppFieldLabel(label: 'POS Profile Name *'),
                            AppHoverClearTextFormField(
                              controller: _idController,
                              decoration: const InputDecoration(
                                hintText: 'POS-RETAIL',
                              ),
                              validator: _required(
                                'POS profile name is required',
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          const AppFieldLabel(label: 'Company *'),
                          _DropdownOrTextField(
                            keyValue: 'company',
                            value: _selectedCompany,
                            options: _companyOptions,
                            controller: _companyController,
                            hintText: 'Company',
                            enabled: !isBusy,
                            validator: _required('Company is required'),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedCompany = value;
                                _companyController.text = (value ?? '').trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          const AppFieldLabel(label: 'Warehouse *'),
                          _DropdownOrTextField(
                            keyValue: 'warehouse',
                            value: _selectedWarehouse,
                            options: _warehouseOptions,
                            controller: _warehouseController,
                            hintText: 'Warehouse',
                            enabled: !isBusy,
                            validator: _required('Warehouse is required'),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedWarehouse = value;
                                _warehouseController.text = (value ?? '')
                                    .trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          if (_supportsDefaultStockUomField) ...<Widget>[
                            const AppFieldLabel(label: 'Default Stock UOM'),
                            _DropdownOrTextField(
                              keyValue: 'default-stock-uom',
                              value: _selectedDefaultStockUom,
                              options: _defaultStockUomOptions,
                              controller: _defaultStockUomController,
                              hintText: 'Default stock UOM',
                              enabled: !isBusy,
                              onChanged: (String? value) {
                                setState(() {
                                  _selectedDefaultStockUom = value;
                                  _defaultStockUomController.text =
                                      (value ?? '').trim();
                                });
                              },
                            ),
                            const SizedBox(height: 14),
                          ],
                          const AppFieldLabel(label: 'Price List *'),
                          _DropdownOrTextField(
                            keyValue: 'price-list',
                            value: _selectedPriceList,
                            options: _priceListOptions,
                            controller: _priceListController,
                            hintText: 'Selling price list',
                            enabled: !isBusy,
                            validator: _required('Price list is required'),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedPriceList = value;
                                _priceListController.text = (value ?? '')
                                    .trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          const AppFieldLabel(label: 'Currency *'),
                          _DropdownOrTextField(
                            keyValue: 'currency',
                            value: _selectedCurrency,
                            options: _currencyOptions,
                            controller: _currencyController,
                            hintText: 'Currency',
                            enabled: !isBusy,
                            validator: _required('Currency is required'),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedCurrency = value;
                                _currencyController.text = (value ?? '').trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          const AppFieldLabel(label: 'Customer'),
                          _DropdownOrTextField(
                            keyValue: 'customer',
                            value: _selectedCustomer,
                            options: _customerOptions,
                            controller: _customerController,
                            hintText: 'Customer',
                            enabled: !isBusy,
                            onChanged: (String? value) {
                              setState(() {
                                _selectedCustomer = value;
                                _customerController.text = (value ?? '').trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          const AppFieldLabel(label: 'Mode of Payment *'),
                          _DropdownOrTextField(
                            keyValue: 'mode-of-payment',
                            value: _selectedModeOfPayment,
                            options: _modeOfPaymentOptions,
                            controller: _modeOfPaymentController,
                            hintText: 'Mode of payment',
                            enabled: !isBusy,
                            validator: _required('Mode of payment is required'),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedModeOfPayment = value;
                                _modeOfPaymentController.text = (value ?? '')
                                    .trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          const AppFieldLabel(label: 'Write Off Account *'),
                          _DropdownOrTextField(
                            keyValue: 'write-off-account',
                            value: _selectedWriteOffAccount,
                            options: _writeOffAccountOptions,
                            controller: _writeOffAccountController,
                            hintText: 'Write off account',
                            enabled: !isBusy,
                            validator: _required(
                              'Write off account is required',
                            ),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedWriteOffAccount = value;
                                _writeOffAccountController.text = (value ?? '')
                                    .trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          const AppFieldLabel(label: 'Write Off Cost Center *'),
                          _DropdownOrTextField(
                            keyValue: 'write-off-cost-center',
                            value: _selectedWriteOffCostCenter,
                            options: _writeOffCostCenterOptions,
                            controller: _writeOffCostCenterController,
                            hintText: 'Write off cost center',
                            enabled: !isBusy,
                            validator: _required(
                              'Write off cost center is required',
                            ),
                            onChanged: (String? value) {
                              setState(() {
                                _selectedWriteOffCostCenter = value;
                                _writeOffCostCenterController.text =
                                    (value ?? '').trim();
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFormSwitchTile(
                            title: 'Enabled',
                            subtitle:
                                'Turn this off if the POS profile should no longer be used.',
                            value: !_disabled,
                            onChanged: isBusy
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _disabled = !value;
                                    });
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

  String? Function(String?) _required(String message) {
    return (String? value) {
      if (value == null || value.trim().isEmpty) {
        return message;
      }
      return null;
    };
  }

  String? _normalizeSelection(String value) {
    final String normalized = value.trim();
    return normalized.isEmpty ? null : normalized;
  }

  List<String> _mergeWithCurrent(List<String> source, String currentValue) {
    final String normalizedCurrent = currentValue.trim();
    if (normalizedCurrent.isEmpty || source.contains(normalizedCurrent)) {
      return source;
    }
    return <String>[normalizedCurrent, ...source];
  }
}

class _DropdownOrTextField extends StatelessWidget {
  const _DropdownOrTextField({
    required this.keyValue,
    required this.value,
    required this.options,
    required this.controller,
    required this.hintText,
    required this.enabled,
    this.onChanged,
    this.validator,
  });

  final String keyValue;
  final String? value;
  final List<String> options;
  final TextEditingController controller;
  final String hintText;
  final bool enabled;
  final ValueChanged<String?>? onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    if (options.isNotEmpty) {
      return AppSearchableMenuField(
        key: ValueKey<String>(
          'field-$keyValue-${value ?? ''}-${options.length}',
        ),
        controller: controller,
        hintText: hintText,
        options: options,
        onSelected: enabled ? onChanged : null,
        validator: validator,
      );
    }

    return AppHoverClearTextFormField(
      controller: controller,
      enabled: enabled,
      decoration: InputDecoration(hintText: hintText),
      validator: validator,
    );
  }
}
