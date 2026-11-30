import SwiftUI
import TimeTetrisCore
#if os(iOS) || os(macOS)
import MapKit
#endif

struct CityPickerView: View {
    let existing: Set<String>
    var onPick: (CityTimeZone) -> Void

    @State private var query = ""
    @State private var resolvingID: String?
    @State private var resolveFailed = false
    /// Filled in after the sheet has opened. Building every time zone during
    /// the macOS sheet animation exceeds AppKit's layout-pass limit.
    @State private var catalogReady = false
    @Environment(\.dismiss) private var dismiss

    #if os(iOS) || os(macOS)
    @StateObject private var mapsSearch = CitySearchCompleter()
    #endif

    private var catalogResults: [CityTimeZone] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty && !catalogReady { return [] }
        return CityTimeZone.search(query).filter { !existing.contains($0.timeZoneIdentifier) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                #if os(macOS)
                macSearchField
                #endif
                cityList
            }
            .navigationTitle("Add City")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            #if os(iOS) || os(watchOS)
            // macOS uses an in-sheet field. Toolbar search there is a 54×54
            // remote text window that cancels while the sheet is opening.
            .searchable(text: $query, prompt: "Search cities or zones")
            #endif
            #if os(iOS) || os(macOS)
            .onChange(of: query) { _, newValue in
                mapsSearch.update(query: newValue)
            }
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Couldn’t add that place", isPresented: $resolveFailed) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("No time zone was available for that result, or it’s already in your list.")
            }
            .onAppear {
                Task { @MainActor in catalogReady = true }
            }
        }
        #if os(macOS)
        // A minimum size is not enough: the sheet otherwise opens at the
        // search control's 54×54 and then loops constraint updates.
        .frame(width: 440, height: 560)
        #endif
    }

    #if os(macOS)
    private var macSearchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search cities or zones", text: $query)
                .textFieldStyle(.plain)
        }
        .padding(10)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }
    #endif

    private var cityList: some View {
        List {
            #if os(iOS) || os(macOS)
            if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section {
                    if mapsSearch.isSearching && mapsSearch.completions.isEmpty {
                        Text("Searching places…")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(mapsSearch.completions, id: \.self) { completion in
                        Button {
                            Task { await pick(completion: completion) }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(completion.title)
                                    .foregroundStyle(.primary)
                                if !completion.subtitle.isEmpty {
                                    Text(completion.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .disabled(resolvingID != nil)
                    }
                } header: {
                    Text("Places")
                } footer: {
                    Text("Results from Apple Maps, with each place’s time zone.")
                }
            }
            #endif

            Section {
                ForEach(catalogResults) { city in
                    Button {
                        choose(city)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(city.localizedCityName())
                                .foregroundStyle(.primary)
                            Text("\(city.regionName) · \(city.timeZoneIdentifier)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                if catalogResults.isEmpty && !query.isEmpty {
                    Text("No matching time zones.")
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Time zones")
            }
        }
    }

    private func choose(_ city: CityTimeZone) {
        guard !existing.contains(city.timeZoneIdentifier) else {
            dismiss()
            return
        }
        onPick(city)
        dismiss()
    }

    #if os(iOS) || os(macOS)
    private func pick(completion: MKLocalSearchCompletion) async {
        let id = "\(completion.title)|\(completion.subtitle)"
        resolvingID = id
        let city = await mapsSearch.resolve(completion)
        resolvingID = nil
        if let city, !existing.contains(city.timeZoneIdentifier) {
            choose(city)
        } else {
            resolveFailed = true
        }
    }
    #endif
}
