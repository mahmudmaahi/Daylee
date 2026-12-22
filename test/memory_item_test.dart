import 'package:flutter_test/flutter_test.dart';
import 'package:daylee/features/memories/models/memory_item.dart';

void main() {
  group('MemoryItem encode/decode', () {
    test('round-trips all fields', () {
      final m = MemoryItem(
        id: 'm1',
        title: 'Sunset at the lake',
        momentMs: 1700000000000,
        createdAtMs: 1700000005000,
        category: 'travel',
        media: const [
          MemoryMedia(fileName: 'a.jpg', isVideo: false),
          MemoryMedia(fileName: 'b.mp4', isVideo: true),
        ],
        lat: 23.81,
        lon: 90.41,
        place: 'Dhaka, Bangladesh',
        description: 'A calm evening.',
        tags: const ['calm', 'evening'],
        rating: 5,
        voicePath: 'vn_1.m4a',
        favorite: true,
        albumId: 'trip-2024',
      );

      final back = MemoryItem.decode(m.encode());
      expect(back, isNotNull);
      expect(back!.id, m.id);
      expect(back.title, m.title);
      expect(back.momentMs, m.momentMs);
      expect(back.createdAtMs, m.createdAtMs);
      expect(back.category, m.category);
      expect(back.media.length, 2);
      expect(back.media[1].fileName, 'b.mp4');
      expect(back.media[1].isVideo, true);
      expect(back.lat, m.lat);
      expect(back.lon, m.lon);
      expect(back.place, m.place);
      expect(back.description, m.description);
      expect(back.tags, m.tags);
      expect(back.rating, 5);
      expect(back.voicePath, 'vn_1.m4a');
      expect(back.favorite, true);
      expect(back.albumId, 'trip-2024');
    });

    test('round-trips a minimal memory (title only, nulls)', () {
      final m = MemoryItem(
        id: 'm2',
        title: 'Quick note',
        momentMs: 1,
        createdAtMs: 2,
        category: 'others',
      );
      final back = MemoryItem.decode(m.encode());
      expect(back, isNotNull);
      expect(back!.rating, isNull);
      expect(back.lat, isNull);
      expect(back.voicePath, isNull);
      expect(back.media, isEmpty);
      expect(back.tags, isEmpty);
      expect(back.favorite, false);
    });

    test('decode returns null on malformed / incomplete data', () {
      expect(MemoryItem.decode('{not json'), isNull);
      expect(MemoryItem.decode({'title': 'no id'}), isNull);
      expect(MemoryItem.decode(null), isNull);
    });

    test('moment exposes the editable date/time', () {
      final m = MemoryItem(
        id: 'm3',
        title: 't',
        momentMs: DateTime(2024, 6, 1, 9, 30).millisecondsSinceEpoch,
        createdAtMs: 0,
        category: 'daily life',
      );
      expect(m.moment, DateTime(2024, 6, 1, 9, 30));
    });
  });
}
