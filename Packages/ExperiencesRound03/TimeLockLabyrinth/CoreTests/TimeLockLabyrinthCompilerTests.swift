// TimeLockLabyrinthCompilerTests — feature R03-G20-03 T-R03G2003-011, 019, 025 and 029 (agent F) (FR-R03G2003-002 …
// 009; SC-R03G2003-002, 003, 005, 007, 008; spec clarifications Q2, Q4, Q5, Q10, Q11, §Authored recipes, §Ideas,
// §Counterexamples, §Model predictions, "Which reasons a test reaches"; research D3, D4, D6; contracts/curriculum.md
// §Tests). The compiler of Time-Lock Labyrinth, stage by stage: the level of a recipe and the internal build; the
// hidden timeline (fact 1: every free gate closed in the loop − 1 slots it is read first, open in the last); `travel`
// against column 0 of the run; the closed level (research D3, F5); the five first drafts of spec "Model predictions"
// with their draw counts and verdicts (hard model values); every draft inside its shape; `blocked` on named seeded
// drafts; the exact timeline counter against the R03-G20-02 solver on 40 probe levels per band (Q10; band index 4 in
// two cases of 20); the probe, the catcher (in the lifted L2 order) and the lock repair; the walked start; the
// pre-check and the shared acceptance; the three spec counterexamples; the key images under all eight symmetries
// (lift L1) and the geometry key under the mirrored, transposed and relisted copies; the committed R03-G20-01/02 pins;
// the ideas of every authored recipe and one constructed case per idea; the idea gate before the duplicate check; a
// key repeated across bands through the shared `joinBands`; every rejection reason reached by a named case or guarded
// by an asserting test of its argument (T-R03G2003-029).
//
// `enum LabyrinthCompilerFixtures` (owned here; frozen name list of tasks.md T-002, used by agents D, G and H):
// `advanced(seed:draws:)` (a fresh generator after n `next()` calls), `seededDrafts(band:count:)` (draft k of
// standard shape b from `SeededRandom(seed: derive(0x2003 ^ b, index: k))`, b 0-based, the probe's grounding seeds),
// `probeLevels(band:range:)` (the built probe levels of those drafts in draft order, a probe start that escapes
// skipped; `probeCases(band:range:)` keeps each with its recipe and attempt), `mirrored(_:)` (the column mirror),
// `transposed(_:)` (the row-column swap) and `relisted(_:)` (the sentinels in reverse order) of a recipe,
// `cx2Recipe` (spec counterexample 2 as an authored recipe: its start the only buildable one, "00"),
// `cx1Recipe(target:)` (`r03-g20-solo` as an authored recipe whose start is `target`, "100" or "001", with slot 1
// toggled: "110" or "011", both caught; a recipe stores no target, its hidden patterns are derived and read "100"
// either way) and `exhaustedManifest` (the standard manifest with band index 0's attempts 1).
//
// Expectations are restated from the rules, never from the compiler: runs by `TimeLockLabyrinthRun.steps` and
// `physicalJudge` of a built level, uniqueness by the solver and `LabyrinthSolverFixtures.plainCount`, slot vectors by
// `TimeLockLabyrinthSolverTests.values`, contacts by the shared `BodyContact.first`, shuttle starts by stepping. The
// numbers are the spec's (§Authored recipes, §Model predictions, §Counterexamples) or the lead's exact model
// (`.autonomy/private/lead-scripts/g2003`, out.txt with prediction digest a2d5719905c2…; rerun read-only by agent F on
// 2026-12-26 for the blocked seeds, the counterexample walks and draws, the repair placements of the first drafts and
// the constructed idea levels); each model-only number is marked `// MODEL:`. Draw counts are compared by generator
// equality with `advanced(seed:draws:)`. Seeds come from the standard manifest seed, the probe seeds
// `derive(0x2003 ^ b, index: k)` or the catalog seeds `derive(derive(S, index: i), index: a)` through
// `SeedDerivation`; no clock, no system random source. Loops, not nested closure literals, build the expectations;
// a plain `catch` closes every typed-throws call.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import TimeLockLabyrinthCore

/// One seeded draft whose probe level is built: the draft recipe, its probe level and the attempt k of its seed.
struct LabyrinthProbeCase: Sendable {
    /// The drafted recipe (before any repair).
    let recipe: LabyrinthRecipe
    /// Its probe level (id "tl-key", budget 40, the hidden patterns after their first listed toggle).
    let level: TimeLockLabyrinthLevel
    /// The attempt k of the draft's seed `derive(0x2003 ^ band, index: k)`.
    let attempt: Int
}

/// The compiler-test fixtures shared with the curriculum, oracle and probe tests (see the file header).
enum LabyrinthCompilerFixtures {
    typealias Compiler = TimeLockLabyrinthCompiler
    typealias Manifest = LabyrinthCurriculumManifest

    /// A fresh generator of `seed` after `draws` calls of `next()`.
    static func advanced(seed: UInt64, draws: Int) -> SeededRandom {
        var random: SeededRandom = SeededRandom(seed: seed)
        for _ in 0..<max(0, draws) { _ = random.next() }
        return random
    }

    /// The probe's grounding seed of attempt `attempt` of band index `band`: `derive(0x2003 ^ band, index: attempt)`.
    static func probeSeed(band: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(0x2003 ^ UInt64(max(0, band)), index: UInt64(max(0, attempt)))
    }

    /// The first `count` drafts of standard shape `band` (0 … 4): draft k from `SeededRandom(seed: probeSeed(band:
    /// attempt: k))`, each the recipe or its rejection; [] for a band outside the standard shapes.
    static func seededDrafts(band: Int, count: Int) -> [Result<LabyrinthRecipe, CurriculumRejection>] {
        let shapes: [LabyrinthBandShape] = Manifest.standardShapes
        guard band >= 0, band < shapes.count else { return [] }
        var result: [Result<LabyrinthRecipe, CurriculumRejection>] = []
        for attempt in 0..<max(0, count) {
            var random: SeededRandom = SeededRandom(seed: probeSeed(band: band, attempt: attempt))
            result.append(Compiler.draft(shapes[band], random: &random))
        }
        return result
    }

    /// The built probe levels number `range` (0-based, in draft order) of standard shape `band`'s seeded drafts, each
    /// with its recipe and attempt; drafts that are refused or whose probe start escapes are skipped. At most 2,000
    /// drafts are read (the model needs at most 104 for 40 levels).
    static func probeCases(band: Int, range: Range<Int>) -> [LabyrinthProbeCase] {
        let shapes: [LabyrinthBandShape] = Manifest.standardShapes
        guard band >= 0, band < shapes.count, range.lowerBound >= 0 else { return [] }
        var found: [LabyrinthProbeCase] = []
        var attempt: Int = 0
        while found.count < range.upperBound && attempt < 2_000 {
            var random: SeededRandom = SeededRandom(seed: probeSeed(band: band, attempt: attempt))
            if case .success(let recipe) = Compiler.draft(shapes[band], random: &random),
               case .success(.built(let level)) = Compiler.probeLevel(recipe) {
                found.append(LabyrinthProbeCase(recipe: recipe, level: level, attempt: attempt))
            }
            attempt += 1
        }
        guard found.count >= range.upperBound else { return [] }
        return Array(found[range])
    }

    /// The probe levels of ``probeCases(band:range:)``, in the same order.
    static func probeLevels(band: Int, range: Range<Int>) -> [TimeLockLabyrinthLevel] {
        var levels: [TimeLockLabyrinthLevel] = []
        for item in probeCases(band: band, range: range) { levels.append(item.level) }
        return levels
    }

