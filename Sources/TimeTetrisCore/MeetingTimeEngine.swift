import Foundation

/// Pure time-zone math for the Time Tetris converter.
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

    /// Whole hours (0…23 on the reference calendar day of `day`) where every city is 😍 or 😊.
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
                ).isPreferredMeetingFace
            }
            if ok { result.append(hour) }
        }
        return result
    }

    /// Stepped slots across a day where every city is 😍 or 😊.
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
                ).isPreferredMeetingFace
            }
            if allGood { slots.append(date) }
            minutes += stepMinutes
        }
        return slots
    }

    /// Format a shareable plain-text summary.
    ///
    /// Always leads with the user’s current (reference) time zone and its
    /// comfort face, then the other selected cities (skipping a duplicate of
    /// the reference zone if it was also added to the list).
    public func shareText(
        cities: [CityTimeZone],
        anchor: Date,
        referenceTimeZone: TimeZone = .current,
        calendar: Calendar = .current,
        hourStyle: TimeHourStyle = .systemDefault(),
        locale: Locale = .current
    ) -> String {
        let here = CityTimeZone(timeZoneIdentifier: referenceTimeZone.identifier)
        let others = cities.filter { $0.timeZoneIdentifier != here.timeZoneIdentifier }
        let ordered = [here] + others
        let liveRows = rows(
            cities: ordered,
            anchor: anchor,
            referenceTimeZone: referenceTimeZone,
            calendar: calendar
        )
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none

        var lines: [String] = ["Time Tetris meeting time"]
        for (index, row) in liveRows.enumerated() {
            let zone = row.city.timeZone ?? referenceTimeZone
            dateFormatter.timeZone = zone
            let face = row.face.emoji
            let offset = row.dayOffsetLabel.isEmpty ? "" : " (\(row.dayOffsetLabel))"
            let name = row.city.localizedCityName(locale: locale)
            let label = index == 0 ? "\(name) (you)" : name
            let clock = TimeTextFormatting.clockTime(
                date: row.localDate,
                timeZone: zone,
                style: hourStyle
            ).display
            let day = dateFormatter.string(from: row.localDate)
            lines.append("\(face) \(label): \(day), \(clock)\(offset)")
        }
        return lines.joined(separator: "\n")
    }
}
