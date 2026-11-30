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
  static const _titles = ['Home', 'Grounds', 'View bookings'];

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
              onPressed: () => context.go(AppRoutes.newGround),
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
            onAddGround: () => context.go(AppRoutes.newGround),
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

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text(
            'Welcome back, ${firstName ?? 'Owner'}!',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage your grounds, peak prices and bookings.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  icon: Icons.sports_soccer_outlined,
                  value: '${items.length}',
                  label: 'Grounds',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  icon: Icons.check_circle_outline,
                  value: '$activeCount',
                  label: 'Active',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Quick actions', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.sports_soccer_outlined),
                  title: const Text('My grounds'),
                  subtitle: Text('${items.length} listed'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onOpenGrounds,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.event_note_outlined),
                  title: const Text('View bookings'),
                  subtitle: const Text('See reservations for your grounds'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onOpenBookings,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.add_business_outlined),
                  title: const Text('Add a ground'),
                  subtitle: const Text('List a new venue'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onAddGround,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _GroundsTab extends StatelessWidget {
  const _GroundsTab({required this.grounds});

  final AsyncValue<List<Ground>> grounds;

  @override
  Widget build(BuildContext context) {
    return AsyncStateView<List<Ground>>(
      value: grounds,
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
              onPressed: () => context.go(AppRoutes.newGround),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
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
                        Text(
                          '${items.length} ${items.length == 1 ? 'ground' : 'grounds'} listed',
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
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                itemCount: items.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _GroundCard(ground: items[index]),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BookingsTab extends StatelessWidget {
  const _BookingsTab();

  @override
  Widget build(BuildContext context) {
    return const AppEmptyState(
      icon: Icons.event_note_outlined,
      title: 'No bookings yet',
      message:
          'Reservations for your grounds will appear here once players start booking.',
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ground.imageUrls.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              child: Image.network(
                ground.imageUrls.first,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 160,
                  color: AppColors.primaryLight,
                  child: const Icon(
                    Icons.sports_soccer,
                    size: 48,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ground.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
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
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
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
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.go(AppRoutes.editGround(ground.id)),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: confirmDelete,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                    ),
                    const Spacer(),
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
