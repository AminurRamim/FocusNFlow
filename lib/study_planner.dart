import 'dart:math';

class AvailabilitySlot {
  final String id;
  final DateTime start;
  final DateTime end;

  const AvailabilitySlot({
    required this.id,
    required this.start,
    required this.end,
  });

  double get hours =>
      end.isAfter(start) ? end.difference(start).inMinutes / 60.0 : 0.0;
}

class StudyTask {
  final String id;
  final String course;
  final String title;
  final DateTime dueDate;

  /// Null, zero, or negative means the estimate is missing or invalid.
  final double? estimatedHours;

  const StudyTask({
    required this.id,
    required this.course,
    required this.title,
    required this.dueDate,
    required this.estimatedHours,
  });
}

class ScheduledBlock {
  final StudyTask task;
  final DateTime start;
  final DateTime end;
  final double allocatedHours;

  const ScheduledBlock({
    required this.task,
    required this.start,
    required this.end,
    required this.allocatedHours,
  });
}

class StudyPlanResult {
  /// Real time blocks from the heuristic (or baseline) allocation, one per task, max 3.
  final List<ScheduledBlock> recommendedTop3;
  final List<StudyTask> deadlineFirstOrder;
  final List<StudyTask> unscheduledTasks;
  final bool usedFallback;
  final String? fallbackReason;

  /// Fully scheduled valid tasks divided by valid tasks. 0.0 when no task is valid.
  final double feasibilityRate;

  /// Variance of scheduled hours across every calendar day in the availability window.
  final double dailyHoursVariance;
  final int validTaskCount;
  final int fullyScheduledCount;

  const StudyPlanResult({
    required this.recommendedTop3,
    required this.deadlineFirstOrder,
    required this.unscheduledTasks,
    required this.usedFallback,
    this.fallbackReason,
    required this.feasibilityRate,
    required this.dailyHoursVariance,
    required this.validTaskCount,
    required this.fullyScheduledCount,
  });
}

/// Checks if two time intervals [startA, endA) and [startB, endB) overlap.
bool hasTimeOverlap(DateTime startA, DateTime endA, DateTime startB, DateTime endB) {
  return startA.isBefore(endB) && endA.isAfter(startB);
}

/// Session conflict check. Mirrors the server-side check in functions/index.js.
bool hasSessionConflict({
  required DateTime newStart,
  required DateTime newEnd,
  required String roomId,
  required List<String> attendeeIds,
  required List<Map<String, dynamic>> existingSessions,
}) {
  if (!newEnd.isAfter(newStart)) return true;

  for (final session in existingSessions) {
    final exStart = session['start'] as DateTime;
    final exEnd = session['end'] as DateTime;
    if (!hasTimeOverlap(newStart, newEnd, exStart, exEnd)) continue;

    final sameRoom = session['room'] == roomId;
    final exAttendees = List<String>.from(session['attendees'] ?? const []);
    final sharedAttendee = attendeeIds.any(exAttendees.contains);

    if (sameRoom || sharedAttendee) {
      return true;
    }
  }
  return false;
}

