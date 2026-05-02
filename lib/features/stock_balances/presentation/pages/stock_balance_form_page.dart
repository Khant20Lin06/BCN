import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/stock_balance_entity.dart';
import '../controllers/stock_balances_controller.dart';

class StockBalanceFormPage extends ConsumerStatefulWidget {
  const StockBalanceFormPage({super.key, this.stockBalanceId});

  final String? stockBalanceId;

  bool get isEdit => stockBalanceId != null;

  @override
  ConsumerState<StockBalanceFormPage> createState() =>
      _StockBalanceFormPageState();
}

class _StockBalanceFormPageState extends ConsumerState<StockBalanceFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _stockBalanceIdController;
  late final TextEditingController _itemCodeController;
  late final TextEditingController _itemNameController;
  late final TextEditingController _warehouseController;
  late final TextEditingController _actualQtyController;
  late final TextEditingController _uomController;
  late final TextEditingController _valuationRateController;

  List<StockItemOption> _itemOptions = const <StockItemOption>[];
  List<String> _warehouseOptions = const <String>[];
  List<String> _uomOptions = const <String>[];
  String? _selectedItemCode;
  String? _selectedWarehouse;
  String? _selectedUom;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _stockBalanceIdController = TextEditingController();
    _itemCodeController = TextEditingController();
    _itemNameController = TextEditingController();
    _warehouseController = TextEditingController();
    _actualQtyController = TextEditingController();
    _uomController = TextEditingController();
    _valuationRateController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _stockBalanceIdController.dispose();
    _itemCodeController.dispose();
    _itemNameController.dispose();
    _warehouseController.dispose();
    _actualQtyController.dispose();
    _uomController.dispose();
    _valuationRateController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final StockBalancesController controller = ref.read(
      stockBalancesControllerProvider.notifier,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';

    List<StockItemOption> itemOptions = const <StockItemOption>[];
    List<String> warehouseOptions = const <String>[];
    List<String> uomOptions = const <String>[];
    String? errorMessage;

    try {
      itemOptions = await controller.fetchItemOptions();
    } catch (_) {
      itemOptions = const <StockItemOption>[];
    }
    try {
      warehouseOptions = await controller.fetchWarehouseOptions();
    } catch (error) {
      warehouseOptions = const <String>[];
      final String warehouseError = _extractErrorMessage(error);
      if (warehouseError.isNotEmpty) {
        errorMessage = warehouseError;
      }
    }
    try {
      uomOptions = await controller.fetchUomOptions();
    } catch (_) {
      uomOptions = const <String>[];
    }

    String id = '';
    String itemCode = '';
    String itemName = '';
    String warehouse = '';
    String actualQty = '';
    String uom = '';
    String valuationRate = '';

    if (!widget.isEdit && username.isNotEmpty) {
      try {
        final defaultPosProfile = await ref
            .read(posProfilesControllerProvider.notifier)
            .getDefaultPosProfileForUser(username);
        if (defaultPosProfile != null) {
          warehouse = defaultPosProfile.warehouse.trim();
        }
      } catch (_) {
        // Ignore missing POS Profile defaults.
      }
    }

    if (widget.isEdit) {
      try {
        final StockBalanceEntity stock = await controller.getStockBalanceDetail(
          widget.stockBalanceId!,
        );
        id = stock.id;
        itemCode = stock.itemCode;
        itemName = stock.itemName;
        warehouse = stock.warehouse;
        actualQty = stock.actualQty?.toString() ?? '';
        uom = stock.uom;
        valuationRate = stock.valuationRate?.toString() ?? '';
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    final List<StockItemOption> mergedItemOptions = _mergeItemOptions(
      itemOptions,
      itemCode,
      itemName,
    );
    final List<String> mergedWarehouses = _mergeStrings(
      warehouseOptions,
      warehouse,
    );
    final List<String> mergedUoms = _mergeStrings(uomOptions, uom);

    setState(() {
      _itemOptions = mergedItemOptions;
      _warehouseOptions = mergedWarehouses;
      _uomOptions = mergedUoms;

      if (widget.isEdit && errorMessage == null) {
        _stockBalanceIdController.text = id;
        _itemCodeController.text = itemCode;
        _itemNameController.text = itemName;
        _warehouseController.text = warehouse;
        _actualQtyController.text = actualQty;
        _uomController.text = uom;
        _valuationRateController.text = valuationRate;
      } else if (!widget.isEdit) {
        _warehouseController.text = warehouse;
      }

      if (widget.isEdit &&
          _itemCodeController.text.trim().isEmpty &&
          _itemOptions.isNotEmpty) {
        _itemCodeController.text = _itemOptions.first.value;
      }
      if (widget.isEdit &&
          _warehouseController.text.trim().isEmpty &&
          _warehouseOptions.isNotEmpty) {
        _warehouseController.text = _warehouseOptions.first;
      }
      if (widget.isEdit &&
          _uomController.text.trim().isEmpty &&
          _uomOptions.isNotEmpty) {
        _uomController.text = _uomOptions.first;
      }

      _selectedItemCode = _itemCodeController.text.trim().isEmpty
          ? null
          : _itemCodeController.text.trim();
      _selectedWarehouse = _warehouseController.text.trim().isEmpty
          ? null
          : _warehouseController.text.trim();
      _selectedUom = _uomController.text.trim().isEmpty
          ? null
          : _uomController.text.trim();
      if (_valuationRateController.text.trim().isEmpty) {
        final double? selectedRate = _resolveSelectedItemValuationRate(
          _selectedItemCode,
        );
        if (selectedRate != null) {
          _valuationRateController.text = selectedRate.toString();
        }
      }
      _itemNameController.text = _resolveItemName(_selectedItemCode);
      _loading = false;
      _errorMessage = errorMessage;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double? actualQty = double.tryParse(_actualQtyController.text.trim());
    if (actualQty == null) {
      context.showAppError(l10n.actualQtyValidNumberMessage);
      return;
    }

    final double? valuationRate = double.tryParse(
      _valuationRateController.text.trim(),
    );
    if (valuationRate == null || valuationRate <= 0) {
      context.showAppError(l10n.valuationRateGreaterThanZeroMessage);
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final StockBalancesController controller = ref.read(
      stockBalancesControllerProvider.notifier,
    );
    final failure = widget.isEdit
        ? await controller.updateStockBalance(
            id: widget.stockBalanceId!,
            itemCode: _itemCodeController.text,
            warehouse: _warehouseController.text,
            actualQty: actualQty,
            uom: _uomController.text,
            valuationRate: valuationRate,
          )
        : await controller.createStockBalance(
            stockBalanceId: _stockBalanceIdController.text,
            itemCode: _itemCodeController.text,
            warehouse: _warehouseController.text,
            actualQty: actualQty,
            uom: _uomController.text,
            valuationRate: valuationRate,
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
      widget.isEdit
          ? l10n.stockBalanceUpdatedMessage
          : l10n.stockBalanceCreatedMessage,
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool isBusy = _loading || _submitting;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.stockBalances,
      isEdit: widget.isEdit,
    );

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.stockBalanceLabel)
              : l10n.createTitle(l10n.stockBalanceLabel),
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
                          _FieldLabel(label: '${l10n.itemCodeLabel} *'),
                          if (widget.isEdit)
                            AppHoverClearTextFormField(
                              controller: _itemCodeController,
                              readOnly: true,
                              decoration: InputDecoration(
                                hintText: l10n.itemCodeLabel,
                              ),
                            )
                          else if (_itemOptions.isNotEmpty)
                            AppSearchableValueField(
                              key: ValueKey<String>(
                                'item-${_selectedItemCode ?? ''}-${_itemOptions.length}',
                              ),
                              value: _selectedItemCode,
                              hintText: l10n.itemCodeLabel,
                              entries: _itemOptions
                                  .map(
                                    (StockItemOption option) => AppMenuEntry(
                                      value: option.value,
                                      label: option.label,
                                    ),
                                  )
                                  .toList(growable: false),
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _selectedItemCode = value;
                                        _itemCodeController.text = (value ?? '')
                                            .trim();
                                        _itemNameController.text =
                                            _resolveItemName(value);
                                        final StockItemOption? selected =
                                            _itemOptions
                                                .cast<StockItemOption?>()
                                                .firstWhere(
                                                  (StockItemOption? option) =>
                                                      option?.value == value,
                                                  orElse: () => null,
                                                );
                                        if (selected != null &&
                                            selected.uom.trim().isNotEmpty) {
                                          _uomController.text = selected.uom
                                              .trim();
                                          _selectedUom = selected.uom.trim();
                                        }
                                        if (selected != null &&
                                            selected.valuationRate != null) {
                                          _valuationRateController.text =
                                              selected.valuationRate!
                                                  .toString();
                                        }
                                      });
                                    },
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.itemCodeLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _itemCodeController,
                              decoration: InputDecoration(
                                hintText: l10n.itemCodeLabel,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.itemCodeLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: l10n.itemNameLabel),
                          AppHoverClearTextFormField(
                            controller: _itemNameController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: l10n.readFromItemHintLabel,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.warehouseLabel} *'),
                          if (widget.isEdit)
                            AppHoverClearTextFormField(
                              controller: _warehouseController,
                              readOnly: true,
                              decoration: InputDecoration(
                                hintText: l10n.warehouseLabel,
                              ),
                            )
                          else if (_warehouseOptions.isNotEmpty)
                            AppSearchableValueField(
                              key: ValueKey<String>(
                                'warehouse-${_selectedWarehouse ?? ''}-${_warehouseOptions.length}',
                              ),
                              value: _selectedWarehouse,
                              hintText: l10n.warehouseLabel,
                              entries: _warehouseOptions
                                  .map(
                                    (String value) => AppMenuEntry(
                                      value: value,
                                      label: value,
                                    ),
                                  )
                                  .toList(growable: false),
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _selectedWarehouse = value;
                                        _warehouseController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.warehouseLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _warehouseController,
                              decoration: InputDecoration(
                                hintText: l10n.warehouseLabel,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.warehouseLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.valuationRateLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _valuationRateController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: (String? value) {
                              final String text = (value ?? '').trim();
                              if (text.isEmpty) {
                                return l10n.valuationRateRequiredMessage;
                              }
                              final double? parsed = double.tryParse(text);
                              if (parsed == null || parsed <= 0) {
                                return l10n.valuationRateGreaterThanZeroMessage;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.actualQtyLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _actualQtyController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            validator: (String? value) {
                              final String text = (value ?? '').trim();
                              if (text.isEmpty) {
                                return l10n.actualQtyRequiredMessage;
                              }
                              if (double.tryParse(text) == null) {
                                return l10n.actualQtyValidNumberMessage;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: l10n.uomLabel),
                          if (_uomOptions.isNotEmpty)
                            AppSearchableValueField(
                              key: ValueKey<String>(
                                'uom-${_selectedUom ?? ''}-${_uomOptions.length}',
                              ),
                              value: _selectedUom,
                              hintText: l10n.uomLabel,
                              entries: _uomOptions
                                  .map(
                                    (String value) => AppMenuEntry(
                                      value: value,
                                      label: value,
                                    ),
                                  )
                                  .toList(growable: false),
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _selectedUom = value;
                                        _uomController.text = (value ?? '')
                                            .trim();
                                      });
                                    },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _uomController,
                              decoration: InputDecoration(
                                hintText: l10n.uomLabel,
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

  String _resolveItemName(String? itemCode) {
    final String code = (itemCode ?? '').trim();
    if (code.isEmpty) {
      return '';
    }
    final StockItemOption? selected = _itemOptions
        .cast<StockItemOption?>()
        .firstWhere(
          (StockItemOption? option) => option?.value == code,
          orElse: () => null,
        );
    if (selected == null) {
      return '';
    }
    final int sepIndex = selected.label.indexOf(' - ');
    if (sepIndex <= 0 || sepIndex + 3 >= selected.label.length) {
      return selected.label.trim();
    }
    return selected.label.substring(sepIndex + 3).trim();
  }

  double? _resolveSelectedItemValuationRate(String? itemCode) {
    final String code = (itemCode ?? '').trim();
    if (code.isEmpty) {
      return null;
    }
    final StockItemOption? selected = _itemOptions
        .cast<StockItemOption?>()
        .firstWhere(
          (StockItemOption? option) => option?.value == code,
          orElse: () => null,
        );
    return selected?.valuationRate;
  }

  List<StockItemOption> _mergeItemOptions(
    List<StockItemOption> options,
    String currentCode,
    String currentName,
  ) {
    final String code = currentCode.trim();
    final String name = currentName.trim();
    final Map<String, StockItemOption> byCode = <String, StockItemOption>{
      for (final StockItemOption option in options) option.value: option,
    };
    if (code.isNotEmpty && !byCode.containsKey(code)) {
      byCode[code] = StockItemOption(
        value: code,
        label: name.isNotEmpty ? '$code - $name' : code,
        uom: '',
      );
    }
    final List<StockItemOption> merged = byCode.values.toList(growable: false);
    merged.sort(
      (StockItemOption a, StockItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return merged;
  }

  List<String> _mergeStrings(List<String> values, String currentValue) {
    final Set<String> merged = <String>{...values};
    final String current = currentValue.trim();
    if (current.isNotEmpty) {
      merged.add(current);
    }
    final List<String> result = merged.toList(growable: false);
    result.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
    return result;
  }

  String _extractErrorMessage(Object error) {
    final String raw = error.toString().trim();
    if (raw.isEmpty) {
      return '';
    }
    final List<String> prefixes = <String>[
      'Exception:',
      'ValidationFailure(',
      'ForbiddenFailure(',
      'UnauthorizedFailure(',
      'Failure(',
      'message:',
      ')',
    ];
    String cleaned = raw;
    for (final String prefix in prefixes) {
      cleaned = cleaned.replaceAll(prefix, '');
    }
    cleaned = cleaned.replaceAll("'", '').trim();
    return cleaned;
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppFieldLabel(label: label);
  }
}
