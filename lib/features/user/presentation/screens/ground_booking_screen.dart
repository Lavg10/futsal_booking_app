import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/location/location_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../booking/data/booking_repository.dart';
import '../../../booking/domain/booking.dart';
import '../../../owner/data/ground_repository.dart';
import '../../../owner/domain/ground.dart';
import '../../../owner/domain/pricing_calculator.dart';

class GroundBookingScreen extends ConsumerStatefulWidget {
  const GroundBookingScreen({super.key, required this.groundId});

  final String groundId;

  @override
  ConsumerState<GroundBookingScreen> createState() =>
      _GroundBookingScreenState();
}

class _GroundBookingScreenState extends ConsumerState<GroundBookingScreen> {
  late DateTime _selectedDate;
  String? _bookingSlotId;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateUtils.dateOnly(DateTime.now());
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Select booking date',
    );
    if (picked == null) return;
    setState(() => _selectedDate = DateUtils.dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final groundAsync = ref.watch(groundDetailProvider(widget.groundId));

    return Scaffold(
      appBar: AppBar(title: const Text('Book a slot')),
      body: groundAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _BookingMessage(
          icon: Icons.wifi_off_rounded,
          title: 'Could not load this ground',
          message: '$error',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(groundDetailProvider(widget.groundId)),
        ),
        data: (ground) {
          if (ground == null) {
            return const _BookingMessage(
              icon: Icons.search_off_rounded,
              title: 'Ground not found',
              message: 'This ground is no longer available.',
            );
          }
          return _buildGround(context, ground);
        },
      ),
    );
  }

  Widget _buildGround(BuildContext context, Ground ground) {
    final dateKey = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final query = BookingQuery(groundId: ground.id, date: dateKey);
    final bookingsAsync = ref.watch(groundBookingsProvider(query));
    final slotStatuses = <String, String>{};
    for (final booking in bookingsAsync.value ?? const <Booking>[]) {
      if (booking.isActive) {
        slotStatuses[booking.slotId] = booking.status;
      }
    }
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final days = List.generate(7, (index) => today.add(Duration(days: index)));
    if (!days.any((day) => DateUtils.isSameDay(day, _selectedDate))) {
      days.add(DateUtils.dateOnly(_selectedDate));
      days.sort((a, b) => a.compareTo(b));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        _GroundHeader(ground: ground),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Choose a date',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month, size: 18),
              label: Text(DateFormat('EEE, d MMM').format(_selectedDate)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final day = days[index];
              return _DateChip(
                day: day,
                selected: DateUtils.isSameDay(day, _selectedDate),
                onTap: () => setState(() => _selectedDate = day),
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                'Time slots & prices',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              DateFormat('EEE, d MMM').format(_selectedDate),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (bookingsAsync.isLoading)
          const _SlotsLoading()
        else if (bookingsAsync.hasError)
          _BookingMessage(
            icon: Icons.wifi_off_rounded,
            title: 'Could not load availability',
            message: '${bookingsAsync.error}',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(groundBookingsProvider(query)),
          )
        else if (ground.slots.isEmpty)
          const _BookingMessage(
            icon: Icons.schedule_outlined,
            title: 'No slots available',
            message: 'This ground has no time slots configured yet.',
          )
        else
          for (var i = 0; i < ground.slots.length; i++) ...[
            _SlotCard(
              slot: ground.slots[i],
              price: _slotPrice(ground, ground.slots[i]),
              bookingStatus: slotStatuses[ground.slots[i].id],
              isPast: _slotDateTime(
                _selectedDate,
                ground.slots[i].start,
              ).isBefore(now),
              isSaving: _bookingSlotId == ground.slots[i].id,
              onBook: () => _requestBooking(
                ground: ground,
                slot: ground.slots[i],
                dateKey: dateKey,
              ),
            ),
            if (i != ground.slots.length - 1) const SizedBox(height: 10),
          ],
      ],
    );
  }

  double _slotPrice(Ground ground, TimeSlot slot) {
    final start = _slotDateTime(_selectedDate, slot.start);
    return PricingCalculator.calculate(
      basePrice: ground.basePrice,
      rules: ground.pricingRules,
      start: start,
    ).total;
  }

  DateTime _slotDateTime(DateTime day, String time) {
    final parts = time.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  Future<void> _requestBooking({
    required Ground ground,
    required TimeSlot slot,
    required String dateKey,
  }) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final start = _slotDateTime(_selectedDate, slot.start);
    final price = PricingCalculator.calculate(
      basePrice: ground.basePrice,
      rules: ground.pricingRules,
      start: start,
    ).total;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Send booking request'),
        content: Text(
          '${DateFormat('EEE, d MMM').format(_selectedDate)}\n'
          '${slot.start} - ${slot.end}\n\n'
          'Total: ${PricingCalculator.formatPrice(price)}\n\n'
          'The futsal owner will review this request and approve or decline '
          'it. You can track the status in your booking history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Send request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _bookingSlotId = slot.id);
    try {
      String locationName = '';
      if (user.latitude != null && user.longitude != null) {
        locationName =
            await ref
                .read(locationServiceProvider)
                .placeNameFor(user.latitude!, user.longitude!) ??
            '';
      }
      if (!mounted) return;

      final groundName = ground.businessName.trim().isEmpty
          ? ground.name
          : ground.businessName.trim();
      await ref
          .read(bookingRepositoryProvider)
          .createBooking(
            Booking(
              id: Booking.idFor(
                groundId: ground.id,
                date: dateKey,
                slotId: slot.id,
              ),
              groundId: ground.id,
              ownerId: ground.ownerId,
              userId: user.uid,
              date: dateKey,
              slotId: slot.id,
              start: slot.start,
              end: slot.end,
              price: price,
              status: Booking.statusPending,
              groundName: groundName,
              userName: user.displayName,
              userPhone: user.phoneNumber,
              userLatitude: user.latitude,
              userLongitude: user.longitude,
              userLocationName: locationName,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Request sent for ${DateFormat('EEE, d MMM').format(_selectedDate)} '
            '${slot.start}-${slot.end}. Waiting for owner approval.',
          ),
        ),
      );
      context.push(AppRoutes.userBookings);
    } on SlotUnavailableException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'That slot was just requested. Please choose another.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send request: $error')),
      );
    } finally {
      if (mounted) setState(() => _bookingSlotId = null);
    }
  }
}

