import SwiftUI
import TimeTetrisCore

struct CityPickerView: View {
    let existing: Set<String>
    var onPick: (CityTimeZone) -> Void

    @State private var query = ""
    @Environment(\.dismiss) private var dismiss

    private var results: [CityTimeZone] {
        CityTimeZone.search(query).filter { !existing.contains($0.timeZoneIdentifier) }
    }

    var body: some View {
        NavigationStack {
            List(results) { city in
                Button {
                    onPick(city)
                    dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(city.cityName)
                            .foregroundStyle(.primary)
                        Text("\(city.regionName) · \(city.timeZoneIdentifier)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .searchable(text: $query, prompt: "Search cities or zones")
            .navigationTitle("Add City")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
