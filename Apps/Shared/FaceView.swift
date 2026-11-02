import SwiftUI
import TimeTetrisCore

/// Color-emoji comfort face.
///
/// Rendered as a plain `Text(verbatim:)` with the system UI font only.
/// Do **not** apply `.drawingGroup`, `.fontDesign(.rounded/.monospaced)`,
/// `.monospacedDigit()`, `.foregroundStyle` tints, or put the glyph inside
/// `.glassEffect` content — those paths drop emoji fallbacks and show up as
/// “?” / tofu boxes on some simulators (notably iPad).
struct FaceView: View {
    let face: TimeFace
    var size: CGFloat = 28

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(verbatim: face.emoji)
            .font(.system(size: size))
            .lineLimit(1)
            .minimumScaleFactor(1)
            .allowsTightening(false)
            // Subtle cross-fade when the face changes with the dial; never
            // share numericText / monospacedDigit with the time labels.
            .contentTransition(.opacity)
            .animation(reduceMotion ? nil : .snappy, value: face)
            .accessibilityLabel(face.accessibilityLabel)
            .accessibilityAddTraits(.isImage)
    }
}
