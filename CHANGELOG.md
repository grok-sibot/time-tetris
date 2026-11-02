# Changelog

All notable changes to Overlap are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] — 2026-11-02

### Added

- Initial private release of Overlap for iOS, iPadOS, macOS, and watchOS
- Searchable city / time-zone picker backed by `TimeZone.knownTimeZoneIdentifiers`
- Stepped meeting-time dial with live local times, day offsets, and 😊 / 😐 / 😞 comfort faces
- Configurable comfort-hour thresholds and “best times” (everyone smiling) suggestions
- Detent click sound and light haptics (Digital Crown on watchOS); mute setting
- SwiftData persistence for chosen cities and plain-text meeting share
- Shared `OverlapCore` Swift package with Swift Testing coverage
- Checked-in `Overlap.xcodeproj` using Xcode synchronized folder groups (objectVersion 77)
- GitHub Actions CI: `swift test`, iOS Simulator, macOS, and watchOS Simulator builds

[0.1.0]: https://github.com/grok-sibot/overlap/releases/tag/v0.1.0
