import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_uom_row.dart';
import '../../../items/domain/utils/item_uom_support.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../domain/entities/item_price_entity.dart';
import '../controllers/item_prices_controller.dart';

class ItemPriceFormPage extends ConsumerStatefulWidget {
  const ItemPriceFormPage({super.key, this.itemPriceId});

  final String? itemPriceId;

  bool get isEdit => itemPriceId != null;

  @override
  ConsumerState<ItemPriceFormPage> createState() => _ItemPriceFormPageState();
}

class _ItemPriceFormPageState extends ConsumerState<ItemPriceFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _priceIdController;
  late final TextEditingController _itemCodeController;
  late final TextEditingController _nameController;
  late final TextEditingController _uomController;
  late final TextEditingController _priceListController;
  late final TextEditingController _currencyController;
  late final TextEditingController _validFromController;
  late final TextEditingController _rateController;

  List<ItemPriceItemOption> _itemOptions = const <ItemPriceItemOption>[];
  List<String> _defaultUomOptions = const <String>[];
  List<String> _uomOptions = const <String>[];
  List<String> _priceListOptions = const <String>[];
  List<String> _currencyOptions = const <String>[];
  String? _selectedItemCode;
  String? _selectedUom;
  String? _selectedPriceList;
  String? _selectedCurrency;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _priceIdController = TextEditingController();
    _itemCodeController = TextEditingController();
    _nameController = TextEditingController();
    _uomController = TextEditingController();
    _priceListController = TextEditingController();
    _currencyController = TextEditingController();
    _validFromController = TextEditingController(
      text: AppDateFormat.formatDisplayDate(DateTime.now()),
    );
    _rateController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _priceIdController.dispose();
    _itemCodeController.dispose();
    _nameController.dispose();
    _uomController.dispose();
    _priceListController.dispose();
    _currencyController.dispose();
    _validFromController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final ItemPricesController controller = ref.read(
      itemPricesControllerProvider.notifier,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';

    List<ItemPriceItemOption> itemOptions = const <ItemPriceItemOption>[];
    List<String> uomOptions = const <String>[];
    List<String> priceListOptions = const <String>[];
    List<String> currencyOptions = const <String>[];
    String? errorMessage;

    try {
      itemOptions = await controller.fetchInitialItemOptions();
    } catch (_) {
      itemOptions = const <ItemPriceItemOption>[];
    }
    try {
      uomOptions = await controller.fetchUomOptions();
    } catch (_) {
      uomOptions = const <String>[];
    }
    try {
      priceListOptions = await controller.fetchPriceListOptions();
    } catch (_) {
      priceListOptions = const <String>['Standard Selling'];
    }
    try {
      currencyOptions = await controller.fetchCurrencyOptions();
    } catch (_) {
      currencyOptions = const <String>[];
    }

    String id = '';
    String itemCode = '';
    String itemName = '';
    String uom = '';
    String priceList = '';
    String currency = '';
    String validFrom = '';
    String rate = '';

    if (!widget.isEdit && username.isNotEmpty) {
      try {
        final defaultPosProfile = await ref
            .read(posProfilesControllerProvider.notifier)
            .getDefaultPosProfileForUser(username);
        if (defaultPosProfile != null) {
          priceList = defaultPosProfile.priceList.trim();
          currency = defaultPosProfile.currency.trim();
        }
      } catch (_) {
        // Ignore missing POS Profile defaults.
      }
    }

    if (widget.isEdit) {
      try {
        final ItemPriceEntity itemPrice = await controller.getItemPriceDetail(
          widget.itemPriceId!,
        );
        id = itemPrice.id;
        itemCode = itemPrice.itemCode;
        itemName = itemPrice.itemName;
        uom = itemPrice.uom;
        priceList = itemPrice.priceList;
        currency = itemPrice.currency;
        validFrom = AppDateFormat.formatDisplayDate(itemPrice.validFrom);
        rate = itemPrice.priceListRate?.toString() ?? '';
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    final List<ItemPriceItemOption> mergedItemOptions = _mergeItemOptions(
      itemOptions,
      itemCode,
      itemName,
      uom,
    );
    final List<String> mergedUoms = _mergeStrings(uomOptions, uom);
    final List<String> mergedPriceLists = _mergeStrings(
      priceListOptions,
      priceList,
    );
    final List<String> mergedCurrencies = _mergeStrings(
      currencyOptions,
      currency,
    );

    setState(() {
      _itemOptions = mergedItemOptions;
      _defaultUomOptions = mergedUoms;
      _uomOptions = mergedUoms;
      _priceListOptions = mergedPriceLists;
      _currencyOptions = mergedCurrencies;

      if (widget.isEdit && errorMessage == null) {
        _priceIdController.text = id;
        _itemCodeController.text = itemCode;
        _nameController.text = itemName;
        _uomController.text = uom;
        _priceListController.text = priceList;
        _currencyController.text = currency;
        _validFromController.text = validFrom;
        _rateController.text = rate;
      } else if (!widget.isEdit) {
        _priceListController.text = priceList;
        _currencyController.text = currency;
      }

      if (widget.isEdit &&
          _itemCodeController.text.trim().isEmpty &&
          _itemOptions.isNotEmpty) {
        final ItemPriceItemOption first = _itemOptions.first;
        _itemCodeController.text = first.value;
        _nameController.text = first.itemName;
        if (_uomController.text.trim().isEmpty &&
            first.stockUom.trim().isNotEmpty) {
          _uomController.text = first.stockUom.trim();
        }
      }
      if (widget.isEdit &&
          _uomController.text.trim().isEmpty &&
          _uomOptions.isNotEmpty) {
        _uomController.text = _uomOptions.first;
      }
      if (widget.isEdit &&
          _priceListController.text.trim().isEmpty &&
          _priceListOptions.isNotEmpty) {
        _priceListController.text = _priceListOptions.first;
      }
      if (widget.isEdit &&
          _currencyController.text.trim().isEmpty &&
          _currencyOptions.isNotEmpty) {
        _currencyController.text = _currencyOptions.first;
      }
      if (_validFromController.text.trim().isEmpty) {
      _validFromController.text = AppDateFormat.formatDisplayDate(
        DateTime.now(),
      );
      }

      _selectedItemCode = _itemCodeController.text.trim().isEmpty
          ? null
          : _itemCodeController.text.trim();
      _selectedUom = _uomController.text.trim().isEmpty
          ? null
          : _uomController.text.trim();
      _selectedPriceList = _priceListController.text.trim().isEmpty
          ? null
          : _priceListController.text.trim();
      _selectedCurrency = _currencyController.text.trim().isEmpty
          ? null
          : _currencyController.text.trim();
      _loading = false;
      _errorMessage = errorMessage;
    });

    final String selectedItemCode = _itemCodeController.text.trim();
    if (selectedItemCode.isNotEmpty) {
      unawaited(
        _loadItemUomOptions(
          selectedItemCode,
          preferredUom: _selectedUom,
          fallbackUom: _selectedUom,
        ),
      );
    }
  }

  void _seedUomStateFromRows(
    List<ItemUomRow> rows, {
    String? preferredUom,
    String? fallbackUom,
  }) {
    final String currentValue = (preferredUom ??
            fallbackUom ??
            _selectedUom ??
            _uomController.text)
        .trim();
    final List<ItemUomRow> mergedRows = mergeItemUomRows(
      rows,
      currentUom: currentValue,
      currentConversionFactor: 1,
    );

    final List<String> itemScopedUoms = mergedRows
        .map((ItemUomRow row) => row.uom.trim())
        .where((String value) => value.isNotEmpty)
        .toList(growable: false);
    _uomOptions = itemScopedUoms.isEmpty
        ? _mergeStrings(_defaultUomOptions, currentValue)
        : _mergeStrings(itemScopedUoms, currentValue);

    final String resolvedUom = resolveSelectedItemUom(
      mergedRows,
      preferredUom: currentValue,
    );
    final String nextUom = resolvedUom.isNotEmpty ? resolvedUom : currentValue;
    _selectedUom = nextUom.isEmpty ? null : nextUom;
    _uomController.text = nextUom;
  }

  Future<void> _loadItemUomOptions(
    String itemCode, {
    String? preferredUom,
    String? fallbackUom,
  }) async {
    final String normalizedItemCode = itemCode.trim();
    if (normalizedItemCode.isEmpty) {
      if (!mounted) {
        return;
      }
      setState(() {
        _uomOptions = _mergeStrings(
          _defaultUomOptions,
          (fallbackUom ?? _uomController.text).trim(),
        );
      });
      return;
    }

    final ItemPriceItemOption? selected = _itemOptions
        .cast<ItemPriceItemOption?>()
        .firstWhere(
          (ItemPriceItemOption? option) => option?.value == normalizedItemCode,
          orElse: () => null,
        );
    final String stockUom = (selected?.stockUom ?? '').trim();
    final List<ItemUomRow> fallbackRows = stockUom.isEmpty
        ? const <ItemUomRow>[]
        : <ItemUomRow>[ItemUomRow(uom: stockUom, conversionFactor: 1)];

    if (mounted) {
      setState(() {
        _seedUomStateFromRows(
          fallbackRows,
          preferredUom: preferredUom,
          fallbackUom: fallbackUom ?? stockUom,
        );
      });
    }

    final ItemPricesController controller = ref.read(
      itemPricesControllerProvider.notifier,
    );
    try {
      final List<ItemUomRow> rows = await controller.fetchItemUomRows(
        normalizedItemCode,
      );
      if (!mounted || _selectedItemCode != normalizedItemCode) {
        return;
      }
      setState(() {
        _seedUomStateFromRows(
          rows,
          preferredUom: preferredUom,
          fallbackUom: fallbackUom ?? stockUom,
        );
      });
    } catch (_) {
      // Keep the seeded fallback UOMs when the item-specific fetch fails.
    }
  }

  Future<List<AppMenuEntry>> _searchItemEntries(String query) async {
    final ItemPricesController controller = ref.read(
      itemPricesControllerProvider.notifier,
    );
    try {
      final List<ItemPriceItemOption> options = query.trim().isEmpty
          ? await controller.fetchInitialItemOptions()
          : await controller.fetchItemOptions(query: query);
      if (!mounted) {
        return const <AppMenuEntry>[];
      }
      setState(() {
        _itemOptions = _mergeItemOptions(
          options,
          _itemCodeController.text.trim(),
          _nameController.text.trim(),
          _uomController.text.trim(),
        );
      });
      return options
          .map(
            (ItemPriceItemOption option) =>
                AppMenuEntry(value: option.value, label: option.label),
          )
          .toList(growable: false);
    } catch (_) {
      return const <AppMenuEntry>[];
    }
  }

  Future<void> _pickValidFromDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial =
        AppDateFormat.parseFlexibleDate(_validFromController.text) ?? now;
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
      _validFromController.text = AppDateFormat.formatDisplayDate(picked);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double? rate = double.tryParse(_rateController.text.trim());
    if (rate == null || rate < 0) {
      context.showAppError(l10n.fieldValidNumberMessage(l10n.rateLabel));
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final ItemPricesController controller = ref.read(
      itemPricesControllerProvider.notifier,
    );
    final failure = widget.isEdit
        ? await controller.updateItemPrice(
            id: widget.itemPriceId!,
            itemName: _nameController.text,
            uom: _uomController.text,
            priceList: _priceListController.text,
            currency: _currencyController.text,
            validFrom: AppDateFormat.toServerDateString(
              _validFromController.text.trim(),
            ),
            rate: rate,
          )
        : await controller.createItemPrice(
            priceId: _priceIdController.text,
            itemCode: _itemCodeController.text,
            itemName: _nameController.text,
            uom: _uomController.text,
            priceList: _priceListController.text,
            currency: _currencyController.text,
            validFrom: AppDateFormat.toServerDateString(
              _validFromController.text.trim(),
            ),
            rate: rate,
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

    context.showAppSuccess(widget.isEdit
        ? l10n.updatedSuccessfullyMessage(l10n.itemPriceLabel)
        : l10n.createdSuccessfullyMessage(l10n.itemPriceLabel));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool isBusy = _loading || _submitting;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.itemPrices,
      isEdit: widget.isEdit,
    );

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.itemPriceLabel)
              : l10n.createTitle(l10n.itemPriceLabel),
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
                          else
                            AppSearchableValueField(
                              key: ValueKey<String>(
                                'item-${_selectedItemCode ?? ''}-${_itemOptions.length}',
                              ),
                              value: _selectedItemCode,
                              hintText: l10n.selectItemLabel,
                              search: _searchItemEntries,
                              entries: _itemOptions
                                  .map(
                                    (ItemPriceItemOption option) => AppMenuEntry(
                                      value: option.value,
                                      label: option.label,
                                    ),
                                  )
                                  .toList(growable: false),
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      final String normalized = (value ?? '')
                                          .trim();
                                      setState(() {
                                        _selectedItemCode = normalized.isEmpty
                                            ? null
                                            : normalized;
                                        _itemCodeController.text = normalized;
                                        final ItemPriceItemOption? selected =
                                            _itemOptions
                                                .cast<ItemPriceItemOption?>()
                                                .firstWhere(
                                                  (
                                                    ItemPriceItemOption? option,
                                                  ) => option?.value == value,
                                                  orElse: () => null,
                                                );
                                        _nameController.text =
                                            selected?.itemName ?? '';
                                        if (normalized.isEmpty) {
                                          _uomOptions = _defaultUomOptions;
                                          _selectedUom = null;
                                          _uomController.clear();
                                        } else if ((selected?.stockUom ?? '')
                                            .trim()
                                            .isNotEmpty) {
                                          _uomController.text = selected!
                                              .stockUom
                                              .trim();
                                          _selectedUom = selected.stockUom
                                              .trim();
                                        }
                                      });
                                      if (normalized.isNotEmpty) {
                                        unawaited(
                                          _loadItemUomOptions(
                                            normalized,
                                            preferredUom: _selectedUom,
                                            fallbackUom:
                                                _uomController.text.trim(),
                                          ),
                                        );
                                      }
                                    },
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
                          _FieldLabel(label: '${l10n.itemNameLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _nameController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: l10n.readFromItemHintLabel,
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.itemNameLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.uomLabel} *'),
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
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.uomLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _uomController,
                              decoration: InputDecoration(
                                hintText: l10n.uomLabel,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.uomLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.priceListLabel} *'),
                          if (_priceListOptions.isNotEmpty)
                            AppSearchableValueField(
                              key: ValueKey<String>(
                                'price-list-${_selectedPriceList ?? ''}-${_priceListOptions.length}',
                              ),
                              value: _selectedPriceList,
                              hintText: l10n.priceListLabel,
                              entries: _priceListOptions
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
                                        _selectedPriceList = value;
                                        _priceListController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.priceListLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _priceListController,
                              decoration: InputDecoration(
                                hintText: l10n.priceListLabel,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.priceListLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.currencyLabel} *'),
                          if (_currencyOptions.isNotEmpty)
                            AppSearchableValueField(
                              key: ValueKey<String>(
                                'currency-${_selectedCurrency ?? ''}-${_currencyOptions.length}',
                              ),
                              value: _selectedCurrency,
                              hintText: l10n.currencyLabel,
                              entries: _currencyOptions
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
                                        _selectedCurrency = value;
                                        _currencyController.text = (value ?? '')
                                            .trim();
                                      });
                                    },
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.currencyLabel,
                                  );
                                }
                                return null;
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _currencyController,
                              decoration: InputDecoration(
                                hintText: l10n.currencyLabel,
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return l10n.fieldRequiredMessage(
                                    l10n.currencyLabel,
                                  );
                                }
                                return null;
                              },
                            ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.validFromLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _validFromController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: AppDateFormat.currentFrappeDateFormat,
                              suffixIcon: IconButton(
                                onPressed: isBusy ? null : _pickValidFromDate,
                                icon: const Icon(Icons.calendar_today_outlined),
                              ),
                            ),
                            validator: (String? value) {
                              final String text = (value ?? '').trim();
                              if (text.isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.validFromLabel,
                                );
                              }
                              if (AppDateFormat.parseFlexibleDate(text) ==
                                  null) {
                                return l10n.fieldValidDateMessage(
                                  l10n.validFromLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.rateLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _rateController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: (String? value) {
                              final String text = (value ?? '').trim();
                              if (text.isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.rateLabel,
                                );
                              }
                              final double? parsed = double.tryParse(text);
                              if (parsed == null || parsed < 0) {
                                return l10n.fieldValidNumberMessage(
                                  l10n.rateLabel,
                                );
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

  List<ItemPriceItemOption> _mergeItemOptions(
    List<ItemPriceItemOption> options,
    String currentCode,
    String currentName,
    String currentUom,
  ) {
    final String code = currentCode.trim();
    final String name = currentName.trim();
    final String uom = currentUom.trim();

    final Map<String, ItemPriceItemOption> byCode =
        <String, ItemPriceItemOption>{
          for (final ItemPriceItemOption option in options)
            option.value: option,
        };
    if (code.isNotEmpty && !byCode.containsKey(code)) {
      byCode[code] = ItemPriceItemOption(
        value: code,
        label: name.isNotEmpty ? '$code - $name' : code,
        itemName: name,
        stockUom: uom,
      );
    }

    final List<ItemPriceItemOption> merged = byCode.values.toList(
      growable: false,
    );
    merged.sort(
      (ItemPriceItemOption a, ItemPriceItemOption b) =>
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

}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppFieldLabel(label: label);
  }
}
