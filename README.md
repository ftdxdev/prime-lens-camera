# Prime Lens Camera

**A camera app that works like a bag of prime lenses.** Pick a focal length (24 / 28 / 35 / 50 / 75 mm) instead of pinching to zoom, shoot through trademark-free film looks, and build your own. Android first, built with Flutter. Korean and English UI.

![Prime Lens Camera demo](docs/media/prime-lens-demo.gif)

<sub>The demo is stitched together from UI frames rendered from the real widget tree, plus one capture from a real phone (the last frame). It is not a screen recording. A real screen recording is on the roadmap.</sub>

> **Status:** live on the Google Play **internal testing** track (v0.5.2, build 8). Closed testing is the next step. Not on production yet.

## Why

Phone cameras give you a zoom slider. A prime-lens camera gives you a few fixed, honest focal lengths and makes you move your feet. Prime Lens Camera brings that to Android:

- **Real millimetres, per phone.** A built-in table of 20 phone models plus Camera2 auto-detection (focal length and sensor size) converts each phone's lenses to 35 mm-equivalent, so "35" means about the same field of view on different phones. You can calibrate by hand.
- **Honest crop.** If a focal length is beyond what the lenses reach, the app says so: an orange frame shows the area that will be saved.
- **Film looks you can edit.** 9 built-in looks (Standard, Chrome, Vivid, Nega, Cine, Mono, Positive, Negative, Hard Mono), a 5-tab editor (basic, tone, texture, B&W, colour) and "My filters". All parameters are our own; no brand names.
- **A camera that feels like a camera.** Volume buttons take the photo. The shutter is as loud as the stock camera in regions that require a shutter sound, and silent elsewhere when the phone is on silent.

## Screens

| Capture | Film picker | Pro sheet | Crop warning | Filter editor |
|---|---|---|---|---|
| ![](docs/media/main_50mm_vivid_s26ultra_en.png) | ![](docs/media/film_select_sheet_landscape_en.png) | ![](docs/media/pro_sheet_film_en.png) | ![](docs/media/04_75mm_crop.png) | ![](docs/media/03_editor.png) |

Real phone (live camera preview):

<img src="docs/media/01_main_50mm_real_916.png" width="240" alt="Prime Lens Camera on a real Android phone">

All screens except the real-phone one are rendered from the widget tree by `screenshot_test/` with a CC0 sample photo in place of the camera. Details are in [`docs/BUILT_WITH_GROK.md`](docs/BUILT_WITH_GROK.md).

## How it works

- **Pipeline:** pure-Dart "develop" pipeline (tone curve, colour matrix, grain, vignette) on the `image` package. It is memory-safe (down-scaled decode, a decode budget of 52 MP, one develop at a time), with 4096 px default output.
- **Live preview:** an approximation drawn in-route over the camera texture. The saved file uses the exact pipeline.
- **Native bits (Kotlin):** Camera2 lens detection, volume-key capture (`dispatchKeyEvent` over a `MethodChannel`), shutter playback through the right audio stream.
- **Shutter policy:** `lib/core/shutter_policy.dart` decides by SIM, then network, then time zone, then locale, and honours the device's own "must play shutter sound" flag.
- **Pro:** one-time unlock via `in_app_purchase` (product `primelens_pro`). No subscription, no ads. Free tier: 35 mm and 4 films.
- **Tests:** 18 test files of unit and widget tests (focal lengths, calibration, film pipeline, shutter policy and region rules, volume-key shutter, Pro, store docs).

## Built with Grok Bot

Most of this code was written by **G, an assistant running in the Grok Bot app**, working in a Linux box with the Flutter and Android SDKs, under the direction of the CEO of AI App Company. G wrote the code, tests, docs and store assets, built the signed release bundles, and operated Google Play Console through a browser. The CEO set the product direction, tested on a real Android phone and corrected the behaviour (the shutter and volume-key rules came from that feedback). The commit history shows it: commits by `G (AI App Company)` and pull requests merged by the owner. Read [`docs/BUILT_WITH_GROK.md`](docs/BUILT_WITH_GROK.md) for what was and was not done with Grok, and [`WORKLOG.md`](WORKLOG.md) for the decision log.

## Build

```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --release --split-per-abi
```

Release signing reads `android/key.properties` (not in the repo) or the `PRIMELENS_KEY_PROPERTIES` environment variable. Without them the build falls back to the debug key with a warning. See [`store/RELEASE.md`](store/RELEASE.md).

Screenshots: `flutter test screenshot_test/`.

## Layout

```
lib/core      focal lengths, calibration, film params, pipeline, shutter policy, Pro scope
lib/data      app state, device service, IAP store
lib/ui        camera, editor, film sheet, gallery, settings, widgets, theme
android/      Kotlin: Camera2 detection, volume-key shutter, SoundPool
assets/       fonts (OFL), CC0 sample photos, synthesized shutter sound
test/         unit and widget tests
store/        Play listing text, data safety, privacy policy, release guide
```

## Credits and licences

Fonts: IBM Plex (SIL OFL 1.1). Sample photos: Wikimedia Commons CC0. The shutter sound is synthesized by `tool/synth_shutter.py`. Full list in [`CREDITS.md`](CREDITS.md).

Privacy policy: https://primelens-legal.vercel.app/privacy · Contact: ftdxdev@gmail.com

## Licence

**All rights reserved.** This repository is published so you can read how it was built. No licence is granted to use, copy, modify or redistribute the code or assets. Third-party assets keep their own licences; see [`CREDITS.md`](CREDITS.md).

## Known limits

Live preview is an approximation. 24 and 28 mm need a phone with an ultra-wide lens. Per-phone calibration values come from public specs and can be off by 1–2 mm. iOS code exists but has never been built. Closed-test feedback is still being collected.
