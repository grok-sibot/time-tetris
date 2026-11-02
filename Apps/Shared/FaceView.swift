import SwiftUI
import OverlapCore

struct FaceView: View {
    let face: TimeFace
    var size: CGFloat = 28

    private var emoji: String {
        switch face {
        case .smiling: return "😊"
        case .neutral: return "😐"
        case .frowning: return "😞"
        }
    }

    private var tint: Color {
        switch face {
        case .smiling: return .green
        case .neutral: return .orange
        case .frowning: return .red.opacity(0.85)
        }
    }

    var body: some View {
        Text(emoji)
            .font(.system(size: size))
            .accessibilityLabel(face.accessibilityLabel)
            .shadow(color: tint.opacity(0.35), radius: 4, y: 1)
    }
}
