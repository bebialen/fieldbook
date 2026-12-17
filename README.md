# Fieldbook

Every visit counts. An offline-first Flutter field visit logger for the ID8NXT take-home.

> Starter README: implementation and verification are not completed yet. Replace this note and fill in actual results after building.

## Run
Requires Flutter SDK and an Android emulator/device configured. From the Flutter project root after scaffolding:

```sh
flutter run
```

Tests: `flutter test`. Static checks: `flutter analyze`. Initial dependency downloads may require internet; app runtime is designed to work offline. No backend or credentials required.

## Intended behaviour
Log a shop visit, view today's visits and their sync statuses. SQLite stores visits locally before the simulated endpoint is called. The sync service retries transient failures and resumes pending work on app startup/resume/connectivity restoration.

## Reviewer demo
- Enable airplane mode and log a visit.
- Restart the app offline and verify it remains.
- Restore connectivity and observe sync.
- Use the documented fail-next demo control (if implemented) to observe automatic retry.

## Implementation notes (complete after building)
- Architecture and design decisions: see `docs/`.
- Actual run/test results: not yet executed.
- Actual supported platforms: not yet verified.
- Known limitations: intended foreground/resume sync only; fake endpoint is not a real server. Update to match implementation.
- One next improvement: real idempotent backend and OS-aware persistent background sync (select one and explain trade-off in final README).
- Screenshots / recording: add only if actually captured.
