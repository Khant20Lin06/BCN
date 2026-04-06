import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/error/app_exception.dart';
import 'package:frappe_mobile_item_app/core/network/interceptors/error_interceptor.dart';

class _CaptureErrorHandler extends ErrorInterceptorHandler {
  DioException? rejectedError;

  @override
  void next(DioException err) {}

  @override
  void reject(
    DioException err, [
    bool callFollowingErrorInterceptor = false,
  ]) {
    rejectedError = err;
  }

  @override
  void resolve(Response<dynamic> response) {}
}

void main() {
  group('ErrorInterceptor', () {
    test('maps frappe 404 html page to a friendly not found message', () {
      final ErrorInterceptor interceptor = ErrorInterceptor();
      final RequestOptions requestOptions = RequestOptions(path: '/api/test');
      final DioException error = DioException(
        requestOptions: requestOptions,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 404,
          data:
              '''
<!DOCTYPE html>
<html>
  <head><title>Not Found</title></head>
  <body>
    window.frappe = {};
    frappe.ready_events = [];
    Login
    window.is_404 = true;
    There is nothing here
  </body>
</html>
''',
        ),
        type: DioExceptionType.badResponse,
      );
      final _CaptureErrorHandler handler = _CaptureErrorHandler();

      interceptor.onError(error, handler);

      final AppException appException =
          handler.rejectedError!.error! as AppException;
      expect(
        appException.message,
        'The requested page was not found on the server.',
      );
    });

    test('maps frappe login html page to a friendly login message', () {
      final ErrorInterceptor interceptor = ErrorInterceptor();
      final RequestOptions requestOptions = RequestOptions(path: '/api/test');
      final DioException error = DioException(
        requestOptions: requestOptions,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 403,
          data:
              '''
<!DOCTYPE html>
<html>
  <body>
    window.frappe = {};
    frappe.ready_events = [];
    Login
  </body>
</html>
''',
        ),
        type: DioExceptionType.badResponse,
      );
      final _CaptureErrorHandler handler = _CaptureErrorHandler();

      interceptor.onError(error, handler);

      final AppException appException =
          handler.rejectedError!.error! as AppException;
      expect(
        appException.message,
        'The server returned the login page instead of API data. Please sign in again and retry.',
      );
    });
  });
}
