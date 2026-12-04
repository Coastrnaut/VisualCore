// HueGlyphClueTests — feature R03-G03-07 T-R03G0307-003 (FR-R03G0307-008; research D1; contracts/guide.md
// §VisualCoreParameters): the hue-glyph clue of every one of the 12 wheel steps against an explicit table (glyph
// shape 0 … 3 → circle, triangle, square, diamond; marks 1 … 3 → solid, stripes, dots); the 12 pairs are distinct and
// none is crosshatch; `root` keeps the shape, is crosshatch and never equals a voice clue; `step(wheelStep:)` rounds
// half up and wraps mod 12, and is nil for NaN and ±∞; `coverage` equals `SurfaceClue.coverage` with the step's clue
// and is 0 for a non-finite step.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreParameters

@Suite struct HueGlyphClueTests {
    /// The clue shape of each glyph shape index 0 … 3.
    static let shapes: [ClueShape] = [.circle, .triangle, .square, .diamond]
    /// The clue pattern of each mark count 1 … 3 (index marks − 1).
    static let patterns: [CluePattern] = [.solid, .stripes, .dots]

    /// The expected (shape, pattern) of wheel step 0 … 11: step ÷ 3 picks the shape, step mod 3 the pattern.
    static let table: [(ClueShape, CluePattern)] = [
        (.circle, .solid), (.circle, .stripes), (.circle, .dots),
        (.triangle, .solid), (.triangle, .stripes), (.triangle, .dots),
        (.square, .solid), (.square, .stripes), (.square, .dots),
        (.diamond, .solid), (.diamond, .stripes), (.diamond, .dots),
    ]

    /// A key unique per (shape, pattern) pair.
    static func key(_ clue: HueGlyphClue) -> Int {
        clue.shape.rawValue * 10 + clue.pattern.rawValue
    }

    @Test func everyStepMapsToTheTable() {
        #expect(HueStep.all.count == 12)
        for step in HueStep.all {
            let expected: (ClueShape, CluePattern) = Self.table[step.rawValue]
            let glyph: HueGlyph = step.glyph
            #expect(Self.shapes[glyph.shape] == expected.0, "step \(step.rawValue)")
            #expect(Self.patterns[glyph.marks - 1] == expected.1, "step \(step.rawValue)")
            let clue: HueGlyphClue = HueGlyphClue(step: step)
            #expect(clue.shape == expected.0, "step \(step.rawValue)")
            #expect(clue.pattern == expected.1, "step \(step.rawValue)")
            #expect(HueGlyphClue(glyph: glyph) == clue, "step \(step.rawValue)")
        }
    }

    @Test func twelvePairsAreDistinctAndNoneIsCrosshatch() {
        var keys: Set<Int> = []
        for step in HueStep.all {
            let clue: HueGlyphClue = HueGlyphClue(step: step)
            #expect(clue.pattern != .crosshatch, "step \(step.rawValue)")
            keys.insert(Self.key(clue))
        }
        #expect(keys.count == 12)
    }

    @Test func rootKeepsTheShapeIsCrosshatchAndDiffersFromEveryVoiceClue() {
        var voices: [HueGlyphClue] = []
        for step in HueStep.all {
            voices.append(HueGlyphClue(step: step))
        }
        for step in HueStep.all {
            let root: HueGlyphClue = HueGlyphClue.root(step.glyph)
            #expect(root.shape == HueGlyphClue(step: step).shape, "step \(step.rawValue)")
            #expect(root.pattern == .crosshatch, "step \(step.rawValue)")
            for voice in voices {
                #expect(root != voice, "root of step \(step.rawValue)")
            }
        }
    }

    @Test func stepRoundsHalfUpAndWraps() {
        #expect(HueGlyphClue.step(wheelStep: 3.49)?.rawValue == 3)
        #expect(HueGlyphClue.step(wheelStep: 3.5)?.rawValue == 4)
        #expect(HueGlyphClue.step(wheelStep: 11.6)?.rawValue == 0)
        #expect(HueGlyphClue.step(wheelStep: -0.4)?.rawValue == 0)
        #expect(HueGlyphClue.step(wheelStep: 12.0)?.rawValue == 0)
        #expect(HueGlyphClue.step(wheelStep: 0)?.rawValue == 0)
        #expect(HueGlyphClue.step(wheelStep: 7)?.rawValue == 7)
    }

    @Test func stepIsNilWhenNotFinite() {
        #expect(HueGlyphClue.step(wheelStep: .nan) == nil)
        #expect(HueGlyphClue.step(wheelStep: .infinity) == nil)
        #expect(HueGlyphClue.step(wheelStep: -.infinity) == nil)
    }

    @Test func coverageEqualsSurfaceClueWithTheStepsClue() {
        let positions: [SIMD3<Double>] = [SIMD3(0.3, -0.7, 1.1), SIMD3(0.05, 0.12, -0.4), SIMD3(1.9, 0.6, 0.25)]
        let normals: [SIMD3<Double>] = [SIMD3(1, 0.2, 0.1), SIMD3(0.1, 1, 0.2), SIMD3(0.2, 0.1, 1)]
        let wheelSteps: [Double] = [0, 2.6, 4.2, 7.5, 11.4, 12.3, -1.2]
        let cell: Double = 0.5
        let antialias: Double = 0.05
        for wheelStep in wheelSteps {
            guard let step = HueGlyphClue.step(wheelStep: wheelStep) else {
                Issue.record("finite wheel step \(wheelStep) gave no step")
                continue
            }
            let clue: HueGlyphClue = HueGlyphClue(step: step)
            for position in positions {
                for normal in normals {
                    let expected: Double = SurfaceClue.coverage(position: position, normal: normal, cell: cell,
                                                                shape: clue.shape, pattern: clue.pattern,
                                                                antialias: antialias)
                    let actual: Double = HueGlyphClue.coverage(position: position, normal: normal, cell: cell,
                                                               wheelStep: wheelStep, antialias: antialias)
                    #expect(actual == expected, "wheel step \(wheelStep) at \(position) normal \(normal)")
                }
            }
        }
    }

    @Test func coverageIsZeroForANonFiniteStep() {
        let position: SIMD3<Double> = SIMD3(0.3, -0.7, 1.1)
        let normal: SIMD3<Double> = SIMD3(0, 0, 1)
        let wheelSteps: [Double] = [.nan, .infinity, -.infinity]
        for wheelStep in wheelSteps {
            let value: Double = HueGlyphClue.coverage(position: position, normal: normal, cell: 0.5,
                                                      wheelStep: wheelStep, antialias: 0.05)
            #expect(value == 0, "wheel step \(wheelStep)")
        }
    }
}
