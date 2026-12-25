// SinewaveSculptorCurriculum+Authored — feature R03-G11-03 T-R03G1103-018 (agent E) (US4; spec "Ideas", clarification
// 3; research D9; contracts/curriculum.md). The 10 authored teaching recipes of Sinewave Sculptor, the first 2 of each
// band in band order, which the standard manifest (`SculptorCurriculumManifest.standard`) reads. Each is a fixed
// recipe: the harmonics with their frequencies, start amplitudes and phases and allowed lists, the ordered windows, the
// voids, the hidden target, the band's slack, the idea it introduces and a teaching note of at most 80 characters.
//
// Every recipe uses only ideas introduced by its band or an earlier one (contract "Idea use"): band 1 has two
// harmonics of positive frequency, one adjustable dial, two windows and no void; band 2 adds a void and two dials;
// band 3 a backwards (negative) frequency and an amplitude list holding 0, still at most two dials and four windows;
// band 4 three dials and five windows; band 5 four and five harmonics. A harmonic whose target amplitude is 0 keeps a
// fixed phase, so no identical-outcome twin exists (a silent circle's phase changes nothing). The void of authored 2
// sits on a sample of the one other setting the windows accept; the void of authored 4 refutes such a setting too.
// While drafting, each was checked on the exact Python model of the committed rules (`SinewaveSculptorLoop.judge` and
// the planned solver): an exhaustive enumeration of the setting space found exactly one solving setting, the target,
// with no setting of the same outcome key; the start is not the target; a single dial step from the target fails (a
// contrast); the solver's certificate re-checks to 1. Setting spaces 4, 5 | 6, 20 | 16, 24 | 96, 96 | 144, 384 (at
// most 4,096); reach at most 12; moves 1, 2 | 2, 3 | 3, 4 | 5, 6 | 7, 9; budgets (moves + slack) 5, 6 | 5, 6 | 6, 7 |
// 7, 8 | 9, 11. The compiler's authored check (`SinewaveSculptorCompiler.checkAuthored`: solver count 1 with a
// certificate, moves 1 … 60, the recipe's own slack, no repair, the idea check against its band) is the proof; a
// failing recipe refuses the whole compilation. No recipe is copied from another game.

