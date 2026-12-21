import 'package:daylee/features/tasks/models/task_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('weekly and monthly repeats land on the right day', () {
    expect(TaskRepeat.weekly.next(DateTime(2026, 1, 29)), DateTime(2026, 2, 5));
    // 31 Jan -> clamped to the end of February.
    expect(TaskRepeat.monthly.next(DateTime(2026, 1, 31)), DateTime(2026, 2, 28));
    // Friday -> Monday.
    expect(TaskRepeat.weekdays.next(DateTime(2026, 5, 1)).weekday, DateTime.monday);
  });

  test('a task survives encoding with checklist and reminder', () {
    final t = TaskItem(
      id: 'a',
      title: 'Pay rent',
      createdAtMs: 1,
      nid: 7,
      dueMs: DateTime(2026, 3, 1, 9).millisecondsSinceEpoch,
      hasTime: true,
      reminderMin: 60,
      repeat: TaskRepeat.monthly,
      subtasks: const [SubTask(title: 'Transfer', done: true), SubTask(title: 'Receipt')],
    );
    final back = TaskItem.decode(t.encode())!;
    expect(back.title, 'Pay rent');
    expect(back.repeat, TaskRepeat.monthly);
    expect(back.reminderMin, 60);
    expect(back.subDone, 1);
    expect(back.subProgress, 0.5);
  });
}
