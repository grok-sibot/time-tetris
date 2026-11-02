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
    @Published var anchor: Date
    @Published var thresholds: ComfortThresholds {
        didSet { persistThresholds() }
    }
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: Keys.sound) }
    }
    @Published var stepMinutes: Int = 15
    @Published var detentTick: Int = 0

    private enum Keys {
        static let thresholds = "timetetris.thresholds"
        static let sound = "timetetris.soundEnabled"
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
        self.anchor = MeetingTimeEngine(thresholds: thresholds, stepMinutes: 15).snap(now)
    }

    func persistThresholds() {
        if let data = try? JSONEncoder().encode(thresholds) {
            UserDefaults.standard.set(data, forKey: Keys.thresholds)
        }
    }

    func setAnchorStepped(from date: Date) {
        let snapped = engine.snap(date)
        if snapped != anchor {
            anchor = snapped
            detentTick &+= 1
        }
    }

    func rows(cities: [CityTimeZone]) -> [CityLocalTime] {
        engine.rows(cities: cities, anchor: anchor)
    }

    func bestHours(cities: [CityTimeZone]) -> [Int] {
        engine.bestHours(cities: cities, on: selectedDate)
    }

    func shareText(cities: [CityTimeZone]) -> String {
        engine.shareText(cities: cities, anchor: anchor)
    }

    func applyHour(_ hour: Int) {
        var cal = Calendar.current
        let start = cal.startOfDay(for: selectedDate)
        if let date = cal.date(byAdding: .hour, value: hour, to: start) {
            setAnchorStepped(from: date)
        }
    }
}
