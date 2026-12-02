import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/geo_utils.dart';
import '../../../core/location/location_providers.dart';
import '../../../core/location/location_service.dart';
import '../../auth/providers/auth_providers.dart';
import '../../owner/data/futsal_profile_repository.dart';
import '../../owner/data/ground_repository.dart';
import '../../owner/domain/futsal_profile.dart';
import '../../owner/domain/ground.dart';

class NearbyGround {
  const NearbyGround({required this.ground, required this.distanceKm});

  final Ground ground;
  final double distanceKm;
}

class NearbyFutsal {
  const NearbyFutsal({
    required this.ownerId,
    required this.name,
    required this.phoneNumber,
    required this.address,
    required this.distanceKm,
    required this.coverImageUrl,
    required this.grounds,
  });

  final String ownerId;
  final String name;
  final String phoneNumber;
  final String address;
  final double distanceKm;
  final String? coverImageUrl;
  final List<NearbyGround> grounds;
}

final nearbyRadiusKmProvider = NotifierProvider<NearbyRadiusController, double>(
  NearbyRadiusController.new,
);

class NearbyRadiusController extends Notifier<double> {
  @override
  double build() => 5;

  void setRadius(double value) => state = value;
}

final userLocationProvider = FutureProvider<LocationCoordinates?>((ref) async {
  final user = ref.watch(currentUserProvider);
  final latitude = user?.latitude;
  final longitude = user?.longitude;
  if (latitude != null && longitude != null) {
    return LocationCoordinates(latitude: latitude, longitude: longitude);
  }
  return ref.watch(locationServiceProvider).getCurrentLocation();
});

final nearbyGroundsProvider = Provider<AsyncValue<List<NearbyGround>>>((ref) {
  final radiusKm = ref.watch(nearbyRadiusKmProvider);
  final locationAsync = ref.watch(userLocationProvider);
  final groundsAsync = ref.watch(activeGroundsProvider);

  return locationAsync.when(
    loading: () => const AsyncLoading<List<NearbyGround>>(),
    error: (error, stack) => AsyncValue<List<NearbyGround>>.error(error, stack),
    data: (location) {
      if (location == null) {
        return const AsyncData<List<NearbyGround>>([]);
      }

      return groundsAsync.when(
        loading: () => const AsyncLoading<List<NearbyGround>>(),
        error: (error, stack) =>
            AsyncValue<List<NearbyGround>>.error(error, stack),
        data: (grounds) {
          final nearby = <NearbyGround>[];
          for (final ground in grounds) {
            if (ground.latitude == 0 && ground.longitude == 0) continue;
            final distanceKm = GeoUtils.haversineDistanceKm(
              latitude1: location.latitude,
              longitude1: location.longitude,
              latitude2: ground.latitude,
              longitude2: ground.longitude,
            );
            if (distanceKm <= radiusKm) {
              nearby.add(NearbyGround(ground: ground, distanceKm: distanceKm));
            }
          }
          nearby.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
          return AsyncData<List<NearbyGround>>(nearby);
        },
      );
    },
  );
});

final nearbyFutsalsProvider = Provider<AsyncValue<List<NearbyFutsal>>>((ref) {
  final profiles = ref.watch(futsalProfilesProvider).value;
  final profilesByOwner = <String, FutsalProfile>{
    for (final profile in profiles ?? const <FutsalProfile>[])
      profile.ownerId: profile,
  };
  return ref
      .watch(nearbyGroundsProvider)
      .whenData((items) => _groupByOwner(items, profilesByOwner));
});

List<NearbyFutsal> _groupByOwner(
  List<NearbyGround> items,
  Map<String, FutsalProfile> profiles,
) {
  final grouped = <String, List<NearbyGround>>{};
  for (final item in items) {
    grouped.putIfAbsent(item.ground.ownerId, () => []).add(item);
  }

  final futsals = <NearbyFutsal>[];
  for (final entry in grouped.entries) {
    final grounds = entry.value
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    final nearest = grounds.first;
    final profile = profiles[entry.key];
    final businessName = _firstNonEmpty([
      if (profile != null) profile.businessName,
      ...grounds.map((item) => item.ground.businessName),
    ]);
    final phoneNumber = _firstNonEmpty([
      if (profile != null) profile.phoneNumber,
      ...grounds.map((item) => item.ground.phoneNumber),
    ]);
    final address = _firstNonEmpty([
      if (profile != null) profile.address,
      nearest.ground.address,
    ]);
    final coverItem = grounds.firstWhere(
      (item) => item.ground.imageUrls.isNotEmpty,
      orElse: () => nearest,
    );

    futsals.add(
      NearbyFutsal(
        ownerId: entry.key,
        name: businessName.isEmpty ? 'Futsal' : businessName,
        phoneNumber: phoneNumber,
        address: address,
        distanceKm: nearest.distanceKm,
        coverImageUrl: coverItem.ground.imageUrls.isEmpty
            ? null
            : coverItem.ground.imageUrls.first,
        grounds: grounds,
      ),
    );
  }

  futsals.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  return futsals;
}

String _firstNonEmpty(Iterable<String> values) {
  for (final value in values) {
    final trimmed = value.trim();
    if (trimmed.isNotEmpty) return trimmed;
  }
  return '';
}
