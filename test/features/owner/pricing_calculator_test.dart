import 'package:flutter_test/flutter_test.dart';
import 'package:futsal_app/features/owner/domain/ground.dart';
import 'package:futsal_app/features/owner/domain/pricing_calculator.dart';

void main() {
  const baseRules = PricingRules(
    morning: SurchargeRule(
      enabled: true,
      start: '06:00',
      end: '12:00',
      type: SurchargeType.percent,
      amount: 10,
    ),
    night: SurchargeRule(
      enabled: true,
      start: '18:00',
      end: '23:59',
      type: SurchargeType.fixed,
      amount: 50,
    ),
    saturday: SurchargeRule(
      enabled: true,
      start: '00:00',
      end: '23:59',
      type: SurchargeType.percent,
      amount: 20,
    ),
  );

  test('no surcharge on a weekday afternoon', () {
    final breakdown = PricingCalculator.calculate(
      basePrice: 1000,
      rules: baseRules,
      start: DateTime(2026, 11, 24, 15),
    );
    expect(breakdown.morning, 0);
    expect(breakdown.night, 0);
    expect(breakdown.saturday, 0);
    expect(breakdown.total, 1000);
  });

  test('morning adds a percentage of the base price', () {
    final breakdown = PricingCalculator.calculate(
      basePrice: 1000,
      rules: baseRules,
      start: DateTime(2026, 11, 24, 8),
    );
    expect(breakdown.morning, 100);
    expect(breakdown.total, 1100);
  });

  test('night adds a fixed amount', () {
    final breakdown = PricingCalculator.calculate(
      basePrice: 1000,
      rules: baseRules,
      start: DateTime(2026, 11, 24, 22),
    );
    expect(breakdown.night, 50);
    expect(breakdown.total, 1050);
  });

  test('Saturday surcharge stacks with the time surcharge', () {
    final breakdown = PricingCalculator.calculate(
      basePrice: 1000,
      rules: baseRules,
      start: DateTime(2026, 11, 28, 8),
    );
    expect(breakdown.morning, 100);
    expect(breakdown.saturday, 200);
    expect(breakdown.total, 1300);
  });

  test('peak rules make 5-6 AM and 7-10 PM slots more expensive', () {
    final rules = baseRules.copyWithNight(
      const SurchargeRule(
        enabled: false,
        start: '18:00',
        end: '23:59',
        type: SurchargeType.fixed,
        amount: 50,
      ),
    );
    final early = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules,
      start: DateTime(2026, 11, 24, 5),
    );
    expect(early.peak, 100);
    expect(early.total, 1100);

    final evening = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules,
      start: DateTime(2026, 11, 24, 18),
    );
    expect(evening.peak, 200);
    expect(evening.total, 1200);

    final lateEvening = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules,
      start: DateTime(2026, 11, 24, 19),
    );
    expect(lateEvening.peak, 200);
    expect(lateEvening.total, 1200);

    final ninePm = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules,
      start: DateTime(2026, 11, 24, 21),
    );
    expect(ninePm.peak, 200);
    expect(ninePm.total, 1200);

    final tenPm = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules,
      start: DateTime(2026, 11, 24, 22),
    );
    expect(tenPm.peak, 0);
    expect(tenPm.total, 1000);
  });

  test('peak surcharge can be disabled by the owner', () {
    final rules = baseRules.copyWithNight(
      const SurchargeRule(
        enabled: false,
        start: '18:00',
        end: '23:59',
        type: SurchargeType.fixed,
        amount: 50,
      ),
    );
    final breakdown = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules.copyWithPeaks(const []),
      start: DateTime(2026, 11, 24, 18),
    );
    expect(breakdown.peak, 0);
    expect(breakdown.total, 1000);
  });

  test('saved rules without peak data fall back to higher peak rates', () {
    final rules = PricingRules.fromMap(null);
    expect(rules.peakRules.length, 3);
    final breakdown = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules,
      start: DateTime(2026, 11, 24, 5),
    );
    expect(breakdown.peak, greaterThan(0));
  });

  test('overnight night window wraps past midnight', () {
    final rules = baseRules.copyWithNight(
      const SurchargeRule(
        enabled: true,
        start: '22:00',
        end: '06:00',
        type: SurchargeType.fixed,
        amount: 30,
      ),
    );
    final afterMidnight = PricingCalculator.calculate(
      basePrice: 1000,
      rules: rules,
      start: DateTime(2026, 11, 24, 2),
    );
    expect(afterMidnight.night, 30);
  });
}

extension on PricingRules {
  PricingRules copyWithNight(SurchargeRule night) {
    return PricingRules(morning: morning, night: night, saturday: saturday);
  }

  PricingRules copyWithPeaks(List<SurchargeRule> peakRules) {
    return PricingRules(
      morning: morning,
      night: night,
      saturday: saturday,
      peakRules: peakRules,
    );
  }
}
