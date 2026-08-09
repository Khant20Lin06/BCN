import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_batch_option.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../../domain/entities/pos_cart_models.dart';
import 'pos_cart_controller.dart';
import 'pos_checkout_draft_controller.dart';

final posCheckoutFlowControllerProvider = Provider<PosCheckoutFlowController>((
  Ref ref,
) {
  return PosCheckoutFlowController(
    salesInvoicesController: ref.watch(
      salesInvoicesControllerProvider.notifier,
    ),
    posProfilesController: ref.watch(posProfilesControllerProvider.notifier),
    posCartController: ref.watch(posCartControllerProvider.notifier),
    checkoutDraftController: ref.watch(posCheckoutDraftProvider.notifier),
    username: ref.watch(authControllerProvider).session?.username.trim() ?? '',
    logger: ref.read(appLoggerProvider),
  );
});

enum PosCheckoutFlowResultType {
  success,
  validationError,
  failure,
  draftCreatedPendingSubmit,
}

class PosCheckoutFlowResult {
  const PosCheckoutFlowResult._({
    required this.type,
    this.invoiceId = '',
    this.message,
    this.failure,
  });

  const PosCheckoutFlowResult.success(String invoiceId)
    : this._(type: PosCheckoutFlowResultType.success, invoiceId: invoiceId);

  const PosCheckoutFlowResult.validationError(String message)
    : this._(type: PosCheckoutFlowResultType.validationError, message: message);

  const PosCheckoutFlowResult.failure(Failure failure)
    : this._(type: PosCheckoutFlowResultType.failure, failure: failure);

  const PosCheckoutFlowResult.draftCreatedPendingSubmit({
    required String invoiceId,
    required String message,
  }) : this._(
         type: PosCheckoutFlowResultType.draftCreatedPendingSubmit,
         invoiceId: invoiceId,
         message: message,
       );

  final PosCheckoutFlowResultType type;
  final String invoiceId;
  final String? message;
  final Failure? failure;

  bool get isSuccess => type == PosCheckoutFlowResultType.success;
}

class PosCheckoutFlowController {
  PosCheckoutFlowController({
    required SalesInvoicesController salesInvoicesController,
    required PosProfilesController posProfilesController,
    required PosCartController posCartController,
    required PosCheckoutDraftController checkoutDraftController,
    required String username,
    Talker? logger,
  }) : _salesInvoicesController = salesInvoicesController,
       _posProfilesController = posProfilesController,
       _posCartController = posCartController,
       _checkoutDraftController = checkoutDraftController,
       _username = username.trim(),
       _logger = logger;

  final SalesInvoicesController _salesInvoicesController;
  final PosProfilesController _posProfilesController;
  final PosCartController _posCartController;
  final PosCheckoutDraftController _checkoutDraftController;
  final String _username;
  final Talker? _logger;

  Future<PosCartStockPreview> previewCartStockWarnings({
    required List<PosCartEntry> cartEntries,
    required PosCheckoutDraft checkoutDraft,
  }) async {
    if (cartEntries.isEmpty) {
      return const PosCartStockPreview(
        entries: <PosCartEntry>[],
        hasIssues: false,
      );
    }

    final PosProfileEntity? posProfile = _username.isEmpty
        ? null
        : await _posProfilesController.getDefaultPosProfileForUser(_username);
    final String warehouse = checkoutDraft.warehouse.trim().isNotEmpty
        ? checkoutDraft.warehouse.trim()
        : posProfile?.warehouse.trim() ?? '';

    if (warehouse.isEmpty) {
      final List<PosCartEntry> cleared = cartEntries
          .map((PosCartEntry entry) => entry.clearStockWarning())
          .toList(growable: false);
      return PosCartStockPreview(
        entries: cleared,
        hasIssues: false,
        hasStateChanges: cleared.asMap().entries.any(
          (MapEntry<int, PosCartEntry> pair) =>
              pair.value.stockWarning != cartEntries[pair.key].stockWarning,
        ),
      );
    }

    final List<SalesInvoiceLineInput> lines = _buildInvoiceLines(
      cartEntries,
      warehouse: warehouse,
    );
    final List<SalesInvoiceStockIssue> issues = await _salesInvoicesController
        .inspectStockAvailability(warehouse: warehouse, lines: lines);
    final Map<String, SalesInvoiceStockIssue> issuesByItem =
        <String, SalesInvoiceStockIssue>{
          for (final SalesInvoiceStockIssue issue in issues)
            issue.itemCode.trim().toLowerCase(): issue,
        };

    bool hasStateChanges = false;
    final List<PosCartEntry> nextEntries = cartEntries
        .map((PosCartEntry entry) {
          final String itemCode = _itemCodeForEntry(entry).toLowerCase();
          final SalesInvoiceStockIssue? issue = issuesByItem[itemCode];
          final String? nextWarning = issue == null
              ? null
              : 'Low stock. Required ${NumberDisplay.decimal(issue.requiredQty)}, available ${NumberDisplay.decimal(issue.availableQty)}.';
          final PosCartEntry updated = entry.copyWith(
            stockWarning: nextWarning,
          );
          if (updated.stockWarning != entry.stockWarning) {
            hasStateChanges = true;
          }
          return updated;
        })
        .toList(growable: false);

    final String? message = issues.isEmpty
        ? null
        : issues.length == 1
        ? 'Low stock: ${issues.first.label}. Review the highlighted line before checkout.'
        : 'Low stock: ${_summarizeStockIssueLabels(issues)}. Review the highlighted lines before checkout.';

    return PosCartStockPreview(
      entries: nextEntries,
      hasIssues: issues.isNotEmpty,
      hasStateChanges: hasStateChanges,
      message: message,
      warehouse: warehouse,
    );
  }

