# Fieldbook — Product requirements

## Goal
A field agent can record a shop visit in seconds, see today's visits, and trust that a saved visit survives loss of signal and app restarts. This is the ID8NXT 60-minute take-home, not a production platform.

## Core scope
- Exactly two primary screens: Today's visits and Log a visit. No login, onboarding route, remote account, or mandatory setup.
- Form: required trimmed shop name (1–100 characters), required outcome (Successful, Follow-up, Not interested), optional note (up to 500 characters). These outcome labels and limits are implementation choices, not brief requirements.
- Save locally first; show confirmation only after durable database insertion. Disable duplicate taps while saving. Preserve form input on save failure. Return to list on success.
- Today's visits use device-local calendar day, newest first; show shop, time, outcome, note if present, and explicit sync status. Refresh day boundaries on resume and while open if practical. Older unsynced visits must still sync.
- Pending visits remain readable offline and after restart. Fake API acknowledges visits; failed requests retry automatically while app is active, on connectivity restoration and on restart. Provide manual retry for demonstration.
- Show a useful empty state, no fake production records. Show a nonblocking offline message: “You're offline. Visits are saved on this device.”

## Acceptance criteria
1. Launch on an empty database and see a usable list with a prominent log action.
2. Save a valid visit in airplane mode; it appears immediately as pending and survives process termination/relaunch.
3. Restore connectivity; pending records become synced after acknowledgement without user action while app is active.
4. Simulate a transient endpoint failure; record remains saved, retry is scheduled, and eventually succeeds.
5. A repeated sync attempt uses the same visit ID; local list never duplicates the visit.
6. Validation errors are visible and accessible; no network is needed for normal navigation or saves.
7. `flutter run` works with a configured Android emulator; `flutter test` runs without external services.

## Stretch scope (only after core passes)
- Deterministic automated sync/retry tests are strongly preferred even though listed as optional in the brief.
- Optional shop-front photo: copy into app-owned durable storage, never rely on a temporary camera path; handle permissions and cancellation. Document whether fake sync includes photo data.
- Short screen recording linked from README.
- Optional local Lottie motion in empty state or brief first-use welcome embedded in the list. No additional onboarding screen: the brief calls for two screens. Never delay access to form.

## Non-goals
Real backend, authentication, maps, location tracking, analytics, mandatory onboarding, complex background scheduling, multi-module architecture, store distribution.

## Definition of done
Core acceptance criteria verified; analyze and tests actually run where possible; README documents run instructions, fake endpoint controls, limitations and one next improvement. No secrets, employer code or fabricated verification results.
