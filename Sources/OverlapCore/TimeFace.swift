import Foundation

/// How comfortable a local hour is for meeting participants (best → worst).
public enum TimeFace: String, Codable, Sendable, CaseIterable, Hashable {
    case heartEyes
    case smiling
    case neutral
    case yawning
    case sleeping
    case skull

    /// Color emoji glyph for UI and share text (UTF-8; not SF Symbols).
    public var emoji: String {
        switch self {
        case .heartEyes: return "\u{1F60D}" // 😍
        case .smiling: return "\u{1F60A}"   // 😊
        case .neutral: return "\u{1F610}"   // 😐
        case .yawning: return "\u{1F971}"   // 🥱
        case .sleeping: return "\u{1F634}"  // 😴
        case .skull: return "\u{1F480}"     // 💀
        }
    }

    /// Accessibility description.
    public var accessibilityLabel: String {
        switch self {
        case .heartEyes: return "Ideal time"
        case .smiling: return "Good time"
        case .neutral: return "Okay time"
        case .yawning: return "Tired time"
        case .sleeping: return "Sleeping time"
        case .skull: return "Really bad time"
        }
    }

    /// Relative rank used when scoring overlapping windows (higher is better).
    public var score: Int {
        switch self {
        case .heartEyes: return 5
        case .smiling: return 4
        case .neutral: return 3
        case .yawning: return 2
        case .sleeping: return 1
        case .skull: return 0
        }
    }

    /// Faces preferred for “best times” suggestions (😍 and 😊).
    public var isPreferredMeetingFace: Bool {
        self == .heartEyes || self == .smiling
    }
}

public enum TimeFaceEvaluator {
    /// Classify a local hour-of-day (0…23) using the given thresholds.
    ///
    /// Evaluation order (best first): ideal → good → okay → skull → yawn → sleeping.
    public static func face(forHour hour: Int, thresholds: ComfortThresholds = .default) -> TimeFace {
        let h = ((hour % 24) + 24) % 24
        let t = thresholds.clamped()

        if t.contains(h, start: t.idealStartHour, end: t.idealEndHour) {
            return .heartEyes
        }
        if t.contains(h, start: t.goodStartHour, end: t.goodEndHour) {
            return .smiling
        }
        if t.contains(h, start: t.okayStartHour, end: t.okayEndHour) {
            return .neutral
        }
        if t.contains(h, start: t.skullStartHour, end: t.skullEndHour) {
            return .skull
        }
        if t.contains(h, start: t.yawnMorningStartHour, end: t.yawnMorningEndHour)
            || t.contains(h, start: t.yawnEveningStartHour, end: t.yawnEveningEndHour) {
            return .yawning
        }
        return .sleeping
    }

    /// Classify from a concrete local `Date` in a time zone.
    public static func face(
        for date: Date,
        in timeZone: TimeZone,
        thresholds: ComfortThresholds = .default,
        calendar: Calendar = .current
    ) -> TimeFace {
        var cal = calendar
        cal.timeZone = timeZone
        let hour = cal.component(.hour, from: date)
        return face(forHour: hour, thresholds: thresholds)
    }
}
