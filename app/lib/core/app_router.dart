import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/auth_cubit.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/clubs/domain/club.dart';
import '../features/clubs/presentation/club_detail_screen.dart';
import '../features/clubs/presentation/create_club_screen.dart';
import '../features/clubs/presentation/clubs_screen.dart';

class AppRouter {
  AppRouter(this.authCubit) {
    _refresh = _AuthRefreshListenable(authCubit);
    router = GoRouter(
      initialLocation: '/',
      refreshListenable: _refresh,
      redirect: (context, state) {
        final isAuthPage =
            state.matchedLocation == '/login' ||
            state.matchedLocation == '/register';
        final authenticated =
            authCubit.state.status == AuthStatus.authenticated;
        if (authCubit.state.status == AuthStatus.unknown) return null;
        if (!authenticated && !isAuthPage) {
          return Uri(
            path: '/login',
            queryParameters: {'from': state.uri.toString()},
          ).toString();
        }
        if (authenticated && isAuthPage) {
          final destination = state.uri.queryParameters['from'];
          return destination != null && destination.startsWith('/')
              ? destination
              : '/';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, state) => const LoginScreen()),
        GoRoute(
          path: '/register',
          builder: (_, state) => const LoginScreen(registerMode: true),
        ),
        GoRoute(path: '/', builder: (_, state) => const ClubsScreen()),
        GoRoute(
          path: '/clubs/new',
          builder: (_, state) => const CreateClubScreen(),
        ),
        GoRoute(
          path: '/clubs/:clubId',
          builder: (_, state) => ClubDetailScreen(
            clubId: state.pathParameters['clubId']!,
            club: state.extra is Club ? state.extra as Club : null,
          ),
        ),
      ],
    );
  }

  final AuthCubit authCubit;
  late final _AuthRefreshListenable _refresh;
  late final GoRouter router;

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(AuthCubit cubit) {
    _subscription = cubit.stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
