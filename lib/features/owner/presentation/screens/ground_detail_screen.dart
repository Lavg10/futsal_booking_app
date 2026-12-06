import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_section.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../data/ground_repository.dart';
import '../../domain/ground.dart';
import '../../domain/pricing_calculator.dart';

class GroundDetailScreen extends ConsumerWidget {
  const GroundDetailScreen({super.key, required this.groundId});

  final String groundId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groundAsync = ref.watch(groundDetailProvider(groundId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ground details'),
        actions: [
          IconButton(
            tooltip: 'Edit ground',
            onPressed: () => context.push(AppRoutes.editGround(groundId)),
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: AsyncStateView<Ground?>(
        value: groundAsync,
        onRetry: () => ref.invalidate(groundDetailProvider(groundId)),
        builder: (ground) {
          if (ground == null) {
            return const AppEmptyState(
              icon: Icons.search_off,
              title: 'Ground not found',
              message: 'This ground no longer exists.',
            );
          }
          return _GroundDetailView(ground: ground);
        },
      ),
    );
  }
}

class _GroundDetailView extends StatefulWidget {
  const _GroundDetailView({required this.ground});

  final Ground ground;

  @override
  State<_GroundDetailView> createState() => _GroundDetailViewState();
}

class _GroundDetailViewState extends State<_GroundDetailView> {
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateUtils.dateOnly(DateTime.now());
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay.isBefore(today) ? today : _selectedDay,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Select booking date',
    );
    if (picked == null) return;
    setState(() => _selectedDay = DateUtils.dateOnly(picked));
  }

  Ground get _ground => widget.ground;

  List<TimeSlot> get _slots => _ground.slots;

  String get _hoursLabel {
    if (_slots.isEmpty) return 'No schedule';
    return '${_slots.first.start} – ${_slots.last.end}';
  }

