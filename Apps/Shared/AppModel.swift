import Foundation
import SwiftUI
import SwiftData
import TimeTetrisCore

@Model
final class SavedCity {
    @Attribute(.unique) var timeZoneIdentifier: String
    var cityName: String
    var regionName: String
    var sortIndex: Int

    init(city: CityTimeZone, sortIndex: Int) {
        self.timeZoneIdentifier = city.timeZoneIdentifier
        self.cityName = city.cityName
        self.regionName = city.regionName
        self.sortIndex = sortIndex
    }

    var asCity: CityTimeZone {
        CityTimeZone(
            timeZoneIdentifier: timeZoneIdentifier,
            cityName: cityName,
            regionName: regionName
        )
    }
}

@MainActor
final class TimeTetrisViewModel: ObservableObject {
    @Published var selectedDate: Date
    /// Meeting instant — dial updates this in real time while scrubbing.
    @Published var anchor: Date
    @Published var thresholds: ComfortThresholds {
        didSet { persistThresholds() }
    }
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: Keys.sound) }
    }
    /// When false, the Best times card is hidden (subtle animation in the UI).
    @Published var showBestTimes: Bool {
        didSet { UserDefaults.standard.set(showBestTimes, forKey: Keys.showBestTimes) }
    }
    /// When true, clocks use `HH:mm`; when false, `h:mm am/pm`. Defaults to the system locale.
    @Published var uses24HourClock: Bool {
        didSet { UserDefaults.standard.set(uses24HourClock, forKey: Keys.uses24HourClock) }
    }
    @Published var stepMinutes: Int = 15
    @Published var detentTick: Int = 0

    /// City rows shown in the list. Updated on a staggered schedule while the
    /// dial scrubs so the slider label stays buttery and rows catch up one-by-one.
    @Published private(set) var liveRows: [CityLocalTime] = []
    /// Best-hour suggestions; only depends on cities / day / thresholds.
    @Published private(set) var bestHours: [Int] = []

    private var cachedCities: [CityTimeZone] = []
    private var rowUpdateTask: Task<Void, Never>?
    /// Delay between successive row commits while scrubbing (~40ms).
    private let rowStaggerNanoseconds: UInt64 = 40_000_000

    private enum Keys {
        static let thresholds = "timetetris.thresholds"
        static let sound = "timetetris.soundEnabled"
        static let showBestTimes = "timetetris.showBestTimes"
        static let uses24HourClock = "timetetris.uses24HourClock"
        static let cities = "timetetris.cityIdentifiers"
    }

    var engine: MeetingTimeEngine {
        MeetingTimeEngine(thresholds: thresholds, stepMinutes: stepMinutes)
    }

    init() {
        let now = Date()
        self.selectedDate = now
        self.anchor = now
        if let data = UserDefaults.standard.data(forKey: Keys.thresholds),
           let decoded = try? JSONDecoder().decode(ComfortThresholds.self, from: data) {
            self.thresholds = decoded
        } else {
            self.thresholds = .default
        }
        self.soundEnabled = UserDefaults.standard.object(forKey: Keys.sound) as? Bool ?? true
        self.showBestTimes = UserDefaults.standard.object(forKey: Keys.showBestTimes) as? Bool ?? false
        if UserDefaults.standard.object(forKey: Keys.uses24HourClock) != nil {
            self.uses24HourClock = UserDefaults.standard.bool(forKey: Keys.uses24HourClock)
        } else {
            self.uses24HourClock = TimeHourStyle.systemDefault().uses24HourClock
        }
        self.anchor = MeetingTimeEngine(thresholds: thresholds, stepMinutes: 15).snap(now)
    }

    func persistThresholds() {
        if let data = try? JSONEncoder().encode(thresholds) {
            UserDefaults.standard.set(data, forKey: Keys.thresholds)
        }
    }

    /// Dial detent: update `anchor` immediately; city rows catch up staggered.
    func setAnchorStepped(from date: Date) {
        let snapped = engine.snap(date)
        if snapped != anchor {
            anchor = snapped
            detentTick &+= 1
            scheduleStaggeredRowRefresh()
        }
    }

    /// Set the meeting instant from the city time editor. Snaps to the dial step
    /// (the dial and crown are step-indexed), moves selectedDate if the day in the
    /// reference (device) zone changed, and fires the set haptic.
    func setAnchorFromEditor(_ date: Date) {
        let reference = TimeZone.current
        let snapped = MeetingTimeConversion.snap(date, stepMinutes: stepMinutes, referenceTimeZone: reference)
        guard snapped != anchor else { return }
        anchor = snapped
        detentTick &+= 1
        scheduleStaggeredRowRefresh()
        if MeetingTimeConversion.changesDay(selectedDay: selectedDate, instant: snapped, referenceTimeZone: reference) {
            selectedDate = snapped
        }
    }

    /// Immediate row refresh (city list / day / thresholds changes — not dial scrubbing).
    func refreshLiveRows(cities: [CityTimeZone]) {
        rowUpdateTask?.cancel()
        cachedCities = cities
        liveRows = engine.rows(cities: cities, anchor: anchor)
    }

    /// Best hours do not depend on the dial position; call when cities, day,
    /// or thresholds change — never on every slider detent.
    func refreshBestHours(cities: [CityTimeZone]) {
        cachedCities = cities
        bestHours = engine.bestHours(cities: cities, on: selectedDate)
    }

    func refreshAll(cities: [CityTimeZone]) {
        refreshLiveRows(cities: cities)
        refreshBestHours(cities: cities)
    }

    var hourStyle: TimeHourStyle { TimeHourStyle(uses24HourClock: uses24HourClock) }

    func shareText(cities: [CityTimeZone]) -> String {
        engine.shareText(cities: cities, anchor: anchor, hourStyle: hourStyle)
    }

    func applyHour(_ hour: Int) {
        var cal = Calendar.current
        let start = cal.startOfDay(for: selectedDate)
        if let date = cal.date(byAdding: .hour, value: hour, to: start) {
            let snapped = engine.snap(date)
            if snapped != anchor {
                anchor = snapped
                detentTick &+= 1
            }
            // Snap from a chip — apply rows immediately (no scrub in progress).
            refreshLiveRows(cities: cachedCities)
        }
    }

    /// After dial moves: compute all rows, then publish them one at a time so
    /// the main slider label isn’t blocked by a full list redraw.
    private func scheduleStaggeredRowRefresh() {
        rowUpdateTask?.cancel()
        let cities = cachedCities
        let target = anchor
        let engine = self.engine
        let delay = rowStaggerNanoseconds
        rowUpdateTask = Task { @MainActor in
            let computed = engine.rows(cities: cities, anchor: target)
            let sameStructure = liveRows.map(\.id) == computed.map(\.id)
            if !sameStructure {
                guard !Task.isCancelled else { return }
                liveRows = computed
                return
            }
            for (index, row) in computed.enumerated() {
                try? await Task.sleep(nanoseconds: delay)
                guard !Task.isCancelled else { return }
                guard index < liveRows.count else { return }
                // Publish a single-row change so numericText can animate without
                // rebuilding the whole dial subtree from a bulk assignment.
                var next = liveRows
                next[index] = row
                liveRows = next
            }
        }
    }
}
