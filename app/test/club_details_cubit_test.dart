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

  test('counts approved members separately from pending requests', () {
    final state = ClubDetailsState(
      members: const [
        ClubMember(
          id: 'member-1',
          name: 'Approved Member',
          email: 'approved@example.test',
          status: 'approved',
          role: 'member',
        ),
        ClubMember(
          id: 'member-2',
          name: 'Pending Member',
          email: 'pending@example.test',
          status: 'pending',
          role: 'member',
        ),
        ClubMember(
          id: 'member-3',
          name: 'Rejected Member',
          email: 'rejected@example.test',
          status: 'rejected',
          role: 'member',
        ),
      ],
    );

    expect(state.approvedMemberCount, 1);
    expect(state.pendingRequestCount, 1);
  });

  test(
    'refreshes membership actions so requests can be handled consecutively',
    () async {
      const president = ClubMembership(status: 'approved', role: 'president');
      const firstPending = ClubMember(
        id: 'member-1',
        name: 'First member',
        email: 'first@example.test',
        status: 'pending',
        role: 'member',
      );
      const secondPending = ClubMember(
        id: 'member-2',
        name: 'Second member',
        email: 'second@example.test',
        status: 'pending',
        role: 'member',
      );
      const firstApproved = ClubMember(
        id: 'member-1',
        name: 'First member',
        email: 'first@example.test',
        status: 'approved',
        role: 'member',
      );
      const secondApproved = ClubMember(
        id: 'member-2',
        name: 'Second member',
        email: 'second@example.test',
        status: 'approved',
        role: 'member',
      );
      var currentMembers = [firstPending, secondPending];

      when(() => repository.myMembership('club-1'))
          .thenAnswer((_) async => president);
      when(() => repository.announcements('club-1'))
          .thenAnswer((_) async => const []);
      when(() => repository.polls('club-1')).thenAnswer((_) async => const []);
      when(() => repository.dues('club-1')).thenAnswer((_) async => const []);
      when(() => repository.memberships('club-1'))
          .thenAnswer((_) async => currentMembers);
      when(
        () =>
            repository.updateMembership('club-1', 'member-1', 'approved', null),
      ).thenAnswer((_) async {
        currentMembers = [firstApproved, secondPending];
        return firstApproved;
      });
      when(
        () =>
            repository.updateMembership('club-1', 'member-2', 'approved', null),
      ).thenAnswer((_) async {
        currentMembers = [firstApproved, secondApproved];
        return secondApproved;
      });

      final cubit = ClubDetailsCubit(repository);
      await cubit.load('club-1');
      await cubit.updateMembership('club-1', 'member-1', 'approved');
      expect(cubit.state.members.map((member) => member.status).toList(), [
        'approved',
        'pending',
      ]);

      await cubit.updateMembership('club-1', 'member-2', 'approved');
      expect(cubit.state.members.map((member) => member.status).toList(), [
        'approved',
        'approved',
      ]);
      verify(() => repository.memberships('club-1')).called(3);
      verify(() => repository.dues('club-1')).called(3);
      await cubit.close();
    },
  );

  blocTest<ClubDetailsCubit, ClubDetailsState>(
    'does not load club content for a pending member',
    build: () {
      when(() => repository.myMembership('club-1')).thenAnswer(
        (_) async => const ClubMembership(status: 'pending', role: 'member'),
      );
      return ClubDetailsCubit(repository);
    },
    act: (cubit) => cubit.load('club-1'),
    expect: () => [
      isA<ClubDetailsState>().having((state) => state.loading, 'loading', true),
      isA<ClubDetailsState>()
          .having((state) => state.approvedMember, 'approved member', false)
          .having((state) => state.announcements, 'announcements', isEmpty)
          .having((state) => state.polls, 'polls', isEmpty)
          .having((state) => state.dues, 'dues', isEmpty),
    ],
    verify: (_) {
      verifyNever(() => repository.announcements(any()));
      verifyNever(() => repository.polls(any()));
      verifyNever(() => repository.dues(any()));
    },
  );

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
