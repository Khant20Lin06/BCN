import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/local_database.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/utils/either.dart';
import '../../data/datasources/auth_local_ds.dart';
import '../../data/datasources/auth_remote_ds.dart';
import '../../data/mappers/session_mapper.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/login_input.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/get_session_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/request_password_reset_usecase.dart';
import '../state/auth_state.dart';

final authRepositoryProvider = Provider<AuthRepository>((Ref ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  final FrappeApiClient apiClient = FrappeApiClient(
    storageService: secureStorage,
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );

  return AuthRepositoryImpl(
    remoteDataSource: AuthRemoteDataSource(
      apiClient,
      secureStorage,
      logger: ref.watch(appLoggerProvider),
    ),
    localDataSource: AuthLocalDataSource(secureStorage),
    mapper: const SessionMapper(),
  );
});

final loginUseCaseProvider = Provider<LoginUseCase>((Ref ref) {
  return LoginUseCase(ref.watch(authRepositoryProvider));
});

final getSessionUseCaseProvider = Provider<GetSessionUseCase>((Ref ref) {
  return GetSessionUseCase(ref.watch(authRepositoryProvider));
});

final logoutUseCaseProvider = Provider<LogoutUseCase>((Ref ref) {
  return LogoutUseCase(ref.watch(authRepositoryProvider));
});

final requestPasswordResetUseCaseProvider =
    Provider<RequestPasswordResetUseCase>((Ref ref) {
      return RequestPasswordResetUseCase(ref.watch(authRepositoryProvider));
    });

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (Ref ref) {
    return AuthController(
      ref: ref,
      loginUseCase: ref.watch(loginUseCaseProvider),
      getSessionUseCase: ref.watch(getSessionUseCaseProvider),
      logoutUseCase: ref.watch(logoutUseCaseProvider),
      requestPasswordResetUseCase: ref.watch(
        requestPasswordResetUseCaseProvider,
      ),
      logger: ref.watch(appLoggerProvider),
    )..initialize();
  },
);

class AuthController extends StateNotifier<AuthState> {
  AuthController({
    required this.ref,
    required LoginUseCase loginUseCase,
    required GetSessionUseCase getSessionUseCase,
    required LogoutUseCase logoutUseCase,
    required RequestPasswordResetUseCase requestPasswordResetUseCase,
    Talker? logger,
  }) : _loginUseCase = loginUseCase,
       _getSessionUseCase = getSessionUseCase,
       _logoutUseCase = logoutUseCase,
       _requestPasswordResetUseCase = requestPasswordResetUseCase,
       _logger = logger,
       super(const AuthState.initial());

  final Ref ref;
  final LoginUseCase _loginUseCase;
  final GetSessionUseCase _getSessionUseCase;
  final LogoutUseCase _logoutUseCase;
  final RequestPasswordResetUseCase _requestPasswordResetUseCase;
  final Talker? _logger;

  Future<void> initialize() async {
    appTraceInfo(_logger, AppTraceDomain.auth, stage: 'initialize_started');
    final result = await _getSessionUseCase.execute();
    state = result.fold(
      (failure) {
        appTraceWarning(
          _logger,
          AppTraceDomain.auth,
          stage: 'initialize_failed',
          details: <String, dynamic>{'message': failure.message},
        );
        return AuthState(status: AuthStatus.error, errorMessage: failure.message);
      },
      (session) {
        appTraceInfo(
          _logger,
          AppTraceDomain.auth,
          stage: session == null
              ? 'initialize_unauthenticated'
              : 'initialize_authenticated',
          details: <String, dynamic>{
            if (session != null) 'username': session.username,
          },
        );
        return session == null
            ? const AuthState(status: AuthStatus.unauthenticated)
            : AuthState(status: AuthStatus.authenticated, session: session);
      },
    );
  }

  Future<void> submitLogin({
    required String email,
    required String password,
  }) async {
    appTraceInfo(
      _logger,
      AppTraceDomain.auth,
      stage: 'login_started',
      details: <String, dynamic>{'email': email.trim()},
    );
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);

    final result = await _loginUseCase.execute(
      LoginInput(email: email, password: password),
    );

    state = result.fold(
      (failure) {
        appTraceWarning(
          _logger,
          AppTraceDomain.auth,
          stage: 'login_failed',
          details: <String, dynamic>{'message': failure.message},
        );
        return AuthState(status: AuthStatus.error, errorMessage: failure.message);
      },
      (session) {
        appTraceInfo(
          _logger,
          AppTraceDomain.auth,
          stage: 'login_succeeded',
          details: <String, dynamic>{'username': session.username},
        );
        return AuthState(status: AuthStatus.authenticated, session: session);
      },
    );
  }

  Future<void> logout() async {
    appTraceInfo(_logger, AppTraceDomain.auth, stage: 'logout_started');
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    await _logoutUseCase.execute();

    final LocalDatabase db = ref.read(localDatabaseProvider);
    await db.clearItems();

    appTraceInfo(_logger, AppTraceDomain.auth, stage: 'logout_completed');
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<Either<Failure, String>> requestPasswordReset(String email) async {
    final String normalized = email.trim();
    if (normalized.isEmpty) {
      appTraceWarning(
        _logger,
        AppTraceDomain.auth,
        stage: 'password_reset_validation_failed',
        details: const <String, dynamic>{'reason': 'email_required'},
      );
      return const Left<Failure, String>(
        ValidationFailure(message: 'Email is required'),
      );
    }

    appTraceInfo(
      _logger,
      AppTraceDomain.auth,
      stage: 'password_reset_started',
      details: <String, dynamic>{'email': normalized},
    );
    final Either<Failure, String> result = await _requestPasswordResetUseCase
        .execute(normalized);
    result.fold(
      (Failure failure) => appTraceWarning(
        _logger,
        AppTraceDomain.auth,
        stage: 'password_reset_failed',
        details: <String, dynamic>{'message': failure.message},
      ),
      (_) => appTraceInfo(
        _logger,
        AppTraceDomain.auth,
        stage: 'password_reset_succeeded',
        details: <String, dynamic>{'email': normalized},
      ),
    );
    return result;
  }

  void setUnauthenticated({String? message}) {
    if (state.status == AuthStatus.unauthenticated) {
      return;
    }
    appTraceInfo(
      _logger,
      AppTraceDomain.auth,
      stage: 'forced_unauthenticated',
      details: <String, dynamic>{
        if ((message ?? '').trim().isNotEmpty) 'message': message!.trim(),
      },
    );
    state = AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: message?.trim().isEmpty ?? true ? null : message!.trim(),
    );
  }
}
