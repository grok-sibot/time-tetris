import Testing
import Foundation
@testable import TimeTetrisCore

@Suite("TimeFaceEvaluator")
struct TimeFaceTests {
    @Test("Default graded scale from ideal through skull")
    func defaultThresholds() {
        // Ideal core 10–15
        #expect(TimeFaceEvaluator.face(forHour: 10) == .heartEyes)
        #expect(TimeFaceEvaluator.face(forHour: 12) == .heartEyes)
        #expect(TimeFaceEvaluator.face(forHour: 15) == .heartEyes)
        // Good work hours outside ideal
        #expect(TimeFaceEvaluator.face(forHour: 8) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 9) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 16) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 17) == .smiling)
        // Okay edges
        #expect(TimeFaceEvaluator.face(forHour: 7) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 18) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 20) == .neutral)
        // Yawn shoulders
        #expect(TimeFaceEvaluator.face(forHour: 5) == .yawning)
        #expect(TimeFaceEvaluator.face(forHour: 6) == .yawning)
        #expect(TimeFaceEvaluator.face(forHour: 21) == .yawning)
        #expect(TimeFaceEvaluator.face(forHour: 22) == .yawning)
        // Skull deep night
        #expect(TimeFaceEvaluator.face(forHour: 1) == .skull)
        #expect(TimeFaceEvaluator.face(forHour: 4) == .skull)
        // Sleeping remainder
        #expect(TimeFaceEvaluator.face(forHour: 0) == .sleeping)
        #expect(TimeFaceEvaluator.face(forHour: 23) == .sleeping)
    }

    @Test("Custom thresholds are respected")
    func customThresholds() {
        let t = ComfortThresholds(
            idealStartHour: 11,
            idealEndHour: 15,
            goodStartHour: 9,
            goodEndHour: 17,
            okayStartHour: 8,
            okayEndHour: 20,
            skullStartHour: 2,
            skullEndHour: 4,
            yawnMorningStartHour: 4,
            yawnMorningEndHour: 8,
            yawnEveningStartHour: 20,
            yawnEveningEndHour: 23
        )
        #expect(TimeFaceEvaluator.face(forHour: 11, thresholds: t) == .heartEyes)
        #expect(TimeFaceEvaluator.face(forHour: 9, thresholds: t) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 16, thresholds: t) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 8, thresholds: t) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 19, thresholds: t) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 2, thresholds: t) == .skull)
        #expect(TimeFaceEvaluator.face(forHour: 4, thresholds: t) == .yawning)
        #expect(TimeFaceEvaluator.face(forHour: 20, thresholds: t) == .yawning)
        #expect(TimeFaceEvaluator.face(forHour: 0, thresholds: t) == .sleeping)
    }

    @Test("Hour wraps modulo 24")
    func hourWrap() {
        #expect(TimeFaceEvaluator.face(forHour: 24) == TimeFaceEvaluator.face(forHour: 0))
        #expect(TimeFaceEvaluator.face(forHour: -1) == TimeFaceEvaluator.face(forHour: 23))
    }

    @Test("Emoji glyphs are single valid grapheme clusters from scalar escapes")
    func emojiGlyphs() {
        let expectedScalars: [TimeFace: UInt32] = [
            .heartEyes: 0x1F60D,
            .smiling: 0x1F60A,
            .neutral: 0x1F610,
            .yawning: 0x1F971,
            .sleeping: 0x1F634,
            .skull: 0x1F480
        ]
        for face in TimeFace.allCases {
            let scalarValue = expectedScalars[face]!
            let fromScalar = String(UnicodeScalar(scalarValue)!)
            #expect(face.emoji == fromScalar)
            // One extended grapheme cluster (not broken surrogates / ZWJ chains).
            #expect(face.emoji.count == 1)
            #expect(Array(face.emoji.unicodeScalars).map(\.value) == [scalarValue])
            #expect(!face.accessibilityLabel.isEmpty)
        }
        #expect(TimeFace.heartEyes.emoji == "\u{1F60D}")
        #expect(TimeFace.smiling.emoji == "\u{1F60A}")
        #expect(TimeFace.neutral.emoji == "\u{1F610}")
        #expect(TimeFace.yawning.emoji == "\u{1F971}")
        #expect(TimeFace.sleeping.emoji == "\u{1F634}")
        #expect(TimeFace.skull.emoji == "\u{1F480}")
        #expect(TimeFace.heartEyes.emoji == "😍")
        #expect(TimeFace.smiling.emoji == "😊")
        #expect(TimeFace.neutral.emoji == "😐")
        #expect(TimeFace.yawning.emoji == "🥱")
        #expect(TimeFace.sleeping.emoji == "😴")
        #expect(TimeFace.skull.emoji == "💀")
    }

    @Test("Preferred meeting faces are heart-eyes and smiling")
    func preferredFaces() {
        #expect(TimeFace.heartEyes.isPreferredMeetingFace)
        #expect(TimeFace.smiling.isPreferredMeetingFace)
        #expect(!TimeFace.neutral.isPreferredMeetingFace)
        #expect(!TimeFace.yawning.isPreferredMeetingFace)
        #expect(!TimeFace.sleeping.isPreferredMeetingFace)
        #expect(!TimeFace.skull.isPreferredMeetingFace)
        #expect(TimeFace.heartEyes.score > TimeFace.smiling.score)
        #expect(TimeFace.smiling.score > TimeFace.neutral.score)
        #expect(TimeFace.skull.score == 0)
    }

    @Test("Legacy threshold JSON still decodes")
    func legacyThresholdDecode() throws {
        let json = """
        {"goodStartHour":9,"goodEndHour":17,"okayStartHour":8,"okayEndHour":20}
        """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(ComfortThresholds.self, from: json)
        #expect(decoded.goodStartHour == 9)
        #expect(decoded.idealStartHour == 10) // default filled in
        #expect(decoded.skullStartHour == 1)
    }
}
