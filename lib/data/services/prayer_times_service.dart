import 'package:adhan/adhan.dart';

import 'location_service.dart';
import 'storage_service.dart';

enum PrayerKey { fajr, sunrise, dhuhr, asr, maghrib, sunset, isha }

extension PrayerKeyX on PrayerKey {
  String get id => name;

  /// The five obligatory prayers (sunrise is informational only).
  bool get isPrayer => this != PrayerKey.sunrise && this != PrayerKey.sunset;

  String label({bool friday = false}) {
    switch (this) {
      case PrayerKey.fajr:
        return 'Fajr';
      case PrayerKey.sunrise:
        return 'Sunrise';
      case PrayerKey.dhuhr:
        return friday ? 'Jumu\'ah' : 'Dhuhr';
      case PrayerKey.asr:
        return 'Asr';
      case PrayerKey.maghrib:
        return 'Maghrib';
      case PrayerKey.sunset:
        return 'Sunset';
      case PrayerKey.isha:
        return 'Isha';
    }
  }
}

class PrayerTimeEntry {
  const PrayerTimeEntry({
    required this.key,
    required this.name,
    required this.time,
  });

  final PrayerKey key;
  final String name;
  final DateTime time;
}

/// Where "now" sits in the prayer day: which prayer is active, when its
/// window ends and how far through it we are.
class PrayerStatus {
  const PrayerStatus({
    required this.current,
    required this.next,
    required this.windowStart,
    required this.windowEnd,
    required this.windowLabel,
    required this.now,
  });

  /// The prayer whose time is running now (null between sunrise and Dhuhr).
  final PrayerTimeEntry? current;

  /// The next obligatory prayer.
  final PrayerTimeEntry? next;
  final DateTime windowStart;
  final DateTime windowEnd;

  /// What the countdown counts down to, e.g. "Sunrise" or "Asr".
  final String windowLabel;
  final DateTime now;

  Duration get remaining {
    final d = windowEnd.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  double get progress {
    final total = windowEnd.difference(windowStart).inSeconds;
    if (total <= 0) return 0;
    return (now.difference(windowStart).inSeconds / total)
        .clamp(0.0, 1.0)
        .toDouble();
  }
}

/// What kind of period the banner is showing.
enum PrayerSegmentKind { prayer, nafl, forbidden }

/// A single, non-overlapping stretch of the prayer day used by the hero
/// banner: the five farz prayers plus Ishraq (the nafl window after sunrise)
/// and the three short forbidden windows. Together these tile the whole day,
/// so there is always exactly one "current" segment.
class PrayerSegment {
  const PrayerSegment({
    required this.label,
    this.sublabel,
    required this.imageKey,
    required this.kind,
    required this.start,
    required this.end,
    this.rakat = 0,
    this.prayerKey,
  });

  final String label;

  /// Secondary line, e.g. the specific forbidden window ("Midday (Zawal)").
  final String? sublabel;

  /// Scene artwork key: fajr, dhuhr, asr, maghrib, isha or ishraq.
  final String imageKey;
  final PrayerSegmentKind kind;
  final DateTime start;
  final DateTime end;
  final int rakat;

  /// The farz key when [kind] is a prayer, for reminders and the times list.
  final PrayerKey? prayerKey;

  bool get isForbidden => kind == PrayerSegmentKind.forbidden;
  bool get isPrayer => kind == PrayerSegmentKind.prayer;

  Duration remaining(DateTime now) {
    final d = end.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  double progressAt(DateTime now) {
    final total = end.difference(start).inSeconds;
    if (total <= 0) return 0;
    return (now.difference(start).inSeconds / total).clamp(0.0, 1.0).toDouble();
  }
}

/// Where "now" falls on the full-day segment timeline.
class PrayerSegmentStatus {
  const PrayerSegmentStatus({
    required this.current,
    required this.next,
    required this.now,
  });

  final PrayerSegment current;
  final PrayerSegment next;
  final DateTime now;

  Duration get remaining => current.remaining(now);
  double get progress => current.progressAt(now);
}

class PrayerMethodOption {
  const PrayerMethodOption(this.id, this.label, this.method);

