import SwiftUI
import TimeTetrisCore

/// What the user tapped to edit: a city row or the local/reference time.
struct CityTimeEditTarget: Identifiable, Equatable {
    /// "local" for the dial time so it never collides with a city sharing the device zone.
    let id: String
    let title: String
    let timeZoneIdentifier: String
    var timeZone: TimeZone { TimeZone(identifier: timeZoneIdentifier) ?? .current }

    static let localID = "local"

    static func local() -> CityTimeEditTarget {
        CityTimeEditTarget(id: localID, title: "Local time", timeZoneIdentifier: TimeZone.current.identifier)
    }

    init(id: String, title: String, timeZoneIdentifier: String) {
        self.id = id
        self.title = title
        self.timeZoneIdentifier = timeZoneIdentifier
    }

    init(city: CityTimeZone) {
        self.init(id: city.timeZoneIdentifier, title: city.localizedCityName(), timeZoneIdentifier: city.timeZoneIdentifier)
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

/// Time-only picker in the tapped city's zone that applies changes live.
///
/// Every settled value is committed straight to the anchor (keeping the day the
/// meeting is on in that city). When the model snaps, the new anchor flows back
/// in and the draft follows; the resulting echo commit is a no-op because the
/// snapped instant equals the anchor, so there is no feedback loop. Dismissing
/// never reverts — there is nothing to cancel.
struct CityTimeEditor: View {
    let target: CityTimeEditTarget
    let anchor: Date
    let hourStyle: TimeHourStyle
    let onCommit: (Date) -> Void

    @State private var draft: Date

    init(target: CityTimeEditTarget, anchor: Date, hourStyle: TimeHourStyle, onCommit: @escaping (Date) -> Void) {
        self.target = target
        self.anchor = anchor
        self.hourStyle = hourStyle
        self.onCommit = onCommit
        _draft = State(initialValue: anchor)
    }

    var body: some View {
        picker
            .onChange(of: draft) { _, newValue in
                let instant = instantKeepingDay(newValue)
                if instant != anchor { onCommit(instant) }
            }
            .onChange(of: anchor) { _, newAnchor in
                // Model snapped or changed elsewhere: mirror it after the commit.
                if draft != newAnchor { draft = newAnchor }
            }
    }

    @ViewBuilder
    private var picker: some View {
        let base = DatePicker(
            "Time in \(target.title)",
            selection: $draft,
            displayedComponents: [.hourAndMinute]
        )
        .labelsHidden()
        .environment(\.timeZone, target.timeZone)
        .environment(\.locale, .timeTetris(hourStyle: hourStyle))

        #if os(iOS)
        base
            .datePickerStyle(.wheel)
            .frame(width: 260, height: 180)
            .clipped()
            .padding(.horizontal, 8)
        #elseif os(macOS)
        VStack(alignment: .leading, spacing: 8) {
            Text(target.title).font(.headline)
            base.datePickerStyle(.stepperField)
        }
        .padding()
        #else
        base
        #endif
    }

    /// Picked hour/minute on the day the anchor currently falls on in this city.
    private func instantKeepingDay(_ picked: Date) -> Date {
        let tz = target.timeZone
        let day = MeetingTimeConversion.wallClock(of: anchor, in: tz)
        let time = MeetingTimeConversion.wallClock(of: picked, in: tz)
        let wall = MeetingTimeConversion.WallClock(
            year: day.year, month: day.month, day: day.day,
            hour: time.hour, minute: time.minute
        )
        return MeetingTimeConversion.instant(wall, in: tz) ?? picked
    }
}

extension View {
    /// Native popover anchored to the tapped time; a real popover on iPhone too.
    /// watchOS has no popovers (it uses a sheet), so this is a no-op there.
    @ViewBuilder
    func timeEditorPopover<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        #if os(iOS)
        popover(isPresented: isPresented) {
            content().presentationCompactAdaptation(.popover)
        }
        #elseif os(macOS)
        popover(isPresented: isPresented, arrowEdge: .bottom) { content() }
        #else
        self
        #endif
    }
}
