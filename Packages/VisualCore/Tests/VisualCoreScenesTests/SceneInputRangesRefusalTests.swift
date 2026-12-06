// SceneInputRangesRefusalTests — feature R03-G06-06 T-R03G0606-005 (agent B; research D8 lift L5; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The shared settings check
// `SceneInputRanges.firstRefusal(_:)`: each field is judged whole (finite and inside its range) in field order, the
// first failing field is refused, and valid fields give nil. Equal to the settings inits of Prism Symphony, Ripple
// Clockwork and Color Alchemy Spires (rebuilt inline) on a 6 × 6 × 6 grid and on Spires' two-field faults; an
// out-of-range field is refused before a later non-finite one (lead decision 2026-12-05: Harmonic Archipelago, which
// checks every field's finiteness first, keeps its own body). Fixed inputs, plain loops and explicit types (CI
// type-check rule); no randomness, no wall-clock asserts.
import Testing
@testable import VisualCoreScenes

@Suite struct SceneInputRangesRefusalTests {
    typealias Field = (name: String, value: Double, range: ClosedRange<Double>)
    typealias Refusal = (name: String, value: Double)

    private static func fields(_ step: Double, _ radius: Double, _ gain: Double) -> [Field] {
        [("stepTravel", step, SceneInputRanges.stepTravel), ("touchRadius", radius, SceneInputRanges.touchRadius),
         ("highlightGain", gain, SceneInputRanges.highlightGain)]
    }

    /// Prism Symphony's, Ripple Clockwork's and Color Alchemy Spires' settings inits, rebuilt: one
    /// `SceneInputRanges.check` per field (finite and inside) in field order, the first failure thrown.
    private static func gameBody(_ fields: [Field]) -> Refusal? {
        for field in fields {
            guard SceneInputRanges.check(field.value, in: field.range) else { return (field.name, field.value) }
        }
        return nil
    }

    /// Whether two refusals are equal (a NaN value equals a NaN value).
    private static func same(_ a: Refusal?, _ b: Refusal?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        guard a.name == b.name else { return false }
        return a.value == b.value || (a.value.isNaN && b.value.isNaN)
    }

    @Test func validFieldsGiveNil() {
        #expect(SceneInputRanges.firstRefusal([]) == nil)
        #expect(SceneInputRanges.firstRefusal(Self.fields(24, 22, 0.5)) == nil)
        #expect(SceneInputRanges.firstRefusal(Self.fields(8, 44, 0)) == nil)
        #expect(SceneInputRanges.firstRefusal(Self.fields(64, 22, 1)) == nil)
        let spires: [Field] = [("touchRadius", 22, SceneInputRanges.touchRadius),
                               ("highlightGain", 0.5, SceneInputRanges.highlightGain)]
        #expect(SceneInputRanges.firstRefusal(spires) == nil)
    }

    @Test func anOutOfRangeFieldIsRefusedBeforeALaterNonFiniteOne() throws {
        let rangeThenNaN: Refusal = try #require(SceneInputRanges.firstRefusal(Self.fields(100, Double.nan, 0.5)))
        #expect(rangeThenNaN.name == "stepTravel")
        #expect(rangeThenNaN.value == 100)
        let rangeThenInfinity: Refusal = try #require(
            SceneInputRanges.firstRefusal(Self.fields(24, 50, -Double.infinity)))
        #expect(rangeThenInfinity.name == "touchRadius")
        #expect(rangeThenInfinity.value == 50)
        let nanThenRange: Refusal = try #require(SceneInputRanges.firstRefusal(Self.fields(Double.nan, 50, 2)))
        #expect(nanThenRange.name == "stepTravel")
        #expect(nanThenRange.value.isNaN)
        let spires: [Field] = [("touchRadius", 50, SceneInputRanges.touchRadius),
                               ("highlightGain", Double.nan, SceneInputRanges.highlightGain)]
        #expect(SceneInputRanges.firstRefusal(spires)?.name == "touchRadius")
    }

    @Test func theFirstRangeRefusalInFieldOrder() throws {
        let two: Refusal = try #require(SceneInputRanges.firstRefusal(Self.fields(24, 50, 2)))
        #expect(two.name == "touchRadius")
        #expect(two.value == 50)
        let three: Refusal = try #require(SceneInputRanges.firstRefusal(Self.fields(7.9, 21.9, 1.1)))
        #expect(three.name == "stepTravel")
        #expect(three.value == 7.9)
        let last: Refusal = try #require(SceneInputRanges.firstRefusal(Self.fields(64, 44, -0.1)))
        #expect(last.name == "highlightGain")
        #expect(last.value == -0.1)
    }

    @Test func equalsTheGameBodiesOnAGrid() {
        let steps: [Double] = [24, 7.9, 64.1, Double.nan, Double.infinity, -Double.infinity]
        let radii: [Double] = [22, 21.9, 44.1, Double.nan, Double.infinity, -Double.infinity]
        let gains: [Double] = [0.5, -0.1, 1.1, Double.nan, Double.infinity, -Double.infinity]
        var compared: Int = 0
        for step in steps {
            for radius in radii {
                for gain in gains {
                    let fields: [Field] = Self.fields(step, radius, gain)
                    let shared: Refusal? = SceneInputRanges.firstRefusal(fields)
                    #expect(Self.same(shared, Self.gameBody(fields)), "\(step), \(radius), \(gain)")
                    compared += 1
                }
            }
        }
        #expect(compared == 216)
    }

    @Test func equalsTheSpiresBodyOnItsFaults() {
        let spiresFaults: [(Double, Double)] = [(21.9, 0.5), (44.1, 0.5), (Double.nan, 0.5), (Double.infinity, 0.5),
                                                (22, -0.1), (22, 1.1), (22, Double.nan), (21, 2), (50, Double.nan)]
        for fault in spiresFaults {
            let fields: [Field] = [("touchRadius", fault.0, SceneInputRanges.touchRadius),
                                   ("highlightGain", fault.1, SceneInputRanges.highlightGain)]
            #expect(Self.same(SceneInputRanges.firstRefusal(fields), Self.gameBody(fields)), "\(fault)")
        }
    }
}
