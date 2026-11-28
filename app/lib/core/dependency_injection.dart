import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../features/auth/data/auth_remote_data_source.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/presentation/auth_cubit.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/clubs/data/club_remote_data_source.dart';
import '../features/clubs/data/club_repository_impl.dart';
import '../features/clubs/data/club_details_remote_data_source.dart';
import '../features/clubs/data/club_details_repository_impl.dart';
import '../features/clubs/domain/club_details_repository.dart';
import '../features/clubs/domain/club_repository.dart';
import '../features/clubs/presentation/club_list_bloc.dart';
import '../features/clubs/presentation/club_details_cubit.dart';
import '../features/clubs/presentation/club_create_cubit.dart';
import 'dio_client.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  if (getIt.isRegistered<DioClient>()) return;
  const storage = FlutterSecureStorage();
  getIt.registerLazySingleton<DioClient>(() => DioClient(storage));
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSource(getIt<DioClient>()),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(getIt<AuthRemoteDataSource>(), storage),
  );
  getIt.registerLazySingleton<ClubRepository>(
    () => ClubRepositoryImpl(ClubRemoteDataSource(getIt<DioClient>())),
  );
  getIt.registerLazySingleton<ClubDetailsRepository>(
    () => ClubDetailsRepositoryImpl(
      ClubDetailsRemoteDataSource(getIt<DioClient>()),
    ),
  );
  getIt.registerLazySingleton<AuthCubit>(
    () => AuthCubit(getIt<AuthRepository>()),
  );
  getIt.registerFactory<ClubListBloc>(
    () => ClubListBloc(getIt<ClubRepository>()),
  );
  getIt.registerFactory<ClubDetailsCubit>(
    () => ClubDetailsCubit(getIt<ClubDetailsRepository>()),
  );
  getIt.registerFactory<ClubCreateCubit>(
    () => ClubCreateCubit(getIt<ClubRepository>()),
  );
}

AuthCubit getAuthCubit() => getIt<AuthCubit>();
ClubListBloc getClubListBloc() => getIt<ClubListBloc>();
ClubDetailsCubit getClubDetailsCubit() => getIt<ClubDetailsCubit>();
ClubCreateCubit getClubCreateCubit() => getIt<ClubCreateCubit>();
