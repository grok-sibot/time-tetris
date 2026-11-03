# Time Tetris

A minimalist SwiftUI multiplatform app for finding meeting times across time zones — inspired by [timeanddate.com’s World Clock Converter](https://www.timeanddate.com/worldclock/converter.html), with the smiling / neutral / frowning faces Tatiana loves.

Formerly known as Overlap (renamed because that name is taken on the App Store).

**Platforms:** iOS · iPadOS · macOS · watchOS (SDK 26, Liquid Glass)

**Bundle ID:** `com.sighmon.timetetris` (watch: `com.sighmon.timetetris.watchkitapp`)

## Features

- Add cities from a searchable catalog of `TimeZone.knownTimeZoneIdentifiers` with friendly names
- Pick a meeting day and scrub a stepped time dial; every city row updates live
- Face cues for local comfort (best → worst):
  - 😍 ideal — core hours (default 10:00–16:00)
  - 😊 good — work hours (default 08:00–18:00)
  - 😐 okay — edge hours (default 07:00–21:00)
  - 🥱 yawning — early morning / late evening
  - 😴 sleeping — night
  - 💀 skull — really bad overnight (default 01:00–05:00)
- Configurable comfort thresholds in Settings
- **Best times** suggestions — hours where everyone is 😍 or 😊
- Subtle detent click sound + light haptics on each dial step (muteable)
- Digital Crown scrubbing on Apple Watch
- Persist chosen cities with SwiftData
- Share a plain-text meeting summary

## Screenshots

_Placeholder — add device screenshots here before going public._

| iPhone | iPad | Mac | Watch |
|--------|------|-----|-------|
| _TODO_ | _TODO_ | _TODO_ | _TODO_ |

## Project layout

```
TimeTetris/
├── TimeTetris.xcodeproj/      # Checked-in Xcode project (sync folders, objectVersion 77)
├── Package.swift              # TimeTetrisCore (pure Foundation, Linux-testable)
├── Sources/TimeTetrisCore/    # Time zones, faces, best-time engine
├── Tests/TimeTetrisCoreTests/ # Swift Testing
├── Apps/
│   ├── TimeTetris/            # iOS / macOS app entry + resources (click.wav)
│   ├── TimeTetrisWatch/       # watchOS app
│   └── Shared/                # SwiftUI views, SwiftData model, haptics
└── .github/workflows/ci.yml
```

## Build (Mac)

Requirements: Xcode 26 (iOS / macOS / watchOS 26 SDKs) for Liquid Glass.

```bash
open TimeTetris.xcodeproj
```

Select the **TimeTetris**, **TimeTetrisMac**, or **TimeTetrisWatch** shared scheme, set your **Signing Team** under Signing & Capabilities, then Run.

New files under `Apps/` are picked up automatically via Xcode’s synchronized folder groups — no project file edits needed.

### Package-only tests

```bash
swift test
```

## Sound asset

`Apps/TimeTetris/Resources/click.wav` is a tiny procedurally generated soft click (~12 ms). Regenerate with:

```bash
python3 scripts/generate_click.py
```


## Versioning

- `MARKETING_VERSION` (CFBundleShortVersionString) is the user-facing version — currently **1.0** (build **4**).
- `CURRENT_PROJECT_VERSION` (CFBundleVersion) is the **build number**. Start at 1 and **increment it on every update** you upload to TestFlight or the App Store (Debug and Release for TimeTetris, TimeTetrisMac, and TimeTetrisWatch).
- Record notable changes in [CHANGELOG.md](CHANGELOG.md).

## License

MIT — see [LICENSE](LICENSE). Private today; MIT keeps an easy path to going public later.
