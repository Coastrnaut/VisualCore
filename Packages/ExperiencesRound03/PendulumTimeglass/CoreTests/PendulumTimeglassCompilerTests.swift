// PendulumTimeglassCompilerTests — feature R03-G19-03 T-R03G1903-004, 011, 016 and 020 (agent A) (spec clarifications
// Q2, Q4, Q5, the clarify session of 2026-12-25 ("Draws of one attempt" 1 … 11), §Ideas, §Counterexamples, §Model
// predictions; research D2 … D11, D14, D15; contracts/curriculum.md §Tests). The compiler's exact level of a recipe;
// the five first drafts of spec "Model predictions" with their draw counts and verdicts (hard model values); the draft
// run helper, the level-free judgement, the domain vectors and the first listed toggle against the run, the solver and
// the plain positions on 20 seeded drafts per standard shape; every shape rule of the draft restated; `blocked` and its
// offset guard; the walked start and the acceptance checks; the three spec counterexamples and `cx-still` as a recipe
// with the spec's numbers; the three repair kinds on their fixed seeds and the repair's nil paths; both key images of
// authored 7 against the solver and the geometry key under the mirror and the relisting and under single changes; the
// bounds of the standard shapes; the ideas of every authored level and the idea gate before the duplicate check; the
// compilation of a small five-band manifest (the catalog equals its bands, ids, budgets, worlds, slots, plain
// uniqueness, `compileSlot` per generated slot of its first band) with its rejection report, an exhausted band and the
// cross-band duplicate; every rejection reason of spec clarify Q2 reached by a named case or guarded by an asserting
// test of its argument (T-R03G1903-020).
//
// `enum TimeglassCompilerFixtures` (owned here, referenced by the curriculum and probe tests; tasks.md Ownership, the
// frozen name list): `smallManifest(shapes:authored:)` and `smallShapes` (research D11: id "pendulum-timeglass-small",
// seed `derive(0x5EED_1903, index: 0)`, the 10 standard authored recipes, which the authored check never compares with
// the shape; five shapes "small-1" … "small-5", each with before and after 0 … 0, walk 1 … 3, moves 1 … 3, slack 4,
// attempts 300 and the cumulative ideas, and one (pendulum count, loop) class per band that no other band and no
// authored recipe has: band index 0 "f" on loop 3, 1 "fl", "lf" on loop 2, 2 "ff" on loop 2, 3 "fff" on loop 3, 4 "f"
// on loop 4), `exhaustedShape` (pattern "ff", loop 2, A 4 … 4, overlap 0 … 0, margin 4 … 4, ticks 2 … 4, attempts 5:
// pivots 8 and 17, width 26 > 24, every draft `blocked` after its right-margin draw), `crossBandManifest` (the small
// manifest with authored index 8 replaced by the line mirror of authored index 2, tagged `lock` with its own note),
// `cxSlotRecipe` (spec counterexample 1 with start "0|0|-", slack 4, idea `hold`, its own note), `cxStillRecipe`
// (`TimeglassSolverFixtures.cxStill()`'s data with hidden "-|0"), `firstDrafts` (the five rows of spec "Model
// predictions"), `seededDrafts(band:)` (draft i 0 … 19 of standard shape b from `SeededRandom(seed:
// derive(derive(0x5EED_1903, index: 1 + b), index: i))`), `repairSeeds` (the accepted window-first, window-last and
// lock probe seeds of research D5), `mirrored(_:)` and `relisted(_:)` (the line mirror and the reversed pendulum order
// of a recipe, as the lead's `g1903/dup.py`) and `advanced(seed:draws:)` (a fresh generator after n `next()` calls).
//
// The expectations are restated from the rules, not from the compiler: positions by `TimeglassFixtures.plainPositions`,
// judgements by `PendulumTimeglassRun.physicalJudge` of a built level, uniqueness by
// `TimeglassSolverFixtures.plainCount`, domain vectors by `TimeglassSolverFixtures.values`. The numbers are the spec's
// (§Counterexamples, the authored table, §Model predictions, §Ideas) or the lead's exact model
// (`.autonomy/private/lead-scripts/g1903`, rerun read-only by agent A on 2026-12-25 for the stage seeds of research
// D14, the repair seeds of D5 and the `c = h` competitor of probe band index 2, attempt 0); each model-only number is
// marked `// MODEL:` with its source. Draw counts are compared by generator equality with `advanced(seed:draws:)`
// (research D15). Seeds derive from the fixed constant 0x5EED_1903, the standard manifest seed or the probe's grounding
// seeds `derive(0x1903 ^ b, index: k)` through `SeedDerivation`; no clock, no system random source. Loops, not nested
// closure literals, build the expectations.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

/// One first draft of spec "Model predictions" (attempt 0 of position 2 of a band of the standard manifest).
struct TimeglassFirstDraft: Sendable {
    /// The band index 0 … 4.
    let band: Int
    /// The level seed `derive(S, index: 20 · band + 2)`.
    let levelSeed: UInt64
    /// The `int` draws (`next()` calls) of the draft (steps 1 … 8).
    let draftDraws: Int
    /// The `next()` calls of the whole attempt through `candidate` (draft, walk length and walk steps).
    let attemptDraws: Int
    /// The drafted width and loop (0 for a clash, which drafts no recipe).
    let width: Int
    let loop: Int
    /// The drafted pendulums as rows (pivot, A, offset, direction, mark), the locked ones, the window and the hidden
    /// schedule's line (empty for a clash).
    let pendulums: [[Int]]
    let locked: [Int]
    let window: [Int]
    let hidden: String
    /// The candidate's verdict: "accepted" or the rejection key.
    let verdict: String
    /// For an accepted draft: the move count and the repair rounds.
    let moves: Int?
    let repairs: Int?

    /// The attempt seed `derive(levelSeed, index: 0)`.
    var attemptSeed: UInt64 { SeedDerivation.derive(levelSeed, index: 0) }
}

/// One fixed repair seed of research D5: a probe-test attempt (`derive(0x1903 ^ band, index: attempt)`) whose draft is
/// repaired in one round of `kind` and then accepted.
struct TimeglassRepairSeed: Sendable {
    /// The band index of the standard shape.
    let band: Int
    /// The probe attempt k.
    let attempt: Int
    /// The repair kind: "first", "last" or "lock".
    let kind: String
    /// The window and the locked pendulums after the repair.
    let window: [Int]
    let locked: [Int]
}

/// The roles of the text `letters` ("f" free, "l" locked, per pendulum).
private func timeglassRoles(_ letters: String) -> [TimeglassRole] {
    var roles: [TimeglassRole] = []
    for letter in letters {
        guard let role = TimeglassRole(rawValue: String(letter)) else { preconditionFailure("role \(letter)") }
        roles.append(role)
    }
    return roles
}

/// The role patterns of `list`.
private func timeglassPatterns(_ list: [String]) -> [[TimeglassRole]] {
    var result: [[TimeglassRole]] = []
    for letters in list { result.append(timeglassRoles(letters)) }
    return result
}

/// Every idea introduced at band index `band` or earlier (spec §Ideas, through the compiler's introduction table).
private func timeglassIdeas(through band: Int) -> Set<TimeglassIdea> {
    var result: Set<TimeglassIdea> = []
    for idea in TimeglassIdea.allCases where PendulumTimeglassCompiler.introduction(of: idea) <= band {
        result.insert(idea)
    }
    return result
}

/// The schedule of `holds`, one list per slot.
private func timeglassSchedule(_ holds: [[Int]]) -> TimeglassSchedule {
    TimeglassSchedule(holds: holds)
}

/// One small shape of research D11.
private func smallShape(_ band: Int, patterns: [String], loop: Int, overlap: ClosedRange<Int>, margin: ClosedRange<Int>,
                        ticks: ClosedRange<Int>, mostLocked: Int) -> TimeglassBandShape {
    TimeglassBandShape(name: "small-" + String(band + 1), patterns: timeglassPatterns(patterns), loops: [loop],
                       amplitudes: 1...2, overlap: overlap, margin: margin, ticks: ticks, before: 0...0, after: 0...0,
                       mostLocked: mostLocked, walk: 1...3, moves: 1...3, slack: 4,
                       ideas: timeglassIdeas(through: band), attempts: 300)
}

/// The compiler-test fixtures shared with the curriculum and probe tests (see the file header).
enum TimeglassCompilerFixtures {
    /// The small test manifest (research D11): id "pendulum-timeglass-small", seed `derive(0x5EED_1903, index: 0)`,
    /// `shapes` (default ``smallShapes``) and `authored` (default the 10 standard authored recipes). The fixed inputs
    /// pass the manifest checks; a refusal is a programming error of the fixture.
    static func smallManifest(shapes: [TimeglassBandShape] = smallShapes,
                              authored: [TimeglassRecipe] = TimeglassCurriculumManifest.standardAuthored)
        -> TimeglassCurriculumManifest {
        do {
            return try TimeglassCurriculumManifest(id: "pendulum-timeglass-small",
                                                   seed: SeedDerivation.derive(0x5EED_1903, index: 0),
                                                   shapes: shapes, authored: authored)
        } catch {
            preconditionFailure("the small manifest is valid: \(error)")
        }
    }

    /// The five key-disjoint small shapes "small-1" … "small-5" (see the file header).
    static let smallShapes: [TimeglassBandShape] = [
        smallShape(0, patterns: ["f"], loop: 3, overlap: 0...0, margin: 0...2, ticks: 3...8, mostLocked: 0),
        smallShape(1, patterns: ["fl", "lf"], loop: 2, overlap: 1...2, margin: 0...1, ticks: 2...8, mostLocked: 1),
        smallShape(2, patterns: ["ff"], loop: 2, overlap: 1...2, margin: 0...1, ticks: 2...8, mostLocked: 0),
        smallShape(3, patterns: ["fff"], loop: 3, overlap: 1...2, margin: 0...1, ticks: 3...8, mostLocked: 1),
        smallShape(4, patterns: ["f"], loop: 4, overlap: 0...0, margin: 0...2, ticks: 4...10, mostLocked: 0),
    ]

    /// The exhausted shape (research D11): every draft is `blocked` after its right-margin draw (width 26).
    static let exhaustedShape: TimeglassBandShape = TimeglassBandShape(
        name: "exhausted", patterns: timeglassPatterns(["ff"]), loops: [2], amplitudes: 4...4, overlap: 0...0,
        margin: 4...4, ticks: 2...4, before: 0...0, after: 0...0, mostLocked: 0, walk: 1...3, moves: 1...3, slack: 4,
        ideas: timeglassIdeas(through: 0), attempts: 5)

