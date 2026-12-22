import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import '../../../data/services/hive_service.dart';
import '../../../data/services/memory_media_service.dart';
import '../../../data/services/voice_note_service.dart';
import '../../tasks/models/task_item.dart';
import '../models/memory_item.dart';
import 'memory_queries.dart';

class MemoriesController extends GetxController {
  final items = <MemoryItem>[].obs;
  final query = ''.obs;

  static const _uuid = Uuid();

  @override
  void onInit() {
    super.onInit();
    _load();
    _prepare();
  }

  Future<void> _prepare() async {
    await MemoryMediaService.prepare();
    items.refresh(); // thumbnails can resolve their files now
    await _sweepOrphans();
    await _sweepVoiceOrphans();
  }

  void _load() {
    final box = HiveService.box(HiveService.memoriesBox);
    final list = <MemoryItem>[
      for (final raw in box.values)
        if (MemoryItem.decode(raw) case final m?) m,
    ];
    items.assignAll(MemoryQueries.recent(list));
  }

  // ── Queries ─────────────────────────────────────────────────

  List<MemoryItem> get recent => MemoryQueries.recent(items);
  List<MemoryItem> get favorites => MemoryQueries.favorites(items);
  List<MemoryItem> get withLocation => MemoryQueries.withLocation(items);
  List<MemoryItem> byCategory(String c) => MemoryQueries.byCategory(items, c);
  List<MemoryItem> onThisDay([DateTime? now]) =>
      MemoryQueries.onThisDay(items, now ?? DateTime.now());
  List<MemoryItem> onDay(DateTime day) => MemoryQueries.onDay(items, day);
  List<String> get allTags => MemoryQueries.tagsOf(items);

  List<MemoryItem> get visible => MemoryQueries.search(items, query.value);

  MemoryItem? byId(String id) => items.firstWhereOrNull((e) => e.id == id);

  /// Count of memories per category, for the home category row. Normalizes
  /// the same way [MemoryQueries.byCategory] does so counts and filters agree.
  int countFor(String category) {
    final c = category.trim().toLowerCase();
    return items.where((m) => m.category.trim().toLowerCase() == c).length;
  }

  // ── Writing ─────────────────────────────────────────────────

  Future<void> _put(MemoryItem m) async =>
      HiveService.box(HiveService.memoriesBox).put(m.id, m.encode());

  /// Creates a new memory. Only [title] (or media) need be meaningful.
  Future<MemoryItem> add({
    required String title,
    DateTime? moment,
    String category = 'others',
    List<MemoryMedia> media = const [],
    double? lat,
    double? lon,
    String place = '',
    String description = '',
    List<String> tags = const [],
    int? rating,
    String? voicePath,
    bool favorite = false,
  }) async {
    final now = DateTime.now();
    final item = MemoryItem(
      id: _uuid.v4(),
      title: title.trim(),
      momentMs: (moment ?? now).millisecondsSinceEpoch,
      createdAtMs: now.millisecondsSinceEpoch,
      category: category,
      media: media,
      lat: lat,
      lon: lon,
      place: place.trim(),
      description: description.trim(),
      tags: tags,
      rating: rating,
      voicePath: voicePath,
      favorite: favorite,
    );
    await _put(item);
    _load();
    return item;
  }

  Future<void> updateItem(MemoryItem m) async {
    await _put(m);
    _load();
  }

  Future<void> toggleFavorite(String id) async {
    final m = byId(id);
    if (m == null) return;
    await updateItem(m.copyWith(favorite: !m.favorite));
  }

  Future<void> delete(String id) async {
    final m = byId(id);
    if (m != null) {
      await MemoryMediaService.deleteFiles(m.media);
      final v = m.voicePath;
      if (v != null && v.isNotEmpty) {
        try {
          await VoiceNoteService.deleteFile(v);
        } catch (_) {}
      }
    }
    await HiveService.box(HiveService.memoriesBox).delete(id);
    _load();
  }

  /// Removes media files left behind by memories that no longer exist.
  Future<void> _sweepOrphans() async {
    await MemoryMediaService.sweepOrphans(MemoryQueries.mediaFileNames(items));
  }

  /// The voice_notes/ folder is shared with tasks. Sweep it with a keep-set
  /// that spans BOTH features, so it is cleaned even when the Tasks tab is off
  /// (the tasks controller, which also sweeps it, may never be instantiated).
  Future<void> _sweepVoiceOrphans() async {
    final keep = <String>{
      for (final m in items)
        if (m.voicePath != null && m.voicePath!.isNotEmpty) m.voicePath!,
    };
    try {
      final box = HiveService.box(HiveService.tasksBox);
      for (final raw in box.values) {
        keep.addAll(TaskItem.decode(raw)?.voicePaths ?? const []);
      }
    } catch (_) {}
    await VoiceNoteService.sweepOrphans(keep);
  }
}
