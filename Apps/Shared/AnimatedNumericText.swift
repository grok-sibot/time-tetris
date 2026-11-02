import SwiftUI

/// Identity-stable numeric label that uses SwiftUI’s native digit flip.
///
/// Drive `value` with a monotonic numeric representation of the time
/// (e.g. minutes-from-midnight or `timeIntervalSinceReferenceDate`). Keep the
/// same `Text` identity (no `.id(...)`) so `.contentTransition(.numericText)`
/// can interpolate. Animation is attached to the text only — callers should
/// still bump detent haptics/sound outside `withAnimation`.
struct AnimatedNumericText: View {
    let text: String
    /// Numeric driver for `.numericText(value:)`.
    let value: Double
    var font: Font = .body
    var weight: Font.Weight? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(text)
            .font(resolvedFont)
            .monospacedDigit()
            .contentTransition(.numericText(value: value))
            .animation(reduceMotion ? nil : .snappy, value: value)
    }

    private var resolvedFont: Font {
        if let weight {
            return font.weight(weight)
        }
        return font
    }
}
