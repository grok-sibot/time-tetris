#if os(iOS) || os(macOS)
import Foundation
import MapKit
import TimeTetrisCore

/// Live place suggestions from MapKit, resolved to a city name, country and time zone.
///
/// Apple has no public API for the Clock app’s world-city list. `MKLocalSearchCompleter`
/// (address results) plus `MKLocalSearch` to read `MKMapItem.timeZone` is the closest
/// native equivalent — it covers the places Apple Maps knows.
@MainActor
final class CitySearchCompleter: NSObject, ObservableObject {
    @Published private(set) var completions: [MKLocalSearchCompletion] = []
    @Published private(set) var isSearching = false

    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.resultTypes = .address
        completer.delegate = self
    }

    func update(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            completer.queryFragment = ""
            completions = []
            isSearching = false
            return
        }
        isSearching = true
        completer.queryFragment = trimmed
    }

    func resolve(_ completion: MKLocalSearchCompletion) async -> CityTimeZone? {
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            guard let item = response.mapItems.first else { return nil }
            guard let timeZone = item.timeZone ?? item.placemark.timeZone else { return nil }
            let cityName = preferredCityName(item) ?? completion.title
            let regionName = item.placemark.country
                ?? item.placemark.administrativeArea
                ?? completion.subtitle
            return CityTimeZone(
                timeZoneIdentifier: timeZone.identifier,
                cityName: cityName,
                regionName: regionName
            )
        } catch {
            return nil
        }
    }
}

private func preferredCityName(_ item: MKMapItem) -> String? {
    if #available(iOS 26.0, macOS 26.0, *) {
        if let city = item.addressRepresentations?.cityName?.trimmingCharacters(in: .whitespacesAndNewlines),
           !city.isEmpty {
            return city
        }
    }
    let legacy = item.placemark.locality ?? item.name
    let trimmed = legacy?.trimmingCharacters(in: .whitespacesAndNewlines)
    return (trimmed?.isEmpty == false) ? trimmed : nil
}

extension CitySearchCompleter: MKLocalSearchCompleterDelegate {
    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        Task { @MainActor in
            // Read results on the main actor (the completer is a MainActor property).
            self.completions = self.completer.results
            self.isSearching = false
        }
    }

    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        Task { @MainActor in
            self.completions = []
            self.isSearching = false
        }
    }
}
#endif
