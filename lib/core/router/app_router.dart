import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/app_lock_controller.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/presentation/account_profile_screen.dart';
import '../../features/auth/presentation/active_devices_screen.dart';
import '../../features/auth/presentation/app_lock_screen.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/check_email_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/home_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const register = '/register';
  static const checkEmail = '/check-email';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const lock = '/lock';
  static const home = '/home';
  static const changePassword = '/change-password';
  static const profile = '/profile';
  static const devices = '/devices';
}

const _publicPaths = {
  Routes.signIn,
  Routes.register,
  Routes.checkEmail,
  Routes.verifyEmail,
  Routes.forgotPassword,
  Routes.resetPassword,
};

/// Decides which screen shows: logged out, locked, or logged in.
String? redirectFor({
  required AuthState auth,
  required AppLockState lock,
  required String path,
}) {
  switch (auth.status) {
    case AuthStatus.restoring:
      return path == Routes.splash ? null : Routes.splash;
    case AuthStatus.unauthenticated:
      return _publicPaths.contains(path) ? null : Routes.signIn;
    case AuthStatus.authenticated:
      if (lock.locked) return path == Routes.lock ? null : Routes.lock;
      // The email link may be opened while signed in.
      if (path == Routes.verifyEmail) return null;
      if (path == Routes.splash ||
          path == Routes.lock ||
          _publicPaths.contains(path)) {
        return Routes.home;
      }
      return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  // Only what the redirect depends on: refreshing on every profile edit would
  // rebuild the page stack and break Back.
  ref.listen(
    authControllerProvider.select((s) => s.status),
    (_, _) => refresh.value++,
  );
  ref.listen(
    appLockControllerProvider.select((s) => s.locked),
    (_, _) => refresh.value++,
  );
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(
      auth: ref.read(authControllerProvider),
      lock: ref.read(appLockControllerProvider),
      path: state.uri.path,
    ),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: Routes.checkEmail,
        builder: (_, s) => CheckEmailScreen(
          email: s.uri.queryParameters['email'] ?? '',
          token: s.uri.queryParameters['token'] ?? '',
        ),
      ),
      GoRoute(
        path: Routes.verifyEmail,
        builder: (_, s) =>
            VerifyEmailScreen(token: s.uri.queryParameters['token'] ?? ''),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: Routes.resetPassword,
        builder: (_, s) =>
            ResetPasswordScreen(email: s.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(path: Routes.lock, builder: (_, _) => const AppLockScreen()),
      GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: Routes.changePassword,
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: Routes.profile,
        builder: (_, _) => const AccountProfileScreen(),
      ),
      GoRoute(
        path: Routes.devices,
        builder: (_, _) => const ActiveDevicesScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
