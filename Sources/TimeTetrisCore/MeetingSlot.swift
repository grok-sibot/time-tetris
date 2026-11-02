import Foundation

/// A candidate meeting instant expressed as a UTC/`Date` anchor plus derived local rows.
public struct MeetingSlot: Equatable, Sendable, Hashable {
    public let date: Date
    public let faces: [String: TimeFace] // timeZoneIdentifier → face

    public init(date: Date, faces: [String: TimeFace]) {
        self.date = date
        self.faces = faces
    }

    public var allSmiling: Bool {
        !faces.isEmpty && faces.values.allSatisfy { $0 == .smiling }
    }

    public var totalScore: Int {
        faces.values.reduce(0) { $0 + $1.score }
    }
}

/// Live row shown in the converter UI.
public struct CityLocalTime: Equatable, Sendable, Identifiable {
    public var id: String { city.timeZoneIdentifier }
    public let city: CityTimeZone
    public let localDate: Date
    public let face: TimeFace
    /// Calendar day difference vs the reference (anchor) calendar day in the user's zone.
    public let dayOffset: Int

    public init(city: CityTimeZone, localDate: Date, face: TimeFace, dayOffset: Int) {
        self.city = city
        self.localDate = localDate
        self.face = face
        self.dayOffset = dayOffset
    }

    public var dayOffsetLabel: String {
        switch dayOffset {
        case 0: return ""
        case 1: return "+1 day"
        case -1: return "−1 day"
        case let n where n > 0: return "+\(n) days"
        case let n: return "\(n) days"
        }
    }
}
