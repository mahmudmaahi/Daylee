import 'package:daylee/core/utils/moon_phase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('phases around a real full moon', () {
    final full = MoonPhase.at(DateTime.utc(2026, 12, 24, 1, 28));
    expect(full.illumination, greaterThan(0.98));
    expect(full.name, 'Full moon');

    final before = MoonPhase.at(DateTime.utc(2026, 12, 22, 12));
    expect(before.waxing, isTrue);
    expect(before.name, 'Waxing gibbous');

    final newMoon = MoonPhase.at(DateTime.utc(2026, 12, 9, 23, 52));
    expect(newMoon.illumination, lessThan(0.02));
    expect(newMoon.name, 'New moon');
  });
}
