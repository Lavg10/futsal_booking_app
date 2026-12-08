import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/admin/presentation/screens/owner_application_detail_screen.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/profile_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/owner/presentation/screens/ground_detail_screen.dart';
import '../../features/owner/presentation/screens/ground_editor_route.dart';
import '../../features/owner/presentation/screens/ground_editor_screen.dart';
import '../../features/owner/presentation/screens/owner_dashboard_screen.dart';
import '../../features/owner/presentation/screens/owner_pending_screen.dart';
import '../../features/user/presentation/screens/ground_booking_screen.dart';
import '../../features/user/presentation/screens/user_bookings_screen.dart';
import '../../features/user/presentation/screens/user_home_screen.dart';
import 'app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(currentUserStreamProvider);
  final user = auth.value;
  final isLoading = auth.isLoading;

  return GoRouter(
    initialLocation: AppRoutes.root,
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.registerOwner,
        builder: (_, _) => const RegisterScreen(initialTab: 1),
      ),
      GoRoute(
        path: AppRoutes.registerUser,
        builder: (_, _) => const RegisterScreen(initialTab: 0),
      ),
      GoRoute(
        path: AppRoutes.pending,
        builder: (_, _) => const OwnerPendingScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.owner,
        builder: (_, _) => const OwnerDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.newGround,
        builder: (_, _) => const GroundEditorScreen(),
      ),
      GoRoute(
        path: AppRoutes.groundDetailPath,
        builder: (_, state) => GroundDetailScreen(
          groundId: state.pathParameters[AppRoutes.idParameter]!,
        ),
      ),
      GoRoute(
        path: AppRoutes.editGroundPath,
        builder: (_, state) => GroundEditorRoute(
          groundId: state.pathParameters[AppRoutes.idParameter]!,
        ),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (_, _) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.applicationDetailPath,
        builder: (_, state) => OwnerApplicationDetailScreen(
          applicationId: state.pathParameters[AppRoutes.idParameter]!,
        ),
      ),
      GoRoute(path: AppRoutes.user, builder: (_, _) => const UserHomeScreen()),
      GoRoute(
        path: AppRoutes.userBookings,
        builder: (_, _) => const UserBookingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.userGroundPath,
        builder: (_, state) => GroundBookingScreen(
          groundId: state.pathParameters[AppRoutes.idParameter]!,
        ),
      ),
    ],
    redirect: (_, state) => resolveRedirect(
      location: state.matchedLocation,
      user: user,
      isLoading: isLoading,
    ),
  );
});

String? resolveRedirect({
  required String location,
  required AppUser? user,
  required bool isLoading,
}) {
  if (isLoading) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  if (user == null) {
    return AppRoutes.authRoutes.contains(location) ? null : AppRoutes.login;
  }

  final home = homeFor(user);
  if (location == AppRoutes.root || location == AppRoutes.splash) {
    return home;
  }
  if (AppRoutes.authRoutes.contains(location)) return home;

  if (location == AppRoutes.profile) return null;

  if (user.isAdmin) {
    return location.startsWith(AppRoutes.admin) ? null : home;
  }
  if (user.role == AppRole.owner) {
    if (!user.isApprovedOwner) {
      return location == AppRoutes.pending ? null : AppRoutes.pending;
    }
    return location.startsWith(AppRoutes.owner) ? null : home;
  }
  return location == AppRoutes.user || location.startsWith('${AppRoutes.user}/')
      ? null
      : home;
}

String homeFor(AppUser user) {
  if (user.isAdmin) return AppRoutes.admin;
  if (user.role == AppRole.owner) {
    return user.isApprovedOwner ? AppRoutes.owner : AppRoutes.pending;
  }
  return AppRoutes.user;
}
