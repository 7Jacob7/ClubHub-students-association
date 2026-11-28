import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api_failure.dart';
import '../domain/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState(
    this.status, {
    this.loading = false,
    this.error,
    this.fieldErrors = const {},
  });

  final AuthStatus status;
  final bool loading;
  final String? error;
  final Map<String, String> fieldErrors;
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this.repository) : super(const AuthState(AuthStatus.unknown));

  final AuthRepository repository;

  Future<void> restoreSession() async {
    final hasSession = await repository.hasSession();
    emit(
      AuthState(
        hasSession ? AuthStatus.authenticated : AuthStatus.unauthenticated,
      ),
    );
  }

  Future<void> login(String email, String password) async {
    emit(const AuthState(AuthStatus.unauthenticated, loading: true));
    try {
      await repository.login(email, password);
      emit(const AuthState(AuthStatus.authenticated));
    } on ApiFailure catch (failure) {
      emit(
        AuthState(
          AuthStatus.unauthenticated,
          error: failure.message,
          fieldErrors: failure.fields,
        ),
      );
    }
  }

  Future<void> register(String name, String email, String password) async {
    emit(const AuthState(AuthStatus.unauthenticated, loading: true));
    try {
      await repository.register(name, email, password);
      await login(email, password);
    } on ApiFailure catch (failure) {
      emit(
        AuthState(
          AuthStatus.unauthenticated,
          error: failure.message,
          fieldErrors: failure.fields,
        ),
      );
    }
  }

  Future<void> logout() async {
    try {
      await repository.logout();
    } on ApiFailure catch (failure) {
      if (failure.statusCode == 401) {
        emit(const AuthState(AuthStatus.unauthenticated));
        return;
      }
      emit(AuthState(AuthStatus.authenticated, error: failure.message));
      return;
    }
    emit(const AuthState(AuthStatus.unauthenticated));
  }
}
