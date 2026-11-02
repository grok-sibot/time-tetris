import Foundation

/// Pure time-zone math for the Overlap converter.
public struct MeetingTimeEngine: Sendable {
    public var thresholds: ComfortThresholds
    public var stepMinutes: Int

    public init(thresholds: ComfortThresholds = .default, stepMinutes: Int = 15) {
        self.thresholds = thresholds
        self.stepMinutes = max(1, stepMinutes)
    }

    /// Snap an arbitrary date down to the configured minute step.
    public func snap(_ date: Date, calendar: Calendar = .current) -> Date {
        let minute = calendar.component(.minute, from: date)
        let snapped = (minute / stepMinutes) * stepMinutes
        var comps = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        comps.minute = snapped
        comps.second = 0
        comps.nanosecond = 0
        return calendar.date(from: comps) ?? date
    }

    /// Build live rows for the selected cities at `anchor` (the shared meeting instant).
    public func rows(
        cities: [CityTimeZone],
        anchor: Date,
        referenceTimeZone: TimeZone = .current,
        calendar: Calendar = .current
    ) -> [CityLocalTime] {
        cities.compactMap { city in
            guard let tz = city.timeZone else { return nil }
            let dayOffset = Self.dayOffset(
                from: anchor,
                reference: referenceTimeZone,
                local: tz,
                calendar: calendar
            )
            let face = TimeFaceEvaluator.face(
                for: anchor,
                in: tz,
                thresholds: thresholds,
                calendar: calendar
            )
            return CityLocalTime(city: city, localDate: anchor, face: face, dayOffset: dayOffset)
        }
    }

    /// Civil-day difference of `date` in `local` relative to `reference` (local − reference).
    public static func dayOffset(
        from date: Date,
        reference: TimeZone,
        local: TimeZone,
        calendar: Calendar = .current
    ) -> Int {
        var refCal = calendar
        refCal.timeZone = reference
        var localCal = calendar
        localCal.timeZone = local

        let refParts = refCal.dateComponents([.year, .month, .day], from: date)
        let localParts = localCal.dateComponents([.year, .month, .day], from: date)

        guard
            let refDay = refCal.date(from: DateComponents(
                timeZone: TimeZone(secondsFromGMT: 0),
                year: refParts.year,
                month: refParts.month,
                day: refParts.day
            )),
            let localDay = refCal.date(from: DateComponents(
                timeZone: TimeZone(secondsFromGMT: 0),
                year: localParts.year,
                month: localParts.month,
                day: localParts.day
            ))
        else {
            return 0
        }

        return refCal.dateComponents([.day], from: refDay, to: localDay).day ?? 0
    }

    /// Whole hours (0…23 on the reference calendar day of `day`) where every city is smiling.
    public func bestHours(
        cities: [CityTimeZone],
        on day: Date,
        referenceTimeZone: TimeZone = .current,
        calendar: Calendar = .current
    ) -> [Int] {
        guard !cities.isEmpty else { return [] }
        var refCal = calendar
        refCal.timeZone = referenceTimeZone
        let start = refCal.startOfDay(for: day)

        var result: [Int] = []
        for hour in 0..<24 {
            guard let date = refCal.date(byAdding: .hour, value: hour, to: start) else { continue }
            let ok = cities.allSatisfy { city in
                guard let tz = city.timeZone else { return false }
                return TimeFaceEvaluator.face(
                    for: date,
                    in: tz,
                    thresholds: thresholds,
                    calendar: calendar
                ) == .smiling
            }
            if ok { result.append(hour) }
        }
        return result
    }

    /// Stepped slots across a day that are fully smiling.
    public func bestSlots(
        cities: [CityTimeZone],
        on day: Date,
        referenceTimeZone: TimeZone = .current,
        calendar: Calendar = .current
    ) -> [Date] {
        guard !cities.isEmpty else { return [] }
        var refCal = calendar
        refCal.timeZone = referenceTimeZone
        let start = refCal.startOfDay(for: day)
        var slots: [Date] = []
        var minutes = 0
        while minutes < 24 * 60 {
            guard let date = refCal.date(byAdding: .minute, value: minutes, to: start) else { break }
            let allGood = cities.allSatisfy { city in
                guard let tz = city.timeZone else { return false }
                return TimeFaceEvaluator.face(
                    for: date,
                    in: tz,
                    thresholds: thresholds,
                    calendar: calendar
                ) == .smiling
            }
            if allGood { slots.append(date) }
            minutes += stepMinutes
        }
        return slots
    }

    /// Format a shareable plain-text summary.
    public func shareText(
        cities: [CityTimeZone],
        anchor: Date,
        referenceTimeZone: TimeZone = .current,
        calendar: Calendar = .current
    ) -> String {
        let liveRows = rows(
            cities: cities,
            anchor: anchor,
            referenceTimeZone: referenceTimeZone,
            calendar: calendar
        )
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        var lines: [String] = ["Overlap meeting time"]
        for row in liveRows {
            formatter.timeZone = row.city.timeZone
            let face: String
            switch row.face {
            case .smiling: face = "😊"
            case .neutral: face = "😐"
            case .frowning: face = "😞"
            }
            let offset = row.dayOffsetLabel.isEmpty ? "" : " (\(row.dayOffsetLabel))"
            lines.append("\(face) \(row.city.cityName): \(formatter.string(from: row.localDate))\(offset)")
        }
        return lines.joined(separator: "\n")
    }
}