extension SculptorCurriculumManifest {
    /// The 10 authored recipes, 2 per band in band order (spec "Ideas", research D9): `amplitudeDial`, `phaseDial` |
    /// `void`, `twoDials` | `counterRotation`, `silence` | `threeDials`, `windowChain` | `fourHarmonics`, `practice`.
    ///
    /// Rows: `windows` hold `[xLo, xHi, yLo, yHi]` in the order the loop must meet them and `voids` the same rows
    /// sorted by (xLo, xHi, yLo, yHi); `amplitudes` and `phases` give every harmonic's target (a fixed dial keeps its
    /// start value). Each harmonic is `harmonic(frequency, amplitude:, amplitudes:, phase:, phases:)` with its start
    /// values and allowed lists. Built once; deterministic.
    static let standardAuthored: [SculptorRecipe] = [
        // Authored 0 (amplitudeDial): the slow circle's size runs over 3 … 6; sizes 3, 4 and 6 miss the first window
        // and only 5 passes both. One +1 step.
        recipe(harmonics: [harmonic(1, amplitude: 4, amplitudes: [3, 4, 5, 6], phase: 0, phases: [0]),
                           harmonic(3, amplitude: 2, amplitudes: [2], phase: 5, phases: [5])],
               windows: [[70, 86, 88, 104], [-70, -54, -152, -136]], voids: [],
               amplitudes: [5, 2], phases: [0, 5], slack: 4, idea: .amplitudeDial,
               note: "Turn the size dial: a larger circle swings the loop out to meet both windows."),
        // Authored 1 (phaseDial): the twice-as-fast circle's phase turns over 2, 6, 10, 14, 18; only 14 bends the loop
        // through both windows. Two +1 turns.
        recipe(harmonics: [harmonic(1, amplitude: 5, amplitudes: [5], phase: 3, phases: [3]),
                           harmonic(2, amplitude: 2, amplitudes: [2], phase: 6, phases: [2, 6, 10, 14, 18])],
               windows: [[32, 48, 83, 99], [-212, -196, -88, -72]], voids: [],
               amplitudes: [5, 2], phases: [3, 14], slack: 4, idea: .phaseDial,
               note: "Turn the phase dial: the small circle starts at a new angle and the bulges move."),
        // Authored 2 (void): wide windows accept phases 9 and 12 of the fast circle; the point void at (76, 80) lies on
        // phase 12's loop and off the target's, so only 9 solves. Two turns.
        recipe(harmonics: [harmonic(1, amplitude: 5, amplitudes: [5], phase: 2, phases: [2]),
                           harmonic(4, amplitude: 2, amplitudes: [2], phase: 3, phases: [0, 3, 6, 9, 12, 15])],
               windows: [[40, 88, 54, 102], [10, 58, -118, -70]], voids: [[76, 76, 80, 80]],
               amplitudes: [5, 2], phases: [2, 9], slack: 3, idea: .void,
               note: "Two settings pass the windows, but one brushes the dark void. Keep clear of it."),
        // Authored 3 (twoDials): the slow circle's size over 3 … 6 and the fifth harmonic's phase over 4 … 20; two size
        // steps and one turn. 20 settings.
        recipe(harmonics: [harmonic(1, amplitude: 4, amplitudes: [3, 4, 5, 6], phase: 0, phases: [0]),
                           harmonic(2, amplitude: 2, amplitudes: [2], phase: 7, phases: [7]),
                           harmonic(5, amplitude: 1, amplitudes: [1], phase: 8, phases: [4, 8, 12, 16, 20])],
               windows: [[14, 54, 130, 170], [-53, -13, -260, -220], [-4, 36, -242, -202]], voids: [],
               amplitudes: [6, 2, 1], phases: [0, 7, 12], slack: 3, idea: .twoDials,
               note: "Two dials now: grow the big circle, then turn the fast one to fit every window."),
        // Authored 4 (counterRotation): the second circle spins backwards (frequency −2) with its phase over 0, 6, 12,
        // 18; the third circle's size runs over 1 … 4; a point void refutes the one other setting the windows accept.
        // Two turns and one size step.
        recipe(harmonics: [harmonic(1, amplitude: 4, amplitudes: [4], phase: 5, phases: [5]),
                           harmonic(-2, amplitude: 2, amplitudes: [2], phase: 6, phases: [0, 6, 12, 18]),
                           harmonic(3, amplitude: 2, amplitudes: [1, 2, 3, 4], phase: 0, phases: [0])],
               windows: [[-169, -133, 117, 153], [-43, -7, -59, -23], [101, 137, 15, 51]], voids: [[64, 64, 124, 124]],
               amplitudes: [4, 2, 1], phases: [5, 18, 0], slack: 3, idea: .counterRotation,
               note: "One circle spins backwards. Its loops point the other way; turn it to match."),
        // Authored 5 (silence): the backwards third circle's size runs over 0 … 3 and must fall to 0 (its phase is
        // fixed, so silence leaves no twin); the second circle turns one step back from 20 to 16. Four steps.
        recipe(harmonics: [harmonic(1, amplitude: 5, amplitudes: [5], phase: 1, phases: [1]),
                           harmonic(2, amplitude: 2, amplitudes: [2], phase: 20, phases: [0, 4, 8, 12, 16, 20]),
                           harmonic(-3, amplitude: 3, amplitudes: [0, 1, 2, 3], phase: 9, phases: [9])],
               windows: [[-234, -198, -50, -14], [65, 101, -77, -41], [73, 109, -58, -22], [86, 122, -50, -14]],
               voids: [],
               amplitudes: [5, 2, 0], phases: [1, 16, 9], slack: 3, idea: .silence,
               note: "A circle can fall silent: turn its size down to zero and its ripple disappears."),
        // Authored 6 (threeDials): the slow circle's size (3 … 6), the backwards circle's phase (2 … 17 by 3) and the
        // third circle's size (0 … 3); 96 settings, four windows, five steps.
        recipe(harmonics: [harmonic(1, amplitude: 3, amplitudes: [3, 4, 5, 6], phase: 6, phases: [6]),
                           harmonic(-3, amplitude: 2, amplitudes: [2], phase: 5, phases: [2, 5, 8, 11, 14, 17]),
                           harmonic(2, amplitude: 1, amplitudes: [0, 1, 2, 3], phase: 0, phases: [0])],
               windows: [[-30, -2, 229, 257], [-124, -96, 106, 134], [112, 140, -190, -162], [156, 184, -6, 22]],
               voids: [],
               amplitudes: [5, 2, 2], phases: [6, 11, 0], slack: 2, idea: .threeDials,
               note: "Three dials share the loop. Set the largest circle first, then refine the rest."),
        // Authored 7 (windowChain): five small windows in order; the slow circle's phase turns over the eight multiples
        // of 3, the second circle's size over 1 … 3 and the backwards circle's phase over 4, 10, 16, 22. Six steps.
        recipe(harmonics: [harmonic(1, amplitude: 5, amplitudes: [5], phase: 0, phases: [0, 3, 6, 9, 12, 15, 18, 21]),
                           harmonic(3, amplitude: 1, amplitudes: [1, 2, 3], phase: 8, phases: [8]),
                           harmonic(-2, amplitude: 2, amplitudes: [2], phase: 10, phases: [4, 10, 16, 22])],
               windows: [[-149, -129, -78, -58], [-9, 11, -21, -1], [46, 66, -307, -287], [121, 141, -265, -245],
                         [66, 86, 137, 157]],
               voids: [],
               amplitudes: [5, 3, 2], phases: [9, 8, 16], slack: 2, idea: .windowChain,
               note: "Five windows in a row: the loop must visit each one in order around its path."),
        // Authored 8 (fourHarmonics): four circles; the second's size (0 … 3), the backwards third's phase (0 … 20 by
        // 4) and the fastest's phase (6 … 21 by 3) turn; 144 settings, five windows, seven steps.
        recipe(harmonics: [harmonic(1, amplitude: 4, amplitudes: [4], phase: 3, phases: [3]),
                           harmonic(3, amplitude: 1, amplitudes: [0, 1, 2, 3], phase: 12, phases: [12]),
                           harmonic(-2, amplitude: 2, amplitudes: [2], phase: 0, phases: [0, 4, 8, 12, 16, 20]),
                           harmonic(5, amplitude: 1, amplitudes: [1], phase: 6, phases: [6, 9, 12, 15, 18, 21])],
               windows: [[56, 80, 152, 176], [57, 81, 170, 194], [-228, -204, -20, 4], [-80, -56, -169, -145],
                         [217, 241, -208, -184]],
               voids: [],
               amplitudes: [4, 3, 2, 1], phases: [3, 12, 12, 18], slack: 2, idea: .fourHarmonics,
               note: "Four circles ride on each other. Each small one adds its own bumps to the loop."),
        // Authored 9 (practice): five circles and four dials (two sizes, two phases), seven windows; the third circle
        // falls silent at the target with a fixed phase. 384 settings, nine steps, the most of the authored.
        recipe(harmonics: [harmonic(1, amplitude: 4, amplitudes: [3, 4, 5, 6], phase: 0, phases: [0]),
                           harmonic(-1, amplitude: 1, amplitudes: [1], phase: 8, phases: [0, 4, 8, 12, 16, 20]),
                           harmonic(2, amplitude: 2, amplitudes: [0, 1, 2, 3], phase: 5, phases: [5]),
                           harmonic(-4, amplitude: 1, amplitudes: [1], phase: 1, phases: [1]),
                           harmonic(3, amplitude: 1, amplitudes: [1], phase: 21, phases: [3, 9, 15, 21])],
               windows: [[204, 228, -9, 15], [173, 197, -18, 6], [14, 38, 195, 219], [-151, -127, -52, -28],
                         [-165, -141, -84, -60], [-173, -149, -95, -71], [24, 48, -203, -179]],
               voids: [],
               amplitudes: [6, 1, 0, 1, 1], phases: [0, 20, 5, 1, 9], slack: 2, idea: .practice,
               note: "Five circles, four dials and a far start: plan every turn before the first move."),
    ]

