import 'package:dio/dio.dart';

import '../../../core/api_failure.dart';
import '../domain/club_details_repository.dart';
import 'club_details_remote_data_source.dart';

class ClubDetailsRepositoryImpl implements ClubDetailsRepository {
  ClubDetailsRepositoryImpl(this.remote);

  final ClubDetailsRemoteDataSource remote;

  @override
  Future<ClubMembership?> myMembership(String clubId) =>
      _map(() => remote.myMembership(clubId));

  @override
  Future<ClubMembership> requestMembership(String clubId) =>
      _map(() => remote.requestMembership(clubId));

  @override
  Future<List<ClubMember>> memberships(String clubId) =>
      _map(() => remote.memberships(clubId));

  @override
  Future<ClubMember> updateMembership(
    String clubId,
    String membershipId,
    String status,
    String? role,
  ) => _map(() => remote.updateMembership(clubId, membershipId, status, role));

  @override
  Future<List<ClubAnnouncement>> announcements(String clubId) =>
      _map(() => remote.announcements(clubId));

  @override
  Future<ClubAnnouncement> createAnnouncement(
    String clubId,
    String title,
    String body,
  ) => _map(() => remote.createAnnouncement(clubId, title, body));

  @override
  Future<List<ClubPoll>> polls(String clubId) =>
      _map(() => remote.polls(clubId));

  @override
  Future<void> createPoll(
    String clubId,
    String question,
    List<String> options,
    DateTime closesAt,
  ) => _map(() => remote.createPoll(clubId, question, options, closesAt));

  @override
  Future<List<ClubDue>> dues(String clubId) => _map(() => remote.dues(clubId));

  @override
  Future<void> createDue(
    String clubId,
    String title,
    int amountCents,
    DateTime dueDate,
  ) => _map(() => remote.createDue(clubId, title, amountCents, dueDate));

  @override
  Future<void> updatePayment(
    String clubId,
    String dueId,
    String userId,
    String status,
  ) => _map(() => remote.updatePayment(clubId, dueId, userId, status));

  @override
  Future<void> vote(String clubId, String pollId, int optionIndex) =>
      _map(() => remote.vote(clubId, pollId, optionIndex));

  @override
  Future<void> leaveClub(String clubId) =>
      _map(() => remote.leaveClub(clubId));

  @override
  Future<void> removeMember(String clubId, String membershipId) =>
      _map(() => remote.removeMember(clubId, membershipId));

  @override
  Future<void> deleteAnnouncement(String clubId, String announcementId) =>
      _map(() => remote.deleteAnnouncement(clubId, announcementId));

  @override
  Future<void> deletePoll(String clubId, String pollId) =>
      _map(() => remote.deletePoll(clubId, pollId));

  @override
  Future<void> deleteDue(String clubId, String dueId) =>
      _map(() => remote.deleteDue(clubId, dueId));

  Future<T> _map<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}
