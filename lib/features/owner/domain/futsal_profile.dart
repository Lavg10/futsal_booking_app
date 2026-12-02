import 'package:cloud_firestore/cloud_firestore.dart';

import 'owner_application.dart';

class FutsalProfile {
  const FutsalProfile({
    required this.ownerId,
    required this.ownerName,
    required this.businessName,
    required this.phoneNumber,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String ownerId;
  final String ownerName;
  final String businessName;
  final String phoneNumber;
  final String address;
  final double latitude;
  final double longitude;

  factory FutsalProfile.fromApplication(OwnerApplication application) {
    return FutsalProfile(
      ownerId: application.uid,
      ownerName: application.ownerName,
      businessName: application.businessName,
      phoneNumber: application.phoneNumber,
      address: application.address,
      latitude: application.latitude,
      longitude: application.longitude,
    );
  }

  factory FutsalProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return FutsalProfile(
      ownerId: doc.id,
      ownerName: data['ownerName'] as String? ?? '',
      businessName: data['businessName'] as String? ?? '',
      phoneNumber: data['phoneNumber'] as String? ?? '',
      address: data['address'] as String? ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'ownerName': ownerName,
    'businessName': businessName,
    'phoneNumber': phoneNumber,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
  };
}
