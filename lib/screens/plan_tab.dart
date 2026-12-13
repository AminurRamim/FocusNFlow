import 'package:flutter/material.dart';

import '../study_planner.dart';

String _fmt(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.month}/${t.day} ${two(t.hour)}:${two(t.minute)}';
}

class PlanTab extends StatefulWidget {
  const PlanTab({super.key});

  @override
  State<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<PlanTab> {
  final _tasks = TextEditingController(
    text: 'Problem Set 9 | MATH 2210 | 4 | 2\nFinal APK | CSC 4360 | 6 | 4',
  );
  final _startHour = TextEditingController(text: '9');
  final _endHour = TextEditingController(text: '17');
  List<String> _lines = const [];

  @override
  void dispose() {
    _tasks.dispose();
    _startHour.dispose();
    _endHour.dispose();
    super.dispose();
  }

  /// One task per line: title | course | estimated hours | days until due.
  /// Malformed rows become invalid tasks and are reported as unscheduled.
  List<StudyTask> _parseTasks(DateTime now) {
    final tasks = <StudyTask>[];
    final rows = _tasks.text.split('\n');
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i].trim();
      if (row.isEmpty) continue;
      final parts = row.split('|').map((p) => p.trim()).toList();
      final title = parts[0];
      final course = parts.length > 1 ? parts[1] : '';
      final hours = double.tryParse(parts.length > 2 ? parts[2] : '');
      final days = int.tryParse(parts.length > 3 ? parts[3] : '');
      tasks.add(StudyTask(
        id: 't$i',
        course: course,
        title: title,
        dueDate: days == null ? now : now.add(Duration(days: days)),
        estimatedHours: hours,
      ));
    }
    return tasks;
  }

  /// One daily window applied to the next seven days, clipped to the present.
  List<AvailabilitySlot> _slots(DateTime now) {
    final startH = int.tryParse(_startHour.text.trim()) ?? 9;
    final endH = int.tryParse(_endHour.text.trim()) ?? 17;
    final slots = <AvailabilitySlot>[];
    for (var d = 0; d < 7; d++) {
      final day = DateTime(now.year, now.month, now.day + d);
      var start = DateTime(day.year, day.month, day.day, startH);
      final end = DateTime(day.year, day.month, day.day, endH);
      if (!end.isAfter(now)) continue;
      if (start.isBefore(now)) start = now;
      slots.add(AvailabilitySlot(id: 'd$d', start: start, end: end));
    }
    return slots;
  }

  List<String> _describe(StudyPlanResult r) {
    final out = <String>[];
    if (r.usedFallback && r.fallbackReason != null) {
      out.add('Fallback: ${r.fallbackReason}');
    }
    out.add('Feasibility: ${(r.feasibilityRate * 100).toStringAsFixed(0)}% '
        '(${r.fullyScheduledCount} of ${r.validTaskCount} valid tasks fully scheduled)');
    out.add('Daily-hours variance: ${r.dailyHoursVariance.toStringAsFixed(2)}');
    out.add('Suggested study blocks:');
    for (final b in r.recommendedTop3) {
      out.add('  ${b.task.title}: ${_fmt(b.start)} to ${_fmt(b.end)} '
          '(${b.allocatedHours.toStringAsFixed(1)} h)');
    }
    if (r.usedFallback) {
      out.add('Deadline-first order (baseline):');
      for (final t in r.deadlineFirstOrder) {
        out.add('  ${t.title}, due ${_fmt(t.dueDate)}');
      }
    }
    if (r.unscheduledTasks.isNotEmpty) {
      out.add('Unscheduled or invalid:');
      for (final t in r.unscheduledTasks) {
        out.add('  ${t.title}');
      }
    }
    return out;
  }

  void _generate() {
    final now = DateTime.now();
    final result = StudyPlannerEngine().generatePlan(
      tasks: _parseTasks(now),
      availability: _slots(now),
      now: now,
    );
    setState(() => _lines = _describe(result));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Text('Tasks, one per line: title | course | hours | days until due'),
        TextField(controller: _tasks, maxLines: 5),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _startHour,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Daily start (hour)'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _endHour,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Daily end (hour)'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _generate, child: const Text('Generate plan')),
        const SizedBox(height: 16),
        ..._lines.map((l) => Text(l)),
      ],
    );
  }
}