  final String id;
  final String label;
  final CalculationMethod method;
}

/// Offline prayer time calculation (adhan) plus the user's preferences.
class PrayerTimesService {
  PrayerTimesService._();

  static const String autoKey = 'prayer_auto_v1';
  static const String methodKey = 'prayer_method_v1';
  static const String madhabKey = 'prayer_madhab_v1';
  static const String leadKey = 'prayer_lead_min_v1';
  static const String atTimeKey = 'prayer_at_time_v1';

  static const List<PrayerMethodOption> methods = [
    // Bangladesh's Islamic Foundation timetable follows the University of
    // Islamic Sciences, Karachi angles (Fajr 18 deg, Isha 18 deg) with the
    // Hanafi Asr. Use the per-prayer minute adjustments to match its printed
    // table exactly for your district.
    PrayerMethodOption('ifb', 'Islamic Foundation Bangladesh (Karachi 18°, Hanafi)',
        CalculationMethod.karachi),
    PrayerMethodOption('karachi', 'Karachi (Pakistan, India)',
        CalculationMethod.karachi),
    PrayerMethodOption('mwl', 'Muslim World League',
        CalculationMethod.muslim_world_league),
    PrayerMethodOption('egyptian', 'Egyptian General Authority',
        CalculationMethod.egyptian),
    PrayerMethodOption('umm_al_qura', 'Umm al-Qura (Makkah)',
        CalculationMethod.umm_al_qura),
    PrayerMethodOption('north_america', 'ISNA (North America)',
        CalculationMethod.north_america),
    PrayerMethodOption('singapore', 'Singapore / Malaysia',
        CalculationMethod.singapore),
    PrayerMethodOption('turkey', 'Turkey (Diyanet)', CalculationMethod.turkey),
  ];

  static const List<int> leadOptions = [0, 5, 10, 15, 20, 30];

  static bool get autoEnabled => StorageService.getBool(autoKey, fallback: true);

  static String get methodId =>
      StorageService.getString(methodKey, fallback: 'ifb');

  static PrayerMethodOption get methodOption => methods.firstWhere(
    (m) => m.id == methodId,
    orElse: () => methods.first,
  );

  /// Hanafi is the norm in Bangladesh; Shafi'i/Maliki/Hanbali use `shafi`.
  static bool get hanafi =>
      StorageService.getString(madhabKey, fallback: 'hanafi') == 'hanafi';

  static int get leadMinutes =>
      StorageService.getInt(leadKey, fallback: 10).clamp(0, 120).toInt();

  static bool get notifyAtTime =>
      StorageService.getBool(atTimeKey, fallback: true);

  /// Per-prayer minute offset, e.g. +10 to follow the local masjid jamaat.
  static int offset(PrayerKey key) =>
      StorageService.getInt('prayer_adj_${key.id}').clamp(-60, 60).toInt();

  static Future<void> setOffset(PrayerKey key, int minutes) =>
      StorageService.setInt('prayer_adj_${key.id}', minutes.clamp(-60, 60).toInt());

  static bool remindFor(PrayerKey key) =>
      StorageService.getBool('prayer_remind_${key.id}', fallback: true);

  static Future<void> setRemindFor(PrayerKey key, bool value) =>
      StorageService.setBool('prayer_remind_${key.id}', value);

  static Future<void> setAuto(bool v) => StorageService.setBool(autoKey, v);
  static Future<void> setMethod(String id) =>
      StorageService.setString(methodKey, id);
  static Future<void> setHanafi(bool v) =>
      StorageService.setString(madhabKey, v ? 'hanafi' : 'shafi');
  static Future<void> setLead(int v) => StorageService.setInt(leadKey, v);
  static Future<void> setNotifyAtTime(bool v) =>
      StorageService.setBool(atTimeKey, v);

  static CalculationParameters _parameters() {
    final params = methodOption.method.getParameters();
    params.madhab = hanafi ? Madhab.hanafi : Madhab.shafi;
    params.adjustments.fajr = offset(PrayerKey.fajr);
    params.adjustments.sunrise = offset(PrayerKey.sunrise);
    params.adjustments.dhuhr = offset(PrayerKey.dhuhr);
    params.adjustments.asr = offset(PrayerKey.asr);
    params.adjustments.maghrib = offset(PrayerKey.maghrib);
    params.adjustments.isha = offset(PrayerKey.isha);
    return params;
  }

