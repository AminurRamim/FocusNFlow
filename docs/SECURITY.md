# Security notes

## Trust boundaries

- **Clients are untrusted.** Any signed-in user can send any request, so every rule that matters is enforced either in `firestore.rules` or in a Cloud Function.
- **Admin-only writes.** `rooms/*` can only be written by a trusted campus or admin process using the Admin SDK, which bypasses rules. Clients cannot change occupancy.
- **Functions write membership and sessions.** Clients cannot write `groups/*` (update is false). Joins and leaves go through `joinGroup` and `leaveGroup`, which enforce capacity and ownership. Sessions go through `proposeSession`, which enforces conflicts.

## Rules summary

| Resource | Read | Write |
|---|---|---|
| `users/{uid}` | owner only | owner only, with a field allow-list |
| `rooms/*` | any signed-in user | none (admin only) |
| `groups/{id}` | members and owner | owner creates with themselves as sole member; no client updates; owner may delete |
| `groups/{id}/messages` | members | members create their own messages (max 2000 characters); no edits or deletes |
| `groups/{id}/timer` | members | none (functions only) |
| `groups/{id}/sessions` | members | none (functions only) |
| `studySessions/*` | attendees | none (functions only) |

## Known limitations

- The owner can delete the group, and a deleted group's sessions remain. Cleanup is not implemented.
- Group IDs are invite codes. Anyone who learns an ID can join while there is capacity, by design.
- The conflict check has a race window (see ARCHITECTURE.md).
- Rules have not been tested with the emulator yet. The proposal requires security-rule tests, and they are missing.

## Secrets

No credentials are committed. `firebase_options.dart`, `google-services.json`, keystores, and service-account JSON files are excluded by `.gitignore`. Graders regenerate `firebase_options.dart` with `flutterfire configure`.
