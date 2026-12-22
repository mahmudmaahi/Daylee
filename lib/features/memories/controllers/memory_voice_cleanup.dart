/// Decides which voice-note files to delete when a memory is saved or the
/// editor is cancelled. Pure so it can be unit-tested, and — critically —
/// so the persisted original is never deleted from disk before (or unless)
/// the box write that drops its reference actually happens.
class MemoryVoiceCleanup {
  const MemoryVoiceCleanup._();

  /// Files to delete AFTER a successful save. [original] is the voice note
  /// the saved memory had (null for a new memory); [current] is what is being
  /// saved now; [recorded] is every clip recorded during this edit session.
  /// The current clip is always kept.
  static Set<String> onSave({
    required String? original,
    required String? current,
    required Set<String> recorded,
  }) {
    final del = <String>{
      ...recorded,
      if (original != null) original,
    };
    if (current != null) del.remove(current);
    return del;
  }

  /// Files to delete when the editor is dismissed WITHOUT saving: only clips
  /// recorded this session, never the persisted original (the box still
  /// references it).
  static Set<String> onCancel({
    required String? original,
    required Set<String> recorded,
  }) {
    final del = {...recorded};
    if (original != null) del.remove(original);
    return del;
  }
}
