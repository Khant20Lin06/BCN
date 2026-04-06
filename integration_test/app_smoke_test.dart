import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:frappe_mobile_item_app/app/app.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/permissions/permission_flags.dart';
import 'package:frappe_mobile_item_app/core/storage/secure_storage_service.dart';
import 'package:frappe_mobile_item_app/core/utils/either.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/login_input.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/get_session_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/request_password_reset_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/state/auth_state.dart';

class _MemorySecureStorageService extends SecureStorageService {
  _MemorySecureStorageService({String? preferredBaseUrl, SessionEntity? session})
    : _preferredBaseUrl = preferredBaseUrl,
      _session = session,
      super(const FlutterSecureStorage());

  String? _preferredBaseUrl;
  SessionEntity? _session;

  @override
  Future<void> saveSession(SessionEntity session) async {
    _session = session;
    _preferredBaseUrl = session.baseUrl;
  }

  @override
  Future<SessionEntity?> getSession() async => _session;

  @override
  Future<void> clearSession() async {
    _session = null;
  }

  @override
  Future<void> savePreferredBaseUrl(String baseUrl) async {
    _preferredBaseUrl = baseUrl.trim();
  }

  @override
  Future<String?> getPreferredBaseUrl() async => _preferredBaseUrl;

  @override
  Future<void> clearPreferredBaseUrl() async {
    _preferredBaseUrl = null;
  }
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({required this.storageService});

  final _MemorySecureStorageService storageService;

  @override
  Future<Either<Failure, SessionEntity?>> getSession() async {
    return Right<Failure, SessionEntity?>(await storageService.getSession());
  }

  @override
  Future<Either<Failure, SessionEntity>> login(LoginInput input) async {
    final SessionEntity session = SessionEntity(
      baseUrl:
          await storageService.getPreferredBaseUrl() ?? 'https://erp.example.com',
      username: input.email.trim(),
      cookieHeader: 'sid=test',
      roles: const <String>['BCN Eazy POS Cashier'],
      hasDeskAccess: true,
      permissions: const <String, PermissionFlags>{},
    );
    await storageService.saveSession(session);
    return Right<Failure, SessionEntity>(session);
  }

  @override
  Future<Either<Failure, void>> logout() async {
    await storageService.clearSession();
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, String>> requestPasswordReset(String email) async {
    return const Right<Failure, String>('sent');
  }
}

class _SmokeAuthController extends AuthController {
  _SmokeAuthController({
    required super.ref,
    required this.storageService,
  }) : super(
         loginUseCase: LoginUseCase(
           _FakeAuthRepository(storageService: storageService),
         ),
         getSessionUseCase: GetSessionUseCase(
           _FakeAuthRepository(storageService: storageService),
         ),
         logoutUseCase: LogoutUseCase(
           _FakeAuthRepository(storageService: storageService),
         ),
         requestPasswordResetUseCase: RequestPasswordResetUseCase(
           _FakeAuthRepository(storageService: storageService),
         ),
       ) {
    state = const AuthState(status: AuthStatus.initial);
  }

  final _MemorySecureStorageService storageService;

  @override
  Future<void> initialize() async {
    final SessionEntity? session = await storageService.getSession();
    state = session == null
        ? const AuthState(status: AuthStatus.unauthenticated)
        : AuthState(status: AuthStatus.authenticated, session: session);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('launch redirects to setup when no server URL is configured', (
    WidgetTester tester,
  ) async {
    final _MemorySecureStorageService storageService =
        _MemorySecureStorageService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          secureStorageServiceProvider.overrideWithValue(storageService),
          authControllerProvider.overrideWith((Ref ref) {
            final _SmokeAuthController controller = _SmokeAuthController(
              ref: ref,
              storageService: storageService,
            );
            controller.initialize();
            return controller;
          }),
        ],
        child: const FrappeMobileApp(),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Connect to BCN'));
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('The URL will be checked and saved on this device.'), findsOneWidget);
  });

  testWidgets('launch redirects to login when server URL exists but session is missing', (
    WidgetTester tester,
  ) async {
    final _MemorySecureStorageService storageService =
        _MemorySecureStorageService(
          preferredBaseUrl: 'https://erp.example.com',
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          secureStorageServiceProvider.overrideWithValue(storageService),
          authControllerProvider.overrideWith((Ref ref) {
            final _SmokeAuthController controller = _SmokeAuthController(
              ref: ref,
              storageService: storageService,
            );
            controller.initialize();
            return controller;
          }),
        ],
        child: const FrappeMobileApp(),
      ),
    );

    await _pumpUntilVisible(tester, find.text('Login to BCN'));
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Change Server URL'), findsOneWidget);
  });
}

Future<void> _pumpUntilVisible(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for ${finder.describeMatch(Plurality.many)}.');
}
