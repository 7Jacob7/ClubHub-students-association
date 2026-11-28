import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api_failure.dart';
import '../domain/club.dart';
import '../domain/club_repository.dart';

class ClubCreateState {
  const ClubCreateState({
    this.loading = false,
    this.club,
    this.error,
    this.fieldErrors = const {},
  });

  final bool loading;
  final Club? club;
  final String? error;
  final Map<String, String> fieldErrors;
}

class ClubCreateCubit extends Cubit<ClubCreateState> {
  ClubCreateCubit(this.repository) : super(const ClubCreateState());

  final ClubRepository repository;

  Future<void> create({
    required String name,
    required String description,
    required String category,
    required bool isPrivate,
  }) async {
    emit(const ClubCreateState(loading: true));
    try {
      final club = await repository.create(
        name: name,
        description: description,
        category: category,
        isPrivate: isPrivate,
      );
      emit(ClubCreateState(club: club));
    } on ApiFailure catch (failure) {
      emit(
        ClubCreateState(error: failure.message, fieldErrors: failure.fields),
      );
    }
  }
}