    /// The column mirror of `recipe` (`mirrorColumns`, as the lead's report.py): every cell (x, y) → (C − 1 − x, y);
    /// a sentinel along a row (axis 0) negates its offset and direction; gates, start, hold, loop, slack, idea and
    /// note unchanged.
    static func mirrored(_ recipe: LabyrinthRecipe) -> LabyrinthRecipe {
        let columns: Int = recipe.columns
        var route: [Int] = []
        for cell in recipe.route { route.append((cell / columns) * columns + (columns - 1 - cell % columns)) }
        var pivots: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        for sentinel in 0..<recipe.sentinelPivots.count {
            let pivot: Int = recipe.sentinelPivots[sentinel]
            pivots.append((pivot / columns) * columns + (columns - 1 - pivot % columns))
            let flip: Int = recipe.sentinelAxes[sentinel] == 0 ? -1 : 1
            offsets.append(flip * recipe.sentinelOffsets[sentinel])
            directions.append(flip * recipe.sentinelDirections[sentinel])
        }
        return LabyrinthRecipe(columns: columns, rows: recipe.rows, route: route, gateIndices: recipe.gateIndices,
                               loop: recipe.loop, locked: recipe.locked, sentinelPivots: pivots,
                               sentinelAxes: recipe.sentinelAxes, sentinelAmplitudes: recipe.sentinelAmplitudes,
                               sentinelOffsets: offsets, sentinelDirections: directions, hold: recipe.hold,
                               start: recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The row-column swap of `recipe` (`transpose`, as the lead's report.py): columns and rows exchanged, every cell
    /// (x, y) → (y, x), i.e. cell c → (c mod C) · R + c / C; every sentinel axis a → 1 − a with its offset and
    /// direction kept; gates, start, hold, loop, slack, idea and note unchanged.
    static func transposed(_ recipe: LabyrinthRecipe) -> LabyrinthRecipe {
        let columns: Int = recipe.columns
        let rows: Int = recipe.rows
        var route: [Int] = []
        for cell in recipe.route { route.append((cell % columns) * rows + cell / columns) }
        var pivots: [Int] = []
        var axes: [Int] = []
        for sentinel in 0..<recipe.sentinelPivots.count {
            let pivot: Int = recipe.sentinelPivots[sentinel]
            pivots.append((pivot % columns) * rows + pivot / columns)
            axes.append(1 - recipe.sentinelAxes[sentinel])
        }
        return LabyrinthRecipe(columns: rows, rows: columns, route: route, gateIndices: recipe.gateIndices,
                               loop: recipe.loop, locked: recipe.locked, sentinelPivots: pivots, sentinelAxes: axes,
                               sentinelAmplitudes: recipe.sentinelAmplitudes, sentinelOffsets: recipe.sentinelOffsets,
                               sentinelDirections: recipe.sentinelDirections, hold: recipe.hold, start: recipe.start,
                               slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with its sentinels listed in reverse order (all five sentinel lists reversed together).
    static func relisted(_ recipe: LabyrinthRecipe) -> LabyrinthRecipe {
        LabyrinthRecipe(columns: recipe.columns, rows: recipe.rows, route: recipe.route,
                        gateIndices: recipe.gateIndices, loop: recipe.loop, locked: recipe.locked,
                        sentinelPivots: Array(recipe.sentinelPivots.reversed()),
                        sentinelAxes: Array(recipe.sentinelAxes.reversed()),
                        sentinelAmplitudes: Array(recipe.sentinelAmplitudes.reversed()),
                        sentinelOffsets: Array(recipe.sentinelOffsets.reversed()),
                        sentinelDirections: Array(recipe.sentinelDirections.reversed()), hold: recipe.hold,
                        start: recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// Spec counterexample 2 as an authored recipe: grid 4×3, loop 2, route 8 … 11, one free gate on route index 3,
    /// sentinel (7, 1, 1, −1, +1), hold 0 (horizon 4, hidden "01"), start "00" (stranded; MODEL: "10", "01" and "11"
    /// all escape), slack 4, idea `wait`.
    static let cx2Recipe: LabyrinthRecipe = LabyrinthRecipe(
        columns: 4, rows: 3, route: [8, 9, 10, 11], gateIndices: [3], loop: 2, locked: [], sentinelPivots: [7],
        sentinelAxes: [1], sentinelAmplitudes: [1], sentinelOffsets: [-1], sentinelDirections: [1], hold: 0,
        start: LabyrinthPatterns(gates: [[0, 0]]), slack: 4, idea: .wait,
        note: "The sentinel crosses the hall once; a traveler with no wait slips past.")

    /// `r03-g20-solo` (5×4, route 5 … 9, a gate on route index 2, loop 3, sentinel (13, 1, 1, 0, +1), hold 1) as an
    /// authored recipe whose start is `target` ("100" or "001", spec counterexample 1) with slot 1 toggled ("110" or
    /// "011", each caught:3:0 on the model), slack 4, idea `wait`. Its hidden patterns are derived: "100".
    static func cx1Recipe(target: String) -> LabyrinthRecipe {
        var values: [Int] = []
        for character in target { values.append(character == "1" ? 1 : 0) }
        while values.count < 3 { values.append(0) }
        values[1] = values[1] == 1 ? 0 : 1
        return LabyrinthRecipe(columns: 5, rows: 4, route: [5, 6, 7, 8, 9], gateIndices: [2], loop: 3, locked: [],
                               sentinelPivots: [13], sentinelAxes: [1], sentinelAmplitudes: [1], sentinelOffsets: [0],
                               sentinelDirections: [1], hold: 1, start: LabyrinthPatterns(gates: [values]), slack: 4,
                               idea: .wait, note: "An unread slot lets a second pattern through the door.")
    }

    /// `shape` with `attempts` attempts per level (every other field kept).
    static func shape(_ shape: LabyrinthBandShape, attempts: Int) -> LabyrinthBandShape {
        LabyrinthBandShape(name: shape.name, patterns: shape.patterns, loops: shape.loops, columns: shape.columns,
                           rows: shape.rows, bent: shape.bent, route: shape.route, sentinels: shape.sentinels,
                           mostSentinels: shape.mostSentinels, amplitudes: shape.amplitudes, hold: shape.hold,
                           walk: shape.walk, moves: shape.moves, slack: shape.slack, mostLocked: shape.mostLocked,
                           ideas: shape.ideas, attempts: attempts)
    }

    /// The standard manifest with band index 0's attempts 1 (id, seed, the other shapes and the authored recipes
    /// unchanged). Its first generated slot (level index 2, attempt 0) is spec counterexample 2, `ambiguous`, so the
    /// band is exhausted with one `ambiguous` rejection.
    static let exhaustedManifest: LabyrinthCurriculumManifest = {
        var shapes: [LabyrinthBandShape] = Manifest.standardShapes
        shapes[0] = shape(shapes[0], attempts: 1)
        do {
            return try LabyrinthCurriculumManifest(id: "time-lock-labyrinth", seed: Manifest.standardSeed,
                                                   shapes: shapes, authored: Manifest.standardAuthored)
        } catch {
            preconditionFailure("the exhausted manifest is valid: \(error)")
        }
    }()
}

/// One first draft of spec "Model predictions" (attempt 0 of position 2 of a band of the standard manifest).
struct LabyrinthFirstDraft: Sendable {
    /// The band index 0 … 4.
    let band: Int
    /// The level seed `derive(S, index: 20 · band + 2)`.
    let levelSeed: UInt64
    /// The grid, loop, route, gates (route indices), locked gates, sentinels as rows (pivot, axis, A, offset,
    /// direction), hold and horizon of the draft.
    let columns: Int
    let rows: Int
    let loop: Int
    let route: [Int]
    let gateIndices: [Int]
    let locked: [Int]
    let sentinels: [[Int]]
    let hold: Int
    let horizon: Int
    /// The hidden patterns' line.
    let hidden: String
    /// The `next()` calls of the draft and of the whole attempt through `candidate`.
    let draftDraws: Int
    let attemptDraws: Int
    /// The candidate's verdict: "accepted" or the rejection key.
    let verdict: String

    /// The attempt seed `derive(levelSeed, index: 0)`.
    var attemptSeed: UInt64 { SeedDerivation.derive(levelSeed, index: 0) }
}

/// One authored recipe of spec §Authored recipes: grid, loop, hold, horizon, hidden and start lines, and the ideas
/// its witness uses (MODEL: out.txt "authored recipes").
struct LabyrinthAuthoredRow: Sendable {
    let columns: Int
    let rows: Int
    let loop: Int
    let hold: Int
    let horizon: Int
    let hidden: String
    let start: String
    let ideas: Set<LabyrinthIdea>
}

/// A band and a range of its probe levels for the counter-against-solver cases (research D6).
struct LabyrinthCounterRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The probe levels, 0-based in draft order.
    let range: Range<Int>

    var testDescription: String { "band \(band) probe levels \(range.lowerBound)…\(range.upperBound - 1)" }

    /// Bands 0 … 3 with 40 probe levels each, band 4 in two cases of 20.
    static let all: [LabyrinthCounterRange] = [
        LabyrinthCounterRange(band: 0, range: 0..<40), LabyrinthCounterRange(band: 1, range: 0..<40),
        LabyrinthCounterRange(band: 2, range: 0..<40), LabyrinthCounterRange(band: 3, range: 0..<40),
        LabyrinthCounterRange(band: 4, range: 0..<20), LabyrinthCounterRange(band: 4, range: 20..<40),
    ]
}

@Suite struct TimeLockLabyrinthCompilerTests {
    typealias Compiler = TimeLockLabyrinthCompiler
    typealias Fixtures = LabyrinthCompilerFixtures
    typealias F = LabyrinthFixtures
    typealias X = LabyrinthSolverFixtures
    typealias Manifest = LabyrinthCurriculumManifest
    typealias Level = TimeLockLabyrinthLevel
    typealias Run = TimeLockLabyrinthRun
    typealias Entry = LabyrinthCurriculumEntry

    /// Every rejection key of spec clarify Q2 ("Reasons"), in the order they can arise.
    static let reasons: [String] = ["blocked", "clash", "closed", "invalidLevel", "unsolvable", "targetFails",
                                    "ambiguous", "walk", "outOfBand", "trivial", "undecided", "uncertified",
                                    "overBudget", "noContrast", "unverified", "untaught", "duplicate"]

    /// The reasons the candidate step may report over the sampled drafts (model probe: no other one occurred).
    static let generatedReasons: [String] = ["accepted", "ambiguous", "blocked", "outOfBand", "invalidLevel"]

    /// The five first drafts of spec "Model predictions" (hard model values; MODEL: out.txt "first drafts").
    static let firstDrafts: [LabyrinthFirstDraft] = [
        LabyrinthFirstDraft(band: 0, levelSeed: 0x1e50_7e2b_6a45_1e6b, columns: 4, rows: 3, loop: 2,
                            route: [8, 9, 10, 11], gateIndices: [3], locked: [], sentinels: [[7, 1, 1, -1, 1]],
                            hold: 0, horizon: 4, hidden: "01", draftDraws: 9, attemptDraws: 9, verdict: "ambiguous"),
        LabyrinthFirstDraft(band: 1, levelSeed: 0x482e_bb56_1ccb_b7d1, columns: 5, rows: 3, loop: 3,
                            route: [5, 6, 7, 8, 9], gateIndices: [1, 4], locked: [0], sentinels: [[7, 1, 1, 1, -1]],
                            hold: 2, horizon: 8, hidden: "100|001", draftDraws: 13, attemptDraws: 13,
                            verdict: "ambiguous"),
        LabyrinthFirstDraft(band: 2, levelSeed: 0xc935_3125_1544_b1b7, columns: 7, rows: 5, loop: 2,
                            route: [14, 15, 16, 17, 18, 19, 20], gateIndices: [1, 4], locked: [],
                            sentinels: [[18, 1, 2, 1, -1]], hold: 1, horizon: 9, hidden: "01|01", draftDraws: 10,
                            attemptDraws: 16, verdict: "accepted"),
        LabyrinthFirstDraft(band: 3, levelSeed: 0xf700_9770_ded8_d83f, columns: 5, rows: 5, loop: 4,
                            route: [9, 8, 3, 2, 7, 6, 11, 12, 17], gateIndices: [4, 5, 7], locked: [0],
                            sentinels: [[17, 0, 2, 2, -1], [2, 0, 2, 2, -1]], hold: 2, horizon: 17,
                            hidden: "1100|1000|0100", draftDraws: 25, attemptDraws: 25, verdict: "ambiguous"),
        LabyrinthFirstDraft(band: 4, levelSeed: 0xb44e_9276_df18_254e, columns: 7, rows: 6, loop: 4,
                            route: [23, 30, 31, 24, 17, 10, 11, 4, 3, 2, 9, 8, 1], gateIndices: [3, 7, 8, 12],
                            locked: [2], sentinels: [[10, 1, 1, -1, 1], [25, 0, 2, -1, -1]], hold: 1, horizon: 22,
                            hidden: "0100|1000|1101|1000", draftDraws: 30, attemptDraws: 30, verdict: "ambiguous"),
    ]

    /// The ten authored recipes of spec §Authored recipes (grid, loop, hold, horizon, hidden, start) with the ideas of
    /// their witnesses (MODEL: out.txt "authored recipes").
    static let authoredRows: [LabyrinthAuthoredRow] = [
        LabyrinthAuthoredRow(columns: 4, rows: 4, loop: 3, hold: 1, horizon: 6, hidden: "010", start: "111",
                             ideas: [.wait]),
        LabyrinthAuthoredRow(columns: 5, rows: 4, loop: 2, hold: 1, horizon: 6, hidden: "01", start: "10",
                             ideas: [.open, .wait]),
        LabyrinthAuthoredRow(columns: 8, rows: 4, loop: 3, hold: 0, horizon: 9, hidden: "100|110", start: "001|110",
                             ideas: [.lock, .open, .wait]),
        LabyrinthAuthoredRow(columns: 5, rows: 4, loop: 3, hold: 2, horizon: 8, hidden: "010|111", start: "100|111",
                             ideas: [.lock, .open, .vigil, .wait]),
        LabyrinthAuthoredRow(columns: 8, rows: 5, loop: 3, hold: 1, horizon: 12, hidden: "010|001", start: "011|111",
                             ideas: [.relay, .wait]),
        LabyrinthAuthoredRow(columns: 7, rows: 3, loop: 2, hold: 0, horizon: 8, hidden: "01|01", start: "10|11",
                             ideas: [.crossfire, .open, .relay, .wait]),
        LabyrinthAuthoredRow(columns: 7, rows: 4, loop: 3, hold: 2, horizon: 17, hidden: "010|010|001",
                             start: "010|001|010", ideas: [.bend, .crossfire, .lock, .open, .relay, .vigil, .wait]),
        LabyrinthAuthoredRow(columns: 7, rows: 5, loop: 4, hold: 0, horizon: 19, hidden: "0001|0001|0001",
                             start: "0001|1000|0111", ideas: [.bend, .crossfire, .lock, .open, .reach, .relay, .wait]),
        LabyrinthAuthoredRow(columns: 6, rows: 6, loop: 4, hold: 2, horizon: 26, hidden: "0001|1000|0010",
                             start: "1000|1101|1011", ideas: [.bend, .crossfire, .open, .relay, .trio, .vigil, .wait]),
        LabyrinthAuthoredRow(columns: 8, rows: 5, loop: 5, hold: 3, horizon: 26, hidden: "00010|00010|00001|10111",
                             start: "11000|10110|00000|10111", ideas: Set(LabyrinthIdea.allCases)),
    ]

    /// The stored catalog, decoded once per process (this suite's own copy; the curriculum tests keep theirs).
    static let storedLoad: Result<TimeLockLabyrinthCurriculum, LabyrinthCurriculumError> = Result {
        () throws(LabyrinthCurriculumError) -> TimeLockLabyrinthCurriculum in
        try TimeLockLabyrinthCurriculum.load()
    }

    // MARK: Helpers

    /// "accepted" or the rejection key.
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The rejection key of `rejection`, or "accepted" for nil.
    static func outcome(_ rejection: CurriculumRejection?) -> String {
        rejection?.reason ?? "accepted"
    }

    /// The standard shape of band index `band`.
    static func shape(_ band: Int) -> LabyrinthBandShape {
        Manifest.standardShapes[band]
    }

    /// The probe's grounding generator of attempt `attempt` of band index `band`.
    static func probeGenerator(band: Int, attempt: Int) -> SeededRandom {
        SeededRandom(seed: Fixtures.probeSeed(band: band, attempt: attempt))
    }

    /// The catalog's attempt seed of level index `index`: `derive(derive(S, index: index), index: attempt)`.
    static func catalogSeed(index: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(SeedDerivation.derive(Manifest.standardSeed, index: UInt64(index)),
                              index: UInt64(attempt))
    }

    /// The stored catalog, required.
    static func storedCatalog() throws -> TimeLockLabyrinthCurriculum {
        try storedLoad.get()
    }

    /// The patterns of `line` ("100|001").
    static func patterns(_ line: String) -> LabyrinthPatterns {
        F.patterns(line)
    }

    /// The "tl-key" level of `recipe` at budget 40.
    static func keyLevel(_ recipe: LabyrinthRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
    }

    /// The closed level of `recipe`, required.
    static func closed(_ recipe: LabyrinthRecipe) throws -> Level {
        try #require(Compiler.closedLevel(recipe))
    }

    /// The hidden patterns of `recipe`, required.
    static func hidden(_ recipe: LabyrinthRecipe) throws -> LabyrinthPatterns {
        try #require(Compiler.hiddenTimeline(recipe)).patterns
    }

    /// The refusal of `level(from: recipe, id: "tl-key", budget: 40)`, or nil.
    static func levelRefusal(_ recipe: LabyrinthRecipe) -> TimeLockLabyrinthError? {
        do throws(TimeLockLabyrinthError) {
            _ = try Compiler.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `build(recipe, start:, id: "tl-key", budget: 40)`, or nil.
    static func buildRefusal(_ recipe: LabyrinthRecipe, start: LabyrinthPatterns) -> TimeLockLabyrinthError? {
        do throws(TimeLockLabyrinthError) {
            _ = try Compiler.build(recipe, start: start, id: Manifest.keyID, budget: Manifest.keyBudget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `checkAuthored` for `recipe` at authored index `index` in band `band` with `seen`, or nil.
    static func authoredRefusal(_ recipe: LabyrinthRecipe, index: Int, band: Int,
                                seen: Set<String>) -> LabyrinthCurriculumError? {
        var known: Set<String> = seen
        do throws(LabyrinthCurriculumError) {
            _ = try Compiler.checkAuthored(recipe, index: index, band: band, seen: &known)
            return nil
        } catch {
            return error
        }
    }

    /// `recipe` with another start.
    static func withStart(_ recipe: LabyrinthRecipe, _ start: LabyrinthPatterns) -> LabyrinthRecipe {
        LabyrinthRecipe(columns: recipe.columns, rows: recipe.rows, route: recipe.route,
                        gateIndices: recipe.gateIndices, loop: recipe.loop, locked: recipe.locked,
                        sentinelPivots: recipe.sentinelPivots, sentinelAxes: recipe.sentinelAxes,
                        sentinelAmplitudes: recipe.sentinelAmplitudes, sentinelOffsets: recipe.sentinelOffsets,
                        sentinelDirections: recipe.sentinelDirections, hold: recipe.hold, start: start,
                        slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with another hold, slack, idea or note (each given one replaces the recipe's).
    static func changed(_ recipe: LabyrinthRecipe, hold: Int? = nil, slack: Int? = nil, idea: LabyrinthIdea? = nil,
                        note: String? = nil) -> LabyrinthRecipe {
        LabyrinthRecipe(columns: recipe.columns, rows: recipe.rows, route: recipe.route,
                        gateIndices: recipe.gateIndices, loop: recipe.loop, locked: recipe.locked,
                        sentinelPivots: recipe.sentinelPivots, sentinelAxes: recipe.sentinelAxes,
                        sentinelAmplitudes: recipe.sentinelAmplitudes, sentinelOffsets: recipe.sentinelOffsets,
                        sentinelDirections: recipe.sentinelDirections, hold: hold ?? recipe.hold,
                        start: recipe.start, slack: slack ?? recipe.slack, idea: idea ?? recipe.idea,
                        note: note ?? recipe.note)
    }

    /// The sentinels of `recipe` as rows (pivot, axis, A, offset, direction).
    static func sentinelRows(_ recipe: LabyrinthRecipe) -> [[Int]] {
        var rows: [[Int]] = []
        for sentinel in 0..<recipe.sentinelPivots.count {
            rows.append([recipe.sentinelPivots[sentinel], recipe.sentinelAxes[sentinel],
                         recipe.sentinelAmplitudes[sentinel], recipe.sentinelOffsets[sentinel],
                         recipe.sentinelDirections[sentinel]])
        }
        return rows
    }

    /// The roles of `recipe`'s gates in route order.
    static func roles(_ recipe: LabyrinthRecipe) -> [LabyrinthRole] {
        var result: [LabyrinthRole] = []
        for gate in 0..<recipe.gateIndices.count { result.append(recipe.locked.contains(gate) ? .locked : .free) }
        return result
    }

    /// Whether `judgement` is an escape.
    static func escapes(_ judgement: LabyrinthJudgement) -> Bool {
        if case .escaped = judgement { return true }
        return false
    }

    /// The toggle "g<k> s<slot>" texts of `toggles`.
    static func texts(_ toggles: [LabyrinthToggle]) -> [String] {
        var result: [String] = []
        for toggle in toggles { result.append("g\(toggle.gate) s\(toggle.slot)") }
        return result
    }

    /// The traveler's route index per tick: column 0 of `TimeLockLabyrinthRun.steps`.
    static func travelerColumn(_ level: Level, _ patterns: LabyrinthPatterns) -> [Int] {
        var column: [Int] = []
        for row in Run.steps(level, patterns) { column.append(row[0]) }
        return column
    }

    /// Whether the run of `patterns` on `level` has no contact at all (a shared cell or a swap by the shared
    /// `BodyContact.first`) over ticks 0 … horizon.
    static func neverMeets(_ level: Level, _ patterns: LabyrinthPatterns) -> Bool {
        var previous: [Int]? = nil
        for row in Run.steps(level, patterns) {
            guard row[0] >= 0, row[0] < level.route.count else { return false }
            let bodies: [Int] = [level.route[row[0]]] + Array(row.dropFirst())
            if BodyContact.first(previous: previous, current: bodies) != nil { return false }
            previous = bodies
        }
        return true
    }

    /// The number of differing entries of two slot vectors of equal length; nil otherwise.
    static func distance(_ left: [Int], _ right: [Int]) -> Int? {
        guard left.count == right.count else { return nil }
        var count: Int = 0
        for index in 0..<left.count where left[index] != right[index] { count += 1 }
        return count
    }

    /// The R03-G20-02 solver's count of escaping pattern sets of `level` and its first solution other than `goal`
    /// in odometer order (the certificate's solution list); count −1 for an undecided solve.
    static func solverCount(_ level: Level, goal: [Int]) throws -> (count: Int, competitor: [Int]?) {
        switch try TimeLockLabyrinthSolver.solve(level) {
        case .solved(let witness), .trivial(let witness):
            guard let certificate = witness.certificate else {
                Issue.record("\(level.id): a solved level without a certificate")
                return (witness.solutionCount, nil)
            }
            var rival: [Int]? = nil
            for solution in certificate.solutions where solution != goal {
                rival = solution
                break
            }
            return (witness.solutionCount, rival)
        case .unsolvable:
            return (0, nil)
        case .undecided:
            Issue.record("\(level.id): the solver did not decide")
            return (-1, nil)
        }
    }

    /// The probe's competitor of `recipe` as patterns (the shared `CurriculumDraw.competitor` read back with
    /// `patterns(_:values:)`), or nil when the probe settles or fails.
    static func competitor(_ recipe: LabyrinthRecipe) -> LabyrinthPatterns? {
        guard case .success(.ambiguous(let goal, let solutions)) = Compiler.probe(recipe),
              let rival = CurriculumDraw.competitor(goal: goal, solutions: solutions) else { return nil }
        return Compiler.patterns(recipe, values: rival)
    }

    /// The cell `cell`'s image under `symmetry`: `image(of:under:)` for a symmetry of the grid, else the row-column
    /// swap `transposedImage(of:under:)`.
    static func mapped(_ grid: CellGrid, _ cell: Int, _ symmetry: GridSymmetry) -> Int? {
        grid.symmetries.contains(symmetry) ? grid.image(of: cell, under: symmetry)
            : grid.transposedImage(of: cell, under: symmetry)
    }

    /// Whether `symmetry` exchanges rows and columns.
    static func swapsSides(_ symmetry: GridSymmetry) -> Bool {
        symmetry == .quarterTurn || symmetry == .threeQuarterTurn || symmetry == .transpose
            || symmetry == .antiTranspose
    }

    /// `rows` sorted ascending, lexicographically.
    static func sortedRows(_ rows: [[Int]]) -> [[Int]] {
        rows.sorted { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
    }

    /// An idea level (research-free construction, checked on the model): 9×3, route `route` (default row 1, cells
    /// 9 … 17), gates on `gates` with `patterns` (all closed but a locked gate's), `locked`, `loop`, `sentinels` as
    /// rows (default one (2, 0, 1, 0, +1) on row 0, off the route), `hold`, horizon 10, budget 4; its start is
    /// stranded (MODEL: every constructed case validates "ok" and reads "stranded").
    static func ideaLevel(route: [Int] = [9, 10, 11, 12, 13, 14, 15, 16, 17], gates: [Int] = [1],
                          patterns: [[Int]] = [[0, 0]], loop: Int = 2, locked: [Int] = [],
                          sentinels: [[Int]] = [[2, 0, 1, 0, 1]], hold: Int = 0) throws -> Level {
        var pivots: [Int] = []
        var axes: [Int] = []
        var amplitudes: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        for row in sentinels {
            pivots.append(row[0])
            axes.append(row[1])
            amplitudes.append(row[2])
            offsets.append(row[3])
            directions.append(row[4])
        }
        return try Level(id: "tl-ideas", columns: 9, rows: 3, route: route, gateIndices: gates, gatePatterns: patterns,
                         loop: loop, locked: locked, sentinelPivots: pivots, sentinelAxes: axes,
                         sentinelAmplitudes: amplitudes, sentinelOffsets: offsets, sentinelDirections: directions,
                         hold: hold, horizon: 10, budget: 4)
    }

    /// The ideas of `level` under a witness with no toggles (only the level's own ideas, no `wait` or `open`).
    static func levelIdeas(_ level: Level) -> Set<LabyrinthIdea> {
        let witness: LabyrinthWitness = LabyrinthWitness(target: level.startPatterns, moves: [], changedEntries: 0,
                                                         solutionCount: 1, work: 0, contrast: nil, certificate: nil,
                                                         contradictsFlag: false)
        return Compiler.ideas(level, witness: witness)
    }

    /// Checks fact 1 on `recipe`'s hidden timeline: `travel` through the horizon has horizon + 1 ticks; the exit tick
    /// is the first on the last route index; every free gate is read first at its arrival a, closed in the loop − 1
    /// slots a … a + loop − 2 (the traveler waits there) and open only in slot (a − 1) mod loop; every locked gate
    /// keeps its stored pattern.
    static func checkHiddenRule(_ recipe: LabyrinthRecipe, label: String) throws {
        let hidden: Compiler.HiddenTimeline = try #require(Compiler.hiddenTimeline(recipe), "\(label)")
        #expect(hidden.horizon == hidden.exit + recipe.hold, "\(label) horizon")
        #expect(hidden.horizon <= Level.maxHorizon, "\(label) horizon at most 120")
        let travel: [Int] = Compiler.travel(recipe, hidden.patterns, through: hidden.horizon)
        try #require(travel.count == hidden.horizon + 1, "\(label) travel length")
        var exitTick: Int? = nil
        for tick in 0..<travel.count where travel[tick] == recipe.route.count - 1 {
            exitTick = tick
            break
        }
        #expect(exitTick == hidden.exit, "\(label) exit")
        for gate in 0..<recipe.gateIndices.count {
            if recipe.locked.contains(gate) {
                #expect(hidden.patterns.gates[gate] == recipe.start.gates[gate], "\(label) locked g\(gate)")
                continue
            }
            let before: Int = recipe.gateIndices[gate] - 1
            var arrival: Int? = nil
            for tick in 0..<travel.count where travel[tick] == before {
                arrival = tick
                break
            }
            guard let arrival else {
                Issue.record("\(label): the traveler never reaches g\(gate)")
                continue
            }
            var expected: [Int] = Array(repeating: 0, count: recipe.loop)
            expected[(arrival + recipe.loop - 1) % recipe.loop] = 1
            #expect(hidden.patterns.gates[gate] == expected, "\(label) g\(gate) one open slot")
            let leave: Int = arrival + recipe.loop
            try #require(leave < travel.count, "\(label) g\(gate) leaves before the horizon")
            #expect(travel[leave - 1] == before && travel[leave] == before + 1, "\(label) g\(gate) waits loop − 1")
        }
    }

    /// Checks the closed level and `travel` of `recipe`: the closed level is built with id "tl-closed", budget 40 and
    /// the closed start (free gates closed in every slot, locked gates as stored), never escapes at that start, and
    /// `travel` equals column 0 of its run for the hidden, probe and closed starts.
    static func checkClosedAndTravel(_ recipe: LabyrinthRecipe, label: String) throws {
        let closed: Level = try #require(Compiler.closedLevel(recipe), "\(label): closed level refused")
        let closedStart: LabyrinthPatterns = Compiler.closedStart(recipe)
        #expect(closed.id == "tl-closed" && closed.budget == Level.maxBudget, "\(label)")
        #expect(closed.startPatterns == closedStart, "\(label)")
        #expect(!Self.escapes(Run.physicalJudge(closed, closedStart)), "\(label): the closed start escapes")
        for gate in 0..<recipe.gateIndices.count {
            if recipe.locked.contains(gate) {
                #expect(closedStart.gates[gate] == recipe.start.gates[gate], "\(label) locked g\(gate)")
            } else {
                #expect(closedStart.gates[gate] == Array(repeating: 0, count: recipe.loop), "\(label) free g\(gate)")
            }
        }
        var starts: [LabyrinthPatterns] = [closedStart, try Self.hidden(recipe)]
        if let probe = Compiler.probeStart(recipe) { starts.append(probe) }
        for start in starts {
            #expect(Compiler.travel(recipe, start, through: closed.horizon) == Self.travelerColumn(closed, start),
                    "\(label) travel \(start.line)")
        }
    }

    // MARK: T-011 — construction

    @Test func authoredRecipesBuildTheirLevels() throws {
        let authored: [LabyrinthRecipe] = Manifest.standardAuthored
        try #require(authored.count == 10)
        for index in 0..<10 {
            let recipe: LabyrinthRecipe = authored[index]
            let row: LabyrinthAuthoredRow = Self.authoredRows[index]
            let label: String = "authored \(index + 1)"
            #expect(recipe.columns == row.columns && recipe.rows == row.rows, "\(label) grid")
            #expect(recipe.loop == row.loop && recipe.hold == row.hold, "\(label) loop and hold")
            #expect(recipe.start.line == row.start, "\(label) start")
            let level: Level = try Compiler.level(from: recipe, id: "tl-key", budget: 40)
            #expect(level.id == "tl-key" && level.budget == 40 && !level.certifiedImpossible, "\(label)")
            #expect(level.columns == recipe.columns && level.rows == recipe.rows, "\(label)")
            #expect(level.route == recipe.route && level.gateIndices == recipe.gateIndices, "\(label)")
            #expect(level.loop == recipe.loop && level.locked == recipe.locked && level.hold == recipe.hold)
            #expect(level.sentinelPivots == recipe.sentinelPivots && level.sentinelAxes == recipe.sentinelAxes)
            #expect(level.sentinelAmplitudes == recipe.sentinelAmplitudes, "\(label)")
            #expect(level.sentinelOffsets == recipe.sentinelOffsets, "\(label)")
            #expect(level.sentinelDirections == recipe.sentinelDirections, "\(label)")
            #expect(level.horizon == row.horizon, "\(label) horizon")
            #expect(level.startPatterns == recipe.start, "\(label) start patterns")
            // A start that escapes (the hidden patterns) is refused startSolved; the internal build takes the
            // closed start of the same recipe.
            let hidden: LabyrinthPatterns = try Self.hidden(recipe)
            let escaping: LabyrinthRecipe = Self.withStart(recipe, hidden)
            #expect(Self.levelRefusal(escaping)?.code == .startSolved, "\(label)")
            #expect(Self.buildRefusal(escaping, start: hidden)?.reasonCode == "r3-g20.startSolved", "\(label)")
            let built: Level = try Compiler.build(escaping, start: Compiler.closedStart(recipe), id: "tl-x",
                                                  budget: 9)
            #expect(built.startPatterns == Compiler.closedStart(recipe) && built.id == "tl-x" && built.budget == 9)
        }
    }

    // MARK: T-011 — the hidden timeline, travel and the closed level

    @Test func hiddenTimelinesHoldTheTravelerAFullLoop() throws {
        for index in 0..<10 {
            let recipe: LabyrinthRecipe = Manifest.standardAuthored[index]
            let row: LabyrinthAuthoredRow = Self.authoredRows[index]
            let label: String = "authored \(index + 1)"
            let hidden: Compiler.HiddenTimeline = try #require(Compiler.hiddenTimeline(recipe))
            #expect(hidden.patterns.line == row.hidden, "\(label) hidden")
            #expect(hidden.horizon == row.horizon, "\(label) horizon")
            try Self.checkHiddenRule(recipe, label: label)
            try Self.checkClosedAndTravel(recipe, label: label)
            // The hidden patterns escape at the exit tick on the recipe's own level.
            let level: Level = try Self.keyLevel(recipe)
            #expect(Run.physicalJudge(level, hidden.patterns) == .escaped(tick: hidden.exit), "\(label)")
            // The slot vectors round-trip.
            let goal: [Int] = try #require(Compiler.goal(recipe))
            #expect(goal == TimeLockLabyrinthSolverTests.values(level, hidden.patterns), "\(label)")
            #expect(Compiler.values(recipe, hidden.patterns) == goal, "\(label)")
            #expect(Compiler.patterns(recipe, values: goal) == hidden.patterns, "\(label)")
            #expect(Compiler.freeGates(recipe) == level.freeGates, "\(label)")
        }
    }

    @Test(arguments: 0..<5) func draftsTravelAndCloseAsTheRun(band: Int) throws {
        let shape: LabyrinthBandShape = Self.shape(band)
        var drafts: Int = 0
        var repaired: Int = 0
        var closedSeen: Int = 0
        for (attempt, drafted) in Fixtures.seededDrafts(band: band, count: 40).enumerated() {
            guard case .success(let recipe) = drafted else { continue }
            drafts += 1
            let label: String = "band \(band) k \(attempt)"
            try Self.checkHiddenRule(recipe, label: label)
            try Self.checkClosedAndTravel(recipe, label: label)
            closedSeen += 1
            // Every repaired recipe: one repair round against the probe's competitor, and the repaired result.
            if let rival = Self.competitor(recipe),
               let next = Compiler.repair(recipe, competitor: rival, shape: shape) {
                try Self.checkClosedAndTravel(next, label: label + " repaired once")
                repaired += 1
            }
            if case .success(let fixed) = Compiler.repaired(recipe, shape: shape) {
                try Self.checkClosedAndTravel(fixed.recipe, label: label + " repaired")
                repaired += 1
            }
        }
        // The reason `closed` (research D3, F5): every sampled draft and repaired recipe has a closed level that
        // never escapes, by the checks above; MODEL: 2,017 of 2,017 over 400 seeds per band.
        print("PROBE compiler-closed band \(band) drafts=\(drafts) repaired=\(repaired) closed=\(closedSeen)")
        #expect(drafts > 0 && closedSeen == drafts)
    }

    // MARK: T-011 — the first drafts (hard model values)

    @Test(arguments: 0..<5) func firstDraftsEqualTheModel(band: Int) throws {
        let row: LabyrinthFirstDraft = Self.firstDrafts[band]
        #expect(row.band == band)
        #expect(SeedDerivation.derive(Manifest.standardSeed, index: UInt64(20 * band + 2)) == row.levelSeed)
        var random: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let recipe: LabyrinthRecipe = try Compiler.draft(Self.shape(band), random: &random).get()
        // A mismatch is traced to the first differing draw, never re-pinned.
        #expect(random == Fixtures.advanced(seed: row.attemptSeed, draws: row.draftDraws), "draft draws")
        #expect(recipe.columns == row.columns && recipe.rows == row.rows && recipe.loop == row.loop)
        #expect(recipe.route == row.route)
        #expect(recipe.gateIndices == row.gateIndices && recipe.locked == row.locked)
        #expect(Self.sentinelRows(recipe) == row.sentinels)
        #expect(recipe.hold == row.hold)
        let hidden: Compiler.HiddenTimeline = try #require(Compiler.hiddenTimeline(recipe))
        #expect(hidden.patterns.line == row.hidden && hidden.horizon == row.horizon)
        #expect(recipe.slack == Self.shape(band).slack && recipe.idea == nil && recipe.note == nil)
        // The verdict through the candidate step with an empty seen set, and the attempt's draws.
        var attempt: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let found: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
            Compiler.candidate(Self.shape(band), band: band, random: &attempt, seen: [])
        #expect(Self.outcome(found) == row.verdict)
        #expect(attempt == Fixtures.advanced(seed: row.attemptSeed, draws: row.attemptDraws), "attempt draws")
        if row.verdict == "accepted" {
            // MODEL: band index 2: 3 moves after one catcher round.
            let accepted: CurriculumCandidate<Compiler.Accepted> = try found.get()
            #expect(accepted.value.witness.moveCount == 3)
            #expect(accepted.value.repairs == 1)
            #expect(accepted.value.witness.target.line == row.hidden)
            #expect(accepted.value.recipe.sentinelPivots.count == 2)
        }
    }

    // MARK: T-011 — generation inside the shape

    @Test(arguments: 0..<5) func draftsLieInsideTheirShape(band: Int) throws {
        let shape: LabyrinthBandShape = Self.shape(band)
        let drafts: [Result<LabyrinthRecipe, CurriculumRejection>] = Fixtures.seededDrafts(band: band, count: 40)
        #expect(drafts.count == 40)
        var recipes: Int = 0
        var blocked: Int = 0
        for (attempt, drafted) in drafts.enumerated() {
            let label: String = "band \(band) k \(attempt)"
            guard case .success(let recipe) = drafted else {
                // `clash` is a guard (the placement filter): only `blocked` refuses a sampled draft.
                #expect(Self.outcome(drafted) == "blocked", "\(label)")
                blocked += 1
                continue
            }
            recipes += 1
            let grid: CellGrid = try #require(CellGrid(rows: recipe.rows, columns: recipe.columns), "\(label)")
            #expect(shape.patterns.contains(Self.roles(recipe)), "\(label) pattern")
            #expect(shape.loops.contains(recipe.loop), "\(label) loop")
            #expect(shape.columns.contains(recipe.columns) && shape.rows.contains(recipe.rows), "\(label) grid")
            // The route: a straight row west to east, or a bent walk of the drawn length over unused neighbours.
            if shape.bent {
                #expect(shape.route?.contains(recipe.route.count) == true, "\(label) route length")
                #expect(Set(recipe.route).count == recipe.route.count, "\(label) route repeats")
                for step in 1..<recipe.route.count {
                    #expect(grid.neighbours(of: recipe.route[step - 1]).contains(recipe.route[step]), "\(label)")
                }
            } else {
                let start: Int = (recipe.route.first ?? 0) / recipe.columns * recipe.columns
                #expect(recipe.route == Array(start..<(start + recipe.columns)), "\(label) straight row")
            }
            // Gates on distinct route indices 1 … n − 1, sorted; locked patterns with an open slot.
            var previous: Int = 0
            for index in recipe.gateIndices {
                #expect(index > previous && index <= recipe.route.count - 1, "\(label) gate index \(index)")
                previous = index
            }
            for gate in recipe.locked { #expect(recipe.start.gates[gate].contains(1), "\(label) locked g\(gate)") }
            #expect(shape.hold.contains(recipe.hold), "\(label) hold")
            #expect(shape.sentinels.contains(recipe.sentinelPivots.count), "\(label) sentinel count")
            // Corridors in the grid, disjoint, each meeting the route; offsets and directions of a shuttle.
            var used: Set<Int> = []
            for row in Self.sentinelRows(recipe) {
                let amplitude: Int = row[2]
                #expect(shape.amplitudes.contains(amplitude), "\(label) amplitude")
                let corridor: [Int] = Level.corridorCells(in: grid, pivot: row[0], axis: row[1],
                                                          amplitude: amplitude)
                #expect(corridor.count == 2 * amplitude + 1, "\(label) corridor in the grid")
                #expect(used.isDisjoint(with: corridor), "\(label) corridors disjoint")
                used.formUnion(corridor)
                #expect(!Set(corridor).isDisjoint(with: recipe.route), "\(label) corridor meets the route")
                #expect(ShuttleStep(amplitude: amplitude, offset: row[3], direction: row[4]) != nil, "\(label)")
            }
            // Never meeting the hidden traveler (no shared cell, no swap; the clash guard), escaping by the horizon.
            let closed: Level = try Self.closed(recipe)
            let hidden: LabyrinthPatterns = try Self.hidden(recipe)
            #expect(Self.neverMeets(closed, hidden), "\(label) a sentinel meets the hidden traveler")
            #expect(Self.escapes(Run.physicalJudge(closed, hidden)), "\(label) clash")
            #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil, "\(label)")
        }
        // Same seed, same draft and the same generator state; `generate` is the draft.
        var first: SeededRandom = Self.probeGenerator(band: band, attempt: 0)
        var second: SeededRandom = Self.probeGenerator(band: band, attempt: 0)
        let one: Result<LabyrinthRecipe, CurriculumRejection> = Compiler.generate(shape, random: &first)
        let two: Result<LabyrinthRecipe, CurriculumRejection> = Compiler.draft(shape, random: &second)
        #expect(one == two && first == second)
        #expect(Fixtures.seededDrafts(band: band, count: 40) == drafts)
        print("PROBE compiler-drafts band \(band) recipes=\(recipes) blocked=\(blocked) of 40")
    }

    @Test func blockedIsReachedBySeededDrafts() {
        // MODEL: the first blocked seeded draft of bands 2, 4 and 5 (indices 1, 3, 4): k 3 after 10 draws (a locked
        // gate drawn with no open slot), k 6 after 13 draws and k 19 after 9 draws (a bent route with no unused
        // neighbour).
        let named: [[Int]] = [[1, 3, 10], [3, 6, 13], [4, 19, 9]]
        for item in named {
            let seed: UInt64 = Fixtures.probeSeed(band: item[0], attempt: item[1])
            var random: SeededRandom = SeededRandom(seed: seed)
            let drafted: Result<LabyrinthRecipe, CurriculumRejection> = Compiler.draft(Self.shape(item[0]),
                                                                                       random: &random)
            #expect(Self.outcome(drafted) == "blocked", "band \(item[0]) k \(item[1])")
            #expect(random == Fixtures.advanced(seed: seed, draws: item[2]), "band \(item[0]) k \(item[1]) draws")
            var attempt: SeededRandom = SeededRandom(seed: seed)
            #expect(Self.outcome(Compiler.candidate(Self.shape(item[0]), band: item[0], random: &attempt,
                                                    seen: [])) == "blocked")
        }
        // Bands 1 and 3 never block (a straight route, no locked gate): none of 40 seeded drafts.
        for band in [0, 2] {
            for drafted in Fixtures.seededDrafts(band: band, count: 40) {
                #expect(Self.outcome(drafted) == "accepted", "band \(band)")
            }
        }
    }

    // MARK: T-019 — the timeline counter equals the solver (Q10; research D6)

    @Test(arguments: LabyrinthCounterRange.all) func counterEqualsTheSolver(range: LabyrinthCounterRange) throws {
        let cases: [LabyrinthProbeCase] = Fixtures.probeCases(band: range.band, range: range.range)
        try #require(cases.count == range.range.count, "\(range.testDescription)")
        #expect(Fixtures.probeLevels(band: range.band, range: range.range) == cases.map(\.level))
        var unique: Int = 0
        var timelines: Int = 0
        for item in cases {
            let label: String = "band \(range.band) k \(item.attempt)"
            let goal: [Int] = try #require(Compiler.goal(item.recipe), "\(label)")
            let mine: Compiler.TimelineCount = try #require(Compiler.timelines(item.level, goal: goal), "\(label)")
            let theirs: (count: Int, competitor: [Int]?) = try Self.solverCount(item.level, goal: goal)
            #expect(mine.count == theirs.count, "\(label) count")
            #expect(mine.competitor == theirs.competitor, "\(label) competitor")
            #expect(mine.timelines >= 1 && mine.timelines <= 125, "\(label) timelines \(mine.timelines)")
            #expect(mine.count >= 1, "\(label): the hidden patterns escape on the probe level")
            if mine.count == 1 { unique += 1 }
            timelines = max(timelines, mine.timelines)
        }
        print("PROBE counter-solver \(range.testDescription) levels=\(cases.count) settled=\(unique) "
              + "timelines-max=\(timelines)")
    }

    @Test func counterEqualsTheSolverOnAuthoredAndCommittedLevels() throws {
        for index in 0..<10 {
            let recipe: LabyrinthRecipe = Manifest.standardAuthored[index]
            let level: Level = try Self.keyLevel(recipe)
            let goal: [Int] = try #require(Compiler.goal(recipe))
            let mine: Compiler.TimelineCount = try #require(Compiler.timelines(level, goal: goal))
            #expect(mine.count == 1 && mine.competitor == nil, "authored \(index + 1)")
            let theirs: (count: Int, competitor: [Int]?) = try Self.solverCount(level, goal: goal)
            #expect(theirs.count == 1 && theirs.competitor == nil, "authored \(index + 1)")
        }
        // The committed small levels with the plain count (goal: the solver's first solution or zeros).
        let levels: [Level] = [try F.fxSmall(), try F.cxSwap(), try F.cxHold(), try F.cxAfter(), try F.solo(),
                               try F.pair(), try F.locked(), try F.trio(), try F.tight()]
        for level in levels {
            let zeros: [Int] = Array(repeating: 0, count: level.freeGates.count * level.loop)
            let mine: Compiler.TimelineCount = try #require(Compiler.timelines(level, goal: zeros), "\(level.id)")
            let theirs: (count: Int, competitor: [Int]?) = try Self.solverCount(level, goal: zeros)
            #expect(mine.count == theirs.count && mine.count == X.plainCount(level), "\(level.id)")
            #expect(mine.competitor == theirs.competitor, "\(level.id)")
        }
    }

    // MARK: T-019 — the probe

    @Test(arguments: 0..<5) func probesFollowTheFirstListedToggle(band: Int) throws {
        var built: Int = 0
        var escaping: Int = 0
        var settled: Int = 0
        for (attempt, drafted) in Fixtures.seededDrafts(band: band, count: 40).enumerated() {
            guard case .success(let recipe) = drafted else { continue }
            let label: String = "band \(band) k \(attempt)"
            let closed: Level = try Self.closed(recipe)
            let hidden: LabyrinthPatterns = try Self.hidden(recipe)
            let goal: [Int] = try #require(Compiler.goal(recipe), "\(label)")
            let first: LabyrinthToggle? = Run.moves(closed, hidden).first
            #expect(Compiler.firstToggle(recipe) == first, "\(label)")
            #expect(first == LabyrinthToggle(gate: Compiler.freeGates(recipe).first ?? -1, slot: 0), "\(label)")
            let start: LabyrinthPatterns = try #require(Compiler.probeStart(recipe), "\(label)")
            if let first { #expect(Run.applied(closed, hidden, first) == start, "\(label)") }
            let probe: CurriculumProbe = try Compiler.probe(recipe).get()
            switch try Compiler.probeLevel(recipe).get() {
            case .escaping(let patterns):
                escaping += 1
                #expect(patterns == start && Self.escapes(Run.physicalJudge(closed, start)), "\(label)")
                #expect(Self.buildRefusal(recipe, start: start)?.code == .startSolved, "\(label)")
                let values: [Int] = try #require(Compiler.values(recipe, start))
                #expect(probe == .ambiguous(goal: goal, solutions: [values]), "\(label)")
            case .built(let level):
                built += 1
                #expect(level.id == "tl-key" && level.budget == 40 && level.startPatterns == start, "\(label)")
                let rebuilt: Level = try Compiler.build(recipe, start: start, id: "tl-key", budget: 40)
                #expect(level == rebuilt, "\(label)")
                let count: Compiler.TimelineCount = try #require(Compiler.timelines(level, goal: goal))
                if count.count == 1 {
                    settled += 1
                    #expect(probe == .settled, "\(label)")
                } else {
                    let rival: [Int] = try #require(count.competitor, "\(label)")
                    #expect(probe == .ambiguous(goal: goal, solutions: [rival]), "\(label)")
                }
            }
        }
        print("PROBE compiler-probe band \(band) built=\(built) escaping=\(escaping) settled=\(settled)")
        #expect(built + escaping > 0)
    }

    @Test func authoredRecipesProbeSettled() throws {
        for index in 0..<10 {
            let recipe: LabyrinthRecipe = Manifest.standardAuthored[index]
            #expect(try Compiler.probe(recipe).get() == .settled, "authored \(index + 1)")
            guard case .success(.built(let level)) = Compiler.probeLevel(recipe) else {
                Issue.record("authored \(index + 1): no built probe level")
                continue
            }
            #expect(level.id == Manifest.keyID && level.budget == Manifest.keyBudget)
        }
    }

    // MARK: T-019 — the catcher (lift L2) and the lock

    @Test func catcherStartsFollowTheLiftedOrder() {
        // The catcher's candidate starts for amplitude A, standing offset k after t ticks, listed offset ascending and
        // +1 before −1 by plain stepping, equal `ShuttleStep.starts` for every A 1 … 4, k and t 0 … 8A.
        var checked: Int = 0
        for amplitude in 1...Level.maxAmplitude {
            for ticks in 0...(8 * amplitude) {
                for offset in -amplitude...amplitude {
                    var plain: [ShuttleStep] = []
                    for startOffset in -amplitude...amplitude {
                        for direction in [1, -1] {
                            guard let first = ShuttleStep(amplitude: amplitude, offset: startOffset,
                                                          direction: direction) else { continue }
                            var shuttle: ShuttleStep = first
                            for _ in 0..<ticks { shuttle = shuttle.stepped() }
                            if shuttle.offset == offset { plain.append(first) }
                        }
                    }
                    #expect(ShuttleStep.starts(amplitude: amplitude, standingAt: offset, afterTicks: ticks) == plain,
                            "A \(amplitude) offset \(offset) ticks \(ticks)")
                    checked += 1
                }
            }
        }
        #expect(checked > 0)
    }

    @Test(arguments: 0..<5) func repairsCatchFirstThenLock(band: Int) throws {
        let shape: LabyrinthBandShape = Self.shape(band)
        var kinds: [String: Int] = [:]
        var rounds: [Int: Int] = [:]
        for item in Fixtures.probeCases(band: band, range: 0..<40) {
            let recipe: LabyrinthRecipe = item.recipe
            let label: String = "band \(band) k \(item.attempt)"
            let hidden: LabyrinthPatterns = try Self.hidden(recipe)
            if let rival = Self.competitor(recipe) {
                let next: LabyrinthRecipe? = Compiler.repair(recipe, competitor: rival, shape: shape)
                let free: [Int] = Compiler.freeGates(recipe)
                let catcher: Compiler.SentinelPlacement? = recipe.sentinelPivots.count < shape.mostSentinels
                    ? Compiler.catcher(recipe, competitor: rival, amplitudes: shape.amplitudes) : nil
                if let catcher {
                    #expect(next == Compiler.copy(recipe, adding: catcher), "\(label) catcher first")
                    try Self.checkCatcher(recipe, catcher, rival: rival, label: label)
                } else if recipe.locked.count < shape.mostLocked && free.count >= 2 {
                    var gate: Int? = nil
                    for candidate in free where rival.gates[candidate] != hidden.gates[candidate] {
                        gate = candidate
                        break
                    }
                    let locked: Int = try #require(gate, "\(label): the competitor differs from the hidden patterns")
                    let repaired: LabyrinthRecipe = try #require(next, "\(label) lock")
                    #expect(repaired.locked == (recipe.locked + [locked]).sorted(), "\(label) lock")
                    #expect(repaired.start.gates[locked] == hidden.gates[locked], "\(label) locked pattern")
                    #expect(repaired.sentinelPivots == recipe.sentinelPivots, "\(label) no sentinel added")
                } else {
                    #expect(next == nil, "\(label): no catcher and no lock")
                }
                if let next {
                    // The hidden pattern set still escapes after the repair, its timeline unchanged.
                    let nextHidden: LabyrinthPatterns = try Self.hidden(next)
                    let nextClosed: Level = try Self.closed(next)
                    #expect(nextHidden == hidden, "\(label)")
                    #expect(Self.escapes(Run.physicalJudge(nextClosed, hidden)), "\(label)")
                }
            }
            switch Compiler.repaired(recipe, shape: shape) {
            case .success(let fixed):
                #expect(fixed.rounds <= Compiler.maxRepairs && fixed.kinds.count == fixed.rounds, "\(label)")
                #expect(try Compiler.probe(fixed.recipe).get() == .settled, "\(label)")
                #expect(fixed.recipe.sentinelPivots.count <= shape.mostSentinels, "\(label)")
                #expect(fixed.recipe.locked.count <= shape.mostLocked, "\(label)")
                let fixedClosed: Level = try Self.closed(fixed.recipe)
                #expect(Self.escapes(Run.physicalJudge(fixedClosed, hidden)), "\(label)")
                for kind in fixed.kinds {
                    #expect(kind == "catcher" || kind == "lock", "\(label) kind \(kind)")
                    kinds[kind, default: 0] += 1
                }
                rounds[fixed.rounds, default: 0] += 1
            case .failure(let rejection):
                #expect(rejection.reason == "ambiguous", "\(label) \(rejection.reason)")
            }
        }
        var text: String = ""
        for round in rounds.keys.sorted() { text += " rounds\(round)=\(rounds[round] ?? 0)" }
        for kind in kinds.keys.sorted() { text += " \(kind)=\(kinds[kind] ?? 0)" }
        print("PROBE compiler-repairs band \(band)" + text)
        // Bands 1 and 2 never repair (one sentinel, one free gate).
        if band < 2 { #expect(kinds.isEmpty) }
    }

    /// Checks one catcher of `recipe` against `rival`: on the repaired closed level the hidden patterns still escape
    /// and the competitor does not; the new sentinel's cells are `sentinelCells`; at the first tick t ≥ 1 it stands
    /// on the competitor traveler's cell (the hidden traveler elsewhere) at offset k, and its start is among
    /// `ShuttleStep.starts(amplitude: A, standingAt: k, afterTicks: t)`.
    static func checkCatcher(_ recipe: LabyrinthRecipe, _ catcher: Compiler.SentinelPlacement,
                             rival: LabyrinthPatterns, label: String) throws {
        let next: LabyrinthRecipe = Compiler.copy(recipe, adding: catcher)
        let closed: Level = try Self.closed(next)
        let hidden: LabyrinthPatterns = try Self.hidden(recipe)
        #expect(Self.escapes(Run.physicalJudge(closed, hidden)), "\(label) catcher keeps the hidden escape")
        #expect(!Self.escapes(Run.physicalJudge(closed, rival)), "\(label) catcher stops the competitor")
        let sentinel: Int = recipe.sentinelPivots.count
        #expect(Self.sentinelRows(next).last == [catcher.pivot, catcher.axis, catcher.amplitude, catcher.offset,
                                                 catcher.direction], "\(label)")
        let rows: [[Int]] = Run.steps(closed, rival)
        let hiddenRows: [[Int]] = Run.steps(closed, hidden)
        var column: [Int] = []
        for row in rows { column.append(row[1 + sentinel]) }
        #expect(Compiler.sentinelCells(catcher, grid: closed.grid, through: closed.horizon) == column, "\(label)")
        var found: Bool = false
        for tick in 1..<rows.count {
            let traveler: Int = closed.route[rows[tick][0]]
            guard rows[tick][1 + sentinel] == traveler, closed.route[hiddenRows[tick][0]] != traveler else {
                continue
            }
            let grid: CellGrid = closed.grid
            let offset: Int = catcher.axis == 0 ? grid.column(of: traveler) - grid.column(of: catcher.pivot)
                : grid.row(of: traveler) - grid.row(of: catcher.pivot)
            let start: ShuttleStep? = ShuttleStep(amplitude: catcher.amplitude, offset: catcher.offset,
                                                  direction: catcher.direction)
            let starts: [ShuttleStep] = ShuttleStep.starts(amplitude: catcher.amplitude, standingAt: offset,
                                                           afterTicks: tick)
            if let start {
                #expect(starts.contains(start), "\(label) start among the lifted starts")
            } else {
                Issue.record("\(label): the catcher's start is not a shuttle")
            }
            found = true
            break
        }
        #expect(found, "\(label): the catcher never stands on the competitor's cell")
    }

    @Test func firstDraftRepairsEqualTheModel() throws {
        // Band index 2: one catcher round, then accepted. MODEL: competitor "11|01", catcher (8, 1, 1, 0, +1).
        let three: LabyrinthFirstDraft = Self.firstDrafts[2]
        var random: SeededRandom = SeededRandom(seed: three.attemptSeed)
        let draft: LabyrinthRecipe = try Compiler.draft(Self.shape(2), random: &random).get()
        #expect(Self.competitor(draft)?.line == "11|01")
        let fixed: Compiler.Repaired = try Compiler.repaired(draft, shape: Self.shape(2)).get()
        #expect(fixed.rounds == 1 && fixed.kinds == ["catcher"])
        #expect(Self.sentinelRows(fixed.recipe) == [[18, 1, 2, 1, -1], [8, 1, 1, 0, 1]])
        // Band index 4: one catcher round, then no catcher (3 sentinels) and no lock (1 locked): ambiguous.
        // MODEL: competitor values 0100 0001 0001 (free gates 0, 1, 3), catcher (5, 0, 1, −1, +1), second competitor
        // 0100 1000 0001.
        let five: LabyrinthFirstDraft = Self.firstDrafts[4]
        var other: SeededRandom = SeededRandom(seed: five.attemptSeed)
        let wide: LabyrinthRecipe = try Compiler.draft(Self.shape(4), random: &other).get()
        let rival: LabyrinthPatterns = try #require(Self.competitor(wide))
        #expect(rival.line == "0100|0001|1101|0001")
        let once: LabyrinthRecipe = try #require(Compiler.repair(wide, competitor: rival, shape: Self.shape(4)))
        #expect(Self.sentinelRows(once) == [[10, 1, 1, -1, 1], [25, 0, 2, -1, -1], [5, 0, 1, -1, 1]])
        let second: LabyrinthPatterns = try #require(Self.competitor(once))
        #expect(second.line == "0100|1000|1101|0001")
        #expect(Compiler.repair(once, competitor: second, shape: Self.shape(4)) == nil)
        #expect(Self.outcome(Compiler.repaired(wide, shape: Self.shape(4))) == "ambiguous")
        #expect(Self.outcome(Compiler.repaired(wide, shape: Self.shape(4), maxRounds: 0)) == "ambiguous")
        // Band index 0 (counterexample 2): no second sentinel, no lock.
        let one: LabyrinthFirstDraft = Self.firstDrafts[0]
        var small: SeededRandom = SeededRandom(seed: one.attemptSeed)
        let first: LabyrinthRecipe = try Compiler.draft(Self.shape(0), random: &small).get()
        let firstRival: LabyrinthPatterns = try #require(Self.competitor(first))
        #expect(Compiler.repair(first, competitor: firstRival, shape: Self.shape(0)) == nil)
    }

    // MARK: T-019 — the walked start and acceptance

    @Test func walkedStartReplaysFromTheHiddenPatterns() throws {
        let row: LabyrinthFirstDraft = Self.firstDrafts[2]
        let shape: LabyrinthBandShape = Self.shape(2)
        var random: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let draft: LabyrinthRecipe = try Compiler.draft(shape, random: &random).get()
        let fixed: Compiler.Repaired = try Compiler.repaired(draft, shape: shape).get()
        let hidden: LabyrinthPatterns = try Self.hidden(fixed.recipe)
        let closed: Level = try Self.closed(fixed.recipe)
        // The walk by hand: the length, then one draw per step over the listed toggles that differ from the state
        // before the last toggle, replayed from the hidden patterns. MODEL: 5 steps g1 s1, g0 s1, g0 s0, g1 s0, g0 s0.
        var copy: SeededRandom = random
        let steps: Int = copy.int(shape.walk)
        #expect(steps == 5)
        let puzzle: TimeLockLabyrinthPuzzle = TimeLockLabyrinthPuzzle(level: closed)
        let moves: [LabyrinthToggle] = try #require(PuzzleWalk.walk(puzzle, from: hidden, steps: steps,
                                                                    random: &copy))
        #expect(Self.texts(moves) == ["g1 s1", "g0 s1", "g0 s0", "g1 s0", "g0 s0"])
        let replayed: LabyrinthPatterns? = PuzzleReplay.replayed(puzzle, moves: moves, from: hidden)
        let start: LabyrinthPatterns = try Compiler.started(fixed.recipe, walk: shape.walk, random: &random).get().start
        #expect(start == replayed && start.line == "00|10")
        #expect(random == copy && random == Fixtures.advanced(seed: row.attemptSeed, draws: row.attemptDraws))
        // The level at the start passes the pre-check; the accepted witness targets the hidden patterns, contrasts
        // with the first listed toggle and replays at budget moves + slack.
        let level: Level = try Compiler.build(fixed.recipe, start: start, id: "tl-key", budget: 40)
        #expect(Compiler.precheck(level, target: hidden, moves: shape.moves) == nil)
        let witness: LabyrinthWitness = try Compiler.accept(level, target: hidden, moves: shape.moves,
                                                            slack: shape.slack).get()
        #expect(witness.moveCount == 3 && witness.target == hidden && witness.solutionCount == 1)
        let startValues: [Int] = try #require(Compiler.values(fixed.recipe, start))
        let goal: [Int] = try #require(Compiler.goal(fixed.recipe))
        #expect(witness.moveCount == Self.distance(startValues, goal))
        #expect(witness.contrast?.move == Run.moves(level, hidden).first)
        let final: Level = try #require(Compiler.rebudgeted(level, budget: witness.moveCount + shape.slack))
        #expect(final.budget == witness.moveCount + shape.slack && final.id == level.id)
        #expect(TimeLockLabyrinthReplay.verify(final, witness: witness))
    }

    @Test func precheckReachesItsReasons() throws {
        let after: Level = try F.cxAfter()
        let hold: Level = try F.cxHold()
        let solo: Level = try F.solo()
        let tight: Level = try F.tight()
        // 0 escaping pattern sets: cx-hold (physically none escapes).
        #expect(Self.outcome(Compiler.precheck(hold, target: Self.patterns("01"), moves: 1...12)) == "unsolvable")
        // More than one: r03-g20-solo (3) and r03-g20-tight (2).
        #expect(Self.outcome(Compiler.precheck(solo, target: Self.patterns("100"), moves: 1...12)) == "ambiguous")
        #expect(Self.outcome(Compiler.precheck(tight, target: Self.patterns("10"), moves: 1...12)) == "ambiguous")
        // One solution that is not the target ("001" escapes, "100" does not).
        #expect(Self.outcome(Compiler.precheck(after, target: Self.patterns("100"), moves: 1...12)) == "targetFails")
        // The Hamming distance 1 outside 2 … 3; inside 1 … 2 the pre-check passes.
        #expect(Self.outcome(Compiler.precheck(after, target: Self.patterns("001"), moves: 2...3)) == "outOfBand")
        #expect(Compiler.precheck(after, target: Self.patterns("001"), moves: 1...2) == nil)
    }

    @Test func acceptReachesItsReasons() throws {
        let after: Level = try F.cxAfter()
        let solution: LabyrinthPatterns = Self.patterns("001")
        // Accepted: one toggle (g0 s2), unique, certified, contrast g0 s0 caught:6:0.
        let witness: LabyrinthWitness = try Compiler.accept(after, target: solution, moves: 1...12, slack: 4).get()
        #expect(witness.moveCount == 1 && witness.target == solution && witness.isUnique)
        #expect(witness.certificate != nil && witness.contrast?.move == LabyrinthToggle(gate: 0, slot: 0))
        // The thrown solver error: budget 0 → invalidLevel.
        #expect(Self.outcome(Compiler.accept(after, target: solution, moves: 1...12, slack: 4,
                                             budget: 0)) == "invalidLevel")
        // The shared undecided: work budget 1.
        #expect(Self.outcome(Compiler.accept(after, target: solution, moves: 1...12, slack: 4,
                                             budget: 1)) == "undecided")
        // targetFails: hidden patterns that do not escape.
        #expect(!Self.escapes(Run.physicalJudge(after, Self.patterns("100"))))
        #expect(Self.outcome(Compiler.accept(after, target: Self.patterns("100"), moves: 1...12,
                                             slack: 4)) == "targetFails")
        // cx-swap (every pattern set caught): the pre-check's unsolvable; accept judges the target first (spec
        // "Reasons" order), so a target that cannot escape is targetFails before any solve.
        // Then ambiguous (r03-g20-tight: 2 escaping), outOfBand, overBudget.
        let swap: Level = try F.cxSwap()
        let tight: Level = try F.tight()
        #expect(Self.outcome(Compiler.precheck(swap, target: Self.patterns("00"), moves: 1...12)) == "unsolvable")
        #expect(Self.outcome(Compiler.accept(swap, target: Self.patterns("00"), moves: 1...12,
                                             slack: 4)) == "targetFails")
        #expect(X.plainCount(tight) == 2)
        #expect(Self.outcome(Compiler.accept(tight, target: Self.patterns("10"), moves: 1...12,
                                             slack: 4)) == "ambiguous")
        #expect(Self.outcome(Compiler.accept(after, target: solution, moves: 2...3, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(after, target: solution, moves: 1...12, slack: 40)) == "overBudget")
        // The public accept is the internal one at the work budget 4,000,000.
        #expect(Compiler.workBudget == 4_000_000 && Compiler.maxRepairs == 8)
        #expect(Compiler.accept(after, target: solution, moves: 1...12, slack: 4)
                    == Compiler.accept(after, target: solution, moves: 1...12, slack: 4, budget: Compiler.workBudget))
    }

    // MARK: T-019 — counterexamples

    @Test func counterexampleOneIsAmbiguousWithEitherTarget() throws {
        // The committed r03-g20-solo: 3 escaping pattern sets (001, 100, 101) from 2 timelines.
        let solo: Level = try F.solo()
        let goal: [Int] = [1, 0, 0]
        let count: Compiler.TimelineCount = try #require(Compiler.timelines(solo, goal: goal))
        #expect(count.count == 3 && count.competitor == [0, 0, 1])
        #expect(X.plainCount(solo) == 3)
        let theirs: (count: Int, competitor: [Int]?) = try Self.solverCount(solo, goal: goal)
        #expect(theirs.count == 3 && theirs.competitor == [0, 0, 1])
        print("PROBE counterexample-1 timelines=\(count.timelines)")
        // As an authored recipe with either target: its hidden patterns "100", its probe ambiguous against "001",
        // refused recipe(index:reason: "ambiguous").
        for target in ["100", "001"] {
            let recipe: LabyrinthRecipe = Fixtures.cx1Recipe(target: target)
            #expect(try Self.hidden(recipe).line == "100", "target \(target)")
            #expect(Self.levelRefusal(recipe) == nil, "target \(target): start \(recipe.start.line) builds")
            #expect(try Compiler.probe(recipe).get() == .ambiguous(goal: goal, solutions: [[0, 0, 1]]))
            #expect(Self.authoredRefusal(recipe, index: 0, band: 0, seen: [])
                        == .recipe(index: 0, reason: "ambiguous"), "target \(target)")
            #expect(Self.authoredRefusal(recipe, index: 0, band: 0, seen: [])?.reasonCode == "r3-g20.curriculum")
        }
    }

    @Test func counterexampleTwoIsAmbiguous() throws {
        let recipe: LabyrinthRecipe = Fixtures.cx2Recipe
        // The first draft of band index 0 has the same geometry (index 2, attempt 0).
        var random: SeededRandom = SeededRandom(seed: Self.firstDrafts[0].attemptSeed)
        let draft: LabyrinthRecipe = try Compiler.draft(Self.shape(0), random: &random).get()
        #expect(draft.columns == recipe.columns && draft.rows == recipe.rows && draft.route == recipe.route)
        #expect(draft.gateIndices == recipe.gateIndices && draft.loop == recipe.loop && draft.hold == recipe.hold)
        #expect(Self.sentinelRows(draft) == Self.sentinelRows(recipe))
        #expect(Compiler.geometryKey(draft) == Compiler.geometryKey(recipe))
        // Hidden "01" escapes at tick 4; the competitor "11" (no wait) at tick 3.
        let hidden: Compiler.HiddenTimeline = try #require(Compiler.hiddenTimeline(recipe))
        #expect(hidden.patterns.line == "01" && hidden.exit == 4 && hidden.horizon == 4)
        let closed: Level = try Self.closed(recipe)
        #expect(Run.physicalJudge(closed, Self.patterns("01")) == .escaped(tick: 4))
        #expect(Run.physicalJudge(closed, Self.patterns("11")) == .escaped(tick: 3))
        // The probe start "11" escapes itself: the competitor; band 1 has no second sentinel and no lock.
        guard case .success(.escaping(let start)) = Compiler.probeLevel(recipe) else {
            Issue.record("counterexample 2: the probe start does not escape")
            return
        }
        #expect(start.line == "11")
        #expect(try Compiler.probe(recipe).get() == .ambiguous(goal: [0, 1], solutions: [[1, 1]]))
        #expect(Compiler.repair(recipe, competitor: start, shape: Self.shape(0)) == nil)
        #expect(Self.outcome(Compiler.repaired(recipe, shape: Self.shape(0))) == "ambiguous")
        // Three escaping pattern sets in all (01, 10, 11); at the start "00" the counter equals the solver.
        let level: Level = try Self.keyLevel(recipe)
        let count: Compiler.TimelineCount = try #require(Compiler.timelines(level, goal: [0, 1]))
        #expect(count.count == 3 && count.competitor == [1, 0])
        let theirs: (count: Int, competitor: [Int]?) = try Self.solverCount(level, goal: [0, 1])
        #expect(theirs.count == 3 && theirs.competitor == [1, 0])
        // As an authored recipe: refused recipe(index:reason: "ambiguous").
        #expect(Self.authoredRefusal(recipe, index: 0, band: 0, seen: []) == .recipe(index: 0, reason: "ambiguous"))
    }

    @Test func counterexampleThreeFoldsBackWalksHomeOrIsFlagged() throws {
        let shape: LabyrinthBandShape = Self.shape(1)
        // Index 22, attempt 30: the 3-step walk g0 s2, g0 s0, g0 s2 leaves "101|001", one toggle from "001|001":
        // outOfBand against moves 2 … 3. MODEL: 13 draft draws, 17 attempt draws, start caught:4:0.
        let folded: UInt64 = Self.catalogSeed(index: 22, attempt: 30)
        var random: SeededRandom = SeededRandom(seed: folded)
        let draft: LabyrinthRecipe = try Compiler.draft(shape, random: &random).get()
        #expect(random == Fixtures.advanced(seed: folded, draws: 13))
        #expect(draft.columns == 5 && draft.rows == 3 && draft.loop == 3 && draft.route == [5, 6, 7, 8, 9])
        #expect(draft.gateIndices == [1, 2] && draft.locked == [1] && draft.hold == 0)
        #expect(Self.sentinelRows(draft) == [[8, 1, 1, 0, -1]])
        let fixed: Compiler.Repaired = try Compiler.repaired(draft, shape: shape).get()
        #expect(fixed.rounds == 0)
        let hidden: LabyrinthPatterns = try Self.hidden(fixed.recipe)
        #expect(hidden.line == "001|001")
        let closed: Level = try Self.closed(fixed.recipe)
        var copy: SeededRandom = random
        let steps: Int = copy.int(shape.walk)
        let moves: [LabyrinthToggle]? = PuzzleWalk.walk(TimeLockLabyrinthPuzzle(level: closed), from: hidden,
                                                        steps: steps, random: &copy)
        #expect(Self.texts(moves ?? []) == ["g0 s2", "g0 s0", "g0 s2"])
        let start: LabyrinthPatterns = try Compiler.started(fixed.recipe, walk: shape.walk, random: &random).get().start
        #expect(start.line == "101|001")
        let level: Level = try Compiler.build(fixed.recipe, start: start, id: "tl-key", budget: 40)
        #expect(Run.physicalJudge(level, start) == .caught(tick: 4, sentinel: 0))
        #expect(Self.outcome(Compiler.precheck(level, target: hidden, moves: shape.moves)) == "outOfBand")
        var attempt: SeededRandom = SeededRandom(seed: folded)
        #expect(Self.outcome(Compiler.candidate(shape, band: 1, random: &attempt, seen: [])) == "outOfBand")
        #expect(attempt == Fixtures.advanced(seed: folded, draws: 17))
        // Index 32, attempt 42: the 4-step walk g0 s2, g0 s0, g0 s2, g0 s0 comes home to "100|001": startSolved,
        // invalidLevel. MODEL: 13 draft draws, 18 attempt draws.
        let home: UInt64 = Self.catalogSeed(index: 32, attempt: 42)
        var homeRandom: SeededRandom = SeededRandom(seed: home)
        let homeDraft: LabyrinthRecipe = try Compiler.draft(shape, random: &homeRandom).get()
        #expect(homeRandom == Fixtures.advanced(seed: home, draws: 13))
        #expect(homeDraft.columns == 6 && homeDraft.rows == 4 && homeDraft.route == [0, 1, 2, 3, 4, 5])
        #expect(homeDraft.gateIndices == [2, 4] && homeDraft.locked == [1] && homeDraft.hold == 2)
        #expect(Self.sentinelRows(homeDraft) == [[9, 1, 1, -1, 1]])
        let homeFixed: Compiler.Repaired = try Compiler.repaired(homeDraft, shape: shape).get()
        let homeHidden: LabyrinthPatterns = try Self.hidden(homeFixed.recipe)
        #expect(homeHidden.line == "100|001")
        var homeCopy: SeededRandom = homeRandom
        let homeSteps: Int = homeCopy.int(shape.walk)
        let homeClosed: Level = try Self.closed(homeFixed.recipe)
        let homeMoves: [LabyrinthToggle]? = PuzzleWalk.walk(TimeLockLabyrinthPuzzle(level: homeClosed),
                                                            from: homeHidden, steps: homeSteps, random: &homeCopy)
        #expect(Self.texts(homeMoves ?? []) == ["g0 s2", "g0 s0", "g0 s2", "g0 s0"])
        let homeStart: LabyrinthPatterns = try Compiler.started(homeFixed.recipe, walk: shape.walk,
                                                                random: &homeRandom).get().start
        #expect(homeStart == homeHidden)
        #expect(Self.buildRefusal(homeFixed.recipe, start: homeStart)?.code == .startSolved)
        var homeAttempt: SeededRandom = SeededRandom(seed: home)
        #expect(Self.outcome(Compiler.candidate(shape, band: 1, random: &homeAttempt, seen: [])) == "invalidLevel")
        #expect(homeAttempt == Fixtures.advanced(seed: home, draws: 18))
        // cx-flag (r03-g20-cx-after's data, certifiedImpossible): solved in one toggle with contradictsFlag, refused
        // unverified; unflagged at budget 40 it is outOfBand against band 2's moves 2 … 3.
        let flag: Level = try X.cxFlag()
        guard case .solved(let flagged) = try TimeLockLabyrinthSolver.solve(flag) else {
            Issue.record("cx-flag is not solved")
            return
        }
        #expect(flagged.contradictsFlag && flagged.moveCount == 1 && flagged.solutionCount == 1)
        #expect(Self.outcome(Compiler.accept(flag, target: Self.patterns("001"), moves: 1...2,
                                             slack: 4)) == "unverified")
        let unflagged: Level = try Level(id: "tl-key", columns: 6, rows: 5, route: [12, 13, 14, 15, 16, 17],
                                         gateIndices: [1], gatePatterns: [[0, 0, 0]], loop: 3, sentinelPivots: [17],
                                         sentinelAxes: [1], sentinelAmplitudes: [2], sentinelOffsets: [2],
                                         sentinelDirections: [-1], hold: 2, horizon: 10, budget: 40)
        #expect(Self.outcome(Compiler.accept(unflagged, target: Self.patterns("001"), moves: shape.moves,
                                             slack: shape.slack)) == "outOfBand")
        // r03-g20-tight (budget 1, one toggle, 2 escaping pattern sets) is refused ambiguous.
        let tight: Level = try F.tight()
        #expect(Self.outcome(Compiler.accept(tight, target: Self.patterns("10"), moves: 1...2,
                                             slack: 0)) == "ambiguous")
    }

    // MARK: T-019 — keys (lift L1)

    @Test func keyImagesMapEveryPartOfTheGeometry() throws {
        for index in 0..<10 {
            let recipe: LabyrinthRecipe = Manifest.standardAuthored[index]
            let label: String = "authored \(index + 1)"
            let grid: CellGrid = try #require(CellGrid(rows: recipe.rows, columns: recipe.columns))
            let horizon: Int = try #require(Compiler.hiddenTimeline(recipe)).horizon
            var gates: [[Int]] = []
            for gate in 0..<recipe.gateIndices.count {
                let isLocked: Bool = recipe.locked.contains(gate)
                let bits: [Int] = isLocked ? recipe.start.gates[gate] : Array(repeating: 0, count: recipe.loop)
                gates.append([recipe.gateIndices[gate], isLocked ? 1 : 0] + bits)
            }
            var images: [Compiler.KeyImage] = []
            for symmetry in GridSymmetry.allCases {
                let image: Compiler.KeyImage = try #require(Compiler.keyImage(recipe, under: symmetry),
                                                            "\(label) \(symmetry)")
                images.append(image)
                let swapped: Bool = Self.swapsSides(symmetry)
                #expect(image.columns == (swapped ? recipe.rows : recipe.columns), "\(label) \(symmetry)")
                #expect(image.rows == (swapped ? recipe.columns : recipe.rows), "\(label) \(symmetry)")
                var route: [Int] = []
                for cell in recipe.route { route.append(Self.mapped(grid, cell, symmetry) ?? -1) }
                #expect(image.route == route, "\(label) \(symmetry) route")
                #expect(image.gates == gates, "\(label) \(symmetry) gates in route order")
                var sentinels: [[Int]] = []
                for row in Self.sentinelRows(recipe) {
                    let step: (axis: Int, sign: Int) = try #require(grid.stepImage(axis: row[1], sign: 1,
                                                                                   under: symmetry))
                    sentinels.append([Self.mapped(grid, row[0], symmetry) ?? -1, step.axis, row[2],
                                      row[3] * step.sign, row[4] * step.sign])
                }
                #expect(image.sentinels == Self.sortedRows(sentinels), "\(label) \(symmetry) sentinels")
                #expect(image.hold == recipe.hold && image.horizon == horizon && image.loop == recipe.loop)
            }
            #expect(images.count == 8)
            #expect(Compiler.geometryKey(recipe) == CanonicalJSON.leastFingerprint(images), "\(label) key")
        }
    }

    @Test func geometryKeyIgnoresCopiesAndUnkeyedFields() throws {
        for index in 0..<10 {
            let recipe: LabyrinthRecipe = Manifest.standardAuthored[index]
            let label: String = "authored \(index + 1)"
            let key: String = Compiler.geometryKey(recipe)
            #expect(Compiler.geometryKey(Fixtures.mirrored(recipe)) == key, "\(label) mirrored")
            #expect(Compiler.geometryKey(Fixtures.transposed(recipe)) == key, "\(label) transposed")
            #expect(Compiler.geometryKey(Fixtures.relisted(recipe)) == key, "\(label) relisted")
            // The start, free patterns, slack, idea and note are not keyed; the hold is.
            #expect(Compiler.geometryKey(Self.withStart(recipe, Compiler.closedStart(recipe))) == key, "\(label)")
            #expect(Compiler.geometryKey(Self.changed(recipe, slack: 0, idea: .cycle, note: "other")) == key)
            #expect(Compiler.geometryKey(Self.changed(recipe, hold: recipe.hold == 0 ? 1 : 0)) != key, "\(label)")
        }
        // Authored 7's three copies: one key, three new "tl-key" fingerprints, one solution each.
        let seven: LabyrinthRecipe = Manifest.standardAuthored[6]
        var fingerprints: Set<String> = [try Self.keyLevel(seven).fingerprint]
        for copy in [Fixtures.mirrored(seven), Fixtures.transposed(seven), Fixtures.relisted(seven)] {
            let level: Level = try Self.keyLevel(copy)
            fingerprints.insert(level.fingerprint)
            guard case .solved(let witness) = try TimeLockLabyrinthSolver.solve(level) else {
                Issue.record("a copy of authored 7 is not solved")
                continue
            }
            #expect(witness.solutionCount == 1 && witness.moveCount == 4)
        }
        #expect(fingerprints.count == 4)
    }

    // MARK: T-019 — the committed pins are unchanged

    @Test func committedPinsAreUnchanged() throws {
        let levels: [Level] = try F.fixtures()
        try #require(levels.count == TimeLockLabyrinthLevelTests.pinnedFingerprints.count)
        for index in 0..<levels.count {
            F.checkPin("fingerprint \(levels[index].id)", levels[index].fingerprint,
                       TimeLockLabyrinthLevelTests.pinnedFingerprints[index])
        }
        let small: Level = try F.fxSmall()
        let swap: Level = try F.cxSwap()
        let after: Level = try F.cxAfter()
        let flag: Level = try X.cxFlag()
        let budgetTwo: Level = try X.fxB2()
        F.checkPin("digest r03-g20-fx-small", Run.judgementDigest(small) ?? "nil",
                   TimeLockLabyrinthRunTests.pinnedSmallDigest)
        F.checkPin("digest r03-g20-cx-swap", Run.judgementDigest(swap) ?? "nil",
                   TimeLockLabyrinthRunTests.pinnedSwapDigest)
        F.checkPin("digest r03-g20-cx-after", Run.judgementDigest(after) ?? "nil",
                   TimeLockLabyrinthRunTests.pinnedAfterDigest)
        F.checkPin("fingerprint r03-g20-cx-flag", flag.fingerprint,
                   "e39f33b38aca008e107a93ed0cb9415f87b3792c369c2d7c7310dcd00107fe99")
        F.checkPin("fingerprint r03-g20-fx-b2", budgetTwo.fingerprint,
                   "1576d67cb25693352e8ab6d888a6751a9c70471db5953d0c896969af751a70ac")
    }

    // MARK: T-025 — ideas

    @Test func authoredRecipesUseTheirIdeas() throws {
        for index in 0..<10 {
            let recipe: LabyrinthRecipe = Manifest.standardAuthored[index]
            let label: String = "authored \(index + 1)"
            let level: Level = try Self.keyLevel(recipe)
            let hidden: LabyrinthPatterns = try Self.hidden(recipe)
            let witness: LabyrinthWitness = try Compiler.accept(level, target: hidden, moves: 1...12,
                                                                slack: recipe.slack).get()
            let ideas: Set<LabyrinthIdea> = Compiler.ideas(level, witness: witness)
            #expect(ideas == Self.authoredRows[index].ideas, "\(label)")
            let tag: LabyrinthIdea = try #require(recipe.idea, "\(label) has an idea tag")
            #expect(ideas.contains(tag), "\(label) uses its tag")
            #expect(Compiler.introduction(of: tag) == index / 2, "\(label) introduces its tag")
            #expect(Compiler.isTaught(ideas, band: index / 2), "\(label) taught in its band")
        }
    }

    @Test func everyIdeaHasAConstructedCase() throws {
        // `wait` and `open` by the witness: authored 1 closes slots only (wait, never open); r03-g20-cx-after opens
        // g0 s2 only (open, never wait; vigil by its hold 2).
        let first: LabyrinthRecipe = Manifest.standardAuthored[0]
        let firstLevel: Level = try Self.keyLevel(first)
        let firstHidden: LabyrinthPatterns = try Self.hidden(first)
        let firstWitness: LabyrinthWitness = try Compiler.accept(firstLevel, target: firstHidden, moves: 1...12,
                                                                 slack: 4).get()
        #expect(Compiler.ideas(firstLevel, witness: firstWitness) == [.wait])
        let after: Level = try F.cxAfter()
        let afterWitness: LabyrinthWitness = try Compiler.accept(after, target: Self.patterns("001"), moves: 1...12,
                                                                 slack: 4).get()
        #expect(Compiler.ideas(after, witness: afterWitness) == [.open, .vigil])
        // The level's own ideas on constructed 9×3 levels, each at its threshold and one below (MODEL: every one
        // validates and is stranded at its start).
        var cases: [(level: Level, ideas: Set<LabyrinthIdea>)] = []
        cases.append((level: try Self.ideaLevel(), ideas: []))
        cases.append((level: try Self.ideaLevel(hold: 2), ideas: [.vigil]))
        cases.append((level: try Self.ideaLevel(hold: 1), ideas: []))
        cases.append((level: try Self.ideaLevel(gates: [1, 3], patterns: [[0, 0], [0, 0]]), ideas: [.relay]))
        cases.append((level: try Self.ideaLevel(gates: [1, 3], patterns: [[0, 0], [1, 0]], locked: [1]),
                      ideas: [.lock]))
        let two: [[Int]] = [[2, 0, 1, 0, 1], [6, 0, 1, 0, 1]]
        cases.append((level: try Self.ideaLevel(sentinels: two), ideas: [.crossfire]))
        cases.append((level: try Self.ideaLevel(sentinels: two + [[22, 0, 1, 0, 1]]), ideas: [.crossfire, .trio]))
        cases.append((level: try Self.ideaLevel(route: [9, 10, 11, 20, 21, 22]), ideas: [.bend]))
        cases.append((level: try Self.ideaLevel(sentinels: [[4, 0, 3, 0, 1]]), ideas: [.reach]))
        cases.append((level: try Self.ideaLevel(sentinels: [[4, 0, 2, 0, 1]]), ideas: []))
        cases.append((level: try Self.ideaLevel(patterns: [[0, 0, 0, 0, 0]], loop: 5), ideas: [.cycle]))
        cases.append((level: try Self.ideaLevel(patterns: [[0, 0, 0, 0]], loop: 4), ideas: []))
        for (number, item) in cases.enumerated() {
            #expect(Self.levelIdeas(item.level) == item.ideas, "constructed case \(number)")
            #expect(!Self.escapes(Run.physicalJudge(item.level, item.level.startPatterns)), "case \(number)")
        }
    }

    @Test func introductionAndTaughtFollowTheSharedGate() {
        let order: [LabyrinthIdea] = [.wait, .open, .lock, .vigil, .relay, .crossfire, .bend, .reach, .trio, .cycle]
        #expect(order.count == LabyrinthIdea.allCases.count)
        for index in 0..<order.count {
            #expect(Compiler.introduction(of: order[index]) == index / 2, "\(order[index])")
            for band in 0..<5 {
                let single: Set<LabyrinthIdea> = [order[index]]
                #expect(Compiler.isTaught(single, band: band) == (index / 2 <= band), "\(order[index]) band \(band)")
            }
        }
        for row in Self.authoredRows {
            for band in 0..<5 {
                let shared: Bool = CurriculumIdeas.isTaught(row.ideas, band: band,
                                                            introduction: Compiler.introduction(of:))
                #expect(Compiler.isTaught(row.ideas, band: band) == shared)
            }
        }
        #expect(Compiler.isTaught([], band: 0))
    }

    @Test func copiesOfAuthoredSevenAreUntaughtThenDuplicate() throws {
        // SC-R03G2003-003: the mirrored, transposed and relisted copies of authored 7 (bend, band index 3) share its
        // key with new fingerprints; compiled in band index 2 they are refused untaught (the idea gate first, even
        // when seen), in band index 3 duplicate. MODEL: out.txt "copies of authored 7".
        let seven: LabyrinthRecipe = Manifest.standardAuthored[6]
        var seen: Set<String> = []
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(seven, index: 6, band: 3, seen: &seen)
        #expect(accepted.witness.moveCount == 4 && accepted.repairs == 0)
        let sevenKey: String = Compiler.geometryKey(seven)
        let sevenPrint: String = try Self.keyLevel(seven).fingerprint
        #expect(seen.contains(sevenKey) && seen.contains(sevenPrint))
        let copies: [LabyrinthRecipe] = [Fixtures.mirrored(seven), Fixtures.transposed(seven),
                                         Fixtures.relisted(seven)]
        for (number, copy) in copies.enumerated() {
            let label: String = "copy \(number)"
            #expect(Compiler.geometryKey(copy) == sevenKey, "\(label) key")
            #expect(try Self.keyLevel(copy).fingerprint != sevenPrint, "\(label) fingerprint")
            #expect(try Compiler.probe(copy).get() == .settled, "\(label) probe")
            #expect(Self.authoredRefusal(copy, index: 4, band: 2, seen: []) == .recipe(index: 4, reason: "untaught"))
            #expect(Self.authoredRefusal(copy, index: 4, band: 2, seen: seen)
                        == .recipe(index: 4, reason: "untaught"), "\(label): the idea gate precedes the duplicate")
            #expect(Self.authoredRefusal(copy, index: 6, band: 3, seen: seen)
                        == .recipe(index: 6, reason: "duplicate"), "\(label)")
            #expect(Self.authoredRefusal(copy, index: 6, band: 3, seen: []) == nil, "\(label) passes alone")
        }
        // The original itself, compiled again into a band that has seen it.
        #expect(Self.authoredRefusal(seven, index: 7, band: 3, seen: seen) == .recipe(index: 7, reason: "duplicate"))
    }

    @Test func aKeyRepeatedAcrossBandsFailsTheJoin() throws {
        // The stored catalog's bands joined through the shared `joinBands` with the compiler's key (the geometry key
        // of each entry's recipe): no repeated key; with a copy of tl-001 opening band index 4 (level index 80) the
        // join fails exhausted(band: 4, level: 80, ["duplicate": 1]).
        let entries: [Entry] = try Self.storedCatalog().entries
        try #require(entries.count == 100)
        let source: Entry = entries[0]
        let copy: Entry = Entry(index: 80, band: 4, world: 9, tier: 9, slot: 0, attempt: source.attempt,
                                authored: true, level: source.level, target: source.target, moves: source.moves,
                                moveCount: source.moveCount, solutionCount: source.solutionCount, work: source.work,
                                repairs: source.repairs, contrast: source.contrast, idea: source.idea,
                                note: source.note, palette: source.palette, variety: source.variety)
        var changed: [Entry] = entries
        changed[80] = copy
        #expect(Self.joinRefusal(entries) == nil)
        #expect(Self.joinRefusal(changed) == .exhausted(band: 4, level: 80, rejections: ["duplicate": 1]))
    }

    /// The refusal of joining `entries` (20 per band, in band order) through `CurriculumBandAssembly.joinBands` with
    /// the geometry key of each entry's recipe and the position (band, index); nil when the join succeeds.
    static func joinRefusal(_ entries: [Entry]) -> LabyrinthCurriculumError? {
        do throws(LabyrinthCurriculumError) {
            _ = try CurriculumBandAssembly.joinBands(
                bandCount: Manifest.bandCount, as: LabyrinthCurriculumError.self,
                band: { (band: Int) throws(LabyrinthCurriculumError) -> (entries: [Entry], rejections: [String: Int])
                    in
                    let lower: Int = band * Manifest.perBand
                    return (entries: Array(entries[lower..<(lower + Manifest.perBand)]), rejections: [:])
                },
                key: { (entry: Entry) -> String in Compiler.geometryKey(Compiler.recipe(of: entry)) },
                position: { (entry: Entry) -> (band: Int, level: Int) in (band: entry.band, level: entry.index) })
            return nil
        } catch {
            return error
        }
    }

    // MARK: T-029 — every reason by stage

    @Test func rejectNamesEveryReason() {
        #expect(Set(Self.reasons).count == Self.reasons.count)
        for reason in Self.reasons {
            #expect(Compiler.reject(reason) == CurriculumRejection(reason: reason), "\(reason)")
        }
        // Reached by a named case in this file: blocked (blockedIsReachedBySeededDrafts), ambiguous
        // (counterexampleTwoIsAmbiguous), outOfBand and invalidLevel
        // (counterexampleThreeFoldsBackWalksHomeOrIsFlagged), unverified (cx-flag, same test), targetFails,
        // unsolvable, undecided, overBudget (acceptReachesItsReasons, precheckReachesItsReasons), untaught and
        // duplicate (copiesOfAuthoredSevenAreUntaughtThenDuplicate). The guards (clash, closed, walk, the probe's
        // invalidLevel, unsolvable and targetFails, trivial, uncertified, noContrast) are asserted absent below with
        // their arguments.
        for reason in Self.generatedReasons where reason != "accepted" {
            #expect(Self.reasons.contains(reason), "\(reason)")
        }
    }

    @Test(arguments: 0..<5) func guardedReasonsNeverOccurOverSampledDrafts(band: Int) throws {
        let shape: LabyrinthBandShape = Self.shape(band)
        var counts: [String: Int] = [:]
        for attempt in 0..<40 {
            var random: SeededRandom = Self.probeGenerator(band: band, attempt: attempt)
            let found: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: band, random: &random, seen: [])
            let reason: String = Self.outcome(found)
            counts[reason, default: 0] += 1
            #expect(Self.generatedReasons.contains(reason), "band \(band) k \(attempt): a guarded reason \(reason)")
            if case .success(let accepted) = found {
                // trivial: the start never escapes; noContrast and uncertified: a unique certified witness with the
                // target's first listed toggle as contrast; overBudget: moves + slack ≤ 40 (at most 9 + 2).
                let level: Level = try Compiler.build(accepted.value.recipe, start: accepted.value.recipe.start,
                                                      id: "tl-key", budget: 40)
                let target: LabyrinthPatterns = accepted.value.witness.target
                #expect(!Self.escapes(Run.physicalJudge(level, level.startPatterns)), "band \(band) k \(attempt)")
                #expect(accepted.value.witness.certificate != nil && accepted.value.witness.isUnique)
                #expect(accepted.value.witness.contrast?.move == Run.moves(level, target).first)
                #expect(accepted.value.witness.moveCount + shape.slack <= Level.maxBudget)
                #expect(shape.moves.contains(accepted.value.witness.moveCount))
            }
        }
        // The probe's guards on every sampled draft: the probe never fails (its invalidLevel other than an escaping
        // probe start: the draft keeps every rule of the level initializer; unsolvable and targetFails: the hidden
        // pattern set escapes by construction); the closed level is built (closed); the hidden patterns escape
        // (clash); a walk of the band's longest length always finds a toggle (walk: a free gate and a loop of at
        // least 2 list at least 2 toggles, one excluded).
        for (attempt, drafted) in Fixtures.seededDrafts(band: band, count: 40).enumerated() {
            guard case .success(let recipe) = drafted else { continue }
            let label: String = "band \(band) k \(attempt)"
            #expect(Self.outcome(Compiler.probeLevel(recipe)) == "accepted", "\(label) probe level")
            #expect(Self.outcome(Compiler.probe(recipe)) == "accepted", "\(label) probe")
            let closed: Level = try Self.closed(recipe)
            let hidden: LabyrinthPatterns = try Self.hidden(recipe)
            #expect(Self.escapes(Run.physicalJudge(closed, hidden)), "\(label) clash")
            #expect(Run.moves(closed, hidden).count >= 2, "\(label) walk")
            var random: SeededRandom = SeededRandom(seed: Fixtures.probeSeed(band: band, attempt: 1_000 + attempt))
            let walked: [LabyrinthToggle]? = PuzzleWalk.walk(TimeLockLabyrinthPuzzle(level: closed), from: hidden,
                                                             steps: shape.walk.upperBound, random: &random)
            #expect(walked?.count == shape.walk.upperBound, "\(label) walk")
        }
        var text: String = ""
        for reason in counts.keys.sorted() { text += " \(reason)=\(counts[reason] ?? 0)" }
        print("PROBE compiler-reasons band \(band) attempts=40" + text)
    }

    @Test func storedCatalogMeetsNoGuardedReason() throws {
        let catalog: TimeLockLabyrinthCurriculum = try Self.storedCatalog()
        for entry in catalog.entries {
            let label: String = "entry \(entry.index)"
            let level: Level = entry.level
            // trivial: the start never escapes; targetFails and unsolvable: the target escapes.
            #expect(!Self.escapes(Run.physicalJudge(level, level.startPatterns)), "\(label) trivial")
            #expect(Self.escapes(Run.physicalJudge(level, entry.target)), "\(label) target")
            // overBudget: budget = moves + slack ≤ 40; ambiguous and uncertified: one solution.
            #expect(level.budget <= Level.maxBudget && entry.moveCount <= level.budget, "\(label) budget")
            #expect(entry.solutionCount == 1, "\(label) unique")
            // The recipe of the entry rebuilds its level, its hidden patterns are the target, its closed level
            // never escapes (closed), and the counter finds one escaping pattern set, the target.
            let recipe: LabyrinthRecipe = Compiler.recipe(of: entry)
            let rebuilt: Level = try Compiler.level(from: recipe, id: level.id, budget: level.budget)
            #expect(rebuilt == level, "\(label) recipe(of:)")
            #expect(try Self.hidden(recipe) == entry.target, "\(label) hidden")
            try Self.checkClosedAndTravel(recipe, label: label)
            let goal: [Int] = try #require(Compiler.goal(recipe))
            let count: Compiler.TimelineCount = try #require(Compiler.timelines(level, goal: goal))
            #expect(count.count == 1 && count.competitor == nil, "\(label) counter")
            // Moves equal the Hamming distance; the seen keys are the geometry key and the "tl-key" fingerprint.
            #expect(entry.moveCount == Self.distance(TimeLockLabyrinthSolverTests.values(level, level.startPatterns),
                                                     goal), "\(label) moves")
            let keyed: Level = try Self.keyLevel(recipe)
            #expect(Set(Compiler.seenKeys(of: entry)) == [Compiler.geometryKey(recipe), keyed.fingerprint])
        }
        // Every rejection key is a named reason; the totals are printed beside the model's (never asserted).
        var text: String = ""
        for reason in catalog.rejections.keys.sorted() {
            #expect(Self.reasons.contains(reason), "\(reason) is a named reason")
            text += " \(reason)=\(catalog.rejections[reason] ?? 0)"
        }
        print("PROBE curriculum-rejections" + text
              + " model ambiguous=1869 blocked=476 outOfBand=139 invalidLevel=6 duplicate=1")
    }
}
