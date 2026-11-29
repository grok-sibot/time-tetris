import SwiftUI
import TimeTetrisCore

/// Meeting-time card: large thin clock, local city caption, comfort heatmap, slim slider.
///
/// The large time label is always the meeting instant in the device’s current
/// (or preview) time zone — the same `Date` the city rows convert into local times.
struct TimeDialView: View {
    @Binding var anchor: Date
    var selectedDate: Date
    var stepMinutes: Int
    var hourStyle: TimeHourStyle = .systemDefault()
    var cities: [CityTimeZone] = []
    var thresholds: ComfortThresholds = .default
    var referenceTimeZone: TimeZone = .current
    var onStep: () -> Void
    var onTapTime: (() -> Void)? = nil
    var isEditingTime: Binding<Bool> = .constant(false)
    var editor: () -> AnyView = { AnyView(EmptyView()) }

    @State private var heatmapWidth: CGFloat = 0
    @State private var markerDragActive = false
    @Environment(\.colorScheme) private var colorScheme

    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = referenceTimeZone
        return cal
    }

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
            timeZone: referenceTimeZone,
            style: hourStyle
        )
    }

    private var endpoints: (start: String, mid: String, end: String) {
        if hourStyle.uses24HourClock {
            TimeTextFormatting.dialEndpointLabels(style: hourStyle)
        } else {
            ("12am", "12pm", "12am")
        }
    }

    private var localCity: CityTimeZone {
        CityTimeZone(timeZoneIdentifier: referenceTimeZone.identifier)
    }

    private var captionDetail: String {
        MeetingTimeCaption.detailLine(at: anchor, timeZone: referenceTimeZone)
    }

    private var heatmapRows: [ComfortHeatmapRow] {
        ComfortCategoryMapping.rows(
            savedCities: cities,
            referenceDay: selectedDate,
            referenceTimeZone: referenceTimeZone,
            thresholds: thresholds
        )
    }

    private var selectedHour: Int { min(minutesFromStart / 60, 23) }

    private enum HeatmapMetrics {
        static let labelWidth: CGFloat = 42
        static let spacing: CGFloat = 8
        static let gap: CGFloat = 1.5
    }

    var body: some View {
        VStack(spacing: 16) {
            Button { onTapTime?() } label: {
                header
            }
            .buttonStyle(.plain)
            .disabled(onTapTime == nil)
            .timeEditorPopover(isPresented: isEditingTime) { editor() }
            .accessibilityLabel("Meeting time \(formatted.display) in \(localCity.localizedCityName())")
            .accessibilityHint("Edit the meeting date and time")

            heatmapAndSlider
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            ClockTimeLabel(
                formatted: formatted,
                value: numericValue,
                digitFont: .system(size: 56, weight: .light, design: .default),
                digitWeight: .light,
                periodFont: .system(size: 22, weight: .light, design: .default),
                periodWeight: .light
            )
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)

            ViewThatFits(in: .horizontal) {
                captionLine
                VStack(spacing: 2) {
                    cityNameLabel
                    Text(captionDetail)
                        .font(.footnote)
                        .foregroundStyle(DialChrome.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var captionLine: some View {
        HStack(spacing: 6) {
            cityNameLabel
            Text("· \(captionDetail)")
                .font(.footnote)
                .foregroundStyle(DialChrome.label)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private var cityNameLabel: some View {
        Text(localCity.localizedCityName())
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.primary)
    }

    private var heatmapAndSlider: some View {
        let rows = heatmapRows
        // Size to the width the parent proposes. Measuring the grid itself
        // sticks at the landscape width, because that grid then becomes the
        // measured view and never reports the narrower portrait proposal.
        return ContainerWidthLayout {
            heatmapStack(rows: rows, width: heatmapWidth)
        }
        .background {
            GeometryReader { geo in
                Color.clear.preference(key: HeatmapWidthKey.self, value: geo.size.width)
            }
        }
        .onPreferenceChange(HeatmapWidthKey.self) { newWidth in
            guard newWidth > 0, abs(newWidth - heatmapWidth) > 0.5 else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                heatmapWidth = newWidth
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func heatmapStack(rows: [ComfortHeatmapRow], width: CGFloat) -> some View {
        let usable = width > 1 ? width : 300
        let labelWidth = HeatmapMetrics.labelWidth
        let spacing = HeatmapMetrics.spacing
        let gap = HeatmapMetrics.gap
        let available = max(usable - labelWidth - spacing, 1)
        let cell = max(4, (available - gap * 23) / 24)
        let gridWidth = ComfortHeatmapGrid.gridWidth(cellSize: cell, gap: gap)
        let gridHeight = ComfortHeatmapGrid.gridHeight(rowCount: rows.count, cellSize: cell, gap: gap)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: spacing) {
                heatmapLabels(rows: rows, rowPitch: cell + gap, cellSize: cell)
                    .frame(width: labelWidth, height: gridHeight)

                ZStack(alignment: .topLeading) {
                    ComfortHeatmapGrid(rows: rows, cellSize: cell, gap: gap, colorScheme: colorScheme)
                        .equatable()
                    if !rows.isEmpty {
                        markerDragTarget(rowCount: rows.count, cellSize: cell, gap: gap, gridWidth: gridWidth)
                        ComfortHeatmapOutline(
                            rowCount: rows.count,
                            selectedHour: selectedHour,
                            cellSize: cell,
                            gap: gap
                        )
                    }
                }
                .coordinateSpace(name: ComfortGridSpace.name)
                .frame(width: gridWidth, height: gridHeight)
            }

            slimSlider(width: gridWidth, cellSize: cell)
                .padding(.leading, labelWidth + spacing)

            sliderLabels(width: gridWidth)
                .padding(.leading, labelWidth + spacing)
        }
    }

        private func heatmapLabels(rows: [ComfortHeatmapRow], rowPitch: CGFloat, cellSize: CGFloat) -> some View {
        VStack(spacing: max(0, rowPitch - cellSize)) {
            ForEach(rows) { row in
                HStack(spacing: 2) {
                    Text(row.code)
                        .font(.system(size: 9, weight: .semibold, design: .default).smallCaps())
                        .foregroundStyle(row.isLocal ? DialChrome.localLabel : DialChrome.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, minHeight: cellSize, maxHeight: cellSize, alignment: .leading)
                .accessibilityLabel(row.isLocal ? "Local \(row.code)" : row.code)
            }
        }
    }

    private func markerDragTarget(rowCount: Int, cellSize: CGFloat, gap: CGFloat, gridWidth: CGFloat) -> some View {
        let frame = HourColumnFrame.metrics(
            selectedHour: selectedHour,
            rowCount: rowCount,
            cellSize: cellSize,
            gap: gap
        )
        return Color.clear
            .frame(width: gridWidth, height: ComfortHeatmapGrid.gridHeight(rowCount: rowCount, cellSize: cellSize, gap: gap))
            .contentShape(HourColumnHitShape(frame: frame, tracking: markerDragActive))
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named(ComfortGridSpace.name))
                    .onChanged { value in
                        if !markerDragActive {
                            guard frame.contains(value.startLocation) else { return }
                            markerDragActive = true
                        }
                        update(fromX: value.location.x, width: gridWidth)
                    }
                    .onEnded { _ in
                        markerDragActive = false
                    }
            )
    }

    private func slimSlider(width: CGFloat, cellSize: CGFloat) -> some View {
        let thumbSize: CGFloat = 15
        let trackHeight: CGFloat = 2
        return ZStack(alignment: .leading) {
            Capsule()
                .fill(DialChrome.trackEmpty)
                .frame(width: width, height: trackHeight)
            Capsule()
                .fill(DialChrome.good)
                .frame(width: max(trackHeight, thumbX(in: width)), height: trackHeight)
            TetrominoCellView(size: thumbSize, color: DialChrome.thumb)
                .offset(x: thumbX(in: width) - thumbSize / 2)
                .allowsHitTesting(false)
        }
        .frame(width: width, height: max(28, thumbSize))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    update(fromX: value.location.x, width: width)
                }
        )
        .accessibilityLabel("Time dial")
        .accessibilityValue(formatted.display)
        .accessibilityAdjustableAction { direction in
            let delta = direction == .increment ? stepMinutes : -stepMinutes
            nudge(by: delta)
        }
    }

    private func sliderLabels(width: CGFloat) -> some View {
        HStack(spacing: 0) {
            Text(endpoints.start)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(endpoints.mid)
            Text(endpoints.end)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .font(.caption2)
        .foregroundStyle(DialChrome.label)
        .monospacedDigit()
        .frame(width: width, alignment: .leading)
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

/// Reports the parent's proposed width, ignoring a child that is wider than that proposal.
private struct ContainerWidthLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else { return .zero }
        guard let width = proposal.width else {
            return subview.sizeThatFits(.unspecified)
        }
        let child = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
        return CGSize(width: width, height: child.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let subview = subviews.first else { return }
        subview.place(
            at: CGPoint(x: bounds.minX, y: bounds.minY),
            anchor: .topLeading,
            proposal: ProposedViewSize(width: bounds.width, height: nil)
        )
    }
}

private struct HeatmapWidthKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0 { value = next }
    }
}

#Preview("Dial card") {
    DialCardPreviewHost()
}

private struct DialCardPreviewHost: View {
    private static let adelaide = TimeZone(identifier: "Australia/Adelaide") ?? .current

    private static var previewDate: Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = adelaide
        return cal.date(from: DateComponents(year: 2026, month: 11, day: 17, hour: 13, minute: 0)) ?? Date()
    }

    @State private var anchor = Self.previewDate

    var body: some View {
        TimeDialView(
            anchor: $anchor,
            selectedDate: Self.previewDate,
            stepMinutes: 15,
            hourStyle: .twentyFour,
            cities: [
                CityTimeZone(timeZoneIdentifier: "Australia/Sydney"),
                CityTimeZone(timeZoneIdentifier: "Europe/London"),
                CityTimeZone(timeZoneIdentifier: "America/New_York"),
                CityTimeZone(timeZoneIdentifier: "Asia/Singapore"),
                CityTimeZone(timeZoneIdentifier: "Europe/Copenhagen")
            ],
            referenceTimeZone: Self.adelaide,
            onStep: { }
        )
        .padding(14)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
        CityTimeZone(timeZoneIdentifier: TimeZone.current.identifier).localizedCityName()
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
