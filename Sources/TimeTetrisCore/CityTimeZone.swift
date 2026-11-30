import Foundation

/// A selectable city backed by an IANA time zone identifier.
public struct CityTimeZone: Identifiable, Codable, Equatable, Hashable, Sendable {
    public var id: String { timeZoneIdentifier }
    public let timeZoneIdentifier: String
    public let cityName: String
    public let regionName: String

    public init(timeZoneIdentifier: String, cityName: String? = nil, regionName: String? = nil) {
        self.timeZoneIdentifier = timeZoneIdentifier
        let parts = timeZoneIdentifier.split(separator: "/").map(String.init)
        if let cityName {
            self.cityName = cityName
        } else if let last = parts.last {
            self.cityName = last.replacingOccurrences(of: "_", with: " ")
        } else {
            self.cityName = timeZoneIdentifier
        }
        if let regionName {
            self.regionName = regionName
        } else if parts.count >= 2 {
            self.regionName = parts[0].replacingOccurrences(of: "_", with: " ")
        } else {
            self.regionName = ""
        }
    }

    public var timeZone: TimeZone? {
        TimeZone(identifier: timeZoneIdentifier)
    }

    public var searchText: String {
        let aliases = CityNames.aliasText(for: timeZoneIdentifier)
        return "\(cityName) \(regionName) \(timeZoneIdentifier) \(aliases)"
    }

    /// IATA city or airport code for this city (Sydney → SYD, Houston → HOU).
    /// A city that only shares another city's time zone keeps its own code.
    public var shortCode: String {
        if let code = AirportCodes.code(cityName: cityName, timeZoneIdentifier: timeZoneIdentifier) {
            return code
        }
        if CityNames.matchesZoneCity(stored: cityName, timeZoneIdentifier: timeZoneIdentifier) {
            let english = localizedCityName(locale: Locale(identifier: "en"))
            if let code = AirportCodes.code(cityName: english, timeZoneIdentifier: timeZoneIdentifier) {
                return code
            }
        }
        let letters = cityName.uppercased().filter(\.isLetter)
        if letters.count >= 3 { return String(letters.prefix(3)) }
        return String((letters + "XXX").prefix(3))
    }

    /// Friendly catalog built from `TimeZone.knownTimeZoneIdentifiers`.
    public static func catalog(from identifiers: [String] = TimeZone.knownTimeZoneIdentifiers) -> [CityTimeZone] {
        if identifiers == TimeZone.knownTimeZoneIdentifiers {
            return DefaultCatalog.cities()
        }
        return makeCatalog(from: identifiers)
    }

    fileprivate static func makeCatalog(from identifiers: [String]) -> [CityTimeZone] {
        identifiers
            .filter { !$0.hasPrefix("GMT") && $0 != "UTC" && !$0.hasPrefix("Etc/") }
            .map { CityTimeZone(timeZoneIdentifier: $0) }
            .sorted { lhs, rhs in
                let left = lhs.localizedCityName()
                let right = rhs.localizedCityName()
                if left == right {
                    return lhs.regionName < rhs.regionName
                }
                return left.localizedStandardCompare(right) == .orderedAscending
            }
    }

    public static func search(_ query: String, in catalog: [CityTimeZone]? = nil) -> [CityTimeZone] {
        let source = catalog ?? Self.catalog()
        let q = CityNames.fold(query)
        guard !q.isEmpty else { return source }
        return source.filter { city in
            let own = CityNames.fold("\(city.cityName) \(city.regionName) \(city.timeZoneIdentifier)")
            if own.contains(q) { return true }
            return CityNames.aliasText(for: city.timeZoneIdentifier).contains(q)
        }
    }
}

private enum DefaultCatalog {
    private final class Store: @unchecked Sendable {
        var localeID = ""
        var cities: [CityTimeZone] = []
        let lock = NSLock()
    }

    private static let store = Store()

    static func cities() -> [CityTimeZone] {
        let localeID = Locale.current.identifier
        store.lock.lock()
        defer { store.lock.unlock() }
        if store.localeID != localeID || store.cities.isEmpty {
            store.localeID = localeID
            store.cities = CityTimeZone.makeCatalog(from: TimeZone.knownTimeZoneIdentifiers)
        }
        return store.cities
    }
}


