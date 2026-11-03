import Testing
import Foundation
@testable import TimeTetrisCore

@Suite("TimeTextFormatting")
struct TimeTextFormattingTests {
    @Test("24-hour digits have no period")
    func twentyFourHour() {
        let noon = TimeTextFormatting.clockComponents(hour: 12, minute: 0, style: .twentyFour)
        #expect(noon.digits == "12:00")
        #expect(noon.period == nil)
        #expect(noon.display == "12:00")

        let evening = TimeTextFormatting.clockComponents(hour: 13, minute: 30, style: .twentyFour)
        #expect(evening.display == "13:30")

        let midnight = TimeTextFormatting.clockComponents(hour: 0, minute: 0, style: .twentyFour)
        #expect(midnight.display == "00:00")

        let end = TimeTextFormatting.clockComponents(hour: 24, minute: 0, style: .twentyFour)
        #expect(end.display == "24:00")
    }

    @Test("12-hour labels include lowercase am/pm")
    func twelveHour() {
        let midnight = TimeTextFormatting.clockComponents(hour: 0, minute: 0, style: .twelve)
        #expect(midnight.digits == "12:00")
        #expect(midnight.period == "am")
        #expect(midnight.display == "12:00 am")

        let morning = TimeTextFormatting.clockComponents(hour: 1, minute: 30, style: .twelve)
        #expect(morning.display == "1:30 am")

        let noon = TimeTextFormatting.clockComponents(hour: 12, minute: 0, style: .twelve)
        #expect(noon.digits == "12:00")
        #expect(noon.period == "pm")

        let afternoon = TimeTextFormatting.clockComponents(hour: 13, minute: 30, style: .twelve)
        #expect(afternoon.display == "1:30 pm")

        let end = TimeTextFormatting.clockComponents(hour: 24, minute: 0, style: .twelve)
        #expect(end.display == "12:00 am")
    }

    @Test("Hour chips and dial endpoints respect style")
    func chipsAndDial() {
        #expect(TimeTextFormatting.hourLabel(hour: 9, style: .twentyFour).display == "09:00")
        #expect(TimeTextFormatting.hourLabel(hour: 9, style: .twelve).display == "9:00 am")
        #expect(TimeTextFormatting.hourLabel(hour: 21, style: .twelve).display == "9:00 pm")

        let d24 = TimeTextFormatting.dialEndpointLabels(style: .twentyFour)
        #expect(d24.start == "00:00")
        #expect(d24.mid == "12:00")
        #expect(d24.end == "24:00")

        let d12 = TimeTextFormatting.dialEndpointLabels(style: .twelve)
        #expect(d12.start == "12:00 am")
        #expect(d12.mid == "12:00 pm")
        #expect(d12.end == "12:00 am")
    }

    @Test("clockTime uses the target time zone")
    func clockTimeZone() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let utcNoon = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 3, hour: 12)))
        let sydney = TimeZone(identifier: "Australia/Sydney")!
        // AEDT UTC+11 → 23:00
        let formatted = TimeTextFormatting.clockTime(
            date: utcNoon,
            timeZone: sydney,
            style: .twentyFour
        )
        #expect(formatted.display == "23:00")
        let twelve = TimeTextFormatting.clockTime(
            date: utcNoon,
            timeZone: sydney,
            style: .twelve
        )
        #expect(twelve.display == "11:00 pm")
    }

    @Test("Locale hour-cycle detection")
    func localeDetection() {
        let us = Locale(identifier: "en_US")
        let de = Locale(identifier: "de_DE")
        #expect(TimeTextFormatting.localePrefers24HourClock(locale: us) == false)
        #expect(TimeTextFormatting.localePrefers24HourClock(locale: de) == true)
        #expect(TimeHourStyle.systemDefault(locale: us) == .twelve)
        #expect(TimeHourStyle.systemDefault(locale: de) == .twentyFour)
    }

    @Test("Share text respects 12 and 24 hour styles")
    func shareTextHourStyles() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let anchor = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 13, minute: 30)))
        let engine = MeetingTimeEngine()
        let sydney = TimeZone(identifier: "Australia/Sydney")!
        let text24 = engine.shareText(
            cities: [CityTimeZone(timeZoneIdentifier: "Europe/London")],
            anchor: anchor,
            referenceTimeZone: sydney,
            hourStyle: .twentyFour
        )
        #expect(text24.contains("00:30") || text24.contains("0:30") || text24.contains(":30"))
        // Sydney AEDT = UTC+11 → 00:30 next calendar day from 13:30 UTC
        #expect(text24.contains("00:30"))

        let text12 = engine.shareText(
            cities: [CityTimeZone(timeZoneIdentifier: "Europe/London")],
            anchor: anchor,
            referenceTimeZone: sydney,
            hourStyle: .twelve
        )
        #expect(text12.contains("12:30 am") || text12.contains("12:30am"))
        #expect(text12.lowercased().contains("am") || text12.lowercased().contains("pm"))
        #expect(text12.contains("(you)"))
    }
}
