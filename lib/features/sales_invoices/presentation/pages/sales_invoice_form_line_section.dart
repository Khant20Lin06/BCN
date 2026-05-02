part of 'sales_invoice_form_page.dart';

List<Widget> _buildSalesInvoiceItemLines(
  _SalesInvoiceFormPageState state,
  bool isBusy,
) {
  final List<Widget> widgets = <Widget>[];
  final ThemeData theme = Theme.of(state.context);
  final AppLocalizations l10n = AppLocalizations.of(state.context)!;

  for (int index = 0; index < state._lines.length; index++) {
    final _SalesInvoiceLineDraft line = state._lines[index];
    final double subtotal = state._lineSubtotal(line);
    final List<String> batchChoices = line.batchOptions
        .map((ItemBatchOption option) => option.batchNo)
        .toList(growable: false);

    widgets.add(
      Container(
        margin: EdgeInsets.only(
          bottom: index == state._lines.length - 1 ? 0 : 10,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.3,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.salesInvoiceLineLabel(index + 1),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: isBusy
                      ? null
                      : () => state._scanBarcodeForLine(index, line),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  tooltip: l10n.scanBarcodeTooltip,
                ),
                if (state._lines.length > 1)
                  IconButton(
                    onPressed: isBusy ? null : () => state._removeItemLine(index),
                    icon: const Icon(Icons.delete_outline_rounded),
                    tooltip: l10n.removeLineTooltip,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _FieldLabel(label: '${l10n.itemLabel} *'),
            AppSearchableValueField(
              key: ValueKey<String>(
                'sales-invoice-item-$index-${line.selectedItemCode ?? ''}',
              ),
              value: line.selectedItemCode,
              displayText: _displaySalesInvoiceItemLabel(state, line),
              hintText: l10n.searchItemHint,
              enabled: !isBusy,
              entries: state._itemOptions
                  .map(
                    (SalesInvoiceItemOption option) => AppMenuEntry(
                      value: option.value,
                      label: option.label,
                    ),
                  )
                  .toList(growable: false),
              search: state._searchSalesItemEntries,
              onSelected: (String? value) {
                final String normalized = (value ?? '').trim();
                if (normalized.isEmpty) {
                  state._applyState(() {
                    line.selectedItemCode = null;
                    line.selectedItemLabel = null;
                    line.itemCodeController.clear();
                    line.uomRows = const <ItemUomRow>[];
                    line.selectedUom = null;
                    line.conversionFactor = 1;
                    line.hasBatchNo = false;
                    line.hasSerialNo = false;
                    line.hasExpiryDate = false;
                    state._clearLineTracking(line);
                    line.rateController.clear();
                  });
                  state._markDirty();
                  return;
                }
                state._markDirty();
                unawaited(
                  state._applyItemSelection(
                    line,
                    normalized,
                    preferredLabel: state._itemOptions
                        .firstWhere(
                          (SalesInvoiceItemOption option) =>
                              option.value == normalized,
                          orElse: () => SalesInvoiceItemOption(
                            value: normalized,
                            label: normalized,
                            itemCode: normalized,
                          ),
                        )
                        .label,
                    forceRateHydrate: true,
                  ),
                );
              },
              validator: (String? value) =>
                  value == null || value.trim().isEmpty
                  ? l10n.pleaseSelect(l10n.itemLabel)
                  : null,
            ),
            const SizedBox(height: 10),
            _FieldLabel(label: '${l10n.uomLabel} *'),
            if (line.uomRows.isNotEmpty)
              AppSearchableValueField(
                key: ValueKey<String>(
                  'sales-invoice-uom-$index-${line.selectedUom ?? ''}-${line.uomRows.length}',
                ),
                value: line.selectedUom,
                hintText: l10n.selectUomLabel,
                enabled: !isBusy,
                entries: line.uomRows
                    .map(
                      (ItemUomRow row) =>
                          AppMenuEntry(value: row.uom, label: row.uom),
                    )
                    .toList(growable: false),
                onSelected: (String? value) {
                  final String normalized = (value ?? '').trim();
                  if (normalized.isEmpty) {
                    return;
                  }
                  state._applyState(() {
                    line.selectedUom = normalized;
                    line.conversionFactor = resolveItemConversionFactor(
                      line.uomRows,
                      normalized,
                      fallback: line.conversionFactor,
                    );
                  });
                  state._markDirty();
                  unawaited(state._hydrateLineRate(line, force: true));
                },
              )
            else
              AppHoverClearTextFormField(
                initialValue: line.selectedUom ?? '',
                readOnly: true,
                decoration: InputDecoration(hintText: l10n.selectItemFirstHint),
              ),
            if (line.hasBatchNo || line.hasSerialNo || line.hasExpiryDate) ...<
              Widget
            >[
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final List<Widget> trackingFields = <Widget>[
                    if (line.hasBatchNo)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _FieldLabel(
                            label: state.widget.isReturn
                                ? l10n.batchLabel
                                : '${l10n.batchLabel} *',
                          ),
                          if (state.widget.isReturn)
                            AppHoverClearTextFormField(
                              controller: line.batchNoController,
                              readOnly: true,
                              decoration: InputDecoration(
                                hintText: l10n.autoFilledFromOriginalSalesInvoiceHint,
                              ),
                            )
                          else if (line.batchOptionsLoading)
                            AppLoadingValueField(
                              label: l10n.loadingValidBatchesLabel,
                            )
                          else if (batchChoices.length > 1)
                            AppSearchableMenuField(
                              controller: line.batchNoController,
                              hintText: l10n.chooseBatchNumberHint,
                              options: batchChoices,
                              onSelected: (String? value) {
                                final String normalized = (value ?? '').trim();
                                if (normalized.isEmpty) {
                                  return;
                                }
                                final ItemBatchOption? selected = line
                                    .batchOptions
                                    .cast<ItemBatchOption?>()
                                    .firstWhere(
                                      (ItemBatchOption? option) =>
                                          option?.batchNo == normalized,
                                      orElse: () => null,
                                    );
                                if (selected == null) {
                                  return;
                                }
                                state._applyState(() {
                                  state._applyBatchSelection(line, selected);
                                });
                                state._markDirty();
                              },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: line.batchNoController,
                              readOnly: batchChoices.length == 1,
                              decoration: InputDecoration(
                                hintText: batchChoices.length == 1
                                    ? l10n.autoFilledFromAvailableBatchHint
                                    : l10n.enterBatchNumberHint,
                              ),
                            ),
                        ],
                      ),
                    if (line.hasSerialNo)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _FieldLabel(label: l10n.serialLabel),
                          AppHoverClearTextFormField(
                            controller: line.serialNoController,
                            decoration: InputDecoration(
                              hintText: l10n.serialLabel,
                            ),
                            minLines: 1,
                            maxLines: 3,
                          ),
                        ],
                      ),
                    if (line.hasExpiryDate)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _FieldLabel(label: l10n.expiryDateLabel),
                          AppHoverClearTextFormField(
                            controller: line.expiryDateController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: AppDateFormat.currentFrappeDateFormat,
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                              ),
                            ),
                            onTap: () => state._pickLineExpiryDate(line),
                          ),
                        ],
                      ),
                  ];
                  if (trackingFields.length == 1 || constraints.maxWidth < 560) {
                    final List<Widget> stackedFields = trackingFields
                        .expand<Widget>((Widget field) sync* {
                          yield field;
                          yield const SizedBox(height: 10);
                        })
                        .toList();
                    if (stackedFields.isNotEmpty) {
                      stackedFields.removeLast();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: stackedFields,
                    );
                  }
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: trackingFields
                        .map(
                          (Widget field) => SizedBox(
                            width: (constraints.maxWidth - 10) / 2,
                            child: field,
                          ),
                        )
                        .toList(growable: false),
                  );
                },
              ),
            ],
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool compact = constraints.maxWidth < 560;
                final Widget qtyField = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _FieldLabel(label: '${l10n.qtyLabel} *'),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          IconButton(
                            key: ValueKey<String>(
                              'sales-invoice-line-$index-qty-decrement',
                            ),
                            onPressed: isBusy
                                ? null
                                : () => state._adjustLineQty(line, -1),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          Expanded(
                            child: AppHoverClearTextFormField(
                              controller: line.qtyController,
                              textAlign: TextAlign.center,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                hintText: '1',
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                isDense: true,
                              ),
                              onChanged: (_) {
                                state._applyState(() {});
                              },
                              onEditingComplete: () {
                                final double? value = state._parseNullableAmount(
                                  line.qtyController.text,
                                );
                                state._applyState(() {
                                  line.qtyController.text = value == null
                                      ? '1'
                                      : NumberDisplay.decimal(value);
                                });
                                unawaited(state._refreshLineBatchOptions(line));
                              },
                            ),
                          ),
                          IconButton(
                            key: ValueKey<String>(
                              'sales-invoice-line-$index-qty-increment',
                            ),
                            onPressed: isBusy
                                ? null
                                : () => state._adjustLineQty(line, 1),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                final Widget rateField = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _FieldLabel(label: l10n.itemPriceLabel),
                    AppHoverClearTextFormField(
                      controller: line.rateController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.itemPriceLabel,
                      ),
                      onChanged: (_) {
                        state._applyState(() {});
                      },
                      onEditingComplete: () {
                        final double? value = state._parseNullableAmount(
                          line.rateController.text,
                        );
                        state._applyState(() {
                          line.rateController.text = value == null
                              ? ''
                              : NumberDisplay.decimal(value);
                        });
                      },
                    ),
                  ],
                );
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      qtyField,
                      const SizedBox(height: 12),
                      rateField,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: qtyField),
                    const SizedBox(width: 10),
                    Expanded(child: rateField),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Text(
              '${l10n.totalLabel} ${NumberDisplay.amount(subtotal)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  return widgets;
}

