import SwiftUI

extension View {
    /// Liquid Glass when available; material fallback on older SDKs / previews.
    func overlapGlass() -> some View {
        overlapGlass(in: Capsule())
    }

    @ViewBuilder
    func overlapGlass<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *) {
            self.glassEffect(in: shape)
        } else {
            self.background(.ultraThinMaterial, in: shape)
        }
    }

    @ViewBuilder
    func overlapGlassButton() -> some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}

struct OverlapGlassContainer<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, *) {
            GlassEffectContainer { content() }
        } else {
            content()
        }
    }
}
