import 'dart:math';

import 'package:get/get.dart';

import '../../../data/services/hive_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/task_reminder_service.dart';
import '../../../data/services/voice_note_service.dart';
import '../../memories/models/memory_item.dart';
import '../models/task_item.dart';

enum TaskView { today, upcoming, all, done }

class TasksController extends GetxController {
  static const _listsKey = 'task_lists_v1';
  static const defaultLists = ['Personal', 'Work', 'Study', 'Home', 'Health', 'Shopping'];

  final items = <TaskItem>[].obs;
  final view = TaskView.today.obs;

  /// null = every list.
  final listFilter = Rxn<String>();
  final query = ''.obs;
  final customLists = <String>[].obs;

  final _rand = Random();

  @override
  void onInit() {
    super.onInit();
    customLists.assignAll(
      StorageService.getString(_listsKey).split('|').where((e) => e.isNotEmpty),
    );
    _load();
    _sweepVoiceOrphans();
  }

  /// Removes recording files left behind by tasks that no longer exist.
  /// Voice notes live in one shared folder, so memory voice notes are kept
  /// too (read straight from the memories box to avoid a controller dep).
  Future<void> _sweepVoiceOrphans() async {
    final keep = <String>{for (final t in items) ...t.voicePaths};
    try {
      final box = HiveService.box(HiveService.memoriesBox);
      for (final raw in box.values) {
        final v = MemoryItem.decode(raw)?.voicePath;
        if (v != null && v.isNotEmpty) keep.add(v);
      }
    } catch (_) {}
    await VoiceNoteService.sweepOrphans(keep);
  }

  List<String> get lists => [...defaultLists, ...customLists];

  Future<void> addList(String name) async {
    final n = name.trim();
    if (n.isEmpty || lists.any((e) => e.toLowerCase() == n.toLowerCase())) return;
    customLists.add(n);
    await StorageService.setString(_listsKey, customLists.join('|'));
  }

  void _load() {
    final box = HiveService.box(HiveService.tasksBox);
    items.assignAll([
      for (final raw in box.values)
        if (TaskItem.decode(raw) case final t?) t,
    ]);
  }

  // ── Views ───────────────────────────────────────────────────

  static int _byUrgency(TaskItem a, TaskItem b) {
    if (a.starred != b.starred) return a.starred ? -1 : 1;
    final ad = a.due, bd = b.due;
    if (ad != null && bd != null) {
      final c = ad.compareTo(bd);
      if (c != 0) return c;
    } else if (ad != null) {
      return -1;
    } else if (bd != null) {
      return 1;
    }
    final p = b.priority.index.compareTo(a.priority.index);
    return p != 0 ? p : a.createdAtMs.compareTo(b.createdAtMs);
  }

  bool _matches(TaskItem t) {
    final l = listFilter.value;
    if (l != null && t.listName != l) return false;
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return true;
    return t.title.toLowerCase().contains(q) ||
        t.notes.toLowerCase().contains(q) ||
        t.subtasks.any((s) => s.title.toLowerCase().contains(q));
  }

  List<TaskItem> get open => items.where((t) => !t.done).toList()..sort(_byUrgency);

  List<TaskItem> get overdue => open.where((t) => t.isOverdue && _matches(t)).toList();

  /// Due today, plus anything with no date when looking at Today.
  List<TaskItem> get today =>
      open.where((t) => t.isToday && !t.isOverdue && _matches(t)).toList();

  List<TaskItem> get anytime =>
      open.where((t) => t.due == null && _matches(t)).toList();

  List<TaskItem> get upcoming {
    final end = TaskItem.dayOf(DateTime.now());
    return open
        .where((t) => t.due != null && TaskItem.dayOf(t.due!).isAfter(end) && _matches(t))
        .toList();
  }

  List<TaskItem> get allOpen => open.where(_matches).toList();

  List<TaskItem> get completed =>
      items.where((t) => t.done && _matches(t)).toList()
        ..sort((a, b) => (b.completedAtMs ?? 0).compareTo(a.completedAtMs ?? 0));

  // ── Numbers for the summary ─────────────────────────────────

  int get overdueCount => items.where((t) => t.isOverdue).length;

  /// Tasks that belong to today: due today, overdue, or finished today.
  int get todayTotal {
    final d = TaskItem.dayOf(DateTime.now());
    return items.where((t) {
      if (t.done) {
        final c = t.completedAt;
        return c != null && TaskItem.dayOf(c) == d;
      }
      return t.isToday || t.isOverdue;
    }).length;
  }

