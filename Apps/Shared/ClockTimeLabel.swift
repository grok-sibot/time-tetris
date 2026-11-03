import SwiftUI
import TimeTetrisCore

/// Digits flip with `numericText` / `monospacedDigit`; am/pm is a smaller trailing suffix.
struct ClockTimeLabel: View {
    let formatted: FormattedClockTime
    /// Minutes-based driver for digit transitions.
    let value: Double
    var digitFont: Font = .body
    var digitWeight: Font.Weight? = nil
    var periodFont: Font = .caption
    var periodWeight: Font.Weight? = .medium

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            AnimatedNumericText(
                text: formatted.digits,
                value: value,
                font: digitFont,
                weight: digitWeight
            )
            if let period = formatted.period {
                Text(period)
                    .font(resolvedPeriodFont)
                    .foregroundStyle(.secondary)
                    .textCase(.lowercase)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(formatted.display)
    }

    private var resolvedPeriodFont: Font {
        if let periodWeight {
            return periodFont.weight(periodWeight)
        }
        return periodFont
    }
}
