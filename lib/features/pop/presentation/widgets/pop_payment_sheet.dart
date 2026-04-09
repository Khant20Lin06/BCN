import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import '../../domain/entities/pop_models.dart';
import '../controllers/pop_checkout_draft_controller.dart';
import '../controllers/pop_checkout_flow_controller.dart';

class PopPaymentSheet extends ConsumerStatefulWidget {
  const PopPaymentSheet({
    super.key,
    required this.cartEntries,
    required this.checkoutDraft,
  });

  final List<PopCartEntry> cartEntries;
  final PopCheckoutDraft checkoutDraft;

  @override
  ConsumerState<PopPaymentSheet> createState() => _PopPaymentSheetState();
}

class _PopPaymentSheetState extends ConsumerState<PopPaymentSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _totalController;
  late final TextEditingController _cashBankAccountController;
  bool _isPaid = false;
  bool _loadingPaymentModes = true;
  bool _loadingCashBankAccounts = true;
  bool _submitting = false;
  String _selectedPayMethod = '';
  List<String> _paymentModeOptions = const <String>[];
  List<String> _cashBankAccountOptions = const <String>[];

  @override
  void initState() {
    super.initState();
    _isPaid = widget.checkoutDraft.isPaid;
    _selectedPayMethod = widget.checkoutDraft.paymentMode.trim();
    _totalController = TextEditingController();
    _cashBankAccountController = TextEditingController(
      text: widget.checkoutDraft.cashBankAccount,
    );
    unawaited(_bootstrapLookups());
  }

  @override
  void dispose() {
    _totalController.dispose();
    _cashBankAccountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final double grandTotal = _grandTotal(widget.cartEntries);
    final String currencyCode = widget.checkoutDraft.currency.trim();
    final String totalText = NumberDisplay.amount(grandTotal);
    if (_totalController.text != totalText) {
      _totalController.text = totalText;
    }
    final String displayTotal = currencyCode.isEmpty
        ? totalText
        : '$currencyCode $totalText';
    final session = ref.watch(authControllerProvider).session;
    final bool canSaveDraft = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.create,
    );
    final bool canSubmit =
        AppPermissionResolver.can(
          session,
          AppModule.purchaseInvoices,
          PermissionAction.submit,
        ) &&
        canSaveDraft;
    final bool saveOnlyAction = canSaveDraft && !canSubmit;
    final String primaryActionLabel = saveOnlyAction
        ? 'Save Draft'
        : 'Confirm Payment';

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
              _PaymentSummaryRow(label: 'Subtotal', value: displayTotal),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                controller: _totalController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Total',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                initialValue: widget.checkoutDraft.supplier,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Supplier',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                initialValue: widget.checkoutDraft.company,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Company',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              AppHoverClearTextFormField(
                initialValue: widget.checkoutDraft.warehouse,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Warehouse',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Pay Method',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  _PayMethodChip(
                    label: 'Unpaid',
                    selected: !_isPaid,
                    icon: Icons.hourglass_bottom_rounded,
                    onTap: _submitting ? null : _selectUnpaid,
                  ),
                  ..._paymentModeOptions.map(
                    (String value) => _PayMethodChip(
                      label: value,
                      selected: _isPaid && _selectedPayMethod == value,
                      icon: _payMethodIcon(value),
                      onTap: _submitting ? null : () => _selectPayMethod(value),
                    ),
                  ),
                ],
              ),
              if (_loadingPaymentModes &&
                  _paymentModeOptions.isEmpty) ...<Widget>[
                const SizedBox(height: 10),
                const AppLoadingValueField(label: 'Loading payment methods...'),
              ],
              if (_isPaid) ...<Widget>[
                const SizedBox(height: 12),
                if (_loadingCashBankAccounts && _cashBankAccountOptions.isEmpty)
                  const AppLoadingValueField(
                    label: 'Loading cash/bank accounts...',
                  )
                else
                  AppSearchableMenuField(
                    controller: _cashBankAccountController,
                    hintText: 'Search cash/bank account',
                    options: _cashBankAccountOptions,
                    validator: (String? value) {
                      if (_isPaid && (value ?? '').trim().isEmpty) {
                        return 'Cash/Bank Account is required';
                      }
                      return null;
                    },
                    onSelected: (String? value) {
                      _cashBankAccountController.text = (value ?? '').trim();
                      unawaited(_persistPaymentDraft(grandTotal));
                    },
                  ),
                const SizedBox(height: 12),
                AppHoverClearTextFormField(
                  initialValue: displayTotal,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Paid Amount',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (canSaveDraft)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submitting
                        ? null
                        : () => _submit(saveOnly: saveOnlyAction),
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
                        : Text(primaryActionLabel),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  double _grandTotal(List<PopCartEntry> entries) {
    return entries.fold<double>(
      0,
      (double sum, PopCartEntry entry) => sum + entry.total,
    );
  }

  Future<void> _bootstrapLookups() async {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';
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
      () async {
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
    ]);
    if (!mounted) {
      return;
    }
    final PosProfileEntity? posProfile = results[2] as PosProfileEntity?;
    final String seededPayMethod = _selectedPayMethod.trim().isNotEmpty
        ? _selectedPayMethod.trim()
        : posProfile?.modeOfPayment.trim() ?? '';
    final List<String> mergedPaymentModes = _mergeStringOptions(
      results[0] as List<String>? ?? const <String>[],
      selectedValue: seededPayMethod,
    );
    final String seededCashBankAccount =
        _cashBankAccountController.text.trim().isNotEmpty
        ? _cashBankAccountController.text.trim()
        : _defaultCashBankAccountForMode(
                paymentMode: seededPayMethod,
                options: results[1] as List<String>? ?? const <String>[],
              ) ??
              '';
    final List<String> mergedCashBankAccounts = _mergeStringOptions(
      results[1] as List<String>? ?? const <String>[],
      selectedValue: seededCashBankAccount,
    );
    setState(() {
      if (_selectedPayMethod.trim().isEmpty && seededPayMethod.isNotEmpty) {
        _selectedPayMethod = seededPayMethod;
      }
      if (_cashBankAccountController.text.trim().isEmpty &&
          seededCashBankAccount.isNotEmpty) {
        _cashBankAccountController.text = seededCashBankAccount;
      }
      _paymentModeOptions = mergedPaymentModes;
      _cashBankAccountOptions = mergedCashBankAccounts;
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

  void _selectUnpaid() {
    setState(() {
      _isPaid = false;
      _selectedPayMethod = '';
      _cashBankAccountController.clear();
    });
    unawaited(_persistPaymentDraft(_grandTotal(widget.cartEntries)));
  }

  void _selectPayMethod(String value) {
    setState(() {
      _isPaid = true;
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
    unawaited(_persistPaymentDraft(_grandTotal(widget.cartEntries)));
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

  Future<void> _persistPaymentDraft(double grandTotal) async {
    await ref
        .read(popCheckoutDraftProvider.notifier)
        .savePaymentDraft(
          isPaid: _isPaid,
          paymentMode: _selectedPayMethod,
          cashBankAccount: _cashBankAccountController.text.trim(),
          paidAmount: _isPaid ? grandTotal : 0,
        );
  }

  PopCheckoutDraft _buildEffectiveDraft(double grandTotal) {
    return widget.checkoutDraft.copyWith(
      isPaid: _isPaid,
      paymentMode: _selectedPayMethod,
      cashBankAccount: _cashBankAccountController.text.trim(),
      paidAmount: _isPaid ? grandTotal : 0,
      status: PopCheckoutStatus.open,
      serverInvoiceId: '',
    );
  }

  Future<void> _submit({required bool saveOnly}) async {
    if (_submitting) {
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (widget.cartEntries.isEmpty) {
      context.showAppError('POP cart is empty. Add items first.');
      return;
    }

    final double grandTotal = _grandTotal(widget.cartEntries);
    final PopCheckoutDraft effectiveDraft = _buildEffectiveDraft(grandTotal);

    setState(() => _submitting = true);
    await _persistPaymentDraft(grandTotal);
    final PopCheckoutFlowResult result = saveOnly
        ? await ref
              .read(popCheckoutFlowControllerProvider)
              .saveDraft(
                cartEntries: widget.cartEntries,
                checkoutDraft: effectiveDraft,
              )
        : await ref
              .read(popCheckoutFlowControllerProvider)
              .submit(
                cartEntries: widget.cartEntries,
                checkoutDraft: effectiveDraft,
              );
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);

    switch (result.type) {
      case PopCheckoutFlowResultType.success:
        context.showAppSuccess(
          saveOnly
              ? 'Purchase Invoice ${result.invoiceId} saved as draft.'
              : 'Purchase Invoice ${result.invoiceId} submitted successfully.',
        );
        context.go('/pop');
      case PopCheckoutFlowResultType.validationError:
        context.showAppError(result.message ?? 'Unable to continue checkout.');
      case PopCheckoutFlowResultType.failure:
        context.showAppFailure(
          result.failure ??
              const ValidationFailure(message: 'Checkout failed.'),
        );
      case PopCheckoutFlowResultType.draftCreatedPendingSubmit:
        context.showAppError(
          result.message ?? 'Draft purchase invoice is waiting to submit.',
        );
        Navigator.of(context).pop();
    }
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