  /// All six times for [date] in the device time zone.
  static List<PrayerTimeEntry> forDate(DateTime date, {AppLocation? location}) {
    final loc = location ?? LocationService.cached;
    final times = PrayerTimes(
      Coordinates(loc.latitude, loc.longitude),
      DateComponents(date.year, date.month, date.day),
      _parameters(),
    );
    final friday = date.weekday == DateTime.friday;
    DateTime local(DateTime t) => t.toLocal();
    PrayerTimeEntry entry(PrayerKey key, DateTime t) => PrayerTimeEntry(
      key: key,
      name: key.label(friday: friday),
      time: local(t),
    );
    // Sunset is the astronomical sunset: Maghrib without the user's own
    // minute adjustment.
    final sunset = local(times.maghrib).subtract(
      Duration(minutes: offset(PrayerKey.maghrib)),
    );
    return [
      entry(PrayerKey.fajr, times.fajr),
      entry(PrayerKey.sunrise, times.sunrise),
      entry(PrayerKey.dhuhr, times.dhuhr),
      entry(PrayerKey.asr, times.asr),
      entry(PrayerKey.maghrib, times.maghrib),
      PrayerTimeEntry(key: PrayerKey.sunset, name: 'Sunset', time: sunset),
      entry(PrayerKey.isha, times.isha),
    ];
  }

  /// The next obligatory prayer after [now].
  static PrayerTimeEntry? next({DateTime? now}) {
    final moment = now ?? DateTime.now();
    for (var i = 0; i < 3; i++) {
      final day = DateTime(moment.year, moment.month, moment.day + i);
      for (final entry in forDate(day)) {
        if (entry.key.isPrayer && entry.time.isAfter(moment)) return entry;
      }
    }
    return null;
  }

  /// The prayer whose window we are currently in (last one that started).
  static PrayerTimeEntry? current({DateTime? now}) {
    final moment = now ?? DateTime.now();
    PrayerTimeEntry? last;
    for (var i = -1; i <= 0; i++) {
      final day = DateTime(moment.year, moment.month, moment.day + i);
      for (final entry in forDate(day)) {
        if (entry.key.isPrayer && !entry.time.isAfter(moment)) last = entry;
      }
    }
    return last;
  }

  /// Active prayer, the end of its window and progress through it.
  ///
  /// Windows: Fajr runs to sunrise, Dhuhr to Asr, Asr to Maghrib, Maghrib to
  /// Isha and Isha to the next Fajr. Between sunrise and Dhuhr no prayer is
  /// active, so the window shown is "until Dhuhr".
  static PrayerStatus status({DateTime? now}) {
    final moment = now ?? DateTime.now();
    final timeline = <PrayerTimeEntry>[];
    for (var i = -1; i <= 2; i++) {
      final day = DateTime(moment.year, moment.month, moment.day + i);
      for (final e in forDate(day)) {
        if (e.key != PrayerKey.sunset) timeline.add(e);
      }
    }
    timeline.sort((a, b) => a.time.compareTo(b.time));

    PrayerTimeEntry? last;
    PrayerTimeEntry? following;
    for (final e in timeline) {
      if (!e.time.isAfter(moment)) {
        last = e;
      } else {
        following = e;
        break;
      }
    }
    last ??= timeline.first;
    following ??= timeline.last;

    PrayerTimeEntry? upcoming;
    for (final e in timeline) {
      if (e.key.isPrayer && e.time.isAfter(moment)) {
        upcoming = e;
        break;
      }
    }

    return PrayerStatus(
      current: last.key.isPrayer ? last : null,
      next: upcoming,
      windowStart: last.time,
      windowEnd: following.time,
      windowLabel: following.name,
      now: moment,
    );
  }

