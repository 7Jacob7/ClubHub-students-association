import 'package:dio/dio.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.message, {this.statusCode, this.fields = const {}});

  final String message;
  final int? statusCode;
  final Map<String, String> fields;

  factory ApiFailure.fromDio(DioException exception) {
    final payload = exception.response?.data;
    if (payload is Map && payload['error'] is Map) {
      final error = payload['error'] as Map;
      final fields = error['fields'];
      return ApiFailure(
        error['message'] is String
            ? error['message'] as String
            : 'Une erreur est survenue.',
        statusCode: exception.response?.statusCode,
        fields: fields is Map
            ? fields.map(
                (key, value) => MapEntry(key.toString(), value.toString()),
              )
            : const {},
      );
    }
    return ApiFailure(
      exception.response?.statusCode == null
          ? 'Connexion au serveur impossible.'
          : 'La requête n’a pas pu être traitée.',
      statusCode: exception.response?.statusCode,
    );
  }

  @override
  String toString() => message;
}

T mapDioFailure<T>(T Function() operation) {
  try {
    return operation();
  } on DioException catch (error) {
    throw ApiFailure.fromDio(error);
  }
}
