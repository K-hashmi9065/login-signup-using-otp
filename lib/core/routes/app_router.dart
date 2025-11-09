import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/persentation/screens/home_screen.dart';
import '../../auth/persentation/screens/login_screen.dart';
import '../../auth/persentation/screens/otp_screen.dart';
import '../../auth/persentation/provider/auth_provider.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final routerNotifier = GoRouterRefreshStream(authState);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isAuthenticated = authState.valueOrNull != null;
      final isLoginRoute = state.matchedLocation == '/login';
      final isOtpRoute = state.matchedLocation == '/otp';
      final isHomeRoute = state.matchedLocation == '/home';

      // If authenticated and trying to access login, redirect to home
      if (isAuthenticated && isLoginRoute) {
        return '/home';
      }

      // If not authenticated and trying to access home, redirect to login
      if (!isAuthenticated && isHomeRoute) {
        return '/login';
      }

      // Allow OTP route only if verification ID exists
      if (isOtpRoute && !isAuthenticated) {
        final verificationId = ref.read(verificationIdProvider);
        if (verificationId == null) {
          return '/login';
        }
      }

      return null; // No redirect needed
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/otp', builder: (context, state) => const OTPScreen()),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    ],
    refreshListenable: routerNotifier,
  );
});

// Helper class to make StreamProvider work as Listenable
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(AsyncValue<dynamic> stream) {
    stream.whenData((_) => notifyListeners());
  }
}