String _displaySalesInvoiceItemLabel(
  _SalesInvoiceFormPageState state,
  _SalesInvoiceLineDraft line,
) {
  final String explicitLabel = (line.selectedItemLabel ?? '').trim();
  if (explicitLabel.isNotEmpty) {
    return explicitLabel;
  }
  final String itemCode = state._lineItemCode(line);
  if (itemCode.isEmpty) {
    return '';
  }
  final SalesInvoiceItemOption? option = state._itemOptions
      .cast<SalesInvoiceItemOption?>()
      .firstWhere(
        (SalesInvoiceItemOption? value) => value?.itemCode.trim() == itemCode,
        orElse: () => null,
      );
  return (option?.label ?? itemCode).trim();
}

IconData _iconForSalesInvoicePaymentMode(String label) {
  final String normalized = label.toLowerCase();
  if (normalized.contains('card')) {
    return Icons.credit_card_rounded;
  }
  if (normalized.contains('cash')) {
    return Icons.payments_outlined;
  }
  if (normalized.contains('digital') ||
      normalized.contains('wallet') ||
      normalized.contains('mobile')) {
    return Icons.smartphone_outlined;
  }
  if (normalized.contains('bank')) {
    return Icons.account_balance_outlined;
  }
  return Icons.wallet_outlined;
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppFieldLabel(label: label);
  }
}

class _InlineCheckboxField extends StatelessWidget {
  const _InlineCheckboxField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Checkbox(
            value: value,
            onChanged: onChanged == null
                ? null
                : (bool? next) => onChanged!(next ?? false),
            visualDensity: VisualDensity.compact,
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeOfPaymentChip extends StatelessWidget {
  const _ModeOfPaymentChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.readOnly,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool readOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return InkWell(
      onTap: readOnly ? null : onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.secondaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 20,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: selected ? scheme.primary : scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
