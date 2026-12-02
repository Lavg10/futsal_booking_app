import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/futsal_profile.dart';

class FutsalProfileRepository {
  const FutsalProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _futsals =>
      _firestore.collection(AppConstants.futsalsCollection);

  Stream<List<FutsalProfile>> watchProfiles() {
    return _futsals.snapshots().map(
      (snapshot) => snapshot.docs.map(FutsalProfile.fromFirestore).toList(),
    );
  }

  Future<void> saveProfile(FutsalProfile profile) {
    return _futsals
        .doc(profile.ownerId)
        .set(profile.toMap(), SetOptions(merge: true));
  }
}

final futsalProfileRepositoryProvider = Provider<FutsalProfileRepository>((
  ref,
) {
  return FutsalProfileRepository(FirebaseFirestore.instance);
});

final futsalProfilesProvider = StreamProvider<List<FutsalProfile>>((ref) {
  return ref.watch(futsalProfileRepositoryProvider).watchProfiles();
});
