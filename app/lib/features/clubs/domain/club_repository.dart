import 'club.dart';

abstract class ClubRepository {
  Future<List<Club>?> cachedList({
    String search = '',
    String? category,
    String sort = 'name',
  });

  Future<List<Club>> list({
    String search = '',
    String? category,
    String sort = 'name',
  });

  Future<Club> create({
    required String name,
    required String description,
    required String category,
    required bool isPrivate,
  });
}
