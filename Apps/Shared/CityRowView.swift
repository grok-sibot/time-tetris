import SwiftUI
import TimeTetrisCore

struct CityRowView: View {
    let row: CityLocalTime

    private var timeText: String {
        let f = DateFormatter()
        f.timeZone = row.city.timeZone
        f.dateFormat = "HH:mm"
        return f.string(from: row.localDate)
    }

    private var weekdayText: String {
        let f = DateFormatter()
        f.timeZone = row.city.timeZone
        f.dateFormat = "EEE"
        return f.string(from: row.localDate)
    }

    var body: some View {
        HStack(spacing: 16) {
            FaceView(face: row.face, size: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(row.city.cityName)
                    .font(.headline)
                Text(row.city.regionName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(timeText)
                    .font(.title3.monospacedDigit().weight(.medium))
                HStack(spacing: 4) {
                    Text(weekdayText)
                    if !row.dayOffsetLabel.isEmpty {
                        Text(row.dayOffsetLabel)
                            .foregroundStyle(.orange)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.city.cityName), \(timeText), \(row.face.accessibilityLabel)\(row.dayOffsetLabel.isEmpty ? "" : ", \(row.dayOffsetLabel)")")
    }
}
