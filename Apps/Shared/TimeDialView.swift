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

    var body: some View {
        VStack(spacing: 16) {
            ClockTimeLabel(
                formatted: formatted,
                value: numericValue,
                digitFont: .system(.largeTitle, design: .rounded),
                digitWeight: .semibold,
                periodFont: .title2,
                periodWeight: .semibold
            )
            .foregroundStyle(.primary)
            .accessibilityLabel("Meeting time \(formatted.display) local")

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

                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 28, height: 28)
                            .shadow(color: .accentColor.opacity(0.4), radius: 6, y: 2)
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
struct CrownTimeDial: View {
    @Binding var anchor: Date
    var selectedDate: Date
    var stepMinutes: Int
    var hourStyle: TimeHourStyle = .systemDefault()
    var onStep: () -> Void
    @State private var crownValue: Double = 0

    private var minutesFromStart: Int {
        let start = Calendar.current.startOfDay(for: selectedDate)
        return max(0, Int(anchor.timeIntervalSince(start) / 60))
    }

    private var formatted: FormattedClockTime {
        TimeTextFormatting.clockTime(
            date: anchor,
            timeZone: Calendar.current.timeZone,
            style: hourStyle
        )
    }

    var body: some View {
        ClockTimeLabel(
            formatted: formatted,
            value: Double(minutesFromStart),
            digitFont: .title2,
            digitWeight: .semibold,
            periodFont: .footnote,
            periodWeight: .semibold
        )
        .foregroundStyle(.primary)
        .focusable(true)
        .digitalCrownRotation(
            $crownValue,
            from: 0,
            through: Double(24 * 60 / stepMinutes - 1),
            by: 1,
            sensitivity: .medium,
            isContinuous: false,
            isHapticFeedbackEnabled: true
        )
        .onChange(of: crownValue) { _, newValue in
            let minutes = Int(newValue) * stepMinutes
            let start = Calendar.current.startOfDay(for: selectedDate)
            if let date = Calendar.current.date(byAdding: .minute, value: minutes, to: start),
               date != anchor {
                anchor = date
                onStep()
            }
        }
        .onAppear {
            syncCrown()
        }
        .onChange(of: anchor) { _, _ in
            syncCrown()
        }
        .onChange(of: selectedDate) { _, _ in
            syncCrown()
        }
    }

    private func syncCrown() {
        let start = Calendar.current.startOfDay(for: selectedDate)
        let mins = max(0, Int(anchor.timeIntervalSince(start) / 60))
        crownValue = Double(mins / max(stepMinutes, 1))
    }
}
#endif