  List<DateTime> _weekDays() {
    final monday = DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day,
    ).subtract(Duration(days: _selectedDay.weekday - DateTime.monday));
    return List.generate(7, (index) => monday.add(Duration(days: index)));
  }

  double _slotPrice(TimeSlot slot, DateTime day) {
    final parts = slot.start.split(':');
    final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final start = DateTime(day.year, day.month, day.day, hour, minute);
    return PricingCalculator.calculate(
      basePrice: _ground.basePrice,
      rules: _ground.pricingRules,
      start: start,
    ).total;
  }

  @override
  Widget build(BuildContext context) {
    final ruleRows = _buildRuleRows(_ground.pricingRules);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _GroundCover(ground: _ground),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _ground.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _StatusPill(isActive: _ground.isActive),
                ],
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
                      _ground.address,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
              if (_ground.groundSide.isNotEmpty) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    avatar: const Icon(
                      Icons.groups_2_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: Text(_ground.groundSide),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: AppColors.primaryLight,
                    side: BorderSide.none,
                  ),
                ),
              ],
              if (_ground.description.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _ground.description.trim(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
              if (_ground.amenities.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final amenity in _ground.amenities)
                      Chip(
                        label: Text(amenity),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.currency_exchange,
                      label: 'Base price',
                      value: PricingCalculator.formatPrice(_ground.basePrice),
                      caption: 'per slot',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.schedule,
                      label: 'Time slots',
                      value: '${_slots.length}',
                      caption: 'per day',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.timelapse_outlined,
                      label: 'Open hours',
                      value: _hoursLabel,
                      caption: 'daily',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              AppSection(
                title: 'Pricing rules',
                icon: Icons.tune,
                subtitle: 'Surcharges added on top of the base price',
                children: [
                  _BasePriceRow(basePrice: _ground.basePrice),
                  if (ruleRows.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (var i = 0; i < ruleRows.length; i++) ...[
                      ruleRows[i],
                      if (i != ruleRows.length - 1) const SizedBox(height: 8),
                    ],
                  ] else ...[
                    const SizedBox(height: 12),
                    const Text(
                      'No extra surcharges. Every slot uses the base price.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              AppSection(
                title: 'Time slots & prices',
                icon: Icons.timelapse_outlined,
                subtitle:
                    'Prices for ${DateFormat('EEEE').format(_selectedDay)}',
                trailing: IconButton(
                  onPressed: _pickDate,
                  icon: const Icon(
                    Icons.calendar_month,
                    color: AppColors.primary,
                  ),
                  tooltip: 'Pick a date',
                ),
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final day in _weekDays()) ...[
                          _DayChip(
                            label: DateFormat('EEE').format(day),
                            date: DateFormat('d').format(day),
                            selected: DateUtils.isSameDay(day, _selectedDay),
                            onTap: () => setState(() => _selectedDay = day),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_slots.isEmpty)
                    const _SlotsEmpty()
                  else
                    for (var i = 0; i < _slots.length; i++) ...[
                      _SlotRow(
                        slot: _slots[i],
                        price: _slotPrice(_slots[i], _selectedDay),
                      ),
                      if (i != _slots.length - 1) const SizedBox(height: 8),
                    ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildRuleRows(PricingRules rules) {
    final rows = <Widget>[];

    void add({
      required String title,
      required String window,
      required SurchargeRule rule,
      required IconData icon,
    }) {
      if (!rule.enabled) return;
      final amount = rule.type == SurchargeType.percent
          ? '+${PricingCalculator.formatPrice(rule.amount)}%'
          : '+${PricingCalculator.formatPrice(rule.amount)}';
      rows.add(
        _RuleRow(icon: icon, title: title, window: window, amount: amount),
      );
    }

    add(
      title: 'Morning surcharge',
      window: '${rules.morning.start} – ${rules.morning.end}',
      rule: rules.morning,
      icon: Icons.wb_sunny_outlined,
    );
    add(
      title: 'Night surcharge',
      window: '${rules.night.start} – ${rules.night.end}',
      rule: rules.night,
      icon: Icons.nights_stay_outlined,
    );
    add(
      title: 'Saturday surcharge',
      window: 'All day',
      rule: rules.saturday,
      icon: Icons.weekend_outlined,
    );
    for (final peak in rules.peakRules) {
      add(
        title: 'Peak hour',
        window: '${peak.start} – ${peak.end}',
        rule: peak,
        icon: Icons.local_fire_department_outlined,
      );
    }

    return rows;
  }
}

class _GroundCover extends StatefulWidget {
  const _GroundCover({required this.ground});

  final Ground ground;

  @override
  State<_GroundCover> createState() => _GroundCoverState();
}

class _GroundCoverState extends State<_GroundCover> {
  int _index = 0;

  @override
  void didUpdateWidget(covariant _GroundCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ground.id != widget.ground.id) {
      _index = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final urls = widget.ground.imageUrls;

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (urls.isEmpty)
                const _GroundCoverPlaceholder()
              else
                PageView.builder(
                  itemCount: urls.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) => Image.network(
                    urls[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _GroundCoverPlaceholder(),
                  ),
                ),
              Positioned(
                top: 12,
                right: 12,
                child: _StatusPill(
                  isActive: widget.ground.isActive,
                  onCover: true,
                ),
              ),
            ],
          ),
        ),
        if (urls.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < urls.length; i++)
                  Container(
                    height: 6,
                    width: i == _index ? 18 : 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == _index ? AppColors.primary : AppColors.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _GroundCoverPlaceholder extends StatelessWidget {
  const _GroundCoverPlaceholder();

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
        child: Icon(Icons.sports_soccer, size: 56, color: AppColors.primary),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isActive, this.onCover = false});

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

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final String caption;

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
            height: 32,
            width: 32,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: AppColors.primary),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BasePriceRow extends StatelessWidget {
  const _BasePriceRow({required this.basePrice});

  final double basePrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.currency_exchange,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Base price per slot',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
          ),
          Text(
            PricingCalculator.formatPrice(basePrice),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.icon,
    required this.title,
    required this.window,
    required this.amount,
  });

  final IconData icon;
  final String title;
  final String window;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  window,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.date,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String date;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.textSecondary;
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceBright,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: selected ? AppColors.primary : AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.slot, required this.price});

  final TimeSlot slot;
  final double price;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.schedule,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${slot.start} – ${slot.end}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                PricingCalculator.formatPrice(price),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  color: AppColors.primaryDark,
                ),
              ),
              const Text(
                'per slot',
                style: TextStyle(
                  fontSize: 10.5,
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

class _SlotsEmpty extends StatelessWidget {
  const _SlotsEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: const Column(
        children: [
          Icon(Icons.timelapse_outlined, color: AppColors.primary, size: 28),
          SizedBox(height: 8),
          Text(
            'No time slots configured',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            'Edit this ground to set opening hours and slot duration.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
