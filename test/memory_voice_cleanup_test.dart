import 'package:flutter_test/flutter_test.dart';
import 'package:daylee/features/memories/controllers/memory_voice_cleanup.dart';

void main() {
  group('MemoryVoiceCleanup.onSave — delete orphans only after the box write', () {
    test('replacing the original keeps the new clip, deletes the old', () {
      final del = MemoryVoiceCleanup.onSave(
          original: 'A.m4a', current: 'B.m4a', recorded: {'B.m4a'});
      expect(del, {'A.m4a'});
    });

    test('new memory with a fresh recording deletes nothing', () {
      final del = MemoryVoiceCleanup.onSave(
          original: null, current: 'B.m4a', recorded: {'B.m4a'});
      expect(del, isEmpty);
    });

    test('clearing the original deletes the original', () {
      final del = MemoryVoiceCleanup.onSave(
          original: 'A.m4a', current: null, recorded: {});
      expect(del, {'A.m4a'});
    });

    test('recording twice keeps only the newest, deletes both the old original and the superseded take', () {
      final del = MemoryVoiceCleanup.onSave(
          original: 'A.m4a', current: 'C.m4a', recorded: {'B.m4a', 'C.m4a'});
      expect(del, {'A.m4a', 'B.m4a'});
    });

    test('unchanged original deletes nothing', () {
      final del = MemoryVoiceCleanup.onSave(
          original: 'A.m4a', current: 'A.m4a', recorded: {});
      expect(del, isEmpty);
    });
  });

  group('MemoryVoiceCleanup.onCancel — never delete the persisted original', () {
    test('cancel after replacing deletes the new take, keeps the original', () {
      final del = MemoryVoiceCleanup.onCancel(
          original: 'A.m4a', recorded: {'B.m4a'});
      expect(del, {'B.m4a'});
    });

    test('cancel on a new memory deletes the session recording', () {
      final del =
          MemoryVoiceCleanup.onCancel(original: null, recorded: {'B.m4a'});
      expect(del, {'B.m4a'});
    });

    test('cancel never deletes the original even if it was re-selected', () {
      final del = MemoryVoiceCleanup.onCancel(
          original: 'A.m4a', recorded: {'A.m4a', 'B.m4a'});
      expect(del, {'B.m4a'});
    });
  });
}
