import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api_failure.dart';
import '../domain/club_details_repository.dart';

class ClubDetailsState {
  const ClubDetailsState({
    this.loading = false,
    this.actionPending = false,
    this.membershipLoaded = false,
    this.membership,
    this.members = const [],
    this.announcements = const [],
    this.polls = const [],
    this.dues = const [],
    this.error,
    this.actionError,
    this.fieldErrors = const {},
    this.actionSucceeded = false,
  });

  final bool loading;
  final bool actionPending;
  final bool membershipLoaded;
  final ClubMembership? membership;
  final List<ClubMember> members;
  final List<ClubAnnouncement> announcements;
  final List<ClubPoll> polls;
  final List<ClubDue> dues;
  final String? error;
  final String? actionError;
  final Map<String, String> fieldErrors;
  final bool actionSucceeded;

  bool get approvedMember => membership?.approved ?? false;
  bool get canManage =>
      membership?.role == 'president' || membership?.role == 'treasurer';

  ClubDetailsState copyWith({
    bool? loading,
    bool? actionPending,
    bool? membershipLoaded,
    ClubMembership? membership,
    bool clearMembership = false,
    List<ClubMember>? members,
    List<ClubAnnouncement>? announcements,
    List<ClubPoll>? polls,
    List<ClubDue>? dues,
    String? error,
    String? actionError,
    bool clearActionError = false,
    Map<String, String>? fieldErrors,
    bool clearFieldErrors = false,
    bool? actionSucceeded,
  }) => ClubDetailsState(
    loading: loading ?? this.loading,
    actionPending: actionPending ?? this.actionPending,
    membershipLoaded: membershipLoaded ?? this.membershipLoaded,
    membership: clearMembership ? null : membership ?? this.membership,
    members: members ?? this.members,
    announcements: announcements ?? this.announcements,
    polls: polls ?? this.polls,
    dues: dues ?? this.dues,
    error: error,
    actionError: clearActionError ? null : actionError ?? this.actionError,
    fieldErrors: clearFieldErrors ? const {} : fieldErrors ?? this.fieldErrors,
    actionSucceeded: actionSucceeded ?? this.actionSucceeded,
  );
}

class ClubDetailsCubit extends Cubit<ClubDetailsState> {
  ClubDetailsCubit(this.repository) : super(const ClubDetailsState());

  final ClubDetailsRepository repository;

  Future<void> load(String clubId, {required bool isPrivate}) async {
    emit(const ClubDetailsState(loading: true));
    try {
      final membership = await repository.myMembership(clubId);
      final canReadAnnouncements =
          !isPrivate || (membership?.approved ?? false);
      final canManage =
          membership?.role == 'president' || membership?.role == 'treasurer';
      final results = await Future.wait<Object>([
        canReadAnnouncements
            ? repository.announcements(clubId)
            : Future.value(const <ClubAnnouncement>[]),
        repository.polls(clubId),
        membership?.approved ?? false
            ? repository.dues(clubId)
            : Future.value(const <ClubDue>[]),
        canManage
            ? repository.memberships(clubId)
            : Future.value(const <ClubMember>[]),
      ]);
      emit(
        ClubDetailsState(
          membershipLoaded: true,
          membership: membership,
          announcements: results[0] as List<ClubAnnouncement>,
          polls: results[1] as List<ClubPoll>,
          dues: results[2] as List<ClubDue>,
          members: results[3] as List<ClubMember>,
        ),
      );
    } on ApiFailure catch (failure) {
      emit(ClubDetailsState(error: failure.message));
    }
  }

  Future<void> requestMembership(String clubId) async {
    final previous = state.membership;
    emit(
      state.copyWith(
        actionPending: true,
        membershipLoaded: true,
        membership: const ClubMembership(status: 'pending', role: 'member'),
        clearActionError: true,
      ),
    );
    try {
      final membership = await repository.requestMembership(clubId);
      emit(state.copyWith(actionPending: false, membership: membership));
    } on ApiFailure catch (failure) {
      emit(
        state.copyWith(
          actionPending: false,
          membership: previous,
          clearMembership: previous == null,
          actionError: failure.message,
        ),
      );
    }
  }

  Future<void> updateMembership(
    String clubId,
    String membershipId,
    String status, {
    String? role,
  }) async {
    emit(
      state.copyWith(
        actionPending: true,
        clearActionError: true,
        clearFieldErrors: true,
      ),
    );
    try {
      await repository.updateMembership(clubId, membershipId, status, role);
      emit(
        state.copyWith(
          members: await repository.memberships(clubId),
          actionPending: false,
        ),
      );
    } on ApiFailure catch (failure) {
      emit(
        state.copyWith(
          actionPending: false,
          actionError: failure.message,
          fieldErrors: failure.fields,
        ),
      );
    }
  }

