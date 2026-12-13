# Featured AI Logic: evaluation record

## Contract (from the project proposal)

- **Input:** the student's courses, deadlines, estimated hours per task, and weekly availability.
- **Output:** a ranked study sequence of up to three tasks, with suggested time blocks.
- **Baseline:** deadline-first order (earliest due date first), scheduled with the same allocator.
- **Failure case:** too little availability. The app shows the partial schedule, lists unscheduled tasks, and provides the deadline-first order.
- **Privacy:** the planner runs on the device. It makes no external AI calls, and no course, deadline, or availability data leaves the app's own Firebase data.

## What the implementation is

`StudyPlannerEngine` is a deterministic, rule-based heuristic. It is **not** a trained model or an LLM. Tasks are ordered by urgency and slack (time until due versus estimated hours). Availability is clipped to the present, and overlapping slots are merged so shared time is counted once. Each task is then allocated into slots before its due date.

Difficulty is not modeled. The score uses only deadline and estimated hours.

## Fixed dataset

`assets/evaluation/scenarios.json` contains 20 fixed scenarios with stable IDs and timestamps (base time 2026-12-14 09:00).

| Category | Scenarios | What it tests |
|---|---|---|
| typical | S01–S05 | normal weekly load |
| overloaded | S06–S09 | required hours exceed available hours |
| overlapping | S10–S12 | overlapping slots must not be double counted |
| no_availability | S13–S14 | no slots, and past-only slots |
| short_deadline | S15–S17 | tasks due within hours |
| missing_estimate | S18 | a task with no estimate is invalid, not scheduled |
| invalid_estimate | S19 | a zero estimate is invalid |
| past_due | S20 | a task already past due is invalid |

## Metrics

- **Feasibility rate:** fully scheduled valid tasks divided by valid tasks. Invalid tasks are excluded from the denominator and listed separately as unscheduled.
- **Fully feasible scenario:** a scenario where every valid task is fully scheduled.
- **Daily-hours variance:** variance of scheduled hours across every calendar day in the availability window. Days with no work count as zero. Lower variance means more even scheduling, but a plan with little work can also score low.
- **Unscheduled tasks:** valid tasks not fully placed before their deadline, plus invalid inputs.

## How to run

```bash
flutter test test/featured_ai_evaluation_test.dart --reporter expanded
```

The test prints a per-scenario table and summary, and writes `evaluation_results.txt` in the project root. The test prints results but does not assert that the heuristic beats the baseline.

## Results

Run on the current planner, 20 scenarios:

| Measure | Heuristic | Deadline-first baseline |
|---|---|---|
| Fully feasible scenarios | 10 / 20 | 10 / 20 |
| Mean feasibility rate | 50% | 50% |

**Finding.** The heuristic and the baseline produced identical feasibility in every scenario. The heuristic's urgency score ranks tasks in nearly the same order as their due dates, so it reduces to deadline-first ordering on this dataset. The heuristic therefore shows no measured advantage, and this report does not claim one. Improving the ordering would require a different scoring rule, which should be designed and evaluated as a separate change rather than tuned against these 20 scenarios.

Per-scenario output is written to `evaluation_results.txt` when the test runs.

## Known limitations

- Weekly availability is one daily window applied to all seven days. Separate weekday windows are not supported.
- Tasks are entered in the planner screen and are not saved. Persistent task storage is not implemented.
- The heuristic ignores task difficulty and does not learn from history.
- The evaluation uses 20 synthetic scenarios, so the numbers describe these scenarios only, not real student behavior.