class _GroundHeader extends StatelessWidget {
  const _GroundHeader({required this.ground});

  final Ground ground;

  @override
  Widget build(BuildContext context) {
    final title = ground.businessName.trim().isEmpty
        ? ground.name
        : ground.businessName.trim();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 180,
            child: ground.imageUrls.isEmpty
                ? const _GroundImagePlaceholder()
                : Image.network(
                    ground.imageUrls.first,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _GroundImagePlaceholder(),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (title != ground.name) ...[
                  const SizedBox(height: 2),
                  Text(
                    ground.name,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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
                    _InfoPill(
                      icon: Icons.sports_soccer,
                      label: ground.groundSide.isEmpty
                          ? ground.name
                          : ground.groundSide,
                    ),
                    _InfoPill(
                      icon: Icons.schedule,
                      label: '${ground.slots.length} slots',
                    ),
                    _InfoPill(
                      icon: Icons.currency_exchange,
                      label: 'Base ${ground.basePrice.toStringAsFixed(0)}',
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

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.isSameDay(day, DateTime.now());
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceBright,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 64,
          padding: const EdgeInsets.symmetric(vertical: 10),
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
              const SizedBox(height: 4),
              Text(
                DateFormat('d').format(day),
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.price,
    required this.bookingStatus,
    required this.isPast,
    required this.isSaving,
    required this.onBook,
  });

  final TimeSlot slot;
  final double price;
  final String? bookingStatus;
  final bool isPast;
  final bool isSaving;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final isConfirmed = bookingStatus == Booking.statusConfirmed;
    final isPending = bookingStatus == Booking.statusPending;
    final unavailable = isConfirmed || isPending || isPast;
    final showPending = isPending && !isPast;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isConfirmed
            ? AppColors.dangerTint
            : isPending
            ? AppColors.warningTint
            : AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isConfirmed
              ? AppColors.danger.withAlpha(90)
              : isPending
              ? AppColors.warning.withAlpha(90)
              : AppColors.line,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: isConfirmed
                  ? AppColors.danger.withAlpha(25)
                  : isPending
                  ? AppColors.warning.withAlpha(25)
                  : AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isConfirmed
                  ? Icons.lock_clock
                  : isPending
                  ? Icons.hourglass_top_rounded
                  : Icons.schedule,
              color: isConfirmed
                  ? AppColors.danger
                  : isPending
                  ? AppColors.warning
                  : AppColors.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${slot.start} - ${slot.end}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isConfirmed
                      ? 'Already booked'
                      : showPending
                      ? 'Awaiting owner approval'
                      : isPast
                      ? 'Time has passed'
                      : 'Price ${PricingCalculator.formatPrice(price)}',
                  style: TextStyle(
                    color: isConfirmed
                        ? AppColors.danger
                        : isPending
                        ? AppColors.warning
                        : AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isConfirmed)
            const _StatusPill(label: 'Booked')
          else if (showPending)
            const _StatusPill(label: 'Requested')
          else if (isPast)
            const _StatusPill(label: 'Passed')
          else
            AppButton(
              label: 'Book',
              expanded: false,
              loading: isSaving,
              onPressed: unavailable ? null : onBook,
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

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

class _SlotsLoading extends StatelessWidget {
  const _SlotsLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36),
      decoration: BoxDecoration(
        color: AppColors.surfaceBright,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}

class _BookingMessage extends StatelessWidget {
  const _BookingMessage({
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
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Icon(icon, size: 34, color: AppColors.primary),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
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

class _GroundImagePlaceholder extends StatelessWidget {
  const _GroundImagePlaceholder();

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
        child: Icon(Icons.sports_soccer, size: 48, color: AppColors.primary),
      ),
    );
  }
}
