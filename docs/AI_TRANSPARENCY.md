# AI transparency

## What the Featured AI Logic does

It takes a student's tasks (course, title, due date, estimated hours) and weekly availability windows. It returns a schedule of up to three recommended tasks with time blocks, the full unscheduled list, and a deadline-first baseline for comparison.

## What it is not

- It is not a machine-learning model, a large language model, or an external AI service.
- It does not learn from user data or improve over time.
- It does not predict how long a task will take. Estimates come from the student.

## Data handling

All inputs stay on the device for the duration of the planning request. The planner does not send data to Firebase or any third party. Tasks are not saved in this version.

## Evaluation

See `AI_EVALUATION.md`. Results are from 20 synthetic scenarios and are reproducible with `flutter test test/featured_ai_evaluation_test.dart`.

## Known limitations

- The heuristic may choose a worse schedule than deadline-first in some cases. The evaluation reports this rather than hiding it.
- Estimates are only as good as the student's input.
- Results describe the synthetic scenarios and do not generalize to real student schedules.
