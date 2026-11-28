import 'package:bloc_test/bloc_test.dart';
import 'package:clubhub/core/api_failure.dart';
import 'package:clubhub/features/auth/domain/auth_repository.dart';
import 'package:clubhub/features/auth/presentation/auth_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;

  setUp(() => repository = MockAuthRepository());

  blocTest<AuthCubit, AuthState>(
    'enters authenticated state after repository login',
    build: () {
      when(() => repository.login('student@example.test', 'StrongPassword123'))
          .thenAnswer(
            (_) async => const AuthSession(
              accessToken: 'access',
              refreshToken: 'refresh',
              userId: 'user-1',
              name: 'Student',
              email: 'student@example.test',
            ),
          );
      return AuthCubit(repository);
    },
    act: (cubit) => cubit.login('student@example.test', 'StrongPassword123'),
    expect: () => [
      isA<AuthState>().having((state) => state.loading, 'loading', true),
      isA<AuthState>().having(
        (state) => state.status,
        'status',
        AuthStatus.authenticated,
      ),
    ],
  );

  blocTest<AuthCubit, AuthState>(
    'shows server validation details on login failure',
    build: () {
      when(() => repository.login('bad-email', 'x')).thenThrow(
        const ApiFailure(
          'Validation failed',
          statusCode: 422,
          fields: {'email': 'Invalid email'},
        ),
      );
      return AuthCubit(repository);
    },
    act: (cubit) => cubit.login('bad-email', 'x'),
    expect: () => [
      isA<AuthState>().having((state) => state.loading, 'loading', true),
      isA<AuthState>()
          .having((state) => state.error, 'error', 'Validation failed')
          .having(
            (state) => state.fieldErrors['email'],
            'email error',
            'Invalid email',
          ),
    ],
  );
}
