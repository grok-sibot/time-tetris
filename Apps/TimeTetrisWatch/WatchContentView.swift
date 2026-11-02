import SwiftUI
import SwiftData
import TimeTetrisCore

struct WatchContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedCity.sortIndex) private var saved: [SavedCity]
    @StateObject private var model = TimeTetrisViewModel()

    private var cities: [CityTimeZone] { saved.map(\.asCity) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    CrownTimeDial(
                        anchor: Binding(
                            get: { model.anchor },
                            set: { model.setAnchorStepped(from: $0) }
                        ),
                        selectedDate: model.selectedDate,
                        stepMinutes: model.stepMinutes,
                        onStep: { model.detentTick &+= 1 }
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                }

                Section("Cities") {
                    ForEach(model.rows(cities: cities)) { row in
                        HStack {
                            FaceView(face: row.face, size: 22)
                            VStack(alignment: .leading) {
                                Text(row.city.cityName)
                                    .font(.headline)
                                AnimatedNumericText(
                                    text: timeString(row),
                                    value: floor(row.localDate.timeIntervalSinceReferenceDate / 60.0),
                                    font: .caption
                                )
                                .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityLabel("\(row.city.cityName), \(timeString(row)), \(row.face.accessibilityLabel)")
                    }
                }

                if !model.bestHours(cities: cities).isEmpty {
                    Section("Best") {
                        ForEach(model.bestHours(cities: cities), id: \.self) { hour in
                            Button(String(format: "%02d:00", hour)) {
                                model.applyHour(hour)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Time Tetris")
            .timeTetrisDetentFeedback(tick: model.detentTick, soundEnabled: model.soundEnabled)
            .onAppear { seedDefaultsIfNeeded() }
        }
    }

    private func timeString(_ row: CityLocalTime) -> String {
        let f = DateFormatter()
        f.timeZone = row.city.timeZone
        f.dateFormat = "HH:mm"
        let offset = row.dayOffsetLabel.isEmpty ? "" : " \(row.dayOffsetLabel)"
        return f.string(from: row.localDate) + offset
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
}
