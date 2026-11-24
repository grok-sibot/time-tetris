import SwiftUI

/// The seven classic tetrominoes, drawn in the Time Tetris logo style:
/// slightly rounded square cells, solid colour, and a small gap
/// (rx 40 and a 16 pt gap on a 176 pt cell in Design/AppIcon).
enum TetrominoShape: String, CaseIterable, Identifiable, Sendable {
    case i, o, t, s, z, j, l

    var id: String { rawValue }

    /// Cycle I, O, T, S, Z, J, L by list order (sortIndex).
    static func cycling(_ index: Int) -> TetrominoShape {
        let count = allCases.count
        return allCases[(index % count + count) % count]
    }

    struct Cell: Hashable, Identifiable, Sendable {
        var x: Int
        var y: Int
        var id: String { "\(x),\(y)" }
    }

    /// Cells with the origin at the top-left, y downward.
    var cells: [Cell] {
        switch self {
        case .i: [Cell(x: 0, y: 0), Cell(x: 1, y: 0), Cell(x: 2, y: 0), Cell(x: 3, y: 0)]
        case .o: [Cell(x: 0, y: 0), Cell(x: 1, y: 0), Cell(x: 0, y: 1), Cell(x: 1, y: 1)]
        case .t: [Cell(x: 1, y: 0), Cell(x: 0, y: 1), Cell(x: 1, y: 1), Cell(x: 2, y: 1)]
        case .s: [Cell(x: 1, y: 0), Cell(x: 2, y: 0), Cell(x: 0, y: 1), Cell(x: 1, y: 1)]
        case .z: [Cell(x: 0, y: 0), Cell(x: 1, y: 0), Cell(x: 1, y: 1), Cell(x: 2, y: 1)]
        case .j: [Cell(x: 0, y: 0), Cell(x: 0, y: 1), Cell(x: 1, y: 1), Cell(x: 2, y: 1)]
        case .l: [Cell(x: 2, y: 0), Cell(x: 0, y: 1), Cell(x: 1, y: 1), Cell(x: 2, y: 1)]
        }
    }

    var gridWidth: Int { (cells.map(\.x).max() ?? 0) + 1 }
    var gridHeight: Int { (cells.map(\.y).max() ?? 0) + 1 }

    /// Bottom-align the piece on a board of `rows` so mixed shapes share a floor.
    func cells(bottomAlignedInRows rows: Int) -> [Cell] {
        let shiftY = max(0, rows - gridHeight)
        return cells.map { Cell(x: $0.x, y: $0.y + shiftY) }
    }
}

enum TetrominoStyle {
    /// Logo: rx 40 on a 176 cell.
    static let cornerRatio: CGFloat = 40.0 / 176.0
    /// Logo: 16 px gap between 176 cells (x = 232, then 424).
    static let gapRatio: CGFloat = 16.0 / 176.0
    /// Logo red from Design/AppIcon/2-overlap.svg.
    static let logoRed = Color(red: 1, green: 26.0 / 255.0, blue: 26.0 / 255.0)

    /// Greyscale tones that stay readable on the #0a0a0a logo background.
    private static let greys: [CGFloat] = [0.92, 0.80, 0.68, 0.86, 0.74, 0.60, 0.84]

    static func grey(at index: Int) -> Color {
        let count = greys.count
        let i = (index % count + count) % count
        return Color(white: greys[i])
    }

    static func cornerRadius(for cellSize: CGFloat) -> CGFloat {
        cellSize * cornerRatio
    }

    static func gap(for cellSize: CGFloat) -> CGFloat {
        max(1, (cellSize * gapRatio).rounded())
    }

    static func boardSize(columns: Int, rows: Int, cellSize: CGFloat) -> CGSize {
        let gap = gap(for: cellSize)
        return CGSize(
            width: CGFloat(columns) * cellSize + CGFloat(max(0, columns - 1)) * gap,
            height: CGFloat(rows) * cellSize + CGFloat(max(0, rows - 1)) * gap
        )
    }
}

/// A single logo-style cell — also the red cube used as the time-dial thumb.
struct TetrominoCellView: View {
    var size: CGFloat
    var color: Color
    var cornerRadius: CGFloat? = nil

    var body: some View {
        RoundedRectangle(
            cornerRadius: cornerRadius ?? TetrominoStyle.cornerRadius(for: size),
            style: .continuous
        )
        .fill(color)
        .frame(width: size, height: size)
    }
}

/// A tetromino made of logo-style cells. Optional per-cell matched geometry
/// IDs let the logo “line clear” gather every city’s blocks into one row.
struct TetrominoView: View {
    let shape: TetrominoShape
    var cellSize: CGFloat = 10
    var color: Color = .white
    var cornerRadius: CGFloat? = nil
    var cellNamespace: Namespace.ID? = nil
    var cellIDPrefix: String = ""
    var isSource: Bool = true
    /// A consistent 4×2 footprint so city-row pieces share a width.
    var reservedColumns: Int = 4
    var reservedRows: Int = 2

    private var radius: CGFloat { cornerRadius ?? TetrominoStyle.cornerRadius(for: cellSize) }
    private var gap: CGFloat { TetrominoStyle.gap(for: cellSize) }

    private var placed: [TetrominoShape.Cell] {
        shape.cells(bottomAlignedInRows: reservedRows)
    }

    var body: some View {
        let size = TetrominoStyle.boardSize(
            columns: reservedColumns,
            rows: reservedRows,
            cellSize: cellSize
        )
        ZStack(alignment: .topLeading) {
            ForEach(placed) { cell in
                cellView(cell)
                    .offset(
                        x: CGFloat(cell.x) * (cellSize + gap),
                        y: CGFloat(cell.y) * (cellSize + gap)
                    )
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func cellView(_ cell: TetrominoShape.Cell) -> some View {
        let cube = TetrominoCellView(size: cellSize, color: color, cornerRadius: radius)
        if let ns = cellNamespace {
            cube.matchedGeometryEffect(
                id: Self.cellID(prefix: cellIDPrefix, cell: cell),
                in: ns,
                isSource: isSource
            )
        } else {
            cube
        }
    }

    static func cellID(prefix: String, cell: TetrominoShape.Cell) -> String {
        "\(prefix)#\(cell.x),\(cell.y)"
    }
}

#Preview("All shapes") {
    VStack(alignment: .leading, spacing: 16) {
        Text("Logo-style tetrominoes")
            .font(.headline)
            .foregroundStyle(.white)
        ForEach(Array(TetrominoShape.allCases.enumerated()), id: \.element) { index, shape in
            HStack(spacing: 16) {
                TetrominoView(shape: shape, cellSize: 22, color: TetrominoStyle.grey(at: index))
                Text(shape.rawValue.uppercased())
                    .font(.title3.monospaced())
                    .foregroundStyle(.gray)
                TetrominoView(shape: shape, cellSize: 22, color: TetrominoStyle.logoRed)
            }
        }
        HStack(spacing: 12) {
            Text("Dial thumb")
                .foregroundStyle(.white)
            TetrominoCellView(size: 28, color: TetrominoStyle.logoRed)
                .shadow(color: TetrominoStyle.logoRed.opacity(0.4), radius: 6, y: 2)
        }
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(Color(white: 10.0 / 255.0))
    .preferredColorScheme(.dark)
}