    /// An authored recipe; `windows` and `voids` rows are `[xLo, xHi, yLo, yHi]`; the target is `amplitudes` and
    /// `phases` (one value per harmonic). Cost: O(harmonics + windows + voids).
    private static func recipe(harmonics: [SinewaveSculptorLevel.Harmonic], windows: [[Int]], voids: [[Int]],
                               amplitudes: [Int], phases: [Int], slack: Int, idea: SculptorIdea,
                               note: String) -> SculptorRecipe {
        SculptorRecipe(harmonics: harmonics, windows: boxes(windows), voids: boxes(voids),
                       target: LoopSetting(amplitudes: amplitudes, phases: phases),
                       slack: slack, idea: idea, note: note)
    }

    /// The boxes of `rows`, each `[xLo, xHi, yLo, yHi]`, in order. Cost: O(|rows|).
    private static func boxes(_ rows: [[Int]]) -> [SinewaveSculptorLevel.Box] {
        var list: [SinewaveSculptorLevel.Box] = []
        for row in rows {
            precondition(row.count == 4, "an authored box row is [xLo, xHi, yLo, yHi]")
            list.append(SinewaveSculptorLevel.Box(xLo: row[0], xHi: row[1], yLo: row[2], yHi: row[3]))
        }
        return list
    }

    /// An authored harmonic of `frequency` with start `amplitude` over `amplitudes` and start `phase` over `phases`.
    /// Cost: O(|amplitudes| + |phases|).
    private static func harmonic(_ frequency: Int, amplitude: Int, amplitudes: [Int], phase: Int,
                                 phases: [Int]) -> SinewaveSculptorLevel.Harmonic {
        SinewaveSculptorLevel.Harmonic(frequency: frequency, amplitude: amplitude, allowedAmplitudes: amplitudes,
                                       phase: phase, allowedPhases: phases)
    }
}
