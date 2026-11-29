import Testing
import Foundation
@testable import TimeTetrisCore

@Suite("City names")
struct CityNameTests {
    @Test("Copenhagen follows the device language")
    func copenhagen() {
        let endonym = CityTimeZone(
            timeZoneIdentifier: "Europe/Copenhagen",
            cityName: "København",
            regionName: "Denmark"
        )
        #expect(endonym.cityName == "København")
        #expect(endonym.localizedCityName(locale: Locale(identifier: "en")) == "Copenhagen")
        #expect(endonym.localizedCityName(locale: Locale(identifier: "en_AU")) == "Copenhagen")
        #expect(endonym.localizedCityName(locale: Locale(identifier: "en_DK")) == "Copenhagen")
        #expect(endonym.localizedCityName(locale: Locale(identifier: "da")) == "København")
        #expect(endonym.localizedCityName(locale: Locale(identifier: "da_DK")) == "København")
        #expect(endonym.localizedCityName(locale: Locale(identifier: "de")) == "Kopenhagen")
        #expect(endonym.localizedCityName(locale: Locale(identifier: "ja")) == "コペンハーゲン")

        let ascii = CityTimeZone(timeZoneIdentifier: "Europe/Copenhagen", cityName: "Kobenhavn")
        #expect(ascii.localizedCityName(locale: Locale(identifier: "en")) == "Copenhagen")

        let english = CityTimeZone(timeZoneIdentifier: "Europe/Copenhagen")
        #expect(english.cityName == "Copenhagen")
        #expect(english.localizedCityName(locale: Locale(identifier: "da")) == "København")
        #expect(english.localizedCityName(locale: Locale(identifier: "zh_TW")) == "哥本哈根")
        #expect(english.localizedCityName(locale: Locale(identifier: "zh_CN")) == "哥本哈根")
    }

    @Test("A different place in the same zone keeps its name")
    func specificPlace() {
        let goldCoast = CityTimeZone(
            timeZoneIdentifier: "Australia/Brisbane",
            cityName: "Gold Coast",
            regionName: "Australia"
        )
        #expect(goldCoast.localizedCityName(locale: Locale(identifier: "en")) == "Gold Coast")
        #expect(goldCoast.localizedCityName(locale: Locale(identifier: "da")) == "Gold Coast")
        #expect(goldCoast.localizedCityName(locale: Locale(identifier: "ja")) == "Gold Coast")
    }

    @Test("Renamed zone identifiers share a city title")
    func renamedZones() {
        #expect(CityTimeZone(timeZoneIdentifier: "Europe/Kyiv").localizedCityName(locale: Locale(identifier: "en")) == "Kyiv")
        #expect(CityTimeZone(timeZoneIdentifier: "Europe/Kiev", cityName: "Kiev").localizedCityName(locale: Locale(identifier: "en")) == "Kyiv")
        #expect(CityTimeZone(timeZoneIdentifier: "Asia/Kolkata").localizedCityName(locale: Locale(identifier: "en")) == "Kolkata")
        #expect(CityTimeZone(timeZoneIdentifier: "Asia/Ho_Chi_Minh").localizedCityName(locale: Locale(identifier: "en")) == "Ho Chi Minh City")
        #expect(CityTimeZone(timeZoneIdentifier: "Asia/Tokyo").localizedCityName(locale: Locale(identifier: "zh_TW")) == "東京")
        #expect(CityTimeZone(timeZoneIdentifier: "Asia/Tokyo").localizedCityName(locale: Locale(identifier: "zh_CN")) == "东京")
    }

    @Test("Search matches city names in other languages")
    func searchAliases() {
        let hits = CityTimeZone.search("kobenhavn")
        #expect(hits.contains { $0.timeZoneIdentifier == "Europe/Copenhagen" })
        let marked = CityTimeZone.search("København")
        #expect(marked.contains { $0.timeZoneIdentifier == "Europe/Copenhagen" })
        let english = CityTimeZone.search("syd")
        #expect(english.contains { $0.timeZoneIdentifier == "Australia/Sydney" })
    }
}
