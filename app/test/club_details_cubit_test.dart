import 'package:bloc_test/bloc_test.dart';
import 'package:clubhub/core/api_failure.dart';
import 'package:clubhub/features/clubs/domain/club_details_repository.dart';
import 'package:clubhub/features/clubs/presentation/club_details_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockClubDetailsRepository extends Mock implements ClubDetailsRepository {}

void main() {
  late MockClubDetailsRepository repository;

  setUp(() {
    repository = MockClubDetailsRepository();
  });

  blocTest<ClubDetailsCubit, ClubDetailsState>(
    'optimistically marks a join request pending',
    build: () {
      when(() => repository.requestMembership('club-1')).thenAnswer(
        (_) async => const ClubMembership(status: 'pending', role: 'member'),
      );
      return ClubDetailsCubit(repository);
    },
    act: (cubit) => cubit.requestMembership('club-1'),
    expect: () => [
      isA<ClubDetailsState>()
          .having((state) => state.actionPending, 'pending', true)
          .having((state) => state.membership?.status, 'membership', 'pending'),
      isA<ClubDetailsState>()
          .having((state) => state.actionPending, 'pending', false)
          .having((state) => state.membership?.status, 'membership', 'pending'),
    ],
  );

  blocTest<ClubDetailsCubit, ClubDetailsState>(
    'rolls back an optimistic join request after a server error',
    build: () {
      when(() => repository.requestMembership('club-1'))
          .thenThrow(const ApiFailure('Membership request already exists'));
      return ClubDetailsCubit(repository);
    },
    act: (cubit) => cubit.requestMembership('club-1'),
    expect: () => [
      isA<ClubDetailsState>().having(
        (state) => state.membership?.status,
        'pending status',
        'pending',
      ),
      isA<ClubDetailsState>()
          .having((state) => state.membership, 'rollback', isNull)
          .having(
            (state) => state.actionError,
            'error',
            'Membership request already exists',
          ),
    ],
  );
}
