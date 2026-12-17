# Fieldbook — Offline-first sync contract

## Guarantees and limitations
A visit is acknowledged to the user only after SQLite commit. Network is best-effort; a visit is marked synced only after the fake endpoint acknowledges it. Preserve all visits after failures. Foreground/resumed sync is core; OS-managed background execution while terminated is not implemented unless explicitly completed and verified. Connectivity signals indicate transport, not guaranteed internet. Local stub deliberately models network behavior but does not prove real remote delivery.

## Flow
1. Validate form, generate UUID once per accepted submission, insert pending record with UTC timestamp. Publish database update and navigate back.
2. Trigger sync without awaiting it in the form. Trigger on startup, app resume, connectivity restoration, new saves, retry timer and manual retry.
3. If known offline, do not call endpoint. Leave rows pending. Treat connectivity as a hint; handle request exceptions even when transport is present.
4. One sync drain at a time. Coalesce triggers, but remember a rerun requested during active drain to avoid missing newly inserted visits. Select eligible pending rows across all dates, oldest first; process sequentially. Avoid blocking later eligible rows because one fails.
5. Fake API receives stable UUID and visit payload. Simulate finite latency, timeout/transient failure and success. On ack, atomically mark synced, clear retry/error metadata, set synced timestamp. On error, leave pending and persist updated attempt_count, next_retry_at and safe error category.
6. Retry with bounded exponential delay: first failure 2s, then 4s, 8s, 16s, 32s, max 60s for this demo. Schedule earliest due retry while app active, cancel/recompute on lifecycle/connectivity changes; no tight loop. On restart read persisted deadlines and recover due work. Manual retry may bypass delay once, never parallelize or loop.
7. If process dies after fake acceptance but before local acknowledgement, next run sends same UUID. Fake stub should model idempotent acceptance (same UUID returns success without creating another record); if fake receipts are in-memory only, state that cross-restart remote dedup is not demonstrated. Prefer a tiny separate durable fake receipt table keyed by UUID if time permits; this simulates, not replaces, a server idempotency key.

## Deterministic demo controls
Use clearly labeled debug/demo controls accessible from list (not an extra primary screen): normal, fail next request, optional force offline, restore normal. No random failure by default. Failure mode must actually exercise the same retry path. Airplane mode must also be testable through connectivity monitoring. Avoid logging notes or personal data. If controls aren't implemented, document exact reproducible alternative.

## State presentation
- Pending: local commit done; waiting for connection/turn.
- Syncing: active in-memory request; persisted state still pending.
- Retry pending: a failed attempt with retry metadata; show readable retry status.
- Synced: acknowledged and persisted; never equate connectivity with success.

## Edge cases
App restart mid-request, new save mid-drain, repeated connectivity events, network loss mid-request, API timeout, day rollover, database write failure after remote ack. A failed database status update must not discard the original row; leave recoverable and avoid hot retries. Dispose listeners/timers; do not promise sync during OS suspension. Production next step: actual backend with server-side idempotency and persistent OS-aware background scheduling.
