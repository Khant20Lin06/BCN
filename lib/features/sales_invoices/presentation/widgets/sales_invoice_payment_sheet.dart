import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/sales_invoices_controller.dart';

class SalesInvoicePaymentSheet extends ConsumerStatefulWidget {
  const SalesInvoicePaymentSheet({
    super.key,
    required this.salesInvoice,
  });

  final SalesInvoiceEntity salesInvoice;

  @override
  ConsumerState<SalesInvoicePaymentSheet> createState() =>
      _SalesInvoicePaymentSheetState();
}

class _SalesInvoicePaymentSheetState
    extends ConsumerState<SalesInvoicePaymentSheet> {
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
    _selectedPayMethod = widget.salesInvoice.paymentMode.trim();
    _cashBankAccountController = TextEditingController(
      text: widget.salesInvoice.cashBankAccount,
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final DateTime paymentDate = DateTime.now();
    final String paymentDateDisplay = AppDateFormat.formatDisplayDate(
      paymentDate,
      fallback: '-',
    );
    final double outstandingAmount = widget.salesInvoice.resolvedOutstandingAmount;
    final String amountText = NumberDisplay.amount(outstandingAmount);
    final String displayAmount = widget.salesInvoice.currency.trim().isEmpty
        ? amountText
        : '${widget.salesInvoice.currency} $amountText';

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
                l10n.posProcessToPaymentLabel,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              _PaymentSummaryRow(label: l10n.outstandingLabel, value: displayAmount),
              const SizedBox(height: 12),
              _ReadOnlyField(
                label: l10n.salesInvoiceLabel,
                value: widget.salesInvoice.id,
              ),
              const SizedBox(height: 12),
              _ReadOnlyField(label: l10n.customerLabel, value: widget.salesInvoice.customer),
              const SizedBox(height: 12),
              _ReadOnlyField(label: l10n.companyLabel, value: widget.salesInvoice.company),
              const SizedBox(height: 12),
              _ReadOnlyField(
                label: l10n.dueDateLabel,
                value: AppDateFormat.formatDisplayDate(
                  widget.salesInvoice.dueDate,
                  fallback: '-',
                ),
              ),
              const SizedBox(height: 12),
              _ReadOnlyField(label: l10n.paymentDateLabel, value: paymentDateDisplay),
              const SizedBox(height: 12),
              Text(
                l10n.posPayMethodLabel,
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
                AppLoadingValueField(label: l10n.loadingPaymentMethodsLabel)
              else
                Text(
                  l10n.noPaymentMethodsAvailableLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 12),
              AppSearchableMenuField(
                controller: _cashBankAccountController,
                hintText: l10n.searchCashBankAccountHint,
                options: _cashBankAccountOptions,
                validator: (String? value) {
                  if ((value ?? '').trim().isEmpty) {
                    return l10n.cashBankAccountRequiredMessage;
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
                AppLoadingValueField(
                  label: l10n.loadingCashBankAccountsLabel,
                ),
              ],
              const SizedBox(height: 12),
              _ReadOnlyField(label: l10n.paidAmountLabel, value: displayAmount),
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
                      : Text(l10n.confirmPaymentLabel),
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
    final String seededPaymentMode = _selectedPayMethod.isNotEmpty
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (_submitting) {
      return;
    }
    if (!widget.salesInvoice.canPayNow) {
      context.showAppError(l10n.salesInvoiceUnavailableForPaymentMessage);
      return;
    }
    if (_selectedPayMethod.trim().isEmpty) {
      context.showAppError(
        l10n.posSelectPayMethodBeforeConfirmingPaymentMessage,
      );
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _submitting = true);
    final SalesInvoicePaymentResult result = await ref
        .read(salesInvoicesControllerProvider.notifier)
        .paySalesInvoice(
          salesInvoiceId: widget.salesInvoice.id,
          postingDate: AppDateFormat.formatServerDate(DateTime.now()),
          paymentMode: _selectedPayMethod,
          cashBankAccount: _cashBankAccountController.text.trim(),
          paidAmount: widget.salesInvoice.resolvedOutstandingAmount,
        );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    if (!result.isSuccess) {
      context.showAppFailure(
        result.failure != null
            ? _localizedFailure(result.failure!, l10n)
            : ValidationFailure(
                message: l10n.salesInvoiceUnableToRecordPaymentMessage,
              ),
      );
      return;
    }

    final String successMessage = _localizedSuccessMessage(result, l10n);
    context.showAppSuccess(successMessage);
    Navigator.of(context).pop(true);
  }

  Failure _localizedFailure(Failure failure, AppLocalizations l10n) {
    final String message = failure.message.trim();
    final String? localizedMessage = switch (message) {
      'Sales Invoice is required.' => l10n.salesInvoiceRequiredMessage,
      'Payment date is required.' => l10n.paymentDateRequiredMessage,
      'Mode of Payment is required.' => l10n.modeOfPaymentRequiredMessage,
      'Cash/Bank Account is required.' => l10n.cashBankAccountRequiredMessage,
      'Paid amount must be greater than zero.' =>
        l10n.paidAmountMustBeGreaterThanZeroMessage,
      'ERPNext created Payment Entry without returning a document name.' =>
        l10n.paymentEntryMissingDocumentNameMessage,
      'ERPNext created the Payment Entry but it did not reach Submitted status.' =>
        l10n.paymentEntryDidNotReachSubmittedMessage,
      'ERPNext could not record payment for this Sales Invoice. Please review the payment method, cash/bank account, and receivable setup.' =>
        l10n.salesInvoicePaymentFallbackFailureMessage,
      'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.' =>
        l10n.salesInvoicePaymentRejectedMessage,
      _ => null,
    };
    return localizedMessage == null
        ? failure
        : copyFailureWithMessage(failure, localizedMessage);
  }

  String _localizedSuccessMessage(
    SalesInvoicePaymentResult result,
    AppLocalizations l10n,
  ) {
    final String paymentEntryId = result.paymentEntryId.trim();
    if (paymentEntryId.isNotEmpty) {
      return l10n.salesInvoicePaymentEntryRecordedSuccessfullyMessage(
        paymentEntryId,
      );
    }
    final String message = result.message.trim();
    if (message == 'Payment recorded successfully.' ||
        RegExp(r'^Payment\s+\S+\s+recorded successfully\.$').hasMatch(message)) {
      return l10n.salesInvoicePaymentRecordedSuccessfullyMessage;
    }
    return message.isNotEmpty
        ? message
        : l10n.salesInvoicePaymentRecordedSuccessfullyMessage;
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
