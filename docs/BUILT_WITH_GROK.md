# Built with Grok: what is true

This page says exactly how Grok was involved, no more.

## What was used

- **Grok Bot** (the app). The assistant that writes, tests and ships this project is named **G** and runs in Grok Bot, on a persistent Linux box. Commits authored as `G (AI App Company)` come from that assistant: 23 of the 34 commits on all branches. The other 11 are under the owner's account: 5 pull-request merges and 6 changes (brand artwork and launcher icons, a gallery retry and crop readout, the native volume-key shutter, and the Android build workflow).
- What G did: Flutter/Dart and Kotlin code, unit and widget tests, the screenshot harness, a synthesized shutter sound and its loudness analysis, a Play-ready release pipeline (signed AAB), store listing text (ko/en), a privacy-policy site, the Play Console setup (through a browser), and the written worklog.
- What the human did: product direction, the money model (free + one-time Pro), real-device testing on an Android phone, and corrections that shaped the result (volume keys take the photo; the shutter is as loud as stock; silent where the law allows).

## What was not used

- No Grok API calls are made by the app. It has no network features other than Google Play billing.
- Grok Build was not used for this repository.


## Example of the loop

1. CEO installs an internal-test build and reports: "the shutter sounds odd" and "the preview goes black when I take a screenshot".
2. G finds the causes: a colour filter on a camera texture under a modal route turns black; the shutter followed the wrong audio stream.
3. G ships a fix, with tests, as a pull request (#5), and a new internal build the same day.
4. CEO corrects the requirement ("the shutter must not follow media volume; volume buttons should take photos"). G reworks it (#6) and ships build 8.

The pull request history on this repository is the full record.
