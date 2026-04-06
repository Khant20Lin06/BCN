import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/pop_local_ds.dart';
import '../../domain/entities/pop_models.dart';

final popCheckoutDraftProvider =
    StateNotifierProvider<PopCheckoutDraftController, PopCheckoutDraft>((
      Ref ref,
    ) {
      return PopCheckoutDraftController(
        localDataSource: ref.watch(popLocalDataSourceProvider),
        userKey: ref.watch(authControllerProvider).session?.username.trim() ?? '',
      );
    });

class PopCheckoutDraftController extends StateNotifier<PopCheckoutDraft> {
  PopCheckoutDraftController({
    required PopLocalDataSource localDataSource,
    required String userKey,
  }) : _localDataSource = localDataSource,
       _userKey = userKey.trim(),
       super(PopCheckoutDraft.initial()) {
    _hydrateFuture = _hydrate();
  }

  final PopLocalDataSource _localDataSource;
  final String _userKey;
  Future<void>? _hydrateFuture;

  Future<void> _hydrate() async {
    if (_userKey.isEmpty) {
      return;
    }
    final PopCheckoutDraft persisted = await _localDataSource.loadOpenCartDraft(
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
    required String supplier,
    required String company,
    required String warehouse,
    required String postingDate,
    required String dueDate,
    required String currency,
    required bool isPaid,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) async {
    await _ensureHydrated();
    state = state.copyWith(
      supplier: supplier.trim(),
      company: company.trim(),
      warehouse: warehouse.trim(),
      postingDate: postingDate.trim(),
      dueDate: dueDate.trim(),
      currency: currency.trim(),
      isPaid: isPaid,
      paymentMode: paymentMode.trim(),
      cashBankAccount: cashBankAccount.trim(),
      paidAmount: paidAmount,
      status: PopCheckoutStatus.open,
      serverInvoiceId: '',
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveCheckoutInfo(userKey: _userKey, draft: state);
  }

  Future<void> saveUserInfo({
    required String supplier,
    required String company,
    required String warehouse,
    required String postingDate,
    required String dueDate,
    required String currency,
  }) async {
    await _ensureHydrated();
    state = state.copyWith(
      supplier: supplier.trim(),
      company: company.trim(),
      warehouse: warehouse.trim(),
      postingDate: postingDate.trim(),
      dueDate: dueDate.trim(),
      currency: currency.trim(),
      status: PopCheckoutStatus.open,
      serverInvoiceId: '',
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveCheckoutInfo(userKey: _userKey, draft: state);
  }

  Future<void> savePaymentDraft({
    required bool isPaid,
    required String paymentMode,
    required String cashBankAccount,
    required double paidAmount,
  }) async {
    await _ensureHydrated();
    state = state.copyWith(
      isPaid: isPaid,
      paymentMode: paymentMode.trim(),
      cashBankAccount: cashBankAccount.trim(),
      paidAmount: paidAmount,
      status: PopCheckoutStatus.open,
      serverInvoiceId: '',
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveCheckoutInfo(userKey: _userKey, draft: state);
  }

  Future<void> clear() async {
    await _ensureHydrated();
    state = PopCheckoutDraft.initial();
  }

  Future<void> markCreatedNotSubmitted(String invoiceId) async {
    await _ensureHydrated();
    state = state.copyWith(
      status: PopCheckoutStatus.createdNotSubmitted,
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
      status: PopCheckoutStatus.submitFailed,
      serverInvoiceId: invoiceId.trim(),
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveSubmissionState(userKey: _userKey, draft: state);
  }

  Future<void> markOpen() async {
    await _ensureHydrated();
    state = state.copyWith(
      status: PopCheckoutStatus.open,
      serverInvoiceId: '',
    );
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.saveSubmissionState(userKey: _userKey, draft: state);
  }
}
