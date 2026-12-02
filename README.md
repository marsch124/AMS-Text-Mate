# AMS Text Mate

A small Mac helper: mark text with the mouse in any app, and a short list of buttons appears at the text. 15 buttons in four colours: edit it, look it up, work it out, send it to another app. Mac only.

**Build and install:** `Tools/install.sh` copies the Release build into `~/Applications` and opens it. It needs the Accessibility permission (System Settings › Privacy & Security › Accessibility), so it is installed straight onto the Mac, not through TestFlight. Rule tests: `swift test --package-path Core`.

**Specification:** `Docs/SPEC.md`.

Version 0.1, 2 December 2026.
