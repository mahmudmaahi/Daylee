import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../common/widgets/app_global_header.dart';
import '../../../core/constants/app_colors.dart';
import '../controllers/tasks_controller.dart';
import '../models/task_item.dart';
import '../widgets/quick_voice_capture.dart';
import 'task_editor.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final TasksController c = Get.isRegistered<TasksController>()
      ? Get.find<TasksController>()
      : Get.put(TasksController());
  final _quick = TextEditingController();
  final _quickFocus = FocusNode();
  bool _searching = false;

  @override
  void dispose() {
    _quick.dispose();
    _quickFocus.dispose();
    super.dispose();
  }

  Future<void> _quickAdd() async {
    final text = _quick.text.trim();
    if (text.isEmpty) return;
    final v = c.view.value;
    final now = DateTime.now();
    await c.add(
      title: text,
      listName: c.listFilter.value ?? 'Personal',
      due: v == TaskView.today || v == TaskView.done
          ? DateTime(now.year, now.month, now.day)
          : null,
    );
    _quick.clear();
    _quickFocus.requestFocus(); // keep the keyboard up for the next one
    HapticFeedback.lightImpact();
  }

  void _complete(TaskItem t) {
    HapticFeedback.mediumImpact();
    c.toggle(t);
  }

  void _delete(TaskItem t) {
    c.delete(t.id);
    Get.closeAllSnackbars();
    Get.snackbar(
      'Task deleted',
      t.title,
      duration: const Duration(seconds: 4),
      mainButton: TextButton(
        onPressed: () {
          c.restoreDeleted(t);
          Get.closeCurrentSnackbar();
        },
        child: const Text('Undo'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottom = MediaQuery.of(context).padding.bottom + 96;
    return Scaffold(
      appBar: AppGlobalHeader(
        title: 'Tasks',
        actions: [
          IconButton(
            tooltip: 'Quick voice note',
            icon: const Icon(Icons.mic_rounded),
            onPressed: () => showQuickVoiceCapture(context),
          ),
          IconButton(
            tooltip: 'Search',
            icon: Icon(_searching ? Icons.search_off_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) c.query.value = '';
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTaskEditor(context),
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('Task'),
      ),
      body: Obx(() {
        final view = c.view.value;
        final sections = _sections(view);
        final empty = sections.every((s) => s.tasks.isEmpty);
        return ListView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, bottom),
          children: [
            _Summary(c: c),
            const SizedBox(height: 16),
            if (_searching) ...[
              TextField(
                autofocus: true,
                onChanged: (v) => c.query.value = v,
                decoration: const InputDecoration(
                  hintText: 'Search tasks and steps',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
            ],
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final v in TaskView.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_viewLabel(v)),
                        selected: view == v,
                        onSelected: (_) => c.view.value = v,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('All lists'),
                      selected: c.listFilter.value == null,
                      onSelected: (_) => c.listFilter.value = null,
                    ),
                  ),
                  for (final l in c.lists)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(l),
                        selected: c.listFilter.value == l,
                        onSelected: (s) => c.listFilter.value = s ? l : null,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (view != TaskView.done)
              TextField(
                controller: _quick,
                focusNode: _quickFocus,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _quickAdd(),
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: view == TaskView.today
                      ? 'Quick add for today…'
                      : 'Quick add…',
                  prefixIcon: const Icon(Icons.bolt_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_upward_rounded),
                    onPressed: _quickAdd,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            if (empty)
              _Empty(view: view)
            else
              for (final s in sections)
                if (s.tasks.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                    child: Row(
                      children: [
                        Text(
                          s.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: s.alert ? AppColors.error : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${s.tasks.length}', style: theme.textTheme.bodySmall),
                        const Spacer(),
                        if (view == TaskView.done)
                          TextButton(
                            onPressed: c.clearCompleted,
                            child: const Text('Clear all'),
                          ),
                      ],
                    ),
                  ),
                  for (final t in s.tasks)
                    _TaskTile(
                      key: ValueKey(t.id),
                      task: t,
                      onToggle: () => _complete(t),
                      onDelete: () => _delete(t),
                      onOpen: () => showTaskEditor(context, edit: t),
                      c: c,
                    ),
                ],
          ],
        );
      }),
    );
  }

  String _viewLabel(TaskView v) => switch (v) {
    TaskView.today => 'Today',
    TaskView.upcoming => 'Upcoming',
    TaskView.all => 'All',
    TaskView.done => 'Done',
  };

  List<_Section> _sections(TaskView v) {
    switch (v) {
      case TaskView.today:
        return [
          _Section('Overdue', c.overdue, alert: true),
          _Section('Today', c.today),
          _Section('Anytime', c.anytime),
        ];
      case TaskView.upcoming:
        final out = <_Section>[];
        final byDay = <DateTime, List<TaskItem>>{};
        for (final t in c.upcoming) {
          (byDay[TaskItem.dayOf(t.due!)] ??= []).add(t);
        }
        for (final e in byDay.entries) {
          out.add(_Section(_dayTitle(e.key), e.value));
        }
        return out;
      case TaskView.all:
        return [
          _Section('Overdue', c.overdue, alert: true),
          _Section('Open', c.allOpen.where((t) => !t.isOverdue).toList()),
        ];
      case TaskView.done:
        return [_Section('Completed', c.completed)];
    }
  }

  static String _dayTitle(DateTime d) {
    final today = TaskItem.dayOf(DateTime.now());
    final diff = d.difference(today).inDays;
    if (diff == 1) return 'Tomorrow';
    return DateFormat(diff < 7 ? 'EEEE' : 'EEE, d MMM').format(d);
  }
}

class _Section {
  _Section(this.title, this.tasks, {this.alert = false});
  final String title;
  final List<TaskItem> tasks;
  final bool alert;
}

class _Summary extends StatelessWidget {
  const _Summary({required this.c});

  final TasksController c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final total = c.todayTotal;
      final done = c.todayDone;
      final progress = total == 0 ? 0.0 : done / total;
      final overdue = c.overdueCount;
      final left = total - done;
      final headline = total == 0
          ? 'Nothing planned today'
          : left <= 0
          ? 'All done for today 🎉'
          : '$left left today';
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: v,
                      strokeWidth: 8,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                    Text(
                      '${(v * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headline,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${c.doneThisWeek} finished this week'
                    '${overdue > 0 ? '  •  $overdue overdue' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
    required this.onOpen,
    required this.c,
  });

  final TaskItem task;
  final VoidCallback onToggle, onDelete, onOpen;
  final TasksController c;

  String? _dueLabel() {
    final d = task.due;
    if (d == null) return null;
    final today = TaskItem.dayOf(DateTime.now());
    final diff = TaskItem.dayOf(d).difference(today).inDays;
    final day = diff == 0
        ? 'Today'
        : diff == 1
        ? 'Tomorrow'
        : diff == -1
        ? 'Yesterday'
        : DateFormat('d MMM').format(d);
    return task.hasTime ? '$day, ${DateFormat.jm().format(d)}' : day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final due = _dueLabel();
    final overdue = task.isOverdue;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Dismissible(
      key: ValueKey('d-${task.id}'),
      background: _swipeBg(Icons.check_rounded, AppColors.success, Alignment.centerLeft),
      secondaryBackground:
          _swipeBg(Icons.delete_outline_rounded, AppColors.error, Alignment.centerRight),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          onToggle();
        } else {
          onDelete();
        }
        return false; // the list rebuilds itself from the controller
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 5, color: task.priority.color),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
                  child: Checkbox(
                    shape: const CircleBorder(),
                    value: task.done,
                    onChanged: (_) => onToggle(),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            decoration: task.done ? TextDecoration.lineThrough : null,
                            color: task.done ? muted : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (due != null)
                              _Meta(
                                Icons.event_rounded,
                                due,
                                color: overdue ? AppColors.error : muted,
                              ),
                            if (task.repeat != TaskRepeat.none)
                              _Meta(Icons.repeat_rounded, task.repeat.label, color: muted),
                            if (task.reminderMin != null)
                              _Meta(Icons.notifications_active_outlined, 'Reminder', color: muted),
                            if (task.subtasks.isNotEmpty)
                              _Meta(
                                Icons.checklist_rounded,
                                '${task.subDone}/${task.subtasks.length}',
                                color: muted,
                              ),
                            if (task.voicePaths.isNotEmpty)
                              _Meta(
                                Icons.mic_rounded,
                                task.voicePaths.length == 1
                                    ? 'Voice'
                                    : '${task.voicePaths.length} voice',
                                color: AppColors.primary,
                              ),
                            _Meta(Icons.folder_outlined, task.listName, color: muted),
                          ],
                        ),
                        if (task.subtasks.isNotEmpty && !task.done) ...[
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: task.subProgress,
                                minHeight: 4,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Star',
                  onPressed: () => c.toggleStar(task),
                  icon: Icon(
                    task.starred ? Icons.star_rounded : Icons.star_border_rounded,
                    color: task.starred ? Colors.amber : muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _swipeBg(IconData icon, Color color, Alignment align) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 22),
    alignment: align,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(26),
    ),
    child: Icon(icon, color: Colors.white),
  );
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text, {required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 3),
      Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    ],
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.view});

  final TaskView view;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, text) = switch (view) {
      TaskView.today => (Icons.wb_sunny_rounded, 'A clear day. Add something with the quick bar above.'),
      TaskView.upcoming => (Icons.event_available_rounded, 'Nothing coming up.'),
      TaskView.all => (Icons.task_alt_rounded, 'No open tasks. Enjoy it.'),
      TaskView.done => (Icons.emoji_events_outlined, 'Finished tasks show up here.'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 56, color: theme.colorScheme.primary.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
