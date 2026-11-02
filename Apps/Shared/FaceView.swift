import SwiftUI
import TimeTetrisCore

/// Renders the comfort-face emoji in a way that survives Liquid Glass.
///
/// Color emoji drawn as ordinary `Text` **inside** `.glassEffect` content are
/// run through vibrancy and disappear. We keep faces outside vibrancy (glass is
/// only a background — see `timeTetrisGlass`) and flatten the glyph so compositing
/// cannot strip the color bitmap.
struct FaceView: View {
    let face: TimeFace
    var size: CGFloat = 28

    var body: some View {
        Text(verbatim: face.emoji)
            .font(.system(size: size))
            .lineLimit(1)
            .minimumScaleFactor(1)
            .allowsTightening(false)
            // Flatten to a bitmap before ancestor materials/glass composite.
            .drawingGroup(opaque: false)
            .accessibilityLabel(face.accessibilityLabel)
            .accessibilityAddTraits(.isImage)
    }
}
