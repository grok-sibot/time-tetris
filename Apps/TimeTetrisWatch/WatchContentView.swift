import SwiftUI
import SwiftData
import TimeTetrisCore

struct WatchContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedCity.sortIndex) private var saved: [SavedCity]
    @StateObject private var model = TimeTetrisViewModel()
    @State private var showPicker = false
    @State private var editTarget: CityTimeEditTarget?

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
                        hourStyle: model.hourStyle,
                        onStep: { } // detentTick already bumped in setAnchorStepped
                    )
                    .listRowBackground(Color.clear)
                }

                Section {
                    ForEach(Array(model.liveRows.enumerated()), id: \.element.id) { index, row in
                        // Row tap opens the editor; the dial lives in its own
                        // section so this never competes with the crown arm tap.
                        Button { editTarget = CityTimeEditTarget(city: row.city) } label: {
                            watchCityRow(row, pieceIndex: index)
                        }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    remove(row.city.timeZoneIdentifier)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                    .onDelete(perform: deleteCities)
                    // watchOS has no EditMode / native List reorder handles — swipe delete only.

                    Button {
                        showPicker = true
                    } label: {
                        Label("Add City", systemImage: "plus")
                    }
                } header: {
                    Text("Cities")
                }

                if model.showBestTimes, !model.bestHours.isEmpty {
                    Section("Best") {
                        ForEach(model.bestHours, id: \.self) { hour in
                            Button(TimeTextFormatting.hourLabel(hour: hour, style: model.hourStyle).display) {
                                model.applyHour(hour)
                            }
                        }
                    }
                    .animation(.snappy, value: model.showBestTimes)
                }
            }
            // Intentionally no .navigationTitle — more room for dial + cities.
            .timeTetrisDetentFeedback(tick: model.detentTick, soundEnabled: model.soundEnabled)
            .sheet(isPresented: $showPicker) {
                CityPickerView(existing: Set(cities.map(\.timeZoneIdentifier))) { city in
                    add(city)
                }
            }
            .sheet(item: $editTarget) { target in
                // Live apply; swipe/back dismissal keeps the time (no Cancel).
                NavigationStack {
                    CityTimeEditor(target: target, anchor: model.anchor, hourStyle: model.hourStyle) { date in
                        model.setAnchorFromEditor(date)
                    }
                    .navigationTitle(target.title)
                }
            }
            .onAppear {
                seedDefaultsIfNeeded()
                model.refreshAll(cities: cities)
            }
            // Dial updates anchor in real time; ViewModel staggers liveRows.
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

    @ViewBuilder
    private func watchCityRow(_ row: CityLocalTime, pieceIndex: Int) -> some View {
        let formatted = TimeTextFormatting.clockTime(
            date: row.localDate,
            timeZone: row.city.timeZone ?? .current,
            style: model.hourStyle
        )
        HStack(spacing: 6) {
            // FaceView: plain system Text emoji — no drawingGroup / tint / glass on glyph.
            FaceView(face: row.face, size: 22)
            VStack(alignment: .leading) {
                Text(row.city.cityName)
                    .font(.headline)
                HStack(spacing: 2) {
                    ClockTimeLabel(
                        formatted: formatted,
                        value: floor(row.localDate.timeIntervalSinceReferenceDate / 60.0),
                        digitFont: .caption,
                        periodFont: .caption2
                    )
                    if !row.dayOffsetLabel.isEmpty {
                        Text(row.dayOffsetLabel)
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 2)
            TetrominoView(
                shape: TetrominoShape.cycling(pieceIndex),
                cellSize: 6,
                color: TetrominoStyle.grey(at: pieceIndex),
                reservedColumns: 4,
                reservedRows: 2
            )
        }
        .accessibilityLabel("\(row.city.cityName), \(timeString(row)), \(row.face.accessibilityLabel)")
    }

    private func timeString(_ row: CityLocalTime) -> String {
        let time = TimeTextFormatting.clockTime(
            date: row.localDate,
            timeZone: row.city.timeZone ?? .current,
            style: model.hourStyle
        ).display
        let offset = row.dayOffsetLabel.isEmpty ? "" : " \(row.dayOffsetLabel)"
        return time + offset
    }

    private func add(_ city: CityTimeZone) {
        let item = SavedCity(city: city, sortIndex: saved.count)
        modelContext.insert(item)
        try? modelContext.save()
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
