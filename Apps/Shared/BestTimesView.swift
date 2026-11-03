import SwiftUI
import TimeTetrisCore

struct BestTimesView: View {
    let hours: [Int]
    var hourStyle: TimeHourStyle = .systemDefault()
    var onSelect: (Int) -> Void

    var body: some View {
        VStack(alignment: .center, spacing: 10) {
            Label("Best times", systemImage: "sparkles")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)

            if hours.isEmpty {
                Text("No hour where everyone is at least smiling. Try fewer cities or adjust comfort hours.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(hours, id: \.self) { hour in
                            let label = TimeTextFormatting.hourLabel(hour: hour, style: hourStyle)
                            Button {
                                onSelect(hour)
                            } label: {
                                Text(label.display)
                                    .font(.subheadline.monospacedDigit().weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                            }
                            .timeTetrisGlassButton()
                            .accessibilityLabel("Best time \(label.display)")
                        }
                    }
                    .containerRelativeFrame(.horizontal, alignment: .center)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(14)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
