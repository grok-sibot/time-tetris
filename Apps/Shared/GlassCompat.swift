import SwiftUI

extension View {
    /// Liquid Glass / material **behind** content.
    ///
    /// Apply glass as a background, not via `content.glassEffect`, so child
    /// text/emoji are not forced through vibrancy (which blanks color emoji
    /// and can soften type).
    ///
    /// Avoid wrapping a single glass card in `GlassEffectContainer` — that
    /// container expands sampling over the subtree and can frost labels into
    /// an illegible blur (seen on the meeting-time dial). Use the container
    /// only when morphing *multiple* sibling glass pieces together.
    func timeTetrisGlass() -> some View {
        timeTetrisGlass(in: Capsule())
    }

    @ViewBuilder
    func timeTetrisGlass<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *) {
            self.background {
                shape
                    .fill(.clear)
                    .glassEffect(in: shape)
            }
        } else {
            self.background(.ultraThinMaterial, in: shape)
        }
    }

    @ViewBuilder
    func timeTetrisGlassButton() -> some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}
