import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../purchase_invoices/presentation/controllers/purchase_invoices_controller.dart';
import '../../domain/entities/pop_models.dart';
import 'pop_cart_controller.dart';
import 'pop_checkout_draft_controller.dart';

final popCheckoutFlowControllerProvider = Provider<PopCheckoutFlowController>((
  Ref ref,
) {
  return PopCheckoutFlowController(
    purchaseInvoicesController: ref.read(
      purchaseInvoicesControllerProvider.notifier,
    ),
    cartController: ref.read(popCartControllerProvider.notifier),
    checkoutDraftController: ref.read(popCheckoutDraftProvider.notifier),
  );
});

class PopCheckoutFlowController {
  PopCheckoutFlowController({
    required PurchaseInvoicesController purchaseInvoicesController,
    required PopCartController cartController,
    required PopCheckoutDraftController checkoutDraftController,
  }) : _purchaseInvoicesController = purchaseInvoicesController,
       _cartController = cartController,
       _checkoutDraftController = checkoutDraftController;

  final PurchaseInvoicesController _purchaseInvoicesController;
  final PopCartController _cartController;
  final PopCheckoutDraftController _checkoutDraftController;

  Future<PopCheckoutFlowResult> saveDraft({
    required List<PopCartEntry> cartEntries,
    required PopCheckoutDraft checkoutDraft,
  }) {
    return _createInvoice(
      cartEntries: cartEntries,
      checkoutDraft: checkoutDraft,
      submitAfterCreate: false,
    );
  }

  Future<PopCheckoutFlowResult> submit({
    required List<PopCartEntry> cartEntries,
    required PopCheckoutDraft checkoutDraft,
  }) async {
    if (checkoutDraft.hasPendingSubmit) {
      return retryPendingSubmit(checkoutDraft);
    }
    return _createInvoice(
      cartEntries: cartEntries,
      checkoutDraft: checkoutDraft,
      submitAfterCreate: true,
    );
  }

  Future<PopCheckoutFlowResult> retryPendingSubmit(
    PopCheckoutDraft checkoutDraft,
  ) async {
    final String invoiceId = checkoutDraft.serverInvoiceId.trim();
    if (invoiceId.isEmpty) {
      return const PopCheckoutFlowResult.validationError(
        'No draft purchase invoice found to retry.',
      );
    }

    final Failure? submitFailure = await _purchaseInvoicesController
        .submitPurchaseInvoice(invoiceId);
    if (submitFailure != null) {
      await _checkoutDraftController.markSubmitFailed(invoiceId);
      return PopCheckoutFlowResult.failure(submitFailure);
    }

    await _cartController.clear();
    await _checkoutDraftController.clear();
    return PopCheckoutFlowResult.success(invoiceId);
  }

