import SwiftUI
import TimeTetrisCore

/// What the user tapped to edit: a city row or the local/reference time.
struct CityTimeEditTarget: Identifiable, Equatable {
    var id: String { timeZoneIdentifier }
    let title: String
    let timeZoneIdentifier: String
    var timeZone: TimeZone { TimeZone(identifier: timeZoneIdentifier) ?? .current }

    static func local() -> CityTimeEditTarget {
        CityTimeEditTarget(title: "Local time", timeZoneIdentifier: TimeZone.current.identifier)
    }

    init(title: String, timeZoneIdentifier: String) {
        self.title = title
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    init(city: CityTimeZone) {
        self.init(title: city.cityName, timeZoneIdentifier: city.timeZoneIdentifier)
    }
}

extension Locale {
    /// Current locale with the hour cycle forced to match the app's 12/24h setting.
    static func timeTetris(hourStyle: TimeHourStyle) -> Locale {
        var parts = Locale.Components(locale: .current)
        parts.hourCycle = hourStyle == .twentyFour ? .zeroToTwentyThree : .oneToTwelve
        return Locale(components: parts)
    }
}

/// Native date + time editor shown in the tapped city's time zone.
struct CityTimeEditor: View {
    let target: CityTimeEditTarget
    let hourStyle: TimeHourStyle
    let onSet: (Date) -> Void

    @State private var draft: Date
    @Environment(\.dismiss) private var dismiss

    init(target: CityTimeEditTarget, initial: Date, hourStyle: TimeHourStyle, onSet: @escaping (Date) -> Void) {
        self.target = target
        self.hourStyle = hourStyle
        self.onSet = onSet
        _draft = State(initialValue: initial)
    }

    private var picker: some View {
        DatePicker(
            "Time in \(target.title)",
            selection: $draft,
            displayedComponents: [.date, .hourAndMinute]
        )
        .environment(\.timeZone, target.timeZone)
        .environment(\.locale, .timeTetris(hourStyle: hourStyle))
    }

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 12) {
            Text(target.title).font(.headline)
            picker
                .datePickerStyle(.graphical)
                .labelsHidden()
            HStack {
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Set") { commit() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
        .frame(minWidth: 300)
        #else
        NavigationStack {
            Group {
                #if os(watchOS)
                ScrollView { picker.labelsHidden() }
                #else
                picker
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .padding(.horizontal)
                #endif
            }
            .navigationTitle(target.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { commit() }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
        #endif
    }

    private func commit() {
        onSet(draft)
        dismiss()
    }
}
