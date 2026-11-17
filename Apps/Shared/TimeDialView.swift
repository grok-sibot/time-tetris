import SwiftUI
import TimeTetrisCore

/// Horizontal scrub timeline with stepped detents — the primary meeting-time control.
///
/// The large time label is always the meeting instant in the device’s current
/// time zone (same `Date` the city rows convert into local times).
struct TimeDialView: View {
    @Binding var anchor: Date
    var selectedDate: Date
    var stepMinutes: Int
    var hourStyle: TimeHourStyle = .systemDefault()
    var onStep: () -> Void
    var onTapTime: (() -> Void)? = nil
    var isEditingTime: Binding<Bool> = .constant(false)
    var editor: () -> AnyView = { AnyView(EmptyView()) }

    @State private var dragStart: Date?

    private var calendar: Calendar { .current }

    private var minutesFromStart: Int {
        let start = calendar.startOfDay(for: selectedDate)
        let minutes = Int(anchor.timeIntervalSince(start) / 60.0)
        return max(0, min(24 * 60 - stepMinutes, minutes))
    }

    /// Stable numeric driver for digit transitions (minutes since midnight).
    private var numericValue: Double { Double(minutesFromStart) }

    private var formatted: FormattedClockTime {
        TimeTextFormatting.clockTime(
            date: anchor,
            timeZone: calendar.timeZone,
            style: hourStyle
        )
    }

    private var endpoints: (start: String, mid: String, end: String) {
        TimeTextFormatting.dialEndpointLabels(style: hourStyle)
    }

    private var localCityName: String {
        CityTimeZone(timeZoneIdentifier: TimeZone.current.identifier).cityName
    }

