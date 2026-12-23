import 'package:flutter/material.dart';

import '../../../data/services/prayer_times_service.dart';

/// The illustration that represents each of the five daily prayers. Every waqt
/// has its own scene — Fajr (dawn) → Dhuhr (midday) → Asr → Maghrib (sunset) →
/// Isha (night). The sunrise/sunset markers reuse the nearest prayer's artwork.
String prayerImageAsset(PrayerKey key) {
  switch (key) {
    case PrayerKey.fajr:
    case PrayerKey.sunrise:
      return 'assets/images/prayers/fajr.jpg';
    case PrayerKey.dhuhr:
      return 'assets/images/prayers/dhuhr.jpg';
    case PrayerKey.asr:
      return 'assets/images/prayers/asr.jpg';
    case PrayerKey.maghrib:
    case PrayerKey.sunset:
      return 'assets/images/prayers/maghrib.jpg';
    case PrayerKey.isha:
      return 'assets/images/prayers/isha.jpg';
  }
}

/// Scene artwork for a segment image key (fajr, dhuhr, asr, maghrib, isha,
/// ishraq). Ishraq has its own golden-morning illustration; the forbidden
/// windows reuse the time-matched scene and add a muted veil (see [forbidden]).
String segmentImageAsset(String key) => 'assets/images/prayers/$key.jpg';

/// A subtle charcoal veil placed over a scene during a forbidden window, so the
/// banner reads as "no prayer now" without hiding the artwork.
class _ForbiddenVeil extends StatelessWidget {
  const _ForbiddenVeil();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x55241A14),
            Color(0x33140D0A),
            Color(0x66120A08),
          ],
          stops: [0, 0.5, 1],
        ),
      ),
    );
  }
}

/// The full illustrated prayer scene used on the Prayers hero. Pass [imageKey]
/// (a segment key) to show any period's artwork, or [prayer] for a plain farz
/// scene. Overlaid text relies on the hero's own scrim for contrast.
class MosqueScene extends StatelessWidget {
  const MosqueScene({
    super.key,
    this.prayer,
    this.imageKey,
    this.forbidden = false,
    this.borderRadius,
  });

  final PrayerKey? prayer;
  final String? imageKey;
  final bool forbidden;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final asset = imageKey != null
        ? segmentImageAsset(imageKey!)
        : prayerImageAsset(prayer ?? PrayerKey.fajr);
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(26),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            asset,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            alignment: Alignment.bottomCenter,
          ),
          if (forbidden) const Positioned.fill(child: _ForbiddenVeil()),
        ],
      ),
    );
  }
}

/// Compact version behind the home "Current prayer" card — the same per-period
/// artwork, cropped to fill behind the card's content.
class PrayerSkyBackdrop extends StatelessWidget {
  const PrayerSkyBackdrop({
    super.key,
    this.prayer,
    this.imageKey,
    this.forbidden = false,
    this.borderRadius,
  });

  final PrayerKey? prayer;
  final String? imageKey;
  final bool forbidden;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final asset = imageKey != null
        ? segmentImageAsset(imageKey!)
        : prayerImageAsset(prayer ?? PrayerKey.fajr);
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(30),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            asset,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            alignment: Alignment.center,
          ),
          if (forbidden) const Positioned.fill(child: _ForbiddenVeil()),
        ],
      ),
    );
  }
}
