import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/study_planner.dart';

List<StudyTask> _parseTasks(List<dynamic> raw) {
  return raw.map((e) {
    final t = e as Map<String, dynamic>;
    return StudyTask(
      id: t['id'] as String,
      course: t['course'] as String,
      title: t['title'] as String,
      dueDate: DateTime.parse(t['dueDate'] as String),
      estimatedHours: (t['estimatedHours'] as num?)?.toDouble(),
    );
  }).toList();
}

List<AvailabilitySlot> _parseSlots(List<dynamic> raw) {
  return raw.map((e) {
    final s = e as Map<String, dynamic>;
    return AvailabilitySlot(
      id: s['id'] as String,
      start: DateTime.parse(s['start'] as String),
      end: DateTime.parse(s['end'] as String),
    );
  }).toList();
}

String _pct(double v) => '${(v * 100).toStringAsFixed(0)}%';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fixed 20-scenario evaluation: heuristic vs deadline-first baseline', () async {
    final raw = await rootBundle.loadString('assets/evaluation/scenarios.json');
    final scenarios =
        (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
    expect(scenarios.length, 20);

    final engine = StudyPlannerEngine();
    var heuristicFull = 0;
    var baselineFull = 0;
    var heuristicRateSum = 0.0;
    var baselineRateSum = 0.0;
    final rows = <String>[];

    for (final s in scenarios) {
      final now = DateTime.parse(s['now'] as String);
      final tasks = _parseTasks(s['tasks'] as List<dynamic>);
      final slots = _parseSlots(s['availability'] as List<dynamic>);

      final h = engine.generatePlan(tasks: tasks, availability: slots, now: now);
      final b = engine.generatePlan(
        tasks: tasks,
        availability: slots,
        now: now,
        deadlineFirstBaseline: true,
      );

      expect(h.feasibilityRate, inInclusiveRange(0.0, 1.0));
      expect(b.feasibilityRate, inInclusiveRange(0.0, 1.0));

      if (h.validTaskCount > 0 && h.feasibilityRate >= 1.0) heuristicFull++;
      if (b.validTaskCount > 0 && b.feasibilityRate >= 1.0) baselineFull++;
      heuristicRateSum += h.feasibilityRate;
      baselineRateSum += b.feasibilityRate;

      rows.add('${s['id']} (${s['category']}): '
          'heuristic ${_pct(h.feasibilityRate)} '
          '[variance ${h.dailyHoursVariance.toStringAsFixed(2)}] | '
          'baseline ${_pct(b.feasibilityRate)} '
          '[variance ${b.dailyHoursVariance.toStringAsFixed(2)}]');
    }

    final report = StringBuffer()
      ..writeln('=== Featured AI Logic evaluation: 20 fixed scenarios ===')
      ..writeln('Metric: feasibility rate = fully scheduled valid tasks / valid tasks')
      ..writeln('Metric: daily-hours variance over every day in the availability window');
    for (final r in rows) {
      report.writeln(r);
    }
    report
      ..writeln('')
      ..writeln('Fully feasible scenarios: heuristic $heuristicFull/20, '
          'deadline-first baseline $baselineFull/20')
      ..writeln('Mean feasibility rate: heuristic '
          '${_pct(heuristicRateSum / 20)}, baseline ${_pct(baselineRateSum / 20)}');

    stdout.write(report.toString());
    File('evaluation_results.txt').writeAsStringSync(report.toString());
  });
}