class StudyPlannerEngine {
  /// Schedules tasks into availability slots.
  ///
  /// Heuristic mode orders tasks by urgency and slack. Baseline mode
  /// (deadlineFirstBaseline) uses the same allocator with earliest-due-first order,
  /// so the two results differ only by task ordering.
  StudyPlanResult generatePlan({
    required List<StudyTask> tasks,
    required List<AvailabilitySlot> availability,
    DateTime? now,
    bool deadlineFirstBaseline = false,
  }) {
    final referenceTime = now ?? DateTime.now();

    final deadlineFirst = List<StudyTask>.from(tasks)
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    final validTasks =
        deadlineFirst.where((t) => _isValidTask(t, referenceTime)).toList();
    final invalidTasks =
        deadlineFirst.where((t) => !_isValidTask(t, referenceTime)).toList();

    // Drop past availability and clip slots that already started.
    final clipped = <AvailabilitySlot>[];
    for (final s in availability) {
      if (!s.end.isAfter(referenceTime)) continue;
      final start = s.start.isBefore(referenceTime) ? referenceTime : s.start;
      clipped.add(AvailabilitySlot(id: s.id, start: start, end: s.end));
    }
    final sortedSlots = clipped.where((s) => s.hours > 0).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final slots = _mergeSlots(sortedSlots);
    final totalAvailable = slots.fold<double>(0.0, (sum, s) => sum + s.hours);

    if (validTasks.isEmpty || slots.isEmpty || totalAvailable <= 0) {
      return StudyPlanResult(
        recommendedTop3: const [],
        deadlineFirstOrder: deadlineFirst,
        unscheduledTasks: deadlineFirst,
        usedFallback: true,
        fallbackReason:
            'No valid tasks or no usable availability; nothing could be scheduled.',
        feasibilityRate: 0.0,
        dailyHoursVariance: 0.0,
        validTaskCount: validTasks.length,
        fullyScheduledCount: 0,
      );
    }

    final ordered = List<StudyTask>.from(validTasks);
    if (!deadlineFirstBaseline) {
      ordered.sort((a, b) {
        final scoreA = _priorityScore(a, referenceTime);
        final scoreB = _priorityScore(b, referenceTime);
        if ((scoreB - scoreA).abs() > 1e-6) {
          return scoreB.compareTo(scoreA);
        }
        return a.dueDate.compareTo(b.dueDate);
      });
    }

    final remainingSlotHours = <String, double>{
      for (final slot in slots) slot.id: slot.hours,
    };
    final slotCursors = <String, DateTime>{
      for (final slot in slots) slot.id: slot.start,
    };

    // Every calendar day in the window is included, so empty days count as zero.
    final dailyTotals = <DateTime, double>{};
    for (final slot in slots) {
      var day = _dayOf(slot.start);
      final lastDay = _dayOf(slot.end);
      while (!day.isAfter(lastDay)) {
        dailyTotals.putIfAbsent(day, () => 0.0);
        day = DateTime(day.year, day.month, day.day + 1);
      }
    }

    final allBlocks = <ScheduledBlock>[];
    final fullyScheduledIds = <String>{};

    for (final task in ordered) {
      var remaining = task.estimatedHours!;

      for (final slot in slots) {
        if (remaining <= 1e-6) break;
        if (!slot.start.isBefore(task.dueDate)) continue;

        final availInSlot = remainingSlotHours[slot.id] ?? 0.0;
        if (availInSlot <= 1e-6) continue;

        final blockStart = slotCursors[slot.id]!;
        final untilDueHours =
            task.dueDate.difference(blockStart).inMinutes / 60.0;
        if (untilDueHours <= 1e-6) continue;

        final alloc = min(remaining, min(availInSlot, untilDueHours));
        if (alloc <= 1e-6) continue;

        final minutes = max(1, (alloc * 60).round());
        final blockEnd = blockStart.add(Duration(minutes: minutes));

        allBlocks.add(ScheduledBlock(
          task: task,
          start: blockStart,
          end: blockEnd,
          allocatedHours: alloc,
        ));

        remainingSlotHours[slot.id] = availInSlot - alloc;
        slotCursors[slot.id] = blockEnd;
        remaining -= alloc;

        final day = _dayOf(blockStart);
        dailyTotals[day] = (dailyTotals[day] ?? 0.0) + alloc;
      }

      if (remaining <= 1e-6) {
        fullyScheduledIds.add(task.id);
      }
    }

    final validUnscheduled =
        ordered.where((t) => !fullyScheduledIds.contains(t.id)).toList();
    final usedFallback = validUnscheduled.isNotEmpty;

    final top3 = <ScheduledBlock>[];
    final seen = <String>{};
    for (final block in allBlocks) {
      if (seen.add(block.task.id)) {
        top3.add(block);
        if (top3.length == 3) break;
      }
    }

    return StudyPlanResult(
      recommendedTop3: top3,
      deadlineFirstOrder: deadlineFirst,
      unscheduledTasks: [...invalidTasks, ...validUnscheduled],
      usedFallback: usedFallback,
      fallbackReason: usedFallback
          ? 'Available study hours cannot cover every valid deadline. The partial schedule is shown, and the deadline-first order is provided for comparison.'
          : null,
      feasibilityRate: fullyScheduledIds.length / validTasks.length,
      dailyHoursVariance: _computeVariance(dailyTotals.values.toList()),
      validTaskCount: validTasks.length,
      fullyScheduledCount: fullyScheduledIds.length,
    );
  }

  bool _isValidTask(StudyTask task, DateTime now) {
    final h = task.estimatedHours;
    return h != null && h.isFinite && h > 0 && task.dueDate.isAfter(now);
  }

  /// Merges overlapping or touching slots so shared time is counted once.
  List<AvailabilitySlot> _mergeSlots(List<AvailabilitySlot> sorted) {
    final merged = <AvailabilitySlot>[];
    for (final s in sorted) {
      if (merged.isNotEmpty && !s.start.isAfter(merged.last.end)) {
        final last = merged.removeLast();
        final end = s.end.isAfter(last.end) ? s.end : last.end;
        merged.add(AvailabilitySlot(
          id: '${last.id}+${s.id}',
          start: last.start,
          end: end,
        ));
      } else {
        merged.add(s);
      }
    }
    return merged;
  }

  double _priorityScore(StudyTask task, DateTime now) {
    final hoursUntil = max(1.0, task.dueDate.difference(now).inMinutes / 60.0);
    final est = task.estimatedHours ?? 0.0;
    return (1000.0 / hoursUntil) + (est / hoursUntil);
  }

  double _computeVariance(List<double> values) {
    if (values.length <= 1) return 0.0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final squaredDiffs =
        values.map((v) => pow(v - mean, 2).toDouble()).toList();
    return squaredDiffs.reduce((a, b) => a + b) / values.length;
  }
}

DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
