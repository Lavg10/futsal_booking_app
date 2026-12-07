import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../booking/data/booking_repository.dart';
import '../../../booking/domain/booking.dart';
import '../../../owner/domain/pricing_calculator.dart';

class UserBookingsScreen extends ConsumerStatefulWidget {
  const UserBookingsScreen({super.key});

  @override
  ConsumerState<UserBookingsScreen> createState() => _UserBookingsScreenState();
}

class _UserBookingsScreenState extends ConsumerState<UserBookingsScreen> {
  final Set<String> _cancelling = {};

  Future<void> _cancel(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel booking'),
        content: const Text(
          'Are you sure you want to cancel this booking request?',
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
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _cancelling.add(booking.id));
    try {
      await ref.read(bookingRepositoryProvider).cancelBooking(
            bookingId: booking.id,
            actorId: user.uid,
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
      if (mounted) setState(() => _cancelling.remove(booking.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(userBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My bookings')),
      body: AsyncStateView<List<Booking>>(
        value: bookingsAsync,
        onRetry: () => ref.invalidate(userBookingsProvider),
        builder: (bookings) {
          if (bookings.isEmpty) {
            return const AppEmptyState(
              icon: Icons.event_note_outlined,
              title: 'No bookings yet',
              message:
                  'Book a slot at a nearby futsal and your requests will '
                  'show up here.',
            );
          }

          final pending = bookings.where((b) => b.isPending).length;
          final confirmed = bookings.where((b) => b.isConfirmed).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SummaryTile(
                      icon: Icons.hourglass_top_rounded,
                      label: 'Pending',
                      value: '$pending',
                      tint: AppColors.warning,
                      tone: AppColors.warningTint,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryTile(
                      icon: Icons.event_available_outlined,
                      label: 'Confirmed',
                      value: '$confirmed',
                      tint: AppColors.success,
                      tone: AppColors.successTint,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Booking history',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              for (final booking in bookings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BookingHistoryCard(
                    booking: booking,
                    cancelling: _cancelling.contains(booking.id),
                    onCancel: booking.isPending ? () => _cancel(booking) : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            height: 38,
            width: 38,
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: tint),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BookingHistoryCard extends StatelessWidget {
  const _BookingHistoryCard({
    required this.booking,
    this.onCancel,
    this.cancelling = false,
  });

  final Booking booking;
  final VoidCallback? onCancel;
  final bool cancelling;

  @override
  Widget build(BuildContext context) {
    final status = _BookingStatusStyle.of(booking.status);
    final title = booking.groundName.trim().isEmpty
        ? 'Futsal ground'
        : booking.groundName.trim();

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
                  color: status.tone,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(status.icon, size: 20, color: status.tint),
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
              _StatusChip(style: status),
            ],
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.event_outlined,
            text: _formatDay(booking.date),
          ),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.schedule,
            text: '${booking.start} - ${booking.end}',
          ),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.currency_exchange,
            text: PricingCalculator.formatPrice(booking.price),
          ),
          if (booking.isPending) ...[
            const SizedBox(height: 10),
            const Text(
              'Waiting for the futsal owner to review your request.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (onCancel != null) ...[
              const SizedBox(height: 12),
              AppButton(
                label: 'Cancel request',
                variant: AppButtonVariant.outlined,
                icon: Icons.close_rounded,
                loading: cancelling,
                onPressed: onCancel,
              ),
            ],
          ] else if (booking.isRejected) ...[
            const SizedBox(height: 10),
            const Text(
              'This request was declined by the futsal owner.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.style});

  final _BookingStatusStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
    );
  }
}

class _BookingStatusStyle {
  const _BookingStatusStyle({
    required this.label,
    required this.icon,
    required this.tint,
    required this.tone,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final Color tone;

  static _BookingStatusStyle of(String status) {
    switch (status) {
      case Booking.statusConfirmed:
        return const _BookingStatusStyle(
          label: 'Confirmed',
          icon: Icons.check_circle_outline,
          tint: AppColors.success,
          tone: AppColors.successTint,
        );
      case Booking.statusRejected:
        return const _BookingStatusStyle(
          label: 'Declined',
          icon: Icons.cancel_outlined,
          tint: AppColors.danger,
          tone: AppColors.dangerTint,
        );
      case Booking.statusCancelled:
        return const _BookingStatusStyle(
          label: 'Cancelled',
          icon: Icons.remove_circle_outline,
          tint: AppColors.textSecondary,
          tone: AppColors.surface,
        );
      default:
        return const _BookingStatusStyle(
          label: 'Pending',
          icon: Icons.hourglass_top_rounded,
          tint: AppColors.warning,
          tone: AppColors.warningTint,
        );
    }
  }
}