    /// The small manifest with authored index 8 replaced by the line mirror of authored index 2 ((7, 2, +2, −1, 9);
    /// (3, 2, −1, +1, 4) L, holds and start unchanged), tagged `lock` with its own note (research D11).
    static let crossBandManifest: TimeglassCurriculumManifest = {
        var authored: [TimeglassRecipe] = TimeglassCurriculumManifest.standardAuthored
        let image: TimeglassRecipe = mirrored(authored[2])
        authored[8] = TimeglassRecipe(width: image.width, pivots: image.pivots, amplitudes: image.amplitudes,
                                      offsets: image.offsets, directions: image.directions, marks: image.marks,
                                      loop: image.loop, window: image.window, locked: image.locked,
                                      hidden: image.hidden, start: image.start, slack: image.slack, idea: .lock,
                                      note: "The locked pendulum seen from the other end of the line.")
        return smallManifest(authored: authored)
    }()

    /// Spec counterexample 1 as a recipe: width 7, loop 3, one free pendulum (3, 3, 0, +1) with mark 6, window 4 … 4,
    /// hidden "-|0|-", start "0|0|-", slack 4, idea `hold`.
    static let cxSlotRecipe: TimeglassRecipe = TimeglassRecipe(
        width: 7, pivots: [3], amplitudes: [3], offsets: [0], directions: [1], marks: [6], loop: 3, window: [4, 4],
        locked: [], hidden: timeglassSchedule([[], [0], []]), start: timeglassSchedule([[0], [0], []]), slack: 4,
        idea: .hold, note: "One hold in slot 1 or in slot 2 lands on the same tick.")

    /// `TimeglassSolverFixtures.cxStill()`'s data as a recipe: width 9, loop 2, one free pendulum (4, 3, −2, −1, 2),
    /// window 3 … 7, hidden "-|0", start "-|-", slack 4, idea `hold`.
    static let cxStillRecipe: TimeglassRecipe = TimeglassRecipe(
        width: 9, pivots: [4], amplitudes: [3], offsets: [-2], directions: [-1], marks: [2], loop: 2, window: [3, 7],
        locked: [], hidden: timeglassSchedule([[], [0]]), start: timeglassSchedule([[], []]), slack: 4, idea: .hold,
        note: "Three hold schedules bring this bob home inside the window.")

    /// The five first drafts of spec "Model predictions" (attempt 0 of position 2 per band; hard model values).
    static let firstDrafts: [TimeglassFirstDraft] = [
        TimeglassFirstDraft(band: 0, levelSeed: 0xcfb4_7b34_f494_ec1b, draftDraws: 11, attemptDraws: 13, width: 6,
                            loop: 2, pendulums: [[2, 2, -2, 1, 0]], locked: [], window: [10, 10], hidden: "0|0",
                            verdict: "accepted", moves: 1, repairs: 0),
        TimeglassFirstDraft(band: 1, levelSeed: 0x4781_a47f_d42d_45a1, draftDraws: 16, attemptDraws: 16, width: 0,
                            loop: 0, pendulums: [], locked: [], window: [], hidden: "", verdict: "clash", moves: nil,
                            repairs: nil),
        TimeglassFirstDraft(band: 2, levelSeed: 0x534c_05b6_3edc_8d03, draftDraws: 16, attemptDraws: 16, width: 7,
                            loop: 4, pendulums: [[1, 1, 0, -1, 1], [3, 2, 1, 1, 3]], locked: [], window: [4, 5],
                            hidden: "0,1|0|0|0", verdict: "ambiguous", moves: nil, repairs: nil),
        TimeglassFirstDraft(band: 3, levelSeed: 0x2a7c_8338_b6c0_5200, draftDraws: 21, attemptDraws: 21, width: 0,
                            loop: 0, pendulums: [], locked: [], window: [], hidden: "", verdict: "clash", moves: nil,
                            repairs: nil),
        TimeglassFirstDraft(band: 4, levelSeed: 0x97ef_41fb_a18f_5934, draftDraws: 30, attemptDraws: 40, width: 21,
                            loop: 5, pendulums: [[3, 2, -2, 1, 4], [7, 3, 3, -1, 10], [12, 2, -1, -1, 11],
                                                 [16, 3, -1, -1, 16]],
                            locked: [0], window: [5, 5], hidden: "1,2|0,1,2|1,2|0,1,2|1,2", verdict: "accepted",
                            moves: 9, repairs: 0),
    ]

