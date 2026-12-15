# Platform gate

Blocks every device except iPhone and iPad. Source: `client_web/js/platform-gate.js`, loaded first in `<head>` by `index.html`, `scan.html` and `scan_simrs.html`.

<img src="../screenshots/gate-android.png" width="240" alt="Blocked screen on Android">

## Behaviour

1. Reads the User-Agent and `maxTouchPoints`.
2. iPhone, iPad or iPod (including iPadOS posing as a Mac with a touch screen): nothing happens.
3. Otherwise calls `window.stop()` and replaces the whole document with one message.

| Visitor | Message |
| --- | --- |
| Android, including "Desktop site" mode | `Please use the app from Play Store` |
| Anything else | `This page is only available on iPhone and iPad.` |

## Layout

| Item | Spec |
| --- | --- |
| Background | `#0f172a`, full viewport, centred |
| Text | `#f8fafc`, 600 20px/1.5 system-ui, max width 22em, padding 24px |
| Controls | None. There is no link to the Play Store and no way back |

## Notes

- English text in an otherwise Indonesian app.
- This is guidance, not security: the API stays open for the Android app.
- A new page must include this script as its first script.
