import 'package:dio/dio.dart';

import '../auth/auth_interceptor.dart';
import '../error/failure.dart';
import '../utils/logger.dart';

/// Every API request goes through here, and every error leaves as a [Failure].
class ApiProvider {
  const ApiProvider(this._dio);
  final Dio _dio;

  static Dio createDio(String baseUrl) => Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) =>
      _send(() => _dio.get<Map<String, dynamic>>(path, queryParameters: query));

  /// [withSession] is false for sign-in, where a 401 means wrong credentials.
  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    bool withSession = true,
  }) => _send(
    () => _dio.post<Map<String, dynamic>>(
      path,
      data: body,
      options: Options(
        extra: {if (!withSession) AuthInterceptor.skipKey: true},
      ),
    ),
  );

  Future<Map<String, dynamic>> _send(
    Future<Response<Map<String, dynamic>>> Function() call,
  ) async {
    try {
      return (await call()).data ?? const {};
    } on DioException catch (e) {
      throw _toFailure(e);
    }
  }

  Failure _toFailure(DioException e) {
    // The interceptor may have set the cause already.
    if (e.error case final Failure failure) return failure;
    final response = e.response;
    if (response == null) {
      switch (e.type) {
        case DioExceptionType.connectionError:
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return const NetworkFailure();
        default:
          reportError(e.error ?? e, e.stackTrace);
          return const UnexpectedFailure();
      }
    }
    final data = response.data;
    final error = data is Map ? data['error'] : null;
    final code = error is Map ? error['code'] : null;
    final requestId = error is Map ? error['request_id'] : null;
    return ApiFailure(
      status: response.statusCode ?? 0,
      code: code is String ? code : 'unknown',
      requestId: requestId is String ? requestId : null,
    );
  }
}
