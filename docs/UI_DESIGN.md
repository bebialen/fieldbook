# Fieldbook — Visual design specification

## Identity
Fieldbook. Tagline: “Every visit counts.” Premium field journal meets contemporary operations dashboard. Warm ivory canvas, deep forest ink, soft lime accent, subtle contour lines and custom storefront illustrations. High legibility outdoors matters more than decoration. No default-looking blue Material CRUD, excessive gradients, glass effects or gratuitous shadows.

## Design tokens
| Token | Value | Use |
|---|---|---|
| canvas | #F6F5EE | page background |
| surface | #FFFFFF | cards and fields |
| forest | #173D32 | primary action, hero |
| ink | #192420 | main text |
| muted | #52645A | secondary text |
| sage | #D8E9B8 | accents on dark forest |
| amber | #E9AC5C | warning accent, not small text on white |
| warning ink | #82500E | pending text |
| success ink | #216347 | synced text |
| error ink | #A62F35 | errors |
| outline | #DDE3D9 | borders |

Typography: system sans or bundled licensed font, no runtime downloads. Strong display title 32–36sp, heading 22–24sp, body 15–16sp, metadata 12–14sp. Use Flutter theme tokens and semantic text styles. Spacing scale 4/8/12/16/24/32; page margin 20; cards radius 20, fields 14, primary buttons 16. Minimum touch targets 48 logical px. Respect system text scaling, safe areas, keyboard and contrast; statuses use text + icon, never color alone.

## Screen 1 — Today
- Small Fieldbook wordmark and simple pin/check mark; local date in readable format.
- Heading “Today's visits” with concise supporting copy.
- Forest hero card: large total count, synced and waiting counts; subtle contour pattern clipped inside card and never behind illegible text. Counts refer to today's records. Show global pending count separately if older visits await sync.
- Offline banner when no transport; distinguish request failure from known offline state. Copy never implies a record was saved before database success.
- Visit section: vertically spaced cards with storefront icon, shop name, time, outcome label, note preview (wrap or expand in-place), sync status. Long strings wrap or truncate intentionally. Use accessible icons for pending, syncing, retry pending and synced.
- Empty state: small original storefront illustration, “Your day starts here”, short copy, visible log CTA. Optional one-shot animation, static fallback.
- Prominent bottom “Log a visit” action, safe-area aware. No unnecessary bottom navigation for two screens.
- Manual “Retry sync” action when pending records exist; no hidden gestures. Optional overflow action for clearly labeled demo controls if time allows.

## Screen 2 — Log a visit
- Back button, title “Log a visit”, supporting copy “Capture the details while they're fresh.”
- Shop name field with storefront icon and example placeholder.
- Three selectable outcome tiles/chips with text and icons; clearly selected state, single choice.
- Multi-line note field with optional label and character counter.
- Optional photo attachment only if core completed.
- Persistent bottom “Save visit” action, keyboard-safe layout. Small reassuring label “Saved on this device first.”
- During local save, show progress and prevent double submission. On successful commit, return to list with brief snackbar. Network does not block the save.

## Motion
150–250ms subtle transitions, restrained press feedback and list insertion; respect reduced-motion settings. Optional local Lottie storefront/welcome animation (one shot, ~1.5–2s, no mandatory onboarding or network). Pending indicator static; active syncing may use a small progress indicator. Never make animation the only status cue.

## Visual QA
Inspect actual emulator screenshots at typical phone width and a narrow phone, large text, keyboard open, empty/populated/offline states. Prefer polishing hierarchy and spacing over adding features. Use a consistent custom icon style; no stock photos needed. Do not claim visual QA if emulator unavailable.
