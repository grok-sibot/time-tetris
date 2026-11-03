import Foundation
import SwiftUI
import TimeTetrisCore

private struct HourStyleKey: EnvironmentKey {
    static let defaultValue = TimeHourStyle.systemDefault()
}

extension EnvironmentValues {
    /// App-wide 12/24-hour preference (Settings → dial, rows, chips, share).
    var timeHourStyle: TimeHourStyle {
        get { self[HourStyleKey.self] }
        set { self[HourStyleKey.self] = newValue }
    }
}

/// Thin UI helpers around `TimeTextFormatting` (kept `@MainActor` for view call sites).
@MainActor
enum TimeDisplayFormatters {
    static func clock(
        date: Date,
        timeZone: TimeZone?,
        style: TimeHourStyle
    ) -> FormattedClockTime {
        TimeTextFormatting.clockTime(
            date: date,
            timeZone: timeZone ?? .current,
            style: style
        )
    }

    static func weekday(timeZone: TimeZone?) -> DateFormatter {
        // Weekday formatters are still cached — they don’t depend on hour style.
        WeekdayCache.formatter(timeZone: timeZone)
    }
}

@MainActor
private enum WeekdayCache {
    private static var weekdayByZone: [String: DateFormatter] = [:]

    static func formatter(timeZone: TimeZone?) -> DateFormatter {
        let key = timeZone?.identifier ?? Calendar.current.timeZone.identifier
        if let cached = weekdayByZone[key] { return cached }
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.calendar = Calendar.current
        formatter.timeZone = timeZone ?? Calendar.current.timeZone
        formatter.dateFormat = "EEEE"
        weekdayByZone[key] = formatter
        return formatter
    }
}
