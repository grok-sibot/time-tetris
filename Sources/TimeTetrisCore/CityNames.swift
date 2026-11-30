import Foundation

/// Device-language city titles from CLDR exemplar cities (version 49).
///
/// The stored `cityName` stays whatever MapKit or the zone identifier supplied.
/// Display uses the device language when that stored name is the zone's city
/// in any language ("København" and "Copenhagen" are the same place). A different
/// place that only shares the zone, such as Gold Coast in Australia/Brisbane,
/// keeps the stored name.
enum CityNames {
    static func matchesZoneCity(stored: String, timeZoneIdentifier: String) -> Bool {
        Table.shared.isZoneCity(stored, identifier: timeZoneIdentifier)
    }

    static func displayName(stored: String, timeZoneIdentifier: String, locale: Locale) -> String {
        let table = Table.shared
        guard table.isZoneCity(stored, identifier: timeZoneIdentifier) else { return stored }
        return table.exemplar(identifier: timeZoneIdentifier, locale: locale)
    }

    /// Folded exemplar-city names for this zone, for search.
    static func aliasText(for timeZoneIdentifier: String) -> String {
        Table.shared.aliasText(for: timeZoneIdentifier)
    }

    static func fold(_ raw: String) -> String {
        let base = raw.folding(
            options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive],
            locale: Locale(identifier: "en_US_POSIX")
        )
        let mapped = extraFold(base)
        var result = ""
        result.reserveCapacity(mapped.count)
        var pendingSpace = false
        for scalar in mapped.unicodeScalars {
            if CharacterSet.letters.contains(scalar) || CharacterSet.decimalDigits.contains(scalar) {
                if pendingSpace, !result.isEmpty { result.append(" ") }
                pendingSpace = false
                result.append(Character(scalar).lowercased())
            } else if !result.isEmpty {
                pendingSpace = true
            }
        }
        return result
    }

    /// Letters `String.folding` leaves intact, so "København" and "Kobenhavn" match.
    private static func extraFold(_ text: String) -> String {
        var text = text
        let pairs = [
            ("ø", "o"), ("æ", "ae"), ("œ", "oe"), ("ł", "l"), ("đ", "d"),
            ("ð", "d"), ("þ", "th"), ("ß", "ss"), ("ı", "i"), ("ŋ", "n"),
        ]
        for (from, to) in pairs {
            text = text.replacingOccurrences(of: from, with: to)
        }
        return text
    }
}

extension CityTimeZone {
    /// City title in `locale`. See `CityNames`.
    public func localizedCityName(locale: Locale = .current) -> String {
        CityNames.displayName(stored: cityName, timeZoneIdentifier: timeZoneIdentifier, locale: locale)
    }
}

private struct CityNameTable: Decodable {
    var parents: [String: String]
    var likely: [String: String]
    var links: [String: String]
    var names: [String: [String: String]]
    var aliases: [String: [String]]
}

private final class Table: Sendable {
    static let shared = Table()

    private let parents: [String: String]
    private let likely: [String: String]
    private let links: [String: String]
    private let names: [String: [String: String]]
    private let aliasFolded: [String: Set<String>]
    private let aliasBlobs: [String: String]

    private init() {
        let payload = Self.load()
        parents = payload?.parents ?? [:]
        likely = payload?.likely ?? [:]
        links = payload?.links ?? [:]
        names = payload?.names ?? [:]
        var folded: [String: Set<String>] = [:]
        var blobs: [String: String] = [:]
        for (zone, aliases) in payload?.aliases ?? [:] {
            let values = Set(aliases.map { CityNames.fold($0) }.filter { !$0.isEmpty })
            folded[zone] = values
            blobs[zone] = values.sorted().joined(separator: " ")
        }
        aliasFolded = folded
        aliasBlobs = blobs
    }

    func isZoneCity(_ stored: String, identifier: String) -> Bool {
        let primary = links[identifier] ?? identifier
        let folded = CityNames.fold(stored)
        guard !folded.isEmpty else { return false }
        if let set = aliasFolded[primary], set.contains(folded) { return true }
        return folded == CityNames.fold(ianaName(identifier)) || folded == CityNames.fold(ianaName(primary))
    }

    func exemplar(identifier: String, locale: Locale) -> String {
        let primary = links[identifier] ?? identifier
        var loc = localeKey(locale)
        var seen = Set<String>()
        while seen.insert(loc).inserted {
            if let table = names[loc] {
                if let name = table[identifier] ?? (identifier == primary ? nil : table[primary]) {
                    return name
                }
            }
            guard let next = parent(of: loc) else { break }
            loc = next
        }
        return ianaName(primary)
    }

    func aliasText(for identifier: String) -> String {
        let primary = links[identifier] ?? identifier
        return aliasBlobs[primary] ?? aliasBlobs[identifier] ?? ""
    }

    private func localeKey(_ locale: Locale) -> String {
        let language = locale.language
        guard let lang = language.languageCode?.identifier, !lang.isEmpty else { return "en" }
        var parts = [lang]
        if let script = language.script?.identifier, script != likely[lang] {
            parts.append(script)
        }
        if let region = language.region?.identifier, !region.isEmpty {
            parts.append(region)
        }
        return parts.joined(separator: "-")
    }

    /// CLDR parent: explicit parent, then root for a non-likely script, otherwise drop the last subtag.
    private func parent(of loc: String) -> String? {
        if let parent = parents[loc] {
            if parent == "root" || parent == "und" || parent.isEmpty { return nil }
            return parent
        }
        let parts = loc.split(separator: "-").map(String.init)
        if parts.count == 2, isScript(parts[1]) {
            if let base = likely[parts[0]], parts[1] != base { return nil }
        }
        guard parts.count > 1 else { return nil }
        return parts.dropLast().joined(separator: "-")
    }

    private func isScript(_ part: String) -> Bool {
        guard part.count == 4, let first = part.first, first.isUppercase else { return false }
        return part.allSatisfy(\.isLetter)
    }

    private func ianaName(_ identifier: String) -> String {
        let last = identifier.split(separator: "/").last.map(String.init) ?? identifier
        return last.replacingOccurrences(of: "_", with: " ")
    }

    private static func load() -> CityNameTable? {
        guard let url = Bundle.module.url(forResource: "city-names", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(CityNameTable.self, from: data)
    }
}
