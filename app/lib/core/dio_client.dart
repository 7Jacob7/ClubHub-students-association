import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

String _configuredApiUrl() {
  const url = String.fromEnvironment('API_URL');
  if (url.isEmpty) {
    throw StateError('Set the API_URL dart-define to the ClubHub API URL.');
  }
  return url;
}

class DioClient {
  DioClient(this.storage)
    : dio = Dio(
        BaseOptions(
          baseUrl: _configuredApiUrl(),
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 90),
          headers: {'Content-Type': 'application/json'},
        ),
      ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.read(key: 'access_token');
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
        onError: (error, handler) async {
          final options = error.requestOptions;
          final authRequest =
              options.path.contains('/auth/login') ||
              options.path.contains('/auth/register') ||
              options.path.contains('/auth/refresh');
          if (error.response?.statusCode != 401 ||
              authRequest ||
              options.extra['retriedAfterRefresh'] == true) {
            handler.next(error);
            return;
          }
          try {
            final token = await _refreshAccessToken();
            if (token == null) {
              handler.next(error);
              return;
            }
            options
              ..headers['Authorization'] = 'Bearer $token'
              ..extra['retriedAfterRefresh'] = true;
            if (options.path.contains('/auth/logout')) {
              final rotatedToken = await storage.read(key: 'refresh_token');
              if (rotatedToken != null && options.data is Map) {
                options.data = {
                  ...Map<String, dynamic>.from(options.data as Map),
                  'refreshToken': rotatedToken,
                };
              }
            }
            handler.resolve(await dio.fetch<dynamic>(options));
          } catch (refreshError) {
            handler.next(refreshError is DioException ? refreshError : error);
          }
        },
      ),
    );
  }

  final FlutterSecureStorage storage;
  final Dio dio;
  Future<String?>? _refreshing;

  Future<String?> _refreshAccessToken() {
    final ongoing = _refreshing;
    if (ongoing != null) return ongoing;
    final refresh = _rotateToken();
    _refreshing = refresh;
    return refresh.whenComplete(() => _refreshing = null);
  }

  Future<String?> _rotateToken() async {
    final refreshToken = await storage.read(key: 'refresh_token');
    if (refreshToken == null) return null;
    final client = Dio(BaseOptions(baseUrl: dio.options.baseUrl));
    try {
      final response = await client.post<Map<String, dynamic>>(
        '/api/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data?['data'];
      if (data is! Map ||
          data['accessToken'] is! String ||
          data['refreshToken'] is! String) {
        throw const FormatException('Refresh response is malformed');
      }
      await storage.write(
        key: 'access_token',
        value: data['accessToken'] as String,
      );
      await storage.write(
        key: 'refresh_token',
        value: data['refreshToken'] as String,
      );
      return data['accessToken'] as String;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 422) {
        await storage.deleteAll();
      }
      rethrow;
    }
  }
}
