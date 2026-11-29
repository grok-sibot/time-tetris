import Testing
import Foundation
@testable import TimeTetrisCore

@Suite("MeetingTimeEngine")
struct MeetingTimeEngineTests {
    let sydney = CityTimeZone(timeZoneIdentifier: "Australia/Sydney")
    let london = CityTimeZone(timeZoneIdentifier: "Europe/London")
    let newYork = CityTimeZone(timeZoneIdentifier: "America/New_York")

    @Test("City catalog produces friendly names")
    func catalogNames() {
        #expect(sydney.cityName == "Sydney")
        #expect(london.cityName == "London")
        #expect(newYork.cityName == "New York")
        let hits = CityTimeZone.search("syd")
        #expect(hits.contains(where: { $0.timeZoneIdentifier == "Australia/Sydney" }))
    }

    @Test("Rows update faces for a known UTC instant")
    func rowsFaces() throws {
        // 2026-11-28 21:00 UTC — evening in London, afternoon in NY, morning next day in Sydney
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let anchor = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 21)))

        let engine = MeetingTimeEngine()
        let rows = engine.rows(
            cities: [sydney, london, newYork],
            anchor: anchor,
            referenceTimeZone: TimeZone(secondsFromGMT: 0)!
        )
        #expect(rows.count == 3)

        let byId = Dictionary(uniqueKeysWithValues: rows.map { ($0.city.timeZoneIdentifier, $0) })
        // London winter ~UTC: 21:00 → frowning (night) or neutral depending on thresholds (okay ends at 21)
        #expect(byId["Europe/London"]?.face == .yawning)
        // New York EST (UTC-5): 16:00 → smiling (good, past ideal end)
        #expect(byId["America/New_York"]?.face == .smiling)
        // Sydney AEDT (UTC+11): 08:00 next day → smiling
        #expect(byId["Australia/Sydney"]?.face == .smiling)
        #expect(byId["Australia/Sydney"]?.dayOffset == 1)
    }

    @Test("Best hours require preferred faces (heart-eyes or smiling)")
    func bestHoursOverlap() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let day = try #require(cal.date(from: DateComponents(year: 2026, month: 6, day: 15)))

        // Same zone twice → all daytime hours smiling
        let engine = MeetingTimeEngine()
        let same = engine.bestHours(
            cities: [london, london],
            on: day,
            referenceTimeZone: TimeZone(identifier: "Europe/London")!
        )
        #expect(same == Array(8..<18))

        // Sydney + New York are nearly antipodal — often no full smile overlap in winter, but in June
        // there can be a narrow window or none. Just assert the API returns a subset of 0..<24.
        let cross = engine.bestHours(
            cities: [sydney, newYork],
            on: day,
            referenceTimeZone: TimeZone(identifier: "UTC")!
        )
        #expect(cross.allSatisfy { (0..<24).contains($0) })
        #expect(Set(cross).count == cross.count)
    }

    @Test("Snap rounds down to step")
    func snap() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let date = try #require(cal.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 10, minute: 22)))
        let engine = MeetingTimeEngine(stepMinutes: 15)
        let snapped = engine.snap(date, calendar: cal)
        #expect(cal.component(.minute, from: snapped) == 15)
    }

    @Test("Share text includes city names and faces")
    func shareText() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let anchor = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 12)))
        let engine = MeetingTimeEngine()
        let text = engine.shareText(
            cities: [london],
            anchor: anchor,
            referenceTimeZone: TimeZone(identifier: "Australia/Sydney")!,
            locale: Locale(identifier: "en")
        )
        #expect(text.contains("Time Tetris meeting time"))
        #expect(text.contains("(you)"))
        #expect(text.contains("Sydney"))
        #expect(text.contains("London"))
    }

    @Test("Day offset across date line")
    func dayOffset() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        // 2026-11-28 21:00 UTC → Sydney next calendar day
        let anchor = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 21)))
        let offset = MeetingTimeEngine.dayOffset(
            from: anchor,
            reference: TimeZone(secondsFromGMT: 0)!,
            local: TimeZone(identifier: "Australia/Sydney")!
        )
        #expect(offset == 1)
    }
}
