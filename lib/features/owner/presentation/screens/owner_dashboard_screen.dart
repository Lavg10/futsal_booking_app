import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/utils/logout_dialog.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../booking/data/booking_repository.dart';
import '../../../booking/domain/booking.dart';
import '../../data/ground_repository.dart';
import '../../domain/ground.dart';
import '../../domain/pricing_calculator.dart';
import '../../providers/owner_providers.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen> {
  static const _titles = ['Dashboard', 'Grounds', 'Bookings'];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final grounds = ref.watch(myGroundsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
            tooltip: 'My profile',
          ),
          IconButton(
            onPressed: () => confirmAndSignOut(
              context,
              onConfirm: () => ref.read(authRepositoryProvider).signOut(),
            ),
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'Sign out',
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.newGround),
              icon: const Icon(Icons.add),
              label: const Text('Add ground'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_soccer_outlined),
            selectedIcon: Icon(Icons.sports_soccer),
            label: 'Grounds',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Bookings',
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _OwnerHomeTab(
            grounds: grounds,
            onOpenGrounds: () => setState(() => _selectedIndex = 1),
            onOpenBookings: () => setState(() => _selectedIndex = 2),
            onAddGround: () => context.push(AppRoutes.newGround),
          ),
          _GroundsTab(grounds: grounds),
          const _BookingsTab(),
        ],
      ),
    );
  }
}

class _OwnerHomeTab extends ConsumerWidget {
  const _OwnerHomeTab({
    required this.grounds,
    required this.onOpenGrounds,
    required this.onOpenBookings,
    required this.onAddGround,
  });

