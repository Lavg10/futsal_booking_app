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

  test('pending owner is sent to the approval screen after login', () {
    expect(homeFor(pendingOwner), AppRoutes.pending);
    expect(
      resolveRedirect(
        location: AppRoutes.login,
        user: pendingOwner,
        isLoading: false,
      ),
      AppRoutes.pending,
    );
    expect(
      resolveRedirect(
        location: AppRoutes.root,
        user: pendingOwner,
        isLoading: false,
      ),
      AppRoutes.pending,
    );
  });

  test('pending owner cannot reach the owner dashboard or add ground', () {
    expect(
      resolveRedirect(
        location: AppRoutes.owner,
        user: pendingOwner,
        isLoading: false,
      ),
      AppRoutes.pending,
    );
    expect(
      resolveRedirect(
        location: AppRoutes.newGround,
        user: pendingOwner,
        isLoading: false,
      ),
      AppRoutes.pending,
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

  test('approved owner goes to the owner dashboard', () {
    const approvedOwner = AppUser(
      uid: 'owner-2',
      email: 'approved@example.com',
      displayName: 'Approved Owner',
      role: AppRole.owner,
      approvalStatus: ApprovalStatus.approved,
      createdAt: null,
    );

    expect(homeFor(approvedOwner), AppRoutes.owner);
    expect(
      resolveRedirect(
        location: AppRoutes.login,
        user: approvedOwner,
        isLoading: false,
      ),
      AppRoutes.owner,
    );
    expect(
      resolveRedirect(
        location: AppRoutes.newGround,
        user: approvedOwner,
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

  test('profile is reachable for every signed-in role', () {
    const approvedOwner = AppUser(
      uid: 'owner-2',
      email: 'approved@example.com',
      displayName: 'Approved Owner',
      role: AppRole.owner,
      approvalStatus: ApprovalStatus.approved,
      createdAt: null,
    );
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

    for (final user in [pendingOwner, approvedOwner, admin, player]) {
      expect(
        resolveRedirect(
          location: AppRoutes.profile,
          user: user,
          isLoading: false,
        ),
        isNull,
        reason: 'profile should be reachable for ${user.role}',
      );
    }
  });

  test('profile requires authentication', () {
    expect(
      resolveRedirect(
        location: AppRoutes.profile,
        user: null,
        isLoading: false,
      ),
      AppRoutes.login,
    );
  });
}
