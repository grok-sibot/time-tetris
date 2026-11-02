import SwiftUI

struct BestTimesView: View {
    let hours: [Int]
    var onSelect: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Best times", systemImage: "sparkles")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            if hours.isEmpty {
                Text("No hour where everyone is at least smiling. Try fewer cities or adjust comfort hours.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(hours, id: \.self) { hour in
                            Button {
                                onSelect(hour)
                            } label: {
                                Text(String(format: "%02d:00", hour))
                                    .font(.subheadline.monospacedDigit().weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                            }
                            .timeTetrisGlassButton()
                            .accessibilityLabel("Best time \(hour) hundred hours")
                        }
                    }
                }
            }
        }
        .padding(14)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
