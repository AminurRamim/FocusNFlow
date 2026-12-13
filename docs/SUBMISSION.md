# Submission checklist (CSC 4360, undergraduate track)

Deadline: December 13, 2026, 11:59 PM. Check every link from a signed-out browser before submitting.

## Artifacts

| Artifact | Where | Status |
|---|---|---|
| GitHub repository | this repo, `main` branch | ready after platform folders are added |
| Presentation video (20 to 25 min) | YouTube (unlisted or public) or Drive (anyone with link) | not recorded |
| PowerPoint deck | `docs/deck/FocusNFlow.pptx` or a linked Drive file | not made |
| Tested APK | GitHub Release, linked from README | not built |

## Repository requirements

- [ ] Platform folders (`android/`, `ios/`, `web/`) committed after `flutter create .`
- [ ] `lib/firebase_options.dart` NOT committed (git-ignored; graders run `flutterfire configure`)
- [ ] No keys, keystores, service-account files, or `.env`
- [ ] README links to the video, deck, and APK
- [ ] README setup, run, and test commands work from a clean clone
- [ ] Commit history shows your own commits over time

## Required implementation evidence

- [ ] Firebase Auth (email/password) working
- [ ] Firestore rooms, groups, and profile reads and writes
- [ ] Cloud Functions for join, leave, and session conflict checks, deployed
- [ ] Security rules deployed and tested
- [ ] Featured AI Logic with 20 fixed scenarios, baseline comparison, and recorded results
- [ ] Emulator or security-rule tests (required by the proposal, not yet written)
- [ ] Scope changes listed in README for any unfinished feature

## Presentation

- [ ] Opening: team, project, track, users, problem
- [ ] Requirements and design: wireframes vs. screens, architecture, data model
- [ ] Working app: sign-in, a normal task, one failure case, live Firebase behavior
- [ ] Featured AI Logic: inputs, outputs, baseline, scenarios, metric, result (heuristic equals baseline), privacy, fallback
- [ ] Code and testing: short excerpts, trust boundaries, test evidence, what is unverified
- [ ] Reflection: your owned work, one lifecycle question, limitations, next step
- [ ] Required question IDs (FOC-U1 and FOC-U2) answered with evidence. Check the exact wording on the course site.

## Final access check

- [ ] Repository opens signed out
- [ ] Video plays without a permission request
- [ ] Deck link opens
- [ ] APK downloads and installs on the stated Android version
