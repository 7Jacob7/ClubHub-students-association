import 'package:bloc_test/bloc_test.dart';
import 'package:clubhub/core/api_failure.dart';
import 'package:clubhub/features/clubs/domain/club.dart';
import 'package:clubhub/features/clubs/domain/club_repository.dart';
import 'package:clubhub/features/clubs/presentation/club_list_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockClubRepository extends Mock implements ClubRepository {}

void main() {
  late MockClubRepository repository;
  const club = Club(
    id: 'club-1',
    name: 'Robotics',
    description: 'Campus robotics club',
    category: 'Technology',
  );

  setUp(() {
    repository = MockClubRepository();
    when(
      () => repository.cachedList(
        search: any(named: 'search'),
        category: any(named: 'category'),
        sort: any(named: 'sort'),
      ),
    ).thenAnswer((_) async => null);
  });

  blocTest<ClubListBloc, ClubListState>(
    'loads clubs from the API',
    build: () {
      when(
        () => repository.list(
          search: any(named: 'search'),
          category: any(named: 'category'),
          sort: any(named: 'sort'),
        ),
      ).thenAnswer((_) async => [club]);
      return ClubListBloc(repository);
    },
    act: (bloc) => bloc.add(const ClubListRequested()),
    expect: () => [
      isA<ClubListState>().having((state) => state.loading, 'loading', true),
      isA<ClubListState>()
          .having((state) => state.loading, 'loading', false)
          .having((state) => state.items.single.name, 'club', 'Robotics'),
    ],
  );

  blocTest<ClubListBloc, ClubListState>(
    'preserves cached clubs and exposes the network failure',
    build: () {
      when(
        () => repository.cachedList(
          search: any(named: 'search'),
          category: any(named: 'category'),
          sort: any(named: 'sort'),
        ),
      ).thenAnswer((_) async => [club]);
      when(
        () => repository.list(
          search: any(named: 'search'),
          category: any(named: 'category'),
          sort: any(named: 'sort'),
        ),
      ).thenThrow(const ApiFailure('Offline'));
      return ClubListBloc(repository);
    },
    act: (bloc) => bloc.add(const ClubListRequested()),
    expect: () => [
      isA<ClubListState>().having((state) => state.loading, 'loading', true),
      isA<ClubListState>()
          .having((state) => state.stale, 'stale', true)
          .having((state) => state.items.length, 'cached count', 1),
      isA<ClubListState>()
          .having((state) => state.error, 'error', 'Offline')
          .having(
            (state) => state.items.single.name,
            'cached club',
            'Robotics',
          ),
    ],
  );

  blocTest<ClubListBloc, ClubListState>(
    'debounces advanced search and requests only the latest query',
    build: () {
      when(
        () => repository.list(
          search: any(named: 'search'),
          category: any(named: 'category'),
          sort: any(named: 'sort'),
        ),
      ).thenAnswer((_) async => [club]);
      return ClubListBloc(repository);
    },
    act: (bloc) {
      bloc
        ..add(
          const ClubSearchChanged(search: 'rob', category: null, sort: 'name'),
        )
        ..add(
          const ClubSearchChanged(
            search: 'robotics',
            category: null,
            sort: 'name',
          ),
        );
    },
    wait: const Duration(milliseconds: 450),
    verify: (_) {
      verify(
        () => repository.list(search: 'robotics', category: null, sort: 'name'),
      ).called(1);
      verifyNever(
        () => repository.list(search: 'rob', category: null, sort: 'name'),
      );
    },
    expect: () => [
      isA<ClubListState>()
          .having((state) => state.search, 'search', 'robotics')
          .having((state) => state.loading, 'loading', true),
      isA<ClubListState>()
          .having((state) => state.search, 'search', 'robotics')
          .having((state) => state.items.single.name, 'club', 'Robotics'),
    ],
  );
}
