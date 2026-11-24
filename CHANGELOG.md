# Changelog

All notable changes to Time Tetris are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0] — 2026-11-03

### Changed (build 17)
- macOS Settings is fixed. The likely cause on macOS 15 was presenting `SettingsView` only as a sheet: `NavigationStack` + `Form` does not report a usable intrinsic size, so the sheet often opened empty or tiny, and there was no `Settings` scene for the system Settings menu / ⌘,. Settings now uses a `Settings { }` scene and a `SettingsLink` toolbar item, a grouped `Form` with an explicit minimum frame, and a Done button only on the iOS sheet.
- Dial card inner padding and corner radius now match the other cards (`14` pt padding, 16 pt continuous rounded rect, same list insets as city rows). The heatmap sizes itself to its content (width preference only); the old `HeatmapHeightKey` default of 200 and the extra bottom gap under the legend are gone.
- Tetrominoes are removed from city rows on iOS, macOS and watchOS. The logo line-clear animation still runs: pieces appear and fall into a completed line in the overlay only. The red/adaptive dial thumb still uses `TetrominoCellView`.
- City picker: it was not using a native Apple city database. It searched `TimeZone.knownTimeZoneIdentifiers` (IANA zones turned into names). Apple has no public API for the Clock app’s world-city list. On iOS and macOS the picker now also queries `MKLocalSearchCompleter` (address results) and resolves a selection with `MKLocalSearch` to `MKMapItem.timeZone`, covering the cities Apple Maps knows. The IANA catalog remains instant / offline results, and is the only source on watchOS (MapKit’s completer is not available there). `SavedCity` already persists city name, country/region and time zone identifier.


### Changed (build 16)
- The leftover macOS 26.0 requirement was `LSMinimumSystemVersion` in `Apps/TimeTetris/Info-macOS.plist` (pbxproj `MACOSX_DEPLOYMENT_TARGET` was already 15.0). It is now 15.0. `Package.swift` platforms were also raised from macOS 14 to 15 so every macOS target agrees. watchOS stays 26.0. Liquid Glass remains behind `#available`.
- The dial card no longer uses a hard-coded dark fill (`#0C0F0F`) or forced white type. It uses the same glass / material card as the other cards and follows system light and dark mode (`.primary` / `.secondary`). Heatmap Asleep, the hour outline and the slider thumb are adaptive; Good / Meh keep the sage and tan comfort colours. The dial-card preview no longer forces `.preferredColorScheme(.dark)`. Nothing in the app forced dark mode app-wide.
- Extra space below the legend is gone (tighter card bottom inset, no extra vertical padding under the heatmap).
- House icons are removed from the local city name and from the heatmap’s local (ADL) row label.
- The main time is a bit bolder (`.light` instead of `.ultraLight`).


### Fixed (build 15)
- Added missing explicit `return`s in `TetrominoShape.cells(bottomAlignedInRows:)` and `TetrominoStyle.boardSize(columns:rows:cellSize:)`.

### Fixed (build 14)
- `HeatmapHeightKey.defaultValue` is now `static let`, fixing the Swift 6 "not concurrency-safe" error.

### Fixed (build 13)
- `LineClearShareView.packedLines` failed to compile ("opaque return type… no return statements"): added an explicit `return` since the computed property isn't a ViewBuilder.

