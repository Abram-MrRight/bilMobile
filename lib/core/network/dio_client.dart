import 'package:bilSend/core/network/api_constants.dart';
import 'package:bilSend/core/network/dio_interceptors.dart';
import 'package:dio/dio.dart';
import 'package:bilSend/core/storage/storage_service.dart';

class DioClient {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 30),   // 30 sec to connect
      // A flaky connection used to leave a screen looking hung for up to 2
      // minutes before failing; fail faster so the UI can show a retry
      // state instead.
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),      // optional: 30 sec to send
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  // Guards against multiple requests triggering a refresh in parallel, which
  // would otherwise race to rotate/blacklist the same refresh token.
  static Future<String?>? _refreshing;

  /// Hits the refresh endpoint to rotate the access token. Used reactively
  /// on a 401 below, and proactively at app startup to confirm a cached
  /// session is still valid on whichever backend is currently active —
  /// returns null for a session the server no longer recognizes.
  static Future<String?> refreshAccessToken() {
    return _refreshing ??= () async {
      try {
        final refreshToken = await StorageService.getRefreshToken();
        if (refreshToken == null) return null;

        final response = await Dio().post(
          ApiConstants.refreshToken,
          data: {'refresh': refreshToken},
          options: Options(
            headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          ),
        );

        final newAccess = response.data['access']?.toString();
        final newRefresh = response.data['refresh']?.toString();
        if (newAccess == null) return null;

        await StorageService.saveToken(newAccess);
        if (newRefresh != null) {
          await StorageService.saveRefreshToken(newRefresh);
        }
        return newAccess;
      } catch (_) {
        // Refresh token itself is invalid/expired - clear auth state so the
        // app can route back to login instead of looping on 401s.
        await StorageService.clearToken();
        await StorageService.clearRefreshToken();
        return null;
      } finally {
        _refreshing = null;
      }
    }();
  }

  // Registered once instead of on every `DioClient.client` access (that
  // getter is read dozens of times per screen) -- clearing and re-adding
  // both interceptors on every single call was pure overhead.
  static bool _interceptorsRegistered = false;

  static void _registerInterceptors() {
    if (_interceptorsRegistered) return;
    _interceptorsRegistered = true;

    _dio.interceptors.add(DioInterceptors());

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await StorageService.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final alreadyRetried = error.requestOptions.extra['retriedAfterRefresh'] == true;
          if (error.response?.statusCode != 401 || alreadyRetried) {
            return handler.next(error);
          }

          final newToken = await refreshAccessToken();
          if (newToken == null) {
            return handler.next(error);
          }

          try {
            final retryOptions = error.requestOptions
              ..headers['Authorization'] = 'Bearer $newToken'
              ..extra['retriedAfterRefresh'] = true;
            final retryResponse = await _dio.fetch(retryOptions);
            return handler.resolve(retryResponse);
          } catch (_) {
            return handler.next(error);
          }
        },
      ),
    );
  }

  static Dio get client {
    _registerInterceptors();
    return _dio;
  }
}
