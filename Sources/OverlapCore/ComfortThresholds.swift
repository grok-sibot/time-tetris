import Foundation

/// Configurable hour ranges that map local clock time to a comfort face.
/// Hours use a 24-hour clock; ranges are half-open `[start, end)`.
public struct ComfortThresholds: Codable, Equatable, Sendable, Hashable {
    /// Local hours considered smiling / good (default 08:00–18:00).
    public var goodStartHour: Int
    public var goodEndHour: Int
    /// Local hours considered okay / neutral outside the good band (default 07:00–08:00 and 18:00–21:00).
    public var okayStartHour: Int
    public var okayEndHour: Int

    public static let `default` = ComfortThresholds(
        goodStartHour: 8,
        goodEndHour: 18,
        okayStartHour: 7,
        okayEndHour: 21
    )

    public init(
        goodStartHour: Int = 8,
        goodEndHour: Int = 18,
        okayStartHour: Int = 7,
        okayEndHour: Int = 21
    ) {
        self.goodStartHour = goodStartHour
        self.goodEndHour = goodEndHour
        self.okayStartHour = okayStartHour
        self.okayEndHour = okayEndHour
    }

    public func clamped() -> ComfortThresholds {
        ComfortThresholds(
            goodStartHour: goodStartHour.clamped(to: 0...23),
            goodEndHour: goodEndHour.clamped(to: 1...24),
            okayStartHour: okayStartHour.clamped(to: 0...23),
            okayEndHour: okayEndHour.clamped(to: 1...24)
        )
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
