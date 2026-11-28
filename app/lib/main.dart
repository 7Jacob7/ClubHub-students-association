import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/app_router.dart';
import 'core/dependency_injection.dart';
import 'features/auth/presentation/auth_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  final authCubit = getAuthCubit();
  await authCubit.restoreSession();
  runApp(ClubHubApp(authCubit: authCubit));
}

class ClubHubApp extends StatelessWidget {
  ClubHubApp({super.key, required this.authCubit})
    : appRouter = AppRouter(authCubit);

  final AuthCubit authCubit;
  final AppRouter appRouter;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: authCubit),
        BlocProvider(create: (_) => getClubListBloc()),
      ],
      child: MaterialApp.router(
        title: 'ClubHub',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF2457C5),
        ),
        routerConfig: appRouter.router,
      ),
    );
  }
}
