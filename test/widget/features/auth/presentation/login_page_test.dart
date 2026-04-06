import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:frappe_mobile_item_app/app/theme/app_theme.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/utils/either.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/login_input.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/get_session_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/request_password_reset_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/controllers/auth_controller.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/pages/login_page.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/pages/login_with_email_link_page.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/state/auth_state.dart';

class _FakeAuthRepository implements AuthRepository {
  const _FakeAuthRepository();

  @override
  Future<Either<Failure, SessionEntity?>> getSession() async {
    return const Right<Failure, SessionEntity?>(null);
  }

  @override
  Future<Either<Failure, SessionEntity>> login(LoginInput input) async {
    return const Left<Failure, SessionEntity>(
      ValidationFailure(message: 'Not used in this test.'),
    );
  }

  @override
  Future<Either<Failure, void>> logout() async {
    return const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, String>> requestPasswordReset(String email) async {
    return const Right<Failure, String>('Unused repository path.');
  }
}

class _TestAuthController extends AuthController {
  _TestAuthController({required super.ref})
      : super(
          loginUseCase: LoginUseCase(const _FakeAuthRepository()),
          getSessionUseCase: GetSessionUseCase(const _FakeAuthRepository()),
          logoutUseCase: LogoutUseCase(const _FakeAuthRepository()),
          requestPasswordResetUseCase: RequestPasswordResetUseCase(
            const _FakeAuthRepository(),
          ),
        ) {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  @override
  Future<void> initialize() async {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'login with email link opens dedicated email-link screen with prefilled email',
    (WidgetTester tester) async {
      final GoRouter router = GoRouter(
        routes: <RouteBase>[
          GoRoute(
            path: '/login',
            builder: (BuildContext context, GoRouterState state) =>
                const LoginPage(),
          ),
          GoRoute(
            path: '/login-email-link',
            builder: (BuildContext context, GoRouterState state) =>
                LoginWithEmailLinkPage(
                  initialEmail: state.uri.queryParameters['email'],
                ),
          ),
        ],
        initialLocation: '/login',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            authControllerProvider.overrideWith((Ref ref) {
              return _TestAuthController(ref: ref);
            }),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'cashier@example.com',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login with Email Link'));
      await tester.pumpAndSettle();

      expect(find.text('Login with Email Link'), findsOneWidget);
      expect(find.text('cashier@example.com'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Send Login Link'), findsOneWidget);
    },
  );
}
