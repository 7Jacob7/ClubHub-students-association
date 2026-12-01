class ClubMembership {
  const ClubMembership({required this.status, required this.role});

  final String status;
  final String role;

  bool get approved => status == 'approved';

  factory ClubMembership.fromJson(Map<String, dynamic> json) => ClubMembership(
    status: json['status'] as String,
    role: json['role'] as String,
  );
}

class ClubMember {
  const ClubMember({
    required this.id,
    required this.name,
    required this.email,
    required this.status,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String status;
  final String role;

  factory ClubMember.fromJson(Map<String, dynamic> json) {
    final user = Map<String, dynamic>.from(json['userId'] as Map);
    return ClubMember(
      id: json['_id'] as String,
      name: user['name'] as String,
      email: user['email'] as String,
      status: json['status'] as String,
      role: json['role'] as String,
    );
  }
}

class ClubAnnouncement {
  const ClubAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;

  factory ClubAnnouncement.fromJson(Map<String, dynamic> json) =>
      ClubAnnouncement(
        id: json['_id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class ClubPollOption {
  const ClubPollOption({required this.text, required this.votes});

  final String text;
  final int votes;

  factory ClubPollOption.fromJson(Map<String, dynamic> json) => ClubPollOption(
    text: json['text'] as String,
    votes: json['votes'] as int? ?? 0,
  );
}

class ClubPoll {
  const ClubPoll({
    required this.id,
    required this.question,
    required this.options,
    required this.closesAt,
    this.myVote,
  });

  final String id;
  final String question;
  final List<ClubPollOption> options;
  final DateTime closesAt;
  final int? myVote;

  factory ClubPoll.fromJson(Map<String, dynamic> json) => ClubPoll(
    id: json['_id'] as String,
    question: json['question'] as String,
    options: (json['options'] as List)
        .map(
          (item) =>
              ClubPollOption.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    closesAt: DateTime.parse(json['closesAt'] as String),
    myVote: json['myVote'] as int?,
  );
}

class ClubDue {
  const ClubDue({
    required this.id,
    required this.title,
    required this.amountCents,
    required this.dueDate,
    required this.payments,
  });

  final String id;
  final String title;
  final int amountCents;
  final DateTime dueDate;
  final List<ClubPayment> payments;

  factory ClubDue.fromJson(Map<String, dynamic> json) => ClubDue(
    id: json['_id'] as String,
    title: json['title'] as String,
    amountCents: json['amountCents'] as int,
    dueDate: DateTime.parse(json['dueDate'] as String),
    payments: (json['payments'] as List)
        .map(
          (item) =>
              ClubPayment.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
  );
}

class ClubPayment {
  const ClubPayment({
    required this.userId,
    required this.userName,
    required this.status,
  });

  final String userId;
  final String userName;
  final String status;

  factory ClubPayment.fromJson(Map<String, dynamic> json) {
    final user = json['userId'];
    final userId = user is Map ? user['_id'] as String? : user as String?;
    final userName = user is Map ? user['name'] as String? : null;
    return ClubPayment(
      userId: userId ?? '',
      userName: userName ?? 'Membre',
      status: json['status'] as String,
    );
  }
}

abstract class ClubDetailsRepository {
  Future<ClubMembership?> myMembership(String clubId);
  Future<ClubMembership> requestMembership(String clubId);
  Future<List<ClubMember>> memberships(String clubId);
  Future<ClubMember> updateMembership(
    String clubId,
    String membershipId,
    String status,
    String? role,
  );
  Future<List<ClubAnnouncement>> announcements(String clubId);
  Future<ClubAnnouncement> createAnnouncement(
    String clubId,
    String title,
    String body,
  );
  Future<List<ClubPoll>> polls(String clubId);
  Future<void> createPoll(
    String clubId,
    String question,
    List<String> options,
    DateTime closesAt,
  );
  Future<List<ClubDue>> dues(String clubId);
  Future<void> createDue(
    String clubId,
    String title,
    int amountCents,
    DateTime dueDate,
  );
  Future<void> updatePayment(
    String clubId,
    String dueId,
    String userId,
    String status,
  );
  Future<void> vote(String clubId, String pollId, int optionIndex);
  Future<void> leaveClub(String clubId);
  Future<void> removeMember(String clubId, String membershipId);
  Future<void> deleteAnnouncement(String clubId, String announcementId);
  Future<void> deletePoll(String clubId, String pollId);
  Future<void> deleteDue(String clubId, String dueId);
}