  Future<void> createAnnouncement(
    String clubId,
    String title,
    String body,
  ) async {
    emit(
      state.copyWith(
        actionPending: true,
        clearActionError: true,
        clearFieldErrors: true,
        actionSucceeded: false,
      ),
    );
    try {
      await repository.createAnnouncement(clubId, title, body);
      emit(state.copyWith(actionPending: false, actionSucceeded: true));
      try {
        emit(
          state.copyWith(announcements: await repository.announcements(clubId)),
        );
      } on ApiFailure catch (failure) {
        emit(state.copyWith(actionError: failure.message));
      }
    } on ApiFailure catch (failure) {
      emit(
        state.copyWith(
          actionPending: false,
          actionError: failure.message,
          fieldErrors: failure.fields,
          actionSucceeded: false,
        ),
      );
    }
  }

  Future<void> createPoll(
    String clubId,
    String question,
    List<String> options,
    DateTime closesAt,
  ) async {
    emit(
      state.copyWith(
        actionPending: true,
        clearActionError: true,
        clearFieldErrors: true,
        actionSucceeded: false,
      ),
    );
    try {
      await repository.createPoll(clubId, question, options, closesAt);
      emit(state.copyWith(actionPending: false, actionSucceeded: true));
      try {
        emit(state.copyWith(polls: await repository.polls(clubId)));
      } on ApiFailure catch (failure) {
        emit(state.copyWith(actionError: failure.message));
      }
    } on ApiFailure catch (failure) {
      emit(
        state.copyWith(
          actionPending: false,
          actionError: failure.message,
          fieldErrors: failure.fields,
          actionSucceeded: false,
        ),
      );
    }
  }

  Future<void> createDue(
    String clubId,
    String title,
    int amountCents,
    DateTime dueDate,
  ) async {
    emit(
      state.copyWith(
        actionPending: true,
        clearActionError: true,
        clearFieldErrors: true,
        actionSucceeded: false,
      ),
    );
    try {
      await repository.createDue(clubId, title, amountCents, dueDate);
      emit(state.copyWith(actionPending: false, actionSucceeded: true));
      try {
        emit(state.copyWith(dues: await repository.dues(clubId)));
      } on ApiFailure catch (failure) {
        emit(state.copyWith(actionError: failure.message));
      }
    } on ApiFailure catch (failure) {
      emit(
        state.copyWith(
          actionPending: false,
          actionError: failure.message,
          fieldErrors: failure.fields,
          actionSucceeded: false,
        ),
      );
    }
  }

  Future<void> updatePayment(
    String clubId,
    String dueId,
    String userId,
    String status,
  ) async {
    emit(state.copyWith(actionPending: true, clearActionError: true));
    try {
      await repository.updatePayment(clubId, dueId, userId, status);
      emit(
        state.copyWith(
          dues: await repository.dues(clubId),
          actionPending: false,
        ),
      );
    } on ApiFailure catch (failure) {
      emit(state.copyWith(actionPending: false, actionError: failure.message));
    }
  }

  Future<void> vote(String clubId, String pollId, int optionIndex) async {
    final oldPolls = state.polls;
    final updatedPolls = oldPolls.map((poll) {
      if (poll.id != pollId) return poll;
      final options = poll.options.asMap().entries.map((entry) {
        if (entry.key != optionIndex) return entry.value;
        return ClubPollOption(
          text: entry.value.text,
          votes: entry.value.votes + 1,
        );
      }).toList();
      return ClubPoll(
        id: poll.id,
        question: poll.question,
        options: options,
        closesAt: poll.closesAt,
        myVote: optionIndex,
      );
    }).toList();
    emit(
      state.copyWith(
        polls: updatedPolls,
        actionPending: true,
        clearActionError: true,
      ),
    );
    try {
      await repository.vote(clubId, pollId, optionIndex);
      emit(state.copyWith(actionPending: false));
      try {
        emit(state.copyWith(polls: await repository.polls(clubId)));
      } on ApiFailure catch (failure) {
        emit(state.copyWith(actionError: failure.message));
      }
    } on ApiFailure catch (failure) {
      emit(
        state.copyWith(
          polls: oldPolls,
          actionPending: false,
          actionError: failure.message,
        ),
      );
    }
  }
}
