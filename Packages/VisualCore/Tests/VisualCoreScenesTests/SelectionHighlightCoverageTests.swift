// SelectionHighlightCoverageTests — feature R03-G06-06 T-R03G0606-005 (agent B; research D8 lift L8; data-model.md;
// contract specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). `SelectionHighlight.raisedCap` is
// max(cap, 0.40) with a NaN cap giving 0.40, equal to Color Alchemy Spires' `highlightCap` for every finite cap (its
// five class caps included); `SelectionHighlight.covered` gives the clamped strength when it is above 0 and the wanted
// code ⌊want + 0.5⌋ is negative or equals the code, else 0 — the two `want` blocks of Spires' part programs, rebuilt
// inline with GLSL's int(floor(x + 0.5)) as Swift's `Int((x + 0.5).rounded(.down))`. Fixed inputs, plain loops and
// explicit types (CI type-check rule); no randomness, no wall-clock asserts.
import Testing
@testable import VisualCoreScenes

@Suite struct SelectionHighlightCoverageTests {
    @Test func raisedCapIsTheMaximumWithFortyHundredths() {
        let below: [Double] = [0, 0.08, 0.18, 0.25, 0.3999, -1, -Double.infinity, -0.0]
        for cap in below {
            #expect(SelectionHighlight<Int>.raisedCap(cap) == 0.40, "cap \(cap)")
        }
        let above: [Double] = [0.40, 0.4001, 0.8, 1, 2, Double.infinity]
        for cap in above {
            #expect(SelectionHighlight<Int>.raisedCap(cap) == cap, "cap \(cap)")
        }
        #expect(SelectionHighlight<Int>.raisedCap(Double.nan) == 0.40)
        #expect(SelectionHighlight<String>.raisedCap(Double.nan) == 0.40)
    }

    @Test func raisedCapEqualsTheSpiresCopyForFiniteCaps() {
        // Spires: `max(cap, SelectionHighlight<Int>.cap)`; stone 0.18, glass 0.25, tip 0.25, rock 0.08, dim 0.25.
        let caps: [Double] = [0.18, 0.25, 0.25, 0.08, 0.25, 0, 0.39, 0.40, 0.41, 0.9, 1, 7.5, -0.5]
        for cap in caps {
            #expect(SelectionHighlight<Int>.raisedCap(cap) == max(cap, SelectionHighlight<Int>.cap), "cap \(cap)")
        }
    }

    /// The Spires `want` block, rebuilt: `if (u_highlight > 0.0) { int want = int(floor(u_highlightCode + 0.5));
    /// covered = want < 0 || want == code; }` with `u_highlight` as written by `setHighlight` (the clamped strength).
    private static func spiresBlock(strength: Double, want: Double, code: Int) -> Double {
        let written: Double = SelectionHighlight<Int>.strength(strength)
        guard written > 0 else { return 0 }
        let wanted: Int = Int((want + 0.5).rounded(.down))
        let covered: Bool = wanted < 0 || wanted == code
        return covered ? written : 0
    }

    @Test func coveredEqualsTheSpiresBlockOnAGrid() {
        let strengths: [Double] = [-1, 0, 0.3, 0.5, 1, 2, Double.nan, Double.infinity]
        let wants: [Double] = [-1, -0.6, -0.5, -0.4, 0, 0.49, 0.5, 1, 1.5, 2, 2.4, 2.5, 3, 12]
        let codes: [Int] = [-1, 0, 1, 2, 3, 12]
        var compared: Int = 0
        for strength in strengths {
            for want in wants {
                for code in codes {
                    let shared: Double = SelectionHighlight<Int>.covered(strength: strength, want: want, code: code)
                    let block: Double = Self.spiresBlock(strength: strength, want: want, code: code)
                    #expect(shared == block, "strength \(strength) want \(want) code \(code)")
                    compared += 1
                }
            }
        }
        #expect(compared == 8 * 14 * 6)
    }

    @Test func coveredNamedCases() {
        #expect(SelectionHighlight<Int>.covered(strength: 0.3, want: -1, code: 7) == 0.3, "whole part")
        #expect(SelectionHighlight<Int>.covered(strength: 0.3, want: 2, code: 2) == 0.3, "matching code")
        #expect(SelectionHighlight<Int>.covered(strength: 0.3, want: 2, code: 3) == 0, "other code")
        #expect(SelectionHighlight<Int>.covered(strength: 0.3, want: 1.6, code: 2) == 0.3, "rounded half up")
        #expect(SelectionHighlight<Int>.covered(strength: 0.3, want: 2.5, code: 2) == 0, "2.5 rounds to 3")
        #expect(SelectionHighlight<Int>.covered(strength: 0.3, want: -0.5, code: 0) == 0.3, "−0.5 rounds to 0")
        #expect(SelectionHighlight<Int>.covered(strength: 0.3, want: -0.6, code: 4) == 0.3, "−0.6 rounds to −1")
        #expect(SelectionHighlight<Int>.covered(strength: 2, want: -1, code: 0) == 1, "strength clamped to 1")
        let none: [Double] = [0, -0.1, Double.nan, Double.infinity, -Double.infinity]
        for strength in none {
            #expect(SelectionHighlight<Int>.covered(strength: strength, want: -1, code: 0) == 0, "\(strength)")
        }
    }

    @Test func nonFiniteWantsDoNotTrap() {
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, want: Double.nan, code: 0) == 0)
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, want: -Double.infinity, code: 0) == 0.5)
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, want: Double.infinity, code: Int.max) == 0)
        #expect(SelectionHighlight<Int>.covered(strength: 0.5, want: 1e300, code: 3) == 0)
    }
}
