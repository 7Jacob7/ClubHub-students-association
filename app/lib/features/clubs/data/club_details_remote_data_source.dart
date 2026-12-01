import '../../../core/dio_client.dart';
import '../domain/club_details_repository.dart';

class ClubDetailsRemoteDataSource implements ClubDetailsRepository {
  ClubDetailsRemoteDataSource(this.client);

  final DioClient client;

  Future<List<Map<String, dynamic>>> _list(String path) async {
    final response = await client.dio.get(path);
    return (response.data['data'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  @override
  Future<ClubMembership?> myMembership(String clubId) async {
    final response = await client.dio.get(
      '/api/v1/clubs/$clubId/memberships/me',
    );
    final data = response.data['data'];
    if (data == null) return null;
    return ClubMembership.fromJson(Map<String, dynamic>.from(data as Map));
  }

  @override
  Future<ClubMembership> requestMembership(String clubId) async {
    final response = await client.dio.post('/api/v1/clubs/$clubId/memberships');
    return ClubMembership.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }

  @override
  Future<List<ClubMember>> memberships(String clubId) async {
    final items = await _list(
      '/api/v1/clubs/$clubId/memberships?page=1&limit=50',
    );
    return items.map(ClubMember.fromJson).toList();
  }

  @override
  Future<ClubMember> updateMembership(
    String clubId,
    String membershipId,
    String status,
    String? role,
  ) async {
    final response = await client.dio.patch(
      '/api/v1/clubs/$clubId/memberships/$membershipId',
      data: {'status': status, 'role': ?role},
    );
    return ClubMember.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }

  @override
  Future<List<ClubAnnouncement>> announcements(String clubId) async {
    final items = await _list(
      '/api/v1/clubs/$clubId/announcements?page=1&limit=50',
    );
    return items.map(ClubAnnouncement.fromJson).toList();
  }

  @override
  Future<ClubAnnouncement> createAnnouncement(
    String clubId,
    String title,
    String body,
  ) async {
    final response = await client.dio.post(
      '/api/v1/clubs/$clubId/announcements',
      data: {'title': title, 'body': body},
    );
    return ClubAnnouncement.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }

  @override
  Future<List<ClubPoll>> polls(String clubId) async {
    final items = await _list('/api/v1/clubs/$clubId/polls?page=1&limit=50');
    return items.map(ClubPoll.fromJson).toList();
  }

  @override
  Future<void> createPoll(
    String clubId,
    String question,
    List<String> options,
    DateTime closesAt,
  ) async {
    await client.dio.post(
      '/api/v1/clubs/$clubId/polls',
      data: {
        'question': question,
        'options': options,
        'closesAt': closesAt.toUtc().toIso8601String(),
      },
    );
  }

  @override
  Future<List<ClubDue>> dues(String clubId) async {
    final items = await _list('/api/v1/clubs/$clubId/dues?page=1&limit=50');
    return items
        .where((item) => (item['payments'] as List).isNotEmpty)
        .map(ClubDue.fromJson)
        .toList();
  }

  @override
  Future<void> createDue(
    String clubId,
    String title,
    int amountCents,
    DateTime dueDate,
  ) async {
    await client.dio.post(
      '/api/v1/clubs/$clubId/dues',
      data: {
        'title': title,
        'amountCents': amountCents,
        'dueDate': dueDate.toUtc().toIso8601String(),
      },
    );
  }

  @override
  Future<void> updatePayment(
    String clubId,
    String dueId,
    String userId,
    String status,
  ) async {
    await client.dio.patch(
      '/api/v1/clubs/$clubId/dues/$dueId/payments/$userId',
      data: {'status': status},
    );
  }

  @override
  Future<void> vote(String clubId, String pollId, int optionIndex) async {
    await client.dio.post(
      '/api/v1/clubs/$clubId/polls/$pollId/votes',
      data: {'optionIndex': optionIndex},
    );
  }

  @override
  Future<void> leaveClub(String clubId) async {
    await client.dio.delete('/api/v1/clubs/$clubId/memberships/me');
  }

  @override
  Future<void> removeMember(String clubId, String membershipId) async {
    await client.dio.delete(
      '/api/v1/clubs/$clubId/memberships/$membershipId',
    );
  }

  @override
  Future<void> deleteAnnouncement(
    String clubId,
    String announcementId,
  ) async {
    await client.dio.delete(
      '/api/v1/clubs/$clubId/announcements/$announcementId',
    );
  }

  @override
  Future<void> deletePoll(String clubId, String pollId) async {
    await client.dio.delete('/api/v1/clubs/$clubId/polls/$pollId');
  }

  @override
  Future<void> deleteDue(String clubId, String dueId) async {
    await client.dio.delete('/api/v1/clubs/$clubId/dues/$dueId');
  }
}
