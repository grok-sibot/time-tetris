import Testing
import Foundation
@testable import TimeTetrisCore

@Suite("ComfortCategory")
struct ComfortCategoryTests {
    @Test("Faces map to Good, Meh, or Asleep")
    func faceMapping() {
        #expect(ComfortCategoryMapping.category(for: .heartEyes) == .good)
        #expect(ComfortCategoryMapping.category(for: .smiling) == .good)
        #expect(ComfortCategoryMapping.category(for: .neutral) == .meh)
        #expect(ComfortCategoryMapping.category(for: .yawning) == .meh)
        #expect(ComfortCategoryMapping.category(for: .sleeping) == .asleep)
        #expect(ComfortCategoryMapping.category(for: .skull) == .asleep)
    }

    @Test("Default thresholds: comfortable, edge, and sleeping hours")
    func defaultHours() {
        // Good work / ideal: 08:00–18:00
        for hour in [8, 9, 10, 13, 15, 17] {
            #expect(ComfortCategoryMapping.category(forHour: hour) == .good, "hour \(hour)")
        }
        // Edge: 07:00, 18:00–20:00 okay; 21:00–22:00 yawn; 05:00–06:00 yawn
        for hour in [5, 6, 7, 18, 19, 20, 21, 22] {
            #expect(ComfortCategoryMapping.category(forHour: hour) == .meh, "hour \(hour)")
        }
        // Asleep: 23:00–00:00 sleeping; 01:00–04:00 skull
        for hour in [23, 0, 1, 2, 3, 4] {
            #expect(ComfortCategoryMapping.category(forHour: hour) == .asleep, "hour \(hour)")
        }
    }

    @Test("13:00 Adelaide in November is Good; the same column is Asleep in London")
    func alignedColumnsAcrossZones() throws {
        let adelaide = try #require(TimeZone(identifier: "Australia/Adelaide"))
        let london = try #require(TimeZone(identifier: "Europe/London"))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = adelaide
        let day = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 17, hour: 13)))

        let localHours = ComfortCategoryMapping.dayHours(
            cityTimeZone: adelaide,
            referenceDay: day,
            referenceTimeZone: adelaide
        )
        #expect(localHours.count == 24)
        #expect(localHours[13] == .good)

        let londonHours = ComfortCategoryMapping.dayHours(
            cityTimeZone: london,
            referenceDay: day,
            referenceTimeZone: adelaide
        )
        // 13:00 ACDT = 02:30 GMT in November → skull hour 2 → Asleep
        #expect(londonHours[13] == .asleep)
    }

    @Test("July DST: 20:00 London is evening Meh, same instant is Asleep in Adelaide")
    func julyDST() throws {
        let adelaide = try #require(TimeZone(identifier: "Australia/Adelaide"))
        let london = try #require(TimeZone(identifier: "Europe/London"))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = london
        let day = try #require(cal.date(from: DateComponents(year: 2026, month: 7, day: 1, hour: 20)))

        let londonHours = ComfortCategoryMapping.dayHours(
            cityTimeZone: london,
            referenceDay: day,
            referenceTimeZone: london
        )
        #expect(londonHours[20] == .meh) // 20:00 is okay (18–21)

        let adelaideHours = ComfortCategoryMapping.dayHours(
            cityTimeZone: adelaide,
            referenceDay: day,
            referenceTimeZone: london
        )
        // 20:00 BST = 04:30 ACST → skull hour 4 → Asleep
        #expect(adelaideHours[20] == .asleep)
    }

    @Test("Heatmap rows put the local city first and skip a duplicate saved local zone")
    func rowOrder() throws {
        let adelaide = try #require(TimeZone(identifier: "Australia/Adelaide"))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = adelaide
        let day = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 17)))
        let saved = [
            CityTimeZone(timeZoneIdentifier: "Australia/Adelaide"),
            CityTimeZone(timeZoneIdentifier: "Australia/Sydney"),
            CityTimeZone(timeZoneIdentifier: "Europe/London")
        ]
        let rows = ComfortCategoryMapping.rows(
            savedCities: saved,
            referenceDay: day,
            referenceTimeZone: adelaide
        )
        #expect(rows.map(\.code) == ["ADL", "SYD", "LON"])
        #expect(rows[0].isLocal)
        #expect(rows[1].isLocal == false)
        #expect(rows.allSatisfy { $0.categories.count == 24 })
    }
}

@Suite("City short codes and captions")
struct CityShortCodeAndCaptionTests {
    @Test("Heatmap codes are the city's airport code, not the time zone")
    func cityNameCodes() {
        #expect(CityTimeZone(timeZoneIdentifier: "Australia/Adelaide").shortCode == "ADL")
        #expect(CityTimeZone(timeZoneIdentifier: "Australia/Sydney").shortCode == "SYD")
        #expect(CityTimeZone(timeZoneIdentifier: "Europe/London").shortCode == "LON")
        #expect(CityTimeZone(timeZoneIdentifier: "America/New_York").shortCode == "NYC")
        #expect(CityTimeZone(timeZoneIdentifier: "Asia/Singapore").shortCode == "SIN")
        #expect(CityTimeZone(timeZoneIdentifier: "Europe/Copenhagen").shortCode == "CPH")
        #expect(CityTimeZone(timeZoneIdentifier: "Europe/Copenhagen", cityName: "København").shortCode == "CPH")
        #expect(CityTimeZone(timeZoneIdentifier: "Pacific/Tahiti").shortCode == "PPT")
        #expect(CityTimeZone(timeZoneIdentifier: "America/Chicago", cityName: "Houston").shortCode == "HOU")
        #expect(CityTimeZone(timeZoneIdentifier: "America/Chicago", cityName: "Chicago").shortCode == "CHI")
        #expect(CityTimeZone(timeZoneIdentifier: "Australia/Brisbane", cityName: "Gold Coast").shortCode == "OOL")
    }

    @Test("Adelaide in November: ACDT (UTC+10:30) · Tue 17 Nov")
    func adelaideCaption() throws {
        let adelaide = try #require(TimeZone(identifier: "Australia/Adelaide"))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = adelaide
        let date = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 17, hour: 13)))
        #expect(MeetingTimeCaption.abbreviation(at: date, timeZone: adelaide) == "ACDT")
        #expect(MeetingTimeCaption.utcOffset(at: date, timeZone: adelaide) == "UTC+10:30")
        #expect(MeetingTimeCaption.shortWeekdayDate(date, timeZone: adelaide) == "Tue 17 Nov")
        #expect(
            MeetingTimeCaption.detailLine(at: date, timeZone: adelaide)
            == "ACDT (UTC+10:30) · Tue 17 Nov"
        )
    }
}
