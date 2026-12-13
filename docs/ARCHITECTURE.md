# Architecture

## Components

- **Flutter client (`lib/`)**: one cross-platform app for Android, iOS, and web. Screens are in `lib/screens/`. The Firebase access layer is in `lib/services/firebase_service.dart`.
- **Firebase Authentication**: email and password sign-in.
- **Cloud Firestore**: rooms, groups, group sessions, study sessions (conflict index), and user profiles.
- **Cloud Functions (`functions/index.js`)**: the only writers of group membership, shared session proposals, and the session conflict index. Each callable checks authentication, membership, capacity, room freshness, and conflicts.
- **Local planner (`lib/study_planner.dart`)**: the Featured AI Logic heuristic. It runs on the device and makes no network calls.

## Data model

| Path | Written by | Notes |
|---|---|---|
| `users/{uid}` | owner (client) | displayName, email, courses, availability, createdAt |
| `rooms/{roomId}` | trusted admin pipeline only | name, capacity, currentOccupancy, amenities, updatedAt |
| `groups/{groupId}` | owner creates (client); membership via functions | name, course, owner, members, capacity, createdAt. The document ID is the invite code. |
| `groups/{groupId}/messages/{id}` | members (client) | senderId, text, createdAt |
| `groups/{groupId}/timer/current` | Cloud Functions only | shared focus timer |
| `groups/{groupId}/sessions/{id}` | `proposeSession` function only | start, end, room, attendees, status |
| `studySessions/{id}` | `proposeSession` function only | conflict index: start, end, room, attendees, status |

## Key flows

1. **Join a group.** The client calls `joinGroup` with a group ID. The function reads the group in a transaction, checks capacity, and adds the user.
2. **Propose a session.** The client calls `proposeSession`. The function checks membership, that room occupancy was updated within 15 minutes, that the group fits the room, and that no live session overlaps by room or attendee. Then it writes the session and the conflict index entry in one batch.
3. **Generate a plan.** The client builds tasks and availability in memory and calls the local planner. Nothing is written to Firestore.

## Known gaps

- The profile screen, group detail screen, session planner screen, and room detail screen are not yet implemented.
- The session conflict check reads candidate sessions and then compares overlaps in code. Two proposals submitted at the same moment could both pass. Fixing this needs a transaction over a lock document.
- The shared focus timer and group chat rules exist, but no UI or timer function is implemented yet.
