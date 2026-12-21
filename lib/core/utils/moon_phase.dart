import 'dart:math' as math;

/// Where the moon is in its cycle, worked out from the date alone (no network).
/// Accurate to well within a day, which is plenty to draw and name the phase.
class MoonPhase {
  const MoonPhase._(this.age, this.illumination);

  /// Days since the last new moon (0 .. 29.53).
  final double age;

  /// Share of the visible disc that is lit, 0 (new) .. 1 (full).
  final double illumination;

  double get fractionOfCycle => age / synodic;

  static const double synodic = 29.530588853;

  /// A known new moon: 6 Jan 2000, 18:14 UTC.
  static final DateTime _epoch = DateTime.utc(2000, 1, 6, 18, 14);

  static MoonPhase at(DateTime when) {
    final days = when.toUtc().difference(_epoch).inSeconds / 86400.0;
    var age = days % synodic;
    if (age < 0) age += synodic;
    final cycle = age / synodic;
    return MoonPhase._(age, (1 - math.cos(2 * math.pi * cycle)) / 2);
  }

  bool get waxing => age < synodic / 2;

  String get name {
    final c = fractionOfCycle;
    if (c < 0.03 || c > 0.97) return 'New moon';
    if (c < 0.22) return 'Waxing crescent';
    if (c < 0.28) return 'First quarter';
    if (c < 0.47) return 'Waxing gibbous';
    if (c < 0.53) return 'Full moon';
    if (c < 0.72) return 'Waning gibbous';
    if (c < 0.78) return 'Last quarter';
    return 'Waning crescent';
  }
}
