import Foundation

/// How comfortable a local hour is for meeting participants.
public enum TimeFace: String, Codable, Sendable, CaseIterable, Hashable {
    case smiling
    case neutral
    case frowning

    /// SF Symbol name for the face.
    public var systemImageName: String {
        switch self {
        case .smiling: return "face.smiling"
        case .neutral: return "face.dashed"
        case .frowning: return "face.smiling.inverse"
        }
    }

    /// Accessibility description.
    public var accessibilityLabel: String {
        switch self {
        case .smiling: return "Good time"
        case .neutral: return "Okay time"
        case .frowning: return "Poor time"
        }
    }

    /// Relative rank used when scoring overlapping windows (higher is better).
    public var score: Int {
        switch self {
        case .smiling: return 2
        case .neutral: return 1
        case .frowning: return 0
        }
    }
}

public enum TimeFaceEvaluator {
    /// Classify a local hour-of-day (0…23) using the given thresholds.
    ///
    /// - Smiling when `goodStart ≤ hour < goodEnd`
    /// - Neutral when outside good but `okayStart ≤ hour < okayEnd`
    /// - Frowning otherwise (typically night)
    public static func face(forHour hour: Int, thresholds: ComfortThresholds = .default) -> TimeFace {
        let h = ((hour % 24) + 24) % 24
        let t = thresholds.clamped()
        if h >= t.goodStartHour && h < t.goodEndHour {
            return .smiling
        }
        if h >= t.okayStartHour && h < t.okayEndHour {
            return .neutral
        }
        return .frowning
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
