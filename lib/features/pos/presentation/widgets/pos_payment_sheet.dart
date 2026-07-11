import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../../domain/entities/pos_cart_models.dart';
import '../controllers/pos_cart_controller.dart';
import '../controllers/pos_checkout_flow_controller.dart';
import '../controllers/pos_checkout_draft_controller.dart';
import '../utils/pos_checkout_success.dart';

class PosPaymentSheet extends ConsumerStatefulWidget {
  const PosPaymentSheet({
    super.key,
    required this.cartEntries,
    required this.checkoutDraft,
  });

  final List<PosCartEntry> cartEntries;
  final PosCheckoutDraft checkoutDraft;

  @override
  ConsumerState<PosPaymentSheet> createState() => _PosPaymentSheetState();
}

class _PosPaymentSheetState extends ConsumerState<PosPaymentSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _totalController;
  List<String> _payMethods = const <String>[];
  bool _loadingPayMethods = true;
  bool _submitting = false;
  late String _selectedPayMethod;

  @override
  void initState() {
    super.initState();
    _selectedPayMethod = widget.checkoutDraft.paymentMode.trim();
    _totalController = TextEditingController();
    _updateTotal();
    unawaited(_bootstrapPayMethods());
  }

  @override
  void dispose() {
    _totalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<PosCartEntry> cartEntries = ref.watch(posCartControllerProvider);
    final List<PosCartEntry> effectiveEntries = cartEntries.isEmpty
        ? widget.cartEntries
        : cartEntries;
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final double subtotal = _subtotal(effectiveEntries);
    final bool isReturnMode = widget.checkoutDraft.isReturnMode;
    final double signedSubtotal = isReturnMode ? -subtotal : subtotal;
    final String totalText = NumberDisplay.amount(signedSubtotal);
    if (_totalController.text != totalText) {
      _totalController.text = totalText;
    }
    final String currencyCode = effectiveEntries
        .map((PosCartEntry entry) => (entry.item.currency ?? '').trim())
        .firstWhere((String value) => value.isNotEmpty, orElse: () => '');
    final String customerEmail = widget.checkoutDraft.email.trim();
    final String customerPhoneNumber = widget.checkoutDraft.phoneNumber.trim();

    String money(double value) {
      final String amount = NumberDisplay.amount(value);
      return currencyCode.isEmpty ? amount : '$currencyCode $amount';
    }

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
                isReturnMode
                    ? l10n.posProcessReturnLabel
                    : l10n.posProcessToPaymentLabel,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              _PaymentSummaryRow(
                label: isReturnMode
                    ? l10n.posRefundTotalLabel
                    : l10n.subtotalLabel,
                value: money(signedSubtotal),
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                controller: _totalController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: l10n.totalLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                initialValue: widget.checkoutDraft.customer,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: l10n.customerLabel,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (customerEmail.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                AppHoverClearTextFormField(
                  initialValue: customerEmail,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: l10n.emailLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
              if (customerPhoneNumber.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                AppHoverClearTextFormField(
                  initialValue: customerPhoneNumber,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: l10n.phoneNumberLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                isReturnMode
                    ? l10n.posRefundMethodLabel
                    : l10n.posPayMethodLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (_loadingPayMethods && _payMethods.isEmpty)
                AppLoadingValueField(label: l10n.loadingPaymentMethodsLabel)
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _payMethods
                      .map(
                        (String value) => _PayMethodChip(
                          label: value,
                          selected: _selectedPayMethod == value,
                          icon: _payMethodIcon(value),
                          onTap: () {
                            setState(() => _selectedPayMethod = value);
                            unawaited(_persistPaymentDraft());
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed:
                      _submitting || (_loadingPayMethods && _payMethods.isEmpty)
                      ? null
                      : () => _confirmPayment(effectiveEntries),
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
                      : Text(
                          isReturnMode
                              ? l10n.posConfirmReturnLabel
                              : l10n.posConfirmPaymentLabel,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bootstrapPayMethods() async {
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final String username =
        ref.read(authControllerProvider).session?.username ?? '';

    List<String> serverValues = const <String>[];
    try {
      serverValues = await controller.fetchModeOfPaymentOptions();
    } catch (_) {
      serverValues = const <String>['Cash', 'KBZPay', 'WavePay', 'Bank Transfer'];
    }

    // Filter by POS Profile allowed payment methods when available.
    List<String> values = serverValues;
    if (username.isNotEmpty) {
      try {
        final profile = await ref
            .read(posProfilesControllerProvider.notifier)
            .getDefaultPosProfileForUser(username);
        if (profile != null && profile.allowedPaymentMethods.isNotEmpty) {
          final Set<String> allowed = profile.allowedPaymentMethods
              .map((String m) => m.trim().toLowerCase())
              .toSet();
          values = serverValues
              .where((String m) => allowed.contains(m.trim().toLowerCase()))
              .toList(growable: false);
        }
      } catch (_) {
        // Keep server values if profile fetch fails.
      }
    }

    final Set<String> merged = values
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet();
    if (_selectedPayMethod.trim().isNotEmpty) {
      merged.add(_selectedPayMethod.trim());
    }
    if (merged.isEmpty) {
      merged.add('Cash');
    }
    if (_selectedPayMethod.trim().isEmpty) {
      _selectedPayMethod = merged.first;
      unawaited(_persistPaymentDraft());
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _payMethods = merged.toList(growable: false);
      _loadingPayMethods = false;
    });
  }

  double _subtotal(List<PosCartEntry> entries) => entries.fold<double>(
    0,
    (double sum, PosCartEntry entry) => sum + entry.total,
  );

  void _updateTotal() {
    _totalController.text = NumberDisplay.amount(_subtotal(widget.cartEntries));
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _persistPaymentDraft() async {
    await ref
        .read(posCheckoutDraftProvider.notifier)
        .savePaymentDraft(paymentMode: _selectedPayMethod, taxAmount: 0);
  }

  Future<void> _confirmPayment(List<PosCartEntry> cartEntries) async {
    if (_submitting) {
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (cartEntries.isEmpty) {
      context.showAppError(
        AppLocalizations.of(
          context,
        )!.posCartEmptyAddItemsBeforeConfirmingPaymentMessage,
      );
      return;
    }
    final String paymentMode = _selectedPayMethod.trim();
    if (paymentMode.isEmpty) {
      context.showAppError(
        AppLocalizations.of(
          context,
        )!.posSelectPayMethodBeforeConfirmingPaymentMessage,
      );
      return;
    }

    setState(() => _submitting = true);
    await _persistPaymentDraft();
    final PosCheckoutFlowResult result = await ref
        .read(posCheckoutFlowControllerProvider)
        .confirmPayment(
          cartEntries: cartEntries,
          checkoutDraft: widget.checkoutDraft,
          paymentMode: paymentMode,
        );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    switch (result.type) {
      case PosCheckoutFlowResultType.success:
        await showSalesInvoiceSuccessAndReturnToPos(
          context,
          ref,
          invoiceId: result.invoiceId,
          closeCurrentSheet: true,
        );
      case PosCheckoutFlowResultType.validationError:
        context.showAppError(
          result.message ??
              AppLocalizations.of(context)!.posUnableToContinueCheckoutMessage,
        );
      case PosCheckoutFlowResultType.failure:
        context.showAppFailure(
          result.failure ??
              ValidationFailure(
                message: AppLocalizations.of(context)!.posCheckoutFailedMessage,
              ),
        );
      case PosCheckoutFlowResultType.draftCreatedPendingSubmit:
        context.showAppError(
          result.message ??
              AppLocalizations.of(
                context,
              )!.posSalesInvoiceCreatedDraftSubmitFailedMessage,
        );
        Navigator.of(context).pop();
    }
  }

  IconData _payMethodIcon(String value) {
    final String normalized = value.trim().toLowerCase();
    if (normalized.contains('cash')) {
      return Icons.payments_outlined;
    }
    if (normalized.contains('kbz')) {
      return Icons.account_balance_wallet_outlined;
    }
    if (normalized.contains('wave')) {
      return Icons.waves_outlined;
    }
    if (normalized.contains('bank')) {
      return Icons.account_balance_outlined;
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
        Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800) ??
        const TextStyle(fontSize: 18, fontWeight: FontWeight.w800);
    return Row(
      children: <Widget>[
        Expanded(child: Text('$label:', style: baseStyle)),
        Text(value, style: baseStyle),
      ],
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
  final VoidCallback onTap;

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
