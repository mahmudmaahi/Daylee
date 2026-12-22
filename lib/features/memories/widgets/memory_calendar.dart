import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../models/memory_item.dart';

/// A month calendar that dots days with memories and reports taps on a day.
class MemoryCalendar extends StatefulWidget {
  const MemoryCalendar({
    super.key,
    required this.items,
    required this.onSelectDay,
  });

  final List<MemoryItem> items;
  final ValueChanged<DateTime> onSelectDay;

  @override
  State<MemoryCalendar> createState() => _MemoryCalendarState();
}

class _MemoryCalendarState extends State<MemoryCalendar> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  Set<int> _daysWithMemories() {
    final days = <int>{};
    for (final m in widget.items) {
      final d = m.moment;
      if (d.year == _month.year && d.month == _month.month) days.add(d.day);
    }
    return days;
  }

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final marked = _daysWithMemories();
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday % 7; // Sun=0
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final today = DateTime.now();

    final cells = <Widget>[];
    for (var i = 0; i < firstWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var day = 1; day <= daysInMonth; day++) {
      final has = marked.contains(day);
      final isToday = today.year == _month.year &&
          today.month == _month.month &&
          today.day == day;
      cells.add(GestureDetector(
        onTap: has
            ? () => widget.onSelectDay(DateTime(_month.year, _month.month, day))
            : null,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: has ? AppColors.ink : Colors.transparent,
                border: isToday && !has
                    ? Border.all(color: AppColors.ink.withValues(alpha: 0.4))
                    : null,
              ),
              child: Text(
                '$day',
                style: TextStyle(
                  color: has ? Colors.white : AppColors.ink,
                  fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ));
    }

    return Column(
      children: [
        Row(
          children: [
            IconButton(
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_left_rounded)),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy').format(_month),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
                onPressed: () => _shift(1),
                icon: const Icon(Icons.chevron_right_rounded)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final d in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
              Expanded(
                child: Center(
                  child: Text(d,
                      style: TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1,
          children: cells,
        ),
        const SizedBox(height: 8),
        if (marked.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('No memories this month',
                style: TextStyle(color: AppColors.inkSoft)),
          ),
      ],
    );
  }
}
