import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/app_user.dart';

class OwnerNotApprovedException implements Exception {
  const OwnerNotApprovedException();

  String get message =>
      'Your owner account is waiting for admin approval. Please try again once approved.';

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(AppConstants.usersCollection);

  Stream<AppUser?> watchCurrentUser() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value(null);
      return _users.doc(user.uid).snapshots().map((snapshot) {
        if (!snapshot.exists) {
          return AppUser(
            uid: user.uid,
            email: user.email ?? '',
            displayName: user.displayName ?? '',
            role: AppRole.user,
            approvalStatus: ApprovalStatus.none,
            createdAt: null,
          );
        }
        return AppUser.fromFirestore(snapshot);
      });
    });
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) throw StateError('Sign in failed');

    final snapshot = await _users.doc(user.uid).get();
    if (!snapshot.exists) {
      final appUser = AppUser(
        uid: user.uid,
        email: user.email ?? email.trim(),
        displayName: user.displayName ?? '',
        role: AppRole.user,
        approvalStatus: ApprovalStatus.none,
        createdAt: DateTime.now(),
      );
      await _users.doc(user.uid).set({
        ...appUser.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return appUser;
    }

    final appUser = AppUser.fromFirestore(snapshot);
    final blockedPendingOwner = appUser.role == AppRole.owner &&
        !appUser.isApprovedOwner &&
        appUser.approvalStatus != ApprovalStatus.rejected;
    if (blockedPendingOwner) {
      await _auth.signOut();
      throw const OwnerNotApprovedException();
    }
    return appUser;
  }

  Future<void> registerUser({
    required String name,
    required String email,
    required String password,
    String phoneNumber = '',
    double? latitude,
    double? longitude,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) throw StateError('Account creation failed');

    try {
      await user.updateDisplayName(name.trim());
      await _users.doc(user.uid).set({
        ...AppUser(
          uid: user.uid,
          email: user.email ?? email.trim(),
          displayName: name.trim(),
          role: AppRole.user,
          approvalStatus: ApprovalStatus.none,
          phoneNumber: phoneNumber.trim(),
          latitude: latitude,
          longitude: longitude,
          createdAt: DateTime.now(),
        ).toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      await user.delete();
      rethrow;
    }
  }

  Future<void> updateProfile({
    required String uid,
    required String displayName,
    required String phoneNumber,
    double? latitude,
    double? longitude,
  }) async {
    await _users.doc(uid).update({
      'displayName': displayName.trim(),
      'phoneNumber': phoneNumber.trim(),
      'latitude': latitude,
      'longitude': longitude,
    });
    try {
      await _auth.currentUser?.updateDisplayName(displayName.trim());
    } catch (_) {}
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> deleteCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.delete();
    try {
      await _users.doc(user.uid).delete();
    } catch (_) {}
  }
}
