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
        "\(cityName) \(regionName) \(timeZoneIdentifier)".lowercased()
    }

    /// Friendly catalog built from `TimeZone.knownTimeZoneIdentifiers`.
    public static func catalog(from identifiers: [String] = TimeZone.knownTimeZoneIdentifiers) -> [CityTimeZone] {
        identifiers
            .filter { !$0.hasPrefix("GMT") && $0 != "UTC" && !$0.hasPrefix("Etc/") }
            .map { CityTimeZone(timeZoneIdentifier: $0) }
            .sorted { lhs, rhs in
                if lhs.cityName == rhs.cityName {
                    return lhs.regionName < rhs.regionName
                }
                return lhs.cityName < rhs.cityName
            }
    }

    public static func search(_ query: String, in catalog: [CityTimeZone]? = nil) -> [CityTimeZone] {
        let source = catalog ?? Self.catalog()
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return source }
        return source.filter { $0.searchText.contains(q) }
    }
}
