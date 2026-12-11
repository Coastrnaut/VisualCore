// PolarWaveglassCompilerTests — feature R03-G09-03 T-R03G0903-009, 016, 021 and 024 (agent B) (FR-R03G0903-003 …
// 009, 012; SC-R03G0903-001 … 003, 005, 007; clarifications 2 … 4 and the clarify session; research D2 … D5; spec
// §Counterexamples 1 … 3; contracts/curriculum.md). The compiler's pieces on fixed and seeded inputs, and the
// compilation of a small test-only manifest (never the standard catalog, whose bands the curriculum tests compile once
// each):
// - construction: 10 fixed recipes (bands 1 … 5; a twist, an amplitude and a petal dial, two twist dials, a fixed
//   lens, shards above and below) give exactly their base, lenses with start values, gates and shards, the target
//   unread; refusals pass through;
// - generation: per standard band shape, 20 recipes of seeded draws stay inside the shape (lens and dial counts, twist
//   dials, dial kinds, list sizes, amplitudes, shards) with distinct target petals, the base rule, gates exactly the
//   target's crests with windows holding the crest radii, shards on distinct sectors clear of the target's sweeps, no
//   swap, a target board the judgement solves and a start that does not solve within the shape's moves; band 1 never
//   draws a petal dial or a shard; the same seed gives the same recipe and state; a shape outside the level ranges
//   gives nil before any draw;
// - spec counterexample 1 (the swap twin): refused by `twinRule`, and built anyway 2 solutions with identical radii and
//   no separator (`ambiguous`), twists fixed and both twists free (2,304 settings); counterexample 2 (the window
//   ladder): 1, 1, 3, 3, 5, 5, 7 solutions at w = 0, 2, 3, 11, 12, 15, 16 and the 4 narrowing rounds from w = 16 to
//   146 … 159; counterexample 3 (the mirror twin at twist 21): the sector-0 shard 164 … 169;
// - rules: the crest rule (a plateau, a flat rim), the swap rule's negative cases, `repair` nil for an equal
//   competitor, a non-board, no shard left, a shard already present; 16 rounds without uniqueness → `ambiguous`; no
//   certificate (110,592 settings) → `uncertified`;
// - acceptance: the fixed recipes accepted with their exact moves, changed variables and contrast, certificates
//   re-checked to 1 and an in-test brute force with `physicalJudge` and `judge` agreeing; targetFails, trivial,
//   ambiguous, outOfBand (a band-4 start one step from the target), overBudget and unverified (negative slack);
//   seeded candidates give only known keys, `duplicate` for a seen key and `untaught` for a band-2 shape in band 1;
// - geometry key: equal across id and budget, lens and shard order, the reflection and admitted rotations; different
//   for a moved window, a moved shard and rotations that are not admitted (a petal dial over 2, 3, 5 by 1 spoke; over
//   2, 4 by 6 spokes, while 12 spokes is admitted);
// - ideas: one fixed level per idea and the introduction bands;
// - compilation (small manifest: one lens and 2 dials per band, band 1 without shards since `shard` is introduced in
//   band 2, the 10 fixed recipes authored, attempts 200): `compile` equals the concatenation of its 5 bands with summed
//   rejections; ids pw-001 …, budgets moves + slack, world and tier, authored first; a failing authored recipe throws
//   `recipe(index:reason:)` with its key; a geometry key repeated across bands throws `exhausted` with
//   `["duplicate": 1]`.
// Every fixed level's solution count, witness moves, changed variables and contrast were derived on 2026-12-11 with an
// independent model of the R03-G09-01/02 rules (pinned table, strict crests, inclusive sweeps, the solver's odometer
// order, cost and tie rules, the contrast order) before they were written here. Explicit types, plain loops, no nested
// closure literals, no wall-clock assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassCompilerTests {
    typealias Compiler = PolarWaveglassCompiler
    typealias Level = PolarWaveglassLevel
    typealias Lens = PolarWaveglassLevel.Lens
    typealias Gate = PolarWaveglassLevel.Gate
    typealias Shard = PolarWaveglassLevel.Shard
    typealias Move = PolarWaveglassPuzzle.Move
    typealias Rim = PolarWaveglassRim
    typealias Manifest = PolarCurriculumManifest

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5257_4739_0300_0b0b
    /// Recipes checked per band shape.
    static let recipesPerShape: Int = 20
    /// The most seeded draws per band shape.
    static let drawLimit: Int = 400
    /// Seeded candidate attempts in the rejection tests.
    static let candidateAttempts: Int = 40
    /// The largest setting count the brute force enumerates.
    static let bruteCap: Int = 4_096
    /// Every rejection key of the compiler.
    static let keys: Set<String> = ["noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable", "undecided",
                                    "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast", "unverified",
                                    "duplicate", "untaught"]

    // MARK: Builders

    /// A lens with start values `petals`, `amplitude`, `twist`, the allowed lists and the twist flag.
    static func lens(_ petals: Int, _ allowedPetals: [Int], _ amplitude: Int, _ allowedAmplitudes: [Int], _ twist: Int,
                     turns: Bool) -> Lens {
        Lens(petals: petals, allowedPetals: allowedPetals, amplitude: amplitude, allowedAmplitudes: allowedAmplitudes,
             twist: twist, twistAdjustable: turns)
    }

    /// Gates from [spoke, lo, hi] rows.
    static func gates(_ rows: [[Int]]) -> [Gate] {
        var result: [Gate] = []
        for row in rows { result.append(Gate(spoke: row[0], lo: row[1], hi: row[2])) }
        return result
    }

    /// Shards from [sector, lo, hi] rows.
    static func shards(_ rows: [[Int]]) -> [Shard] {
        var result: [Shard] = []
        for row in rows { result.append(Shard(sector: row[0], lo: row[1], hi: row[2])) }
        return result
    }

    /// The setting of one [petals, amplitude, twist] row per lens.
    static func setting(_ rows: [[Int]]) -> PolarSetting {
        var petals: [Int] = []
        var amplitudes: [Int] = []
        var twists: [Int] = []
        for row in rows {
            petals.append(row[0])
            amplitudes.append(row[1])
            twists.append(row[2])
        }
        return PolarSetting(petals: petals, amplitudes: amplitudes, twists: twists)
    }

    /// A recipe of the given values.
    static func recipe(_ base: Int, _ lenses: [Lens], gates gateRows: [[Int]], shards shardRows: [[Int]] = [],
                       target: [[Int]], slack: Int = 3, idea: PolarIdea? = nil,
                       note: String? = nil) -> PolarRecipe {
        PolarRecipe(base: base, lenses: lenses, gates: gates(gateRows), shards: shards(shardRows),
                    target: setting(target), slack: slack, idea: idea, note: note)
    }

    /// `recipe` with other lenses (its gates, shards and target kept).
    static func with(_ recipe: PolarRecipe, lenses: [Lens]) -> PolarRecipe {
        PolarRecipe(base: recipe.base, lenses: lenses, gates: recipe.gates, shards: recipe.shards,
                    target: recipe.target, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with other gates and shards.
    static func with(_ recipe: PolarRecipe, gates: [Gate], shards: [Shard]) -> PolarRecipe {
        PolarRecipe(base: recipe.base, lenses: recipe.lenses, gates: gates, shards: shards, target: recipe.target,
                    slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with another target.
    static func with(_ recipe: PolarRecipe, target: PolarSetting) -> PolarRecipe {
        PolarRecipe(base: recipe.base, lenses: recipe.lenses, gates: recipe.gates, shards: recipe.shards,
                    target: target, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with another slack, idea and note.
    static func with(_ recipe: PolarRecipe, slack: Int, idea: PolarIdea? = nil, note: String? = nil) -> PolarRecipe {
        PolarRecipe(base: recipe.base, lenses: recipe.lenses, gates: recipe.gates, shards: recipe.shards,
                    target: recipe.target, slack: slack, idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// `lens` with other start values.
    static func started(_ lens: Lens, petals: Int? = nil, amplitude: Int? = nil, twist: Int? = nil) -> Lens {
        Lens(petals: petals ?? lens.petals, allowedPetals: lens.allowedPetals, amplitude: amplitude ?? lens.amplitude,
             allowedAmplitudes: lens.allowedAmplitudes, twist: twist ?? lens.twist,
             twistAdjustable: lens.twistAdjustable)
    }

    /// The move of lens `lens`'s dial `dial` by `direction`.
    static func m(_ lens: Int, _ dial: PolarDial, _ direction: Int) -> Move {
        Move(variable: PolarVariable(lens: lens, dial: dial), direction: direction)
    }

    /// `count` copies of `move`.
    static func repeated(_ move: Move, _ count: Int) -> [Move] {
        [Move](repeating: move, count: count)
    }

    // MARK: Fixed recipes (every value from the independent model)

    /// Band 1, a twist dial: one lens of 3 petals, amplitude 2, twist from 2 to 0; exact windows 112 at spokes 0, 8,
    /// 16. Unique of 24.
    static func twist() -> PolarRecipe {
        recipe(80, [lens(3, [3], 2, [2], 2, turns: true)], gates: [[0, 112, 112], [8, 112, 112], [16, 112, 112]],
               target: [[3, 2, 0]], slack: 4, idea: .twistDial, note: "Turn the twist until the crests meet the gates.")
    }

    /// Band 1, an amplitude dial: one lens of 2 petals, amplitude 1 of 1 … 4 to 3, twist 0 fixed; windows 138 at
    /// spokes 0 and 12. Unique of 4.
    static func amplitude() -> PolarRecipe {
        recipe(90, [lens(2, [2], 1, [1, 2, 3, 4], 0, turns: false)], gates: [[0, 138, 138], [12, 138, 138]],
               target: [[2, 3, 0]], slack: 4, idea: .amplitudeDial, note: "Raise the amplitude to lift each crest.")
    }

    /// Band 2, a petal dial and shards below and above: petals 5 of 2, 3, 5 to 3, amplitude 3, twist 2 to 4; windows
    /// 134 … 136 at spokes 1, 9, 17; shards (1, 114 … 131) below and (6, 140 … 144) above. Unique of 72.
    static func petal() -> PolarRecipe {
        recipe(90, [lens(5, [2, 3, 5], 3, [3], 2, turns: true)],
               gates: [[1, 134, 136], [9, 134, 136], [17, 134, 136]], shards: [[1, 114, 131], [6, 140, 144]],
               target: [[3, 3, 4]], slack: 3, idea: .petalDial, note: "Choose how many petals bloom.")
    }

    /// Band 2, a shard above: 4 petals, amplitude 1 of 1, 2, 4 to 4, twist 4 fixed; windows 164 at spokes 1, 7, 13,
    /// 19; shard (3, 170 … 174). Unique of 3.
    static func shardAmp() -> PolarRecipe {
        recipe(100, [lens(4, [4], 1, [1, 2, 4], 4, turns: false)],
               gates: [[1, 164, 164], [7, 164, 164], [13, 164, 164], [19, 164, 164]], shards: [[3, 170, 174]],
               target: [[4, 4, 4]], slack: 3, idea: .shard, note: "Keep the rim clear of the glass shard.")
    }

    /// Band 3, a fixed lens: lens 0 (1 petal, amplitude 2, twist 3) fixed; lens 1 of 4 petals, amplitude 2 of 2, 3 to
    /// 3, twist 7 to 5; four gates; shards (1, 162 … 182) and (10, 60 … 66), both below. Unique of 48.
    static func fixedLens() -> PolarRecipe {
        recipe(120, [lens(1, [1], 2, [2], 3, turns: false), lens(4, [4], 2, [2, 3], 7, turns: true)],
               gates: [[1, 192, 194], [7, 180, 182], [13, 136, 138], [19, 148, 150]],
               shards: [[1, 162, 182], [10, 60, 66]], target: [[1, 2, 3], [4, 3, 5]], slack: 3, idea: .fixedLens,
               note: "One lens is set in glass; tune the other around it.")
    }

    /// Band 3, two lenses: lens 0 (2 petals, amplitude 2, twist 1 to 5), lens 1 with petals 1 of 1, 3 to 3; windows
    /// at spokes 1 and 15; shard (12, 20 … 25) below. Unique of 48.
    static func twoLens() -> PolarRecipe {
        recipe(110, [lens(2, [2], 2, [2], 1, turns: true), lens(1, [1, 3], 1, [1], 0, turns: false)],
               gates: [[1, 142, 144], [15, 150, 152]], shards: [[12, 20, 25]], target: [[2, 2, 5], [3, 1, 0]],
               slack: 3, idea: .twoModes, note: "Two lenses add their waves.")
    }

    /// Band 4, two twist dials and three lenses: lens 0 (1 petal, amplitude 2, twist 0 to 4), lens 1 (3 petals,
    /// amplitude 1 of 1, 2 to 2, twist 0 to 9), lens 2 (5 petals, amplitude 2, twist 11) fixed; five gates; shards
    /// (2, 40 … 44) below and (15, 200 … 205) above. Unique of 1,152; 14 moves.
    static func twins(start: [[Int]] = [[1, 2, 0], [3, 1, 0], [5, 2, 11]]) -> PolarRecipe {
        recipe(130, [lens(start[0][0], [1], start[0][1], [2], start[0][2], turns: true),
                     lens(start[1][0], [3], start[1][1], [1, 2], start[1][2], turns: true),
                     lens(start[2][0], [5], start[2][1], [2], start[2][2], turns: false)],
               gates: [[2, 209, 211], [7, 151, 153], [11, 169, 171], [17, 127, 129], [21, 149, 151]],
               shards: [[2, 40, 44], [15, 200, 205]], target: [[1, 2, 4], [3, 2, 9], [5, 2, 11]], slack: 2,
               idea: .twinTwists, note: "Two twist dials share the rim.")
    }

    /// Band 4, three lenses: lens 0 (2 petals, amplitude 2, twist 10 to 7), lens 1 (1 petal, amplitude 1, twist 0 to
    /// 20), lens 2 (4 petals, amplitude 1, twist 8) fixed; exact windows at spokes 2, 15, 19; shard (5, 240 … 246)
    /// above. Unique of 576.
    static func threeLens() -> PolarRecipe {
        recipe(140, [lens(2, [2], 2, [2], 10, turns: true), lens(1, [1], 1, [1], 0, turns: true),
                     lens(4, [4], 1, [1], 8, turns: false)],
               gates: [[2, 178, 178], [15, 182, 182], [19, 155, 155]], shards: [[5, 240, 246]],
               target: [[2, 2, 7], [1, 1, 20], [4, 1, 8]], slack: 2, idea: .threeModes,
               note: "Three lenses, two of them turning.")
    }

    /// Band 5, four lenses: lens 0 (1 petal, amplitude 2, twist 0 to 6), lens 1 fixed, lens 2 (amplitude 1 of 1, 2 to
    /// 2), lens 3 (6 petals, twist 0 to 3); five gates; shards (4, 30 … 35) below and (20, 215 … 220) above. Unique
    /// of 1,152.
    static func four() -> PolarRecipe {
        recipe(150, [lens(1, [1], 2, [2], 0, turns: true), lens(2, [2], 1, [1], 5, turns: false),
                     lens(3, [3], 1, [1, 2], 2, turns: false), lens(6, [6], 1, [1], 0, turns: true)],
               gates: [[1, 209, 211], [4, 171, 173], [8, 201, 203], [12, 136, 138], [16, 171, 173]],
               shards: [[4, 30, 35], [20, 215, 220]], target: [[1, 2, 6], [2, 1, 5], [3, 2, 2], [6, 1, 3]],
               slack: 2, idea: .fourModes, note: "Four lenses weave one rim.")
    }

    /// Band 5, four lenses again: lens 0 (1 petal, twist 6 to 1), lens 1 fixed, lens 2 (3 petals, twist 4 to 9),
    /// lens 3 (amplitude 1 of 1, 2); windows at spokes 0, 10, 20; shard (9, 40 … 45) below. Unique of 1,152.
    static func fourAgain() -> PolarRecipe {
        recipe(150, [lens(1, [1], 1, [1], 6, turns: true), lens(2, [2], 2, [2], 0, turns: false),
                     lens(3, [3], 1, [1], 4, turns: true), lens(5, [5], 1, [1, 2], 0, turns: false)],
               gates: [[0, 201, 203], [10, 179, 181], [20, 156, 158]], shards: [[9, 40, 45]],
               target: [[1, 1, 1], [2, 2, 0], [3, 1, 9], [5, 1, 0]], slack: 2, idea: .practice,
               note: "Practice: four lenses from a far start.")
    }

    /// A fixed recipe with its witness moves, changed variables, contrast and ideas.
    struct Fixture {
        let name: String
        let recipe: PolarRecipe
        let settings: Int
        let moves: [Move]
        let changed: Int
        let contrast: PolarContrast
        let ideas: Set<PolarIdea>
    }

    /// The contrast of move `move` with the judgement whose canonical text is `text`.
    static func contrast(_ move: Move, _ judgement: PolarJudgement) -> PolarContrast {
        PolarContrast(move: move, reason: judgement)
    }

    /// The 10 fixed recipes in band order (2 per band), the authored recipes of the small manifest.
    static func fixtures() -> [Fixture] {
        var result: [Fixture] = []
        result.append(Fixture(name: "twist", recipe: twist(), settings: 24, moves: repeated(m(0, .twist, -1), 2),
                              changed: 1,
                              contrast: contrast(m(0, .twist, 1), .crestOutsideWindow(gate: 0, radius: 110)),
                              ideas: [.twistDial]))
        result.append(Fixture(name: "amplitude", recipe: amplitude(), settings: 4,
                              moves: repeated(m(0, .amplitude, 1), 2), changed: 1,
                              contrast: contrast(m(0, .amplitude, 1), .crestOutsideWindow(gate: 0, radius: 154)),
                              ideas: [.amplitudeDial]))
        var petalMoves: [Move] = [m(0, .petals, -1)]
        petalMoves.append(contentsOf: repeated(m(0, .twist, 1), 2))
        result.append(Fixture(name: "petal", recipe: petal(), settings: 72, moves: petalMoves, changed: 2,
                              contrast: contrast(m(0, .petals, 1), .gateMissed(gate: 1)),
                              ideas: [.petalDial, .twistDial, .shard]))
        result.append(Fixture(name: "shardAmp", recipe: shardAmp(), settings: 3, moves: [m(0, .amplitude, -1)],
                              changed: 1,
                              contrast: contrast(m(0, .amplitude, 1), .crestOutsideWindow(gate: 0, radius: 116)),
                              ideas: [.amplitudeDial, .shard]))
        var fixedMoves: [Move] = [m(1, .amplitude, 1)]
        fixedMoves.append(contentsOf: repeated(m(1, .twist, -1), 2))
        result.append(Fixture(name: "fixedLens", recipe: fixedLens(), settings: 48, moves: fixedMoves, changed: 2,
                              contrast: contrast(m(1, .amplitude, 1), .crestOutsideWindow(gate: 0, radius: 178)),
                              ideas: [.fixedLens, .twoModes, .amplitudeDial, .twistDial, .shard]))
        var twoMoves: [Move] = repeated(m(0, .twist, 1), 4)
        twoMoves.append(m(1, .petals, 1))
        result.append(Fixture(name: "twoLens", recipe: twoLens(), settings: 48, moves: twoMoves, changed: 2,
                              contrast: contrast(m(0, .twist, 1), .gateMissed(gate: 0)),
                              ideas: [.twistDial, .petalDial, .twoModes, .shard]))
        var twinMoves: [Move] = repeated(m(0, .twist, 1), 4)
        twinMoves.append(m(1, .amplitude, 1))
        twinMoves.append(contentsOf: repeated(m(1, .twist, 1), 9))
        result.append(Fixture(name: "twins", recipe: twins(), settings: 1_152, moves: twinMoves, changed: 3,
                              contrast: contrast(m(0, .twist, 1), .gateMissed(gate: 0)),
                              ideas: [.twistDial, .amplitudeDial, .shard, .twoModes, .fixedLens, .twinTwists,
                                      .threeModes]))
        var threeMoves: [Move] = repeated(m(0, .twist, -1), 3)
        threeMoves.append(contentsOf: repeated(m(1, .twist, -1), 4))
        result.append(Fixture(name: "threeLens", recipe: threeLens(), settings: 576, moves: threeMoves, changed: 2,
                              contrast: contrast(m(0, .twist, 1), .gateMissed(gate: 0)),
                              ideas: [.twistDial, .twinTwists, .twoModes, .threeModes, .fixedLens, .shard]))
        var fourMoves: [Move] = repeated(m(0, .twist, 1), 6)
        fourMoves.append(m(2, .amplitude, 1))
        fourMoves.append(contentsOf: repeated(m(3, .twist, 1), 3))
        result.append(Fixture(name: "four", recipe: four(), settings: 1_152, moves: fourMoves, changed: 3,
                              contrast: contrast(m(0, .twist, 1), .crestOutsideWindow(gate: 0, radius: 202)),
                              ideas: [.twistDial, .amplitudeDial, .shard, .twoModes, .fixedLens, .twinTwists,
                                      .threeModes, .fourModes]))
        var againMoves: [Move] = repeated(m(0, .twist, -1), 5)
        againMoves.append(contentsOf: repeated(m(2, .twist, 1), 5))
        result.append(Fixture(name: "fourAgain", recipe: fourAgain(), settings: 1_152, moves: againMoves, changed: 2,
                              contrast: contrast(m(0, .twist, 1), .crestOutsideWindow(gate: 1, radius: 183)),
                              ideas: [.twistDial, .amplitudeDial, .shard, .twoModes, .fixedLens, .twinTwists,
                                      .threeModes, .fourModes]))
        return result
    }

    // MARK: Counterexamples (spec §Counterexamples, base 100)

    /// Counterexample 1 with fixed twists: two lenses over petals 2, 3 (start 3, 3), amplitude 2, twist 0; target
    /// petals 2, 3; exact windows 164, 122, 122 at spokes 0, 9, 15. 4 settings, 2 solutions (the swap).
    static func swapFixed() -> PolarRecipe {
        recipe(100, [lens(3, [2, 3], 2, [2], 0, turns: false), lens(3, [2, 3], 2, [2], 0, turns: false)],
               gates: [[0, 164, 164], [9, 122, 122], [15, 122, 122]], target: [[2, 2, 0], [3, 2, 0]],
               idea: .petalDial, note: "Two lenses that trade places.")
    }

    /// Counterexample 1 with both twists free: petals 2, 3 from twists 0, 0 to 0, 5; exact windows 156, 146, 100 at
    /// spokes 1, 10, 17. 2,304 settings, 2 solutions (the swap).
    static func swapFree() -> PolarRecipe {
        recipe(100, [lens(2, [2, 3], 2, [2], 0, turns: true), lens(3, [2, 3], 2, [2], 0, turns: true)],
               gates: [[1, 156, 156], [10, 146, 146], [17, 100, 100]], target: [[2, 2, 0], [3, 2, 5]])
    }

    /// Counterexample 2: one lens of 3 petals (fixed), amplitude 1 of 1 … 4, twist from 0; target amplitude 3, twist
    /// 0; windows 148 ± `w` at spokes 0, 8, 16.
    static func ladder(_ w: Int) -> PolarRecipe {
        recipe(100, [lens(3, [3], 1, [1, 2, 3, 4], 0, turns: true)],
               gates: [[0, 148 - w, 148 + w], [8, 148 - w, 148 + w], [16, 148 - w, 148 + w]], target: [[3, 3, 0]])
    }

    /// Counterexample 3: lens 0 (2 petals, amplitude 4, twist 0) fixed, lens 1 (1 petal, amplitude 1) with a twist
    /// from 0 to 3; exact windows 175 and 153 at spokes 0 and 12; `shardRows` added.
    static func mirror(_ shardRows: [[Int]] = []) -> PolarRecipe {
        recipe(100, [lens(2, [2], 4, [4], 0, turns: false), lens(1, [1], 1, [1], 0, turns: true)],
               gates: [[0, 175, 175], [12, 153, 153]], shards: shardRows, target: [[2, 4, 0], [1, 1, 3]])
    }

    /// 19 repair rounds: lens 0 (2 petals, amplitude 1 of 1, 3, twist 20), lens 1 (5 petals, amplitude 1 of 1, 4,
    /// twist 2 to 23), wide windows at the target's crests 0, 5, 9, 14, 19. 2,304 settings, 46 solutions; the model's
    /// rounds narrow gate 0 only and need 19 rounds to a unique level (10 solutions remain after 16).
    static func slowRepair() -> PolarRecipe {
        recipe(135, [lens(2, [2], 1, [1, 3], 20, turns: true), lens(5, [5], 1, [1, 4], 2, turns: true)],
               gates: [[0, 1, 358], [5, 1, 335], [9, 1, 363], [14, 1, 342], [19, 1, 351]],
               target: [[2, 1, 20], [5, 1, 23]])
    }

    /// No certificate: three twist dials and amplitude dials of 4 and 2 values (110,592 settings) with windows 1 …
    /// 511, so no prefix is cut and every setting is a certificate entry; 168 settings solve.
    static func uncertifiable() -> PolarRecipe {
        recipe(132, [lens(1, [1], 2, [1, 2, 3, 4], 0, turns: true), lens(2, [2], 1, [1, 2], 0, turns: true),
                     lens(3, [3], 1, [1], 5, turns: true)],
               gates: [[0, 1, 511], [8, 1, 511], [16, 1, 511]], target: [[1, 2, 0], [2, 1, 0], [3, 1, 0]])
    }

    // MARK: Helpers

    /// The level of `recipe` with id "pw-test" and `budget`, or nil (recorded as an issue).
    static func build(_ recipe: PolarRecipe, budget: Int = 60) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "pw-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    /// "accepted" or the rejection key of `recipe` at budget 60 with `moves` and its slack (or `target`).
    static func outcome(_ recipe: PolarRecipe, target: PolarSetting? = nil,
                        moves: ClosedRange<Int> = 1...60) -> String {
        guard let level = build(recipe) else { return "refused" }
        switch Compiler.accept(level, target: target ?? recipe.target, moves: moves, slack: recipe.slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The solver's witness of `recipe` (nil, recorded, when it is not solved).
    static func solvedWitness(_ recipe: PolarRecipe) -> PolarWitness? {
        guard let level = build(recipe) else { return nil }
        do {
            if case .solved(let witness) = try PolarWaveglassSolver.solve(level, start: nil,
                                                                          budget: Compiler.workBudget) {
                return witness
            }
        } catch {
            Issue.record("solve refused: \(error)")
        }
        Issue.record("not solved")
        return nil
    }

    /// The solution count the solver reports for `recipe` (0 when it is not solved or trivial).
    static func solutionCount(_ recipe: PolarRecipe) -> Int {
        solvedWitness(recipe)?.solutionCount ?? 0
    }

    /// The domain size of each variable of `level`, in `PolarWaveglassRim.variables` order.
    static func sizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for variable in Rim.variables(level) { result.append(Rim.domain(level, variable).count) }
        return result
    }

    /// Every setting of `level` (odometer order over the variables' domains, the last variable fastest) that
    /// `physicalJudge` solves, as domain-index vectors; nil above ``bruteCap`` settings. `judge` must agree on each
    /// setting (no level here is `certifiedImpossible`).
    static func bruteSolutions(_ level: Level) -> [[Int]]? {
        let domainSizes: [Int] = sizes(level)
        var total: Int = 1
        for size in domainSizes {
            total *= size
            if total > bruteCap { return nil }
        }
        var values: [Int] = Array(repeating: 0, count: domainSizes.count)
        var result: [[Int]] = []
        for _ in 0..<total {
            if let candidate = Rim.setting(level, values: values) {
                let physical: Bool = Rim.physicalJudge(level, candidate) == .solved
                #expect(physical == (Rim.judge(level, candidate) == .solved))
                if physical { result.append(values) }
            } else {
                Issue.record("vector \(values) is not a setting")
            }
            var position: Int = domainSizes.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < domainSizes[position] { break }
                values[position] = 0
                position -= 1
            }
        }
        return result
    }

    /// An accepted witness: unique, its move count the dial steps, it replays at budget moves + `slack`, its contrast
    /// fails the judgement with the reported reason, its certificate re-checks to 1 and the brute force (when small
    /// enough) finds exactly its target.
    static func confirmAccepted(_ level: Level, witness: PolarWitness, slack: Int) {
        #expect(witness.solutionCount == 1)
        #expect(Rim.dialSteps(level, from: level.startSetting, to: witness.target) == witness.moveCount)
        if let final = try? Level(id: level.id, base: level.base, lenses: level.lenses, gates: level.gates,
                                  shards: level.shards, budget: witness.moveCount + slack) {
            #expect(PolarWaveglassReplay.verify(final, witness: witness))
        } else {
            Issue.record("budget \(witness.moveCount + slack) refused")
        }
        let puzzle: PolarWaveglassPuzzle = PolarWaveglassPuzzle(level: level)
        if let contrast = witness.contrast {
            if let moved = puzzle.apply(contrast.move, to: witness.target) {
                #expect(Rim.physicalJudge(level, moved) == contrast.reason)
            } else {
                Issue.record("contrast move refused")
            }
        } else {
            Issue.record("accepted without a contrast")
        }
        if let certificate = witness.certificate {
            do {
                #expect(try PolarWaveglassReplay.verifyCertificate(level, certificate) == 1)
            } catch {
                Issue.record("certificate refused: \(error)")
            }
        } else {
            Issue.record("accepted without a certificate")
        }
        if let solutions = bruteSolutions(level) {
            #expect(solutions.count == 1)
            if solutions.count == 1 { #expect(Rim.setting(level, values: solutions[0]) == witness.target) }
        }
    }

    /// The first rejection or nil of a typed-throws compiler call.
    static func refusal(_ body: () throws(PolarCurriculumError) -> Void) -> PolarCurriculumError? {
        let result: Result<Void, PolarCurriculumError> = Result { () throws(PolarCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    // MARK: Construction

    @Test func recipesBuildExactLevels() throws {
        for fixture in Self.fixtures() {
            let recipe: PolarRecipe = fixture.recipe
            let level: Level = try Compiler.level(from: recipe, id: "pw-test", budget: 17)
            #expect(level.id == "pw-test", "\(fixture.name)")
            #expect(level.budget == 17, "\(fixture.name)")
            #expect(level.base == recipe.base, "\(fixture.name)")
            #expect(level.lenses == recipe.lenses, "\(fixture.name)")
            #expect(level.gates == recipe.gates, "\(fixture.name)")
            #expect(level.shards == recipe.shards, "\(fixture.name)")
            #expect(!level.certifiedImpossible, "\(fixture.name)")
            #expect(level.startSetting == recipe.start, "\(fixture.name)")
            #expect(level.settingCount == fixture.settings, "\(fixture.name)")
            // The target is not read.
            let other: PolarRecipe = Self.with(recipe, target: recipe.start)
            #expect(try Compiler.level(from: other, id: "pw-test", budget: 17) == level, "\(fixture.name)")
        }
    }

    @Test func levelRefusalsPassThrough() {
        do {
            _ = try Compiler.level(from: Self.twist(), id: "PW", budget: 60)
            Issue.record("bad id accepted")
        } catch {
            #expect(error.reasonCode == "r3-g09.id")
        }
        do {
            _ = try Compiler.level(from: Self.twist(), id: "pw-test", budget: 61)
            Issue.record("budget 61 accepted")
        } catch {
            #expect(error.reasonCode == "r3-g09.budget")
        }
        let wide: PolarRecipe = Self.with(Self.twist(), gates: Self.gates([[0, 112, 512]]), shards: [])
        do {
            _ = try Compiler.level(from: wide, id: "pw-test", budget: 60)
            Issue.record("window 512 accepted")
        } catch {
            #expect(error.reasonCode == "r3-g09.window")
        }
    }

    // MARK: Generation

    /// Checks one generated recipe against `shape` and every rule of research D2, restated independently.
    static func confirmGenerated(_ recipe: PolarRecipe, shape: PolarBandShape, band: Int) {
        guard let level = build(recipe) else { return }
        let target: PolarSetting = recipe.target
        let lenses: Int = level.lenses.count
        #expect(shape.lenses.contains(lenses), "band \(band)")
        #expect(shape.dials.contains(Rim.variables(level).count), "band \(band)")
        var twistDials: Int = 0
        var reach: Int = 0
        for index in 0..<lenses {
            let item: Lens = level.lenses[index]
            if item.twistAdjustable {
                twistDials += 1
                #expect(shape.kinds.contains(.twist), "band \(band)")
            }
            if item.petalsAdjustable {
                #expect(shape.kinds.contains(.petals), "band \(band): a petal dial")
                #expect(shape.listSizes.contains(item.allowedPetals.count), "band \(band)")
            } else {
                #expect(item.allowedPetals.count == 1, "band \(band)")
            }
            if item.amplitudeAdjustable {
                #expect(shape.kinds.contains(.amplitude), "band \(band)")
                #expect(item.allowedAmplitudes.count <= shape.listSizes.upperBound, "band \(band)")
                #expect(item.allowedAmplitudes.count >= min(shape.listSizes.lowerBound, shape.maxAmplitude))
            } else {
                #expect(item.allowedAmplitudes.count == 1, "band \(band)")
            }
            #expect(item.largestAmplitude <= shape.maxAmplitude, "band \(band)")
            #expect(item.allowedPetals.contains(target.petals[index]), "band \(band)")
            #expect(item.allowedAmplitudes.contains(target.amplitudes[index]), "band \(band)")
            if !item.twistAdjustable { #expect(item.twist == target.twists[index], "band \(band)") }
            for other in 0..<index { #expect(target.petals[other] != target.petals[index], "band \(band)") }
            reach += 16 * item.largestAmplitude
        }
        #expect(twistDials <= shape.twistDials, "band \(band)")
        #expect(level.base - reach >= 8 && level.base - reach <= 32 && level.base <= 255, "band \(band)")
        // Gates: exactly the target's crests in spoke order, windows within the shape's half widths.
        let rim: [Int] = Rim.radii(level, target)
        let crests: [Int] = CyclicProfile.crests(rim)
        #expect(crests.count >= 1 && crests.count <= 12, "band \(band)")
        var spokes: [Int] = []
        for gate in level.gates {
            spokes.append(gate.spoke)
            let radius: Int = rim[gate.spoke]
            #expect(gate.lo <= radius && radius <= gate.hi, "band \(band)")
            #expect(radius - gate.lo <= shape.halfWidth.upperBound, "band \(band)")
            #expect(gate.hi - radius <= shape.halfWidth.upperBound, "band \(band)")
        }
        #expect(spokes == crests, "band \(band)")
        // Shards: distinct sectors, sorted, clear of the target's sweeps.
        #expect(shape.shards.contains(level.shards.count), "band \(band)")
        var sectors: Set<Int> = []
        for index in 0..<level.shards.count {
            let shard: Shard = level.shards[index]
            #expect(sectors.insert(shard.sector).inserted, "band \(band): a repeated sector")
            if index > 0 { #expect(level.shards[index - 1].sector < shard.sector, "band \(band)") }
            let first: Int = rim[shard.sector]
            let second: Int = rim[(shard.sector + 1) % 24]
            #expect(shard.hi < min(first, second) || shard.lo > max(first, second), "band \(band)")
        }
        // Target, start, slack.
        #expect(Compiler.twinRule(level, target: target) == nil, "band \(band)")
        #expect(PolarWaveglassPuzzle(level: level).isBoard(target), "band \(band)")
        #expect(Rim.judge(level, target) == .solved, "band \(band)")
        #expect(level.startSetting != target, "band \(band)")
        #expect(Rim.judge(level, level.startSetting) != .solved, "band \(band)")
        if let steps = Rim.dialSteps(level, from: level.startSetting, to: target) {
            #expect(shape.moves.contains(steps), "band \(band) steps \(steps)")
        } else {
            Issue.record("band \(band): no dial steps to the target")
        }
        #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil, "band \(band)")
        if band == 0 {
            let ideas: Set<PolarIdea> = Compiler.ideas(level)
            #expect(!ideas.contains(.petalDial) && !ideas.contains(.shard), "band 1 ideas \(ideas)")
            #expect(Compiler.isTaught(ideas, band: 0))
        }
    }

    /// The first ``recipesPerShape`` recipes of seeded draws for band `band` of the standard shapes.
    static func confirmShape(band: Int) {
        let shape: PolarBandShape = Manifest.standardShapes[band]
        var found: Int = 0
        var draw: Int = 0
        while found < recipesPerShape && draw < drawLimit {
            let drawSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(band * drawLimit + draw))
            draw += 1
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            guard let recipe = Compiler.generate(shape, random: &random) else { continue }
            found += 1
            confirmGenerated(recipe, shape: shape, band: band)
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            let repeated: PolarRecipe? = Compiler.generate(shape, random: &again)
            #expect(repeated == recipe, "band \(band): the same seed gives another recipe")
            #expect(again == random, "band \(band): the same seed leaves another state")
        }
        #expect(found == recipesPerShape, "band \(band): \(found) recipes in \(draw) draws")
    }

    @Test func generationBand1() { Self.confirmShape(band: 0) }

    @Test func generationBand2() { Self.confirmShape(band: 1) }

    @Test func generationBand3() { Self.confirmShape(band: 2) }

    @Test func generationBand4() { Self.confirmShape(band: 3) }

    @Test func generationBand5() { Self.confirmShape(band: 4) }

    /// `shape` with another lens range and maximum amplitude.
    static func reshaped(_ shape: PolarBandShape, lenses: ClosedRange<Int>? = nil, maxAmplitude: Int? = nil,
                         kinds: [PolarDial]? = nil, shards: ClosedRange<Int>? = nil, moves: ClosedRange<Int>? = nil,
                         attempts: Int? = nil) -> PolarBandShape {
        PolarBandShape(name: shape.name, lenses: lenses ?? shape.lenses, dials: shape.dials,
                       twistDials: shape.twistDials, kinds: kinds ?? shape.kinds, listSizes: shape.listSizes,
                       maxAmplitude: maxAmplitude ?? shape.maxAmplitude, shards: shards ?? shape.shards,
                       halfWidth: shape.halfWidth, moves: moves ?? shape.moves, slack: shape.slack,
                       attempts: attempts ?? shape.attempts)
    }

    @Test func generationRefusesAShapeOutsideTheLevelRanges() {
        let base: PolarBandShape = Manifest.standardShapes[4]
        let shapes: [PolarBandShape] = [Self.reshaped(base, lenses: 3...5), Self.reshaped(base, maxAmplitude: 5),
                                        Self.reshaped(base, kinds: []), Self.reshaped(base, shards: 2...25),
                                        Self.reshaped(base, moves: 0...12)]
        for shape in shapes {
            var random: SeededRandom = SeededRandom(seed: Self.seed)
            let before: SeededRandom = random
            #expect(Compiler.generate(shape, random: &random) == nil)
            #expect(random == before)
        }
    }

    // MARK: Twin rules (spec counterexample 1 and the crest rule)

    /// The first twin rule `recipe` breaks at its target (nil when none; "refused" for a refused level).
    static func rule(_ recipe: PolarRecipe) -> String? {
        guard let level = build(recipe) else { return "refused" }
        return Compiler.twinRule(level, target: recipe.target)
    }

    @Test func twinRulesOnFixedDisks() {
        // The swap, twists fixed and twists free.
        #expect(Self.rule(Self.swapFixed()) == "swap")
        #expect(Self.rule(Self.swapFree()) == "swap")
        // Lists that do not hold each other's values, and fixed twists that differ.
        let oneWay: PolarRecipe = Self.recipe(
            100, [Self.lens(2, [2, 3], 2, [2], 0, turns: false), Self.lens(3, [3, 5], 2, [2], 0, turns: false)],
            gates: [[0, 164, 164], [9, 122, 122], [15, 122, 122]], target: [[2, 2, 0], [3, 2, 0]])
        #expect(Self.rule(oneWay) == nil)
        let apart: PolarRecipe = Self.recipe(
            100, [Self.lens(2, [2, 3], 2, [2], 0, turns: false), Self.lens(3, [2, 3], 2, [2], 5, turns: false)],
            gates: [[1, 156, 156], [10, 146, 146], [17, 100, 100]], target: [[2, 2, 0], [3, 2, 5]])
        #expect(Self.rule(apart) == nil)
        // A plateau: 2 petals at the odd twist 1 (radii 130, 130 at spokes 0, 1) has no strict crest.
        let plateau: PolarRecipe = Self.recipe(100, [Self.lens(2, [2], 2, [2], 1, turns: false)],
                                               gates: [[0, 1, 511]], target: [[2, 2, 1]])
        #expect(Self.rule(plateau) == "crests")
        // A flat rim: two 1-petal lenses of amplitude 2, twists 0 and 12, cancel at every spoke.
        let flat: PolarRecipe = Self.recipe(
            100, [Self.lens(1, [1], 2, [2], 0, turns: false), Self.lens(1, [1], 2, [2], 12, turns: false)],
            gates: [[0, 1, 511]], target: [[1, 2, 0], [1, 2, 12]])
        #expect(Self.rule(flat) == "crests")
        // Every fixed recipe keeps both rules.
        for fixture in Self.fixtures() { #expect(Self.rule(fixture.recipe) == nil, "\(fixture.name)") }
    }

    @Test func counterexample1SwapHasNoSeparator() throws {
        // Twists fixed: 4 settings, the target and its swap solve with identical radii.
        let fixed: PolarRecipe = Self.swapFixed()
        let level: Level = try #require(Self.build(fixed))
        #expect(level.settingCount == 4)
        let witness: PolarWitness = try #require(Self.solvedWitness(fixed))
        #expect(witness.solutionCount == 2)
        let certificate: ProductRefutation = try #require(witness.certificate)
        #expect(certificate.solutions == [[0, 1], [1, 0]])
        let goal: [Int] = try #require(Compiler.domainVector(level, fixed.target))
        #expect(goal == [0, 1])
        let rival: PolarSetting = try #require(Compiler.competitor(level, goal: goal,
                                                                   solutions: certificate.solutions))
        #expect(rival == Self.setting([[3, 2, 0], [2, 2, 0]]))
        #expect(Rim.radii(level, rival) == Rim.radii(level, fixed.target))
        #expect(Compiler.repair(fixed, competitor: rival, maxShards: 24) == nil)
        switch Compiler.repaired(fixed, maxShards: 24) {
        case .success: Issue.record("the swap repaired")
        case .failure(let rejection): #expect(rejection.reason == "ambiguous")
        }
        #expect(Self.outcome(fixed) == "ambiguous")
        // Both twists free: 2,304 settings, again exactly the target and its swap.
        let free: PolarRecipe = Self.swapFree()
        let freeLevel: Level = try #require(Self.build(free))
        #expect(freeLevel.settingCount == 2_304)
        let freeWitness: PolarWitness = try #require(Self.solvedWitness(free))
        #expect(freeWitness.solutionCount == 2)
        let freeCertificate: ProductRefutation = try #require(freeWitness.certificate)
        #expect(freeCertificate.solutions == [[0, 0, 1, 5], [1, 5, 0, 0]])
        let swapped: PolarSetting = Self.setting([[3, 2, 5], [2, 2, 0]])
        #expect(Rim.radii(freeLevel, swapped) == Rim.radii(freeLevel, free.target))
        #expect(Compiler.repair(free, competitor: swapped, maxShards: 24) == nil)
        #expect(Self.outcome(free) == "ambiguous")
    }

    // MARK: Repair (spec counterexamples 2 and 3)

    @Test func counterexample2WindowLadder() {
        let widths: [Int] = [0, 2, 3, 11, 12, 15, 16]
        let counts: [Int] = [1, 1, 3, 3, 5, 5, 7]
        for index in 0..<widths.count {
            #expect(Self.solutionCount(Self.ladder(widths[index])) == counts[index], "w = \(widths[index])")
        }
    }

    @Test func counterexample2RepairNarrowsGateZeroInFourRounds() throws {
        // Competitors in certificate order: amplitude 2 (radius 132), twist 1 (145), amplitude 4 (164), amplitude 4
        // at twist 1 (160); gate 0 becomes 133 … 164, 146 … 164, 146 … 163, 146 … 159; 6, 4, 3, 1 solutions remain.
        let rivals: [PolarSetting] = [Self.setting([[3, 2, 0]]), Self.setting([[3, 3, 1]]),
                                      Self.setting([[3, 4, 0]]), Self.setting([[3, 4, 1]])]
        let windows: [[Int]] = [[133, 164], [146, 164], [146, 163], [146, 159]]
        let remaining: [Int] = [6, 4, 3, 1]
        var current: PolarRecipe = Self.ladder(16)
        for round in 0..<rivals.count {
            let level: Level = try #require(Self.build(current))
            let witness: PolarWitness = try #require(Self.solvedWitness(current))
            let certificate: ProductRefutation = try #require(witness.certificate)
            let goal: [Int] = try #require(Compiler.domainVector(level, current.target))
            let rival: PolarSetting? = Compiler.competitor(level, goal: goal, solutions: certificate.solutions)
            #expect(rival == rivals[round], "round \(round + 1)")
            current = try #require(Compiler.repair(current, competitor: rivals[round], maxShards: 24))
            #expect(current.gates[0] == Gate(spoke: 0, lo: windows[round][0], hi: windows[round][1]))
            #expect(current.gates[1] == Gate(spoke: 8, lo: 132, hi: 164) && current.shards.isEmpty)
            #expect(Self.solutionCount(current) == remaining[round], "round \(round + 1)")
        }
        switch Compiler.repaired(Self.ladder(16), maxShards: 24) {
        case .success(let found): #expect(found == current)
        case .failure(let rejection): Issue.record("repair rejected: \(rejection.reason)")
        }
        #expect(Self.outcome(current) == "accepted")
    }

    @Test func counterexample3MirrorNeedsTheSectorZeroShard() throws {
        let recipe: PolarRecipe = Self.mirror()
        let level: Level = try #require(Self.build(recipe))
        let witness: PolarWitness = try #require(Self.solvedWitness(recipe))
        #expect(witness.solutionCount == 2)
        #expect(witness.certificate?.solutions == [[3], [21]])
        let twin: PolarSetting = Self.setting([[2, 4, 0], [1, 1, 21]])
        // The same crest radii at both gates, 3 steps from the start as the target is.
        let wanted: [Int] = Rim.radii(level, recipe.target)
        let rival: [Int] = Rim.radii(level, twin)
        #expect(wanted[0] == 175 && rival[0] == 175 && wanted[12] == 153 && rival[12] == 153)
        #expect(Rim.dialSteps(level, from: level.startSetting, to: twin) == 3)
        #expect(Rim.dialSteps(level, from: level.startSetting, to: recipe.target) == 3)
        let fixed: PolarRecipe = try #require(Compiler.repair(recipe, competitor: twin, maxShards: 1))
        #expect(fixed.shards == Self.shards([[0, 164, 169]]))
        #expect(fixed.gates == recipe.gates)
        #expect(Self.solutionCount(fixed) == 1)
        switch Compiler.repaired(recipe, maxShards: 1) {
        case .success(let found): #expect(found == fixed)
        case .failure(let rejection): Issue.record("repair rejected: \(rejection.reason)")
        }
        #expect(Self.outcome(fixed) == "accepted")
        // No shard left, and the needed shard already present.
        #expect(Compiler.repair(recipe, competitor: twin, maxShards: 0) == nil)
        switch Compiler.repaired(recipe, maxShards: 0) {
        case .success: Issue.record("repaired without a shard")
        case .failure(let rejection): #expect(rejection.reason == "ambiguous")
        }
        #expect(Compiler.repair(Self.mirror([[0, 164, 169]]), competitor: twin, maxShards: 24) == nil)
    }

    @Test func repairRefusesWithoutASeparator() {
        let recipe: PolarRecipe = Self.mirror()
        // A competitor equal to the target, and one that is not a board (twist 24, a moved fixed lens).
        #expect(Compiler.repair(recipe, competitor: recipe.target, maxShards: 24) == nil)
        #expect(Compiler.repair(recipe, competitor: Self.setting([[2, 4, 0], [1, 1, 24]]), maxShards: 24) == nil)
        #expect(Compiler.repair(recipe, competitor: Self.setting([[2, 4, 1], [1, 1, 21]]), maxShards: 24) == nil)
        #expect(Compiler.repair(recipe, competitor: Self.setting([[2, 4, 0]]), maxShards: 24) == nil)
    }

    @Test func sixteenRoundsWithoutUniquenessAreAmbiguous() throws {
        let start: PolarRecipe = Self.slowRepair()
        #expect(Self.solutionCount(start) == 46)
        switch Compiler.repaired(start, maxShards: 24) {
        case .success: Issue.record("repaired within 16 rounds")
        case .failure(let rejection): #expect(rejection.reason == "ambiguous")
        }
        // The same rounds by hand: 10 solutions after 16 rounds, unique after 19 (gate 0 at 154 … 161).
        var current: PolarRecipe = start
        for round in 1...19 {
            let level: Level = try #require(Self.build(current))
            let witness: PolarWitness = try #require(Self.solvedWitness(current))
            let certificate: ProductRefutation = try #require(witness.certificate)
            let goal: [Int] = try #require(Compiler.domainVector(level, current.target))
            let rival: PolarSetting = try #require(Compiler.competitor(level, goal: goal,
                                                                       solutions: certificate.solutions))
            current = try #require(Compiler.repair(current, competitor: rival, maxShards: 24))
            if round == 16 { #expect(Self.solutionCount(current) == 10) }
        }
        #expect(current.gates[0] == Gate(spoke: 0, lo: 154, hi: 161))
        #expect(current.shards.isEmpty)
        #expect(Self.solutionCount(current) == 1)
    }

    @Test func noCertificateIsUncertified() throws {
        let recipe: PolarRecipe = Self.uncertifiable()
        let level: Level = try #require(Self.build(recipe))
        #expect(level.settingCount == 110_592)
        switch Compiler.repaired(recipe, maxShards: 24) {
        case .success: Issue.record("repaired without a certificate")
        case .failure(let rejection): #expect(rejection.reason == "uncertified")
        }
        #expect(Self.outcome(recipe) == "uncertified")
    }

    // MARK: Acceptance

    @Test func fixturesAreAcceptedExactly() throws {
        for fixture in Self.fixtures() {
            let level: Level = try Compiler.level(from: fixture.recipe, id: "pw-test", budget: 60)
            switch Compiler.accept(level, target: fixture.recipe.target, moves: 1...60, slack: fixture.recipe.slack) {
            case .success(let witness):
                #expect(witness.target == fixture.recipe.target, "\(fixture.name)")
                #expect(witness.moves == fixture.moves, "\(fixture.name)")
                #expect(witness.changedVariables == fixture.changed, "\(fixture.name)")
                #expect(witness.contrast == fixture.contrast, "\(fixture.name)")
                Self.confirmAccepted(level, witness: witness, slack: fixture.recipe.slack)
            case .failure(let rejection):
                Issue.record("\(fixture.name) rejected: \(rejection.reason)")
            }
        }
    }

    @Test func acceptanceRejectsWithEachReachableReason() throws {
        // targetFails before the solve: a target the judgement fails, and one that is not a board.
        #expect(Self.outcome(Self.twist(), target: Self.setting([[3, 2, 1]])) == "targetFails")
        #expect(Self.outcome(Self.twist(), target: Self.setting([[3, 2, 0], [3, 2, 0]])) == "targetFails")
        #expect(Self.outcome(Self.twist(), target: Self.setting([[3, 3, 0]])) == "targetFails")
        // trivial: the start already solves.
        let solvedStart: PolarRecipe = Self.with(Self.twist(), lenses: [Self.started(Self.twist().lenses[0],
                                                                                      twist: 0)])
        #expect(Self.outcome(solvedStart) == "trivial")
        // ambiguous: spec counterexample 1 without repair.
        #expect(Self.outcome(Self.swapFixed()) == "ambiguous")
        // outOfBand: a band-4 start one step from the target (lens 0 at twist 3 of 4).
        let band4: PolarBandShape = Manifest.standardShapes[3]
        #expect(band4.moves.lowerBound > 1)
        let near: PolarRecipe = Self.with(Self.twins(start: [[1, 2, 3], [3, 2, 9], [5, 2, 11]]), slack: band4.slack)
        let nearWitness: PolarWitness = try #require(Self.solvedWitness(near))
        #expect(nearWitness.moveCount == 1 && nearWitness.solutionCount == 1)
        #expect(Self.outcome(near, moves: band4.moves) == "outOfBand")
        #expect(Self.outcome(near) == "accepted")
        // overBudget: two steps and slack 59; accepted at slack 58.
        #expect(Self.outcome(Self.with(Self.twist(), slack: 59)) == "overBudget")
        #expect(Self.outcome(Self.with(Self.twist(), slack: 58)) == "accepted")
        // unverified: slack −1 rebuilds the level with budget 1 below its 2 steps, so the play refuses the replay.
        #expect(Self.outcome(Self.with(Self.twist(), slack: -1)) == "unverified")
        // uncertified: see noCertificateIsUncertified. unsolvable, undecided, a witness of another target and
        // noContrast cannot follow from a target that solves (checked first) on a level of at most 1,000,000 settings
        // under the 4,000,000 work budget; a thrown PolarSolverError (budget or start) cannot follow from the fixed
        // budget and the level's own start.
    }

    @Test func seededCandidatesGiveKnownKeysDuplicatesAndUntaught() {
        let shapes: [PolarBandShape] = Manifest.standardShapes
        var accepted: CurriculumCandidate<Compiler.Accepted>? = nil
        var acceptedSeed: UInt64 = 0
        for attempt in 0..<Self.candidateAttempts {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(10_000 + attempt))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            switch Compiler.candidate(shapes[0], band: 0, random: &random, seen: []) {
            case .success(let found):
                if accepted == nil {
                    accepted = found
                    acceptedSeed = drawSeed
                }
                #expect(found.order == found.value.witness.moveCount)
                #expect(shapes[0].moves.contains(found.order))
                if let level = Self.build(found.value.recipe) {
                    Self.confirmAccepted(level, witness: found.value.witness, slack: found.value.recipe.slack)
                    #expect(found.key == Compiler.geometryKey(level))
                }
            case .failure(let rejection):
                #expect(Self.keys.contains(rejection.reason), "unknown key \(rejection.reason)")
            }
        }
        guard let first = accepted else {
            Issue.record("no band-1 candidate accepted in \(Self.candidateAttempts) attempts")
            return
        }
        for known in [first.key, first.fingerprint] {
            var random: SeededRandom = SeededRandom(seed: acceptedSeed)
            switch Compiler.candidate(shapes[0], band: 0, random: &random, seen: [known]) {
            case .success: Issue.record("a seen key accepted")
            case .failure(let rejection): #expect(rejection.reason == "duplicate")
            }
        }
        // Band-2 disks always hold a shard, an idea band 1 has not introduced.
        var untaught: Int = 0
        for attempt in 0..<Self.candidateAttempts {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(20_000 + attempt))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            switch Compiler.candidate(shapes[1], band: 0, random: &random, seen: []) {
            case .success: Issue.record("a shard accepted in band 1")
            case .failure(let rejection):
                #expect(Self.keys.contains(rejection.reason), "unknown key \(rejection.reason)")
                if rejection.reason == "untaught" { untaught += 1 }
            }
        }
        #expect(untaught >= 1)
    }

    // MARK: Geometry key

    /// `recipe`'s level parts rotated by `k` spokes: spoke s → s + k, sector → sector + k, every start twist
    /// t → t + petals · k (the lens's start petals) and target twist t → t + petals · k, all mod 24; gates and shards
    /// re-sorted.
    static func rotated(_ recipe: PolarRecipe, by k: Int) -> PolarRecipe {
        var lenses: [Lens] = []
        for item in recipe.lenses {
            lenses.append(Self.started(item, twist: ((item.twist + item.petals * k) % 24 + 24) % 24))
        }
        var gateRows: [[Int]] = []
        for gate in recipe.gates { gateRows.append([(gate.spoke + k) % 24, gate.lo, gate.hi]) }
        gateRows.sort { (a: [Int], b: [Int]) -> Bool in a[0] < b[0] }
        var shardRows: [[Int]] = []
        for shard in recipe.shards { shardRows.append([(shard.sector + k) % 24, shard.lo, shard.hi]) }
        shardRows.sort { (a: [Int], b: [Int]) -> Bool in a[0] < b[0] }
        var target: [[Int]] = []
        for index in 0..<recipe.lenses.count {
            let petals: Int = recipe.target.petals[index]
            target.append([petals, recipe.target.amplitudes[index], (recipe.target.twists[index] + petals * k) % 24])
        }
        return Self.recipe(recipe.base, lenses, gates: gateRows, shards: shardRows, target: target)
    }

    /// `recipe`'s mirror image: spoke s → −s, sector k → −k − 1, every twist t → −t, all mod 24.
    static func reflected(_ recipe: PolarRecipe) -> PolarRecipe {
        var lenses: [Lens] = []
        for item in recipe.lenses { lenses.append(Self.started(item, twist: (24 - item.twist) % 24)) }
        var gateRows: [[Int]] = []
        for gate in recipe.gates { gateRows.append([(24 - gate.spoke) % 24, gate.lo, gate.hi]) }
        gateRows.sort { (a: [Int], b: [Int]) -> Bool in a[0] < b[0] }
        var shardRows: [[Int]] = []
        for shard in recipe.shards { shardRows.append([(47 - shard.sector) % 24, shard.lo, shard.hi]) }
        shardRows.sort { (a: [Int], b: [Int]) -> Bool in a[0] < b[0] }
        var target: [[Int]] = []
        for index in 0..<recipe.lenses.count {
            target.append([recipe.target.petals[index], recipe.target.amplitudes[index],
                           (24 - recipe.target.twists[index]) % 24])
        }
        return Self.recipe(recipe.base, lenses, gates: gateRows, shards: shardRows, target: target,
                           slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The geometry key of `recipe`'s level ("" when refused, recorded).
    static func key(_ recipe: PolarRecipe) -> String {
        guard let level = build(recipe) else { return "" }
        return Compiler.geometryKey(level)
    }

    /// A petal dial over 2, 4 (start 4, twist 5, target 2 petals at twist 2): windows 76 at spokes 1 and 13 and a
    /// shard (3, 80 … 84). Rotations by 0 and 12 spokes are admitted (2k ≡ 4k), by 6 is not.
    static func evenPetals() -> PolarRecipe {
        recipe(60, [lens(4, [2, 4], 1, [1], 5, turns: true)], gates: [[1, 76, 76], [13, 76, 76]],
               shards: [[3, 80, 84]], target: [[2, 1, 2]])
    }

    @Test func geometryKeyIgnoresIdBudgetAndOrder() throws {
        let recipe: PolarRecipe = Self.fixedLens()
        let level: Level = try Compiler.level(from: recipe, id: "pw-a", budget: 60)
        let other: Level = try Compiler.level(from: recipe, id: "pw-b", budget: 9)
        #expect(Compiler.geometryKey(level) == Compiler.geometryKey(other))
        #expect(Compiler.geometryKey(level).count == 64)
        let reordered: Level = try Level(id: "pw-c", base: level.base, lenses: Array(level.lenses.reversed()),
                                         gates: level.gates, shards: Array(level.shards.reversed()), budget: 60)
        #expect(reordered.fingerprint != level.fingerprint)
        #expect(Compiler.geometryKey(reordered) == Compiler.geometryKey(level))
    }

    @Test func geometryKeyCoversTheReflectionAndAdmittedRotations() throws {
        for fixture in Self.fixtures() {
            let mirror: PolarRecipe = Self.reflected(fixture.recipe)
            let level: Level = try Compiler.level(from: fixture.recipe, id: "pw-test", budget: 60)
            let twin: Level = try Compiler.level(from: mirror, id: "pw-test", budget: 60)
            #expect(Compiler.geometryKey(twin) == Compiler.geometryKey(level), "\(fixture.name)")
            #expect(Self.solutionCount(mirror) == 1, "\(fixture.name)")
        }
        // Fixed petal counts admit every rotation (here 5 and 13 spokes); the rotated disks stay unique.
        let recipe: PolarRecipe = Self.fixedLens()
        let level: Level = try #require(Self.build(recipe))
        for k in [5, 13] {
            #expect(Compiler.admits(level.lenses, rotation: k))
            let turned: PolarRecipe = Self.rotated(recipe, by: k)
            let turnedLevel: Level = try #require(Self.build(turned))
            #expect(turnedLevel.fingerprint != level.fingerprint, "k = \(k)")
            #expect(Compiler.geometryKey(turnedLevel) == Compiler.geometryKey(level), "k = \(k)")
            #expect(Self.solutionCount(turned) == 1, "k = \(k)")
        }
        // A petal dial over 2, 4 admits 12 spokes (same key) but not 6 (another key).
        let even: PolarRecipe = Self.evenPetals()
        let evenLevel: Level = try #require(Self.build(even))
        #expect(Self.solutionCount(even) == 1)
        #expect(Compiler.admits(evenLevel.lenses, rotation: 12))
        #expect(!Compiler.admits(evenLevel.lenses, rotation: 6))
        #expect(Self.key(Self.rotated(even, by: 12)) == Self.key(even))
        #expect(Self.key(Self.rotated(even, by: 6)) != Self.key(even))
        // A petal dial over 2, 3, 5 admits no rotation but 0: by 1 spoke another (still unique) puzzle.
        let petal: PolarRecipe = Self.petal()
        let petalLevel: Level = try #require(Self.build(petal))
        for k in 1..<24 { #expect(!Compiler.admits(petalLevel.lenses, rotation: k), "k = \(k)") }
        let shifted: PolarRecipe = Self.rotated(petal, by: 1)
        #expect(Self.solutionCount(shifted) == 1)
        #expect(Self.key(shifted) != Self.key(petal))
    }

    @Test func geometryKeyChangesWithAWindowOrAShard() {
        let recipe: PolarRecipe = Self.fixedLens()
        var gates: [Gate] = recipe.gates
        gates[0] = Gate(spoke: 1, lo: 192, hi: 195)
        #expect(Self.key(Self.with(recipe, gates: gates, shards: recipe.shards)) != Self.key(recipe))
        let moved: [Shard] = Self.shards([[1, 162, 182], [11, 60, 66]])
        #expect(Self.key(Self.with(recipe, gates: recipe.gates, shards: moved)) != Self.key(recipe))
        let started: PolarRecipe = Self.with(recipe, lenses: [recipe.lenses[0],
                                                              Self.started(recipe.lenses[1], twist: 6)])
        #expect(Self.key(started) != Self.key(recipe))
    }

    // MARK: Ideas

    @Test func ideasFollowTheUseRules() throws {
        var covered: Set<PolarIdea> = []
        for fixture in Self.fixtures() {
            let level: Level = try Compiler.level(from: fixture.recipe, id: "pw-test", budget: 60)
            let ideas: Set<PolarIdea> = Compiler.ideas(level)
            #expect(ideas == fixture.ideas, "\(fixture.name)")
            #expect(!ideas.contains(.practice), "\(fixture.name)")
            covered.formUnion(ideas)
        }
        var expected: Set<PolarIdea> = Set(PolarIdea.allCases)
        expected.remove(.practice)
        #expect(covered == expected)
    }

    @Test func ideasAreIntroducedBandByBand() {
        let bands: [[PolarIdea]] = [[.twistDial, .amplitudeDial], [.petalDial, .shard], [.twoModes, .fixedLens],
                                    [.twinTwists, .threeModes], [.fourModes, .practice]]
        var covered: Set<PolarIdea> = []
        for band in 0..<bands.count {
            for idea in bands[band] {
                #expect(Compiler.introduction(of: idea) == band, "\(idea)")
                #expect(Compiler.isTaught([idea], band: band))
                if band > 0 { #expect(!Compiler.isTaught([idea], band: band - 1)) }
                covered.insert(idea)
            }
        }
        #expect(covered == Set(PolarIdea.allCases))
        // Every fixed recipe's ideas are taught by its own band (2 per band, in band order).
        let fixtures: [Fixture] = Self.fixtures()
        for index in 0..<fixtures.count {
            #expect(Compiler.isTaught(fixtures[index].ideas, band: index / 2), "\(fixtures[index].name)")
        }
    }

    // MARK: Compilation (small test manifest)

    /// A small shape: one lens, 2 dials of `kinds`, list sizes 2 … 3, windows ± 0 … 1, moves 2 … 5, slack 3,
    /// attempts 200.
    static func smallShape(_ name: String, kinds: [PolarDial], shards: ClosedRange<Int>) -> PolarBandShape {
        PolarBandShape(name: name, lenses: 1...1, dials: 2...2, twistDials: 1, kinds: kinds, listSizes: 2...3,
                       maxAmplitude: 4, shards: shards, halfWidth: 0...1, moves: 2...5, slack: 3, attempts: 200)
    }

    /// The 5 small shapes: band 1 amplitude and twist dials without shards (`shard` is introduced in band 2), bands
    /// 2 … 5 any two dials with 1 … 3 shards.
    static func smallShapes() -> [PolarBandShape] {
        var result: [PolarBandShape] = [smallShape("small-1", kinds: [.amplitude, .twist], shards: 0...0)]
        for band in 2...5 {
            result.append(smallShape("small-\(band)", kinds: [.petals, .amplitude, .twist], shards: 1...3))
        }
        return result
    }

    /// The small manifest with the fixed recipes (or `authored`) and the fixed seed.
    static func smallManifest(_ authored: [PolarRecipe]? = nil) throws -> Manifest {
        var recipes: [PolarRecipe] = []
        for fixture in fixtures() { recipes.append(fixture.recipe) }
        return try Manifest(id: "polar-small", seed: seed, shapes: smallShapes(), authored: authored ?? recipes)
    }

    @Test func compileIsTheConcatenationOfItsBands() throws {
        let manifest: Manifest = try Self.smallManifest()
        var bands: [PolarCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<Manifest.bandCount {
            let part: (entries: [PolarCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == Manifest.perBand, "band \(band)")
            bands.append(contentsOf: part.entries)
            for (reason, count) in part.rejections {
                #expect(Self.keys.contains(reason), "unknown key \(reason)")
                totals[reason, default: 0] += count
            }
        }
        let catalog: PolarCurriculum = try Compiler.compile(manifest)
        #expect(catalog.id == "polar-small" && catalog.seed == Self.seed)
        #expect(catalog.entries == bands)
        #expect(catalog.rejections == totals)
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(Compiler.varietySpec, seed: Self.seed,
                                                                           bands: 5, perBand: 20)
        let shapes: [PolarBandShape] = Self.smallShapes()
        var keys: Set<String> = []
        for entry in catalog.entries {
            let position: Int = entry.index % Manifest.perBand
            #expect(entry.band == entry.index / Manifest.perBand)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "pw", index: entry.index))
            #expect(entry.world == entry.index / 10 + 1 && entry.tier == entry.world)
            #expect(entry.authored == (position < Manifest.authoredPerBand))
            #expect(entry.moveCount == entry.moves.count && entry.solutionCount == 1)
            #expect(entry.palette == varieties[entry.index].paletteID)
            #expect(entry.variety == varieties[entry.index].values)
            #expect(keys.insert(Compiler.geometryKey(entry.level)).inserted)
            let slack: Int
            if entry.authored {
                let recipe: PolarRecipe = manifest.authored[entry.band * 2 + position]
                slack = recipe.slack
                #expect(entry.idea == recipe.idea && entry.note == recipe.note)
                #expect(entry.level.lenses == recipe.lenses && entry.level.gates == recipe.gates)
                #expect(entry.target == recipe.target)
            } else {
                slack = shapes[entry.band].slack
                #expect(entry.idea == nil && entry.note == nil)
                #expect(shapes[entry.band].moves.contains(entry.moveCount))
                if position > Manifest.authoredPerBand {
                    #expect(catalog.entries[entry.index - 1].moveCount <= entry.moveCount)
                }
            }
            #expect(entry.level.budget == entry.moveCount + slack)
            #expect(Compiler.isTaught(Compiler.ideas(entry.level), band: entry.band))
            let witness: PolarWitness = PolarWitness(
                target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
                contradictsFlag: false)
            #expect(PolarWaveglassReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
        }
        #expect(catalog.entries.count == 100)
        #expect(catalog.entries.last?.level.id == "pw-100")
        // compileBand returns the detailed entries of its band.
        let first: [PolarCurriculumEntry] = try Compiler.compileBand(manifest, band: 0)
        #expect(first == Array(catalog.entries.prefix(Manifest.perBand)))
    }

    @Test func failingAuthoredRecipesRefuseTheBand() throws {
        var authored: [PolarRecipe] = []
        for fixture in Self.fixtures() { authored.append(fixture.recipe) }
        // Spec counterexample 1 as band 2's first recipe: 2 solving settings, never repaired.
        var ambiguous: [PolarRecipe] = authored
        ambiguous[2] = Self.swapFixed()
        let first: Manifest = try Self.smallManifest(ambiguous)
        let found: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Compiler.compileBand(first, band: 1)
        }
        #expect(found == .recipe(index: 2, reason: "ambiguous"))
        #expect(found?.reasonCode == "r3-g09.curriculum")
        // A four-lens recipe in band 1 uses ideas introduced later.
        var early: [PolarRecipe] = authored
        early[0] = Self.with(Self.four(), slack: 2, idea: .twistDial)
        let second: Manifest = try Self.smallManifest(early)
        let untaught: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Compiler.compileBand(second, band: 0)
        }
        #expect(untaught == .recipe(index: 0, reason: "untaught"))
        // The mirror image of band 1's first recipe as its second: another fingerprint, the same key.
        var twin: [PolarRecipe] = authored
        twin[1] = Self.reflected(authored[0])
        let third: Manifest = try Self.smallManifest(twin)
        let duplicate: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Compiler.compileBand(third, band: 0)
        }
        #expect(duplicate == .recipe(index: 1, reason: "duplicate"))
    }

    @Test func crossBandDuplicateRefusesTheCatalog() throws {
        var authored: [PolarRecipe] = []
        for fixture in Self.fixtures() { authored.append(fixture.recipe) }
        // Band 2 opens with the mirror image of band 1's first recipe (its ideas are taught by band 2 too).
        authored[Manifest.authoredPerBand] = Self.reflected(authored[0])
        let manifest: Manifest = try Self.smallManifest(authored)
        let found: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(found?.reasonCode == "r3-g09.curriculum")
        let expected: PolarCurriculumError = .exhausted(band: 1, level: Manifest.perBand, rejections: ["duplicate": 1])
        #expect(found == expected, "found \(String(describing: found))")
    }
}
