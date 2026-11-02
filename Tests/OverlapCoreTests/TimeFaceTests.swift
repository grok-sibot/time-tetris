import Testing
import Foundation
@testable import OverlapCore

@Suite("TimeFaceEvaluator")
struct TimeFaceTests {
    @Test("Default thresholds: smiling 8–17, neutral edges, frowning night")
    func defaultThresholds() {
        #expect(TimeFaceEvaluator.face(forHour: 8) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 12) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 17) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 18) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 7) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 20) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 21) == .frowning)
        #expect(TimeFaceEvaluator.face(forHour: 0) == .frowning)
        #expect(TimeFaceEvaluator.face(forHour: 6) == .frowning)
        #expect(TimeFaceEvaluator.face(forHour: 23) == .frowning)
    }

    @Test("Custom thresholds are respected")
    func customThresholds() {
        let t = ComfortThresholds(goodStartHour: 9, goodEndHour: 17, okayStartHour: 8, okayEndHour: 20)
        #expect(TimeFaceEvaluator.face(forHour: 8, thresholds: t) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 9, thresholds: t) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 16, thresholds: t) == .smiling)
        #expect(TimeFaceEvaluator.face(forHour: 17, thresholds: t) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 19, thresholds: t) == .neutral)
        #expect(TimeFaceEvaluator.face(forHour: 20, thresholds: t) == .frowning)
    }

    @Test("Hour wraps modulo 24")
    func hourWrap() {
        #expect(TimeFaceEvaluator.face(forHour: 24) == TimeFaceEvaluator.face(forHour: 0))
        #expect(TimeFaceEvaluator.face(forHour: -1) == TimeFaceEvaluator.face(forHour: 23))
    }
}
