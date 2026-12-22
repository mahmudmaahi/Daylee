import 'package:flutter_test/flutter_test.dart';
import 'package:daylee/features/memories/models/memory_item.dart';
import 'package:daylee/features/memories/controllers/memory_queries.dart';

void main() {
  test('mediaFileNames collects every referenced file, across memories', () {
    final items = [
      MemoryItem(
        id: 'a',
        title: 'a',
        momentMs: 1,
        createdAtMs: 1,
        category: 'food',
        media: const [
          MemoryMedia(fileName: 'p1.jpg', isVideo: false),
          MemoryMedia(fileName: 'v1.mp4', isVideo: true),
        ],
      ),
      MemoryItem(
        id: 'b',
        title: 'b',
        momentMs: 2,
        createdAtMs: 2,
        category: 'travel',
        media: const [MemoryMedia(fileName: 'p2.jpg', isVideo: false)],
      ),
      MemoryItem(
        id: 'c',
        title: 'c (no media)',
        momentMs: 3,
        createdAtMs: 3,
        category: 'others',
      ),
    ];

    final keep = MemoryQueries.mediaFileNames(items);
    expect(keep, {'p1.jpg', 'v1.mp4', 'p2.jpg'});
    // An unrelated leftover file is not in the keep-set → it would be swept.
    expect(keep.contains('orphan.jpg'), isFalse);
  });

  test('mediaFileNames is empty when nothing has media', () {
    final items = [
      MemoryItem(
          id: 'x', title: 'x', momentMs: 1, createdAtMs: 1, category: 'others'),
    ];
    expect(MemoryQueries.mediaFileNames(items), isEmpty);
  });
}
