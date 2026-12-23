// HueStepArcTests — feature R03-G16-01 T-R03G1601-003 (contract
// specs/r03-g16-01-domain-rules-normalized-action-cont/contracts/color-vaults-core.md, section "VisualCoreMath";
// research S1). The shared arc test against ((h − a) mod 12 + 12) mod 12 < w computed here: every hue, start and width
// in −1 … 13 (2,160 cases), false for every width ≤ 0 and true for every width ≥ 12, the three filters of the certified
// fixture r03-g16-fx-small at its solution, and the extreme widths Int.min and Int.max. Explicit types and plain loops
// (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct HueStepArcTests {
    /// Reference arc test: plain ((h − a) % 12 + 12) % 12 < w (inputs small).
    private static func reference(_ hue: Int, _ start: Int, _ width: Int) -> Bool {
        let offset: Int = ((hue - start) % 12 + 12) % 12
        return offset < width
    }

    /// The step `value`, which the caller keeps in 0 … 11.
    private static func step(_ value: Int) throws -> HueStep {
        try #require(HueStep(value))
    }

    @Test func everyHueStartAndSmallWidthMatchesTheReference() throws {
        var cases: Int = 0
        for hue in 0..<12 {
            let h: HueStep = try Self.step(hue)
            for start in 0..<12 {
                let a: HueStep = try Self.step(start)
                for width in -1...13 {
                    let expected: Bool = Self.reference(hue, start, width)
                    #expect(h.isOnArc(from: a, width: width) == expected, "hue \(hue) start \(start) width \(width)")
                    cases += 1
                }
            }
        }
        #expect(cases == 2_160)
    }

    @Test func widthsAtOrBelowZeroAreFalseAndAtOrAboveTwelveAreTrue() throws {
        let low: [Int] = [0, -1, -11, -12, -13, -1_000_000]
        let high: [Int] = [12, 13, 24, 1_000_000]
        for hue in 0..<12 {
            let h: HueStep = try Self.step(hue)
            for start in 0..<12 {
                let a: HueStep = try Self.step(start)
                for width in low {
                    #expect(!h.isOnArc(from: a, width: width), "hue \(hue) start \(start) width \(width)")
                }
                for width in high {
                    #expect(h.isOnArc(from: a, width: width), "hue \(hue) start \(start) width \(width)")
                }
            }
        }
    }

    @Test func certifiedFixtureFiltersAtTheSolution() throws {
        // Chamber 5: hue 1 on the arc 1 … 2 (start 1, width 2).
        let hueFive: HueStep = try Self.step(1)
        let startFive: HueStep = try Self.step(1)
        #expect(hueFive.isOnArc(from: startFive, width: 2))
        #expect(Self.reference(1, 1, 2))
        // Chamber 6: hue 3 off the arc 4 … 7 (start 4, width 4).
        let hueSix: HueStep = try Self.step(3)
        let startSix: HueStep = try Self.step(4)
        #expect(!hueSix.isOnArc(from: startSix, width: 4))
        #expect(!Self.reference(3, 4, 4))
        // Chamber 4: hue 10 off the arc 5 … 6 (start 5, width 2).
        let hueFour: HueStep = try Self.step(10)
        let startFour: HueStep = try Self.step(5)
        #expect(!hueFour.isOnArc(from: startFour, width: 2))
        #expect(!Self.reference(10, 5, 2))
    }

    @Test func extremeWidthsDoNotTrap() throws {
        for hue in 0..<12 {
            let h: HueStep = try Self.step(hue)
            for start in 0..<12 {
                let a: HueStep = try Self.step(start)
                #expect(!h.isOnArc(from: a, width: Int.min), "hue \(hue) start \(start)")
                #expect(h.isOnArc(from: a, width: Int.max), "hue \(hue) start \(start)")
            }
        }
    }
}
