import Foundation

/// Configurable hour ranges that map local clock time to a comfort face.
/// Hours use a 24-hour clock; ranges are half-open `[start, end)` unless noted.
public struct ComfortThresholds: Codable, Equatable, Sendable, Hashable {
    /// Ideal / heart-eyes core hours (default 10:00–16:00).
    public var idealStartHour: Int
    public var idealEndHour: Int
    /// Good / smiling work hours (default 08:00–18:00); ideal is nested inside.
    public var goodStartHour: Int
    public var goodEndHour: Int
    /// Okay / neutral band (default 07:00–21:00).
    public var okayStartHour: Int
    public var okayEndHour: Int
    /// Really-bad / skull hours (default 01:00–05:00).
    public var skullStartHour: Int
    public var skullEndHour: Int
    /// Yawning early-morning band (default 05:00–07:00).
    public var yawnMorningStartHour: Int
    public var yawnMorningEndHour: Int
    /// Yawning late-evening band (default 21:00–23:00).
    public var yawnEveningStartHour: Int
    public var yawnEveningEndHour: Int

    public static let `default` = ComfortThresholds(
        idealStartHour: 10,
        idealEndHour: 16,
        goodStartHour: 8,
        goodEndHour: 18,
        okayStartHour: 7,
        okayEndHour: 21,
        skullStartHour: 1,
        skullEndHour: 5,
        yawnMorningStartHour: 5,
        yawnMorningEndHour: 7,
        yawnEveningStartHour: 21,
        yawnEveningEndHour: 23
    )

    public init(
        idealStartHour: Int = 10,
        idealEndHour: Int = 16,
        goodStartHour: Int = 8,
        goodEndHour: Int = 18,
        okayStartHour: Int = 7,
        okayEndHour: Int = 21,
        skullStartHour: Int = 1,
        skullEndHour: Int = 5,
        yawnMorningStartHour: Int = 5,
        yawnMorningEndHour: Int = 7,
        yawnEveningStartHour: Int = 21,
        yawnEveningEndHour: Int = 23
    ) {
        self.idealStartHour = idealStartHour
        self.idealEndHour = idealEndHour
        self.goodStartHour = goodStartHour
        self.goodEndHour = goodEndHour
        self.okayStartHour = okayStartHour
        self.okayEndHour = okayEndHour
        self.skullStartHour = skullStartHour
        self.skullEndHour = skullEndHour
        self.yawnMorningStartHour = yawnMorningStartHour
        self.yawnMorningEndHour = yawnMorningEndHour
        self.yawnEveningStartHour = yawnEveningStartHour
        self.yawnEveningEndHour = yawnEveningEndHour
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = ComfortThresholds.default
        idealStartHour = try c.decodeIfPresent(Int.self, forKey: .idealStartHour) ?? defaults.idealStartHour
        idealEndHour = try c.decodeIfPresent(Int.self, forKey: .idealEndHour) ?? defaults.idealEndHour
        goodStartHour = try c.decodeIfPresent(Int.self, forKey: .goodStartHour) ?? defaults.goodStartHour
        goodEndHour = try c.decodeIfPresent(Int.self, forKey: .goodEndHour) ?? defaults.goodEndHour
        okayStartHour = try c.decodeIfPresent(Int.self, forKey: .okayStartHour) ?? defaults.okayStartHour
        okayEndHour = try c.decodeIfPresent(Int.self, forKey: .okayEndHour) ?? defaults.okayEndHour
        skullStartHour = try c.decodeIfPresent(Int.self, forKey: .skullStartHour) ?? defaults.skullStartHour
        skullEndHour = try c.decodeIfPresent(Int.self, forKey: .skullEndHour) ?? defaults.skullEndHour
        yawnMorningStartHour = try c.decodeIfPresent(Int.self, forKey: .yawnMorningStartHour) ?? defaults.yawnMorningStartHour
        yawnMorningEndHour = try c.decodeIfPresent(Int.self, forKey: .yawnMorningEndHour) ?? defaults.yawnMorningEndHour
        yawnEveningStartHour = try c.decodeIfPresent(Int.self, forKey: .yawnEveningStartHour) ?? defaults.yawnEveningStartHour
        yawnEveningEndHour = try c.decodeIfPresent(Int.self, forKey: .yawnEveningEndHour) ?? defaults.yawnEveningEndHour
    }

    public func clamped() -> ComfortThresholds {
        ComfortThresholds(
            idealStartHour: idealStartHour.clamped(to: 0...23),
            idealEndHour: idealEndHour.clamped(to: 1...24),
            goodStartHour: goodStartHour.clamped(to: 0...23),
            goodEndHour: goodEndHour.clamped(to: 1...24),
            okayStartHour: okayStartHour.clamped(to: 0...23),
            okayEndHour: okayEndHour.clamped(to: 1...24),
            skullStartHour: skullStartHour.clamped(to: 0...23),
            skullEndHour: skullEndHour.clamped(to: 1...24),
            yawnMorningStartHour: yawnMorningStartHour.clamped(to: 0...23),
            yawnMorningEndHour: yawnMorningEndHour.clamped(to: 1...24),
            yawnEveningStartHour: yawnEveningStartHour.clamped(to: 0...23),
            yawnEveningEndHour: yawnEveningEndHour.clamped(to: 1...24)
        )
    }

    public func contains(_ hour: Int, start: Int, end: Int) -> Bool {
        let h = ((hour % 24) + 24) % 24
        if start == end { return false }
        if start < end {
            return h >= start && h < end
        }
        // Wrap across midnight, e.g. 23…2
        return h >= start || h < end
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
