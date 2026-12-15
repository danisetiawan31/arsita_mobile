---
trigger: glob
description: How to turn the web design documents into Flutter screens
globs: lib/ui/**, assets/**
---

# UI rules

- The design is `.agents/Design/`: start at `README.md` and `foundations.md`, then the screen's document.
  `screenshots/` is the visual target. Text in the documents wins over `Screenshot/`.
- The documents measure the web at 390 px wide: **1 CSS px = 1 dp**. Do not scale by screen width.
- Colours, radii, shadows and gradients come from the theme (`lib/ui/core/themes/`). No hex values in
  feature widgets.
- Light theme only.
- It must not overflow at 320x568 and 360x640 dp with text scale 1.3 (old phones). Scroll instead of
  shrinking. Write a widget test for it.
- Deliberately unlike the web, to fix its defects:
  - no text below 11 sp; touch targets at least 48 dp; keypad keys are real buttons with semantics
  - PIN is exactly 6 digits
  - every dialog is themed; "Batal", never "Cancel"
  - no legend entry for something that is never drawn
- The app has no platform gate (the web's "use the app from Play Store" screen).
- Blur (`BackdropFilter`) is slow on old GPUs: use a plain dimmed scrim.
- A feature the API cannot serve is handled as in `.agents/docs/api-requirements.md`. No dead buttons and
  no fake data outside demo mode.
