import 'package:dio/dio.dart';

/// One shared Dio client. Change baseUrl to the .NET API address.
class ApiClient {
  ApiClient({required String baseUrl, String? Function()? tokenProvider})
      : dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          // Fail faster so the user does not sit on a long spinner.
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 20),
        )) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = tokenProvider?.call();
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (error, handler) async {
        // One extra attempt when the problem is network or timeout, not when the server answered with an error.
        final retriable = error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout;
        final alreadyRetried = error.requestOptions.extra['retried'] == true;
        if (retriable && !alreadyRetried) {
          await Future<void>.delayed(const Duration(milliseconds: 700));
          final options = error.requestOptions;
          options.extra = {...options.extra, 'retried': true};
          try {
            final res = await dio.fetch<dynamic>(options);
            return handler.resolve(res);
          } catch (_) {
            return handler.next(error);
          }
        }
        handler.next(error);
      },
    ));
  }

  final Dio dio;
}
