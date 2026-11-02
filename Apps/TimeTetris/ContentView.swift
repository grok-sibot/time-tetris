import SwiftUI
import SwiftData
import TimeTetrisCore

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedCity.sortIndex) private var saved: [SavedCity]
    @StateObject private var model = TimeTetrisViewModel()
    @State private var showPicker = false
    @State private var showSettings = false

    private var cities: [CityTimeZone] { saved.map(\.asCity) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    dateChooser
                    dial
                    bestTimes
                    cityList
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .navigationTitle("Time Tetris")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .toolbar {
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
            }
            .onChange(of: model.selectedDate) { _, _ in
                syncAnchorDay()
            }
        }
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

    private var bestTimes: some View {
        BestTimesView(hours: model.bestHours(cities: cities)) { hour in
            model.applyHour(hour)
        }
    }

    private var cityList: some View {
        VStack(spacing: 10) {
            ForEach(model.rows(cities: cities)) { row in
                CityRowView(row: row)
                    .contextMenu {
                        Button(role: .destructive) {
                            remove(row.city.timeZoneIdentifier)
                        } label: {
                            Label("Remove", systemImage: "trash")
                        }
                    }
            }

            Button {
                showPicker = true
            } label: {
                Label("Add city", systemImage: "plus")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .timeTetrisGlassButton()
        }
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
        try? modelContext.save()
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
