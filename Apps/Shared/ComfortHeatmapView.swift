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

/// Rounded-rect playhead around the hour column that contains the selected time.
struct ComfortHeatmapOutline: View {
    let rowCount: Int
    let selectedHour: Int
    var cellSize: CGFloat
    var gap: CGFloat
    var lineWidth: CGFloat = 3

    var body: some View {
        let metrics = HourColumnFrame.metrics(
            selectedHour: selectedHour,
            rowCount: rowCount,
            cellSize: cellSize,
            gap: gap
        )
        RoundedRectangle(cornerRadius: metrics.cornerRadius, style: .continuous)
            .strokeBorder(DialChrome.outline, lineWidth: lineWidth)
            .frame(width: metrics.width, height: metrics.height)
            .offset(x: metrics.x, y: metrics.y)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

enum ComfortGridSpace {
    static let name = "comfortGrid"
}

/// Layout of the selected-hour column, shared by the stroke and its drag target.
struct HourColumnFrame {
    var x: CGFloat
    var y: CGFloat
    var width: CGFloat
    var height: CGFloat
    var cornerRadius: CGFloat

    static let padding: CGFloat = 2

    static func metrics(selectedHour: Int, rowCount: Int, cellSize: CGFloat, gap: CGFloat) -> HourColumnFrame {
        let hour = min(max(selectedHour, 0), 23)
        return HourColumnFrame(
            x: CGFloat(hour) * (cellSize + gap) - padding,
            y: -padding,
            width: cellSize + padding * 2,
            height: ComfortHeatmapGrid.gridHeight(rowCount: rowCount, cellSize: cellSize, gap: gap) + padding * 2,
            cornerRadius: TetrominoStyle.cornerRadius(for: cellSize) + padding
        )
    }

    func contains(_ point: CGPoint) -> Bool {
        CGRect(x: x, y: y, width: width, height: height).contains(point)
    }
}

/// Hit shape for the selected column. While a drag is active the shape grows to
/// the full grid so the gesture keeps tracking after the column moves.
struct HourColumnHitShape: Shape {
    var frame: HourColumnFrame
    var tracking: Bool

    func path(in rect: CGRect) -> Path {
        if tracking {
            return Rectangle().path(in: rect)
        }
        let column = CGRect(
            x: rect.minX + frame.x,
            y: rect.minY + frame.y,
            width: frame.width,
            height: frame.height
        )
        return RoundedRectangle(cornerRadius: frame.cornerRadius, style: .continuous).path(in: column)
    }
}
