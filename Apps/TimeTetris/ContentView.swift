import SwiftUI
import SwiftData
import TimeTetrisCore

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedCity.sortIndex) private var saved: [SavedCity]
    @ObservedObject var model: TimeTetrisViewModel
    @State private var showPicker = false
    #if os(iOS)
    @State private var showSettings = false
    #endif
    @State private var editTarget: CityTimeEditTarget?
    @State private var lineClearActive = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(iOS)
    @State private var editMode: EditMode = .inactive
    #endif

    /// Shared horizontal inset so dial, best times, city rows and Add match.
    private let cardInsets = EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20)

    private var cities: [CityTimeZone] { saved.map(\.asCity) }

    /// Stable signature so we refresh caches when order or membership changes.
    private var citySignature: String {
        saved.map { "\($0.sortIndex):\($0.timeZoneIdentifier)" }.joined(separator: "|")
    }

    var body: some View {
        NavigationStack {
            listBody
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .environment(\.timeHourStyle, model.hourStyle)
                .animation(.snappy, value: model.showBestTimes)
                .animation(.snappy, value: model.uses24HourClock)
                #if os(iOS)
                // Must wrap the List that owns ForEach.onMove so Edit/Done and
                // the system reorder handles share the same editMode binding.
                .environment(\.editMode, $editMode)
                #endif
                #if os(iOS)
                .navigationTitle("Time Tetris")
                .navigationBarTitleDisplayMode(.inline)
                #else
                .toolbar(removing: .title)
                #endif
                .toolbar { toolbarContent }
                .sheet(isPresented: $showPicker) {
                    CityPickerView(existing: Set(cities.map(\.timeZoneIdentifier))) { city in
                        add(city)
                    }
                    #if os(macOS)
                    .frame(minWidth: 420, minHeight: 480)
                    #endif
                }
                #if os(iOS)
                .sheet(isPresented: $showSettings) {
                    SettingsView(model: model)
                }
                #endif
                .timeTetrisDetentFeedback(tick: model.detentTick, soundEnabled: model.soundEnabled)
                .onAppear {
                    TimeTetrisFeedback.prepareClickSound()
                    seedDefaultsIfNeeded()
                    syncAnchorDay()
                    model.refreshAll(cities: cities)
                    // CI screenshot hook: open the editor on the first city.
                    if ProcessInfo.processInfo.arguments.contains("-TTOpenEditor"),
                       let first = cities.first {
                        editTarget = CityTimeEditTarget(city: first)
                    }
                }
                .onChange(of: model.selectedDate) { _, _ in
                    syncAnchorDay()
                    model.refreshBestHours(cities: cities)
                    model.refreshLiveRows(cities: cities)
                }
                // Intentionally no onChange(of: model.anchor): dial updates
                // anchor in real time; ViewModel staggers liveRows afterward.
                .onChange(of: model.thresholds) { _, _ in
                    model.refreshAll(cities: cities)
                }
                .onChange(of: citySignature) { _, _ in
                    model.refreshAll(cities: cities)
                }
        }
        #if os(iOS) || os(macOS)
        // Overlay, not a ZStack sibling: the mark's glow must not feed the
        // window's ideal height, or macOS grows the window without bound.
        .overlay {
            if lineClearActive {
                LineClearShareView(
                    shareText: model.shareText(cities: cities),
                    reduceMotion: reduceMotion,
                    soundEnabled: model.soundEnabled,
                    onDismiss: endLineClear
                )
            }
        }
        #endif
    }

    private var listBody: some View {
        List {
            Section {
                dateChooser
                    .listRowInsets(cardInsets)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            Section {
                // Isolated dial card: only the anchor binding crosses this boundary
                // so city-row publishes don’t rebuild the scrubber subtree.
                DialCard(
                    anchor: Binding(
                        get: { model.anchor },
                        set: { model.setAnchorStepped(from: $0) }
                    ),
                    selectedDate: model.selectedDate,
                    stepMinutes: model.stepMinutes,
                    hourStyle: model.hourStyle,
                    cities: cities,
                    thresholds: model.thresholds,
                    onTapTime: { editTarget = .local() },
                    isEditingTime: editingBinding(CityTimeEditTarget.localID),
                    editor: { AnyView(editor(for: .local())) }
                )
                .listRowInsets(cardInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            if model.showBestTimes {
                Section {
                    BestTimesView(hours: model.bestHours, hourStyle: model.hourStyle) { hour in
                        model.applyHour(hour)
                    }
                    .listRowInsets(cardInsets)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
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
                .listRowInsets(cardInsets)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        #if os(iOS)
        ToolbarItem(placement: .topBarLeading) {
            // Explicit toggle of the same $editMode the List receives — more
            // reliable than EditButton when toolbar/environment hierarchies differ.
            Button(editMode.isEditing ? "Done" : "Edit") {
                withAnimation {
                    editMode = editMode.isEditing ? .inactive : .active
                }
            }
        }
        #endif
        ToolbarItem(placement: .principal) {
            Button(action: startLineClear) {
                Image("AppIconMark")
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Time Tetris")
            .accessibilityHint("Assemble the city blocks into a line, then share the meeting times")
        }
        ToolbarItem(placement: .primaryAction) {
            ShareLink(item: model.shareText(cities: cities)) {
                Image(systemName: "square.and.arrow.up")
            }
            .disabled(cities.isEmpty)
            .accessibilityLabel("Share meeting time")
        }
        ToolbarItem(placement: .automatic) {
            #if os(macOS)
            SettingsLink {
                Image(systemName: "gearshape")
            }
            .help("Settings")
            .accessibilityLabel("Settings")
            #else
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .accessibilityLabel("Settings")
            #endif
        }
    }

    @ViewBuilder
    private func cityRow(_ row: CityLocalTime) -> some View {
        CityRowView(
            row: row,
            hourStyle: model.hourStyle,
            onTapTime: { editTarget = CityTimeEditTarget(city: row.city) },
            isEditingTime: editingBinding(row.city.timeZoneIdentifier),
            editor: { AnyView(editor(for: CityTimeEditTarget(city: row.city))) }
        )
            .listRowInsets(cardInsets)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    remove(row.city.timeZoneIdentifier)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
            .contextMenu {
                Button(role: .destructive) {
                    remove(row.city.timeZoneIdentifier)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
    }

    private func startLineClear() {
        guard !lineClearActive else { return }
        if reduceMotion {
            lineClearActive = true
        } else {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.78)) {
                lineClearActive = true
            }
        }
    }

    private func endLineClear() {
        if reduceMotion {
            lineClearActive = false
        } else {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.86)) {
                lineClearActive = false
            }
        }
    }

    private func editor(for target: CityTimeEditTarget) -> some View {
        CityTimeEditor(target: target, anchor: model.anchor, hourStyle: model.hourStyle) { date in
            model.setAnchorFromEditor(date)
        }
    }

    /// Popover presentation for one tapped time; dismissing just clears the target.
    private func editingBinding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { editTarget?.id == id },
            set: { if !$0, editTarget?.id == id { editTarget = nil } }
        )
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

    private func add(_ city: CityTimeZone) {
        guard !saved.contains(where: { $0.timeZoneIdentifier == city.timeZoneIdentifier }) else { return }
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
            model.refreshLiveRows(cities: cities)
        }
    }
}

/// Dial chrome in its own view so scrubbing the binding doesn’t rebuild city rows.
private struct DialCard: View {
    @Binding var anchor: Date
    var selectedDate: Date
    var stepMinutes: Int
    var hourStyle: TimeHourStyle
    var cities: [CityTimeZone]
    var thresholds: ComfortThresholds
    var onTapTime: () -> Void
    var isEditingTime: Binding<Bool>
    var editor: () -> AnyView

    var body: some View {
        TimeDialView(
            anchor: $anchor,
            selectedDate: selectedDate,
            stepMinutes: stepMinutes,
            hourStyle: hourStyle,
            cities: cities,
            thresholds: thresholds,
            onStep: { },
            onTapTime: onTapTime,
            isEditingTime: isEditingTime,
            editor: editor
        )
        .padding(14)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview("Time Tetris") {
    ContentView(model: TimeTetrisViewModel())
        .modelContainer(for: SavedCity.self, inMemory: true)
}
