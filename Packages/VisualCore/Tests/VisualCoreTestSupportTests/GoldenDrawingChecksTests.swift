// GoldenDrawingChecksTests — feature R03-G09-09 T-R03G0909-006 (agent H) (research D11, lift R2):
// `GoldenFrameSuite.drawingProblems(label:frame:state:)` on literal frames and states: a clean state gives no
// problem; a state with every deviation gives exactly the eight texts of Phase Prism's, Bessel Fountain's and Gradient
// Locksmith's identical bodies (Phase Prism 138-151), written out by hand byte for byte and in order; a nil
// celebration factor (Color Alchemy Spires' form) skips the celebration check. No clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// The literal frame of every test: level "pp-007" at tier 2, tick 0.
private let drawingFrame: GoldenFrame = GoldenFrame(key: "pp-007-t2", level: "pp-007", tier: 2, tick: 0, size: 64)

/// A state that matches `drawingFrame` in every check.
private func cleanState() -> GoldenDrawingState {
    GoldenDrawingState(sceneReason: nil, codeReason: nil, beat: 0, tier: 2, cluesOn: false, highlighted: false,
                       celebrationFactor: 1, hasCamera: false)
}

/// A state that deviates in every check; `celebration` is its celebration factor.
private func deviantState(celebration: Double?) -> GoldenDrawingState {
    GoldenDrawingState(sceneReason: "refused: empty scene", codeReason: "part 3 is not coded", beat: 7, tier: 1,
                       cluesOn: true, highlighted: true, celebrationFactor: celebration, hasCamera: true)
}

@Suite("GoldenFrameSuite.drawingProblems(label:frame:state:)")
struct GoldenDrawingChecksTests {
    @Test("a clean state gives no problem")
    func cleanStateHasNoProblem() {
        #expect(GoldenFrameSuite.drawingProblems(label: "pp-007 t2", frame: drawingFrame, state: cleanState()) == [])
        var nilCelebration: GoldenDrawingState = cleanState()
        nilCelebration.celebrationFactor = nil
        #expect(GoldenFrameSuite.drawingProblems(label: "pp-007 t2", frame: drawingFrame,
                                                 state: nilCelebration) == [])
    }

    @Test("every deviation gives the eight texts in order")
    func everyDeviationInOrder() {
        let problems: [String] = GoldenFrameSuite.drawingProblems(label: "pp-007 t2", frame: drawingFrame,
                                                                  state: deviantState(celebration: 1.5))
        let expected: [String] = [
            "pp-007 t2: scene refused: empty scene",
            "pp-007 t2: part 3 is not coded",
            "pp-007 t2: beat 7, not 0",
            "pp-007 t2: look tier 1",
            "pp-007 t2: the clues are on",
            "pp-007 t2: a part is highlighted",
            "pp-007 t2: celebration factor 1.5, not 1",
            "pp-007 t2: a camera overrides the framing",
        ]
        #expect(problems == expected)
    }

    @Test("a whole-number celebration factor prints as Swift prints a Double")
    func wholeNumberCelebration() {
        var state: GoldenDrawingState = cleanState()
        state.celebrationFactor = 2
        #expect(GoldenFrameSuite.drawingProblems(label: "hero", frame: drawingFrame, state: state)
                == ["hero: celebration factor 2.0, not 1"])
    }

    @Test("a nil celebration factor skips the celebration check")
    func nilCelebrationSkipped() {
        let problems: [String] = GoldenFrameSuite.drawingProblems(label: "cas-001 t0", frame: drawingFrame,
                                                                  state: deviantState(celebration: nil))
        let expected: [String] = [
            "cas-001 t0: scene refused: empty scene",
            "cas-001 t0: part 3 is not coded",
            "cas-001 t0: beat 7, not 0",
            "cas-001 t0: look tier 1",
            "cas-001 t0: the clues are on",
            "cas-001 t0: a part is highlighted",
            "cas-001 t0: a camera overrides the framing",
        ]
        #expect(problems == expected)
    }

    @Test("each check alone gives its own text")
    func eachCheckAlone() {
        var states: [GoldenDrawingState] = []
        var texts: [String] = []
        var state: GoldenDrawingState = cleanState()
        state.sceneReason = "no parts"
        states.append(state)
        texts.append("x: scene no parts")
        state = cleanState()
        state.beat = 3
        states.append(state)
        texts.append("x: beat 3, not 0")
        state = cleanState()
        state.tier = 0
        states.append(state)
        texts.append("x: look tier 0")
        state = cleanState()
        state.hasCamera = true
        states.append(state)
        texts.append("x: a camera overrides the framing")
        for index in 0..<states.count {
            #expect(GoldenFrameSuite.drawingProblems(label: "x", frame: drawingFrame, state: states[index])
                    == [texts[index]])
        }
    }
}
