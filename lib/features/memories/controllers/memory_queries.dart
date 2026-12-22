import '../models/memory_item.dart';

/// Pure, side-effect-free queries over a list of memories. Kept separate
/// from the controller so they can be unit-tested without Hive.
class MemoryQueries {
  const MemoryQueries._();

  /// Newest moment first.
  static List<MemoryItem> recent(List<MemoryItem> items) {
    final out = [...items];
    out.sort((a, b) => b.momentMs.compareTo(a.momentMs));
    return out;
  }

  static List<MemoryItem> byCategory(List<MemoryItem> items, String category) {
    final c = category.trim().toLowerCase();
    return recent(items.where((m) => m.category.toLowerCase() == c).toList());
  }

  static List<MemoryItem> favorites(List<MemoryItem> items) =>
      recent(items.where((m) => m.favorite).toList());

  static List<MemoryItem> withLocation(List<MemoryItem> items) =>
      recent(items.where((m) => m.hasLocation).toList());

  /// Full-text match over title, description, category, tags and place.
  /// A blank query returns everything (recent order).
  static List<MemoryItem> search(List<MemoryItem> items, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return recent(items);
    bool hit(MemoryItem m) {
      if (m.title.toLowerCase().contains(q)) return true;
      if (m.description.toLowerCase().contains(q)) return true;
      if (m.category.toLowerCase().contains(q)) return true;
      if (m.place.toLowerCase().contains(q)) return true;
      for (final t in m.tags) {
        if (t.toLowerCase().contains(q)) return true;
      }
      return false;
    }

    return recent(items.where(hit).toList());
  }

  /// Memories from the same month+day in previous years (not the current
  /// year). Safe for Feb 29.
  static List<MemoryItem> onThisDay(List<MemoryItem> items, DateTime now) {
    return recent(items.where((m) {
      final d = m.moment;
      return d.month == now.month && d.day == now.day && d.year < now.year;
    }).toList());
  }

  /// Memories whose moment falls on the given calendar day.
  static List<MemoryItem> onDay(List<MemoryItem> items, DateTime day) {
    return recent(items.where((m) {
      final d = m.moment;
      return d.year == day.year && d.month == day.month && d.day == day.day;
    }).toList());
  }

  /// Every media file name referenced by the given memories — the set an
  /// orphan sweep must keep.
  static Set<String> mediaFileNames(List<MemoryItem> items) => {
        for (final m in items)
          for (final media in m.media) media.fileName,
      };

  /// All distinct tags, sorted alphabetically.
  static List<String> tagsOf(List<MemoryItem> items) {
    final set = <String>{};
    for (final m in items) {
      for (final t in m.tags) {
        if (t.trim().isNotEmpty) set.add(t);
      }
    }
    final list = set.toList()..sort();
    return list;
  }
}
