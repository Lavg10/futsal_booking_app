import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/geo_utils.dart';
import '../../../core/location/location_providers.dart';
import '../../../core/location/location_service.dart';
import '../../auth/providers/auth_providers.dart';
import '../../owner/data/ground_repository.dart';
import '../../owner/domain/ground.dart';

class NearbyGround {
  const NearbyGround({required this.ground, required this.distanceKm});

  final Ground ground;
  final double distanceKm;
}

final nearbyRadiusKmProvider =
    NotifierProvider<NearbyRadiusController, double>(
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
    error: (error, stack) =>
        AsyncValue<List<NearbyGround>>.error(error, stack),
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
