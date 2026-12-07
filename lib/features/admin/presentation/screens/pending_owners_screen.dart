import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/utils/logout_dialog.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../owner/domain/owner_application.dart';
import '../../data/admin_repository.dart';

enum _OwnerFilter { all, pending, approved, rejected }

class PendingOwnersScreen extends ConsumerStatefulWidget {
  const PendingOwnersScreen({super.key});

  @override
  ConsumerState<PendingOwnersScreen> createState() => _PendingOwnersScreenState();
}

class _PendingOwnersScreenState extends ConsumerState<PendingOwnersScreen> {
  _OwnerFilter _filter = _OwnerFilter.all;

  @override
  Widget build(BuildContext context) {
    final applications = ref.watch(allOwnerApplicationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin dashboard'),
        actions: [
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
      body: AsyncStateView<List<OwnerApplication>>(
        value: applications,
        onRetry: () => ref.invalidate(allOwnerApplicationsProvider),
        builder: (items) {
          final pending =
              items.where((a) => a.status == AppConstants.statusPending).length;
          final approved =
              items.where((a) => a.status == AppConstants.statusApproved).length;
          final rejected =
              items.where((a) => a.status == AppConstants.statusRejected).length;

          final visible = switch (_filter) {
            _OwnerFilter.all => items,
            _OwnerFilter.pending => items
                .where((a) => a.status == AppConstants.statusPending)
                .toList(),
            _OwnerFilter.approved => items
                .where((a) => a.status == AppConstants.statusApproved)
                .toList(),
            _OwnerFilter.rejected => items
                .where((a) => a.status == AppConstants.statusRejected)
                .toList(),
          };

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Text(
                'Owner management',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              const Text(
                'Review owner applications and track approvals.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      label: 'Pending',
                      value: '$pending',
                      icon: Icons.hourglass_top_rounded,
                      color: AppColors.warning,
                      tint: AppColors.warningTint,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Approved',
                      value: '$approved',
                      icon: Icons.verified_rounded,
                      color: AppColors.success,
                      tint: AppColors.successTint,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryCard(
                      label: 'Rejected',
                      value: '$rejected',
                      icon: Icons.cancel_outlined,
                      color: AppColors.danger,
                      tint: AppColors.dangerTint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All (${items.length})',
                      selected: _filter == _OwnerFilter.all,
                      onTap: () => setState(() => _filter = _OwnerFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Pending ($pending)',
                      selected: _filter == _OwnerFilter.pending,
                      onTap: () =>
                          setState(() => _filter = _OwnerFilter.pending),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Approved ($approved)',
                      selected: _filter == _OwnerFilter.approved,
                      onTap: () =>
                          setState(() => _filter = _OwnerFilter.approved),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Rejected ($rejected)',
                      selected: _filter == _OwnerFilter.rejected,
                      onTap: () =>
                          setState(() => _filter = _OwnerFilter.rejected),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: AppEmptyState(
                    icon: Icons.inbox_outlined,
                    title: _filter == _OwnerFilter.pending
                        ? 'No pending owners'
                        : _filter == _OwnerFilter.approved
                            ? 'No approved owners'
                            : _filter == _OwnerFilter.rejected
                                ? 'No rejected owners'
                                : 'No owner applications',
                    message: _filter == _OwnerFilter.pending
                        ? 'New owner registrations will appear here for review.'
                        : 'Nothing to show in this category yet.',
                  ),
                )
              else
                for (final application in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _OwnerApplicationCard(
                      application: application,
                      onTap: () => context.go(
                        AppRoutes.applicationDetail(application.uid),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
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
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _OwnerApplicationCard extends StatelessWidget {
  const _OwnerApplicationCard({required this.application, required this.onTap});

  final OwnerApplication application;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = _statusStyle(application.status);
    final date = application.submittedAt;
    final dateText =
        date == null ? null : DateFormat('d MMM yyyy').format(date);

    return Material(
      color: AppColors.surfaceBright,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                      Icons.storefront_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          application.businessName.isEmpty
                              ? 'Business'
                              : application.businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          application.ownerName.isEmpty
                              ? 'Owner'
                              : application.ownerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusBadge(style: status),
                ],
              ),
              const SizedBox(height: 14),
              _InfoLine(
                icon: Icons.alternate_email,
                text: application.email.isEmpty ? 'No email' : application.email,
              ),
              const SizedBox(height: 6),
              _InfoLine(
                icon: Icons.phone_outlined,
                text: application.phoneNumber.isEmpty
                    ? 'No phone'
                    : application.phoneNumber,
              ),
              if (dateText != null) ...[
                const SizedBox(height: 6),
                _InfoLine(icon: Icons.event_outlined, text: 'Applied $dateText'),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    application.isPending ? 'Tap to review' : 'Tap to view details',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 16, color: AppColors.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  _StatusStyle _statusStyle(String status) {
    switch (status) {
      case AppConstants.statusApproved:
        return const _StatusStyle(
          label: 'Approved',
          color: AppColors.success,
          tint: AppColors.successTint,
          icon: Icons.check_circle_outline,
        );
      case AppConstants.statusRejected:
        return const _StatusStyle(
          label: 'Rejected',
          color: AppColors.danger,
          tint: AppColors.dangerTint,
          icon: Icons.cancel_outlined,
        );
      default:
        return const _StatusStyle(
          label: 'Pending',
          color: AppColors.warning,
          tint: AppColors.warningTint,
          icon: Icons.hourglass_top_rounded,
        );
    }
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusStyle {
  const _StatusStyle({
    required this.label,
    required this.color,
    required this.tint,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color tint;
  final IconData icon;
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.style});

  final _StatusStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: style.tint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 13, color: style.color),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              color: style.color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
