import Foundation
import SwiftUI
#if os(macOS)
import AppKit
#endif
#if canImport(AVFoundation) && !os(watchOS)
import AVFoundation
#endif

@MainActor
enum TimeTetrisFeedback {
    #if canImport(AVFoundation) && !os(watchOS)
    private static var player: AVAudioPlayer?
    #endif

    static func prepareClickSound() {
        #if canImport(AVFoundation) && !os(watchOS)
        guard player == nil else { return }
        if let url = Bundle.main.url(forResource: "click", withExtension: "wav") {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.volume = 0.35
        }
        #endif
    }

    static func playDetent(soundEnabled: Bool) {
        #if os(macOS)
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        #endif
        #if canImport(AVFoundation) && !os(watchOS)
        guard soundEnabled else { return }
        prepareClickSound()
        player?.currentTime = 0
        player?.play()
        #endif
    }
}

struct DetentFeedbackModifier: ViewModifier {
    let tick: Int
    let soundEnabled: Bool

    func body(content: Content) -> some View {
        content
            #if os(iOS) || os(watchOS)
            .sensoryFeedback(.selection, trigger: tick)
            #endif
            .onChange(of: tick) { _, _ in
                TimeTetrisFeedback.playDetent(soundEnabled: soundEnabled)
            }
    }
}

extension View {
    func timeTetrisDetentFeedback(tick: Int, soundEnabled: Bool) -> some View {
        modifier(DetentFeedbackModifier(tick: tick, soundEnabled: soundEnabled))
    }
}
