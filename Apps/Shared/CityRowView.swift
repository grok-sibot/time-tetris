import SwiftUI
import TimeTetrisCore

struct CityRowView: View {
    let row: CityLocalTime
    var hourStyle: TimeHourStyle = .systemDefault()
    var onTapTime: (() -> Void)? = nil
    var isEditingTime: Binding<Bool> = .constant(false)
    var editor: () -> AnyView = { AnyView(EmptyView()) }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var formatted: FormattedClockTime {
        TimeTextFormatting.clockTime(
            date: row.localDate,
            timeZone: row.city.timeZone ?? .current,
            style: hourStyle
        )
    }

    private var weekdayText: String {
        TimeDisplayFormatters.weekday(timeZone: row.city.timeZone).string(from: row.localDate)
    }

    /// Minutes since a fixed epoch so digit flips track local clock changes.
    private var timeNumericValue: Double {
        floor(row.localDate.timeIntervalSinceReferenceDate / 60.0)
    }

    private var cityTitle: String { row.city.localizedCityName() }

    var body: some View {
        HStack(spacing: 16) {
            // Face sits in the row but is plain Text — glass is background-only.
            FaceView(face: row.face, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(cityTitle)
                    .font(.headline)
                Text(row.city.regionName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button { onTapTime?() } label: { timeColumn }
                .buttonStyle(.plain)
                .disabled(onTapTime == nil)
                .timeEditorPopover(isPresented: isEditingTime) { editor() }
                .accessibilityHint("Edit the meeting time in \(cityTitle)")
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(cityTitle), \(formatted.display), \(weekdayText), \(row.face.accessibilityLabel)\(row.dayOffsetLabel.isEmpty ? "" : ", \(row.dayOffsetLabel)")")
    }

    private var timeColumn: some View {
            VStack(alignment: .trailing, spacing: 2) {
                ClockTimeLabel(
                    formatted: formatted,
                    value: timeNumericValue,
                    digitFont: .title3,
                    digitWeight: .medium,
                    periodFont: .caption,
                    periodWeight: .medium
                )
                HStack(spacing: 4) {
                    Text(weekdayText)
                    if !row.dayOffsetLabel.isEmpty {
                        Text(row.dayOffsetLabel)
                            .monospacedDigit()
                            .contentTransition(.numericText(value: Double(row.dayOffset)))
                            .animation(reduceMotion ? nil : .snappy, value: row.dayOffset)
                            .foregroundStyle(.orange)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
    }
}

#Preview("City rows") {
    let now = Date()
    let engine = MeetingTimeEngine()
    let cities = ["Australia/Adelaide", "Europe/London", "America/New_York"]
        .map { CityTimeZone(timeZoneIdentifier: $0) }
    VStack(spacing: 8) {
        ForEach(cities, id: \.timeZoneIdentifier) { city in
            let hour = city.timeZone.flatMap { tz -> Int? in
                var cal = Calendar(identifier: .gregorian); cal.timeZone = tz
                return cal.component(.hour, from: now)
            } ?? 12
            CityRowView(row: CityLocalTime(
                city: city,
                localDate: now,
                face: TimeFaceEvaluator.face(forHour: hour, thresholds: engine.thresholds),
                dayOffset: 0
            ), hourStyle: .twelve)
        }
    }
    .padding()
}
