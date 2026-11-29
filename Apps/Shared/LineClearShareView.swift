#if os(iOS) || os(macOS)
import SwiftUI
import TimeTetrisCore

/// Overlay launched from the toolbar logo. The app-icon mark plays: the red
/// block eases down into the gap, clicks in with a flash, then the share card
/// appears. Dismiss by tapping the dimmed background or Close.
///
/// Reduce Motion shows the settled mark and the share card immediately.
struct LineClearShareView: View {
    let shareText: String
    var reduceMotion: Bool
    var soundEnabled: Bool
    var onDismiss: () -> Void

    @State private var showShare = false
    @State private var dropped = false
    @State private var clickScale: CGFloat = 1
    @State private var glow: CGFloat = 0
    @State private var clickTick = 0
    @State private var sequence: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black.opacity(0.78)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)
                .accessibilityLabel("Dismiss")

            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: 36) {
                        AppIconDropMark(
                            dropped: reduceMotion || dropped,
                            clickScale: clickScale,
                            glow: glow
                        )
                        .animation(reduceMotion ? nil : .easeIn(duration: DropTiming.fall), value: dropped)

                        if showShare {
                            shareCard
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .padding(.vertical, 28)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #if os(iOS)
        .sensoryFeedback(.impact(flexibility: .rigid, intensity: 1), trigger: clickTick)
        #endif
        .onAppear { runSequence() }
        .onDisappear { sequence?.cancel() }
        .accessibilityAddTraits(.isModal)
    }

    private var shareCard: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Share meeting times")
                .font(.title3.weight(.semibold))
            if !shareText.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(shareLines.enumerated()), id: \.offset) { index, line in
                        shareLine(line, isTitle: index == 0)
                    }
                }
                .textSelection(.enabled)
            }
            ShareLink(item: shareText) {
                Label("Share meeting times", systemImage: "square.and.arrow.up")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .disabled(shareText.isEmpty)
            .timeTetrisGlassButton()
            Button("Close", role: .cancel, action: onDismiss)
                .font(.body)
                .frame(maxWidth: .infinity)
        }
        .padding(24)
        .frame(maxWidth: 440)
        .timeTetrisGlass(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 24)
    }

    private var shareLines: [String] {
        shareText.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
    }

    /// City lines lead with an emoji. Wrapped lines stay in the text column
    /// so they don't slide back under that emoji.
    @ViewBuilder
    private func shareLine(_ line: String, isTitle: Bool) -> some View {
        if isTitle {
            Text(line)
                .font(.headline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } else if let split = emojiPrefix(in: line) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let face = TimeFace.allCases.first(where: { $0.emoji == split.emoji }) {
                    FaceView(face: face, size: 22)
                } else {
                    Text(split.emoji)
                        .font(.body)
                }
                Text(split.body)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
        } else {
            Text(line)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func emojiPrefix(in line: String) -> (emoji: String, body: String)? {
        guard let first = line.first,
              first.unicodeScalars.contains(where: { $0.properties.isEmoji }),
              line.dropFirst().first == " " else { return nil }
        return (String(first), String(line.dropFirst(2)))
    }

    private func runSequence() {
        if reduceMotion {
            showShare = true
            TimeTetrisFeedback.playDetent(soundEnabled: soundEnabled)
            return
        }
        sequence?.cancel()
        sequence = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            guard !Task.isCancelled else { return }
            dropped = true
            try? await Task.sleep(for: .milliseconds(DropTiming.fallMilliseconds))
            guard !Task.isCancelled else { return }
            click()
            try? await Task.sleep(for: .milliseconds(280))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
                showShare = true
            }
        }
    }

    private func click() {
        clickTick += 1
        TimeTetrisFeedback.playDetent(soundEnabled: soundEnabled)
        withAnimation(.easeOut(duration: 0.05)) {
            clickScale = 0.86
            glow = 1
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(50))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.28, dampingFraction: 0.46)) {
                clickScale = 1
            }
            withAnimation(.easeOut(duration: 0.48)) {
                glow = 0
            }
        }
    }
}

private enum DropTiming {
    /// Ease-in fall, matched to the `.easeIn` on the mark.
    static let fall: TimeInterval = 0.52
    static let fallMilliseconds: Int = 520
}

/// App-icon mark from Design/AppIcon: two white rows with a centre gap,
/// and the Roadster-red block that drops into that gap.
///
/// Icon pixels (1024 canvas, 176 cell, 16 gap): whites at y 448 and 640,
/// red starts at y 208 and lands at y 448. That fall is 240 / 192 of a row.
private struct AppIconDropMark: View {
    var dropped: Bool
    var clickScale: CGFloat
    var glow: CGFloat
    var cellSize: CGFloat = 58

    private var gap: CGFloat { TetrominoStyle.gap(for: cellSize) }
    private var pitch: CGFloat { cellSize + gap }
    /// Red block travel in `2-overlap.svg`: 240 px over a 192 px row pitch.
    private var dropDistance: CGFloat { pitch * 240 / 192 }
    private var radius: CGFloat { TetrominoStyle.cornerRadius(for: cellSize) }

    /// Top row has a hole in the centre. Bottom row is full. y grows downward.
    private let whiteCells: [(x: Int, y: Int)] = [
        (0, 0), (2, 0),
        (0, 1), (1, 1), (2, 1)
    ]

    var body: some View {
        let board = TetrominoStyle.boardSize(columns: 3, rows: 2, cellSize: cellSize)
        let inset: CGFloat = 22
        ZStack(alignment: .topLeading) {
            ForEach(Array(whiteCells.enumerated()), id: \.offset) { _, cell in
                TetrominoCellView(size: cellSize, color: .white)
                    .offset(x: CGFloat(cell.x) * pitch, y: CGFloat(cell.y) * pitch)
            }
            redBlock
                .offset(x: pitch, y: dropped ? 0 : -dropDistance)
        }
        .frame(width: board.width, height: board.height, alignment: .topLeading)
        .padding(inset)
        .background {
            RoundedRectangle(cornerRadius: (board.width + inset * 2) * 0.22, style: .continuous)
                .fill(Color(white: 0.039))
        }
        .padding(.top, dropDistance)
        .frame(width: board.width + inset * 2, height: board.height + inset * 2 + dropDistance)
        .accessibilityHidden(true)
    }

    private var redBlock: some View {
        ZStack {
            // Radial gradient, not a blur: blur's layout size is unbounded on
            // macOS and was stretching the window.
            Circle()
                .fill(
                    RadialGradient(
                        colors: [TetrominoStyle.logoRed.opacity(0.95), .clear],
                        center: .center,
                        startRadius: cellSize * 0.2,
                        endRadius: cellSize * 1.5
                    )
                )
                .frame(width: cellSize * 3, height: cellSize * 3)
                .opacity(glow)
            TetrominoCellView(size: cellSize, color: TetrominoStyle.logoRed)
                .scaleEffect(clickScale)
                .brightness(glow * 0.35)
                .overlay {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(Color.white)
                        .opacity(glow * 0.9)
                }
        }
        .frame(width: cellSize, height: cellSize)
    }
}
#endif
