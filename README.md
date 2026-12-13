# FocusNFlow: Campus Study Organizer

A Flutter and Firebase app for CSC 4360 Mobile App Development (undergraduate, individual project). Students can sign in, find free study rooms, form course groups, propose study sessions without conflicts, and get a study order from a rule-based planner.

**Status:** the code is in place but has not yet been built, analyzed, or tested on a device. See "Known gaps."

## Links

- Presentation video: [add link]
- PowerPoint deck: [add link or path]
- Tested APK: [GitHub Release link]
- Proposal: `Proposal_2__1_.pdf`

## Features

- Email and password sign-in and account creation
- Room list with minimum-seat and amenity filters, and unknown and stale occupancy states
- Create a study group, join by group ID (through a Cloud Function, with capacity checks), leave a group, and list your groups
- Session conflict checks in `proposeSession` (room and attendee overlap, room capacity, and room freshness)
- Featured AI Logic study planner: ranks tasks, schedules time blocks, reports feasibility and workload variance, and shows the deadline-first baseline

## Scope changes

The proposal listed the shared focus timer, group chat, and FCM notifications as stretch goals. Current status:

- **Group chat:** Firestore rules are written. No chat screen is implemented.
- **Shared focus timer:** rules are written. No timer function or screen is implemented.
- **FCM notifications:** not implemented.
- **Remote Config, Analytics, and Crashlytics:** not implemented. Add them or list them as scope changes before submission.
- **Profile, group detail, session planner, and room detail screens:** not implemented.

## Requirements

- Flutter stable with Dart 3.3 or later
- Node.js 20 or later and npm
- Firebase CLI (`npm install -g firebase-tools`)
- FlutterFire CLI (`dart pub global activate flutterfire_cli`)
- A Firebase project with Authentication (email and password), Cloud Firestore, and Cloud Functions (Blaze plan required)

## Setup

```bash
flutter create .                     # generates android/, ios/, web/ platform folders
dart pub global activate flutterfire_cli
firebase login
flutterfire configure                # generates lib/firebase_options.dart (git-ignored)
flutter pub get
npm --prefix functions install
```

In the Firebase console, enable Email/Password sign-in and create a Firestore database.

## Run

```bash
flutter run
```

## Deploy backend

```bash
firebase deploy --only firestore:rules,functions
```

## Test

```bash
flutter analyze
flutter test
flutter test test/featured_ai_evaluation_test.dart --reporter expanded
```

Save the output. The evaluation also writes `evaluation_results.txt`. Actual results are in `AI_EVALUATION.md`.

## Data model

See `docs/ARCHITECTURE.md`. Rooms are written only by a trusted admin process. Clients cannot change occupancy or group membership directly.

## Documentation

- `docs/SUBMISSION.md`: submission checklist

- `docs/ARCHITECTURE.md`: components, data model, and key flows
- `docs/SECURITY.md`: trust boundaries and rules summary
- `docs/AI_TRANSPARENCY.md`: what the planner does, what it does not do, and its limits
- `AI_EVALUATION.md`: evaluation contract, dataset, metrics, and results

## Known gaps

- Not yet built, analyzed, or run on a device (Flutter was not available during development)
- Missing screens: profile, group detail, session planner, room detail, study-plan task persistence
- No emulator or security-rule tests yet (required by the proposal)
- Planner tasks are not saved between sessions
- Session conflict check has a race window between concurrent proposals
- Evaluation results are not yet recorded

## Project layout

```text
lib/                  Flutter app: screens, services, planner
lib/screens/          UI screens (auth, home, rooms, groups, plan)
lib/services/         Firebase access layer
functions/            Cloud Functions (join, leave, propose session)
firestore.rules       Security rules
assets/evaluation/    20 fixed evaluation scenarios
test/                 Unit, widget, and evaluation tests
docs/                 Architecture, security, and AI transparency notes
```
