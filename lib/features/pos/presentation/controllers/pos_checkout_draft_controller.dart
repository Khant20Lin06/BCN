import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/pos_local_ds.dart';
import '../../domain/entities/pos_cart_models.dart';

final posCheckoutDraftProvider =
    StateNotifierProvider<PosCheckoutDraftController, PosCheckoutDraft>((
      Ref ref,
    ) {
      return PosCheckoutDraftController(
        localDataSource: ref.watch(posLocalDataSourceProvider),
        userKey:
            ref.watch(authControllerProvider).session?.username.trim() ?? '',
      );
    });

class PosCheckoutDraftController extends StateNotifier<PosCheckoutDraft> {
  PosCheckoutDraftController({
    required PosLocalDataSource localDataSource,
    required String userKey,
  }) : _localDataSource = localDataSource,
       _userKey = userKey.trim(),
       super(PosCheckoutDraft.initial()) {
    _hydrateFuture = _hydrate();
  }

  final PosLocalDataSource _localDataSource;
  final String _userKey;
  Future<void>? _hydrateFuture;

  Future<void> _hydrate() async {
    if (_userKey.isEmpty) {
      return;
    }
    final PosCheckoutDraft persisted = await _localDataSource.loadOpenCartDraft(
      userKey: _userKey,
    );
    if (mounted) {
      state = persisted;
    }
  }

  Future<void> _ensureHydrated() async {
    final Future<void>? hydrateFuture = _hydrateFuture;
    if (hydrateFuture != null) {
      await hydrateFuture;
      _hydrateFuture = null;
    }
  }

  @visibleForTesting
  Future<void> get hydrated => _ensureHydrated();

  Future<void> ensureReady() => _ensureHydrated();

  Future<void> saveInfo({
    required String customer,
    required String warehouse,
    required String priceList,
    String campaign = '',
    required String email,
    required String phoneNumber,
    required String date,
  }) async {
    await _ensureHydrated();
    state = _preserveOpenMode(
      state.copyWith(
        customer: customer.trim(),
        warehouse: warehouse.trim(),
        priceList: priceList.trim(),
        campaign: campaign.trim(),
        email: email.trim(),
        phoneNumber: phoneNumber.trim(),
        date: date.trim(),
      ),
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveCheckoutInfo(userKey: _userKey, draft: state);
  }

  Future<void> savePaymentDraft({
    required String paymentMode,
    double taxAmount = 0,
  }) async {
    await _ensureHydrated();
    state = _preserveOpenMode(
      state.copyWith(paymentMode: paymentMode.trim(), taxAmount: taxAmount),
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.savePaymentDraft(userKey: _userKey, draft: state);
  }

  Future<void> clear() async {
    await _ensureHydrated();
    state = PosCheckoutDraft.initial();
  }

  Future<void> beginReturnMode({
    required String returnAgainstInvoiceId,
    required String customer,
    required String warehouse,
    required String priceList,
    String campaign = '',
    required String date,
    String paymentMode = '',
    String email = '',
    String phoneNumber = '',
  }) async {
    await _ensureHydrated();
    state = PosCheckoutDraft(
      customer: customer.trim(),
      warehouse: warehouse.trim(),
      priceList: priceList.trim(),
      campaign: campaign.trim(),
      email: email.trim(),
      phoneNumber: phoneNumber.trim(),
      date: date.trim().isEmpty ? PosCheckoutDraft.initial().date : date.trim(),
      paymentMode: paymentMode.trim(),
      taxAmount: 0,
      status: PosCheckoutStatus.returnOpen,
      returnAgainstInvoiceId: returnAgainstInvoiceId.trim(),
      serverInvoiceId: '',
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveCheckoutInfo(userKey: _userKey, draft: state);
    await _localDataSource.savePaymentDraft(userKey: _userKey, draft: state);
    await _localDataSource.saveSubmissionState(userKey: _userKey, draft: state);
  }

  Future<void> markCreatedNotSubmitted(String invoiceId) async {
    await _ensureHydrated();
    state = state.copyWith(
      status: PosCheckoutStatus.createdNotSubmitted,
      returnAgainstInvoiceId: '',
      serverInvoiceId: invoiceId.trim(),
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveSubmissionState(userKey: _userKey, draft: state);
  }

  Future<void> markSubmitFailed(String invoiceId) async {
    await _ensureHydrated();
    state = state.copyWith(
      status: PosCheckoutStatus.submitFailed,
      returnAgainstInvoiceId: '',
      serverInvoiceId: invoiceId.trim(),
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveSubmissionState(userKey: _userKey, draft: state);
  }

  Future<void> markOpen() async {
    await _ensureHydrated();
    state = _preserveOpenMode(state);
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveSubmissionState(userKey: _userKey, draft: state);
  }

  PosCheckoutDraft _preserveOpenMode(PosCheckoutDraft draft) {
    if (state.isReturnMode) {
      return draft.copyWith(
        status: PosCheckoutStatus.returnOpen,
        returnAgainstInvoiceId: state.returnAgainstInvoiceId,
        serverInvoiceId: '',
      );
    }
    return draft.copyWith(
      status: PosCheckoutStatus.open,
      returnAgainstInvoiceId: '',
      serverInvoiceId: '',
    );
  }
}
