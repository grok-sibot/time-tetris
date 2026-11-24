import Foundation

/// Caption helpers for the dial header: "ACDT (UTC+10:30) · Tue 17 Nov".
public enum MeetingTimeCaption {
    /// Time-zone abbreviation at `date` (e.g. `"ACDT"`).
    ///
    /// Prefers the system name when it is a real abbreviation (not `GMT+10:30`).
    /// Falls back to a small curated table so Linux/tzdata builds still produce
    /// "ACDT" / "AEDT" / "GMT" rather than a redundant offset.
    public static func abbreviation(at date: Date, timeZone: TimeZone) -> String {
        if let raw = timeZone.abbreviation(for: date), isNamedAbbreviation(raw) {
            return raw
        }
        if let named = curatedAbbreviation(at: date, timeZone: timeZone) {
            return named
        }
        return ""
    }

    /// UTC offset at `date`, e.g. `"UTC+10:30"` or `"UTC+9"`.
    public static func utcOffset(at date: Date, timeZone: TimeZone) -> String {
        let seconds = timeZone.secondsFromGMT(for: date)
        let sign = seconds >= 0 ? "+" : "-"
        let absolute = abs(seconds)
        let hours = absolute / 3600
        let minutes = (absolute % 3600) / 60
        if minutes == 0 {
            return "UTC\(sign)\(hours)"
        }
        return String(format: "UTC%@%d:%02d", sign, hours, minutes)
    }

    /// Short weekday + date, e.g. `"Tue 17 Nov"`.
    public static func shortWeekdayDate(
        _ date: Date,
        timeZone: TimeZone,
        locale: Locale = Locale(identifier: "en_AU")
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = "E d MMM"
        return formatter.string(from: date)
    }

    /// Secondary line under the local city name.
    public static func detailLine(
        at date: Date,
        timeZone: TimeZone,
        locale: Locale = Locale(identifier: "en_AU")
    ) -> String {
        let abbr = abbreviation(at: date, timeZone: timeZone)
        let offset = utcOffset(at: date, timeZone: timeZone)
        let day = shortWeekdayDate(date, timeZone: timeZone, locale: locale)
        if abbr.isEmpty {
            return "\(offset) · \(day)"
        }
        return "\(abbr) (\(offset)) · \(day)"
    }

    private static func isNamedAbbreviation(_ value: String) -> Bool {
        let upper = value.uppercased()
        return !upper.hasPrefix("GMT") && !upper.hasPrefix("UTC") && !upper.contains("+") && !upper.contains("-")
    }

    private static func curatedAbbreviation(at date: Date, timeZone: TimeZone) -> String? {
        guard let pair = Self.namedAbbreviations[timeZone.identifier] else { return nil }
        return timeZone.isDaylightSavingTime(for: date) ? pair.daylight : pair.standard
    }

    /// Standard / daylight short names for common IANA zones.
    static let namedAbbreviations: [String: (standard: String, daylight: String)] = [
        "Australia/Adelaide": ("ACST", "ACDT"),
        "Australia/Sydney": ("AEST", "AEDT"),
        "Australia/Melbourne": ("AEST", "AEDT"),
        "Australia/Brisbane": ("AEST", "AEST"),
        "Australia/Perth": ("AWST", "AWST"),
        "Australia/Hobart": ("AEST", "AEDT"),
        "Australia/Darwin": ("ACST", "ACST"),
        "Pacific/Auckland": ("NZST", "NZDT"),
        "Europe/London": ("GMT", "BST"),
        "Europe/Paris": ("CET", "CEST"),
        "Europe/Berlin": ("CET", "CEST"),
        "Europe/Copenhagen": ("CET", "CEST"),
        "Europe/Amsterdam": ("CET", "CEST"),
        "America/New_York": ("EST", "EDT"),
        "America/Los_Angeles": ("PST", "PDT"),
        "America/Chicago": ("CST", "CDT"),
        "America/Denver": ("MST", "MDT"),
        "Asia/Singapore": ("SGT", "SGT"),
        "Asia/Tokyo": ("JST", "JST"),
        "Asia/Hong_Kong": ("HKT", "HKT"),
    ]
}
