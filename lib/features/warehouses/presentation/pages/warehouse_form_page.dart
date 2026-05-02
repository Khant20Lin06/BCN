import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/warehouse_entity.dart';
import '../controllers/warehouses_controller.dart';

class WarehouseFormPage extends ConsumerStatefulWidget {
  const WarehouseFormPage({super.key, this.warehouseId});

  final String? warehouseId;

  bool get isEdit => warehouseId != null;

  @override
  ConsumerState<WarehouseFormPage> createState() => _WarehouseFormPageState();
}

class _WarehouseFormPageState extends ConsumerState<WarehouseFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _warehouseNameController;
  late final TextEditingController _companyController;
  late final TextEditingController _parentWarehouseController;

  List<String> _companyOptions = const <String>[];
  List<String> _parentOptions = const <String>[];
  bool _isGroup = false;
  bool _disabled = false;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _warehouseNameController = TextEditingController();
    _companyController = TextEditingController();
    _parentWarehouseController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _warehouseNameController.dispose();
    _companyController.dispose();
    _parentWarehouseController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final WarehousesController controller = ref.read(
      warehousesControllerProvider.notifier,
    );

    List<String> companies = const <String>[];
    List<String> parentWarehouses = const <String>[];
    String? errorMessage;

    try {
      companies = await controller.fetchCompanies();
    } catch (_) {
      companies = const <String>[];
    }

    try {
      parentWarehouses = await controller.fetchParentWarehouses();
    } catch (_) {
      parentWarehouses = const <String>[];
    }

    WarehouseEntity? warehouse;
    if (widget.isEdit) {
      try {
        warehouse = await controller.getWarehouseDetail(widget.warehouseId!);
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    final String currentId = warehouse?.id ?? '';
    final String currentParent = warehouse?.parentWarehouse.trim() ?? '';
    final String currentCompany = warehouse?.company.trim() ?? '';

    setState(() {
      _companyOptions = _mergeOptions(companies, currentCompany);
      _parentOptions = _mergeParentOptions(
        parentWarehouses,
        currentParent: currentParent,
        currentId: currentId,
      );

      if (warehouse != null) {
        _warehouseNameController.text = warehouse.warehouseName;
        _companyController.text = warehouse.company;
        _parentWarehouseController.text = warehouse.parentWarehouse;
        _isGroup = warehouse.isGroup;
        _disabled = warehouse.disabled;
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

    final failure = widget.isEdit
        ? await ref
              .read(warehousesControllerProvider.notifier)
              .updateWarehouse(
                id: widget.warehouseId!,
                warehouseName: _warehouseNameController.text,
                parentWarehouse: _parentWarehouseController.text,
                isGroup: _isGroup,
                disabled: _disabled,
              )
        : await ref
              .read(warehousesControllerProvider.notifier)
              .createWarehouse(
                warehouseName: _warehouseNameController.text,
                company: _companyController.text,
                parentWarehouse: _parentWarehouseController.text,
                isGroup: _isGroup,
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

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    context.showAppSuccess(widget.isEdit
        ? l10n.updatedSuccessfullyMessage(l10n.warehouseLabel)
        : l10n.createdSuccessfullyMessage(l10n.warehouseLabel));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.warehouses,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.warehouseLabel)
              : l10n.createTitle(l10n.warehouseLabel),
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
                          AppFieldLabel(label: '${l10n.warehouseNameLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _warehouseNameController,
                            decoration: InputDecoration(
                              hintText: l10n.warehouseNameLabel,
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.warehouseNameLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: '${l10n.companyLabel} *'),
                          if (!widget.isEdit && _companyOptions.isNotEmpty)
                            AppSearchableMenuField(
                              controller: _companyController,
                              hintText: l10n.companyLabel,
                              options: _companyOptions,
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _companyController.text = (value ?? '')
                                            .trim();
                                      });
                                    },
                              validator: (String? value) {
                                if (_companyController.text.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.companyLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _companyController,
                              readOnly: widget.isEdit,
                              decoration: InputDecoration(
                                hintText: l10n.companyLabel,
                                filled: widget.isEdit,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.companyLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.parentWarehouseLabel),
                          if (_parentOptions.isNotEmpty)
                            AppSearchableMenuField(
                              controller: _parentWarehouseController,
                              hintText: l10n.parentWarehouseLabel,
                              options: _parentOptions,
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _parentWarehouseController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _parentWarehouseController,
                              decoration: InputDecoration(
                                hintText: l10n.parentWarehouseLabel,
                              ),
                            ),
                          const SizedBox(height: 14),
                          AppFormSwitchTile(
                            title: l10n.isGroupLabel,
                            subtitle: l10n.warehouseIsGroupHint,
                            value: _isGroup,
                            onChanged: isBusy
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _isGroup = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 6),
                          AppFormSwitchTile(
                            title: l10n.enabledLabel,
                            subtitle: l10n.warehouseEnabledHint,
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

  List<String> _mergeOptions(List<String> source, String currentValue) {
    final Set<String> values = source
        .where((String value) => value.trim().isNotEmpty)
        .toSet();
    if (currentValue.trim().isNotEmpty) {
      values.add(currentValue.trim());
    }
    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }

  List<String> _mergeParentOptions(
    List<String> source, {
      required String currentParent,
    required String currentId,
  }) {
    final Set<String> values = source
        .where((String value) => value.trim().isNotEmpty)
        .toSet();
    if (currentParent.trim().isNotEmpty) {
      values.add(currentParent.trim());
    }
    values.remove(currentId.trim());
    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return sorted;
  }
}
