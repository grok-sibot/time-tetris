import SwiftUI
import TimeTetrisCore

/// Dial colours. Good / Meh stay the mockup sage and tan; Asleep, outline,
/// thumb and labels follow the system light/dark appearance.
enum DialChrome {
    static let good = Color(red: 156 / 255, green: 181 / 255, blue: 159 / 255)
    static let meh = Color(red: 185 / 255, green: 166 / 255, blue: 130 / 255)
    static var asleep: Color { Color.secondary.opacity(0.28) }
    static var thumb: Color { Color.primary }
    static var outline: Color { Color.primary }
    static var trackEmpty: Color { Color.secondary.opacity(0.35) }
    static var label: Color { Color.secondary }
    static var localLabel: Color { Color.primary }
}

extension ComfortCategory {
    var heatmapColor: Color {
        switch self {
        case .good: DialChrome.good
        case .meh: DialChrome.meh
        case .asleep: DialChrome.asleep
        }
    }
}

/// Static 24-hour comfort grid. Equatable so scrubbing the dial does not redraw cells.
struct ComfortHeatmapGrid: View, Equatable {
    let rows: [ComfortHeatmapRow]
    var cellSize: CGFloat
    var gap: CGFloat
    /// Included in Equatable so the Canvas redraws when the appearance changes.
    var colorScheme: ColorScheme

    var body: some View {
        Canvas { context, _ in
            for (rowIndex, row) in rows.enumerated() {
                for (column, category) in row.categories.enumerated() {
                    let x = CGFloat(column) * (cellSize + gap)
                    let y = CGFloat(rowIndex) * (cellSize + gap)
                    let rect = CGRect(x: x, y: y, width: cellSize, height: cellSize)
                    let radius = TetrominoStyle.cornerRadius(for: cellSize)
                    let path = RoundedRectangle(cornerRadius: radius, style: .continuous).path(in: rect)
                    context.fill(path, with: .color(category.heatmapColor))
                }
            }
        }
        .frame(
            width: Self.gridWidth(cellSize: cellSize, gap: gap),
            height: Self.gridHeight(rowCount: rows.count, cellSize: cellSize, gap: gap)
        )
        .accessibilityHidden(true)
    }

    static func gridWidth(cellSize: CGFloat, gap: CGFloat, hours: Int = 24) -> CGFloat {
        CGFloat(hours) * cellSize + CGFloat(max(0, hours - 1)) * gap
    }

    static func gridHeight(rowCount: Int, cellSize: CGFloat, gap: CGFloat) -> CGFloat {
        guard rowCount > 0 else { return 0 }
        return CGFloat(rowCount) * cellSize + CGFloat(rowCount - 1) * gap
    }
}

/// White rounded-rect playhead around the hour column that contains the selected time.
struct ComfortHeatmapOutline: View {
    let rowCount: Int
    let selectedHour: Int
    var cellSize: CGFloat
    var gap: CGFloat
    var lineWidth: CGFloat = 1.5

    var body: some View {
        let padding: CGFloat = 2
        let hour = min(max(selectedHour, 0), 23)
        let x = CGFloat(hour) * (cellSize + gap) - padding
        let y: CGFloat = -padding
        let width = cellSize + padding * 2
        let height = ComfortHeatmapGrid.gridHeight(rowCount: rowCount, cellSize: cellSize, gap: gap) + padding * 2
        RoundedRectangle(cornerRadius: TetrominoStyle.cornerRadius(for: cellSize) + padding, style: .continuous)
            .strokeBorder(DialChrome.outline, lineWidth: lineWidth)
            .frame(width: width, height: height)
            .offset(x: x, y: y)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

struct ComfortHeatmapLegend: View {
    var body: some View {
        HStack(spacing: 14) {
            legendItem(.good, title: "Good")
            legendItem(.meh, title: "Meh")
            legendItem(.asleep, title: "Asleep")
            Spacer(minLength: 0)
        }
    }

    private func legendItem(_ category: ComfortCategory, title: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: TetrominoStyle.cornerRadius(for: 8), style: .continuous)
                .fill(category.heatmapColor)
                .frame(width: 8, height: 8)
            Text(title)
                .font(.caption)
                .foregroundStyle(DialChrome.label)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
    }
}
