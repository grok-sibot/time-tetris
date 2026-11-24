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

    /// Three-letter city / airport-style code for compact heatmap labels (ADL, SYD, LON…).
    public var shortCode: String {
        if let known = Self.shortCodes[timeZoneIdentifier] {
            return known
        }
        let letters = cityName.uppercased().filter(\.isLetter)
        if letters.count >= 3 { return String(letters.prefix(3)) }
        let padded = (letters + "XXX").prefix(3)
        return String(padded)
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

extension CityTimeZone {
    /// Curated IANA identifier → three-letter code. Unknown cities fall back to the city name.
    static let shortCodes: [String: String] = [
        "Australia/Adelaide": "ADL",
        "Australia/Sydney": "SYD",
        "Australia/Melbourne": "MEL",
        "Australia/Brisbane": "BNE",
        "Australia/Perth": "PER",
        "Australia/Hobart": "HBA",
        "Australia/Darwin": "DRW",
        "Australia/Broken_Hill": "BHQ",
        "Pacific/Auckland": "AKL",
        "Pacific/Honolulu": "HNL",
        "Pacific/Fiji": "NAN",
        "Asia/Singapore": "SIN",
        "Asia/Tokyo": "TYO",
        "Asia/Hong_Kong": "HKG",
        "Asia/Shanghai": "SHA",
        "Asia/Seoul": "SEL",
        "Asia/Bangkok": "BKK",
        "Asia/Jakarta": "JKT",
        "Asia/Dubai": "DXB",
        "Asia/Kolkata": "CCU",
        "Asia/Manila": "MNL",
        "Asia/Taipei": "TPE",
        "Asia/Kuala_Lumpur": "KUL",
        "Europe/London": "LON",
        "Europe/Paris": "PAR",
        "Europe/Berlin": "BER",
        "Europe/Copenhagen": "CPH",
        "Europe/Amsterdam": "AMS",
        "Europe/Rome": "ROM",
        "Europe/Madrid": "MAD",
        "Europe/Stockholm": "STO",
        "Europe/Zurich": "ZRH",
        "Europe/Dublin": "DUB",
        "Europe/Lisbon": "LIS",
        "Europe/Athens": "ATH",
        "Europe/Helsinki": "HEL",
        "Europe/Oslo": "OSL",
        "Europe/Vienna": "VIE",
        "Europe/Warsaw": "WAW",
        "Europe/Prague": "PRG",
        "Europe/Brussels": "BRU",
        "Europe/Moscow": "MOW",
        "America/New_York": "NYC",
        "America/Los_Angeles": "LAX",
        "America/Chicago": "CHI",
        "America/Denver": "DEN",
        "America/Toronto": "YTO",
        "America/Vancouver": "YVR",
        "America/Sao_Paulo": "SAO",
        "America/Mexico_City": "MEX",
        "America/Phoenix": "PHX",
        "America/Argentina/Buenos_Aires": "BUE",
        "America/Santiago": "SCL",
        "Africa/Johannesburg": "JNB",
        "Africa/Cairo": "CAI",
        "Africa/Lagos": "LOS",
        "Atlantic/Reykjavik": "REK",
    ]
}