  Future<PosCheckoutFlowResult> retryPendingSubmit(
    PosCheckoutDraft checkoutDraft,
  ) async {
    final String invoiceId = checkoutDraft.serverInvoiceId.trim();
    appTraceInfo(
      _logger,
      AppTraceDomain.pos,
      stage: 'retry_submit_started',
      details: <String, dynamic>{'invoiceId': invoiceId},
    );
    if (invoiceId.isEmpty) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'retry_submit_missing_invoice',
      );
      return const PosCheckoutFlowResult.validationError(
        'No draft invoice found to retry.',
      );
    }

    final Failure? submitFailure = await _salesInvoicesController
        .submitSalesInvoice(invoiceId);
    if (submitFailure != null) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'retry_submit_failed',
        details: <String, dynamic>{
          'invoiceId': invoiceId,
          'message': submitFailure.message,
        },
      );
      await _checkoutDraftController.markSubmitFailed(invoiceId);
      return PosCheckoutFlowResult.failure(submitFailure);
    }

    await _posCartController.clear();
    await _checkoutDraftController.clear();
    appTraceInfo(
      _logger,
      AppTraceDomain.pos,
      stage: 'retry_submit_completed',
      details: <String, dynamic>{'invoiceId': invoiceId},
    );
    return PosCheckoutFlowResult.success(invoiceId);
  }

  Future<PosCheckoutFlowResult> confirmPayment({
    required List<PosCartEntry> cartEntries,
    required PosCheckoutDraft checkoutDraft,
    required String paymentMode,
  }) async {
    appTraceInfo(
      _logger,
      AppTraceDomain.pos,
      stage: 'confirm_started',
      details: <String, dynamic>{
        'entryCount': cartEntries.length,
        'hasPendingSubmit': checkoutDraft.hasPendingSubmit,
        'isReturn': checkoutDraft.isReturnMode,
      },
    );

    // Step 1: Validate cart and payment inputs.
    final PosCheckoutFlowResult? inputError = _validateCheckoutInputs(
      cartEntries: cartEntries,
      checkoutDraft: checkoutDraft,
      paymentMode: paymentMode,
    );
    if (inputError != null) return inputError;

    if (checkoutDraft.hasPendingSubmit) {
      appTraceInfo(
        _logger,
        AppTraceDomain.pos,
        stage: 'confirm_redirect_retry_submit',
      );
      return retryPendingSubmit(checkoutDraft);
    }

    // Step 2: Resolve POS Profile defaults.
    final _ResolvedCheckoutContext ctx = await _resolveCheckoutContext(
      checkoutDraft: checkoutDraft,
    );
    final PosCheckoutFlowResult? profileError = _validateResolvedContext(ctx);
    if (profileError != null) return profileError;

    // Step 3: Revalidate cart entries (prices, batches) unless in return mode.
    final List<PosCartEntry> effectiveEntries;
    if (checkoutDraft.isReturnMode) {
      effectiveEntries = cartEntries
          .map((PosCartEntry e) => e.clearRevalidationWarning())
          .toList(growable: false);
    } else {
      final _RevalResult revalResult = await _revalidateAndUpdateCart(
        cartEntries: cartEntries,
        ctx: ctx,
        postingDate: checkoutDraft.date.trim(),
      );
      if (revalResult.error != null) return revalResult.error!;
      effectiveEntries = revalResult.entries;
    }

    // Step 4: Validate stock availability.
    final List<SalesInvoiceLineInput> lines = _buildInvoiceLines(
      effectiveEntries,
      warehouse: ctx.warehouse,
      qtyMultiplier: checkoutDraft.isReturnMode ? -1 : 1,
    );
    if (!checkoutDraft.isReturnMode) {
      final PosCheckoutFlowResult? stockError = await _validateStock(
        warehouse: ctx.warehouse,
        lines: lines,
      );
      if (stockError != null) return stockError;
    }

    // Step 5: Create and submit the invoice.
    return _createAndSubmitInvoice(
      checkoutDraft: checkoutDraft,
      ctx: ctx,
      lines: lines,
      effectiveEntries: effectiveEntries,
      normalizedPaymentMode: paymentMode.trim(),
    );
  }

  // ── Step 1 helper: input validation ─────────────────────

  PosCheckoutFlowResult? _validateCheckoutInputs({
    required List<PosCartEntry> cartEntries,
    required PosCheckoutDraft checkoutDraft,
    required String paymentMode,
  }) {
    if (cartEntries.isEmpty) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'confirm_validation_failed',
        details: const <String, dynamic>{'reason': 'cart_empty'},
      );
      return const PosCheckoutFlowResult.validationError(
        'Cart is empty. Add items before confirming payment.',
      );
    }
    if (!checkoutDraft.isReturnMode) {
      final bool hasZeroPrice = cartEntries.any(
        (PosCartEntry entry) => entry.price <= 0,
      );
      if (hasZeroPrice) {
        appTraceWarning(
          _logger,
          AppTraceDomain.pos,
          stage: 'confirm_validation_failed',
          details: const <String, dynamic>{'reason': 'zero_price_item'},
        );
        return const PosCheckoutFlowResult.validationError(
          'One or more items have a price of 0. Set a selling price in the Price List before checking out.',
        );
      }
    }
    if (paymentMode.trim().isEmpty) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'confirm_validation_failed',
        details: const <String, dynamic>{'reason': 'payment_mode_missing'},
      );
      return const PosCheckoutFlowResult.validationError(
        'Select a pay method before confirming payment.',
      );
    }
    final String returnAgainstInvoiceId = checkoutDraft.returnAgainstInvoiceId
        .trim();
    if (checkoutDraft.isReturnMode && returnAgainstInvoiceId.isEmpty) {
      return const PosCheckoutFlowResult.validationError(
        'Return source invoice is missing. Start the return again from Sales Invoice.',
      );
    }
    return null;
  }

  // ── Step 2 helper: profile/context resolution ───────────

  Future<_ResolvedCheckoutContext> _resolveCheckoutContext({
    required PosCheckoutDraft checkoutDraft,
  }) async {
    final PosProfileEntity? posProfile = _username.isEmpty
        ? null
        : await _posProfilesController.getDefaultPosProfileForUser(_username);

    final String customer = checkoutDraft.customer.trim().isNotEmpty
        ? checkoutDraft.customer.trim()
        : posProfile?.customer.trim() ?? '';
    final String warehouse = checkoutDraft.warehouse.trim().isNotEmpty
        ? checkoutDraft.warehouse.trim()
        : posProfile?.warehouse.trim() ?? '';
    final String currency = posProfile?.currency.trim() ?? '';
    final String priceList = checkoutDraft.priceList.trim().isNotEmpty
        ? checkoutDraft.priceList.trim()
        : posProfile?.priceList.trim() ?? '';
    final String company = posProfile?.company.trim() ?? '';
    final String posProfileId = posProfile?.id.trim() ?? '';
    final Map<String, String> paymentAccountMap =
        posProfile?.paymentAccountMap ?? const <String, String>{};

    appTraceInfo(
      _logger,
      AppTraceDomain.pos,
      stage: 'profile_resolved',
      details: <String, dynamic>{
        'hasProfile': posProfile != null,
        'hasCustomer': customer.isNotEmpty,
        'hasWarehouse': warehouse.isNotEmpty,
        'hasCurrency': currency.isNotEmpty,
        'hasPriceList': priceList.isNotEmpty,
        'hasCompany': company.isNotEmpty,
        'hasPosProfileId': posProfileId.isNotEmpty,
      },
    );

    return _ResolvedCheckoutContext(
      customer: customer,
      warehouse: warehouse,
      currency: currency,
      priceList: priceList,
      company: company,
      posProfileId: posProfileId,
      paymentAccountMap: paymentAccountMap,
    );
  }

  PosCheckoutFlowResult? _validateResolvedContext(
    _ResolvedCheckoutContext ctx,
  ) {
    if (ctx.customer.isEmpty) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'confirm_validation_failed',
        details: const <String, dynamic>{'reason': 'customer_missing'},
      );
      return const PosCheckoutFlowResult.validationError(
        'Customer is required for POS checkout.',
      );
    }
    if (ctx.warehouse.isEmpty) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'confirm_validation_failed',
        details: const <String, dynamic>{'reason': 'warehouse_missing'},
      );
      return const PosCheckoutFlowResult.validationError(
        'Warehouse is required. Choose one or configure a default POS Profile warehouse.',
      );
    }
    if (ctx.currency.isEmpty || ctx.priceList.isEmpty) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'confirm_validation_failed',
        details: <String, dynamic>{
          'reason': 'profile_incomplete',
          'hasCurrency': ctx.currency.isNotEmpty,
          'hasPriceList': ctx.priceList.isNotEmpty,
        },
      );
      return const PosCheckoutFlowResult.validationError(
        'POS Profile is missing currency or selling price list. Please configure the default POS Profile for this user.',
      );
    }
    return null;
  }

  // ── Step 3 helper: cart revalidation ────────────────────

  Future<_RevalResult> _revalidateAndUpdateCart({
    required List<PosCartEntry> cartEntries,
    required _ResolvedCheckoutContext ctx,
    required String postingDate,
  }) async {
    final _PosCartRevalidationOutcome revalidation =
        await _revalidateCartEntries(
          cartEntries: cartEntries,
          warehouse: ctx.warehouse,
          postingDate: postingDate,
          priceList: ctx.priceList,
        );
    if (revalidation.hasStateChanges) {
      await _posCartController.replaceEntries(
        revalidation.entries,
        markOpen: false,
      );
    }
    if (revalidation.hasBlockingChanges) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'cart_revalidation_failed',
        details: <String, dynamic>{
          'priceChanged': revalidation.hasPriceChanges,
          'batchInvalid': revalidation.hasBatchIssues,
          'message': revalidation.message,
        },
      );
      return _RevalResult.blocked(
        PosCheckoutFlowResult.validationError(revalidation.message),
      );
    }
    return _RevalResult.ok(revalidation.entries);
  }

  // ── Step 4 helper: stock validation ─────────────────────

  Future<PosCheckoutFlowResult?> _validateStock({
    required String warehouse,
    required List<SalesInvoiceLineInput> lines,
  }) async {
    final SalesInvoiceStockValidationResult stockValidation =
        await _salesInvoicesController.validateStockAvailability(
          warehouse: warehouse,
          lines: lines,
        );
    if (!stockValidation.isValid) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'stock_validation_failed',
        details: <String, dynamic>{
          'message': stockValidation.message ?? 'Insufficient stock.',
        },
      );
      return PosCheckoutFlowResult.validationError(
        stockValidation.message ?? 'Insufficient stock.',
      );
    }
    return null;
  }

  // ── Step 5 helper: create + submit invoice ───────────────

  Future<PosCheckoutFlowResult> _createAndSubmitInvoice({
    required PosCheckoutDraft checkoutDraft,
    required _ResolvedCheckoutContext ctx,
    required List<SalesInvoiceLineInput> lines,
    required List<PosCartEntry> effectiveEntries,
    required String normalizedPaymentMode,
  }) async {
    final double subtotal = effectiveEntries.fold<double>(
      0,
      (double sum, PosCartEntry entry) => sum + entry.total,
    );
    final double paymentAmount = checkoutDraft.isReturnMode
        ? -subtotal
        : subtotal;

    final String? paymentAccount =
        ctx.paymentAccountMap[normalizedPaymentMode.trim().toLowerCase()];

    final SalesInvoiceCreateResult createResult = await _salesInvoicesController
        .createSalesInvoiceWithResult(
          isReturn: checkoutDraft.isReturnMode,
          returnAgainst: checkoutDraft.returnAgainstInvoiceId.trim(),
          customer: ctx.customer,
          postingDate: checkoutDraft.date.trim(),
          currency: ctx.currency,
          priceList: ctx.priceList,
          campaign: checkoutDraft.campaign.trim(),
          sourceWarehouse: ctx.warehouse,
          company: ctx.company.isNotEmpty ? ctx.company : null,
          posProfile: ctx.posProfileId.isNotEmpty ? ctx.posProfileId : null,
          updateStock: true,
          isPos: true,
          paymentMode: normalizedPaymentMode,
          paymentAmount: paymentAmount,
          paymentAccount: paymentAccount,
          customerEmail: checkoutDraft.email.trim(),
          customerPhoneNumber: checkoutDraft.phoneNumber.trim(),
          lines: lines,
        );
    if (createResult.failure != null) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'create_failed',
        details: <String, dynamic>{'message': createResult.failure!.message},
      );
      return PosCheckoutFlowResult.failure(createResult.failure!);
    }

    appTraceInfo(
      _logger,
      AppTraceDomain.pos,
      stage: 'draft_created',
      details: <String, dynamic>{'invoiceId': createResult.invoiceId},
    );
    await _checkoutDraftController.markCreatedNotSubmitted(
      createResult.invoiceId,
    );

    final Failure? submitFailure = await _salesInvoicesController
        .submitSalesInvoice(createResult.invoiceId);
    if (submitFailure != null) {
      appTraceWarning(
        _logger,
        AppTraceDomain.pos,
        stage: 'submit_failed',
        details: <String, dynamic>{
          'invoiceId': createResult.invoiceId,
          'message': submitFailure.message,
        },
      );
      await _checkoutDraftController.markSubmitFailed(createResult.invoiceId);
      return PosCheckoutFlowResult.draftCreatedPendingSubmit(
        invoiceId: createResult.invoiceId,
        message:
            'Sales invoice ${createResult.invoiceId} was created as draft, but submit failed. ${submitFailure.message}',
      );
    }

    await _posCartController.clear();
    await _checkoutDraftController.clear();
    appTraceInfo(
      _logger,
      AppTraceDomain.pos,
      stage: 'checkout_completed',
      details: <String, dynamic>{'invoiceId': createResult.invoiceId},
    );
    return PosCheckoutFlowResult.success(createResult.invoiceId);
  }

  Future<_PosCartRevalidationOutcome> _revalidateCartEntries({
    required List<PosCartEntry> cartEntries,
    required String warehouse,
    required String postingDate,
    required String priceList,
  }) async {
    final Map<String, Map<String, double>> rateMap =
        await _salesInvoicesController.fetchItemRateMap(
          priceList: priceList,
          itemCodes: cartEntries
              .map(_itemCodeForEntry)
              .where((String value) => value.isNotEmpty),
          postingDate: postingDate.trim().isNotEmpty
              ? postingDate.trim()
              : null,
        );
    final Map<String, List<ItemBatchOption>> batchOptionsCache =
        <String, List<ItemBatchOption>>{};

    bool hasStateChanges = false;
    bool hasBlockingChanges = false;
    bool hasPriceChanges = false;
    bool hasBatchIssues = false;
    final List<PosCartEntry> nextEntries = <PosCartEntry>[];

    for (final PosCartEntry entry in cartEntries) {
      PosCartEntry nextEntry = entry.clearRevalidationWarning();
      final List<String> warnings = <String>[];
      final String itemCode = _itemCodeForEntry(entry);

      final Map<String, double> ratesByUom =
          rateMap[itemCode] ?? const <String, double>{};
      final double? latestRate = _resolveCartEntryRate(ratesByUom, entry);
      // Skip price revalidation for entries that have a pricing rule discount —
      // The cashier-reviewed discounted rate is sent explicitly on the
      // invoice, so comparing it to the undiscounted list rate is invalid.
      if (!entry.hasDiscount &&
          latestRate != null &&
          (latestRate - entry.price).abs() >= 0.0001) {
        nextEntry = nextEntry.copyWith(price: latestRate);
        warnings.add(
          'Price updated to ${_formatMoney(entry.item.currency, latestRate)}.',
        );
        hasPriceChanges = true;
        hasBlockingChanges = true;
      }

      if (entry.item.hasBatchNo) {
        final String batchNo = entry.batchNo.trim();
        if (batchNo.isEmpty) {
          warnings.add('Batch is required before checkout.');
          hasBatchIssues = true;
          hasBlockingChanges = true;
        } else {
          final String cacheKey =
              '$itemCode|${entry.qty}|${warehouse.trim().toLowerCase()}|${postingDate.trim()}';
          final List<ItemBatchOption> options =
              batchOptionsCache[cacheKey] ??
              await _salesInvoicesController.fetchValidBatchOptions(
                itemCode: itemCode,
                warehouse: warehouse,
                postingDate: postingDate,
                qty: entry.qty,
              );
          batchOptionsCache[cacheKey] = options;
          ItemBatchOption? matchedBatch;
          for (final ItemBatchOption option in options) {
            if (option.batchNo.trim().toLowerCase() == batchNo.toLowerCase()) {
              matchedBatch = option;
              break;
            }
          }
          if (matchedBatch == null) {
            warnings.add(
              'Selected batch is no longer available. Remove and re-add this item.',
            );
            hasBatchIssues = true;
            hasBlockingChanges = true;
          } else {
            final String latestExpiry = _normalizeExpiryDate(
              matchedBatch.expiryDate,
            );
            if (latestExpiry.isNotEmpty &&
                latestExpiry != nextEntry.expiryDate.trim()) {
              nextEntry = nextEntry.copyWith(expiryDate: latestExpiry);
            }
          }
        }
      }

      final String? warningText = warnings.isEmpty ? null : warnings.join(' ');
      nextEntry = nextEntry.copyWith(
        revalidationWarning: warningText,
        stockWarning: null,
      );
      if (!_sameCartEntryState(entry, nextEntry)) {
        hasStateChanges = true;
      }
      nextEntries.add(nextEntry);
    }

    return _PosCartRevalidationOutcome(
      entries: List<PosCartEntry>.unmodifiable(nextEntries),
      hasStateChanges: hasStateChanges,
      hasBlockingChanges: hasBlockingChanges,
      hasPriceChanges: hasPriceChanges,
      hasBatchIssues: hasBatchIssues,
    );
  }

  List<SalesInvoiceLineInput> _buildInvoiceLines(
    List<PosCartEntry> cartEntries, {
    required String warehouse,
    double qtyMultiplier = 1,
  }) {
    return cartEntries
        .map((PosCartEntry entry) {
          final String itemCode = (entry.item.itemCode ?? '').trim().isNotEmpty
              ? entry.item.itemCode!.trim()
              : entry.item.id.trim();
          return SalesInvoiceLineInput(
            itemCode: itemCode,
            qty: entry.qty * qtyMultiplier,
            uom: entry.uom.trim(),
            conversionFactor: entry.conversionFactor <= 0
                ? 1
                : entry.conversionFactor,
            // Always send the amount the cashier reviewed. Campaign is not a
            // standard Sales Invoice field on every ERPNext version/site, so
            // relying on the server to reconstruct a client-matched discount can
            // silently restore the list price.
            rate: entry.price,
            warehouse: warehouse,
            batchNo: entry.batchNo.trim(),
            serialNo: entry.serialNo.trim(),
            expiryDate: entry.expiryDate.trim().isEmpty
                ? null
                : entry.expiryDate.trim(),
          );
        })
        .toList(growable: false);
  }

  String _itemCodeForEntry(PosCartEntry entry) {
    final String explicitCode = (entry.item.itemCode ?? '').trim();
    return explicitCode.isNotEmpty ? explicitCode : entry.item.id.trim();
  }

  /// Resolves the server price-list rate for a cart entry, mirroring the
  /// logic in [PosAddToCartSheet._resolveRateForUom].
  ///
  /// Priority:
  ///   1. Exact UOM match (e.g. server has a "Pcs" price)
  ///   2. Default/empty-UOM rate scaled by the entry's conversion factor
  ///   3. Any other UOM rate converted via conversion factor
  ///   4. null — no matching rate found; revalidation skips the price check
  double? _resolveCartEntryRate(
    Map<String, double> ratesByUom,
    PosCartEntry entry,
  ) {
    if (ratesByUom.isEmpty) return null;

    final String normalizedUom = entry.uom.trim().toLowerCase();
    final double conversionFactor = entry.conversionFactor > 0
        ? entry.conversionFactor
        : 1;

    // 1. Exact UOM match.
    final double? explicitRate = ratesByUom[normalizedUom];
    if (normalizedUom.isNotEmpty && explicitRate != null) {
      return explicitRate;
    }

    // 2. Default (empty-UOM) rate scaled by conversion factor.
    final double? defaultRate = ratesByUom[''];
    if (defaultRate != null) {
      return defaultRate * conversionFactor;
    }

    // 3. No exact UOM match and no default rate — cannot safely convert
    //    without UOM conversion rows (not available at revalidation time).
    //    Return null so the price check is skipped rather than applying
    //    a rate from a different UOM that would produce a wrong value.
    return null;
  }

  String _formatMoney(String? currency, double value) {
    final String amount = NumberDisplay.amount(value);
    final String code = (currency ?? '').trim();
    return code.isEmpty ? amount : '$code $amount';
  }

  String _normalizeExpiryDate(DateTime? value) {
    if (value == null) {
      return '';
    }
    final String year = value.year.toString().padLeft(4, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String _summarizeStockIssueLabels(List<SalesInvoiceStockIssue> issues) {
    final List<String> labels = issues
        .map((SalesInvoiceStockIssue issue) => issue.label.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (labels.isEmpty) {
      return '${issues.length} items';
    }
    if (labels.length == 1) {
      return labels.first;
    }
    if (labels.length == 2) {
      return '${labels[0]} and ${labels[1]}';
    }

    const int maxVisible = 3;
    final List<String> visible = labels
        .take(maxVisible)
        .toList(growable: false);
    final int remaining = labels.length - visible.length;
    if (remaining <= 0) {
      return '${visible[0]}, ${visible[1]}, and ${visible[2]}';
    }
    return '${visible.join(', ')}, and $remaining more';
  }

  bool _sameCartEntryState(PosCartEntry left, PosCartEntry right) {
    return left.id == right.id &&
        left.qty == right.qty &&
        left.price == right.price &&
        left.batchNo == right.batchNo &&
        left.expiryDate == right.expiryDate &&
        left.revalidationWarning == right.revalidationWarning &&
        left.stockWarning == right.stockWarning;
  }
}

class PosCartStockPreview {
  const PosCartStockPreview({
    required this.entries,
    required this.hasIssues,
    this.hasStateChanges = false,
    this.message,
    this.warehouse = '',
  });

  final List<PosCartEntry> entries;
  final bool hasIssues;
  final bool hasStateChanges;
  final String? message;
  final String warehouse;
}

class _PosCartRevalidationOutcome {
  const _PosCartRevalidationOutcome({
    required this.entries,
    required this.hasStateChanges,
    required this.hasBlockingChanges,
    required this.hasPriceChanges,
    required this.hasBatchIssues,
  });

  final List<PosCartEntry> entries;
  final bool hasStateChanges;
  final bool hasBlockingChanges;
  final bool hasPriceChanges;
  final bool hasBatchIssues;

  String get message {
    if (hasPriceChanges && hasBatchIssues) {
      return 'Cart was updated with the latest prices and batch availability. Review highlighted lines and confirm payment again.';
    }
    if (hasPriceChanges) {
      return 'Cart prices were updated. Review highlighted lines and confirm payment again.';
    }
    if (hasBatchIssues) {
      return 'Some cart batches are no longer valid. Review highlighted lines before checkout.';
    }
    return 'Cart items need review before checkout.';
  }
}

/// Resolved POS profile defaults merged with the checkout draft values.
/// Used internally by [PosCheckoutFlowController._resolveCheckoutContext].
class _ResolvedCheckoutContext {
  const _ResolvedCheckoutContext({
    required this.customer,
    required this.warehouse,
    required this.currency,
    required this.priceList,
    required this.company,
    required this.posProfileId,
    required this.paymentAccountMap,
  });

  final String customer;
  final String warehouse;
  final String currency;
  final String priceList;
  final String company;
  final String posProfileId;
  final Map<String, String> paymentAccountMap;
}

/// Return value of [PosCheckoutFlowController._revalidateAndUpdateCart].
/// Carries either a blocking [error] result or the [entries] to proceed with.
class _RevalResult {
  const _RevalResult._({this.error, this.entries = const <PosCartEntry>[]});

  factory _RevalResult.ok(List<PosCartEntry> entries) =>
      _RevalResult._(entries: entries);

  factory _RevalResult.blocked(PosCheckoutFlowResult error) =>
      _RevalResult._(error: error);

  final PosCheckoutFlowResult? error;
  final List<PosCartEntry> entries;
}
