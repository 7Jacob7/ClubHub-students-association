import 'package:dio/dio.dart';

import '../../../core/api_failure.dart';
import '../domain/club.dart';
import '../domain/club_repository.dart';
import 'club_remote_data_source.dart';

class ClubRepositoryImpl implements ClubRepository {
  ClubRepositoryImpl(this.remote);

  final ClubRemoteDataSource remote;

  @override
  Future<List<Club>?> cachedList({
    String search = '',
    String? category,
    String sort = 'name',
  }) => remote.cachedList(search: search, category: category, sort: sort);

  @override
  Future<List<Club>> list({
    String search = '',
    String? category,
    String sort = 'name',
  }) async {
    try {
      return await remote.list(search: search, category: category, sort: sort);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Club> create({
    required String name,
    required String description,
    required String category,
    required bool isPrivate,
  }) async {
    try {
      return await remote.create(
        name: name,
        description: description,
        category: category,
        isPrivate: isPrivate,
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}
