import Testing
import Foundation
@testable import TimeTetrisCore

@Suite("MeetingTimeConversion")
struct MeetingTimeConversionTests {
    let london = TimeZone(identifier: "Europe/London")!
    let adelaide = TimeZone(identifier: "Australia/Adelaide")!
    typealias W = MeetingTimeConversion.WallClock

    @Test("20:00 London → Adelaide in Nov (GMT vs ACDT +10:30)")
    func november() {
        let out = MeetingTimeConversion.convert(W(year: 2026, month: 11, day: 5, hour: 20, minute: 0), from: london, to: adelaide)
        #expect(out == W(year: 2026, month: 11, day: 6, hour: 6, minute: 30))
    }

    @Test("20:00 London → Adelaide in Jul (BST vs ACST +9:30)")
    func july() {
        let out = MeetingTimeConversion.convert(W(year: 2026, month: 7, day: 1, hour: 20, minute: 0), from: london, to: adelaide)
        #expect(out == W(year: 2026, month: 7, day: 2, hour: 4, minute: 30))
    }

    @Test("20:00 London → Adelaide when both on DST (late Mar)")
    func bothDST() {
        let out = MeetingTimeConversion.convert(W(year: 2026, month: 3, day: 30, hour: 20, minute: 0), from: london, to: adelaide)
        #expect(out == W(year: 2026, month: 3, day: 31, hour: 5, minute: 30))
    }

    @Test("Round trip preserves wall clock")
    func roundTrip() throws {
        let wall = W(year: 2026, month: 11, day: 5, hour: 20, minute: 7)
        let instant = try #require(MeetingTimeConversion.instant(wall, in: london))
        #expect(MeetingTimeConversion.wallClock(of: instant, in: london) == wall)
    }

    @Test("Day change detected in reference zone")
    func dayChange() throws {
        let instant = try #require(MeetingTimeConversion.instant(W(year: 2026, month: 11, day: 5, hour: 20, minute: 0), in: london))
        let sameLondonDay = try #require(MeetingTimeConversion.instant(W(year: 2026, month: 11, day: 5, hour: 9, minute: 0), in: london))
        #expect(MeetingTimeConversion.changesDay(selectedDay: sameLondonDay, instant: instant, referenceTimeZone: london) == false)
        let adelaideDay = try #require(MeetingTimeConversion.instant(W(year: 2026, month: 11, day: 5, hour: 12, minute: 0), in: adelaide))
        #expect(MeetingTimeConversion.changesDay(selectedDay: adelaideDay, instant: instant, referenceTimeZone: adelaide) == true)
    }

    @Test("Snap to 15 minutes in a half-hour zone")
    func snapHalfHour() throws {
        let instant = try #require(MeetingTimeConversion.instant(W(year: 2026, month: 11, day: 6, hour: 6, minute: 44), in: adelaide))
        let snapped = MeetingTimeConversion.snap(instant, stepMinutes: 15, referenceTimeZone: adelaide)
        #expect(MeetingTimeConversion.wallClock(of: snapped, in: adelaide) == W(year: 2026, month: 11, day: 6, hour: 6, minute: 30))
    }
}
