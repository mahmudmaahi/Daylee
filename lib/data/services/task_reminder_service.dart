import '../../features/tasks/models/task_item.dart';
import 'hive_service.dart';
import 'notification_center.dart';
import 'notification_service.dart';

/// Schedules one notification per task that has a due date and a reminder.
/// Ids live in their own range so they never clash with prayer reminders.
class TaskReminderService {
  TaskReminderService._();

  static const int idBase = 1200000000;
  static const int idSpan = 800000000;

  static int notificationId(TaskItem t) => idBase + (t.nid.abs() % idSpan);

  /// When the reminder fires, or null if the task needs none.
  static DateTime? fireTime(TaskItem t) {
    if (t.done || t.dueMs == null || t.reminderMin == null) return null;
    final due = t.due!;
    // A task with a date but no time is reminded at 9 AM that day.
    final base = t.hasTime ? due : DateTime(due.year, due.month, due.day, 9);
    return base.subtract(Duration(minutes: t.reminderMin!));
  }

  static Future<void> sync(TaskItem t) async {
    final id = notificationId(t);
    await NotificationService.cancel(id);
    if (!NotificationCenter.masterEnabled) return;
    final when = fireTime(t);
    if (when == null) return;
    final lead = t.reminderMin ?? 0;
    await NotificationService.schedule(
      id: id,
      title: t.title,
      body: lead == 0 ? 'Due now' : 'Due in ${_lead(lead)}',
      when: when,
      channelId: NotificationService.tasksChannelId,
      payload: 'tasks',
      timeout: Duration(minutes: lead + 5),
    );
  }

  static Future<void> cancel(TaskItem t) =>
      NotificationService.cancel(notificationId(t));

  /// Re-plans every task. Called whenever all notifications are rebuilt.
  static Future<void> syncAll() async {
    final box = HiveService.box(HiveService.tasksBox);
    for (final raw in box.values) {
      final t = TaskItem.decode(raw);
      if (t != null) await sync(t);
    }
  }

  static String _lead(int m) {
    if (m % 1440 == 0) return '${m ~/ 1440} day${m == 1440 ? '' : 's'}';
    if (m % 60 == 0) return '${m ~/ 60} hour${m == 60 ? '' : 's'}';
    return '$m minutes';
  }
}
