class AppRoutes {
  const AppRoutes._();

  static const String root = '/';
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String registerOwner = '/register/owner';
  static const String registerUser = '/register/user';
  static const String pending = '/pending';
  static const String owner = '/owner';
  static const String newGround = '/owner/grounds/new';
  static const String admin = '/admin';
  static const String user = '/user';
  static const String userBookings = '/user/bookings';
  static const String profile = '/profile';

  static const String groundDetailPath = '/owner/grounds/:id';
  static const String editGroundPath = '/owner/grounds/:id/edit';
  static const String userGroundPath = '/user/grounds/:id';
  static const String applicationDetailPath = '/admin/applications/:id';
  static const String idParameter = 'id';

  static const List<String> authRoutes = [
    login,
    register,
    registerOwner,
    registerUser,
  ];

  static String groundDetail(String groundId) => '/owner/grounds/$groundId';

  static String editGround(String groundId) => '/owner/grounds/$groundId/edit';

  static String userGround(String groundId) => '/user/grounds/$groundId';

  static String applicationDetail(String applicationId) =>
      '/admin/applications/$applicationId';
}
