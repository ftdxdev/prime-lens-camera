# Changelog

All notable changes to this project are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Dates are KST (UTC+9). See [WORKLOG.md](WORKLOG.md) for background and decisions.

## [Unreleased]
pubspec is still `0.4.0+5`; these changes will ship in the next version bump.

### Added
- Gallery save failure shows a snackbar with a **Retry** action (`6fcb301`, PR #1).
- Film sheet: **"Edit this film"** text button replaces the tune icon (`6fcb301`).
- New ko/en strings `cropMode` ("크롭 촬영" / "Crop capture") and `editThisFilm` (`6fcb301`).
- Brand artwork in `design/brand/` (logo, app icon, store feature graphic) (`f4ca928`).
- `WORKLOG.md` (project history, decisions, market research summary) and this changelog (`38420fd`).
### Changed
- Info strip shows "Crop capture" by default when cropping; tap toggles lens/zoom/crop details (`6fcb301`).
- Android launcher icons replaced at all densities (mdpi–xxxhdpi) with the Prime Lens icon (`f4ca928`).
- Android volume-key shutter is handled natively (`4df763c`).
  - `MainActivity.dispatchKeyEvent` forwards key presses over MethodChannel `com.aac.primelens/volume`.
  - It fires only when the camera route is current, the app is in the foreground and the setting is on; key repeat is ignored.
  - iOS keeps `HardwareKeyboard`.
- Default branch renamed to `main`; `.gitignore` hardened (signing keys, env files, build outputs) (`38420fd`).
### Pending (not merged)
- `origin/build/prime-lens-apk`: `.github/workflows/build-android-apk.yml` (CI universal APK build), awaiting review.

## [0.4.0+5] - 2026-11-22 — `b953966`
### Added
- English localization (ARB, 195 strings). Korean when the device's first locale is `ko`, otherwise English.
- Focal-length aliases: 24 Street · 28 Snap · 35 Story · 50 Eye · 75 Portrait. They appear on the lens ring (under the numbers) and in the LCD info strip.
- Film picker sample photos: 4 CC0 Wikimedia Commons photos (street, landscape, food, people).
  - All 9 built-in films are pre-rendered with the app's own pipeline (36 WebP thumbnails, ~1.24 MB).
  - Switch scenes with chips or by swiping; a "My photo" toggle shows the last shot.
  - Custom filters render on the fly from the bundled samples.
- Editor default preview uses the bundled street sample.
- Share text (`Prime Lens Camera · 35mm Story · Chrome`).
- Tests for aliases, l10n, renamed ids, sample assets (pipeline-exactness check) and credits (97 total).
### Changed
- **Renamed to Prime Lens Camera.**
  - Application id / bundle id `com.aac.primelens` (installs as a new app, separate from the old `com.aac.focalcam`).
  - Android label, iOS display name, `PRIME LENS` engraving.
  - Gallery album `Prime Lens`, EXIF Software `Prime Lens Camera`, file prefix `PL_` (old `FC_` files still parsed).
- Lens ring height 60 → 64 dp; the max-wide indicator dot moved next to the alias.
### Fixed
- Film sheet header and "new filter" cell no longer overflow with long (English) labels.

## [0.4.0] - 2026-11-22 — `e3276c5`
### Changed
- Shutter sound is a self-synthesized soft mechanical click (`assets/sounds/shutter.wav`, −14 dBFS peak, ≈ −8 dB vs. the AOSP default).
  - Android plays it via `SoundPool` on the system sonification stream; iOS via `AVAudioPlayer` (ambient).
  - It stays always on. Untested on hardware.
### Added
- `CREDITS.md`.

## [0.3.0] - 2026-11-22 — `deb66fb`
### Added
- Design team "Machined Body" UI:
  - focal ring with detents and haptics, LCD info strip, film plate, contact-sheet film picker
  - mechanical shutter (haptics + sound + 60 ms blackout), volume-key shutter
  - 5-tab editor with ruler sliders, redesigned gallery and settings
- EXIF shot info (35mm-equivalent focal length, description, UserComment) and a per-photo JSON index; daily shot counter.
- IBM Plex Sans KR / Mono fonts (SIL OFL 1.1); custom line icons.
### Changed
- No pinch zoom (prime-lens concept).
- Shutter sound cannot be turned off.
- Focal ring disabled on the front camera.

## [0.2.0] - 2026-11-22 — `f375be3`
### Added
- Per-device focal calibration: a 20-model lens table, Camera2/AVFoundation auto-detection, and manual override.
- Lens selection (longest lens at or below the target) and a real-mm badge.
- Device lens info in settings.

## [0.1.0] - 2026-11-22 — `4e2a8dc`
### Added
- MVP (working title "포칼캠 / FocalCam"):
  - 24–75 mm focal selection with zoom and center crop
  - 9 trademark-safe film looks
  - custom preset editor
  - pure-Dart develop pipeline
  - gallery save
  - unit tests