    /// The 20 seeded drafts of standard shape `band` (0 … 4): draft i from `SeededRandom(seed:
    /// derive(derive(0x5EED_1903, index: 1 + band), index: i))`, each the recipe or its rejection.
    static func seededDrafts(band: Int) -> [Result<TimeglassRecipe, CurriculumRejection>] {
        let shapes: [TimeglassBandShape] = TimeglassCurriculumManifest.standardShapes
        guard band >= 0, band < shapes.count else { return [] }
        let shapeSeed: UInt64 = SeedDerivation.derive(0x5EED_1903, index: UInt64(1 + band))
        var result: [Result<TimeglassRecipe, CurriculumRejection>] = []
        for index in 0..<20 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(shapeSeed, index: UInt64(index)))
            result.append(PendulumTimeglassCompiler.draft(shapes[band], random: &random))
        }
        return result
    }

    /// The accepted repair seeds of research D5, one per kind (probe seeds `derive(0x1903 ^ band, index: attempt)`).
    static let repairSeeds: [TimeglassRepairSeed] = [
        // MODEL: g1903 plan_stages (research D5): b 2, k 347, window 8 … 9 → 9 … 9.
        TimeglassRepairSeed(band: 2, attempt: 347, kind: "first", window: [9, 9], locked: []),
        // MODEL: b 2, k 69, window 3 … 5 → 3 … 3.
        TimeglassRepairSeed(band: 2, attempt: 69, kind: "last", window: [3, 3], locked: []),
        // MODEL: b 3, k 144, locked [2] → [1, 2].
        TimeglassRepairSeed(band: 3, attempt: 144, kind: "lock", window: [4, 6], locked: [1, 2]),
    ]

    /// The line mirror of `recipe` (as `g1903/dup.py`): pivot p → w − 1 − p, mark m → w − 1 − m, offset o → −o,
    /// direction d → −d; everything else (locked, hidden, start, slack, idea, note) unchanged.
    static func mirrored(_ recipe: TimeglassRecipe) -> TimeglassRecipe {
        let width: Int = recipe.width
        var pivots: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        var marks: [Int] = []
        for pendulum in 0..<recipe.pivots.count {
            pivots.append(width - 1 - recipe.pivots[pendulum])
            offsets.append(-recipe.offsets[pendulum])
            directions.append(-recipe.directions[pendulum])
            marks.append(width - 1 - recipe.marks[pendulum])
        }
        return TimeglassRecipe(width: width, pivots: pivots, amplitudes: recipe.amplitudes, offsets: offsets,
                               directions: directions, marks: marks, loop: recipe.loop, window: recipe.window,
                               locked: recipe.locked, hidden: recipe.hidden, start: recipe.start, slack: recipe.slack,
                               idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with its pendulums listed in reverse order (as `g1903/dup.py`): new index i holds old pendulum
    /// n − 1 − i; the locked list and every slot of the hidden and start schedules renamed and sorted.
    static func relisted(_ recipe: TimeglassRecipe) -> TimeglassRecipe {
        let count: Int = recipe.pivots.count
        var pivots: [Int] = []
        var amplitudes: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        var marks: [Int] = []
        for index in 0..<count {
            let old: Int = count - 1 - index
            pivots.append(recipe.pivots[old])
            amplitudes.append(recipe.amplitudes[old])
            offsets.append(recipe.offsets[old])
            directions.append(recipe.directions[old])
            marks.append(recipe.marks[old])
        }
        var locked: [Int] = []
        for pendulum in recipe.locked { locked.append(count - 1 - pendulum) }
        var hidden: [[Int]] = []
        for slot in recipe.hidden.holds {
            var renamed: [Int] = []
            for pendulum in slot { renamed.append(count - 1 - pendulum) }
            hidden.append(renamed.sorted())
        }
        var start: [[Int]] = []
        for slot in recipe.start.holds {
            var renamed: [Int] = []
            for pendulum in slot { renamed.append(count - 1 - pendulum) }
            start.append(renamed.sorted())
        }
        return TimeglassRecipe(width: recipe.width, pivots: pivots, amplitudes: amplitudes, offsets: offsets,
                               directions: directions, marks: marks, loop: recipe.loop, window: recipe.window,
                               locked: locked.sorted(), hidden: TimeglassSchedule(holds: hidden),
                               start: TimeglassSchedule(holds: start), slack: recipe.slack, idea: recipe.idea,
                               note: recipe.note)
    }

    /// A fresh generator of `seed` after `draws` calls of `next()` (research D15).
    static func advanced(seed: UInt64, draws: Int) -> SeededRandom {
        var random: SeededRandom = SeededRandom(seed: seed)
        for _ in 0..<max(0, draws) { _ = random.next() }
        return random
    }
}

@Suite struct PendulumTimeglassCompilerTests {
    typealias Compiler = PendulumTimeglassCompiler
    typealias Fixtures = TimeglassCompilerFixtures
    typealias Manifest = TimeglassCurriculumManifest
    typealias Level = PendulumTimeglassLevel
    typealias Run = PendulumTimeglassRun

    /// Every rejection key of spec clarify Q2 ("Reasons").
    static let reasons: Set<String> = ["blocked", "clash", "invalidLevel", "uncertified", "targetFails", "unsolvable",
                                       "undecided", "ambiguous", "walk", "trivial", "outOfBand", "overBudget",
                                       "noContrast", "unverified", "untaught", "duplicate"]

    /// The ideas of authored 1 … 10 (spec §Ideas; MODEL: g1903 authored.json, tasks T-R03G1903-016).
    static let authoredIdeas: [Set<TimeglassIdea>] = [
        [.hold], [.release], [.hold, .lock], [.dodge, .hold, .lock], [.duet, .release],
        [.duet, .hold, .release, .window], [.lock, .release, .trio, .window],
        [.duet, .hold, .lock, .reach, .trio, .window], [.duet, .hold, .lock, .quartet, .reach, .release, .trio],
        [.cycle, .dodge, .duet, .hold, .lock, .reach, .trio],
    ]

    // MARK: Helpers

    /// "accepted" or the rejection key.
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The standard shape of band index `band`.
    static func standardShape(_ band: Int) -> TimeglassBandShape {
        Manifest.standardShapes[band]
    }

    /// The probe's grounding generator of attempt `attempt` of band `band` (research D16).
    static func probeGenerator(band: Int, attempt: Int) -> SeededRandom {
        SeededRandom(seed: SeedDerivation.derive(0x1903 ^ UInt64(band), index: UInt64(attempt)))
    }

    /// The catalog's generator of attempt `attempt` of level index `index` (the shared filler's seeds over the
    /// standard seed).
    static func catalogSeed(index: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(SeedDerivation.derive(Manifest.standardSeed, index: UInt64(index)),
                              index: UInt64(attempt))
    }

    /// The draft of `random` with standard shape `band`, required.
    static func requiredDraft(band: Int, random: inout SeededRandom) throws -> TimeglassRecipe {
        try Compiler.draft(standardShape(band), random: &random).get()
    }

    /// The "pt-key" level of `recipe` at budget 40.
    static func keyLevel(_ recipe: TimeglassRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
    }

    /// The built probe level of `recipe`, or nil when its probe start synchronizes or it is refused.
    static func builtProbeLevel(_ recipe: TimeglassRecipe) -> Level? {
        if case .success(.built(let level)) = Compiler.probeLevel(recipe) { return level }
        return nil
    }

    /// The refusal of building `recipe` at `start` ("pt-key", budget 40), or nil.
    static func buildRefusal(_ recipe: TimeglassRecipe, start: TimeglassSchedule) -> PendulumTimeglassError? {
        do throws(PendulumTimeglassError) {
            _ = try Compiler.build(recipe, start: start, id: Manifest.keyID, budget: Manifest.keyBudget)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `checkAuthored` for `recipe` at authored index `index` in band `band` with `seen`, or nil.
    static func authoredRefusal(_ recipe: TimeglassRecipe, index: Int, band: Int,
                                seen: Set<String>) -> TimeglassCurriculumError? {
        var known: Set<String> = seen
        do throws(TimeglassCurriculumError) {
            try Compiler.checkAuthored(recipe, index: index, band: band, seen: &known)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compileBand(manifest, band:)`, or nil.
    static func bandRefusal(_ manifest: Manifest, band: Int) -> TimeglassCurriculumError? {
        do throws(TimeglassCurriculumError) {
            _ = try Compiler.compileBand(manifest, band: band)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile(manifest)`, or nil.
    static func compileRefusal(_ manifest: Manifest) -> TimeglassCurriculumError? {
        do throws(TimeglassCurriculumError) {
            _ = try Compiler.compile(manifest)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compileSlot(manifest, band:, slot:, seen: [])`, or nil.
    static func slotRefusal(_ manifest: Manifest, band: Int, slot: Int) -> TimeglassCurriculumError? {
        do throws(TimeglassCurriculumError) {
            _ = try Compiler.compileSlot(manifest, band: band, slot: slot, seen: [])
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `PendulumTimeglassSolver.solve(level, budget:)`, or nil.
    static func solveRefusal(_ level: Level, budget: Int) -> TimeglassSolverError? {
        do throws(TimeglassSolverError) {
            _ = try PendulumTimeglassSolver.solve(level, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The small manifest compiled once per process.
    static let smallCompiled: Result<PendulumTimeglassCurriculum, TimeglassCurriculumError> = {
        do throws(TimeglassCurriculumError) {
            return .success(try Compiler.compile(Fixtures.smallManifest()))
        } catch {
            return .failure(error)
        }
    }()

    /// The compiled small catalog, required.
    static func smallCatalog() throws -> PendulumTimeglassCurriculum {
        try smallCompiled.get()
    }

    /// `recipe` with other fields (each given one replaces the recipe's).
    static func changed(_ recipe: TimeglassRecipe, width: Int? = nil, marks: [Int]? = nil, loop: Int? = nil,
                        window: [Int]? = nil, locked: [Int]? = nil, hidden: TimeglassSchedule? = nil,
                        start: TimeglassSchedule? = nil, pivots: [Int]? = nil) -> TimeglassRecipe {
        TimeglassRecipe(width: width ?? recipe.width, pivots: pivots ?? recipe.pivots, amplitudes: recipe.amplitudes,
                        offsets: recipe.offsets, directions: recipe.directions, marks: marks ?? recipe.marks,
                        loop: loop ?? recipe.loop, window: window ?? recipe.window, locked: locked ?? recipe.locked,
                        hidden: hidden ?? recipe.hidden, start: start ?? recipe.start, slack: recipe.slack,
                        idea: recipe.idea, note: recipe.note)
    }

    /// The competitor schedule of `recipe`'s probe (the shared `CurriculumDraw.competitor` read back with the
    /// level-free `schedule(_:values:)`); nil when the probe does not find one.
    static func competitor(_ recipe: TimeglassRecipe) -> TimeglassSchedule? {
        guard case .success(.ambiguous(let goal, let solutions)) = Compiler.probe(recipe),
              let rival = CurriculumDraw.competitor(goal: goal, solutions: solutions) else { return nil }
        return Compiler.schedule(recipe, values: rival)
    }

    /// The walk moves `started` takes for `recipe` from a generator equal to `random` (a copy is advanced).
    static func walkMoves(_ recipe: TimeglassRecipe, walk: ClosedRange<Int>,
                          random: SeededRandom) -> [TimeglassToggle]? {
        var copy: SeededRandom = random
        let steps: Int = copy.int(walk)
        guard let level = builtProbeLevel(recipe) else { return nil }
        return PuzzleWalk.walk(PendulumTimeglassPuzzle(level: level), from: recipe.hidden, steps: steps,
                               random: &copy)
    }

    /// The toggle "p<k> s<slot>" texts of `toggles`.
    static func texts(_ toggles: [TimeglassToggle]) -> [String] {
        var result: [String] = []
        for toggle in toggles { result.append("p\(toggle.pendulum) s\(toggle.slot)") }
        return result
    }

    // MARK: T-004 — the level of a recipe

    @Test func theLevelOfARecipeIsExact() throws {
        for recipe in Manifest.standardAuthored {
            let level: Level = try Compiler.level(from: recipe, id: "pt-key", budget: 40)
            #expect(level.width == recipe.width)
            #expect(level.pivots == recipe.pivots)
            #expect(level.amplitudes == recipe.amplitudes)
            #expect(level.offsets == recipe.offsets)
            #expect(level.directions == recipe.directions)
            #expect(level.marks == recipe.marks)
            #expect(level.loop == recipe.loop)
            #expect(level.startHolds == recipe.start.holds)
            #expect(level.locked == recipe.locked)
            #expect(level.horizon == recipe.window[1])
            #expect(level.window == recipe.window)
            #expect(level.budget == 40)
            #expect(level.id == "pt-key")
            #expect(!level.certifiedImpossible)
            // The hidden schedule is never read.
            let other: TimeglassRecipe = Self.changed(recipe, hidden: recipe.start)
            #expect(try Compiler.level(from: other, id: "pt-key", budget: 40) == level)
        }
        // A start that synchronizes is refused startSolved (the tasks-time model pick: synced:4).
        let synchronizing: TimeglassRecipe = Self.changed(Fixtures.cxSlotRecipe,
                                                          start: timeglassSchedule([[], [], [0]]))
        #expect(Self.buildRefusal(synchronizing, start: synchronizing.start)?.code == .startSolved)
        #expect(Self.buildRefusal(synchronizing, start: synchronizing.start)?.reasonCode == "r3-g19.startSolved")
        // The internal build takes any non-synchronizing start.
        let built: Level = try Compiler.build(synchronizing, start: timeglassSchedule([[0], [0], []]), id: "pt-key",
                                              budget: 40)
        #expect(built.startHolds == [[0], [0], []])
        #expect(Self.buildRefusal(Fixtures.cxSlotRecipe, start: Fixtures.cxSlotRecipe.hidden)?.code == .startSolved)
    }

    // MARK: T-004 — the first drafts (hard model values)

    @Test(arguments: 0..<5) func theFirstDraftsEqualTheModel(band: Int) throws {
        let row: TimeglassFirstDraft = Fixtures.firstDrafts[band]
        #expect(row.band == band)
        #expect(SeedDerivation.derive(Manifest.standardSeed, index: UInt64(20 * band + 2)) == row.levelSeed)
        var random: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let drafted: Result<TimeglassRecipe, CurriculumRejection> = Compiler.draft(Self.standardShape(band),
                                                                                   random: &random)
        #expect(random == Fixtures.advanced(seed: row.attemptSeed, draws: row.draftDraws), "draft draws")
        if row.verdict == "clash" {
            #expect(Self.outcome(drafted) == "clash")
        } else {
            let recipe: TimeglassRecipe = try drafted.get()
            #expect(recipe.width == row.width)
            #expect(recipe.loop == row.loop)
            var rows: [[Int]] = []
            for pendulum in 0..<recipe.pivots.count {
                rows.append([recipe.pivots[pendulum], recipe.amplitudes[pendulum], recipe.offsets[pendulum],
                             recipe.directions[pendulum], recipe.marks[pendulum]])
            }
            #expect(rows == row.pendulums)
            #expect(recipe.locked == row.locked)
            #expect(recipe.window == row.window)
            #expect(recipe.hidden.line == row.hidden)
            #expect(recipe.start == recipe.hidden)
            #expect(recipe.slack == Self.standardShape(band).slack)
            #expect(recipe.idea == nil && recipe.note == nil)
        }
        // The verdict through the candidate step with an empty seen set, and the attempt's draws.
        var attempt: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let found: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
            Compiler.candidate(Self.standardShape(band), band: band, random: &attempt, seen: [])
        #expect(Self.outcome(found) == row.verdict)
        #expect(attempt == Fixtures.advanced(seed: row.attemptSeed, draws: row.attemptDraws), "attempt draws")
        if let moves = row.moves, let repairs = row.repairs {
            let accepted: CurriculumCandidate<Compiler.Accepted> = try found.get()
            #expect(accepted.value.witness.moveCount == moves)
            #expect(accepted.order == moves)
            #expect(accepted.value.repairs == repairs)
            #expect(accepted.value.recipe.hidden.line == row.hidden)
        }
    }

    // MARK: T-004 — the level-free helpers against the run

    @Test(arguments: 0..<5) func theLevelFreeHelpersAgreeWithTheRun(band: Int) throws {
        var built: Int = 0
        var synchronizing: Int = 0
        for drafted in Fixtures.seededDrafts(band: band) {
            guard case .success(let recipe) = drafted else { continue }
            let last: Int = recipe.window[1]
            let rows: [[Int]]? = Compiler.draftPositions(pivots: recipe.pivots, amplitudes: recipe.amplitudes,
                                                         offsets: recipe.offsets, directions: recipe.directions,
                                                         loop: recipe.loop, schedule: recipe.hidden, through: last)
            #expect(rows?.count == last + 1)
            #expect(Compiler.firstToggle(recipe)?.slot == 0)
            switch Compiler.probeLevel(recipe) {
            case .failure(let rejection):
                Issue.record("probe level refused: \(rejection.reason)")
            case .success(.synchronizing(let start)):
                synchronizing += 1
                #expect(start == Compiler.probeStart(recipe))
                guard case .synced = Compiler.draftJudge(recipe, start) else {
                    Issue.record("a synchronizing probe start that the draft judgement does not synchronize")
                    continue
                }
            case .success(.built(let level)):
                built += 1
                #expect(rows == Run.positions(level, recipe.hidden))
                #expect(rows == TimeglassFixtures.plainPositions(level, recipe.hidden))
                #expect(Compiler.draftJudge(recipe, recipe.hidden) == Run.physicalJudge(level, recipe.hidden))
                #expect(Compiler.firstToggle(recipe) == Run.moves(level, recipe.hidden).first)
                let goal: [Int]? = Compiler.goal(recipe)
                #expect(goal == TimeglassSolverFixtures.values(level, recipe.hidden))
                if let goal { #expect(Run.schedule(level, values: goal) == recipe.hidden) }
                let solved: TimeglassSolverResult = try PendulumTimeglassSolver.solve(level, start: recipe.hidden)
                guard case .trivial(let witness) = solved, let certificate = witness.certificate else {
                    Issue.record("the probe solve is not trivial with a certificate")
                    continue
                }
                for solution in certificate.solutions {
                    let mine: TimeglassSchedule? = Compiler.schedule(recipe, values: solution)
                    #expect(mine == Run.schedule(level, values: solution))
                    if let mine {
                        #expect(Compiler.draftJudge(recipe, mine) == Run.physicalJudge(level, mine))
                        #expect(Compiler.values(recipe, mine) == TimeglassSolverFixtures.values(level, mine))
                    }
                }
            }
            // Malformed inputs.
            var short: [[Int]] = recipe.hidden.holds
            short.removeLast()
            #expect(Compiler.values(recipe, TimeglassSchedule(holds: short)) == nil)
            if let goal = Compiler.goal(recipe) {
                #expect(Compiler.schedule(recipe, values: goal + [0]) == nil)
                var bad: [Int] = goal
                bad[0] = 2
                #expect(Compiler.schedule(recipe, values: bad) == nil)
            }
        }
        print("PROBE compiler-helpers band \(band) built=\(built) synchronizing=\(synchronizing)")
        #expect(built + synchronizing > 0)
    }

    // MARK: T-004 — generation inside the shape

    @Test(arguments: 0..<5) func draftsLieInsideTheirShape(band: Int) throws {
        let shape: TimeglassBandShape = Self.standardShape(band)
        let drafts: [Result<TimeglassRecipe, CurriculumRejection>] = Fixtures.seededDrafts(band: band)
        #expect(drafts.count == 20)
        var recipes: Int = 0
        for drafted in drafts {
            guard case .success(let recipe) = drafted else {
                #expect(["blocked", "clash"].contains(Self.outcome(drafted)))
                continue
            }
            recipes += 1
            let count: Int = recipe.pivots.count
            var pattern: [TimeglassRole] = []
            for pendulum in 0..<count { pattern.append(recipe.locked.contains(pendulum) ? .locked : .free) }
            #expect(shape.patterns.contains(pattern))
            #expect(shape.loops.contains(recipe.loop))
            #expect(recipe.width <= 24)
            #expect(shape.margin.contains(recipe.pivots[0] - recipe.amplitudes[0]))
            #expect(shape.margin.contains(recipe.width - 1 - recipe.pivots[count - 1] - recipe.amplitudes[count - 1]))
            var starts: [Int] = []
            for pendulum in 0..<count {
                let amplitude: Int = recipe.amplitudes[pendulum]
                #expect(shape.amplitudes.contains(amplitude))
                #expect(recipe.offsets[pendulum] >= -amplitude && recipe.offsets[pendulum] <= amplitude)
                if pendulum > 0 {
                    let overlap: Int = recipe.pivots[pendulum - 1] + recipe.amplitudes[pendulum - 1] + amplitude + 1
                        - recipe.pivots[pendulum]
                    #expect(shape.overlap.contains(overlap))
                    #expect(recipe.pivots[pendulum] > recipe.pivots[pendulum - 1])
                }
                // The offset guard (T-R03G1903-020): +A is never an earlier start position.
                #expect(!starts.contains(recipe.pivots[pendulum] + amplitude))
                let start: Int = recipe.pivots[pendulum] + recipe.offsets[pendulum]
                #expect(!starts.contains(start))
                starts.append(start)
                let outward: Bool = (recipe.offsets[pendulum] == amplitude && recipe.directions[pendulum] == 1)
                    || (recipe.offsets[pendulum] == -amplitude && recipe.directions[pendulum] == -1)
                #expect(!outward)
            }
            #expect(Set(recipe.marks).count == count)
            #expect(recipe.start == recipe.hidden)
            #expect(recipe.slack == shape.slack)
            #expect(recipe.idea == nil && recipe.note == nil)
            // Some T of the shape's ticks gives the window, the marks (no contact through T) and the hold classes.
            var fits: Bool = false
            for ticks in shape.ticks {
                guard shape.before.contains(ticks - recipe.window[0]), shape.after.contains(recipe.window[1] - ticks),
                      let rows = Compiler.draftPositions(pivots: recipe.pivots, amplitudes: recipe.amplitudes,
                                                         offsets: recipe.offsets, directions: recipe.directions,
                                                         loop: recipe.loop, schedule: recipe.hidden, through: ticks),
                      rows[ticks] == recipe.marks else { continue }
                var contact: Bool = false
                for tick in 0...ticks where BodyContact.first(previous: tick > 0 ? rows[tick - 1] : nil,
                                                              current: rows[tick]) != nil {
                    contact = true
                }
                let remainder: Int = ticks % recipe.loop
                var classes: Bool = true
                for pendulum in 0..<count where !recipe.locked.contains(pendulum) {
                    var slots: [Int] = []
                    for slot in 0..<recipe.loop where recipe.hidden.holds[slot].contains(pendulum) {
                        slots.append(slot)
                    }
                    let allowed: [[Int]] = [[], Array(0..<remainder), Array(remainder..<recipe.loop),
                                            Array(0..<recipe.loop)]
                    if !allowed.contains(slots) { classes = false }
                }
                if !contact && classes { fits = true }
            }
            #expect(fits, "no tick of the shape explains the draft")
        }
        // Same seed, same recipe and the same generator state.
        let shapeSeed: UInt64 = SeedDerivation.derive(0x5EED_1903, index: UInt64(1 + band))
        var first: SeededRandom = SeededRandom(seed: SeedDerivation.derive(shapeSeed, index: 0))
        var second: SeededRandom = SeededRandom(seed: SeedDerivation.derive(shapeSeed, index: 0))
        let one: Result<TimeglassRecipe, CurriculumRejection> = Compiler.generate(shape, random: &first)
        let two: Result<TimeglassRecipe, CurriculumRejection> = Compiler.draft(shape, random: &second)
        #expect(one == two)
        #expect(first == second)
        print("PROBE compiler-drafts band \(band) recipes=\(recipes) of 20")
    }

    @Test func blockedIsReached() throws {
        // The exhausted shape: pivots 8 and 17, width 26 > 24 after the right-margin draw (12 draws), 5 of 5.
        let levelSeed: UInt64 = SeedDerivation.derive(SeedDerivation.derive(0x5EED_1903, index: 0), index: 2)
        for attempt in 0..<5 {
            let seed: UInt64 = SeedDerivation.derive(levelSeed, index: UInt64(attempt))
            var random: SeededRandom = SeededRandom(seed: seed)
            #expect(Self.outcome(Compiler.draft(Fixtures.exhaustedShape, random: &random)) == "blocked")
            #expect(random == Fixtures.advanced(seed: seed, draws: 12))
        }
        // MODEL: g1903 plan_stages: probe band index 4, k 11 is blocked after 20 draws (3 + 4 · 4 + 1).
        var random: SeededRandom = Self.probeGenerator(band: 4, attempt: 11)
        #expect(Self.outcome(Compiler.candidate(Self.standardShape(4), band: 4, random: &random,
                                                seen: [])) == "blocked")
        let seed: UInt64 = SeedDerivation.derive(0x1903 ^ 4, index: 11)
        #expect(random == Fixtures.advanced(seed: seed, draws: 20))
    }

    @Test func theOffsetListAlwaysHoldsPlusA() {
        // Research D14 (analyze M1): the right end pivot + A rises by 2A(k) + 1 − overlap ≥ 1 from one pendulum to
        // the next, so every earlier start (≤ its pivot + A) lies left of pivot(k) + A(k). Every A 1 … 4, overlap
        // 0 … 2, margin 0 … 4 and 1 … 4 pendulums.
        var configurations: Int = 0
        var exceptions: Int = 0
        for count in 1...4 {
            let variables: Int = count + (count - 1)
            var digits: [Int] = Array(repeating: 0, count: variables)
            while true {
                for margin in 0...4 {
                    var pivot: Int = 0
                    var rightEnds: [Int] = []
                    for pendulum in 0..<count {
                        let amplitude: Int = digits[pendulum] + 1
                        if pendulum == 0 {
                            pivot = amplitude + margin
                        } else {
                            let overlap: Int = digits[count + pendulum - 1] % 3
                            pivot = pivot + digits[pendulum - 1] + 1 + amplitude + 1 - overlap
                        }
                        let end: Int = pivot + amplitude
                        if let previous = rightEnds.last, end <= previous { exceptions += 1 }
                        rightEnds.append(end)
                    }
                    configurations += 1
                }
                var position: Int = 0
                while position < variables {
                    let limit: Int = position < count ? 4 : 3
                    digits[position] += 1
                    if digits[position] < limit { break }
                    digits[position] = 0
                    position += 1
                }
                if position == variables { break }
            }
        }
        #expect(exceptions == 0)
        #expect(configurations > 0)
    }

    // MARK: T-004 — walk and acceptance

    @Test func theWalkedStartReplaysFromTheHiddenSchedule() throws {
        let row: TimeglassFirstDraft = Fixtures.firstDrafts[0]
        var random: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let draft: TimeglassRecipe = try Self.requiredDraft(band: 0, random: &random)
        let fixed: Compiler.Repaired = try Compiler.repaired(draft, mostLocked: 0).get()
        #expect(fixed.rounds == 0 && fixed.kinds.isEmpty)
        let before: SeededRandom = random
        let moves: [TimeglassToggle]? = Self.walkMoves(fixed.recipe, walk: Self.standardShape(0).walk, random: before)
        let walked: TimeglassRecipe = try Compiler.started(fixed.recipe, walk: Self.standardShape(0).walk,
                                                           random: &random).get()
        #expect(random == Fixtures.advanced(seed: row.attemptSeed, draws: row.attemptDraws))
        let level: Level = try #require(Self.builtProbeLevel(fixed.recipe))
        let replayed: TimeglassSchedule? = PuzzleReplay.replayed(PendulumTimeglassPuzzle(level: level),
                                                                 moves: moves ?? [], from: fixed.recipe.hidden)
        #expect(walked.start == replayed)
        #expect(walked.hidden == draft.hidden)
        // The accepted witness targets the hidden schedule and replays at budget moves + slack.
        let keyed: Level = try Self.keyLevel(walked)
        let witness: TimeglassWitness = try Compiler.accept(keyed, target: walked.hidden,
                                                            moves: Self.standardShape(0).moves,
                                                            slack: walked.slack).get()
        #expect(witness.target == walked.hidden)
        let final: Level = try #require(Compiler.rebudgeted(keyed, budget: witness.moveCount + walked.slack))
        #expect(PendulumTimeglassReplay.verify(final, witness: witness))
        #expect(final.budget == witness.moveCount + walked.slack)
    }

    @Test func theAcceptanceChecksAreReached() throws {
        let after: Level = try TimeglassFixtures.cxAfter()
        // The pre-check: a target that does not synchronize.
        #expect(Self.outcome(Compiler.accept(after, target: timeglassSchedule([[], []]), moves: 1...12,
                                             slack: 4)) == "targetFails")
        // Slack 39: 2 + 39 > 40.
        #expect(Self.outcome(Compiler.accept(after, target: timeglassSchedule([[1], [0]]), moves: 1...12,
                                             slack: 39)) == "overBudget")
        // Accepted with slack 4.
        let witness: TimeglassWitness = try Compiler.accept(after, target: timeglassSchedule([[1], [0]]),
                                                            moves: 1...12, slack: 4).get()
        #expect(witness.moveCount == 2 && witness.target.line == "1|0")
    }

    // MARK: T-004 — the small manifest

    @Test func theSmallCatalogEqualsItsBands() throws {
        let manifest: Manifest = Fixtures.smallManifest()
        let catalog: PendulumTimeglassCurriculum = try Self.smallCatalog()
        var entries: [TimeglassCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part: (entries: [TimeglassCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            #expect(try Compiler.compileBand(manifest, band: band) == part.entries)
            entries += part.entries
            for (reason, count) in part.rejections { rejections[reason, default: 0] += count }
            var attempts: Int = 0
            for entry in part.entries where !entry.authored { attempts += entry.attempt + 1 }
            let report: [String] = part.rejections.keys.sorted()
            print("PROBE compiler-small band \(band) attempts=\(attempts) reasons=\(report)")
        }
        #expect(catalog.entries == entries)
        #expect(catalog.rejections == rejections)
        #expect(catalog.id == manifest.id)
        #expect(catalog.seed == manifest.seed)
    }

    @Test func theSmallCatalogHasIDsBudgetsWorldsAndSlots() throws {
        let catalog: PendulumTimeglassCurriculum = try Self.smallCatalog()
        #expect(catalog.entries.count == 100)
        var keys: [Set<String>] = Array(repeating: [], count: 5)
        for (index, entry) in catalog.entries.enumerated() {
            #expect(entry.index == index)
            #expect(entry.band == index / 20)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "pt", index: index))
            #expect(entry.world == index / 10 + 1)
            #expect(entry.tier == entry.world)
            #expect(entry.authored == (index % 20 < 2))
            #expect(entry.moveCount == entry.moves.count)
            #expect(entry.solutionCount == 1)
            let recipe: TimeglassRecipe = Compiler.recipe(of: entry)
            if entry.authored {
                #expect(entry.slot == index % 20)
                #expect(entry.attempt == 0 && entry.repairs == 0)
                let source: TimeglassRecipe = Manifest.standardAuthored[2 * entry.band + index % 20]
                #expect(entry.level.budget == entry.moveCount + source.slack)
            } else {
                #expect(entry.slot >= 2 && entry.slot < 20)
                #expect(entry.level.budget == entry.moveCount + 4)
                #expect((1...3).contains(entry.moveCount))
                keys[entry.band].insert(Compiler.geometryKey(recipe))
            }
            #expect(TimeglassSolverFixtures.plainCount(entry.level) == 1)
            #expect(PendulumTimeglassReplay.verify(entry.level, witness: TimeglassWitness(
                target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
                solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
                contradictsFlag: false)))
        }
        for band in 0..<5 {
            var slots: [Int] = []
            for entry in catalog.entries[(20 * band + 2)..<(20 * band + 20)] { slots.append(entry.slot) }
            #expect(slots.sorted() == Array(2..<20))
            for other in 0..<band { #expect(keys[band].isDisjoint(with: keys[other])) }
        }
    }

    @Test func compileSlotEqualsEveryGeneratedSlotOfTheFirstSmallBand() throws {
        let manifest: Manifest = Fixtures.smallManifest()
        let catalog: PendulumTimeglassCurriculum = try Self.smallCatalog()
        let band: [TimeglassCurriculumEntry] = Array(catalog.entries[0..<20])
        for slot in 2..<20 {
            var seen: Set<String> = []
            for entry in band where entry.authored || entry.slot < slot {
                for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
            }
            let stored: TimeglassCurriculumEntry = try #require(band.first { $0.slot == slot && !$0.authored })
            let fresh: TimeglassCurriculumEntry = try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: seen)
            #expect(fresh.index == slot)
            #expect(try Compiler.placed(fresh, manifest: manifest, index: stored.index) == stored)
        }
        #expect(Self.slotRefusal(manifest, band: 0, slot: 1) == .shape(band: 0, reason: "position"))
        #expect(Self.slotRefusal(manifest, band: 0, slot: 20) == .shape(band: 0, reason: "position"))
    }

    // MARK: T-011 — counterexamples

    @Test func counterexampleOneHasACompetitorNoRepairSeparates() throws {
        let recipe: TimeglassRecipe = Fixtures.cxSlotRecipe
        let start: TimeglassSchedule = try #require(Compiler.probeStart(recipe))
        #expect(start.line == "0|0|-")
        #expect(Compiler.draftJudge(recipe, start) == .unsynced)
        let level: Level = try #require(Self.builtProbeLevel(recipe))
        let solved: TimeglassSolverResult = try PendulumTimeglassSolver.solve(level, start: recipe.hidden)
        guard case .trivial(let witness) = solved, let certificate = witness.certificate else {
            Issue.record("cx-slot's probe solve is not trivial with a certificate")
            return
        }
        #expect(witness.solutionCount == 2)
        #expect(witness.work == 15)
        #expect(certificate.entries.count == 8)
        var lines: [String] = []
        for solution in certificate.solutions {
            if let found = Compiler.schedule(recipe, values: solution) { lines.append(found.line) }
        }
        #expect(lines.sorted() == ["-|-|0", "-|0|-"])
        let rival: TimeglassSchedule = try #require(Self.competitor(recipe))
        #expect(rival.line == "-|-|0")
        #expect(Compiler.draftJudge(recipe, rival) == .synced(tick: 4))
        #expect(Compiler.draftJudge(recipe, recipe.hidden) == .synced(tick: 4))
        #expect(Compiler.repair(recipe, competitor: rival, mostLocked: 3) == nil)
        for band in 0..<5 {
            let result: Result<Compiler.Repaired, CurriculumRejection> =
                Compiler.repaired(recipe, mostLocked: Self.standardShape(band).mostLocked)
            #expect(Self.outcome(result) == "ambiguous")
        }
        // As authored index 0 of a manifest: refused before its start is used (US5 scenario 3).
        var authored: [TimeglassRecipe] = Manifest.standardAuthored
        authored[0] = recipe
        let manifest: Manifest = Fixtures.smallManifest(authored: authored)
        #expect(Self.bandRefusal(manifest, band: 0) == .recipe(index: 0, reason: "ambiguous"))
        #expect(Self.compileRefusal(manifest) == .recipe(index: 0, reason: "ambiguous"))
    }

    @Test func counterexampleTwoIsAClashBeforeAnyLevel() throws {
        // Catalog index 22 (band index 1, position 2), attempt 0: clash after 16 draws.
        let seed: UInt64 = Self.catalogSeed(index: 22, attempt: 0)
        var random: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.draft(Self.standardShape(1), random: &random)) == "clash")
        #expect(random == Fixtures.advanced(seed: seed, draws: 16))
        let rows: [[Int]] = try #require(Compiler.draftPositions(
            pivots: [3, 5], amplitudes: [2, 1], offsets: [0, 0], directions: [-1, -1], loop: 3,
            schedule: timeglassSchedule([[], [], [1]]), through: 9))
        let expected: [[Int]] = [[3, 5], [2, 4], [1, 5], [2, 5], [3, 6], [4, 5], [5, 5]]
        #expect(Array(rows[0...6]) == expected)
        for tick in 0..<6 {
            #expect(BodyContact.first(previous: tick > 0 ? rows[tick - 1] : nil, current: rows[tick]) == nil)
        }
        let touch: BodyContact = try #require(BodyContact.first(previous: rows[5], current: rows[6]))
        #expect(touch.first == 0 && touch.second == 1 && !touch.swapped)
        #expect(rows[6][0] == 5)
        // MODEL: g1903 plan_stages: probe band index 1, k 0 is a clash too.
        var probe: SeededRandom = Self.probeGenerator(band: 1, attempt: 0)
        #expect(Self.outcome(Compiler.candidate(Self.standardShape(1), band: 1, random: &probe, seen: [])) == "clash")
    }

    @Test func counterexampleThreeFoldsBackIsFlaggedOrTight() throws {
        // Catalog index 24 (band index 1, position 4), attempt 4, stage by stage.
        let seed: UInt64 = Self.catalogSeed(index: 24, attempt: 4)
        var random: SeededRandom = SeededRandom(seed: seed)
        let draft: TimeglassRecipe = try Self.requiredDraft(band: 1, random: &random)
        #expect(draft.width == 4 && draft.loop == 3 && draft.window == [7, 7])
        #expect(draft.pivots == [1, 2] && draft.amplitudes == [1, 1] && draft.offsets == [0, 0])
        #expect(draft.directions == [-1, -1] && draft.locked == [0])
        #expect(draft.hidden.line == "0,1|0,1|0,1")
        #expect(Self.outcome(Compiler.probe(draft)) == "accepted")
        if case .success(let answer) = Compiler.probe(draft) { #expect(answer == .settled) }
        let fixed: Compiler.Repaired = try Compiler.repaired(draft, mostLocked: 1).get()
        #expect(fixed.rounds == 0)
        let moves: [TimeglassToggle] = try #require(Self.walkMoves(fixed.recipe, walk: Self.standardShape(1).walk,
                                                                   random: random))
        #expect(Self.texts(moves) == ["p1 s2", "p1 s1", "p1 s2"])
        let walked: TimeglassRecipe = try Compiler.started(fixed.recipe, walk: Self.standardShape(1).walk,
                                                           random: &random).get()
        #expect(walked.start.line == "0,1|0|0,1")
        let level: Level = try Self.keyLevel(walked)
        let witness: TimeglassWitness = try Compiler.accept(level, target: walked.hidden, moves: 1...12,
                                                            slack: 4).get()
        #expect(Self.texts(witness.moves) == ["p1 s1"])
        #expect(Self.outcome(Compiler.accept(level, target: walked.hidden, moves: 2...4, slack: 4)) == "outOfBand")
        var attempt: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.candidate(Self.standardShape(1), band: 1, random: &attempt,
                                                seen: [])) == "outOfBand")
        // cx-flag: solved in 2 toggles with contradictsFlag, refused unverified; unflagged at 40 outOfBand on 3 … 5.
        let flag: Level = try TimeglassSolverFixtures.cxFlag()
        let flagSolved: TimeglassSolverResult = try PendulumTimeglassSolver.solve(flag)
        guard case .solved(let flagWitness) = flagSolved else {
            Issue.record("cx-flag is not solved")
            return
        }
        #expect(flagWitness.moveCount == 2 && flagWitness.target.line == "1|0")
        #expect(flagWitness.solutionCount == 1 && flagWitness.contradictsFlag)
        #expect(Self.outcome(Compiler.accept(flag, target: timeglassSchedule([[1], [0]]), moves: 1...12,
                                             slack: 4)) == "unverified")
        let unflagged: Level = try #require(Compiler.rebudgeted(try TimeglassFixtures.cxAfter(), budget: 40))
        #expect(Self.outcome(Compiler.accept(unflagged, target: timeglassSchedule([[1], [0]]), moves: 3...5,
                                             slack: 3)) == "outOfBand")
        // cx-tight: 2 toggles; replayed at its own budget 1 unverified; at budget 40 outOfBand on 3 … 5.
        let tight: Level = try TimeglassFixtures.tight()
        let tightTarget: TimeglassSchedule = timeglassSchedule([[0, 1], []])
        #expect(Self.outcome(Compiler.accept(tight, target: tightTarget, moves: 1...12, slack: -1)) == "unverified")
        let roomy: Level = try #require(Compiler.rebudgeted(tight, budget: 40))
        #expect(Self.outcome(Compiler.accept(roomy, target: tightTarget, moves: 3...5, slack: 3)) == "outOfBand")
        // MODEL: g1903 plan_stages: probe band index 1, k 76 is outOfBand.
        var probe: SeededRandom = Self.probeGenerator(band: 1, attempt: 76)
        #expect(Self.outcome(Compiler.candidate(Self.standardShape(1), band: 1, random: &probe,
                                                seen: [])) == "outOfBand")
    }

    @Test func cxStillAsARecipeHasASynchronizingProbeStart() throws {
        let recipe: TimeglassRecipe = Fixtures.cxStillRecipe
        let level: Level = try TimeglassSolverFixtures.cxStill()
        #expect(recipe.pivots == level.pivots && recipe.amplitudes == level.amplitudes)
        #expect(recipe.offsets == level.offsets && recipe.directions == level.directions)
        #expect(recipe.marks == level.marks && recipe.window == level.window && recipe.loop == level.loop)
        // The fixture's horizon is 9; the compiler's level of the recipe ends at the window's last tick 7.
        #expect(recipe.width == level.width && level.horizon == 9)
        #expect(try Compiler.level(from: recipe, id: "pt-key", budget: 40).horizon == 7)
        let start: TimeglassSchedule = try #require(Compiler.probeStart(recipe))
        #expect(start.line == "0|0")
        #expect(Compiler.draftJudge(recipe, start) == .synced(tick: 3))
        guard case .success(.synchronizing(let found)) = Compiler.probeLevel(recipe) else {
            Issue.record("cx-still's probe level is not synchronizing")
            return
        }
        #expect(found == start)
        let probe: Result<CurriculumProbe, CurriculumRejection> = Compiler.probe(recipe)
        #expect(Self.outcome(probe) == "accepted")
        if case .success(let answer) = probe { #expect(answer == .ambiguous(goal: [0, 1], solutions: [[1, 1]])) }
        #expect(Self.outcome(Compiler.repaired(recipe, mostLocked: 2)) == "ambiguous")
    }

    // MARK: T-011 — the repair

    @Test func theThreeRepairKindsOnTheirSeeds() throws {
        #expect(Fixtures.repairSeeds.count == 3)
        for seed in Fixtures.repairSeeds {
            let shape: TimeglassBandShape = Self.standardShape(seed.band)
            var random: SeededRandom = Self.probeGenerator(band: seed.band, attempt: seed.attempt)
            let draft: TimeglassRecipe = try Self.requiredDraft(band: seed.band, random: &random)
            let rival: TimeglassSchedule = try #require(Self.competitor(draft))
            let own: Int = try #require(Compiler.syncTick(draft, draft.hidden))
            let fixed: Compiler.Repaired = try Compiler.repaired(draft, mostLocked: shape.mostLocked).get()
            #expect(fixed.rounds == 1)
            #expect(fixed.kinds == [seed.kind])
            #expect(fixed.recipe.window == seed.window)
            #expect(fixed.recipe.locked == seed.locked)
            #expect(Compiler.repair(draft, competitor: rival, mostLocked: shape.mostLocked) == fixed.recipe)
            // The hidden schedule still synchronizes at h; the competitor no longer does (or is no board).
            #expect(Compiler.syncTick(fixed.recipe, fixed.recipe.hidden) == own)
            if seed.kind == "lock" {
                let level: Level = try #require(Self.builtProbeLevel(fixed.recipe))
                #expect(!PendulumTimeglassPuzzle(level: level).isBoard(rival))
            } else {
                #expect(Compiler.syncTick(fixed.recipe, rival) == nil)
            }
            var attempt: SeededRandom = Self.probeGenerator(band: seed.band, attempt: seed.attempt)
            let found: CurriculumCandidate<Compiler.Accepted> = try Compiler.candidate(
                shape, band: seed.band, random: &attempt, seen: []).get()
            #expect(found.value.repairs == 1)
            #expect(found.value.recipe.window == seed.window && found.value.recipe.locked == seed.locked)
        }
    }

    @Test func theRepairsNilPaths() throws {
        let slot: TimeglassRecipe = Fixtures.cxSlotRecipe
        // No full schedule of the recipe, and the hidden schedule itself.
        #expect(Compiler.repair(slot, competitor: timeglassSchedule([[], [0]]), mostLocked: 3) == nil)
        #expect(Compiler.repair(slot, competitor: slot.hidden, mostLocked: 3) == nil)
        // c = h with one free pendulum (cx-slot).
        #expect(Compiler.repair(slot, competitor: timeglassSchedule([[], [], [0]]), mostLocked: 3) == nil)
        // c = h with "most locked" reached: MODEL: g1903, probe band index 2, k 0: hidden "-|-|-|-" and the
        // competitor "-|-|1|1" both synchronize at tick 8; band index 2 locks none, one lock would take p1.
        var random: SeededRandom = Self.probeGenerator(band: 2, attempt: 0)
        let draft: TimeglassRecipe = try Self.requiredDraft(band: 2, random: &random)
        #expect(draft.hidden.line == "-|-|-|-" && draft.window == [7, 8])
        let rival: TimeglassSchedule = try #require(Self.competitor(draft))
        #expect(rival.line == "-|-|1|1")
        #expect(Compiler.syncTick(draft, rival) == 8 && Compiler.syncTick(draft, draft.hidden) == 8)
        #expect(Compiler.repair(draft, competitor: rival, mostLocked: 0) == nil)
        #expect(Compiler.repair(draft, competitor: rival, mostLocked: 1)?.locked == [1])
        // The loop's "ambiguous" at maxRounds: the window-last seed's draft with 0 rounds.
        var last: SeededRandom = Self.probeGenerator(band: 2, attempt: 69)
        let lastDraft: TimeglassRecipe = try Self.requiredDraft(band: 2, random: &last)
        #expect(Self.outcome(Compiler.repaired(lastDraft, mostLocked: 0, maxRounds: 0)) == "ambiguous")
        #expect(Self.outcome(Compiler.repaired(lastDraft, mostLocked: 0)) == "accepted")
    }

    // MARK: T-011 — the geometry key

    @Test func bothKeyImagesOfAuthoredSevenKeepTheirSolve() throws {
        let recipe: TimeglassRecipe = Manifest.standardAuthored[6]
        for image in [recipe, Fixtures.mirrored(recipe)] {
            let level: Level = try Self.keyLevel(image)
            let solved: TimeglassSolverResult = try PendulumTimeglassSolver.solve(level)
            guard case .solved(let witness) = solved else {
                Issue.record("a key image of authored 7 is not solved")
                continue
            }
            #expect(witness.solutionCount == 1)
            #expect(witness.moveCount == 4)
        }
        let identity: Compiler.KeyImage = Compiler.keyImage(recipe, mirrored: false)
        let mirror: Compiler.KeyImage = Compiler.keyImage(recipe, mirrored: true)
        #expect(identity != mirror)
        let fingerprints: [String] = [CanonicalJSON.fingerprint(identity), CanonicalJSON.fingerprint(mirror)]
        #expect(Compiler.geometryKey(recipe) == fingerprints.min())
        // The mirror image of the recipe is the identity image of its mirrored copy.
        #expect(Compiler.keyImage(Fixtures.mirrored(recipe), mirrored: false) == mirror)
        // Plain row of authored 7's locked p0: [2, 2, -2, 1, 2, 1, hold bits "-|0|0|0" → 0, 1, 1, 1].
        #expect(identity.pendulums.contains([2, 2, -2, 1, 2, 1, 0, 1, 1, 1]))
        #expect(identity.pendulums.contains([8, 2, 0, -1, 9, 0, 0, 0, 0, 0]))
    }

    @Test func theKeyIgnoresTheMirrorAndRelistingAndSeesEveryChange() throws {
        for recipe in Manifest.standardAuthored {
            let key: String = Compiler.geometryKey(recipe)
            #expect(Compiler.geometryKey(Fixtures.mirrored(recipe)) == key)
            #expect(Compiler.geometryKey(Fixtures.relisted(recipe)) == key)
            #expect(Compiler.geometryKey(Fixtures.relisted(Fixtures.mirrored(recipe))) == key)
            #expect(Fixtures.relisted(Fixtures.mirrored(recipe)) == Fixtures.mirrored(Fixtures.relisted(recipe)))
            #expect(Compiler.geometryKey(Self.changed(recipe, start: recipe.hidden)) == key)
        }
        let recipe: TimeglassRecipe = Manifest.standardAuthored[6]
        let key: String = Compiler.geometryKey(recipe)
        // Other free hidden holds (p2 is free) keep the key.
        #expect(Compiler.geometryKey(Self.changed(recipe, hidden: timeglassSchedule([[2], [0], [0, 2], [0]]))) == key)
        // A moved mark, a window change, a lock flag, a locked hold bit, the loop or the width changes it.
        #expect(Compiler.geometryKey(Self.changed(recipe, marks: [2, 6, 10])) != key)
        #expect(Compiler.geometryKey(Self.changed(recipe, window: [5, 5])) != key)
        #expect(Compiler.geometryKey(Self.changed(recipe, locked: [0])) != key)
        #expect(Compiler.geometryKey(Self.changed(recipe, hidden: timeglassSchedule([[0], [0], [0], [0]]))) != key)
        #expect(Compiler.geometryKey(Self.changed(recipe, loop: 5,
                                                  hidden: timeglassSchedule([[], [0], [0], [0], []]))) != key)
        #expect(Compiler.geometryKey(Self.changed(recipe, width: 12)) != key)
        // The four copies of authored 7: one key, four "pt-key" fingerprints, 1 solution and 4 moves each.
        let copies: [TimeglassRecipe] = [recipe, Fixtures.mirrored(recipe), Fixtures.relisted(recipe),
                                         Fixtures.relisted(Fixtures.mirrored(recipe))]
        var fingerprints: Set<String> = []
        for copy in copies {
            #expect(Compiler.geometryKey(copy) == key)
            let level: Level = try Self.keyLevel(copy)
            fingerprints.insert(level.fingerprint)
            let witness: TimeglassWitness = try Compiler.accept(level, target: copy.hidden, moves: 1...12,
                                                                slack: copy.slack).get()
            #expect(witness.moveCount == 4 && witness.solutionCount == 1)
        }
        #expect(fingerprints.count == 4)
    }

    // MARK: T-011 — bounds of the standard shapes

    @Test func theStandardShapesStayWithinTheSearchBounds() {
        for shape in Manifest.standardShapes {
            for pattern in shape.patterns {
                var free: Int = 0
                for role in pattern where !role.isLocked { free += 1 }
                for loop in shape.loops {
                    let bits: Int = free * loop
                    #expect(bits >= 2, "every walk step keeps a toggle")
                    #expect(bits <= 15, "2^(free · loop) ≤ 32,768")
                    #expect((1 << (bits + 1)) - 1 < PendulumTimeglassSolver.defaultBudget)
                    #expect((1 << bits) < PendulumTimeglassSolver.certificateLimit)
                }
            }
            #expect(shape.moves.upperBound + shape.slack <= 40)
            #expect(shape.before.upperBound <= shape.ticks.lowerBound)
            #expect(shape.ticks.upperBound + shape.after.upperBound <= 120)
        }
    }

    // MARK: T-016 — ideas

    @Test func everyAuthoredLevelUsesItsIdeas() throws {
        for index in 0..<10 {
            let recipe: TimeglassRecipe = Manifest.standardAuthored[index]
            let level: Level = try Self.keyLevel(recipe)
            let witness: TimeglassWitness = try Compiler.accept(level, target: recipe.hidden, moves: 1...12,
                                                                slack: recipe.slack).get()
            let ideas: Set<TimeglassIdea> = Compiler.ideas(level, witness: witness)
            #expect(ideas == Self.authoredIdeas[index], "authored \(index + 1)")
            if let tag = recipe.idea { #expect(ideas.contains(tag)) }
            #expect(Compiler.isTaught(ideas, band: index / 2))
        }
        // Negatives on authored 1: one pendulum without a start contact, a one-tick window, amplitude 1.
        let first: TimeglassRecipe = Manifest.standardAuthored[0]
        let level: Level = try Self.keyLevel(first)
        let witness: TimeglassWitness = try Compiler.accept(level, target: first.hidden, moves: 1...12,
                                                            slack: 4).get()
        let ideas: Set<TimeglassIdea> = Compiler.ideas(level, witness: witness)
        #expect(!ideas.contains(.dodge) && !ideas.contains(.window) && !ideas.contains(.reach))
        #expect(!ideas.contains(.lock) && !ideas.contains(.duet) && !ideas.contains(.trio))
        // The introduction table.
        let introduced: [Int] = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4]
        let order: [TimeglassIdea] = [.hold, .release, .lock, .dodge, .duet, .window, .trio, .reach, .quartet, .cycle]
        for index in 0..<order.count { #expect(Compiler.introduction(of: order[index]) == introduced[index]) }
    }

    @Test func untaughtIdeasAreRefusedBeforeDuplicates() throws {
        let trio: TimeglassRecipe = Manifest.standardAuthored[6]
        // Authored 7 as band index 2's first authored recipe.
        #expect(Self.authoredRefusal(trio, index: 4, band: 2, seen: []) == .recipe(index: 4, reason: "untaught"))
        // Both untaught and seen in band index 2: untaught; seen in its own band index 3: duplicate.
        var seen: Set<String> = []
        try Compiler.checkAuthored(trio, index: 6, band: 3, seen: &seen)
        #expect(seen.contains(Compiler.geometryKey(trio)))
        #expect(seen.contains(try Self.keyLevel(trio).fingerprint))
        #expect(Self.authoredRefusal(trio, index: 4, band: 2, seen: seen) == .recipe(index: 4, reason: "untaught"))
        #expect(Self.authoredRefusal(trio, index: 6, band: 3, seen: seen) == .recipe(index: 6, reason: "duplicate"))
        // The mirrored copy too (same key, another fingerprint).
        let copy: TimeglassRecipe = Fixtures.mirrored(trio)
        #expect(Self.authoredRefusal(copy, index: 4, band: 2, seen: seen) == .recipe(index: 4, reason: "untaught"))
        #expect(Self.authoredRefusal(copy, index: 7, band: 3, seen: seen) == .recipe(index: 7, reason: "duplicate"))
    }

    // MARK: T-020 — reports

    @Test func theRejectionReportSumsTheAttempts() throws {
        let manifest: Manifest = Fixtures.smallManifest()
        for band in 0..<5 {
            let part: (entries: [TimeglassCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            var attempts: Int = 0
            for entry in part.entries where !entry.authored { attempts += entry.attempt }
            var rejected: Int = 0
            for (reason, count) in part.rejections {
                #expect(Self.reasons.contains(reason), "\(reason) is a named reason")
                rejected += count
            }
            #expect(rejected == attempts)
        }
    }

    @Test func theExhaustedBandReportsItsCounts() {
        var shapes: [TimeglassBandShape] = Fixtures.smallShapes
        shapes[0] = Fixtures.exhaustedShape
        let manifest: Manifest = Fixtures.smallManifest(shapes: shapes)
        #expect(Self.bandRefusal(manifest, band: 0) == .exhausted(band: 0, level: 2, rejections: ["blocked": 5]))
        #expect(Self.compileRefusal(manifest) == .exhausted(band: 0, level: 2, rejections: ["blocked": 5]))
    }

    @Test func aKeyRepeatedAcrossBandsIsRefused() throws {
        let manifest: Manifest = Fixtures.crossBandManifest
        let copy: TimeglassRecipe = manifest.authored[8]
        let source: TimeglassRecipe = manifest.authored[2]
        #expect(copy.pivots == [7, 3] && copy.offsets == [2, -1] && copy.directions == [-1, 1])
        #expect(copy.marks == [9, 4] && copy.locked == [1] && copy.hidden == source.hidden)
        #expect(Compiler.geometryKey(copy) == Compiler.geometryKey(source))
        #expect(try Self.keyLevel(copy).fingerprint != Self.keyLevel(source).fingerprint)
        var seen: Set<String> = []
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(copy, index: 8, band: 4, seen: &seen)
        #expect(accepted.witness.moveCount == 2)
        if case .success(let answer) = Compiler.probe(copy) { #expect(answer == .settled) }
        #expect(Self.compileRefusal(manifest) == .exhausted(band: 4, level: 80, rejections: ["duplicate": 1]))
    }

    // MARK: T-020 — every reason by stage

    @Test func theProbeAndRepairReachTheirReasons() throws {
        // The probe's invalidLevel: a hand recipe of width 25 (authored 1 widened).
        let wide: TimeglassRecipe = Self.changed(Manifest.standardAuthored[0], width: 25)
        #expect(Self.outcome(Compiler.probe(wide)) == "invalidLevel")
        #expect(Self.outcome(Compiler.probeLevel(wide)) == "invalidLevel")
        // The repair's ambiguous: cx-slot, cx-still, probe band index 0, k 0 (MODEL: g1903 plan_stages, a
        // synchronizing probe start).
        #expect(Self.outcome(Compiler.repaired(Fixtures.cxSlotRecipe, mostLocked: 0)) == "ambiguous")
        #expect(Self.outcome(Compiler.repaired(Fixtures.cxStillRecipe, mostLocked: 0)) == "ambiguous")
        var random: SeededRandom = Self.probeGenerator(band: 0, attempt: 0)
        let draft: TimeglassRecipe = try Self.requiredDraft(band: 0, random: &random)
        guard case .success(.synchronizing) = Compiler.probeLevel(draft) else {
            Issue.record("probe band index 0, k 0 has no synchronizing probe start")
            return
        }
        var attempt: SeededRandom = Self.probeGenerator(band: 0, attempt: 0)
        #expect(Self.outcome(Compiler.candidate(Self.standardShape(0), band: 0, random: &attempt,
                                                seen: [])) == "ambiguous")
    }

    @Test func aWalkBackToASynchronizingScheduleIsAnInvalidLevel() throws {
        // Catalog index 31 (band index 1, position 11), attempt 1, stage by stage.
        let seed: UInt64 = Self.catalogSeed(index: 31, attempt: 1)
        var random: SeededRandom = SeededRandom(seed: seed)
        let draft: TimeglassRecipe = try Self.requiredDraft(band: 1, random: &random)
        #expect(draft.hidden.line == "1|0,1|0,1" && draft.locked == [0])
        let fixed: Compiler.Repaired = try Compiler.repaired(draft, mostLocked: 1).get()
        #expect(fixed.rounds == 0)
        let moves: [TimeglassToggle] = try #require(Self.walkMoves(fixed.recipe, walk: Self.standardShape(1).walk,
                                                                   random: random))
        #expect(Self.texts(moves) == ["p1 s2", "p1 s1", "p1 s2", "p1 s1"])
        let walked: TimeglassRecipe = try Compiler.started(fixed.recipe, walk: Self.standardShape(1).walk,
                                                           random: &random).get()
        #expect(walked.start == walked.hidden)
        #expect(Self.buildRefusal(walked, start: walked.start)?.code == .startSolved)
        var attempt: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.candidate(Self.standardShape(1), band: 1, random: &attempt,
                                                seen: [])) == "invalidLevel")
        #expect(attempt == Fixtures.advanced(seed: seed, draws: 23))
        // MODEL: g1903 plan_stages: probe band index 1, k 156 is the start's invalidLevel too.
        var probe: SeededRandom = Self.probeGenerator(band: 1, attempt: 156)
        #expect(Self.outcome(Compiler.candidate(Self.standardShape(1), band: 1, random: &probe,
                                                seen: [])) == "invalidLevel")
    }

    @Test func theAcceptanceReachesItsReasons() throws {
        let after: Level = try TimeglassFixtures.cxAfter()
        let solution: TimeglassSchedule = timeglassSchedule([[1], [0]])
        // The thrown invalidLevel: budget 0 is refused by the solver.
        #expect(Self.solveRefusal(after, budget: 0) == .budget(0))
        #expect(Self.outcome(Compiler.accept(after, target: solution, moves: 1...12, slack: 4,
                                             budget: 0)) == "invalidLevel")
        // The shared undecided: fx-small at budget 1.
        let small: Level = try TimeglassFixtures.fxSmall()
        #expect(try PendulumTimeglassSolver.solve(small, budget: 1) == .undecided(work: 1))
        #expect(Self.outcome(Compiler.accept(small, target: TimeglassFixtures.fxSolution, moves: 1...12, slack: 4,
                                             budget: 1)) == "undecided")
        // The shared ambiguous: cx-still has 3 solutions.
        let still: Level = try TimeglassSolverFixtures.cxStill()
        #expect(TimeglassSolverFixtures.plainCount(still) == 3)
        #expect(Self.outcome(Compiler.accept(still, target: timeglassSchedule([[], [0]]), moves: 1...12,
                                             slack: 4)) == "ambiguous")
        // targetFails (pre-check) and overBudget.
        #expect(Self.outcome(Compiler.accept(after, target: timeglassSchedule([[], []]), moves: 1...12,
                                             slack: 4)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(after, target: solution, moves: 1...12, slack: 39)) == "overBudget")
    }

    @Test func theUnreachableReasonsAreGuardedByTheirArguments() throws {
        // walk: a 40-step walk on authored 1's level never returns nil (2 toggles listed, at most one excluded).
        let level: Level = try Self.keyLevel(Manifest.standardAuthored[0])
        for index in 0..<20 {
            let seed: UInt64 = SeedDerivation.derive(0x5EED_1903, index: UInt64(100 + index))
            var random: SeededRandom = SeededRandom(seed: seed)
            let moves: [TimeglassToggle]? = PuzzleWalk.walk(PendulumTimeglassPuzzle(level: level),
                                                            from: Manifest.standardAuthored[0].hidden, steps: 40,
                                                            random: &random)
            #expect(moves?.count == 40)
        }
        // The shared trivial: a level at a synchronizing start throws startSolved.
        let slot: TimeglassRecipe = Fixtures.cxSlotRecipe
        #expect(Self.buildRefusal(slot, start: slot.hidden)?.code == .startSolved)
        // Every catalog entry of the small manifest: the target synchronizes, the witness is unique, the contrast is
        // the target's first listed toggle with its judgement, and moves = the Hamming distance of start and target.
        let catalog: PendulumTimeglassCurriculum = try Self.smallCatalog()
        for entry in catalog.entries {
            guard case .synced(let tick) = Run.physicalJudge(entry.level, entry.target) else {
                Issue.record("entry \(entry.index): the target does not synchronize")
                continue
            }
            #expect(tick >= entry.level.window[0] && tick <= entry.level.window[1])
            #expect(entry.solutionCount == 1)
            let first: TimeglassToggle? = PendulumTimeglassPuzzle(level: entry.level).moves(in: entry.target).first
            #expect(entry.contrast.move == first)
            if let first, let toggled = Run.applied(entry.level, entry.target, first) {
                #expect(entry.contrast.reason == Run.physicalJudge(entry.level, toggled))
            }
            let start: [Int] = TimeglassSolverFixtures.values(entry.level, entry.level.startSchedule)
            let goal: [Int] = TimeglassSolverFixtures.values(entry.level, entry.target)
            var distance: Int = 0
            for index in 0..<goal.count where goal[index] != start[index] { distance += 1 }
            #expect(entry.moveCount == distance)
            // The probe's targetFails and unsolvable: the hidden schedule synchronizes on its probe level.
            let recipe: TimeglassRecipe = Compiler.recipe(of: entry)
            #expect(Compiler.draftJudge(recipe, recipe.hidden) == Run.physicalJudge(entry.level, entry.target))
            if let probeLevel = Self.builtProbeLevel(recipe) {
                #expect(Run.physicalJudge(probeLevel, recipe.hidden) == .synced(tick: tick))
                #expect(Compiler.firstToggle(recipe) == Run.moves(probeLevel, recipe.hidden).first)
            }
        }
        // The candidate step reports only named reasons, on the first 40 attempts per standard band.
        for band in 0..<5 {
            for attempt in 0..<40 {
                var random: SeededRandom = Self.probeGenerator(band: band, attempt: attempt)
                let found: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                    Compiler.candidate(Self.standardShape(band), band: band, random: &random, seen: [])
                let reason: String = Self.outcome(found)
                #expect(reason == "accepted" || Self.reasons.contains(reason))
                #expect(!["uncertified", "targetFails", "unsolvable", "undecided", "walk", "trivial", "overBudget",
                          "noContrast", "untaught"].contains(reason), "an unreachable reason: \(reason)")
            }
        }
    }

    // MARK: T-041 — the draft's invalidLevel guards

    /// `base` with the given patterns, loops, amplitudes or ticks (the other fields kept, unchecked).
    static func malformed(_ base: TimeglassBandShape, patterns: [[TimeglassRole]]? = nil, loops: [Int]? = nil,
                          amplitudes: ClosedRange<Int>? = nil, ticks: ClosedRange<Int>? = nil) -> TimeglassBandShape {
        TimeglassBandShape(name: base.name, patterns: patterns ?? base.patterns, loops: loops ?? base.loops,
                           amplitudes: amplitudes ?? base.amplitudes, overlap: base.overlap, margin: base.margin,
                           ticks: ticks ?? base.ticks, before: base.before, after: base.after,
                           mostLocked: base.mostLocked, walk: base.walk, moves: base.moves, slack: base.slack,
                           ideas: base.ideas, attempts: base.attempts)
    }

    @Test func theDraftRefusesAMalformedShape() {
        // T-R03G1903-041 (`PendulumTimeglassCompiler.swift` draft): the shape guard refuses before any draw, the
        // drawn-value guard after the pattern, loop and tick draws (3), on four seeds each.
        let base: TimeglassBandShape = Self.standardShape(0)
        var beforeDraws: [TimeglassBandShape] = []
        beforeDraws.append(Self.malformed(base, patterns: []))
        beforeDraws.append(Self.malformed(base, loops: []))
        beforeDraws.append(Self.malformed(base, amplitudes: 0...2))
        var afterThree: [TimeglassBandShape] = []
        afterThree.append(Self.malformed(base, patterns: [[]]))
        afterThree.append(Self.malformed(base, loops: [0]))
        afterThree.append(Self.malformed(base, ticks: -2...(-1)))
        for index in 0..<4 {
            let seed: UInt64 = SeedDerivation.derive(0x1903_0041, index: UInt64(index))
            for (number, shape) in beforeDraws.enumerated() {
                var random: SeededRandom = SeededRandom(seed: seed)
                #expect(Self.outcome(Compiler.draft(shape, random: &random)) == "invalidLevel", "shape \(number)")
                #expect(random == Fixtures.advanced(seed: seed, draws: 0), "shape \(number) drew")
            }
            for (number, shape) in afterThree.enumerated() {
                var random: SeededRandom = SeededRandom(seed: seed)
                #expect(Self.outcome(Compiler.draft(shape, random: &random)) == "invalidLevel", "shape \(number)")
                #expect(random == Fixtures.advanced(seed: seed, draws: 3), "shape \(number) draws")
            }
        }
        // `draftPositions` returning nil after the clash step is unreachable from the draft: its four arrays are
        // appended together, the tick guard keeps T ≥ 0, and a ShuttleStep exists for every amplitude 1 … 4 (the
        // manifest's bounds; the shape guard keeps A ≥ 1), offset −A … +A and direction the draft keeps (not
        // outward at an end): 4 · A kept pairs per amplitude, 40 in all.
        var kept: Int = 0
        for amplitude in 1...PendulumTimeglassLevel.maxAmplitude {
            for offset in -amplitude...amplitude {
                for direction in [1, -1] {
                    let outward: Bool = (offset == amplitude && direction == 1)
                        || (offset == -amplitude && direction == -1)
                    let shuttle: ShuttleStep? = ShuttleStep(amplitude: amplitude, offset: offset,
                                                            direction: direction)
                    if outward {
                        #expect(shuttle == nil, "A \(amplitude) offset \(offset) direction \(direction)")
                        continue
                    }
                    kept += 1
                    #expect(shuttle?.offset == offset && shuttle?.direction == direction,
                            "A \(amplitude) offset \(offset) direction \(direction)")
                    let rows: [[Int]]? = Compiler.draftPositions(pivots: [amplitude], amplitudes: [amplitude],
                                                                 offsets: [offset], directions: [direction],
                                                                 loop: 2, schedule: TimeglassSchedule(holds: [[], []]),
                                                                 through: 0)
                    #expect(rows == [[amplitude + offset]], "A \(amplitude) offset \(offset)")
                }
            }
        }
        #expect(kept == 40)
        // The excluded outward pair is the only nil the helper would see: A 1, offset +1, direction +1.
        #expect(Compiler.draftPositions(pivots: [1], amplitudes: [1], offsets: [1], directions: [1], loop: 2,
                                        schedule: TimeglassSchedule(holds: [[], []]), through: 0) == nil)
    }
}
