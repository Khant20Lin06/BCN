import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/app/theme/app_theme.dart';
import 'package:frappe_mobile_item_app/core/error/failure.dart';
import 'package:frappe_mobile_item_app/core/feedback/app_message.dart';
import 'package:frappe_mobile_item_app/core/feedback/app_message_controller.dart';
import 'package:frappe_mobile_item_app/core/utils/either.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/login_input.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/entities/session_entity.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/get_session_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/login_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/domain/usecases/request_password_reset_usecase.dart';
import 'package:frappe_mobile_item_app/features/auth/presentation/controllers/auth_controller.dart';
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
  _TestAuthController({
    required super.ref,
    required this.passwordResetResult,
  }) : super(
          loginUseCase: LoginUseCase(const _FakeAuthRepository()),
          getSessionUseCase: GetSessionUseCase(const _FakeAuthRepository()),
          logoutUseCase: LogoutUseCase(const _FakeAuthRepository()),
          requestPasswordResetUseCase: RequestPasswordResetUseCase(
            const _FakeAuthRepository(),
          ),
        ) {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  final Either<Failure, String> passwordResetResult;
  final List<String> requestedEmails = <String>[];

  @override
  Future<void> initialize() async {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  @override
  Future<Either<Failure, String>> requestPasswordReset(String email) async {
    requestedEmails.add(email.trim());
    return passwordResetResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<_TestAuthController> pumpPage(
    WidgetTester tester, {
    required Either<Failure, String> passwordResetResult,
    String? initialEmail,
  }) async {
    late final _TestAuthController controller;
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          authControllerProvider.overrideWith((Ref ref) {
            controller = _TestAuthController(
              ref: ref,
              passwordResetResult: passwordResetResult,
            );
            return controller;
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: LoginWithEmailLinkPage(initialEmail: initialEmail),
        ),
      ),
    );
    await tester.pump();
    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(LoginWithEmailLinkPage)),
      listen: false,
    );
    return container.read(authControllerProvider.notifier) as _TestAuthController;
  }

  testWidgets('submits password reset API from email-link screen', (
    WidgetTester tester,
  ) async {
    final _TestAuthController controller = await pumpPage(
      tester,
      initialEmail: 'cashier@example.com',
      passwordResetResult: const Right<Failure, String>(
        'Login link sent to cashier@example.com.',
      ),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Send Login Link'));
    await tester.pumpAndSettle();

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(LoginWithEmailLinkPage)),
      listen: false,
    );
    final AppMessage? message = container.read(appMessageControllerProvider);

    expect(controller.requestedEmails, <String>['cashier@example.com']);
    expect(message?.message, 'Login link sent to cashier@example.com.');
    expect(message?.type, AppMessageType.success);
  });

  testWidgets('blocks invalid email on email-link screen', (
    WidgetTester tester,
  ) async {
    final _TestAuthController controller = await pumpPage(
      tester,
      passwordResetResult: const Right<Failure, String>('Should not be used.'),
    );

    await tester.enterText(find.byType(TextFormField), 'cashier01');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Send Login Link'));
    await tester.pumpAndSettle();

    expect(controller.requestedEmails, isEmpty);
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });
}