  /// The ordered, non-overlapping segments that tile [day]: the farz prayers
  /// plus Ishraq and the forbidden windows. Isha runs to the next day's Fajr.
  static List<PrayerSegment> _daySegments(DateTime day) {
    final t = {for (final e in forDate(day)) e.key: e.time};
    final fajr = t[PrayerKey.fajr]!;
    final sunrise = t[PrayerKey.sunrise]!;
    final dhuhr = t[PrayerKey.dhuhr]!;
    final asr = t[PrayerKey.asr]!;
    final maghrib = t[PrayerKey.maghrib]!;
    final sunset = t[PrayerKey.sunset]!;
    final isha = t[PrayerKey.isha]!;
    final tomorrow = DateTime(day.year, day.month, day.day + 1);
    final nextFajr =
        forDate(tomorrow).firstWhere((e) => e.key == PrayerKey.fajr).time;
    final friday = day.weekday == DateTime.friday;

    // Forbidden windows: ~15 min after sunrise, the few minutes before Dhuhr
    // (Zawal), and sunrise-of-Asr down to Maghrib (before sunset).
    final afterSunriseEnd = sunrise.add(const Duration(minutes: 15));
    final zawalStart = dhuhr.subtract(const Duration(minutes: 6));

    return [
      PrayerSegment(
        label: 'Fajr',
        imageKey: 'fajr',
        kind: PrayerSegmentKind.prayer,
        start: fajr,
        end: sunrise,
        rakat: 2,
        prayerKey: PrayerKey.fajr,
      ),
      PrayerSegment(
        label: 'Forbidden time',
        sublabel: 'After sunrise',
        imageKey: 'fajr',
        kind: PrayerSegmentKind.forbidden,
        start: sunrise,
        end: afterSunriseEnd,
      ),
      PrayerSegment(
        label: 'Ishraq',
        sublabel: 'Nafl • after sunrise',
        imageKey: 'ishraq',
        kind: PrayerSegmentKind.nafl,
        start: afterSunriseEnd,
        end: zawalStart,
      ),
      PrayerSegment(
        label: 'Forbidden time',
        sublabel: 'Midday (Zawal)',
        imageKey: 'dhuhr',
        kind: PrayerSegmentKind.forbidden,
        start: zawalStart,
        end: dhuhr,
      ),
      PrayerSegment(
        label: friday ? "Jumu'ah" : 'Dhuhr',
        imageKey: 'dhuhr',
        kind: PrayerSegmentKind.prayer,
        start: dhuhr,
        end: asr,
        rakat: 4,
        prayerKey: PrayerKey.dhuhr,
      ),
      PrayerSegment(
        label: 'Asr',
        imageKey: 'asr',
        kind: PrayerSegmentKind.prayer,
        start: asr,
        end: sunset,
        rakat: 4,
        prayerKey: PrayerKey.asr,
      ),
      PrayerSegment(
        label: 'Forbidden time',
        sublabel: 'Before sunset',
        imageKey: 'maghrib',
        kind: PrayerSegmentKind.forbidden,
        start: sunset,
        end: maghrib,
      ),
      PrayerSegment(
        label: 'Maghrib',
        imageKey: 'maghrib',
        kind: PrayerSegmentKind.prayer,
        start: maghrib,
        end: isha,
        rakat: 3,
        prayerKey: PrayerKey.maghrib,
      ),
      PrayerSegment(
        label: 'Isha',
        imageKey: 'isha',
        kind: PrayerSegmentKind.prayer,
        start: isha,
        end: nextFajr,
        rakat: 4,
        prayerKey: PrayerKey.isha,
      ),
    ];
  }

  /// Which segment "now" falls in, and the one that follows it. Builds
  /// yesterday → tomorrow so the window around midnight (Isha) resolves.
  static PrayerSegmentStatus segmentNow({DateTime? now}) {
    final moment = now ?? DateTime.now();
    final all = <PrayerSegment>[];
    for (var i = -1; i <= 1; i++) {
      final day = DateTime(moment.year, moment.month, moment.day + i);
      all.addAll(_daySegments(day));
    }
    all.sort((a, b) => a.start.compareTo(b.start));

    var idx = -1;
    for (var j = 0; j < all.length; j++) {
      if (!all[j].start.isAfter(moment) && all[j].end.isAfter(moment)) {
        idx = j;
        break;
      }
    }
    if (idx < 0) idx = 0;
    final current = all[idx];
    final next = idx + 1 < all.length ? all[idx + 1] : all[idx];
    return PrayerSegmentStatus(current: current, next: next, now: moment);
  }
}
