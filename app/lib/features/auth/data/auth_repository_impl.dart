import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/api_failure.dart';
import '../domain/auth_repository.dart';
import 'auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this.remote, this.storage);

  final AuthRemoteDataSource remote;
  final FlutterSecureStorage storage;

  @override
  Future<AuthSession> login(String email, String password) async {
    final data = await remote.login(email, password);
    final user = Map<String, dynamic>.from(data['user'] as Map);
    final session = AuthSession(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      userId: user['id'] as String,
      name: user['name'] as String,
      email: user['email'] as String,
    );
    await storage.write(key: 'access_token', value: session.accessToken);
    await storage.write(key: 'refresh_token', value: session.refreshToken);
    return session;
  }

  @override
  Future<void> register(String name, String email, String password) =>
      remote.register(name, email, password);

  @override
  Future<void> logout() async {
    final refreshToken = await storage.read(key: 'refresh_token');
    if (refreshToken != null) {
      try {
        await remote.logout(refreshToken);
      } on ApiFailure catch (failure) {
        if (failure.statusCode == 401) await storage.deleteAll();
        rethrow;
      }
    }
    await storage.deleteAll();
  }

  @override
  Future<bool> hasSession() async =>
      await storage.read(key: 'access_token') != null;
}