  final AsyncValue<List<Ground>> grounds;
  final VoidCallback onOpenGrounds;
  final VoidCallback onOpenBookings;
  final VoidCallback onAddGround;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName = ref
        .watch(currentUserProvider)
        ?.displayName
        .trim()
        .split(' ')
        .first;
    final items = grounds.value ?? const <Ground>[];
    final activeCount = items.where((ground) => ground.isActive).length;
    final pausedCount = items.length - activeCount;
    final recent = items.take(3).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          _DashboardHero(
            firstName: firstName == null || firstName.isEmpty
                ? 'Owner'
                : firstName,
            total: items.length,
            active: activeCount,
          ),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'Overview'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.sports_soccer_outlined,
                  label: 'Grounds',
                  value: '${items.length}',
                  tint: AppColors.primary,
                  tone: AppColors.primaryLight,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  icon: Icons.bolt_rounded,
                  label: 'Active',
                  value: '$activeCount',
                  tint: AppColors.success,
                  tone: AppColors.successTint,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  icon: Icons.pause_circle_outline,
                  label: 'Paused',
                  value: '$pausedCount',
                  tint: AppColors.warning,
                  tone: AppColors.warningTint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'Quick actions'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.add_business_outlined,
                  label: 'Add ground',
                  tint: AppColors.primaryLight,
                  iconColor: AppColors.primary,
                  onTap: onAddGround,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  icon: Icons.sports_soccer_outlined,
                  label: 'My grounds',
                  tint: AppColors.infoTint,
                  iconColor: AppColors.info,
                  onTap: onOpenGrounds,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickAction(
                  icon: Icons.event_note_outlined,
                  label: 'Bookings',
                  tint: AppColors.warningTint,
                  iconColor: AppColors.warning,
                  onTap: onOpenBookings,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _SectionHeader(
            title: 'Recent grounds',
            action: items.isEmpty
                ? null
                : TextButton(
                    onPressed: onOpenGrounds,
                    child: const Text('View all'),
                  ),
          ),
          const SizedBox(height: 10),
          if (recent.isEmpty)
            _RecentGroundsEmpty(onAddGround: onAddGround)
          else
            for (final ground in recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RecentGroundTile(
                  ground: ground,
                  onTap: () => context.push(AppRoutes.groundDetail(ground.id)),
                ),
              ),
        ],
      ),
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.firstName,
    required this.total,
    required this.active,
  });

  final String firstName;
  final int total;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33004734),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 50,
                width: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  firstName.characters.first.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Welcome back',
                      style: TextStyle(color: Color(0xB3EAF6F0), fontSize: 13),
                    ),
                    Text(
                      firstName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: AppColors.accent,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Owner',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              _HeroStat(value: '$total', label: 'Total grounds'),
              const _HeroDivider(),
              _HeroStat(value: '$active', label: 'Active now'),
              const _HeroDivider(),
              _HeroStat(value: '${total - active}', label: 'Paused'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: Color(0xB3EAF6F0), fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: Colors.white24,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        ?action,
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: tint),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.tint,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceBright,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: Column(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, size: 21, color: iconColor),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentGroundTile extends StatelessWidget {
  const _RecentGroundTile({required this.ground, required this.onTap});

  final Ground ground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceBright,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 64,
                  width: 64,
                  child: ground.imageUrls.isEmpty
                      ? const _GroundCoverPlaceholder(iconSize: 26)
                      : Image.network(
                          ground.imageUrls.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const _GroundCoverPlaceholder(iconSize: 26),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ground.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ground.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.currency_exchange,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Base ${ground.basePrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(
                          Icons.schedule,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${ground.slots.length} slots',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusBadge(isActive: ground.isActive),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentGroundsEmpty extends StatelessWidget {
  const _RecentGroundsEmpty({required this.onAddGround});

  final VoidCallback onAddGround;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: const BoxDecoration(
              color: AppColors.surfaceBright,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.add_business_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add your first ground',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2),
                Text(
                  'List a venue to start accepting bookings.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: onAddGround,
            icon: const Icon(Icons.arrow_forward_rounded),
            tooltip: 'Add ground',
          ),
        ],
      ),
    );
  }
}

enum _GroundFilter { all, active, paused }

class _GroundsTab extends StatefulWidget {
  const _GroundsTab({required this.grounds});

  final AsyncValue<List<Ground>> grounds;

  @override
  State<_GroundsTab> createState() => _GroundsTabState();
}

class _GroundsTabState extends State<_GroundsTab> {
  _GroundFilter _filter = _GroundFilter.all;

  @override
  Widget build(BuildContext context) {
    return AsyncStateView<List<Ground>>(
      value: widget.grounds,
      builder: (items) {
        if (items.isEmpty) {
          return AppEmptyState(
            icon: Icons.sports_soccer_outlined,
            title: 'No grounds yet',
            message: 'Add your first futsal ground to start taking bookings.',
            action: AppButton(
              label: 'Add ground',
              icon: Icons.add,
              expanded: false,
              onPressed: () => context.push(AppRoutes.newGround),
            ),
          );
        }

        final active = items.where((ground) => ground.isActive).toList();
        final paused = items.where((ground) => !ground.isActive).toList();
        final visible = switch (_filter) {
          _GroundFilter.all => items,
          _GroundFilter.active => active,
          _GroundFilter.paused => paused,
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your venues',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${items.length} '
                          '${items.length == 1 ? 'ground' : 'grounds'} listed',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${items.length}',
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterPill(
                      label: 'All',
                      count: items.length,
                      selected: _filter == _GroundFilter.all,
                      onTap: () => setState(() => _filter = _GroundFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'Active',
                      count: active.length,
                      selected: _filter == _GroundFilter.active,
                      onTap: () =>
                          setState(() => _filter = _GroundFilter.active),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'Paused',
                      count: paused.length,
                      selected: _filter == _GroundFilter.paused,
                      onTap: () =>
                          setState(() => _filter = _GroundFilter.paused),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? _FilteredEmpty(filter: _filter)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                      itemCount: visible.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _GroundCard(ground: visible[index]),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.textSecondary;
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceBright,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.primary : AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? Colors.white24 : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: foreground,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilteredEmpty extends StatelessWidget {
  const _FilteredEmpty({required this.filter});

  final _GroundFilter filter;

  @override
  Widget build(BuildContext context) {
    final isPaused = filter == _GroundFilter.paused;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 72,
              width: 72,
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPaused ? Icons.pause_circle_outline : Icons.bolt_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isPaused ? 'No paused grounds' : 'No active grounds',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              isPaused
                  ? 'All your grounds are currently open for bookings.'
                  : 'Open a ground from the list to start accepting bookings.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _slotStartOn(DateTime day, String time) {
  final parts = time.split(':');
  final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return DateTime(day.year, day.month, day.day, hour, minute);
}

class _AvailabilityOverview extends StatelessWidget {
  const _AvailabilityOverview({
    required this.total,
    required this.available,
    required this.requested,
    required this.approved,
    required this.dateLabel,
  });

  final int total;
  final int available;
  final int requested;
  final int approved;
  final String dateLabel;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : available / total;
    final percent = (ratio * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.event_available_outlined,
                  color: AppColors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's availability",
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$available of $total slots open · $dateLabel',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$percent%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.surface,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _OwnerAvailabilityStat(
                  color: AppColors.primary,
                  label: 'Available',
                  value: available,
                ),
              ),
              Container(height: 30, width: 1, color: AppColors.line),
              Expanded(
                child: _OwnerAvailabilityStat(
                  color: AppColors.warning,
                  label: 'Requested',
                  value: requested,
                ),
              ),
              Container(height: 30, width: 1, color: AppColors.line),
              Expanded(
                child: _OwnerAvailabilityStat(
                  color: AppColors.success,
                  label: 'Approved',
                  value: approved,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerAvailabilityStat extends StatelessWidget {
  const _OwnerAvailabilityStat({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 7,
              width: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              '$value',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _BookingsTab extends ConsumerStatefulWidget {
  const _BookingsTab();

  @override
  ConsumerState<_BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends ConsumerState<_BookingsTab> {
  final Set<String> _processing = {};
  String? _selectedGroundId;
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Select booking date',
    );
    if (picked == null) return;
    setState(() => _selectedDate = DateUtils.dateOnly(picked));
  }

  Future<void> _review(Booking booking, {required bool approve}) async {
    setState(() => _processing.add(booking.id));
    try {
      final repository = ref.read(bookingRepositoryProvider);
      if (approve) {
        await repository.approveBooking(booking.id);
      } else {
        await repository.rejectBooking(booking.id);
      }
      if (!mounted) return;
      final player = booking.userName.trim().isEmpty
          ? 'the player'
          : booking.userName.trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Booking approved for $player.'
                : 'Booking request declined.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update booking: $error')),
      );
    } finally {
      if (mounted) setState(() => _processing.remove(booking.id));
    }
  }

  Future<void> _cancelConfirmed(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel confirmed booking'),
        content: const Text(
          'This booking is already confirmed. Cancel it only in a rare case '
          '(e.g. emergency/unavailability). The slot will reopen. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final actorId = ref.read(currentUserProvider)?.uid;
    if (actorId == null) return;
    setState(() => _processing.add(booking.id));
    try {
      await ref.read(bookingRepositoryProvider).cancelBooking(
            bookingId: booking.id,
            actorId: actorId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled.')),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is BookingActionException
          ? error.message
          : 'Could not cancel booking: $error';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _processing.remove(booking.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(ownerBookingsProvider);

    return SafeArea(
      child: AsyncStateView<List<Booking>>(
        value: bookingsAsync,
        onRetry: () => ref.invalidate(ownerBookingsProvider),
        builder: (bookings) {
          final pending = bookings.where((b) => b.isPending).toList();
          final confirmed = bookings.where((b) => b.isConfirmed).toList();
          final history = bookings
              .where((b) => b.isRejected || b.isCancelled)
              .toList();

          final grounds = ref.watch(myGroundsProvider).value ?? const <Ground>[];
          final now = DateTime.now();
          final today = DateUtils.dateOnly(now);
          final todayKey = DateFormat('yyyy-MM-dd').format(now);
          final selectedDateKey = DateFormat(
            'yyyy-MM-dd',
          ).format(_selectedDate);
          final days = List.generate(
            7,
            (index) => today.add(Duration(days: index)),
          );
          if (!days.any((day) => DateUtils.isSameDay(day, _selectedDate))) {
            days.add(DateUtils.dateOnly(_selectedDate));
            days.sort((a, b) => a.compareTo(b));
          }
          final bookedSlots = <String, String>{
            for (final booking in bookings)
              if (booking.date == todayKey && booking.isActive)
                '${booking.groundId}|${booking.slotId}': booking.status,
          };
          var totalSlots = 0;
          var availableSlots = 0;
          var approvedSlots = 0;
          var requestedSlots = 0;
          for (final ground in grounds) {
            for (final slot in ground.slots) {
              totalSlots++;
              final status = bookedSlots['${ground.id}|${slot.id}'];
              if (status == Booking.statusConfirmed) {
                approvedSlots++;
              } else if (status == Booking.statusPending) {
                requestedSlots++;
              } else if (!_slotStartOn(now, slot.start).isBefore(now)) {
                availableSlots++;
              }
            }
          }

          final groundNames = {
            for (final ground in grounds) ground.id: ground.name,
          };
          final grouped = <String, List<Booking>>{};
          for (final booking in bookings) {
            grouped.putIfAbsent(booking.groundId, () => []).add(booking);
          }
          int statusRank(Booking booking) =>
              booking.isPending ? 0 : (booking.isConfirmed ? 1 : 2);
          for (final list in grouped.values) {
            list.sort((a, b) {
              final rank = statusRank(a).compareTo(statusRank(b));
              if (rank != 0) return rank;
              final byDate = a.date.compareTo(b.date);
              if (byDate != 0) return byDate;
              return a.start.compareTo(b.start);
            });
          }
          final orderedGroundIds = <String>[
            for (final ground in grounds) ground.id,
            for (final id in grouped.keys)
              if (!grounds.any((ground) => ground.id == id)) id,
          ];
          String groundNameFor(String groundId) {
            final groundBookings = grouped[groundId] ?? const <Booking>[];
            return groundNames[groundId] ??
                (groundBookings.isNotEmpty &&
                        groundBookings.first.groundName.trim().isNotEmpty
                    ? groundBookings.first.groundName
                    : 'Ground');
          }

          final selectedGroundId =
              _selectedGroundId != null &&
                  orderedGroundIds.contains(_selectedGroundId)
              ? _selectedGroundId
              : (orderedGroundIds.isNotEmpty ? orderedGroundIds.first : null);
          final selectedGroundBookings = selectedGroundId == null
              ? const <Booking>[]
              : (grouped[selectedGroundId] ?? const <Booking>[]);

          Ground? selectedGround;
          for (final ground in grounds) {
            if (ground.id == selectedGroundId) {
              selectedGround = ground;
              break;
            }
          }
          final daySlotStatus = <String, String>{
            for (final booking in selectedGroundBookings)
              if (booking.date == selectedDateKey && booking.isActive)
                booking.slotId: booking.status,
          };
          final selectedDayBookings = selectedGroundBookings
              .where((booking) => booking.date == selectedDateKey)
              .toList();
          final pendingByDate = <String, int>{};
          final bookedByDate = <String, int>{};
          for (final booking in selectedGroundBookings) {
            if (booking.isPending) {
              pendingByDate.update(
                booking.date,
                (value) => value + 1,
                ifAbsent: () => 1,
              );
            } else if (booking.isConfirmed) {
              bookedByDate.update(
                booking.date,
                (value) => value + 1,
                ifAbsent: () => 1,
              );
            }
          }
          final dateChips = <Widget>[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _OwnerCalendarButton(date: _selectedDate, onTap: _pickDate),
            ),
            for (final day in days)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _OwnerDateChip(
                  day: day,
                  selected: DateUtils.isSameDay(day, _selectedDate),
                  pending:
                      pendingByDate[DateFormat('yyyy-MM-dd').format(day)] ?? 0,
                  booked:
                      bookedByDate[DateFormat('yyyy-MM-dd').format(day)] ?? 0,
                  onTap: () => setState(() => _selectedDate = day),
                ),
              ),
          ];

          final groundTabs = <Widget>[
            for (final groundId in orderedGroundIds)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _GroundTab(
                  label: groundNameFor(groundId),
                  pending: (grouped[groundId] ?? const <Booking>[])
                      .where((b) => b.isPending)
                      .length,
                  selected: groundId == selectedGroundId,
                  onTap: () => setState(() => _selectedGroundId = groundId),
                ),
              ),
          ];

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text(
                'Reservations',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 2),
              const Text(
                'Approve booking requests and keep track of your venue.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.hourglass_top_rounded,
                      label: 'Requests',
                      value: '${pending.length}',
                      tint: AppColors.warning,
                      tone: AppColors.warningTint,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.event_available_outlined,
                      label: 'Confirmed',
                      value: '${confirmed.length}',
                      tint: AppColors.success,
                      tone: AppColors.successTint,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.history,
                      label: 'History',
                      value: '${history.length}',
                      tint: AppColors.info,
                      tone: AppColors.infoTint,
                    ),
                  ),
                ],
              ),
              if (totalSlots > 0) ...[
                const SizedBox(height: 14),
                _AvailabilityOverview(
                  total: totalSlots,
                  available: availableSlots,
                  requested: requestedSlots,
                  approved: approvedSlots,
                  dateLabel: DateFormat('EEE, d MMM').format(now),
                ),
              ],
              const SizedBox(height: 22),
              if (orderedGroundIds.isEmpty)
                const _BookingsEmptyCard()
              else ...[
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: groundTabs,
                  ),
                ),
                const SizedBox(height: 16),
                if (selectedGroundId != null) ...[
                  _GroundBookingHeader(
                    name: groundNameFor(selectedGroundId),
                    requests: selectedDayBookings
                        .where((b) => b.isPending)
                        .length,
                    confirmed: selectedDayBookings
                        .where((b) => b.isConfirmed)
                        .length,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 84,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: dateChips,
                    ),
                  ),
                  if (selectedGround != null) ...[
                    const SizedBox(height: 14),
                    _DaySlotBoard(
                      ground: selectedGround,
                      statusBySlot: daySlotStatus,
                      date: _selectedDate,
                      now: now,
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (selectedDayBookings.isEmpty)
                    const _BookingSectionEmpty(
                      message: 'No bookings on this day.',
                    )
                  else
                    for (final booking in selectedDayBookings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: booking.isPending
                            ? _OwnerBookingCard(
                                booking: booking,
                                processing: _processing.contains(booking.id),
                                onApprove: () =>
                                    _review(booking, approve: true),
                                onReject: () =>
                                    _review(booking, approve: false),
                              )
                            : _OwnerBookingCard(
                                booking: booking,
                                processing: _processing.contains(booking.id),
                                onCancelConfirmed: booking.isConfirmed
                                    ? () => _cancelConfirmed(booking)
                                    : null,
                              ),
                      ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}


class _OwnerCalendarButton extends StatelessWidget {
  const _OwnerCalendarButton({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceBright,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.calendar_month,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('d MMM').format(date),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerDateChip extends StatelessWidget {
  const _OwnerDateChip({
    required this.day,
    required this.selected,
    required this.pending,
    required this.booked,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final int pending;
  final int booked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.isSameDay(day, DateTime.now());
    final showStats = pending > 0 || booked > 0;
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceBright,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                today ? 'Today' : DateFormat('EEE').format(day),
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                DateFormat('d').format(day),
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 12,
                child: showStats
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (pending > 0)
                            _DateChipStat(
                              value: pending,
                              color: selected
                                  ? Colors.white
                                  : AppColors.warning,
                            ),
                          if (pending > 0 && booked > 0)
                            const SizedBox(width: 6),
                          if (booked > 0)
                            _DateChipStat(
                              value: booked,
                              color: selected
                                  ? Colors.white
                                  : AppColors.success,
                            ),
                        ],
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateChipStat extends StatelessWidget {
  const _DateChipStat({required this.value, required this.color});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 5,
          width: 5,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 3),
        Text(
          '$value',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DaySlotBoard extends StatelessWidget {
  const _DaySlotBoard({
    required this.ground,
    required this.statusBySlot,
    required this.date,
    required this.now,
  });

  final Ground ground;
  final Map<String, String> statusBySlot;
  final DateTime date;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(date, now);
    var booked = 0;
    var requested = 0;
    var open = 0;
    for (final slot in ground.slots) {
      final status = statusBySlot[slot.id];
      if (status == Booking.statusConfirmed) {
        booked++;
      } else if (status == Booking.statusPending) {
        requested++;
      } else if (!(isToday && _slotStartOn(date, slot.start).isBefore(now))) {
        open++;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  DateFormat('EEE, d MMM').format(date),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$booked booked',
                style: const TextStyle(
                  color: AppColors.success,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in ground.slots)
                _SlotChip(
                  slot: slot,
                  status: statusBySlot[slot.id],
                  isPast:
                      isToday && _slotStartOn(date, slot.start).isBefore(now),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _SlotLegendDot(color: AppColors.primary, label: 'Open $open'),
              _SlotLegendDot(
                color: AppColors.warning,
                label: 'Requested $requested',
              ),
              _SlotLegendDot(
                color: AppColors.success,
                label: 'Booked $booked',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.slot,
    required this.status,
    required this.isPast,
  });

  final TimeSlot slot;
  final String? status;
  final bool isPast;

  @override
  Widget build(BuildContext context) {
    late final Color background;
    late final Color foreground;
    late final String label;

    if (status == Booking.statusConfirmed) {
      background = AppColors.successTint;
      foreground = AppColors.success;
      label = 'Booked';
    } else if (status == Booking.statusPending) {
      background = AppColors.warningTint;
      foreground = AppColors.warning;
      label = 'Requested';
    } else if (isPast) {
      background = AppColors.surface;
      foreground = AppColors.textSecondary;
      label = 'Passed';
    } else {
      background = AppColors.primaryLight;
      foreground = AppColors.primary;
      label = 'Open';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${slot.start} – ${slot.end}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotLegendDot extends StatelessWidget {
  const _SlotLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 7,
          width: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _GroundTab extends StatelessWidget {
  const _GroundTab({
    required this.label,
    required this.pending,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int pending;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceBright,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
              if (pending > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white24 : AppColors.warningTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$pending',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                      color: selected ? Colors.white : AppColors.warning,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GroundBookingHeader extends StatelessWidget {
  const _GroundBookingHeader({
    required this.name,
    required this.requests,
    required this.confirmed,
  });

  final String name;
  final int requests;
  final int confirmed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.sports_soccer,
            size: 18,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 1),
              Text(
                '$requests request${requests == 1 ? '' : 's'} · '
                '$confirmed confirmed',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        if (requests > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.warningTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$requests',
              style: const TextStyle(
                color: AppColors.warning,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}

class _BookingsEmptyCard extends StatelessWidget {
  const _BookingsEmptyCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Container(
            height: 86,
            width: 86,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_note_outlined,
              size: 40,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No bookings yet',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          const Text(
            'When players request a slot, the request will appear here so you '
            'can approve or decline it. Confirmed and past decisions are kept '
            'in your history.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

class _BookingSectionEmpty extends StatelessWidget {
  const _BookingSectionEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
      ),
    );
  }
}

class _OwnerBookingCard extends StatelessWidget {
  const _OwnerBookingCard({
    required this.booking,
    this.onApprove,
    this.onReject,
    this.onCancelConfirmed,
    this.processing = false,
  });

  final Booking booking;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onCancelConfirmed;
  final bool processing;

  @override
  Widget build(BuildContext context) {
    final style = _OwnerBookingStatusStyle.of(booking.status);
    final title = booking.groundName.trim().isEmpty
        ? 'Futsal ground'
        : booking.groundName.trim();
    final player = booking.userName.trim().isEmpty
        ? 'Player'
        : booking.userName.trim();
    final hasActions = onApprove != null && onReject != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: style.tone,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(style.icon, size: 20, color: style.tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: style.tone,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  style.label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: style.tint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _OwnerBookingInfo(
            icon: Icons.event_outlined,
            text: _formatDay(booking.date),
          ),
          const SizedBox(height: 6),
          _OwnerBookingInfo(
            icon: Icons.schedule,
            text: '${booking.start} - ${booking.end}',
          ),
          const SizedBox(height: 6),
          _OwnerBookingInfo(
            icon: Icons.currency_exchange,
            text: PricingCalculator.formatPrice(booking.price),
          ),
          const SizedBox(height: 6),
          _OwnerBookingInfo(
            icon: Icons.person_outline,
            text: booking.userPhone.trim().isEmpty
                ? player
                : '$player • ${booking.userPhone.trim()}',
          ),
          if (booking.hasLocation) ...[
            const SizedBox(height: 6),
            _OwnerBookingInfo(
              icon: Icons.location_on_outlined,
              text: booking.locationLabel,
            ),
          ],
          if (hasActions) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Decline',
                    variant: AppButtonVariant.outlined,
                    onPressed: processing ? null : onReject,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Approve',
                    icon: Icons.check_rounded,
                    loading: processing,
                    onPressed: onApprove,
                  ),
                ),
              ],
            ),
          ] else if (onCancelConfirmed != null) ...[
            const SizedBox(height: 14),
            AppButton(
              label: 'Cancel booking (rare)',
              variant: AppButtonVariant.outlined,
              icon: Icons.event_busy_outlined,
              loading: processing,
              onPressed: onCancelConfirmed,
            ),
          ],
        ],
      ),
    );
  }

  String _formatDay(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    return DateFormat('EEE, d MMM yyyy').format(parsed);
  }
}

class _OwnerBookingInfo extends StatelessWidget {
  const _OwnerBookingInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _OwnerBookingStatusStyle {
  const _OwnerBookingStatusStyle({
    required this.label,
    required this.icon,
    required this.tint,
    required this.tone,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final Color tone;

  static _OwnerBookingStatusStyle of(String status) {
    switch (status) {
      case Booking.statusConfirmed:
        return const _OwnerBookingStatusStyle(
          label: 'Confirmed',
          icon: Icons.check_circle_outline,
          tint: AppColors.success,
          tone: AppColors.successTint,
        );
      case Booking.statusRejected:
        return const _OwnerBookingStatusStyle(
          label: 'Declined',
          icon: Icons.cancel_outlined,
          tint: AppColors.danger,
          tone: AppColors.dangerTint,
        );
      case Booking.statusCancelled:
        return const _OwnerBookingStatusStyle(
          label: 'Cancelled',
          icon: Icons.remove_circle_outline,
          tint: AppColors.textSecondary,
          tone: AppColors.surface,
        );
      default:
        return const _OwnerBookingStatusStyle(
          label: 'Pending',
          icon: Icons.hourglass_top_rounded,
          tint: AppColors.warning,
          tone: AppColors.warningTint,
        );
    }
  }
}

class _GroundCard extends ConsumerWidget {
  const _GroundCard({required this.ground});

  final Ground ground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> confirmDelete() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Delete ground'),
          content: Text('Delete ${ground.name}? This cannot be undone.'),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            AppButton(
              label: 'Delete',
              variant: AppButtonVariant.danger,
              expanded: false,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await ref.read(groundDeleteControllerProvider.notifier).delete(ground.id);
      if (!context.mounted) return;
      final result = ref.read(groundDeleteControllerProvider);
      if (result.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: ${result.error}')),
        );
      }
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.groundDetail(ground.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _GroundCover(ground: ground),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ground.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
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
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoChip(
                        icon: Icons.currency_exchange,
                        label: 'Base ${ground.basePrice.toStringAsFixed(0)}',
                      ),
                      _InfoChip(
                        icon: Icons.schedule,
                        label: '${ground.slots.length} slots',
                      ),
                      if (ground.groundSide.isNotEmpty)
                        _InfoChip(
                          icon: Icons.groups_2_outlined,
                          label: ground.groundSide,
                        ),
                      if (ground.amenities.isNotEmpty)
                        _InfoChip(
                          icon: Icons.check_circle_outline,
                          label: '${ground.amenities.length} amenities',
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            context.push(AppRoutes.editGround(ground.id)),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: confirmDelete,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Delete'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        ground.isActive ? 'Open' : 'Closed',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: ground.isActive
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ),
                      Switch(
                        value: ground.isActive,
                        onChanged: (value) => ref
                            .read(groundRepositoryProvider)
                            .setActive(ground.id, value),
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
}

class _GroundCover extends StatelessWidget {
  const _GroundCover({required this.ground});

  final Ground ground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ground.imageUrls.isEmpty)
            const _GroundCoverPlaceholder()
          else
            Image.network(
              ground.imageUrls.first,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const _GroundCoverPlaceholder(),
            ),
          Positioned(
            top: 12,
            right: 12,
            child: _StatusBadge(isActive: ground.isActive, onCover: true),
          ),
        ],
      ),
    );
  }
}

class _GroundCoverPlaceholder extends StatelessWidget {
  const _GroundCoverPlaceholder({this.iconSize = 44});

  final double iconSize;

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
      child: Center(
        child: Icon(
          Icons.sports_soccer,
          size: iconSize,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isActive, this.onCover = false});

  final bool isActive;
  final bool onCover;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: onCover ? AppColors.surfaceBright : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: onCover ? null : Border.all(color: color.withAlpha(80)),
        boxShadow: onCover
            ? const [
                BoxShadow(
                  color: Color(0x1A000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 7,
            width: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            isActive ? 'Active' : 'Paused',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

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
          Icon(icon, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
