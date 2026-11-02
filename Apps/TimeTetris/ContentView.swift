import SwiftUI
import SwiftData
import TimeTetrisCore

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedCity.sortIndex) private var saved: [SavedCity]
    @StateObject private var model = TimeTetrisViewModel()
    @State private var showPicker = false
    @State private var showSettings = false
    #if os(iOS)
    @State private var editMode: EditMode = .inactive
    #endif
    /// Tracks which city id is mid-drag for drop highlighting.
    @State private var draggingCityID: String?
    @State private var dropTargetCityID: String?

    private var cities: [CityTimeZone] { saved.map(\.asCity) }

    /// Stable signature so we refresh caches when order or membership changes.
    private var citySignature: String {
        saved.map { "\($0.sortIndex):\($0.timeZoneIdentifier)" }.joined(separator: "|")
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    dateChooser
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    dial
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    BestTimesView(hours: model.bestHours) { hour in
                        model.applyHour(hour)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }

                Section {
                    ForEach(model.liveRows) { row in
                        cityRow(row)
                    }
                    .onMove(perform: moveCities)
                    .onDelete(perform: deleteCities)

                    Button {
                        showPicker = true
                    } label: {
                        Label("Add city", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .timeTetrisGlassButton()
                    .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            #if os(iOS)
            .environment(\.editMode, $editMode)
            #endif
            // Keep the title for accessibility / macOS window chrome; hide the
            // large nav title and show the app mark centred in the toolbar instead.
            .navigationTitle("Time Tetris")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
                #endif
                ToolbarItem(placement: .principal) {
                    Image("AppIconMark")
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 30, height: 30)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .accessibilityLabel("Time Tetris")
                }
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: model.shareText(cities: cities)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(cities.isEmpty)
                    .accessibilityLabel("Share meeting time")
                }
                ToolbarItem(placement: .automatic) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showPicker) {
                CityPickerView(existing: Set(cities.map(\.timeZoneIdentifier))) { city in
                    add(city)
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(model: model)
            }
            .timeTetrisDetentFeedback(tick: model.detentTick, soundEnabled: model.soundEnabled)
            .onAppear {
                TimeTetrisFeedback.prepareClickSound()
                seedDefaultsIfNeeded()
                syncAnchorDay()
                model.refreshAll(cities: cities)
            }
            .onChange(of: model.selectedDate) { _, _ in
                syncAnchorDay()
                model.refreshBestHours(cities: cities)
                model.refreshLiveRows(cities: cities)
            }
            .onChange(of: model.anchor) { _, _ in
                // Dial ticks only refresh live rows — not best hours.
                model.refreshLiveRows(cities: cities)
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
    private func cityRow(_ row: CityLocalTime) -> some View {
        CityRowView(row: row)
            .opacity(draggingCityID == row.id ? 0.55 : 1)
            .overlay {
                if dropTargetCityID == row.id {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.accentColor.opacity(0.7), lineWidth: 2)
                }
            }
            .listRowInsets(EdgeInsets(top: 5, leading: 20, bottom: 5, trailing: 20))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .contextMenu {
                Button(role: .destructive) {
                    remove(row.city.timeZoneIdentifier)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
            .draggable(row.id) {
                CityRowView(row: row)
                    .frame(width: 320)
                    .opacity(0.9)
                    .onAppear { draggingCityID = row.id }
            }
            .dropDestination(for: String.self) { items, _ in
                defer {
                    draggingCityID = nil
                    dropTargetCityID = nil
                }
                guard let fromID = items.first else { return false }
                reorder(draggedID: fromID, targetID: row.id)
                #if os(iOS)
                editMode = .inactive
                #endif
                return true
            } isTargeted: { targeted in
                if targeted {
                    dropTargetCityID = row.id
                } else if dropTargetCityID == row.id {
                    dropTargetCityID = nil
                }
            }
            // Long-press drag uses `.draggable` (system long-press). EditButton /
            // `.onMove` remains as an accessibility / macOS path.
    }

    private var dateChooser: some View {
        DatePicker(
            "Meeting day",
            selection: $model.selectedDate,
            displayedComponents: [.date]
        )
        .datePickerStyle(.compact)
        .padding(14)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var dial: some View {
        // Do NOT wrap in GlassEffectContainer: that container expands glass
        // sampling over the subtree and frosts the dial labels/thumb illegibly.
        // Background-only `.timeTetrisGlass` (same as city rows) keeps Liquid Glass
        // while leaving the time + ticks crisp.
        TimeDialView(
            anchor: Binding(
                get: { model.anchor },
                set: { model.setAnchorStepped(from: $0) }
            ),
            selectedDate: model.selectedDate,
            stepMinutes: model.stepMinutes,
            onStep: { }
        )
        .padding(16)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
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
        let doomed = offsets.map { saved[$0] }
        let doomedIDs = Set(doomed.map(\.timeZoneIdentifier))
        for item in doomed {
            modelContext.delete(item)
        }
        reindex(saved.filter { !doomedIDs.contains($0.timeZoneIdentifier) })
        try? modelContext.save()
    }

    private func moveCities(from source: IndexSet, to destination: Int) {
        var ordered = Array(saved)
        ordered.move(fromOffsets: source, toOffset: destination)
        reindex(ordered)
        try? modelContext.save()
        #if os(iOS)
        editMode = .inactive
        #endif
    }

    private func reorder(draggedID: String, targetID: String) {
        guard draggedID != targetID else { return }
        var ordered = Array(saved)
        guard let from = ordered.firstIndex(where: { $0.timeZoneIdentifier == draggedID }),
              let to = ordered.firstIndex(where: { $0.timeZoneIdentifier == targetID })
        else { return }
        let item = ordered.remove(at: from)
        ordered.insert(item, at: to)
        reindex(ordered)
        try? modelContext.save()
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

    private func syncAnchorDay() {
        var cal = Calendar.current
        let day = cal.dateComponents([.year, .month, .day], from: model.selectedDate)
        var parts = cal.dateComponents([.hour, .minute], from: model.anchor)
        parts.year = day.year
        parts.month = day.month
        parts.day = day.day
        parts.second = 0
        if let merged = cal.date(from: parts) {
            model.anchor = model.engine.snap(merged)
        }
    }
}

#Preview("Time Tetris") {
    ContentView()
        .modelContainer(for: SavedCity.self, inMemory: true)
}
