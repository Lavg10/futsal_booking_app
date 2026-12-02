import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../data/ground_repository.dart';
import '../../domain/ground.dart';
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
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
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

class _BookingsTab extends StatelessWidget {
  const _BookingsTab();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text('Reservations', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 2),
          const Text(
            'Track bookings and revenue from your venues.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: _MetricCard(
                  icon: Icons.today_outlined,
                  label: 'Today',
                  value: '0',
                  tint: AppColors.primary,
                  tone: AppColors.primaryLight,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: _MetricCard(
                  icon: Icons.event_available_outlined,
                  label: 'Upcoming',
                  value: '0',
                  tint: AppColors.info,
                  tone: AppColors.infoTint,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: _MetricCard(
                  icon: Icons.done_all_rounded,
                  label: 'Completed',
                  value: '0',
                  tint: AppColors.success,
                  tone: AppColors.successTint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _BookingsEmptyCard(),
          const SizedBox(height: 24),
          const _SectionHeader(title: 'What you will see'),
          const SizedBox(height: 10),
          const Card(
            child: Column(
              children: [
                _FeatureRow(
                  icon: Icons.event_available_outlined,
                  title: 'Bookings timeline',
                  subtitle: 'Upcoming, ongoing and completed reservations',
                ),
                Divider(height: 1),
                _FeatureRow(
                  icon: Icons.payments_outlined,
                  title: 'Payment status',
                  subtitle: 'Paid, pending and cancelled amounts',
                ),
                Divider(height: 1),
                _FeatureRow(
                  icon: Icons.person_outline,
                  title: 'Player details',
                  subtitle: 'Name and contact for each booking',
                ),
              ],
            ),
          ),
        ],
      ),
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
            'Once players start booking your grounds, their reservations '
            'and payment status will show up here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        height: 40,
        width: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12.5)),
    );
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
