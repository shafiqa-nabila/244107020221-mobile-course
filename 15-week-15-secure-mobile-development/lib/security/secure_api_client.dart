import 'package:dio/dio.dart';

import 'token_store.dart';

typedef TokenRefreshCallback = Future<String?> Function(String refreshToken);

/// Klien HTTP terhardening dengan HTTPS enforcement, timeout ketat,
/// serta pencegahan infinite loop & empty-token write pada refresh 401.
class SecureApiClient {
  final Dio dio;
  final TokenStore tokenStore;

  SecureApiClient._(this.dio, this.tokenStore);

  factory SecureApiClient({
    required String baseUrl,
    required TokenStore tokenStore,
    required TokenRefreshCallback onRefreshToken,
    Dio? customDio,
  }) {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      throw ArgumentError(
          'Base URL wajib menggunakan protokol HTTPS yang aman');
    }

    final client = customDio ??
        Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 10),
            sendTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 15),
          ),
        );

    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final access = await tokenStore.readAccess();
          if (access != null && access.trim().isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $access';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final alreadyRetried = error.requestOptions.extra['_retried'] == true;

          if (status == 401 && !alreadyRetried) {
            final refresh = await tokenStore.readRefresh();
            if (refresh == null || refresh.trim().isEmpty) {
              await tokenStore.clear();
              return handler.next(error);
            }

            try {
              final renewed = await onRefreshToken(refresh);
              if (renewed == null || renewed.trim().isEmpty) {
                await tokenStore.clear();
                return handler.next(error);
              }

              await tokenStore.save(renewed, refresh);
              final retryOptions = error.requestOptions;
              retryOptions.headers['Authorization'] = 'Bearer $renewed';
              retryOptions.extra['_retried'] = true;

              final response = await client.fetch(retryOptions);
              return handler.resolve(response);
            } catch (_) {
              await tokenStore.clear();
            }
          } else if (status == 403) {
            // Penolakan akses tidak memicu refresh berulang
            return handler.next(error);
          }
          handler.next(error);
        },
      ),
    );

    return SecureApiClient._(client, tokenStore);
  }
}