### Changed (build 12)
- Dial card matches Tatiana's mockup: large centred ultra-light time (numericText flip, 12/24h), house icon and bold local city name, then a secondary "ACDT (UTC+10:30) · Tue 17 Nov" caption.
- Comfort heatmap above the slider: local city first (house + 3-letter code, e.g. ADL) then each saved city (SYD, LON, NYC…). 24 hourly rounded Tetris-style cells, coloured Good (sage #9CB59F), Meh (tan #B9A682) or Asleep (dark #262B2C) from existing comfort thresholds (good = heart-eyes/smiling, meh = neutral/yawn, asleep = sleeping/skull). Columns are aligned to the local reference day. A light rounded-rect outline (~1.5 pt) highlights the selected hour column and moves with the slider.
- Slim slider: thin track, sage fill to the left of an off-white Tetris-cube thumb (no longer red), grey to the right, labels 00:00 / 12:00 / 24:00 (or 12am / 12pm / 12am). Hourly tick marks removed. 15-minute steps, haptics, clicks and staggered city-row refresh are unchanged. The grid is built with Canvas and is static for a given day/cities/thresholds — only the outline moves while scrubbing.
- Legend row under the slider: Good, Meh, Asleep. The card itself is a dark rounded panel (#0C0F0F) as in the mockup.
- City rows still show greyscale tetrominoes (the mockup's list rows don't; left as-is so those earlier marks stay visible).
- watchOS is unchanged (no compact heatmap — the crown dial stays as it is).
- TimeTetrisCore: `ComfortCategory` mapping, 24-hour `dayHours` / heatmap rows, city short codes, and timezone caption helpers, with unit tests (including DST).


### Changed (build 11)
- Each city row has a greyscale tetromino in the centre (I, O, T, S, Z, J, L cycling by sort order), with a distinct grey per city that stays readable on #0a0a0a.
- New reusable `TetrominoView` (shape, cell size, colour, corner radius) draws pieces in the app-logo style: slightly rounded square cells, solid colour, small gaps. Xcode preview shows every shape.
- The toolbar logo is larger (40 pt) and tappable. On iOS, iPadOS and macOS it plays a line-clear: the cities' blocks gather into a neat row (`matchedGeometryEffect`, spring animation; Reduce Motion skips to the finished line), a landing haptic and optional click play, then a dismissable “Share meeting times” card uses the existing `MeetingTimeEngine.shareText`.
- The main time-dial thumb is a red (#ff1a1a) logo-style cube; 15-minute steps, haptics, staggered row refresh and ticks behind the track are unchanged.
- The device time-zone city (e.g. Adelaide) sits next to the big main time at the top.
- watchOS: greyscale tetrominoes on city rows, and a red cube on the crown dial (brighter when armed). The logo line-clear animation is iOS/iPad/macOS only.


### Changed (build 10)
- Time editor is now a native popover anchored to the tapped time (city row time or dial time), shown as a real popover on iPhone via `presentationCompactAdaptation(.popover)`. iOS: compact wheel `DatePicker(.hourAndMinute)` only, no Cancel/Done. macOS: popover anchored to the tapped row.
- Times apply live as the picker settles (keeps the current day in that city, snaps to 15 min, haptic, staggered row refresh). Snapped values flow back into the picker without re-committing (no feedback loop). Tapping outside dismisses and keeps the time.
- watchOS: sheet kept, applies live; swipe/back dismisses and keeps the time (Cancel/Done removed).
- Deployment targets lowered: iOS/iPadOS 17.0, macOS 15.0 (watchOS unchanged at 26.0). Liquid Glass stays behind `#available(iOS 26, macOS 26, *)` with `.ultraThinMaterial` / bordered-button fallbacks.

### Changed (build 9)
- City time editor is now time-only (`DatePicker` `.hourAndMinute`): wheel style in a compact 300 pt sheet on iOS/iPadOS, stepper field popover on macOS, default watch picker on watchOS.
- The meeting stays on the current day in the edited city; only hour/minute change. If the result crosses midnight in the local zone, the selected day still updates. Time zone and 12/24-hour behaviour unchanged.

### Changed (build 8)
- Tap any city's time (or the main local time) to open a native date + time editor in that city's time zone — e.g. set 8:00 pm London and the dial, selected day and every other city follow.
- iOS/iPadOS: sheet with a graphical `DatePicker` (date + hour/minute), Done/Cancel, medium/large detents. macOS: popover. watchOS: tapping a city row opens a watch `DatePicker` sheet; the crown dial's arm tap is unaffected.
- The editor respects the 12/24-hour setting by overriding the locale hour cycle.
- Picked times snap to the dial's 15-minute step (dial and crown are step-indexed); if the day changes in the local zone, the selected day updates. Detent haptic fires on set.
- New `MeetingTimeConversion` in TimeTetrisCore (wall-clock ↔ instant, cross-zone conversion, day-change check, step snap) with DST tests (20:00 London → Adelaide in Nov, Jul and late Mar).
- CI: iPhone screenshot launches with `-TTOpenEditor` to show the editor.

### Changed (build 7)

- watchOS: crown dial arming uses explicit `@State isArmed` (default off) for the `#ff1a1a` highlight and crown gating — `.focusable(isArmed)` so watchOS cannot auto-focus at launch or re-select after tap-to-deselect; crown changes ignored while disarmed; `crownValue` resynced on re-arm; disarms on `scenePhase` inactive
- Build number (`CURRENT_PROJECT_VERSION`) bumped to **7** (marketing version remains 1.0)

### Changed (build 6)


- watchOS: tap the meeting time to arm Digital Crown scrubbing — `#ff1a1a` outline/glow while focused; tap again or move focus elsewhere to exit; 15-minute crown detents with haptics; rows still stagger like iPhone
- watchOS: **Add City** button opens the shared `CityPickerView` search sheet; new cities persist via SwiftData `SavedCity` / `sortIndex`
- watchOS: swipe-to-delete / `onDelete` kept; **no reorder** — `EditMode` is unavailable on watchOS, so native drag handles are iPhone/iPad/Mac only
- watchOS: removed the navigation title
- CI captures an Apple Watch simulator screenshot artifact (`time-tetris-watch-screenshot`)
- Build number (`CURRENT_PROJECT_VERSION`) bumped to **6** (marketing version remains 1.0)

### Changed (build 5)

- Settings toggle **24-hour time** (UserDefaults / AppStorage key `timetetris.uses24HourClock`, shared with watch like Show best times); defaults to the system locale’s hour cycle when unset
- In 12-hour mode every clock shows lowercase am/pm: main dial, city rows, best-time chips, dial endpoint labels, watch crown dial / rows / best chips, Settings comfort steppers, and share text
- Digits keep `monospacedDigit` + `numericText` flip via `ClockTimeLabel`; am/pm is a smaller secondary suffix
- Formatting lives in `TimeTetrisCore.TimeTextFormatting` with unit tests for both modes
- Build number (`CURRENT_PROJECT_VERSION`) bumped to **5** (marketing version remains 1.0)

### Changed (build 4)

- City rows use the same horizontal `listRowInsets` (20pt) as the dial, Best times card, and Add button so margins match
- Edit mode shows native reorder drag handles: explicit Edit/Done toggles the same `$editMode` bound onto the `List` that owns `ForEach.onMove` (swipe-to-delete kept)
- Share text leads with the user’s current time zone and its comfort face, labelled “(you)”, then the other cities
- Smoother dial scrubbing: slider time label updates in real time; city rows catch up one-by-one (~40ms stagger, cancellable Task); best times never recompute during drag; dial lives in an isolated `DialCard`
- Build number (`CURRENT_PROJECT_VERSION`) bumped to **4** (marketing version remains 1.0)

### Changed (build 3)

- Best times card (and its empty-state copy) is centred horizontally and stretches to the same width as neighbouring rows on iPhone, iPad, and Mac
- Settings toggle **Show best times** (default on, `UserDefaults` key `timetetris.showBestTimes`); hiding the card uses a subtle animation; watch Best section respects the same preference
- Settings version reads `CFBundleShortVersionString` + `CFBundleVersion` from `Bundle.main` as `1.0 (3)` — never hardcoded
- City list uses native Edit-mode reorder drag handles (`EditButton` + `editMode` + `ForEach.onMove`) and native swipe / Edit-mode delete (`onDelete` + destructive `swipeActions`); removed custom `.draggable` / `.dropDestination` so they no longer fight `onMove`; macOS keeps context-menu Delete; glass stays on row content with clear `listRowBackground` so system controls aren’t blocked
- Build number (`CURRENT_PROJECT_VERSION`) bumped to **3** (marketing version remains 1.0)

### Changed (build 2)

- Dial tick marks sit behind the slider track/thumb (ZStack), centred on the track and lengthened so they peek above and below; hourly ticks stay longer/bolder, all secondary-coloured
- Removed the large “Time Tetris” navigation title on iOS / iPad / macOS; centred `AppIconMark` (combined Design/AppIcon layers on #0a0a0a) in the toolbar via `.principal`, ~30pt with continuous rounded-rectangle mask; window/scene title and accessibility label retained
- Build number (`CURRENT_PROJECT_VERSION`) bumped to **2** (marketing version remains 1.0)

### Added

- Quarter-hour tick marks on the meeting-time dial (short 15-minute ticks, longer/slightly bolder hourly ticks)
- Long-press drag to reorder cities (persisted via SwiftData `sortIndex`); swipe-to-delete and context-menu Delete on iOS/iPad/macOS; swipe Delete on watchOS
- Edit button on iOS for reorder handles as an accessibility alternative to long-press drag

### Changed

- Weekday labels use the full localized name (`EEEE`), e.g. Monday instead of Mon
- Marketing version set to **1.0**; `CURRENT_PROJECT_VERSION` (build number) starts at 1 and is bumped on every update (now **5**)
- Dial scrubbing stays smoother: cached `DateFormatter`s, live city rows refresh on detent without recomputing best-times, haptic/sound stay on 15-minute steps only

### Performance

- `DateFormatter` instances for `HH:mm` and weekday are cached per time zone (creating them on every `body` call was the main hitch while scrubbing)
- Best-hour suggestions are cached and only recomputed when cities, the meeting day, or comfort thresholds change — not on every dial tick
- Live city rows still update on each 15-minute detent so local times and faces stay in sync; number animations keep using `.contentTransition(.numericText)` on the main actor (SwiftUI requires that) with cheap inputs so they do not restart heavy work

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

[1.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v1.0
[0.4.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.4.0
[0.3.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.3.0
[0.2.1]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.2.1
[0.2.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.2.0
[0.1.0]: https://github.com/grok-sibot/time-tetris/releases/tag/v0.1.0
