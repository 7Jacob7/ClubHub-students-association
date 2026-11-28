import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/dio_client.dart';
import '../domain/club.dart';

class ClubRemoteDataSource {
  ClubRemoteDataSource(this.client);

  final DioClient client;

  String _cacheKey(String search, String? category, String sort) =>
      'club-directory:${jsonEncode([search.trim(), category ?? '', sort])}';

  Future<List<Club>?> cachedList({
    String search = '',
    String? category,
    String sort = 'name',
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final payload = preferences.getString(_cacheKey(search, category, sort));
    if (payload == null) return null;
    final decoded = jsonDecode(payload);
    if (decoded is! List) {
      throw const FormatException('Cached club directory is malformed.');
    }
    return decoded
        .map((item) => Club.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<Club>> list({
    String search = '',
    String? category,
    String sort = 'name',
  }) async {
    final response = await client.dio.get(
      '/api/v1/clubs',
      queryParameters: {
        'page': 1,
        'limit': 50,
        'sort': sort,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
    final items = response.data['data'] as List;
    final clubs = items
        .map((item) => Club.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _cacheKey(search, category, sort),
      jsonEncode(clubs.map((club) => club.toJson()).toList()),
    );
    return clubs;
  }

  Future<Club> create({
    required String name,
    required String description,
    required String category,
    required bool isPrivate,
  }) async {
    final response = await client.dio.post(
      '/api/v1/clubs',
      data: {
        'name': name,
        'description': description,
        'category': category,
        'isPrivate': isPrivate,
      },
    );
    return Club.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }
}
