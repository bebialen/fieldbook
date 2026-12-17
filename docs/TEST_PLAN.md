# Fieldbook — Verification plan

## Automated priority (minimum two meaningful tests)
Use injected fake repository/API, clock and controlled scheduler where useful; no real network, random failures or long wall-clock sleeps. Prefer testable real service logic rather than tests that merely verify mocks.

| Scenario | Assertion |
|---|---|
| Successful sync | Pending record submitted with UUID; acknowledged record becomes synced, original content preserved |
| Failure then retry | First call fails; record stays pending, attempt/deadline persisted; advance fake time, second succeeds with same UUID |
| Offline save | Local write succeeds without endpoint call; pending visible |
| Concurrent triggers | At most one in-flight request; new eligible row during drain is eventually processed |
| Restart recovery | Recreate service with pending record and retry metadata; due row is retried |
| Today boundary | Local calendar date filter excludes yesterday; old pending records still sync |
| Widget/form | Blank required fields rejected; local save success returns to list |

If time permits, test persistence using real SQLite via sqflite_common_ffi or an emulator integration test. Fake repository unit tests alone do not prove actual disk persistence.

## Manual reviewer walkthrough
1. Fresh launch; verify empty state and form validation.
2. Enable airplane mode; save two visits. Verify pending status and correct counts.
3. Terminate process and relaunch offline; verify both visits remain with notes/outcomes intact.
4. Restore connection; observe automatic sync and updated counts.
5. Enable fail-next demo control, save a visit; verify retry pending then success. If transient state is too brief, use recorded evidence or controlled test.
6. Repeat retry taps and save while sync is active; no duplicate visits.
7. Check narrow screen, long text, large font, keyboard, offline banner, disabled animation if applicable.

## Commands and reporting
```
dart format lib test
flutter analyze
flutter test
flutter run
```
Run commands when environment permits; record actual results and unresolved errors in README. Distinguish automated, manually verified and unverified scenarios. No fabricated screenshots or test results. Optional screen recording: show offline save, restart, restoration and failure/retry, link a real file or accessible URL in README.
