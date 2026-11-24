#if os(iOS) || os(macOS)
import SwiftUI
import TimeTetrisCore

/// Overlay launched from the toolbar logo: city tetrominoes gather into a
/// completed line, then an invitation to share the meeting times appears.
///
/// Dismiss by tapping the dimmed background or Close. Reduce Motion skips
/// the flight and shows the finished line plus the share card immediately.
struct LineClearShareView: View {
    let rows: [CityLocalTime]
    let shareText: String
    var namespace: Namespace.ID
    var reduceMotion: Bool
    var soundEnabled: Bool
    var onDismiss: () -> Void

    @State private var showShare = false
    @State private var landed = false
    @State private var sequence: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black.opacity(0.78)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
                .accessibilityLabel("Dismiss")

            VStack(spacing: 28) {
                packedLines
                    .padding(.horizontal, 24)
                    // Pieces live only in this overlay now (city rows no longer
                    // host tetrominoes), so they fall into place here.
                    .offset(y: landed ? 0 : -36)
                    .opacity(landed ? 1 : 0)
                    .scaleEffect(landed ? 1.0 : 0.97)
                    .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.82), value: landed)

                if showShare {
                    shareCard
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.vertical, 24)
        }
        #if os(iOS)
        .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.9), trigger: landed)
        #endif
        .onAppear { runSequence() }
        .onDisappear { sequence?.cancel() }
        .accessibilityAddTraits(.isModal)
    }

    private var packedCells: [(id: String, color: Color)] {
        rows.enumerated().flatMap { index, row in
            let shape = TetrominoShape.cycling(index)
            let color = TetrominoStyle.grey(at: index)
            return shape.cells(bottomAlignedInRows: 2).map { cell in
                (TetrominoView.cellID(prefix: row.city.timeZoneIdentifier, cell: cell), color)
            }
        }
    }

    private var packedLines: some View {
        let cells = packedCells
        let cellSize: CGFloat = 20
        let gap = TetrominoStyle.gap(for: cellSize)
        // Pack like a Tetris line — at most 10 cells across.
        let perLine = 10
        let lines = stride(from: 0, to: cells.count, by: perLine).map { start in
            Array(cells[start..<min(start + perLine, cells.count)])
        }
        return VStack(spacing: gap) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                HStack(spacing: gap) {
                    ForEach(line, id: \.id) { cell in
                        TetrominoCellView(size: cellSize, color: cell.color)
                            .matchedGeometryEffect(id: cell.id, in: namespace, isSource: false)
                            .shadow(
                                color: landed ? Color.white.opacity(0.18) : .clear,
                                radius: landed ? 6 : 0
                            )
                    }
                }
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private var shareCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Share meeting times")
                .font(.headline)
            if !shareText.isEmpty {
                Text(shareText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            ShareLink(item: shareText) {
                Label("Share meeting times", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .disabled(shareText.isEmpty)
            .timeTetrisGlassButton()
            Button("Close", role: .cancel, action: onDismiss)
                .frame(maxWidth: .infinity)
        }
        .padding(20)
        .frame(maxWidth: 400)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 24)
    }

    private func runSequence() {
        if reduceMotion {
            landed = true
            showShare = true
            TimeTetrisFeedback.playDetent(soundEnabled: soundEnabled)
            return
        }
        sequence?.cancel()
        sequence = Task { @MainActor in
            // Parent already animated the matched-geometry flight in.
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            landed = true
            TimeTetrisFeedback.playDetent(soundEnabled: soundEnabled)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                showShare = true
            }
        }
    }
}
#endif
