import Foundation

/// Whether clock labels use a 24-hour cycle or a 12-hour cycle with am/pm.
public struct TimeHourStyle: Equatable, Sendable, Hashable {
    public var uses24HourClock: Bool

    public init(uses24HourClock: Bool) {
        self.uses24HourClock = uses24HourClock
    }

    /// 24-hour `HH:mm` style.
    public static let twentyFour = TimeHourStyle(uses24HourClock: true)

    /// 12-hour `h:mm am/pm` style.
    public static let twelve = TimeHourStyle(uses24HourClock: false)

    /// Match the locale’s preferred hour cycle (`j` template contains `a` → 12-hour).
    public static func systemDefault(locale: Locale = .current) -> TimeHourStyle {
        TimeHourStyle(uses24HourClock: TimeTextFormatting.localePrefers24HourClock(locale: locale))
    }
}

/// Digits plus an optional lowercase am/pm suffix so UI can size them separately.
public struct FormattedClockTime: Equatable, Sendable, Hashable {
    /// Hour:minute digits, e.g. `"13:30"` or `"1:30"`.
    public var digits: String
    /// Lowercase `"am"` / `"pm"` in 12-hour mode; `nil` in 24-hour mode.
    public var period: String?

    public init(digits: String, period: String? = nil) {
        self.digits = digits
        self.period = period
    }

    /// Single-line display, e.g. `"1:30 pm"` or `"13:30"`.
    public var display: String {
        if let period, !period.isEmpty {
            return "\(digits) \(period)"
        }
        return digits
    }
}

/// Pure clock-string helpers used by the app UI and share text.
public enum TimeTextFormatting {
    /// Locale prefers 24-hour when the `j` template has no am/pm designator.
    public static func localePrefers24HourClock(locale: Locale = .current) -> Bool {
        let format = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale) ?? "HH"
        return !format.contains("a")
    }

    /// Format a concrete instant in a time zone.
    public static func clockTime(
        date: Date,
        timeZone: TimeZone,
        style: TimeHourStyle,
        locale: Locale = Locale(identifier: "en_US_POSIX")
    ) -> FormattedClockTime {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        return clockComponents(hour: hour, minute: minute, style: style)
    }

    /// Format hour:minute components (hour in 0...23, or 24 for end-of-day dial label).
    public static func clockComponents(
        hour: Int,
        minute: Int = 0,
        style: TimeHourStyle
    ) -> FormattedClockTime {
        let clampedMinute = min(max(minute, 0), 59)
        if style.uses24HourClock {
            let h = hour == 24 ? 24 : ((hour % 24) + 24) % 24
            // Keep the historic dial end label as 24:00 rather than wrapping to 00:00.
            if hour == 24 {
                return FormattedClockTime(digits: String(format: "24:%02d", clampedMinute))
            }
            return FormattedClockTime(digits: String(format: "%02d:%02d", h, clampedMinute))
        }

        // 12-hour: 0 → 12 am, 12 → 12 pm, 24 → 12 am (end of dial).
        let normalized: Int
        if hour == 24 {
            normalized = 0
        } else {
            normalized = ((hour % 24) + 24) % 24
        }
        let period = normalized < 12 ? "am" : "pm"
        var hour12 = normalized % 12
        if hour12 == 0 { hour12 = 12 }
        return FormattedClockTime(
            digits: String(format: "%d:%02d", hour12, clampedMinute),
            period: period
        )
    }

    /// Whole-hour chip / settings label (minute 0).
    public static func hourLabel(hour: Int, style: TimeHourStyle) -> FormattedClockTime {
        clockComponents(hour: hour, minute: 0, style: style)
    }

    /// Dial endpoint captions for a 0…24 hour scrubber.
    public static func dialEndpointLabels(style: TimeHourStyle) -> (start: String, mid: String, end: String) {
        (
            clockComponents(hour: 0, minute: 0, style: style).display,
            clockComponents(hour: 12, minute: 0, style: style).display,
            clockComponents(hour: 24, minute: 0, style: style).display
        )
    }
}
