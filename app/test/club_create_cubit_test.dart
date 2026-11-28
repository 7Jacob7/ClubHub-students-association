import 'package:bloc_test/bloc_test.dart';
import 'package:clubhub/core/api_failure.dart';
import 'package:clubhub/features/clubs/domain/club.dart';
import 'package:clubhub/features/clubs/domain/club_repository.dart';
import 'package:clubhub/features/clubs/presentation/club_create_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockClubRepository extends Mock implements ClubRepository {}

void main() {
  late MockClubRepository repository;
  const club = Club(
    id: 'club-1',
    name: 'Robotics',
    description: 'Campus robotics association',
    category: 'Technology',
  );

  setUp(() => repository = MockClubRepository());

  blocTest<ClubCreateCubit, ClubCreateState>(
    'emits the created club',
    build: () {
      when(
        () => repository.create(
          name: 'Robotics',
          description: 'Campus robotics association',
          category: 'Technology',
          isPrivate: true,
        ),
      ).thenAnswer((_) async => club);
      return ClubCreateCubit(repository);
    },
    act: (cubit) => cubit.create(
      name: 'Robotics',
      description: 'Campus robotics association',
      category: 'Technology',
      isPrivate: true,
    ),
    expect: () => [
      isA<ClubCreateState>().having((state) => state.loading, 'loading', true),
      isA<ClubCreateState>().having(
        (state) => state.club?.id,
        'club id',
        'club-1',
      ),
    ],
  );

  blocTest<ClubCreateCubit, ClubCreateState>(
    'surfaces API validation errors',
    build: () {
      when(
        () => repository.create(
          name: 'R',
          description: 'Too short',
          category: 'T',
          isPrivate: true,
        ),
      ).thenThrow(
        const ApiFailure(
          'Validation failed',
          fields: {'name': 'Name is too short'},
        ),
      );
      return ClubCreateCubit(repository);
    },
    act: (cubit) => cubit.create(
      name: 'R',
      description: 'Too short',
      category: 'T',
      isPrivate: true,
    ),
    expect: () => [
      isA<ClubCreateState>().having((state) => state.loading, 'loading', true),
      isA<ClubCreateState>()
          .having((state) => state.error, 'error', 'Validation failed')
          .having(
            (state) => state.fieldErrors['name'],
            'name error',
            'Name is too short',
          ),
    ],
  );
}
