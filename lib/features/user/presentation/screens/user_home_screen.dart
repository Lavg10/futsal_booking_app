import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/location/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../owner/data/ground_repository.dart';
import '../../providers/nearby_providers.dart';

class UserHomeScreen extends ConsumerWidget {
  const UserHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final firstName = user?.displayName.trim().split(' ').first;
    final radius = ref.watch(nearbyRadiusKmProvider);
    final locationAsync = ref.watch(userLocationProvider);
    final nearbyAsync = ref.watch(nearbyGroundsProvider);
    final count = nearbyAsync.value?.length;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(activeGroundsProvider);
            ref.invalidate(userLocationProvider);
            try {
              await ref.read(userLocationProvider.future);
            } catch (_) {}
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              _Header(
                name: firstName?.isEmpty ?? true ? 'player' : firstName!,
                onSignOut: () =>
                    ref.read(authRepositoryProvider).signOut(),
              ),
              const SizedBox(height: 18),
              _LocationCard(
                locationAsync: locationAsync,
                radiusKm: radius,
                onRefresh: () => ref.invalidate(userLocationProvider),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Nearby grounds',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (count != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$count found',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _RadiusSelector(
                selectedKm: radius,
                onChanged: (value) => ref
                    .read(nearbyRadiusKmProvider.notifier)
                    .setRadius(value),
              ),
              const SizedBox(height: 16),
              _NearbyContent(
                locationAsync: locationAsync,
                nearbyAsync: nearbyAsync,
                radiusKm: radius,
                onRefreshLocation: () =>
                    ref.invalidate(userLocationProvider),
                onRefreshGrounds: () => ref.invalidate(activeGroundsProvider),
                onWidenRadius: () =>
                    ref.read(nearbyRadiusKmProvider.notifier).setRadius(10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.onSignOut});

  final String name;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.sports_soccer, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Text(
                'Find a court near you',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onSignOut,
          icon: const Icon(Icons.logout_outlined),
          tooltip: 'Sign out',
        ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.locationAsync,
    required this.radiusKm,
    required this.onRefresh,
  });

  final AsyncValue<LocationCoordinates?> locationAsync;
  final double radiusKm;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final location = locationAsync.value;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26004734),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(14),
            ),
            child: locationAsync.isLoading
                ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.accent,
                    ),
                  )
                : const Icon(
                    Icons.my_location_rounded,
                    color: AppColors.accent,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your location',
                  style: TextStyle(
                    color: Color(0xB3EAF6F0),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _locationTitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  location == null
                      ? 'Location needed for nearby results'
                      : 'Searching within ${radiusKm.toInt()} km',
                  style: const TextStyle(
                    color: Color(0xB3EAF6F0),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh location',
          ),
        ],
      ),
    );
  }

  String _locationTitle() {
    final location = locationAsync.value;
    if (locationAsync.isLoading) return 'Finding your location...';
    if (locationAsync.hasError) return 'Location unavailable';
    if (location == null) return 'Location is off';
    final name = location.name;
    if (name != null && name.isNotEmpty) return name;
    return '${location.latitude.toStringAsFixed(4)}, '
        '${location.longitude.toStringAsFixed(4)}';
  }
}

class _RadiusSelector extends StatelessWidget {
  const _RadiusSelector({required this.selectedKm, required this.onChanged});

  static const _options = [3.0, 5.0, 10.0];

  final double selectedKm;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final option in _options)
          _RadiusChip(
            label: '${option.toInt()} km',
            selected: selectedKm == option,
            onTap: () => onChanged(option),
          ),
      ],
    );
  }
}