  Future<PopCheckoutFlowResult> _createInvoice({
    required List<PopCartEntry> cartEntries,
    required PopCheckoutDraft checkoutDraft,
    required bool submitAfterCreate,
  }) async {
    final String validationMessage = _validate(
      cartEntries: cartEntries,
      checkoutDraft: checkoutDraft,
    );
    if (validationMessage.isNotEmpty) {
      return PopCheckoutFlowResult.validationError(validationMessage);
    }

    final double grandTotal = cartEntries.fold<double>(
      0,
      (double sum, PopCartEntry entry) => sum + entry.total,
    );
    final List<PurchaseInvoiceLineInput> lines = _buildLines(
      cartEntries,
      warehouse: checkoutDraft.warehouse,
    );
    final Failure? batchFailure = await _purchaseInvoicesController
        .ensureBatchesExistForLines(lines);
    if (batchFailure != null) {
      return PopCheckoutFlowResult.failure(batchFailure);
    }
    final PurchaseInvoiceCreateResult createResult =
        await _purchaseInvoicesController.createPurchaseInvoiceAndReturnId(
          supplier: checkoutDraft.supplier,
          company: checkoutDraft.company,
          postingDate: checkoutDraft.postingDate,
          dueDate: checkoutDraft.dueDate,
          currency: checkoutDraft.currency,
          isPaid: checkoutDraft.isPaid,
          paymentMode: checkoutDraft.paymentMode,
          cashBankAccount: checkoutDraft.cashBankAccount,
          paymentAmount: checkoutDraft.isPaid ? grandTotal : null,
          warehouse: checkoutDraft.warehouse,
          lines: lines,
        );
    if (createResult.failure != null) {
      return PopCheckoutFlowResult.failure(createResult.failure!);
    }

    final String invoiceId = createResult.invoiceId.trim();
    if (invoiceId.isEmpty) {
      return const PopCheckoutFlowResult.validationError(
        'Purchase Invoice was saved, but the created document ID could not be determined.',
      );
    }

    if (!submitAfterCreate) {
      await _cartController.clear();
      await _checkoutDraftController.clear();
      return PopCheckoutFlowResult.success(invoiceId);
    }

    await _checkoutDraftController.markCreatedNotSubmitted(invoiceId);
    final Failure? submitFailure = await _purchaseInvoicesController
        .submitPurchaseInvoice(invoiceId);
    if (submitFailure != null) {
      await _checkoutDraftController.markSubmitFailed(invoiceId);
      return PopCheckoutFlowResult.draftCreatedPendingSubmit(
        invoiceId: invoiceId,
        message:
            'Draft purchase invoice was created, but submit did not finish. Retry submit to continue.',
      );
    }

    await _cartController.clear();
    await _checkoutDraftController.clear();
    return PopCheckoutFlowResult.success(invoiceId);
  }

  String _validate({
    required List<PopCartEntry> cartEntries,
    required PopCheckoutDraft checkoutDraft,
  }) {
    if (cartEntries.isEmpty) {
      return 'Cart is empty. Add items before checkout.';
    }
    if (checkoutDraft.supplier.trim().isEmpty) {
      return 'Supplier is required.';
    }
    if (checkoutDraft.company.trim().isEmpty) {
      return 'Company is required.';
    }
    if (checkoutDraft.warehouse.trim().isEmpty) {
      return 'Warehouse is required.';
    }
    if (checkoutDraft.postingDate.trim().isEmpty) {
      return 'Posting date is required.';
    }
    if (checkoutDraft.dueDate.trim().isEmpty) {
      return 'Due date is required.';
    }
    if (checkoutDraft.currency.trim().isEmpty) {
      return 'Currency is required.';
    }
    if (checkoutDraft.isPaid && checkoutDraft.paymentMode.trim().isEmpty) {
      return 'Mode of Payment is required when Is Paid is on.';
    }
    if (checkoutDraft.isPaid &&
        checkoutDraft.cashBankAccount.trim().isEmpty) {
      return 'Cash/Bank Account is required when Is Paid is on.';
    }
    return '';
  }

  List<PurchaseInvoiceLineInput> _buildLines(
    List<PopCartEntry> cartEntries, {
    required String warehouse,
  }) {
    final String normalizedWarehouse = warehouse.trim();
    return cartEntries
        .map(
          (PopCartEntry entry) {
            final bool supportsBatchTracking =
                entry.item.hasBatchNo ||
                entry.item.createNewBatch ||
                entry.item.hasExpiryDate;
            return PurchaseInvoiceLineInput(
              itemId: entry.item.id.trim(),
              itemCode: entry.item.itemCode.trim(),
              qty: entry.qty,
              uom: entry.uom.trim(),
              conversionFactor: entry.conversionFactor,
              rate: entry.rate,
              warehouse: normalizedWarehouse,
              batchNo: supportsBatchTracking ? entry.batchNo.trim() : '',
              serialNo: entry.serialNo.trim(),
              expiryDate: supportsBatchTracking && entry.expiryDate.trim().isNotEmpty
                  ? entry.expiryDate.trim()
                  : null,
            );
          },
        )
        .toList(growable: false);
  }
}
