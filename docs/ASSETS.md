# Fieldbook — Asset and motion plan

Assets support the design; core function must never depend on them. Prefer original lightweight vectors and Flutter CustomPainter over downloaded stock assets. All runtime graphics and optional fonts must be local and declared in pubspec.yaml. No remote fonts, asset URLs or employer material.

| Asset | Target | Format | Priority |
|---|---|---|---|
| Brand mark | Pin/check or open field notebook with check, strong silhouette | SVG, 64x64 viewBox | High |
| App icon | Forest background, sage brand mark, no text; safe central area | 1024x1024 PNG source, platform generated icons | Medium |
| Empty state | Stylized small shop with awning, notebook and subtle path; forest/sage/ivory/amber | SVG, 320x220 viewBox | High |
| Hero contour pattern | Thin organic contour lines, low opacity | CustomPainter or SVG | High |
| Outcome/status icons | Consistent 24dp outline style | Flutter icons or original SVG | High |
| Welcome animation | Small shop awning unfolds, notebook appears, check draws; final frame matches static art | Local Lottie JSON, ~320x220, 1.5–2s, 30fps | Optional |
| Sync success motion | Small check stroke or subtle Flutter transition | Native animation or local Lottie | Optional |

## Lottie guidance
Do not add a third onboarding route or mandatory onboarding. If useful, embed the welcome animation in the first empty state; play once, never delay interactions. Codex may author simple Lottie JSON using supported shape layers/keyframes; validate that it parses and renders on device before shipping. Avoid external image references, unsupported expressions/effects, oversized files or indefinite loops. Respect MediaQuery.disableAnimations; render static SVG fallback on reduced motion, load failure, or absent asset. If no tested animation is available, use the static illustration and document the omission. Do not claim a generated JSON is a working animation until rendered.

## Asset production
Codex can author SVG, CustomPainter, simple Lottie JSON and generate raster exports if local tools exist. It cannot assume access to an image generation model or Figma; if an image tool is actually available, use only within permitted scope. Keep original source files, document third-party asset licenses if any, and never redistribute font files without permission. Prefer system font. Verify pubspec asset paths, no missing asset warnings and offline rendering. Optional README screenshots should be captured from the actual app, not design mockups.