  int get todayDone {
    final d = TaskItem.dayOf(DateTime.now());
    return items.where((t) {
      final c = t.completedAt;
      return t.done && c != null && TaskItem.dayOf(c) == d;
    }).length;
  }

  int get doneThisWeek {
    final start = TaskItem.dayOf(DateTime.now())
        .subtract(Duration(days: DateTime.now().weekday - 1));
    return items.where((t) {
      final c = t.completedAt;
      return t.done && c != null && !c.isBefore(start);
    }).length;
  }

  /// Open tasks for the Home card: overdue first, then today.
  List<TaskItem> get homeList => open.where((t) => t.isOverdue || t.isToday).toList();

  TaskItem? byId(String id) => items.firstWhereOrNull((t) => t.id == id);

  // ── Writing ─────────────────────────────────────────────────

  Future<void> _save(TaskItem t) async {
    await HiveService.box(HiveService.tasksBox).put(t.id, t.encode());
  }

  Future<TaskItem> add({
    required String title,
    String notes = '',
    DateTime? due,
    bool hasTime = false,
    TaskPriority priority = TaskPriority.normal,
    String listName = 'Personal',
    TaskRepeat repeat = TaskRepeat.none,
    int? reminderMin,
    List<SubTask> subtasks = const [],
    List<String> voicePaths = const [],
    bool starred = false,
  }) async {
    final t = TaskItem(
      id: '${DateTime.now().microsecondsSinceEpoch}-${_rand.nextInt(1 << 20)}',
      title: title.trim(),
      notes: notes.trim(),
      dueMs: due?.millisecondsSinceEpoch,
      hasTime: hasTime && due != null,
      priority: priority,
      listName: listName,
      repeat: due == null ? TaskRepeat.none : repeat,
      reminderMin: due == null ? null : reminderMin,
      subtasks: subtasks,
      voicePaths: voicePaths,
      starred: starred,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
      nid: 1 + _rand.nextInt(799999999),
    );
    await _save(t);
    _load();
    await TaskReminderService.sync(t);
    return t;
  }

  Future<void> save(TaskItem t) async {
    await _save(t);
    _load();
    await TaskReminderService.sync(t);
  }

  Future<void> delete(String id) async {
    final t = byId(id);
    await HiveService.box(HiveService.tasksBox).delete(id);
    _load();
    if (t != null) await TaskReminderService.cancel(t);
  }

  /// Puts back a task removed by mistake.
  Future<void> restoreDeleted(TaskItem t) => save(t);

  /// Ticks a task. A repeating task moves to its next date instead of
  /// disappearing, with its checklist reset.
  Future<void> toggle(TaskItem t) async {
    if (t.done) {
      await save(t.copyWith(done: false, completedAtMs: null));
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (t.repeat != TaskRepeat.none && t.due != null) {
      var next = t.repeat.next(t.due!);
      // Skip dates already in the past (e.g. a daily task ignored for days).
      final today = TaskItem.dayOf(DateTime.now());
      var guard = 0;
      while (TaskItem.dayOf(next).isBefore(today) && guard++ < 400) {
        next = t.repeat.next(next);
      }
      await save(
        t.copyWith(
          dueMs: next.millisecondsSinceEpoch,
          timesDone: t.timesDone + 1,
          completedAtMs: now,
          subtasks: [for (final s in t.subtasks) s.copyWith(done: false)],
        ),
      );
      return;
    }
    await save(
      t.copyWith(
        done: true,
        completedAtMs: now,
        timesDone: t.timesDone + 1,
        subtasks: [for (final s in t.subtasks) s.copyWith(done: true)],
      ),
    );
  }

  Future<void> toggleSub(TaskItem t, int index) async {
    final subs = [...t.subtasks];
    subs[index] = subs[index].copyWith(done: !subs[index].done);
    await save(t.copyWith(subtasks: subs));
  }

  Future<void> toggleStar(TaskItem t) => save(t.copyWith(starred: !t.starred));

  /// Moves an open task to a new day, keeping its time.
  Future<void> snooze(TaskItem t, DateTime day) {
    final old = t.due;
    final d = old == null
        ? DateTime(day.year, day.month, day.day)
        : DateTime(day.year, day.month, day.day, old.hour, old.minute);
    return save(t.copyWith(dueMs: d.millisecondsSinceEpoch));
  }

  Future<void> clearCompleted() async {
    for (final t in items.where((t) => t.done).toList()) {
      await delete(t.id);
    }
  }
}