class _RadiusChip extends StatelessWidget {
  const _RadiusChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceBright,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.line,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _NearbyContent extends StatelessWidget {
  const _NearbyContent({
    required this.locationAsync,
    required this.nearbyAsync,
    required this.radiusKm,
    required this.onRefreshLocation,
    required this.onRefreshGrounds,
    required this.onWidenRadius,
  });

  final AsyncValue<LocationCoordinates?> locationAsync;
  final AsyncValue<List<NearbyGround>> nearbyAsync;
  final double radiusKm;
  final VoidCallback onRefreshLocation;
  final VoidCallback onRefreshGrounds;
  final VoidCallback onWidenRadius;

  @override
  Widget build(BuildContext context) {
    if (locationAsync.isLoading) {
      return const _LoadingCard(label: 'Finding grounds around you...');
    }
    if (locationAsync.hasError) {
      return _MessageCard(
        icon: Icons.location_off_outlined,
        title: 'Could not get your location',
        message: '${locationAsync.error}',
        actionLabel: 'Try again',
        onAction: onRefreshLocation,
      );
    }
    if (locationAsync.value == null) {
      return _MessageCard(
        icon: Icons.location_off_outlined,
        title: 'Turn on location',
        message:
            'Allow location access so we can show futsal grounds within '
            '${radiusKm.toInt()} km of you.',
        actionLabel: 'Use my location',
        onAction: onRefreshLocation,
      );
    }

    return nearbyAsync.when(
      loading: () => const _LoadingCard(label: 'Loading nearby grounds...'),
      error: (error, stack) => _MessageCard(
        icon: Icons.wifi_off_rounded,
        title: 'Could not load grounds',
        message: '$error',
        actionLabel: 'Retry',
        onAction: onRefreshGrounds,
      ),
      data: (items) {
        if (items.isEmpty) {
          return _MessageCard(
            icon: Icons.scatter_plot_outlined,
            title: 'No grounds within ${radiusKm.toInt()} km',
            message:
                'There are no active futsal grounds close to your saved '
                'location yet.',
            actionLabel: radiusKm < 10 ? 'Expand search to 10 km' : null,
            onAction: radiusKm < 10 ? onWidenRadius : null,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _NearbyGroundCard(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 14),
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Container(
            height: 72,
            width: 72,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            AppButton(
              label: actionLabel!,
              expanded: false,
              icon: Icons.refresh,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class _NearbyGroundCard extends StatelessWidget {
  const _NearbyGroundCard({required this.item});

  final NearbyGround item;

  @override
  Widget build(BuildContext context) {
    final ground = item.ground;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showDetails(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 155,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (ground.imageUrls.isEmpty)
                    const _CoverPlaceholder()
                  else
                    Image.network(
                      ground.imageUrls.first,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _CoverPlaceholder(),
                    ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceBright,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.near_me_rounded,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formatDistance(item.distanceKm),
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark.withAlpha(220),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Base ${ground.basePrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ground.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ground.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Tag(
                        icon: Icons.schedule,
                        label: '${ground.slots.length} slots',
                      ),
                      if (ground.amenities.isNotEmpty)
                        _Tag(
                          icon: Icons.check_circle_outline,
                          label: '${ground.amenities.length} amenities',
                        ),
                      const _Tag(
                        icon: Icons.lock_open_rounded,
                        label: 'Open now',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _GroundDetailsSheet(item: item),
    );
  }
}

class _GroundDetailsSheet extends StatelessWidget {
  const _GroundDetailsSheet({required this.item});

  final NearbyGround item;

  @override
  Widget build(BuildContext context) {
    final ground = item.ground;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: ground.imageUrls.isEmpty
                      ? const _CoverPlaceholder()
                      : Image.network(
                          ground.imageUrls.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const _CoverPlaceholder(),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                ground.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.near_me_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${formatDistance(item.distanceKm)} away',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                ground.address,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              if (ground.description.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(ground.description),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _DetailStat(
                      icon: Icons.currency_exchange,
                      label: 'Base price',
                      value: ground.basePrice.toStringAsFixed(0),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DetailStat(
                      icon: Icons.schedule,
                      label: 'Slots',
                      value: '${ground.slots.length}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DetailStat(
                      icon: Icons.group_outlined,
                      label: 'Amenities',
                      value: '${ground.amenities.length}',
                    ),
                  ),
                ],
              ),
              if (ground.amenities.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'Amenities',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final amenity in ground.amenities)
                      Chip(
                        label: Text(amenity),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryLight, Color(0xFFEAF6F0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.sports_soccer,
          size: 44,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

String formatDistance(double distanceKm) {
  if (distanceKm < 1) {
    return '${(distanceKm * 1000).round()} m';
  }
  return '${distanceKm.toStringAsFixed(1)} km';
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primaryDark, AppColors.primary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.accent,
                  child: Icon(
                    Icons.sports_soccer,
                    size: 46,
                    color: AppColors.primaryDark,
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'Futsal',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: AppColors.surfaceBright,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Find your court. Play your game.',
                  style: TextStyle(color: AppColors.textOnDark),
                ),
                SizedBox(height: 48),
                CircularProgressIndicator(color: AppColors.accent),
                SizedBox(height: 16),
                Text(
                  'Getting things ready...',
                  style: TextStyle(color: AppColors.textOnDark, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
