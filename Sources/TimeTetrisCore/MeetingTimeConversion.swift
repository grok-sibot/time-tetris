import Foundation

/// Time-zone conversion helpers for “set the meeting to 8 pm in London”.
public enum MeetingTimeConversion {
    /// Wall-clock fields of `date` as seen in `timeZone`.
    public struct WallClock: Equatable, Sendable {
        public var year: Int, month: Int, day: Int, hour: Int, minute: Int
        public init(year: Int, month: Int, day: Int, hour: Int, minute: Int) {
            self.year = year; self.month = month; self.day = day
            self.hour = hour; self.minute = minute
        }
    }

    private static func calendar(_ tz: TimeZone) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        return cal
    }

    /// The absolute instant for a wall-clock time in `timeZone` (DST-aware).
    public static func instant(_ wall: WallClock, in timeZone: TimeZone) -> Date? {
        calendar(timeZone).date(from: DateComponents(
            year: wall.year, month: wall.month, day: wall.day,
            hour: wall.hour, minute: wall.minute
        ))
    }

    /// Wall-clock fields of an instant in `timeZone`.
    public static func wallClock(of date: Date, in timeZone: TimeZone) -> WallClock {
        let c = calendar(timeZone).dateComponents([.year, .month, .day, .hour, .minute], from: date)
        return WallClock(year: c.year ?? 0, month: c.month ?? 0, day: c.day ?? 0,
                         hour: c.hour ?? 0, minute: c.minute ?? 0)
    }

    /// Re-express a wall-clock time from one zone in another.
    public static func convert(_ wall: WallClock, from source: TimeZone, to target: TimeZone) -> WallClock? {
        instant(wall, in: source).map { wallClock(of: $0, in: target) }
    }

    /// Whether `instant` falls on a different calendar day than `selectedDay` in the reference zone.
    public static func changesDay(selectedDay: Date, instant: Date, referenceTimeZone: TimeZone) -> Bool {
        !calendar(referenceTimeZone).isDate(selectedDay, inSameDayAs: instant)
    }

    /// Snap an instant down to `stepMinutes` relative to midnight in the reference zone.
    public static func snap(_ instant: Date, stepMinutes: Int, referenceTimeZone: TimeZone) -> Date {
        let cal = calendar(referenceTimeZone)
        let start = cal.startOfDay(for: instant)
        let minutes = Int(instant.timeIntervalSince(start) / 60)
        let step = max(stepMinutes, 1)
        return cal.date(byAdding: .minute, value: (minutes / step) * step, to: start) ?? instant
    }
}
