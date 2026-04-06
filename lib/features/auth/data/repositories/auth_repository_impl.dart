import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/utils/either.dart';
import '../../domain/entities/login_input.dart';
import '../../domain/entities/session_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_ds.dart';
import '../datasources/auth_remote_ds.dart';
import '../dtos/login_dto.dart';
import '../mappers/session_mapper.dart';

class AuthRepositoryImpl implements AuthRepository {
  static const String _missingRoleMessage =
      'This account is not assigned a supported BCN Eazy POS role. '
      'Required role: BCN Eazy POS Admin or BCN Eazy POS Cashier. '
      'Please contact BCN at info@bcncl.com or Viber +95 9 977 160 671.';

  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required AuthLocalDataSource localDataSource,
    required SessionMapper mapper,
  }) : _remoteDataSource = remoteDataSource,
       _localDataSource = localDataSource,
       _mapper = mapper;

  final AuthRemoteDataSource _remoteDataSource;
  final AuthLocalDataSource _localDataSource;
  final SessionMapper _mapper;

  @override
  Future<Either<Failure, SessionEntity>> login(LoginInput input) async {
    try {
      final LoginDto dto = LoginDto(
        email: input.email.trim(),
        password: input.password,
      );

      final SessionEntity remoteSession = await _remoteDataSource
          .loginWithEmailPassword(email: dto.email, password: dto.password);

      if (_shouldRejectSession(remoteSession)) {
        return const Left<Failure, SessionEntity>(
          UnauthorizedFailure(message: _missingRoleMessage),
        );
      }

      final SessionEntity session = _mapper.fromLoginDto(
        dto: dto,
        baseUrl: remoteSession.baseUrl,
        username: remoteSession.username,
        cookieHeader: remoteSession.cookieHeader,
        roles: remoteSession.roles,
        permissions: remoteSession.permissions,
        hasDeskAccess: remoteSession.hasDeskAccess,
      );

      await _localDataSource.saveSession(session);
      return Right<Failure, SessionEntity>(session);
    } catch (error) {
      return Left<Failure, SessionEntity>(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, String>> requestPasswordReset(String email) async {
    try {
      final String message = await _remoteDataSource.requestPasswordReset(
        email: email,
      );
      return Right<Failure, String>(message);
    } catch (error) {
      return Left<Failure, String>(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, SessionEntity?>> getSession() async {
    try {
      final SessionEntity? session = await _localDataSource.getSession();
      if (session == null) {
        return const Right<Failure, SessionEntity?>(null);
      }
      if (_shouldRejectSession(session)) {
        await _localDataSource.clearSession();
        return const Left<Failure, SessionEntity?>(
          UnauthorizedFailure(message: _missingRoleMessage),
        );
      }

      try {
        final SessionEntity refreshed = await _remoteDataSource.refreshSession(
          session,
        );
        if (_shouldRejectSession(refreshed)) {
          await _localDataSource.clearSession();
          return const Left<Failure, SessionEntity?>(
            UnauthorizedFailure(message: _missingRoleMessage),
          );
        }
        await _localDataSource.saveSession(refreshed);
        return Right<Failure, SessionEntity?>(refreshed);
      } catch (refreshError) {
        final Failure refreshFailure = mapExceptionToFailure(refreshError);
        if (refreshFailure is UnauthorizedFailure) {
          await _localDataSource.clearSession();
          return const Left<Failure, SessionEntity?>(
            UnauthorizedFailure(
              message: 'Session expired. Please log in again.',
            ),
          );
        }
        return Right<Failure, SessionEntity?>(session);
      }
    } catch (error) {
      return Left<Failure, SessionEntity?>(mapExceptionToFailure(error));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await _localDataSource.clearSession();
      return const Right<Failure, void>(null);
    } catch (error) {
      return Left<Failure, void>(mapExceptionToFailure(error));
    }
  }

  bool _hasNoAssignedRole(SessionEntity session) {
    final Set<String> normalizedRoles = session.roles
        .map((String role) => role.trim().toLowerCase())
        .where((String role) => role.isNotEmpty)
        .toSet();
    return normalizedRoles.isEmpty;
  }

  bool _hasUnsupportedRole(SessionEntity session) {
    final Set<String> normalizedRoles = session.roles
        .map((String role) => role.trim().toLowerCase())
        .where((String role) => role.isNotEmpty)
        .toSet();
    return normalizedRoles.isNotEmpty && !_hasSupportedRole(normalizedRoles);
  }

  bool _shouldRejectSession(SessionEntity session) {
    return _hasNoAssignedRole(session) || _hasUnsupportedRole(session);
  }

  bool _hasSupportedRole(Set<String> normalizedRoles) {
    return normalizedRoles.contains('bcn eazy pos admin') ||
        normalizedRoles.contains('bcn eazy pos cashier') ||
        normalizedRoles.contains('administrator') ||
        normalizedRoles.contains('system manager');
  }
}
