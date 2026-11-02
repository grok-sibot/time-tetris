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
    var onStep: () -> Void

    @State private var dragStart: Date?

    private var calendar: Calendar { .current }

    private var minutesFromStart: Int {
        let start = calendar.startOfDay(for: selectedDate)
        let minutes = Int(anchor.timeIntervalSince(start) / 60.0)
        return max(0, min(24 * 60 - stepMinutes, minutes))
    }

    var body: some View {
        VStack(spacing: 16) {
            Text(timeLabel)
                .font(.system(.largeTitle, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .accessibilityLabel("Meeting time \(timeLabel) local")

            GeometryReader { geo in
                let width = geo.size.width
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
            .accessibilityValue(timeLabel)
            .accessibilityAdjustableAction { direction in
                let delta = direction == .increment ? stepMinutes : -stepMinutes
                nudge(by: delta)
            }

            HStack {
                Text("00:00")
                Spacer()
                Text("12:00")
                Spacer()
                Text("24:00")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        .padding(.vertical, 8)
        // Keep dial chrome above any background glass sampling.
        .compositingGroup()
    }

    private var timeLabel: String {
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.locale = .current
        f.dateFormat = "HH:mm"
        return f.string(from: anchor)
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
    var onStep: () -> Void
    @State private var crownValue: Double = 0

    var body: some View {
        Text(label)
            .font(.title2.monospacedDigit().weight(.semibold))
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

    private var label: String {
        let f = DateFormatter()
        f.calendar = .current
        f.timeZone = Calendar.current.timeZone
        f.dateFormat = "HH:mm"
        return f.string(from: anchor)
    }
}
#endif
