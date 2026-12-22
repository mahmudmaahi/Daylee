import 'dart:convert';

import 'package:flutter/material.dart';

enum TaskPriority { low, normal, high, urgent }

extension TaskPriorityX on TaskPriority {
  String get label => switch (this) {
    TaskPriority.low => 'Low',
    TaskPriority.normal => 'Normal',
    TaskPriority.high => 'High',
    TaskPriority.urgent => 'Urgent',
  };

  Color get color => switch (this) {
    TaskPriority.low => const Color(0xFF94A3B8),
    TaskPriority.normal => const Color(0xFF60A5FA),
    TaskPriority.high => const Color(0xFFF59E0B),
    TaskPriority.urgent => const Color(0xFFEF4444),
  };
}

enum TaskRepeat { none, daily, weekdays, weekly, monthly }

extension TaskRepeatX on TaskRepeat {
  String get label => switch (this) {
    TaskRepeat.none => 'Does not repeat',
    TaskRepeat.daily => 'Every day',
    TaskRepeat.weekdays => 'Weekdays',
    TaskRepeat.weekly => 'Every week',
    TaskRepeat.monthly => 'Every month',
  };

  /// The next due date after [from].
  DateTime next(DateTime from) {
    switch (this) {
      case TaskRepeat.none:
        return from;
      case TaskRepeat.daily:
        return DateTime(from.year, from.month, from.day + 1, from.hour, from.minute);
      case TaskRepeat.weekdays:
        var d = DateTime(from.year, from.month, from.day + 1, from.hour, from.minute);
        while (d.weekday > 5) {
          d = DateTime(d.year, d.month, d.day + 1, d.hour, d.minute);
        }
        return d;
      case TaskRepeat.weekly:
        return DateTime(from.year, from.month, from.day + 7, from.hour, from.minute);
      case TaskRepeat.monthly:
        // Keep the day of month, clamped to the length of the next month.
        final lastDay = DateTime(from.year, from.month + 2, 0).day;
        final day = from.day > lastDay ? lastDay : from.day;
        return DateTime(from.year, from.month + 1, day, from.hour, from.minute);
    }
  }
}

class SubTask {
  const SubTask({required this.title, this.done = false});

  final String title;
  final bool done;

  SubTask copyWith({String? title, bool? done}) =>
      SubTask(title: title ?? this.title, done: done ?? this.done);

  Map<String, dynamic> toMap() => {'t': title, 'd': done};

  static SubTask fromMap(Map m) =>
      SubTask(title: (m['t'] as String?) ?? '', done: m['d'] == true);
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.createdAtMs,
    required this.nid,
    this.notes = '',
    this.dueMs,
    this.hasTime = false,
    this.priority = TaskPriority.normal,
    this.listName = 'Personal',
    this.repeat = TaskRepeat.none,
    this.reminderMin,
    this.subtasks = const [],
    this.voicePaths = const [],
    this.starred = false,
    this.done = false,
    this.completedAtMs,
    this.timesDone = 0,
  });

  final String id;
  final String title;
  final String notes;

  /// Due moment. When [hasTime] is false only the date counts.
  final int? dueMs;
  final bool hasTime;
  final TaskPriority priority;
  final String listName;
  final TaskRepeat repeat;

  /// Minutes before the due time to remind (0 = at the time). Null = none.
  final int? reminderMin;
  final List<SubTask> subtasks;

  /// Filenames (in the app documents dir) of recorded voice notes.
  final List<String> voicePaths;
  final bool starred;
  final bool done;
  final int? completedAtMs;

  /// How many times a repeating task has been completed.
  final int timesDone;
  final int createdAtMs;

  /// Stable id of this task's notification.
  final int nid;

  DateTime? get due =>
      dueMs == null ? null : DateTime.fromMillisecondsSinceEpoch(dueMs!);

  DateTime? get completedAt => completedAtMs == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(completedAtMs!);

  int get subDone => subtasks.where((s) => s.done).length;
  double get subProgress =>
      subtasks.isEmpty ? 0 : subDone / subtasks.length;

  static DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get isOverdue {
    if (done || due == null) return false;
    final d = due!;
    final now = DateTime.now();
    return hasTime ? d.isBefore(now) : dayOf(d).isBefore(dayOf(now));
  }

  bool get isToday =>
      due != null && dayOf(due!) == dayOf(DateTime.now());

  TaskItem copyWith({
    String? title,
    String? notes,
    Object? dueMs = _keep,
    bool? hasTime,
    TaskPriority? priority,
    String? listName,
    TaskRepeat? repeat,
    Object? reminderMin = _keep,
    List<SubTask>? subtasks,
    List<String>? voicePaths,
    bool? starred,
    bool? done,
    Object? completedAtMs = _keep,
    int? timesDone,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      dueMs: identical(dueMs, _keep) ? this.dueMs : dueMs as int?,
      hasTime: hasTime ?? this.hasTime,
      priority: priority ?? this.priority,
      listName: listName ?? this.listName,
      repeat: repeat ?? this.repeat,
      reminderMin: identical(reminderMin, _keep)
          ? this.reminderMin
          : reminderMin as int?,
      subtasks: subtasks ?? this.subtasks,
      voicePaths: voicePaths ?? this.voicePaths,
      starred: starred ?? this.starred,
      done: done ?? this.done,
      completedAtMs: identical(completedAtMs, _keep)
          ? this.completedAtMs
          : completedAtMs as int?,
      timesDone: timesDone ?? this.timesDone,
      createdAtMs: createdAtMs,
      nid: nid,
    );
  }

  static const Object _keep = Object();

  String encode() => jsonEncode({
    'id': id,
    'title': title,
    'notes': notes,
    'due': dueMs,
    'time': hasTime,
    'pri': priority.name,
    'list': listName,
    'rep': repeat.name,
    'rem': reminderMin,
    'subs': subtasks.map((s) => s.toMap()).toList(),
    'voice': voicePaths,
    'star': starred,
    'done': done,
    'doneAt': completedAtMs,
    'times': timesDone,
    'created': createdAtMs,
    'nid': nid,
  });

  static TaskItem? decode(Object? raw) {
    try {
      final m = raw is String
          ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
          : Map<String, dynamic>.from(raw as Map);
      return TaskItem(
        id: m['id'] as String,
        title: (m['title'] as String?) ?? '',
        notes: (m['notes'] as String?) ?? '',
        dueMs: (m['due'] as num?)?.toInt(),
        hasTime: m['time'] == true,
        priority: TaskPriority.values.firstWhere(
          (e) => e.name == m['pri'],
          orElse: () => TaskPriority.normal,
        ),
        listName: (m['list'] as String?) ?? 'Personal',
        repeat: TaskRepeat.values.firstWhere(
          (e) => e.name == m['rep'],
          orElse: () => TaskRepeat.none,
        ),
        reminderMin: (m['rem'] as num?)?.toInt(),
        subtasks: [
          for (final s in (m['subs'] as List? ?? const []))
            SubTask.fromMap(s as Map),
        ],
        voicePaths: [
          for (final v in (m['voice'] as List? ?? const [])) v as String,
        ],
        starred: m['star'] == true,
        done: m['done'] == true,
        completedAtMs: (m['doneAt'] as num?)?.toInt(),
        timesDone: ((m['times'] as num?) ?? 0).toInt(),
        createdAtMs: ((m['created'] as num?) ?? 0).toInt(),
        nid: ((m['nid'] as num?) ?? 1).toInt(),
      );
    } catch (_) {
      return null;
    }
  }
}
