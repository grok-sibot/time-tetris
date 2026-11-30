import Foundation

/// IATA city and airport codes for heatmap labels, keyed by city name.
enum AirportCodes {
    static func code(cityName: String, timeZoneIdentifier: String) -> String? {
        let folded = CityNames.fold(cityName)
        guard !folded.isEmpty else { return nil }
        if let zoned = AirportCodeTable.shared.zones["\(timeZoneIdentifier)|\(folded)"] {
            return zoned
        }
        return AirportCodeTable.shared.cities[folded]
    }
}

private struct AirportCodeFile: Decodable {
    var cities: [String: String]
    var zones: [String: String]
}

private final class AirportCodeTable: Sendable {
    static let shared = AirportCodeTable()

    let cities: [String: String]
    let zones: [String: String]

    private init() {
        guard let url = Bundle.module.url(forResource: "airport-codes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(AirportCodeFile.self, from: data) else {
            cities = [:]
            zones = [:]
            return
        }
        var foldedCities: [String: String] = [:]
        for (name, code) in file.cities {
            foldedCities[CityNames.fold(name)] = code
        }
        cities = foldedCities
        var zoned: [String: String] = [:]
        for (key, code) in file.zones {
            let parts = key.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            zoned["\(parts[0])|\(CityNames.fold(parts[1]))"] = code
        }
        zones = zoned
    }
}
