import SwiftUI
import TimeTetrisCore
#if canImport(UIKit)
import UIKit
#endif

/// Color-emoji comfort face.
///
/// On a device this is plain `Text(verbatim:)` in the system font. Do **not**
/// apply `.drawingGroup`, `.fontDesign(.rounded/.monospaced)`, `.monospacedDigit()`,
/// `.foregroundStyle` tints, or put the glyph inside `.glassEffect` content —
/// those paths drop the Apple Color Emoji fallback.
///
/// The iOS 26 simulator runtime does not install that fallback (only a partial
/// bitmap font), so SwiftUI draws a missing-glyph box. Simulator builds use
/// the rendered faces in `FaceEmoji/` instead, which is what App Store
/// screenshots need.
struct FaceView: View {
    let face: TimeFace
    var size: CGFloat = 28

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        glyph
            .accessibilityLabel(face.accessibilityLabel)
            .accessibilityAddTraits(.isImage)
    }

    @ViewBuilder
    private var glyph: some View {
        #if targetEnvironment(simulator)
        simulatorGlyph
        #else
        Text(verbatim: face.emoji)
            .font(.system(size: size))
            .lineLimit(1)
            .minimumScaleFactor(1)
            .allowsTightening(false)
            // Subtle cross-fade when the face changes with the dial; never
            // share numericText / monospacedDigit with the time labels.
            .contentTransition(.opacity)
            .animation(reduceMotion ? nil : .snappy, value: face)
        #endif
    }

    #if targetEnvironment(simulator)
    private var simulatorGlyph: some View {
        // Loose bundle files are invisible to Image("name") once an asset
        // catalog exists. Load the catalog image, then the bundle PNG.
        let name = "FaceEmoji-\(face.rawValue)"
        let image: Image = {
            #if canImport(UIKit)
            if let uiImage = UIImage(named: name) {
                return Image(uiImage: uiImage)
            }
            #endif
            return Image(name)
        }()
        return image
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .antialiased(true)
            .scaledToFit()
            .frame(width: size, height: size)
            .alignmentGuide(.firstTextBaseline) { $0.height * 0.82 }
    }
    #endif
}

#Preview("All faces") {
    HStack(spacing: 12) {
        ForEach(TimeFace.allCases, id: \.self) { face in
            VStack(spacing: 4) {
                FaceView(face: face, size: 40)
                Text(face.accessibilityLabel).font(.caption2)
            }
        }
    }
    .padding()
}
