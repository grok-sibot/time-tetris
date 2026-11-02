# Changelog

All notable changes to Time Tetris are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.4.0] — 2026-11-02

### Added

- Native SwiftUI digit flips on the meeting dial, city local times, and day-offset labels via `.contentTransition(.numericText(value:))` + `.monospacedDigit()`, driven by the time value and `.snappy` animation (honours Reduce Motion; does not wrap detent haptic/click in `withAnimation`)
- iPad Simulator screenshot artifact in CI (alongside iPhone)

### Fixed

- Comfort-face emoji rendering as “?” / missing-glyph boxes on some simulators (notably iPad): `.drawingGroup` was flattening color emoji through a Metal path that dropped the Apple Color Emoji fallback. Faces are now plain `Text(verbatim:)` with `.font(.system(size:))` only — no `drawingGroup`, `fontDesign`, `monospacedDigit`, or `foregroundStyle` tint on the glyph. Glyphs stay defined as Unicode scalar escapes (`\u{1F60D}` …) with a unit test asserting each face is a single valid grapheme cluster.

### Changed

- Marketing version 0.4.0

## [0.3.0] — 2026-11-02

### Changed

- Renamed the app from **Overlap** to **Time Tetris** (App Store name collision)
- Display name `CFBundleDisplayName` is now `Time Tetris`
- Xcode project / schemes / targets: `TimeTetris.xcodeproj`, `TimeTetris`, `TimeTetrisMac`, `TimeTetrisWatch`
- Shared package: `TimeTetrisCore` (was `OverlapCore`)
- Bundle identifiers: `com.sighmon.timetetris` and `com.sighmon.timetetris.watchkitapp`
- GitHub repository: `grok-sibot/time-tetris`
- Marketing version bumped to 0.3.0

## [0.2.1] — 2026-11-02

### Fixed

- Meeting-time dial was heavily frosted/illegible: it was wrapped in `GlassEffectContainer` as well as background glass, so Liquid Glass sampling blurred the time label, thumb, and tick marks. Use background-only glass (same as city rows). Dial time stays the meeting instant in the device time zone, matching city conversions of the same `Date`.

## [0.2.0] — 2026-11-02

### Fixed

- Comfort-face emojis no longer disappear on device/simulator: Liquid Glass was applied with `.glassEffect` on the row content, which runs child `Text` through vibrancy and blanks color emoji. Glass is now a background only, and `FaceView` flattens glyphs with `drawingGroup`.

### Changed

- Expanded the comfort scale (best → worst): 😍 ideal, 😊 good, 😐 okay, 🥱 yawning, 😴 sleeping, 💀 skull
- Best-times suggestions prefer hours where everyone is 😍 or 😊
- Settings expose the full graded bands; accessibility labels cover every face

## [0.1.0] — 2026-11-02

### Added

- Initial private release of Overlap (now Time Tetris) for iOS, iPadOS, macOS, and watchOS
- Searchable city / time-zone picker backed by `TimeZone.knownTimeZoneIdentifiers`
- Stepped meeting-time dial with live local times, day offsets, and comfort faces
- Configurable comfort-hour thresholds and “best times” suggestions
- Detent click sound and light haptics (Digital Crown on watchOS); mute setting
- SwiftData persistence for chosen cities and plain-text meeting share
- Shared `TimeTetrisCore` Swift package with Swift Testing coverage
- Checked-in `TimeTetris.xcodeproj` using Xcode synchronized folder groups (objectVersion 77)
- GitHub Actions CI: `swift test`, iOS Simulator, macOS, and watchOS Simulator builds

[0.4.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.4.0
[0.3.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.3.0
[0.2.1]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.2.1
[0.2.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.2.0
[0.1.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.1.0
