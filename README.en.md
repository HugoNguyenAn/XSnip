# XSnip `v3.1.1`

[![Release](https://img.shields.io/github/v/release/HugoNguyenAn/XSnip?label=Release&color=0ea5e9&style=flat-square)](https://github.com/HugoNguyenAn/XSnip/releases/latest)
[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011%20x64-0078D6?style=flat-square&logo=windows&logoColor=white)](https://github.com/HugoNguyenAn/XSnip/releases/latest)
[![Stack](https://img.shields.io/badge/.NET%2010-C%23%20%7C%20WPF%20%7C%20Win32-512BD4?style=flat-square&logo=dotnet&logoColor=white)](https://github.com/HugoNguyenAn/XSnip)
[![DPI](https://img.shields.io/badge/DPI-Per--Monitor%20v2-6366f1?style=flat-square)](https://github.com/HugoNguyenAn/XSnip)
[![Privacy](https://img.shields.io/badge/Privacy-100%25%20Offline-10b981?style=flat-square)](SECURITY.md)
[![License](https://img.shields.io/badge/License-All%20Rights%20Reserved-64748b?style=flat-square)](LICENSE.txt)

Fast screenshot, scrolling capture (`ScrollCap`), and annotation utility for Windows 10 / 11 x64.
Runs 100% offline with zero telemetry and ships as a self-contained `.NET 10` package.

**[Download Latest Release](https://github.com/HugoNguyenAn/XSnip/releases/latest)** · **[Tiếng Việt README](README.md)** · **[Security](SECURITY.md)** · **[License](LICENSE.txt)**

---

## Features

- **Instant `Win + Shift + S` capture:**
  - Dedicated Win32 hook thread (`XSnipHookThread`) decoupled from WPF UI stalls to avoid `LowLevelHooksTimeout`.
  - Self-healing hook recovery across lock/unlock, sleep/resume, and Explorer restarts.
  - Disables Snipping Tool's Print Screen takeover while preserving `Win + Shift + R` (Screen Record) and `Win + Shift + T` (OCR).
- **Overlay & 4-Way Right-Drag Compass:**
  - Drag to select region · Click a window to snap-capture · Click empty desktop for full screen.
  - Right-click hold (~100ms) or Middle-Click toggles `ScrollCap`.
  - 4-way right-drag: `▲` Record · `▼` OCR · `◄` ScrollCap · `►` Full Screen.
  - Pixel magnifier (`Alt` / `M`), multi-monitor support, and Per-Monitor DPI v2.
- **Scrolling Capture (`ScrollCap`):**
  - Smooth stitching with automatic end-of-page detection; cancel with double right-click or `Esc`.
- **Raw Input Precision Touchpad Gestures:**
  - Global: 3-finger tap to capture.
  - Overlay: 2-finger hold (`150ms`) for ScrollCap.
  - Editor: 2-finger pan · 2-finger tap (Copy) · 3-finger tap (Undo) · 4-finger tap (Clear).
- **Annotation Editor:**
  - 33 Vim-style shortcut badges (`F`), cursor-anchored color picker (`Space`), right-hold + scroll stroke sizing (`1 → 40`).
  - Pen, Highlighter, Arrow, Shapes/Brace, Text, Step Numbers, Blur, Ruler, Crop, Eraser, Beautify, Pin, OCR, Grid, and Draft tag.
  - Instant dual toast notifications and live **ENG / VIE** switching in Settings (`5`).
- **Hot-reloadable `config.ini`:** adjust colors, opacity, hotkeys, scroll speed, and gesture thresholds without reinstalling.

---

## Installation (Windows 10 / 11 x64)

1. Download **`XSnip-v3.1.1-Setup.zip`** from [Releases](https://github.com/HugoNguyenAn/XSnip/releases/latest).
2. *(Optional)* Verify the SHA-256 hash against [`SHA256SUMS.txt`](SHA256SUMS.txt):
   ```powershell
   Get-FileHash .\XSnip-v3.1.1-Setup.zip -Algorithm SHA256
   ```
3. Extract the entire archive to a folder (do not run from inside the zip preview).
4. Run **`Setup_XSnip.cmd`** and confirm the one-time UAC prompt.
   - Install path: `%LocalAppData%\Programs\XSnip`
   - Default screenshots folder: `%UserProfile%\Pictures\XSnip`
5. Press **`Win + Shift + S`** to capture.

---

## Troubleshooting (Windows 11)

- If setup stops at step `6/6` or fails to launch, run [`XSnip_Diagnose_And_Fix.cmd`](XSnip_Diagnose_And_Fix.cmd). It clears Mark-of-the-Web, checks Smart App Control state, verifies the `XSnip` scheduled task, and exports `Desktop\XSnip_Diag_Log.txt` without touching Windows Defender.
- Because the release build is not signed with a commercial EV certificate, SmartScreen may prompt on first run and Smart App Control (`State=1/2`) may block unsigned executables.

---

## Uninstall

Run `Uninstall_XSnip.cmd` to remove the scheduled task and shortcuts and restore `PrintScreenKeyForSnippingEnabled = 1`. Saved screenshots remain untouched.

---

<sub>© 2026 HugoNguyenAn · [License](LICENSE.txt) · [Security](SECURITY.md) · [Notices](NOTICE.txt)</sub>
