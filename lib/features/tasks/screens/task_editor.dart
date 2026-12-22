import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_spacing.dart';
import '../controllers/tasks_controller.dart';
import '../models/task_item.dart';
import '../widgets/voice_notes_field.dart';

/// Add / edit sheet. Closes itself on save.
Future<void> showTaskEditor(
  BuildContext context, {
  TaskItem? edit,
  DateTime? presetDue,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _TaskEditor(edit: edit, presetDue: presetDue),
  );
}

const _reminderOptions = <int?, String>{
  null: 'No reminder',
  0: 'At due time',
  5: '5 minutes before',
  15: '15 minutes before',
  30: '30 minutes before',
  60: '1 hour before',
  1440: '1 day before',
};

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({this.edit, this.presetDue});

  final TaskItem? edit;
  final DateTime? presetDue;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _sub = TextEditingController();
  final _subFocus = FocusNode();
  late final TasksController _c;

  DateTime? _date;
  TimeOfDay? _time;
  TaskPriority _priority = TaskPriority.normal;
  String _list = 'Personal';
  TaskRepeat _repeat = TaskRepeat.none;
  int? _reminder;
  bool _starred = false;
  final _subs = <SubTask>[];
  final _voice = <String>[];

  @override
  void initState() {
    super.initState();
    _c = Get.find<TasksController>();
    final e = widget.edit;
    if (e != null) {
      _title.text = e.title;
      _notes.text = e.notes;
      final d = e.due;
      if (d != null) {
        _date = TaskItem.dayOf(d);
        if (e.hasTime) _time = TimeOfDay.fromDateTime(d);
      }
      _priority = e.priority;
      _list = e.listName;
      _repeat = e.repeat;
      _reminder = e.reminderMin;
      _starred = e.starred;
      _subs.addAll(e.subtasks);
      _voice.addAll(e.voicePaths);
    } else {
      final p = widget.presetDue;
      if (p != null) _date = TaskItem.dayOf(p);
      _list = _c.listFilter.value ?? 'Personal';
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _sub.dispose();
    _subFocus.dispose();
    super.dispose();
  }

  DateTime? get _due {
    final d = _date;
    if (d == null) return null;
    final t = _time;
    return t == null
        ? DateTime(d.year, d.month, d.day)
        : DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      setState(() {
        _time = picked;
        _date ??= TaskItem.dayOf(DateTime.now());
      });
    }
  }

  void _quickDate(int days) {
    final n = DateTime.now();
    setState(() => _date = DateTime(n.year, n.month, n.day + days));
  }

  void _addSub() {
    final t = _sub.text.trim();
    if (t.isEmpty) return;
    setState(() {
      _subs.add(SubTask(title: t));
      _sub.clear();
    });
    _subFocus.requestFocus(); // ready for the next step
  }

  Future<void> _newList() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('New list'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'List name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(d).pop(ctrl.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    await _c.addList(name);
    setState(() => _list = name.trim());
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      Get.snackbar('Check this', 'Give the task a name.');
      return;
    }
    if (_sub.text.trim().isNotEmpty) _addSub();
    final due = _due;
    final e = widget.edit;
    if (e == null) {
      await _c.add(
        title: title,
        notes: _notes.text,
        due: due,
        hasTime: _time != null,
        priority: _priority,
        listName: _list,
        repeat: _repeat,
        reminderMin: _reminder,
        subtasks: _subs,
        voicePaths: _voice,
        starred: _starred,
      );
    } else {
      await _c.save(
        e.copyWith(
          title: title,
          notes: _notes.text.trim(),
          dueMs: due?.millisecondsSinceEpoch,
          hasTime: _time != null && due != null,
          priority: _priority,
          listName: _list,
          repeat: due == null ? TaskRepeat.none : _repeat,
          reminderMin: due == null ? null : _reminder,
          subtasks: _subs,
          voicePaths: _voice,
          starred: _starred,
        ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final e = widget.edit!;
    await _c.delete(e.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    Get.snackbar(
      'Task deleted',
      e.title,
      mainButton: TextButton(
        onPressed: () {
          _c.restoreDeleted(e);
          Get.closeCurrentSnackbar();
        },
        child: const Text('Undo'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.edit != null;
    final dateLabel = _date == null
        ? 'No date'
        : DateFormat('EEE, d MMM').format(_date!);
    final today = TaskItem.dayOf(DateTime.now());
    bool isDay(int off) =>
        _date != null &&
        _date == DateTime(today.year, today.month, today.day + off);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEdit ? 'Edit task' : 'New task',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Star',
                  onPressed: () => setState(() => _starred = !_starred),
                  icon: Icon(
                    _starred ? Icons.star_rounded : Icons.star_border_rounded,
                    color: _starred ? Colors.amber : null,
                  ),
                ),
                if (isEdit)
                  IconButton(
                    tooltip: 'Delete',
                    onPressed: _delete,
                    icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _title,
              autofocus: !isEdit,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What needs doing?'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _notes,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Voice notes', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            VoiceNotesField(
              voicePaths: _voice,
              onChanged: (v) => setState(() {
                _voice
                  ..clear()
                  ..addAll(v);
              }),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('When', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: const Text('Today'),
                  selected: isDay(0),
                  onSelected: (_) => _quickDate(0),
                ),
                ChoiceChip(
                  label: const Text('Tomorrow'),
                  selected: isDay(1),
                  onSelected: (_) => _quickDate(1),
                ),
                ChoiceChip(
                  label: const Text('Next week'),
                  selected: isDay(7),
                  onSelected: (_) => _quickDate(7),
                ),
                ActionChip(
                  avatar: const Icon(Icons.event_rounded, size: 18),
                  label: Text(dateLabel),
                  onPressed: _pickDate,
                ),
                ActionChip(
                  avatar: const Icon(Icons.schedule_rounded, size: 18),
                  label: Text(_time == null ? 'Add time' : _time!.format(context)),
                  onPressed: _pickTime,
                ),
                if (_date != null)
                  ActionChip(
                    avatar: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Clear'),
                    onPressed: () => setState(() {
                      _date = null;
                      _time = null;
                    }),
                  ),
              ],
            ),
            if (_date != null) ...[
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<int?>(
                initialValue: _reminder,
                decoration: const InputDecoration(
                  labelText: 'Remind me',
                  prefixIcon: Icon(Icons.notifications_active_outlined),
                ),
                items: [
                  for (final e in _reminderOptions.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => _reminder = v),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<TaskRepeat>(
                initialValue: _repeat,
                decoration: const InputDecoration(
                  labelText: 'Repeat',
                  prefixIcon: Icon(Icons.repeat_rounded),
                ),
                items: [
                  for (final r in TaskRepeat.values)
                    DropdownMenuItem(value: r, child: Text(r.label)),
                ],
                onChanged: (v) => setState(() => _repeat = v ?? TaskRepeat.none),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text('Priority', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final p in TaskPriority.values)
                  ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: p.color, radius: 5),
                    label: Text(p.label),
                    selected: _priority == p,
                    onSelected: (_) => setState(() => _priority = p),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('List', style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            Obx(
              () => Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final l in _c.lists)
                    ChoiceChip(
                      label: Text(l),
                      selected: _list == l,
                      onSelected: (_) => setState(() => _list = l),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New list'),
                    onPressed: _newList,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Checklist', style: theme.textTheme.labelLarge),
            for (var i = 0; i < _subs.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Checkbox(
                  value: _subs[i].done,
                  onChanged: (v) =>
                      setState(() => _subs[i] = _subs[i].copyWith(done: v ?? false)),
                ),
                title: Text(_subs[i].title),
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => setState(() => _subs.removeAt(i)),
                ),
              ),
            TextField(
              controller: _sub,
              focusNode: _subFocus,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addSub(),
              decoration: InputDecoration(
                hintText: 'Add a step',
                prefixIcon: const Icon(Icons.checklist_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add_circle_rounded),
                  onPressed: _addSub,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: Text(isEdit ? 'Save task' : 'Add task'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
