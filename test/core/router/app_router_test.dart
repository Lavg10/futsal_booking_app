import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/core/router/app_router.dart';
import 'package:futsal_app/core/router/app_routes.dart';
import 'package:futsal_app/features/auth/domain/app_user.dart';

void main() {
  const pendingOwner = AppUser(
    uid: 'owner-1',
    email: 'owner@example.com',
    displayName: 'Owner',
    role: AppRole.owner,
    approvalStatus: ApprovalStatus.pending,
    createdAt: null,
  );

  test('pending owner goes to the owner dashboard after login', () {
    expect(homeFor(pendingOwner), AppRoutes.owner);
    expect(
      resolveRedirect(
        location: AppRoutes.login,
        user: pendingOwner,
        isLoading: false,
      ),
      AppRoutes.owner,
    );
    expect(
      resolveRedirect(
        location: AppRoutes.root,
        user: pendingOwner,
        isLoading: false,
      ),
      AppRoutes.owner,
    );
  });

  test('pending screen stays reachable for the registration flow', () {
    expect(
      resolveRedirect(
        location: AppRoutes.pending,
        user: pendingOwner,
        isLoading: false,
      ),
      isNull,
    );
  });

  test('admin and player roles keep their own homes', () {
    const admin = AppUser(
      uid: 'admin-1',
      email: 'admin@example.com',
      displayName: 'Admin',
      role: AppRole.admin,
      approvalStatus: ApprovalStatus.approved,
      createdAt: null,
    );
    const player = AppUser(
      uid: 'user-1',
      email: 'user@example.com',
      displayName: 'Player',
      role: AppRole.user,
      approvalStatus: ApprovalStatus.none,
      createdAt: null,
    );

    expect(homeFor(admin), AppRoutes.admin);
    expect(homeFor(player), AppRoutes.user);
  });
}
