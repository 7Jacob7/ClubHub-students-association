import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../../core/api_failure.dart';
import '../domain/club.dart';
import '../domain/club_repository.dart';

EventTransformer<Event> _debounceRestartable<Event>(Duration duration) {
  return (events, mapper) =>
      restartable<Event>().call(events.debounce(duration), mapper);
}

sealed class ClubListEvent {
  const ClubListEvent();
}

class ClubListRequested extends ClubListEvent {
  const ClubListRequested({
    this.search = '',
    this.category,
    this.sort = 'name',
  });

  final String search;
  final String? category;
  final String sort;
}

class ClubSearchChanged extends ClubListEvent {
  const ClubSearchChanged({
    required this.search,
    required this.category,
    required this.sort,
  });

  final String search;
  final String? category;
  final String sort;
}

class ClubListState {
  const ClubListState({
    this.loading = false,
    this.items = const [],
    this.error,
    this.stale = false,
    this.search = '',
    this.category,
    this.sort = 'name',
  });

  final bool loading;
  final List<Club> items;
  final String? error;
  final bool stale;
  final String search;
  final String? category;
  final String sort;
}

class ClubListBloc extends Bloc<ClubListEvent, ClubListState> {
  ClubListBloc(this.repository) : super(const ClubListState()) {
    on<ClubListRequested>(_load, transformer: restartable());
    on<ClubSearchChanged>(
      (event, emit) => _load(
        ClubListRequested(
          search: event.search,
          category: event.category,
          sort: event.sort,
        ),
        emit,
      ),
      transformer: _debounceRestartable(const Duration(milliseconds: 350)),
    );
  }

  final ClubRepository repository;

  Future<void> _load(
    ClubListRequested event,
    Emitter<ClubListState> emit,
  ) async {
    final filtersChanged =
        event.search != state.search ||
        event.category != state.category ||
        event.sort != state.sort;
    final priorItems = filtersChanged ? const <Club>[] : state.items;
    emit(
      ClubListState(
        loading: true,
        items: priorItems,
        search: event.search,
        category: event.category,
        sort: event.sort,
      ),
    );

    List<Club>? cached;
    try {
      cached = await repository.cachedList(
        search: event.search,
        category: event.category,
        sort: event.sort,
      );
      if (cached != null) {
        emit(
          ClubListState(
            loading: true,
            items: cached,
            stale: true,
            search: event.search,
            category: event.category,
            sort: event.sort,
          ),
        );
      }
      final clubs = await repository.list(
        search: event.search,
        category: event.category,
        sort: event.sort,
      );
      emit(
        ClubListState(
          items: clubs,
          search: event.search,
          category: event.category,
          sort: event.sort,
        ),
      );
    } on ApiFailure catch (failure) {
      emit(
        ClubListState(
          items: cached ?? priorItems,
          stale: cached != null,
          error: failure.message,
          search: event.search,
          category: event.category,
          sort: event.sort,
        ),
      );
    } on FormatException catch (failure) {
      emit(
        ClubListState(
          items: priorItems,
          error: failure.message,
          search: event.search,
          category: event.category,
          sort: event.sort,
        ),
      );
    }
  }
}
