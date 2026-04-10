import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';

class PurchaseInvoicePaymentSheet extends ConsumerStatefulWidget {
  const PurchaseInvoicePaymentSheet({
    super.key,
    required this.purchaseInvoice,
  });

  final PurchaseInvoiceEntity purchaseInvoice;

  @override
  ConsumerState<PurchaseInvoicePaymentSheet> createState() =>
      _PurchaseInvoicePaymentSheetState();
}

class _PurchaseInvoicePaymentSheetState
    extends ConsumerState<PurchaseInvoicePaymentSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _cashBankAccountController;
  bool _loadingPaymentModes = true;
  bool _loadingCashBankAccounts = true;
  bool _submitting = false;
  String _selectedPayMethod = '';
  List<String> _paymentModeOptions = const <String>[];
  List<String> _cashBankAccountOptions = const <String>[];

  @override
  void initState() {
    super.initState();
    _selectedPayMethod = widget.purchaseInvoice.paymentMode.trim();
    _cashBankAccountController = TextEditingController(
      text: widget.purchaseInvoice.cashBankAccount,
    );
    unawaited(_bootstrapLookups());
  }

  @override
  void dispose() {
    _cashBankAccountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final DateTime paymentDate = DateTime.now();
    final String paymentDateDisplay = AppDateFormat.formatDisplayDate(
      paymentDate,
      fallback: '-',
    );
    final double outstandingAmount = widget.purchaseInvoice
        .resolvedOutstandingAmount;
    final String amountText = NumberDisplay.amount(outstandingAmount);
    final String displayAmount = widget.purchaseInvoice.currency.trim().isEmpty
        ? amountText
        : '${widget.purchaseInvoice.currency} $amountText';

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
                'Process To Payment',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              _PaymentSummaryRow(label: 'Outstanding', value: displayAmount),
              const SizedBox(height: 12),
              _ReadOnlyField(
                label: 'Purchase Invoice',
                value: widget.purchaseInvoice.id,
              ),
              const SizedBox(height: 12),
              _ReadOnlyField(
                label: 'Supplier',
                value: widget.purchaseInvoice.supplier,
              ),
              const SizedBox(height: 12),
              _ReadOnlyField(
                label: 'Company',
                value: widget.purchaseInvoice.company,
              ),
              const SizedBox(height: 12),
              _ReadOnlyField(
                label: 'Due Date',
                value: AppDateFormat.formatDisplayDate(
                  widget.purchaseInvoice.dueDate,
                  fallback: '-',
                ),
              ),
              const SizedBox(height: 12),
              _ReadOnlyField(label: 'Payment Date', value: paymentDateDisplay),
              const SizedBox(height: 12),
              Text(
                'Pay Method',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (_paymentModeOptions.isNotEmpty)
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _paymentModeOptions
                      .map(
                        (String value) => _PayMethodChip(
                          label: value,
                          selected: _selectedPayMethod == value,
                          icon: _payMethodIcon(value),
                          onTap: _submitting
                              ? null
                              : () => _selectPayMethod(value),
                        ),
                      )
                      .toList(growable: false),
                )
              else if (_loadingPaymentModes)
                const AppLoadingValueField(label: 'Loading payment methods...')
              else
                Text(
                  'No payment methods available.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 12),
              AppSearchableMenuField(
                controller: _cashBankAccountController,
                hintText: 'Search cash/bank account',
                options: _cashBankAccountOptions,
                validator: (String? value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Cash/Bank Account is required';
                  }
                  return null;
                },
                onSelected: (String? value) {
                  _cashBankAccountController.text = (value ?? '').trim();
                },
              ),
              if (_loadingCashBankAccounts &&
                  _cashBankAccountOptions.isEmpty) ...<Widget>[
                const SizedBox(height: 10),
                const AppLoadingValueField(
                  label: 'Loading cash/bank accounts...',
                ),
              ],
              const SizedBox(height: 12),
              _ReadOnlyField(label: 'Paid Amount', value: displayAmount),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submitting ? null : _submit,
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
                      : const Text('Confirm Payment'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bootstrapLookups() async {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );

    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      () async {
        try {
          return await controller.fetchModeOfPaymentOptions();
        } catch (_) {
          return const <String>[];
        }
      }(),
      () async {
        try {
          return await controller.fetchCashBankAccountOptions();
        } catch (_) {
          return const <String>[];
        }
      }(),
    ]);

    if (!mounted) {
      return;
    }

    final List<String> paymentModes = _mergeStringOptions(
      results[0] as List<String>? ?? const <String>[],
      selectedValue: _selectedPayMethod,
    );
    final String seededPaymentMode =
        _selectedPayMethod.isNotEmpty
            ? _selectedPayMethod
            : (paymentModes.length == 1 ? paymentModes.first : '');
    final List<String> cashBankAccounts = _mergeStringOptions(
      results[1] as List<String>? ?? const <String>[],
      selectedValue: _cashBankAccountController.text,
    );
    final String seededCashBankAccount =
        _cashBankAccountController.text.trim().isNotEmpty
            ? _cashBankAccountController.text.trim()
            : _defaultCashBankAccountForMode(
                    paymentMode: seededPaymentMode,
                    options: cashBankAccounts,
                  ) ??
                  '';

    setState(() {
      _selectedPayMethod = seededPaymentMode;
      if (_cashBankAccountController.text.trim().isEmpty &&
          seededCashBankAccount.isNotEmpty) {
        _cashBankAccountController.text = seededCashBankAccount;
      }
      _paymentModeOptions = paymentModes;
      _cashBankAccountOptions = cashBankAccounts;
      _loadingPaymentModes = false;
      _loadingCashBankAccounts = false;
    });
  }

  List<String> _mergeStringOptions(
    List<String> options, {
    required String selectedValue,
  }) {
    final Set<String> merged = options
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet();
    final String normalizedSelected = selectedValue.trim();
    if (normalizedSelected.isNotEmpty) {
      merged.add(normalizedSelected);
    }
    return merged.toList(growable: false);
  }

  void _selectPayMethod(String value) {
    setState(() {
      _selectedPayMethod = value.trim();
      if (_cashBankAccountController.text.trim().isEmpty) {
        _cashBankAccountController.text =
            _defaultCashBankAccountForMode(
              paymentMode: value,
              options: _cashBankAccountOptions,
            ) ??
            '';
      }
    });
  }

  String? _defaultCashBankAccountForMode({
    required String paymentMode,
    required List<String> options,
  }) {
    final String normalizedMode = paymentMode.trim().toLowerCase();
    if (normalizedMode.isEmpty || options.isEmpty) {
      return null;
    }

    String? match;
    if (normalizedMode.contains('cash')) {
      match = options.cast<String?>().firstWhere(
        (String? option) => (option ?? '').toLowerCase().contains('cash'),
        orElse: () => null,
      );
    } else if (normalizedMode.contains('bank')) {
      match = options.cast<String?>().firstWhere(
        (String? option) => (option ?? '').toLowerCase().contains('bank'),
        orElse: () => null,
      );
    }

    match ??= options.cast<String?>().firstWhere((String? option) {
      final String normalized = (option ?? '').toLowerCase();
      return normalized.contains('cash') || normalized.contains('bank');
    }, orElse: () => options.first);

    final String resolved = (match ?? '').trim();
    return resolved.isEmpty ? null : resolved;
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    if (!widget.purchaseInvoice.canPayNow) {
      context.showAppError('This purchase invoice is not available for payment.');
      return;
    }
    if (_selectedPayMethod.trim().isEmpty) {
      context.showAppError('Select a pay method before confirming payment.');
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _submitting = true);
    final PurchaseInvoicePaymentResult result = await ref
        .read(purchaseInvoicesControllerProvider.notifier)
        .payPurchaseInvoice(
          purchaseInvoiceId: widget.purchaseInvoice.id,
          postingDate: AppDateFormat.formatServerDate(DateTime.now()),
          paymentMode: _selectedPayMethod,
          cashBankAccount: _cashBankAccountController.text.trim(),
          paidAmount: widget.purchaseInvoice.resolvedOutstandingAmount,
        );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    if (!result.isSuccess) {
      context.showAppFailure(
        result.failure ??
            const ValidationFailure(message: 'Unable to record payment.'),
      );
      return;
    }

    final String successMessage = result.message.trim().isNotEmpty
        ? result.message.trim()
        : result.paymentEntryId.trim().isNotEmpty
        ? 'Payment ${result.paymentEntryId.trim()} recorded successfully.'
        : 'Payment recorded successfully.';
    context.showAppSuccess(successMessage);
    Navigator.of(context).pop(true);
  }

  IconData _payMethodIcon(String value) {
    final String normalized = value.trim().toLowerCase();
    if (normalized.contains('cash')) {
      return Icons.payments_outlined;
    }
    if (normalized.contains('bank')) {
      return Icons.account_balance_outlined;
    }
    if (normalized.contains('kbz')) {
      return Icons.account_balance_wallet_outlined;
    }
    if (normalized.contains('wave')) {
      return Icons.waves_outlined;
    }
    return Icons.credit_card_outlined;
  }
}

class _PaymentSummaryRow extends StatelessWidget {
  const _PaymentSummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextStyle baseStyle =
        Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ) ??
            const TextStyle(fontSize: 18, fontWeight: FontWeight.w800);
    return Row(
      children: <Widget>[
        Expanded(child: Text('$label:', style: baseStyle)),
        Text(value, style: baseStyle),
      ],
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppHoverClearTextFormField(
      initialValue: value.trim().isEmpty ? '-' : value.trim(),
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _PayMethodChip extends StatelessWidget {
  const _PayMethodChip({
    required this.label,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primary.withValues(alpha: 0.12)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 18,
              color: selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: selected ? colorScheme.primary : colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