    var body: some View {
        VStack(spacing: 16) {
            Button { onTapTime?() } label: {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        clockLabel
                        localCityLabel
                    }
                    VStack(spacing: 2) {
                        clockLabel
                        localCityLabel
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(onTapTime == nil)
            .timeEditorPopover(isPresented: isEditingTime) { editor() }
            .accessibilityLabel("Meeting time \(formatted.display) in \(localCityName)")
            .accessibilityHint("Edit the meeting date and time")

            GeometryReader { geo in
                let width = geo.size.width
                ZStack {
                    // Ticks sit behind the track/thumb so the control stays readable,
                    // centred on the track and long enough to peek above and below.
                    tickMarks(size: geo.size)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(.quaternary)
                            .frame(height: 10)

                        Capsule()
                            .fill(Color.accentColor.opacity(0.35))
                            .frame(width: max(10, thumbX(in: width) + 12), height: 10)

                        TetrominoCellView(size: 28, color: TetrominoStyle.logoRed)
                            .shadow(color: TetrominoStyle.logoRed.opacity(0.45), radius: 6, y: 2)
                            .offset(x: thumbX(in: width) - 14)
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        if dragStart == nil { dragStart = anchor }
                                        update(fromX: value.location.x, width: width)
                                    }
                                    .onEnded { _ in dragStart = nil }
                            )
                    }
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            update(fromX: value.location.x, width: width)
                        }
                )
            }
            .frame(height: 44)
            .accessibilityLabel("Time dial")
            .accessibilityValue(formatted.display)
            .accessibilityAdjustableAction { direction in
                let delta = direction == .increment ? stepMinutes : -stepMinutes
                nudge(by: delta)
            }

            HStack {
                Text(endpoints.start)
                Spacer()
                Text(endpoints.mid)
                Spacer()
                Text(endpoints.end)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        .padding(.vertical, 8)
    }

    private var clockLabel: some View {
        ClockTimeLabel(
            formatted: formatted,
            value: numericValue,
            digitFont: .system(.largeTitle, design: .rounded),
            digitWeight: .semibold,
            periodFont: .title2,
            periodWeight: .semibold
        )
        .foregroundStyle(.primary)
    }

    private var localCityLabel: some View {
        Text(localCityName)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    /// Minimalist tick marks behind the slider: longer hourly, shorter quarter-hours.
    private func tickMarks(size: CGSize) -> some View {
        let totalMinutes = 24 * 60
        return Canvas { context, canvasSize in
            for minute in stride(from: 0, through: totalMinutes, by: 15) {
                let x = CGFloat(minute) / CGFloat(totalMinutes) * canvasSize.width
                let isHour = minute % 60 == 0
                // Tall enough to show above/below the 10pt track; hourly longer.
                let tickHeight: CGFloat = isHour ? 28 : 16
                let lineWidth: CGFloat = isHour ? 1.5 : 1.0
                let y0 = (canvasSize.height - tickHeight) / 2
                var path = Path()
                path.move(to: CGPoint(x: x, y: y0))
                path.addLine(to: CGPoint(x: x, y: y0 + tickHeight))
                context.stroke(
                    path,
                    with: .color(.secondary.opacity(isHour ? 0.45 : 0.28)),
                    lineWidth: lineWidth
                )
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func thumbX(in width: CGFloat) -> CGFloat {
        let total = CGFloat(24 * 60)
        return CGFloat(minutesFromStart) / total * width
    }

    private func update(fromX x: CGFloat, width: CGFloat) {
        guard width > 0 else { return }
        let ratio = min(max(x / width, 0), 1)
        let rawMinutes = Int((ratio * CGFloat(24 * 60)).rounded())
        let stepped = (rawMinutes / stepMinutes) * stepMinutes
        let start = calendar.startOfDay(for: selectedDate)
        guard let newDate = calendar.date(byAdding: .minute, value: stepped, to: start) else { return }
        if newDate != anchor {
            // No withAnimation here — text uses .animation(.snappy, value:) so
            // detent haptics/sound stay immediate and uncoupled from the flip.
            anchor = newDate
            onStep()
        }
    }

    private func nudge(by minutes: Int) {
        guard let newDate = calendar.date(byAdding: .minute, value: minutes, to: anchor) else { return }
        let start = calendar.startOfDay(for: selectedDate)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return }
        if newDate >= start && newDate < end {
            anchor = newDate
            onStep()
        }
    }
}

#if os(watchOS)
/// Meeting-time label for Apple Watch: tap to arm Digital Crown scrubbing.
///
/// Highlight / crown input are driven by explicit `isArmed` (default off), not
/// by FocusState alone — watchOS auto-focuses the sole `.focusable` control and
/// would otherwise re-arm after a tap-to-deselect. While armed we become
/// focusable and bind the crown; while disarmed we drop focusability so the
/// system cannot keep us selected. Binding updates go through the caller so
/// the ViewModel can stagger city-row publishes the same way as iPhone.
struct CrownTimeDial: View {
    @Binding var anchor: Date
    var selectedDate: Date
    var stepMinutes: Int
    var hourStyle: TimeHourStyle = .systemDefault()
    var onStep: () -> Void

    /// Explicit arming — drives glow, a11y, and whether crown input applies.
    @State private var isArmed = false
    @FocusState private var isFocused: Bool
    @State private var crownValue: Double = 0
    @Environment(\.scenePhase) private var scenePhase

    private let focusRed = Color(red: 1.0, green: 26.0 / 255.0, blue: 26.0 / 255.0)

    private var minutesFromStart: Int {
        let start = Calendar.current.startOfDay(for: selectedDate)
        return max(0, Int(anchor.timeIntervalSince(start) / 60))
    }

    private var maxStepIndex: Double {
        Double(max(0, (24 * 60 / max(stepMinutes, 1)) - 1))
    }

    private var formatted: FormattedClockTime {
        TimeTextFormatting.clockTime(
            date: anchor,
            timeZone: Calendar.current.timeZone,
            style: hourStyle
        )
    }

    private var localCityName: String {
        CityTimeZone(timeZoneIdentifier: TimeZone.current.identifier).cityName
    }

    var body: some View {
        HStack(spacing: 8) {
            TetrominoCellView(size: isArmed ? 12 : 10, color: focusRed)
                .shadow(color: isArmed ? focusRed.opacity(0.55) : .clear, radius: isArmed ? 4 : 0)
                .accessibilityHidden(true)
            VStack(spacing: 1) {
                ClockTimeLabel(
                    formatted: formatted,
                    value: Double(minutesFromStart),
                    digitFont: .title2,
                    digitWeight: .semibold,
                    periodFont: .footnote,
                    periodWeight: .semibold
                )
                Text(localCityName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .foregroundStyle(.primary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isArmed ? focusRed.opacity(0.14) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isArmed ? focusRed : Color.clear, lineWidth: 2)
        )
        .shadow(color: isArmed ? focusRed.opacity(0.55) : .clear, radius: isArmed ? 8 : 0)
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        // Only focusable while armed so watchOS cannot auto-select at launch
        // or re-grant focus after a disarm tap.
        .focusable(isArmed)
        .focused($isFocused)
        .digitalCrownRotation(
            $crownValue,
            from: 0,
            through: maxStepIndex,
            by: 1,
            sensitivity: .medium,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .onTapGesture { toggleArmed() }
        .onChange(of: isArmed) { _, armed in
            isFocused = armed
            if armed {
                syncCrown()
            }
        }
        .onChange(of: crownValue) { _, newValue in
            guard isArmed else { return }
            applyCrown(newValue)
        }
        .onAppear {
            isArmed = false
            isFocused = false
            syncCrown()
        }
        .onChange(of: anchor) { _, _ in syncCrown() }
        .onChange(of: selectedDate) { _, _ in syncCrown() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                disarm()
            }
        }
        .accessibilityLabel("Meeting time \(formatted.display) in \(localCityName)")
        .accessibilityHint(isArmed
            ? "Digital Crown adjusts the time. Double tap to finish."
            : "Double tap to adjust with the Digital Crown.")
        .accessibilityAddTraits(isArmed ? [.isSelected] : [])
        .accessibilityAction(named: Text(isArmed ? "Done adjusting" : "Adjust with Digital Crown")) {
            toggleArmed()
        }
    }

    private func toggleArmed() {
        if isArmed {
            disarm()
        } else {
            isArmed = true
        }
    }

    private func disarm() {
        isArmed = false
        isFocused = false
        syncCrown()
    }

    private func applyCrown(_ newValue: Double) {
        let steps = Int(newValue.rounded())
        let minutes = max(0, min(Int(maxStepIndex), steps)) * stepMinutes
        let start = Calendar.current.startOfDay(for: selectedDate)
        guard let date = Calendar.current.date(byAdding: .minute, value: minutes, to: start) else { return }
        if date != anchor {
            anchor = date
            onStep()
        }
    }

    private func syncCrown() {
        let start = Calendar.current.startOfDay(for: selectedDate)
        let mins = max(0, Int(anchor.timeIntervalSince(start) / 60))
        let stepped = Double(mins / max(stepMinutes, 1))
        if abs(crownValue - stepped) > 0.01 {
            crownValue = min(maxStepIndex, max(0, stepped))
        }
    }
}
#endif
