import 'package:dio/dio.dart';

import '../../../core/api_failure.dart';
import '../../../core/dio_client.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this.client);

  final DioClient client;

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await client.dio.post(
        '/api/v1/auth/login',
        data: {'email': email, 'password': password},
      );
      return Map<String, dynamic>.from(response.data['data'] as Map);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  Future<void> register(String name, String email, String password) async {
    try {
      await client.dio.post(
        '/api/v1/auth/register',
        data: {'name': name, 'email': email, 'password': password},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  Future<void> logout(String refreshToken) async {
    try {
      await client.dio.post(
        '/api/v1/auth/logout',
        data: {'refreshToken': refreshToken},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}
