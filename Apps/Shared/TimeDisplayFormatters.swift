import Foundation

/// Cached `DateFormatter`s for dial and city rows.
///
/// Creating a `DateFormatter` on every SwiftUI `body` call is expensive and
/// stalls the main thread while the dial is scrubbed. Formatters are not
/// thread-safe, so this cache is `@MainActor` and only used from views.
@MainActor
enum TimeDisplayFormatters {
    private static var timeByZone: [String: DateFormatter] = [:]
    private static var weekdayByZone: [String: DateFormatter] = [:]

    /// Local clock time as `HH:mm`.
    static func time(timeZone: TimeZone?) -> DateFormatter {
        let key = timeZone?.identifier ?? Calendar.current.timeZone.identifier
        if let cached = timeByZone[key] { return cached }
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.calendar = Calendar.current
        formatter.timeZone = timeZone ?? Calendar.current.timeZone
        formatter.dateFormat = "HH:mm"
        timeByZone[key] = formatter
        return formatter
    }

    /// Full localized weekday name (`EEEE`), e.g. "Monday".
    static func weekday(timeZone: TimeZone?) -> DateFormatter {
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
