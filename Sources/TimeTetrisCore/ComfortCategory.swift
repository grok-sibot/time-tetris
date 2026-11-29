import Foundation

/// Three-band comfort used by the meeting-time heatmap.
/// Good is Ideal and Good, Meh is Okay and Tired, Asleep is Sleeping and Really bad.
public enum ComfortCategory: String, Sendable, Equatable, Hashable, CaseIterable {
    case good
    case meh
    case asleep
}

/// A single heatmap row: a 3-letter city code and 24 hourly categories,
/// aligned to midnight…23:00 in the reference time zone.
public struct ComfortHeatmapRow: Equatable, Sendable, Identifiable, Hashable {
    public var id: String
    public var code: String
    public var isLocal: Bool
    public var categories: [ComfortCategory]

    public init(id: String, code: String, isLocal: Bool, categories: [ComfortCategory]) {
        self.id = id
        self.code = code
        self.isLocal = isLocal
        self.categories = categories
    }
}

public enum ComfortCategoryMapping {
    /// Ideal and Good → `.good`. Okay and Tired → `.meh`. Sleeping and Really bad → `.asleep`.
    public static func category(for face: TimeFace) -> ComfortCategory {
        switch face {
        case .heartEyes, .smiling:
            return .good
        case .neutral, .yawning:
            return .meh
        case .sleeping, .skull:
            return .asleep
        }
    }

    public static func category(
        forHour hour: Int,
        thresholds: ComfortThresholds = .default
    ) -> ComfortCategory {
        category(for: TimeFaceEvaluator.face(forHour: hour, thresholds: thresholds))
    }

    /// 24 categories for `cityTimeZone`, one per hour of `referenceDay` in `referenceTimeZone`.
    public static func dayHours(
        cityTimeZone: TimeZone,
        referenceDay: Date,
        referenceTimeZone: TimeZone,
        thresholds: ComfortThresholds = .default
    ) -> [ComfortCategory] {
        var referenceCalendar = Calendar(identifier: .gregorian)
        referenceCalendar.timeZone = referenceTimeZone
        var cityCalendar = Calendar(identifier: .gregorian)
        cityCalendar.timeZone = cityTimeZone
        let start = referenceCalendar.startOfDay(for: referenceDay)
        return (0..<24).map { hour in
            let instant = referenceCalendar.date(byAdding: .hour, value: hour, to: start) ?? start
            let localHour = cityCalendar.component(.hour, from: instant)
            return category(forHour: localHour, thresholds: thresholds)
        }
    }

    /// Local (reference) city first, then each saved city, skipping a duplicate of the local zone.
    public static func rows(
        savedCities: [CityTimeZone],
        referenceDay: Date,
        referenceTimeZone: TimeZone,
        thresholds: ComfortThresholds = .default
    ) -> [ComfortHeatmapRow] {
        let localCity = CityTimeZone(timeZoneIdentifier: referenceTimeZone.identifier)
        var result: [ComfortHeatmapRow] = [
            row(for: localCity, isLocal: true, day: referenceDay, reference: referenceTimeZone, thresholds: thresholds)
        ]
        for city in savedCities where city.timeZoneIdentifier != localCity.timeZoneIdentifier {
            result.append(
                row(for: city, isLocal: false, day: referenceDay, reference: referenceTimeZone, thresholds: thresholds)
            )
        }
        return result
    }

    private static func row(
        for city: CityTimeZone,
        isLocal: Bool,
        day: Date,
        reference: TimeZone,
        thresholds: ComfortThresholds
    ) -> ComfortHeatmapRow {
        let zone = city.timeZone ?? reference
        return ComfortHeatmapRow(
            id: isLocal ? "local:\(city.timeZoneIdentifier)" : city.timeZoneIdentifier,
            code: city.shortCode,
            isLocal: isLocal,
            categories: dayHours(
                cityTimeZone: zone,
                referenceDay: day,
                referenceTimeZone: reference,
                thresholds: thresholds
            )
        )
    }
}
