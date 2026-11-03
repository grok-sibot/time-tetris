import SwiftUI
import SwiftData
import TimeTetrisCore

struct WatchContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedCity.sortIndex) private var saved: [SavedCity]
    @StateObject private var model = TimeTetrisViewModel()

    private var cities: [CityTimeZone] { saved.map(\.asCity) }

    private var citySignature: String {
        saved.map { "\($0.sortIndex):\($0.timeZoneIdentifier)" }.joined(separator: "|")
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    CrownTimeDial(
                        anchor: Binding(
                            get: { model.anchor },
                            set: { model.setAnchorStepped(from: $0) }
                        ),
                        selectedDate: model.selectedDate,
                        stepMinutes: model.stepMinutes,
                        onStep: { } // detentTick already bumped in setAnchorStepped
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                }

                Section("Cities") {
                    ForEach(model.liveRows) { row in
                        HStack {
                            FaceView(face: row.face, size: 22)
                            VStack(alignment: .leading) {
                                Text(row.city.cityName)
                                    .font(.headline)
                                AnimatedNumericText(
                                    text: timeString(row),
                                    value: floor(row.localDate.timeIntervalSinceReferenceDate / 60.0),
                                    font: .caption
                                )
                                .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityLabel("\(row.city.cityName), \(timeString(row)), \(row.face.accessibilityLabel)")
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                remove(row.city.timeZoneIdentifier)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    .onDelete(perform: deleteCities)
                }

                if model.showBestTimes, !model.bestHours.isEmpty {
                    Section("Best") {
                        ForEach(model.bestHours, id: \.self) { hour in
                            Button(String(format: "%02d:00", hour)) {
                                model.applyHour(hour)
                            }
                        }
                    }
                    .animation(.snappy, value: model.showBestTimes)
                }
            }
            .navigationTitle("Time Tetris")
            .timeTetrisDetentFeedback(tick: model.detentTick, soundEnabled: model.soundEnabled)
            .onAppear {
                seedDefaultsIfNeeded()
                model.refreshAll(cities: cities)
            }
            .onChange(of: model.anchor) { _, _ in
                model.refreshLiveRows(cities: cities)
            }
            .onChange(of: model.selectedDate) { _, _ in
                model.refreshAll(cities: cities)
            }
            .onChange(of: model.thresholds) { _, _ in
                model.refreshAll(cities: cities)
            }
            .onChange(of: citySignature) { _, _ in
                model.refreshAll(cities: cities)
            }
        }
    }

    private func timeString(_ row: CityLocalTime) -> String {
        let time = TimeDisplayFormatters.time(timeZone: row.city.timeZone).string(from: row.localDate)
        let offset = row.dayOffsetLabel.isEmpty ? "" : " \(row.dayOffsetLabel)"
        return time + offset
    }

    private func remove(_ id: String) {
        for item in saved where item.timeZoneIdentifier == id {
            modelContext.delete(item)
        }
        reindex(saved.filter { $0.timeZoneIdentifier != id })
        try? modelContext.save()
    }

    private func deleteCities(at offsets: IndexSet) {
        let ids = offsets.map { saved[$0].timeZoneIdentifier }
        for id in ids { remove(id) }
    }

    private func reindex(_ ordered: [SavedCity]) {
        for (index, city) in ordered.enumerated() {
            city.sortIndex = index
        }
    }

    private func seedDefaultsIfNeeded() {
        guard saved.isEmpty else { return }
        let defaults = [
            CityTimeZone(timeZoneIdentifier: "Australia/Sydney"),
            CityTimeZone(timeZoneIdentifier: "Europe/London"),
            CityTimeZone(timeZoneIdentifier: "America/New_York")
        ]
        for (i, city) in defaults.enumerated() {
            modelContext.insert(SavedCity(city: city, sortIndex: i))
        }
        try? modelContext.save()
    }
}
