// PhaseGardenCompilerTests — feature R03-G21-03 T-R03G2103-012, 021, 027 and 031 (agent E) (FR-R03G2103-002 … 009,
// 012; SC-R03G2103-002, 003, 005, 007, 008; research D2 … D5; contracts/curriculum.md §Tests, internal surface;
// tasks.md "Analyze amendments" A2, A5, A6). The compiler of Phase Garden, stage by stage:
// - part 1 (T-012): the level-free fast judgement (`run`, `judge`, `facts`) against `PhaseGardenRun.physicalJudge`
//   and the ticks of the run on every loop of six committed fixtures; `aloneBlooms` and `loneCounts`; the five first
//   drafts of spec §Model predictions (hard model values, out.txt :150-154) with their draw counts; every draft
//   inside its shape; the exact counter against a plain enumeration through `IndependentGarden`; the settle step;
//   the walk level (research D3);
// - part 2 (T-021): the probe and the lock repair against a mirror of the rule; the walked start through
//   `PuzzleWalk`; the pre-check and the shared acceptance; the counterexamples of spec §Counterexamples (out.txt
//   :156-161); the key images over `IndexPermutations.all(count:)` (lift L1) and the geometry key under the
//   relabelings 102 and 210 of `pg-061`; the R03-G21-01/02 pins;
// - part 3 (T-027): the ideas of the ten authored levels and one constructed level per idea; the introduction
//   table and the shared idea gate; the authored check (search 0 of recipe 0 refused "idea"); `pg-061`'s
//   relabelings refused through `finish` (untaught in band index 2, duplicate in band index 3; analyze A5); a key
//   repeated across bands through `joinBands`;
// - part 4 (T-031): every rejection reason reached by a named case or guarded by an asserting test of its argument.
//
// `enum GardenCompilerFixtures` (owned here; frozen name list of tasks.md T-002, used by this file only):
// `advanced(seed:draws:)` (a fresh generator after n `next()` calls), `probeSeed(band:attempt:)` (`derive(0x2103 ^
// (band + 1), attempt)`, band 0-based, research D8), `relabeled(_:relabeling:)` (a level with new flower k the old
// flower relabeling[k]; links mapped and sorted, every gust mapped) and `smallGardens()` (six committed fixtures with
// at most 4,096 loops each: r03-g21-fx-small, -cx-cascade, -pair, -trio, -quad, -locked).
//
// Expected numbers are the spec's (§Band shapes, §Ideas, §Counterexamples, §Model predictions) or the lead's model
// (`.autonomy/private/lead-scripts/g2103`, out.txt, prediction digest 517c0d2a…), marked `// MODEL:`; everything else
// is restated from the rules by plain code in this file (`IndependentGarden`, the ticks of `PhaseGardenRun`, a mirror
// of the repair rule), never read from the compiler. The constructed idea levels were checked once against the
// model's `compiler.ideas_of` and `rules.validate` (read-only, 2026-12-26). Draw counts are compared by generator
// equality with `advanced(seed:draws:)` (the model counts `int` draws; a rejected 64-bit draw, probability below
// 2⁻⁶⁰ per draw for these spans, would add one `next()`). Seeds come from the standard manifest seed, the probe
// seeds or the fixtures; no clock, no system random source. Loops, not nested closure literals, build the
// expectations; a plain `catch` closes every typed-throws call.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

/// The compiler-test fixtures (see the file header).
enum GardenCompilerFixtures {
    typealias Level = PhaseGardenLevel
    typealias E = PhaseGardenError

    /// A fresh generator of `seed` after `draws` calls of `next()`.
    static func advanced(seed: UInt64, draws: Int) -> SeededRandom {
        var random: SeededRandom = SeededRandom(seed: seed)
        for _ in 0..<max(0, draws) { _ = random.next() }
        return random
    }

    /// The probe's grounding seed of attempt `attempt` of band index `band`: `derive(0x2103 ^ (band + 1), attempt)`.
    static func probeSeed(band: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(0x2103 ^ UInt64(max(0, band) + 1), index: UInt64(max(0, attempt)))
    }

    /// The inverse of `relabeling` (old flower → new flower); entries outside 0 ..< count are ignored.
    static func inverse(_ relabeling: [Int]) -> [Int] {
        var result: [Int] = Array(repeating: 0, count: relabeling.count)
        for new in 0..<relabeling.count where relabeling[new] >= 0 && relabeling[new] < relabeling.count {
            result[relabeling[new]] = new
        }
        return result
    }

    /// `values` with every gust v ≥ 1 (flower v − 1) mapped to the new label of that flower; calm stays 0.
    static func relabeledValues(_ values: [Int], relabeling: [Int]) -> [Int] {
        let inverse: [Int] = inverse(relabeling)
        var result: [Int] = []
        for value in values {
            if value >= 1 && value <= inverse.count {
                result.append(inverse[value - 1] + 1)
            } else {
                result.append(value)
            }
        }
        return result
    }

    /// `rows` sorted lexicographically.
    static func sortedRows(_ rows: [[Int]]) -> [[Int]] {
        rows.sorted { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
    }

    /// The level with new flower k the old flower `relabeling[k]` (as the model's `relabel_images` and
    /// `lines_relabel`): periods, phases and stamina reordered, links (inverse[from], inverse[to], nudge) sorted,
    /// every gust mapped; id, locked slots, hold, horizon, budget and flag kept.
    static func relabeled(_ level: Level, relabeling: [Int]) throws(E) -> Level {
        let inverse: [Int] = inverse(relabeling)
        var periods: [Int] = []
        var phases: [Int] = []
        var stamina: [Int] = []
        for new in 0..<relabeling.count {
            periods.append(level.periods[relabeling[new]])
            phases.append(level.phases[relabeling[new]])
            stamina.append(level.stamina[relabeling[new]])
        }
        var rows: [[Int]] = []
        for link in 0..<level.linkCount {
            rows.append([inverse[level.linkFrom[link]], inverse[level.linkTo[link]], level.linkNudge[link]])
        }
        var from: [Int] = []
        var to: [Int] = []
        var nudge: [Int] = []
        for row in sortedRows(rows) {
            from.append(row[0])
            to.append(row[1])
            nudge.append(row[2])
        }
        return try Level(id: level.id, periods: periods, phases: phases, stamina: stamina, linkFrom: from, linkTo: to,
                         linkNudge: nudge, loop: level.loop,
                         gusts: relabeledValues(level.gusts, relabeling: relabeling), locked: level.locked,
                         hold: level.hold, horizon: level.horizon, budget: level.budget,
                         certifiedImpossible: level.certifiedImpossible)
    }

    /// The six committed fixtures whose loops are enumerated whole: r03-g21-fx-small (4,096 loops), -cx-cascade (9),
    /// -pair (27), -trio (256), -quad (625) and -locked (64).
    static func smallGardens() throws(E) -> [Level] {
        [try PhaseGardenFixtures.fxSmall(), try PhaseGardenFixtures.cxCascade(), try PhaseGardenFixtures.pair(),
         try PhaseGardenFixtures.trio(), try PhaseGardenFixtures.quad(), try PhaseGardenFixtures.locked()]
    }
}

/// One first draft of spec §Model predictions (position 2, attempt 0 of each band; MODEL: out.txt :150-154).
struct GardenFirstDraft: Sendable {
    /// The band index 0 … 4.
    let band: Int
    /// The level seed `derive(S, 20 · band + 2)`.
    let levelSeed: UInt64
    /// Whether a draft exists (bands 3 and 4 are blocked before it).
    let drafted: Bool
    /// The drawn periods, phases, links (from, to, nudge lists), hold, draft loop and sync tick.
    let periods: [Int]
    let phases: [Int]
    let linkFrom: [Int]
    let linkTo: [Int]
    let linkNudge: [Int]
    let hold: Int
    let draftLoop: [Int]
    let syncTick: Int
    /// The draws of the draft (equal to `attemptDraws` when it is blocked) and of the whole attempt.
    let draftDraws: Int
    let attemptDraws: Int
    /// The candidate's verdict: the rejection key.
    let verdict: String

    /// The attempt seed `derive(levelSeed, 0)`.
    var attemptSeed: UInt64 { SeedDerivation.derive(levelSeed, index: 0) }
}

/// A band and a range of its probe attempts for the counter cases (bands 3 and 4 in two halves, each case under
/// 10 s serial).
struct GardenCounterRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The probe attempts k of `probeSeed(band:attempt:)`.
    let attempts: Range<Int>

    var testDescription: String { "band \(band) attempts \(attempts.lowerBound)…\(attempts.upperBound - 1)" }

    /// Bands 0 … 2 with 40 attempts each, bands 3 and 4 in two cases of 20.
    static let all: [GardenCounterRange] = [
        GardenCounterRange(band: 0, attempts: 0..<40), GardenCounterRange(band: 1, attempts: 0..<40),
        GardenCounterRange(band: 2, attempts: 0..<40), GardenCounterRange(band: 3, attempts: 0..<20),
        GardenCounterRange(band: 3, attempts: 20..<40), GardenCounterRange(band: 4, attempts: 0..<20),
        GardenCounterRange(band: 4, attempts: 20..<40),
    ]
}

/// One settled sampled draft: its probe attempt, the draft, the settled garden and the generator after the settle.
struct GardenSettledCase {
    /// The probe attempt k.
    let attempt: Int
    /// The draft.
    let draft: PhaseGardenCompiler.GardenDraft
    /// The settled garden.
    let settled: PhaseGardenCompiler.Settled
    /// The attempt's generator after the settle (the next draw is the walk length).
    let random: SeededRandom
}

@Suite struct PhaseGardenCompilerTests {
    typealias Compiler = PhaseGardenCompiler
    typealias Fixtures = GardenCompilerFixtures
    typealias F = PhaseGardenFixtures
    typealias X = BloomSolverFixtures
    typealias Manifest = PhaseGardenCurriculumManifest
    typealias Level = PhaseGardenLevel
    typealias Run = PhaseGardenRun
    typealias Entry = PhaseGardenCurriculumEntry
    typealias Idea = PhaseGardenIdea

    /// Every rejection key of contract `curriculum.md` ("Rejection reasons").
    static let reasons: [String] = ["blocked", "ambiguous", "walk", "invalidLevel", "outOfBand", "trivial",
                                    "unsolvable", "undecided", "uncertified", "targetFails", "overBudget",
                                    "noContrast", "unverified", "untaught", "duplicate"]

    /// The outcomes `candidate` may report over the sampled drafts (MODEL: out.txt :10-14, the grounding probe saw
    /// no other reason).
    static let generatedOutcomes: [String] = ["accepted", "blocked", "ambiguous", "outOfBand", "invalidLevel"]

    /// The five first drafts (MODEL: out.txt :150-154).
    static let firstDrafts: [GardenFirstDraft] = [
        GardenFirstDraft(band: 0, levelSeed: 0x199f_7277_5067_fc5e, drafted: true, periods: [7, 5], phases: [4, 2],
                         linkFrom: [], linkTo: [], linkNudge: [], hold: 0, draftLoop: [0, 0, 2], syncTick: 3,
                         draftDraws: 10, attemptDraws: 10, verdict: "blocked"),
        GardenFirstDraft(band: 1, levelSeed: 0x9739_0ee7_4c63_d753, drafted: true, periods: [5, 6, 7],
                         phases: [0, 0, 0], linkFrom: [], linkTo: [], linkNudge: [], hold: 0,
                         draftLoop: [0, 3, 3, 2], syncTick: 5, draftDraws: 12, attemptDraws: 13,
                         verdict: "ambiguous"),
        GardenFirstDraft(band: 2, levelSeed: 0x30d2_cd91_773d_0734, drafted: true, periods: [8, 10, 8],
                         phases: [0, 2, 2], linkFrom: [1, 2], linkTo: [0, 0], linkNudge: [1, 1], hold: 0,
                         draftLoop: [2, 1, 1, 0, 2], syncTick: 6, draftDraws: 17, attemptDraws: 22,
                         verdict: "outOfBand"),
        GardenFirstDraft(band: 3, levelSeed: 0xaeec_9cb5_365c_2045, drafted: false, periods: [], phases: [],
                         linkFrom: [], linkTo: [], linkNudge: [], hold: 0, draftLoop: [], syncTick: 0,
                         draftDraws: 16, attemptDraws: 16, verdict: "blocked"),
        GardenFirstDraft(band: 4, levelSeed: 0xdf27_914b_da6a_9430, drafted: false, periods: [], phases: [],
                         linkFrom: [], linkTo: [], linkNudge: [], hold: 0, draftLoop: [], syncTick: 0,
                         draftDraws: 17, attemptDraws: 17, verdict: "blocked"),
    ]

    /// The authored ideas in recipe order (spec §Authored levels): position 0 then 1 of each band.
    static let authoredIdeas: [Idea] = [.gust, .lock, .trio, .stamina, .pollen, .cascade, .hold, .endurance, .octave,
                                        .swarm]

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
    static func shape(_ band: Int) -> PhaseGardenBandShape {
        Manifest.standardShapes[band]
    }

    /// The catalog's attempt seed of level index `index`: `derive(derive(S, index), attempt)`.
    static func catalogSeed(index: Int, attempt: Int) -> UInt64 {
        SeedDerivation.derive(SeedDerivation.derive(Manifest.standardSeed, index: UInt64(index)),
                              index: UInt64(attempt))
    }

    /// The stored catalog (decoded once per process by the curriculum tests), required.
    static func storedCatalog() throws -> PhaseGardenCurriculum {
        try PhaseGardenCurriculumTests.stored.get()
    }

    /// The level-free sketch of `level`'s garden.
    static func sketch(_ level: Level) -> Compiler.GardenSketch {
        Compiler.GardenSketch(periods: level.periods, phases: level.phases, stamina: level.stamina,
                              linkFrom: level.linkFrom, linkTo: level.linkTo, linkNudge: level.linkNudge,
                              loop: level.loop, hold: level.hold)
    }

    /// The loop line of `values` ("1332").
    static func line(_ values: [Int]) -> String {
        IndependentGarden.line(values)
    }

    /// The number of slots where `left` and `right` differ (nil for different lengths).
    static func distance(_ left: [Int], _ right: [Int]) -> Int? {
        guard left.count == right.count else { return nil }
        var count: Int = 0
        for slot in 0..<left.count where left[slot] != right[slot] { count += 1 }
        return count
    }

    /// Whether `judgement` is a sync.
    static func isSynced(_ judgement: BloomJudgement) -> Bool {
        if case .synced = judgement { return true }
        return false
    }

    /// The sync tick of the plain judgement text "synced:T", else nil.
    static func syncTick(_ text: String) -> Int? {
        guard text.hasPrefix("synced:") else { return nil }
        return Int(text.dropFirst(7))
    }

    /// The tick at which the run's judgement is decided (the model's `fast.judge` stops there): T + hold for a sync,
    /// the wilt's tick, the first common bloom when its hold ends after the horizon, else the horizon.
    static func decidedTick(_ level: Level, _ ticks: [BloomTick], _ judgement: BloomJudgement) -> Int {
        switch judgement {
        case .synced(let tick):
            return tick + level.hold
        case .wilted(let tick, _):
            return tick
        case .unsynced, .impossible:
            for tick in 1..<max(1, ticks.count) where ticks[tick].bloomed.count == level.flowerCount {
                return tick
            }
            return level.horizon
        }
    }

    /// The idea facts read from the ticks of `PhaseGardenRun` up to the decided tick: a lone bloom (some but not
    /// every flower blooms) and a cascade bloom (a flower whose phase after its growth was below its cycle blooms).
    static func tickFacts(_ level: Level, _ values: [Int]) -> (lone: Bool, cascade: Bool) {
        let ticks: [BloomTick] = Run.ticks(level, GustLoop(values: values))
        let last: Int = decidedTick(level, ticks, Run.physicalJudge(level, GustLoop(values: values)))
        var lone: Bool = false
        var cascade: Bool = false
        guard last >= 1 else { return (lone, cascade) }
        for tick in 1...min(last, ticks.count - 1) {
            let bloomed: [Int] = ticks[tick].bloomed
            if !bloomed.isEmpty && bloomed.count < level.flowerCount { lone = true }
            let gust: Int = values[(tick - 1) % level.loop]
            for flower in bloomed {
                let grown: Int = ticks[tick - 1].phases[flower] + 1 + (gust == flower + 1 ? 1 : 0)
                if grown < level.periods[flower] { cascade = true }
            }
        }
        return (lone, cascade)
    }

    /// A level of `sketch` at `horizon` with `prelocked` locked at `base`'s values and the first free-slot values
    /// (odometer order from 0) whose start does not sync, for the plain enumeration; nil when every loop syncs.
    static func carrier(_ sketch: Compiler.GardenSketch, prelocked: [Int], base: [Int], horizon: Int) -> Level? {
        let flowers: Int = sketch.periods.count
        var free: [Int] = []
        for slot in 0..<sketch.loop where !prelocked.contains(slot) { free.append(slot) }
        var digits: [Int] = Array(repeating: 0, count: free.count)
        while true {
            var values: [Int] = base
            for position in 0..<free.count { values[free[position]] = digits[position] }
            do {
                return try Level(id: "pg-carrier", periods: sketch.periods, phases: sketch.phases,
                                 stamina: sketch.stamina, linkFrom: sketch.linkFrom, linkTo: sketch.linkTo,
                                 linkNudge: sketch.linkNudge, loop: sketch.loop, gusts: values, locked: prelocked,
                                 hold: sketch.hold, horizon: horizon, budget: Level.maxBudget)
            } catch {
                var position: Int = free.count - 1
                while position >= 0 && digits[position] == flowers {
                    digits[position] = 0
                    position -= 1
                }
                if position < 0 { return nil }
                digits[position] += 1
            }
        }
    }

    /// The plain earliest sync of every loop of `carrier` (`IndependentGarden.allLoops`, odometer order): the least
    /// sync tick and the loops synced at it, in order; nil when none syncs.
    static func plainEarliest(_ carrier: Level) -> (tick: Int, ties: [[Int]])? {
        var best: Int? = nil
        var ties: [[Int]] = []
        for values in IndependentGarden.allLoops(carrier) {
            guard let tick = syncTick(IndependentGarden.run(carrier, values).judgement) else { continue }
            if let current = best, tick > current { continue }
            if let current = best, tick == current {
                ties.append(values)
            } else {
                best = tick
                ties = [values]
            }
        }
        guard let tick = best else { return nil }
        return (tick, ties)
    }

    /// The settled sampled drafts of band index `band` over probe attempts `attempts`.
    static func settledCases(band: Int, attempts: Range<Int>) -> [GardenSettledCase] {
        let shape: PhaseGardenBandShape = Self.shape(band)
        var result: [GardenSettledCase] = []
        for attempt in attempts {
            var random: SeededRandom = SeededRandom(seed: Fixtures.probeSeed(band: band, attempt: attempt))
            guard case .success(let draft) = Compiler.draft(shape, random: &random),
                  case .success(let settled) = Compiler.settle(draft, shape: shape, random: &random) else { continue }
            result.append(GardenSettledCase(attempt: attempt, draft: draft, settled: settled, random: random))
        }
        return result
    }

    /// The ties of `settled` that keep every slot of `locked` at the hidden loop's value, in order.
    static func consistent(_ settled: Compiler.Settled, locked: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for tie in settled.ties {
            var keeps: Bool = true
            for slot in locked where tie[slot] != settled.hidden[slot] { keeps = false }
            if keeps { result.append(tie) }
        }
        return result
    }

    /// The repair rule restated (spec FR-R03G2103-004; the model's `repaired`): among the free slots where
    /// `competitor` differs from the hidden loop, the one whose lock leaves the fewest consistent ties, the lowest on
    /// a tie; nil when `mostLocked` locks are spent or fewer than 2 slots are free. Returns the sorted new locks.
    static func mirrorRepair(_ settled: Compiler.Settled, locked: [Int], competitor: [Int],
                             mostLocked: Int) -> [Int]? {
        var free: [Int] = []
        for slot in 0..<settled.hidden.count where !locked.contains(slot) { free.append(slot) }
        guard locked.count < mostLocked, free.count >= 2 else { return nil }
        let solutions: [[Int]] = consistent(settled, locked: locked)
        var best: (left: Int, slot: Int)? = nil
        for slot in free where competitor[slot] != settled.hidden[slot] {
            var left: Int = 0
            for tie in solutions where tie[slot] == settled.hidden[slot] { left += 1 }
            if best == nil || left < (best?.left ?? Int.max) { best = (left, slot) }
        }
        guard let chosen = best else { return nil }
        return (locked + [chosen.slot]).sorted()
    }

    /// The repair loop restated (the model's `repaired`, at most `maxRounds` rounds): the locks and rounds, or nil
    /// when the result is "ambiguous".
    static func mirrorRepaired(_ settled: Compiler.Settled, mostLocked: Int,
                               maxRounds: Int) -> (locked: [Int], rounds: Int)? {
        var locked: [Int] = settled.prelocked
        var rounds: Int = 0
        while true {
            let solutions: [[Int]] = consistent(settled, locked: locked)
            if solutions.count == 1 { return (locked, rounds) }
            var competitor: [Int]? = nil
            for tie in solutions where competitor == nil && tie != settled.hidden { competitor = tie }
            guard rounds < maxRounds, let rival = competitor,
                  let next = mirrorRepair(settled, locked: locked, competitor: rival, mostLocked: mostLocked) else {
                return nil
            }
            locked = next
            rounds += 1
        }
    }

    /// The walk of `settled` restated: the walk length drawn from `random`, then `PuzzleWalk.walk` on the walk level
    /// from the hidden loop; the edits and the loop reached, or nil.
    static func mirrorWalk(_ settled: Compiler.Settled, locked: [Int], walk: ClosedRange<Int>,
                           random: inout SeededRandom) -> (edits: [GustEdit], end: [Int])? {
        guard let level = Compiler.walkLevel(settled, locked: locked) else { return nil }
        let steps: Int = random.int(walk)
        guard let edits = PuzzleWalk.walk(PhaseGardenPuzzle(level: level), from: GustLoop(values: settled.hidden),
                                          steps: steps, random: &random) else { return nil }
        var state: GustLoop = GustLoop(values: settled.hidden)
        for edit in edits {
            guard let next = Run.applied(level, state, edit) else { return nil }
            state = next
        }
        return (edits, state.values)
    }

    /// The level built from `settled` at `start` with id "pg-key" and budget 40, or nil when the level refuses it.
    static func keyLevel(_ settled: Compiler.Settled, locked: [Int], start: [Int]) -> Level? {
        do {
            return try Compiler.build(settled, locked: locked, start: start, id: Manifest.keyID,
                                      budget: Manifest.keyBudget)
        } catch {
            return nil
        }
    }

    /// The edits of (slot, value) pairs: [[1, 1], [1, 2]] for "s1=1 s1=2".
    static func edits(_ pairs: [[Int]]) -> [GustEdit] {
        var result: [GustEdit] = []
        for pair in pairs where pair.count == 2 { result.append(GustEdit(slot: pair[0], value: pair[1])) }
        return result
    }

    /// `level` with a new budget (every other field kept), required valid.
    static func rebudgeted(_ level: Level, budget: Int, flagged: Bool? = nil) throws -> Level {
        try Level(id: level.id, periods: level.periods, phases: level.phases, stamina: level.stamina,
                  linkFrom: level.linkFrom, linkTo: level.linkTo, linkNudge: level.linkNudge, loop: level.loop,
                  gusts: level.gusts, locked: level.locked, hold: level.hold, horizon: level.horizon,
                  budget: budget, certifiedImpossible: flagged ?? level.certifiedImpossible)
    }

    /// The refusal of `checkAuthored` for `recipe` at recipe index `index` with an empty seen set; nil on success.
    static func authoredRefusal(_ recipe: PhaseGardenRecipe, index: Int) -> PhaseGardenCurriculumError? {
        var seen: Set<String> = []
        do {
            _ = try Compiler.checkAuthored(recipe, index: index, manifest: Manifest.standard, seen: &seen)
            return nil
        } catch {
            return error
        }
    }

    // MARK: T-012 — fast judgement (research D2)

    @Test func fastJudgementEqualsThePhysicalJudgeAndTheTicks() throws {
        let gardens: [Level] = try Fixtures.smallGardens()
        #expect(gardens.count == 6)
        var total: Int = 0
        for level in gardens {
            let sketch: Compiler.GardenSketch = Self.sketch(level)
            let loops: [[Int]] = IndependentGarden.allLoops(level)
            #expect(loops.count <= 4_096, "\(level.id) loops")
            var judgements: Int = 0
            var facts: Int = 0
            for values in loops {
                let physical: BloomJudgement = Run.physicalJudge(level, GustLoop(values: values))
                let both: (judgement: BloomJudgement, facts: Compiler.BloomFacts) =
                    Compiler.run(sketch, values: values, horizon: level.horizon)
                let alone: BloomJudgement = Compiler.judge(sketch, values: values, horizon: level.horizon)
                if both.judgement != physical || alone != physical { judgements += 1 }
                let read: (lone: Bool, cascade: Bool) = Self.tickFacts(level, values)
                let only: Compiler.BloomFacts = Compiler.facts(sketch, values: values, horizon: level.horizon)
                if both.facts.lone != read.lone || both.facts.cascade != read.cascade { facts += 1 }
                if only.lone != read.lone || only.cascade != read.cascade { facts += 1 }
            }
            #expect(judgements == 0, "\(level.id): every fast judgement equals physicalJudge")
            #expect(facts == 0, "\(level.id): every fact equals the ticks'")
            total += loops.count
        }
        #expect(total == 4_096 + 9 + 27 + 256 + 625 + 64)
        // Hand-checked cases on r03-g21-cx-cascade: "22" syncs at 3 with a lone bloom (f1 at tick 1) and a cascade
        // bloom (f1 nudged into bloom at tick 3); "00" wilts at 3 (f0 alone beyond stamina 0) after a lone bloom.
        let cascade: Compiler.GardenSketch = Self.sketch(try F.cxCascade())
        let synced: (judgement: BloomJudgement, facts: Compiler.BloomFacts) =
            Compiler.run(cascade, values: [2, 2], horizon: 6)
        #expect(synced.judgement == .synced(tick: 3) && synced.facts.lone && synced.facts.cascade)
        let wilted: (judgement: BloomJudgement, facts: Compiler.BloomFacts) =
            Compiler.run(cascade, values: [0, 0], horizon: 6)
        #expect(wilted.judgement == .wilted(tick: 3, flower: 0) && wilted.facts.lone && !wilted.facts.cascade)
    }

    @Test func aloneBloomsAndLoneCountsFollowTheRun() throws {
        // Hand-checked: cycle 3 from phase 0 blooms at 3 and 6 calm; gusted every other tick from tick 0 at 2, 4, 6;
        // from phase 2 at 1 and 4; no tick, no bloom.
        #expect(Compiler.aloneBlooms(period: 3, phase: 0, flower: 0, values: [0, 0], ticks: 7) == [3, 6])
        #expect(Compiler.aloneBlooms(period: 3, phase: 0, flower: 0, values: [1, 0], ticks: 7) == [2, 4, 6])
        #expect(Compiler.aloneBlooms(period: 3, phase: 0, flower: 1, values: [2, 0], ticks: 7) == [2, 4, 6])
        #expect(Compiler.aloneBlooms(period: 3, phase: 2, flower: 0, values: [0, 0], ticks: 5) == [1, 4])
        #expect(Compiler.aloneBlooms(period: 3, phase: 0, flower: 0, values: [0, 0], ticks: 0) == [])
        // Hand-checked lone counts on r03-g21-cx-cascade after tick 3: "00" f0 1, f1 1; "22" f0 0, f1 1.
        let cascade: Compiler.GardenSketch = Self.sketch(try F.cxCascade())
        #expect(Compiler.loneCounts(cascade, values: [0, 0], cap: 6, ticks: 3) == [1, 1])
        #expect(Compiler.loneCounts(cascade, values: [2, 2], cap: 6, ticks: 3) == [0, 1])
        // Every loop of the six gardens: a flower that no link targets blooms alone exactly as in the run, and the
        // lone counts after the horizon equal the run's.
        for level in try Fixtures.smallGardens() {
            let sketch: Compiler.GardenSketch = Self.sketch(level)
            var blooms: Int = 0
            var counts: Int = 0
            for values in IndependentGarden.allLoops(level) {
                let ticks: [BloomTick] = Run.ticks(level, GustLoop(values: values))
                for flower in 0..<level.flowerCount where !level.linkTo.contains(flower) {
                    var expected: [Int] = []
                    for tick in 1..<ticks.count where ticks[tick].bloomed.contains(flower) { expected.append(tick) }
                    let found: [Int] = Compiler.aloneBlooms(period: level.periods[flower], phase: level.phases[flower],
                                                            flower: flower, values: values, ticks: level.horizon)
                    if found != expected { blooms += 1 }
                }
                let lone: [Int] = Compiler.loneCounts(sketch, values: values, cap: Level.maxStamina,
                                                      ticks: level.horizon)
                if lone != ticks[level.horizon].lone { counts += 1 }
            }
            #expect(blooms == 0 && counts == 0, "\(level.id)")
        }
    }

    // MARK: T-012 — first drafts and generation (FR-R03G2103-004)

    @Test(arguments: 0..<5) func firstDraftsEqualTheModel(band: Int) throws {
        let row: GardenFirstDraft = Self.firstDrafts[band]
        let shape: PhaseGardenBandShape = Self.shape(band)
        // MODEL: out.txt :150-154 (level seeds, drafts, draws, verdicts).
        #expect(SeedDerivation.derive(Manifest.standardSeed, index: UInt64(20 * band + 2)) == row.levelSeed)
        var random: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let drafted: Result<Compiler.GardenDraft, CurriculumRejection> = Compiler.draft(shape, random: &random)
        if row.drafted {
            let draft: Compiler.GardenDraft = try drafted.get()
            #expect(draft.sketch.periods == row.periods, "band \(band) periods")
            #expect(draft.sketch.phases == row.phases, "band \(band) phases")
            #expect(draft.sketch.linkFrom == row.linkFrom && draft.sketch.linkTo == row.linkTo
                        && draft.sketch.linkNudge == row.linkNudge, "band \(band) links")
            #expect(draft.sketch.hold == row.hold && draft.sketch.loop == row.draftLoop.count, "band \(band) hold")
            #expect(draft.draftLoop == row.draftLoop, "band \(band) draft loop")
            #expect(draft.syncTick == row.syncTick, "band \(band) sync tick")
            #expect(draft.prelocked == [], "band \(band) pre-locks")
            // The counter and the settle on the first draft (band 0: a loop syncs below the loop length, blocked).
            let counted: (compared: Bool, runs: Int) = try Self.checkCounter(draft, shape: shape, random: random,
                                                                             label: "first draft band \(band)")
            #expect(counted.compared == (band != 0), "band \(band) counter compared")
        } else {
            #expect(Self.outcome(drafted) == "blocked", "band \(band) blocked before the draft")
        }
        #expect(random == Fixtures.advanced(seed: row.attemptSeed, draws: row.draftDraws), "band \(band) draft draws")
        var whole: SeededRandom = SeededRandom(seed: row.attemptSeed)
        let found: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
            Compiler.candidate(shape, band: band, random: &whole, seen: [])
        #expect(Self.outcome(found) == row.verdict, "band \(band) verdict")
        #expect(whole == Fixtures.advanced(seed: row.attemptSeed, draws: row.attemptDraws), "band \(band) draws")
    }

    @Test(arguments: 0..<5) func draftsLieInsideTheirShape(band: Int) throws {
        let shape: PhaseGardenBandShape = Self.shape(band)
        var drafted: Int = 0
        var belowRange: Int = 0
        for attempt in 0..<40 {
            let seed: UInt64 = Fixtures.probeSeed(band: band, attempt: attempt)
            let label: String = "band \(band) k \(attempt)"
            var random: SeededRandom = SeededRandom(seed: seed)
            let result: Result<Compiler.GardenDraft, CurriculumRejection> = Compiler.draft(shape, random: &random)
            var again: SeededRandom = SeededRandom(seed: seed)
            let repeated: Result<Compiler.GardenDraft, CurriculumRejection> = Compiler.draft(shape, random: &again)
            #expect(random == again, "\(label): same seed, same draws")
            guard case .success(let draft) = result else {
                #expect(Self.outcome(result) == "blocked", "\(label): a draft is refused only as blocked")
                #expect(Self.outcome(repeated) == "blocked", "\(label) again")
                continue
            }
            drafted += 1
            let sketch: Compiler.GardenSketch = draft.sketch
            let flowers: Int = sketch.periods.count
            #expect(flowers == shape.flowers && sketch.loop == shape.loop, "\(label) size")
            #expect(sketch.phases.count == flowers && sketch.stamina.count == flowers, "\(label) flowers")
            for flower in 0..<min(flowers, sketch.phases.count, sketch.stamina.count) {
                #expect(shape.periods.contains(sketch.periods[flower]), "\(label) period")
                #expect(sketch.phases[flower] >= 0 && sketch.phases[flower] < sketch.periods[flower], "\(label) phase")
                #expect(sketch.stamina[flower] >= 0 && sketch.stamina[flower] <= shape.mostStamina, "\(label) stamina")
            }
            let links: Int = sketch.linkFrom.count
            #expect(shape.links.contains(links) && sketch.linkTo.count == links && sketch.linkNudge.count == links)
            var rows: [[Int]] = []
            var pairs: Set<Int> = []
            for link in 0..<min(links, sketch.linkTo.count, sketch.linkNudge.count) {
                let from: Int = sketch.linkFrom[link]
                let to: Int = sketch.linkTo[link]
                #expect(from != to && from >= 0 && from < flowers && to >= 0 && to < flowers, "\(label) link ends")
                #expect(sketch.linkNudge[link] >= 1 && sketch.linkNudge[link] <= 3, "\(label) nudge")
                pairs.insert(from * 16 + to)
                rows.append([from, to, sketch.linkNudge[link]])
            }
            #expect(pairs.count == rows.count, "\(label): links on distinct ordered pairs")
            #expect(rows == Fixtures.sortedRows(rows), "\(label): links sorted")
            #expect(shape.hold.contains(sketch.hold), "\(label) hold")
            #expect(draft.draftLoop.count == shape.loop, "\(label) draft loop")
            for value in draft.draftLoop { #expect(value >= 0 && value <= flowers, "\(label) gust") }
            #expect(shape.prelocked.contains(draft.prelocked.count), "\(label) pre-locks")
            #expect(draft.prelocked == Array(Set(draft.prelocked)).sorted(), "\(label) pre-locks sorted")
            for slot in draft.prelocked { #expect(slot >= 0 && slot < shape.loop, "\(label) pre-locked slot") }
            // The draft loop syncs at its sync tick with its hold inside the cap, under the draft's stamina.
            #expect(draft.syncTick >= 1 && draft.syncTick + sketch.hold <= shape.cap, "\(label) sync tick")
            #expect(Compiler.judge(sketch, values: draft.draftLoop, horizon: shape.cap)
                        == .synced(tick: draft.syncTick), "\(label) feasible")
            if draft.syncTick < shape.sync.lowerBound { belowRange += 1 }
            // Same seed, same draft.
            if case .success(let twin) = repeated {
                #expect(twin.sketch.periods == sketch.periods && twin.sketch.phases == sketch.phases
                            && twin.sketch.stamina == sketch.stamina && twin.sketch.linkFrom == sketch.linkFrom
                            && twin.sketch.linkTo == sketch.linkTo && twin.sketch.linkNudge == sketch.linkNudge
                            && twin.sketch.hold == sketch.hold, "\(label) same garden")
                #expect(twin.draftLoop == draft.draftLoop && twin.syncTick == draft.syncTick
                            && twin.prelocked == draft.prelocked, "\(label) same loop")
            } else {
                Issue.record("\(label): the same seed drafts differently")
            }
        }
        print("PROBE compiler-drafts band \(band) attempts 40 drafted \(drafted) sync-below-range \(belowRange)")
    }

    // MARK: T-012 — the exact counter and the settle step (CHK011 … CHK013)

    /// Checks `earliest` and `settle` of `draft` (drawn from a generator now at `random`) against the plain
    /// enumeration of every loop through `IndependentGarden`; returns true when the counter was compared, false when
    /// the draft is blocked (a loop syncs below the loop length), with the counter's runs.
    static func checkCounter(_ draft: Compiler.GardenDraft, shape: PhaseGardenBandShape, random: SeededRandom,
                             label: String) throws -> (compared: Bool, runs: Int) {
        let hold: Int = draft.sketch.hold
        let horizon: Int = draft.syncTick + hold
        let found: Compiler.EarliestSync = try #require(Compiler.earliest(draft, horizon: horizon), "\(label)")
        var settling: SeededRandom = random
        let settled: Result<Compiler.Settled, CurriculumRejection> =
            Compiler.settle(draft, shape: shape, random: &settling)
        // Every loop syncs inside a horizon shorter than the loop (no start stays unsynced, so no carrier level
        // exists; found at host-core, band 3 k 10 and band 4 k 19, 23): the draft is blocked and draws nothing.
        guard let carrier = Self.carrier(draft.sketch, prelocked: draft.prelocked, base: draft.draftLoop,
                                         horizon: horizon) else {
            #expect(draft.syncTick < shape.loop, "\(label) no carrier only below the loop length")
            #expect(Self.outcome(settled) == "blocked", "\(label) blocked")
            #expect(settling == random, "\(label): blocked draws nothing")
            return (false, found.runs)
        }
        let plain: (tick: Int, ties: [[Int]]) = try #require(Self.plainEarliest(carrier), "\(label) syncs")
        if draft.syncTick < shape.loop || plain.tick < shape.loop {
            // A loop syncs before every slot is read: the counter stops below the loop length, blocked.
            #expect(draft.syncTick < shape.loop || found.tick < shape.loop, "\(label) counter stops")
            #expect(Self.outcome(settled) == "blocked", "\(label) blocked")
            #expect(settling == random, "\(label): blocked draws nothing")
            return (false, found.runs)
        }
        #expect(found.tick == plain.tick, "\(label) T_min")
        #expect(found.ties == plain.ties, "\(label) ties in odometer order")
        // The settle: the hidden loop is one draw among the ties, the horizon T_min + hold, the stamina the hidden
        // loop's lone counts after it, the ties re-filtered with that stamina.
        var expectedRandom: SeededRandom = random
        let hidden: [Int] = plain.ties[expectedRandom.int(0...(plain.ties.count - 1))]
        let tight: [Int] = IndependentGarden.run(carrier, hidden).ticks[plain.tick + hold].lone
        var filtered: [[Int]] = []
        for tie in plain.ties
        where IndependentGarden.run(carrier, tie, stamina: tight).judgement == "synced:\(plain.tick)" {
            filtered.append(tie)
        }
        let value: Compiler.Settled = try settled.get()
        #expect(value.hidden == hidden, "\(label) hidden")
        #expect(value.syncTick == plain.tick && value.horizon == plain.tick + hold, "\(label) horizon")
        #expect(value.sketch.stamina == tight, "\(label) tight stamina")
        #expect(value.ties == filtered && filtered.contains(hidden), "\(label) re-filtered ties")
        #expect(value.prelocked == draft.prelocked, "\(label) pre-locks")
        #expect(settling == expectedRandom, "\(label): one draw for the hidden loop")
        return (true, found.runs)
    }

    @Test(arguments: GardenCounterRange.all) func counterEqualsAPlainEnumeration(range: GardenCounterRange) throws {
        let shape: PhaseGardenBandShape = Self.shape(range.band)
        var compared: Int = 0
        var blocked: Int = 0
        var runs: Int = 0
        for attempt in range.attempts {
            var random: SeededRandom = SeededRandom(seed: Fixtures.probeSeed(band: range.band, attempt: attempt))
            guard case .success(let draft) = Compiler.draft(shape, random: &random) else { continue }
            let checked: (compared: Bool, runs: Int) = try Self.checkCounter(
                draft, shape: shape, random: random, label: "band \(range.band) k \(attempt)")
            runs += checked.runs
            if checked.compared { compared += 1 } else { blocked += 1 }
        }
        print("PROBE compiler-counter band \(range.band) attempts \(range.attempts.lowerBound)…"
              + "\(range.attempts.upperBound - 1) compared \(compared) blocked \(blocked) runs \(runs)")
    }

    // MARK: T-012 — the walk level (research D3; CHK014)

    @Test(arguments: 0..<5) func walkLevelHoldsTheHiddenLoopOneTickShort(band: Int) throws {
        let shape: PhaseGardenBandShape = Self.shape(band)
        var checked: Int = 0
        for item in Self.settledCases(band: band, attempts: 0..<40) {
            let label: String = "band \(band) k \(item.attempt)"
            let settled: Compiler.Settled = item.settled
            var locked: [Int] = settled.prelocked
            if case .success(let repaired) = Compiler.repaired(settled, mostLocked: shape.mostLocked) {
                locked = repaired.locked
            }
            let walk: Level = try #require(Compiler.walkLevel(settled, locked: locked), "\(label) walk level")
            #expect(walk.id == Compiler.walkID && Compiler.walkID == "pg-walk", "\(label) id")
            #expect(walk.budget == 40 && walk.horizon == settled.horizon - 1 && walk.horizon >= 2, "\(label) horizon")
            #expect(walk.gusts == settled.hidden && walk.locked == locked, "\(label) start")
            #expect(!Self.isSynced(Run.physicalJudge(walk, walk.startGusts)), "\(label) not synced")
            // The level at the stored horizon (a neighbour as its start): the same moves and applied loops.
            let hidden: GustLoop = GustLoop(values: settled.hidden)
            var stored: Level? = nil
            var probes: [GustLoop] = [hidden]
            for edit in Run.moves(walk, hidden) {
                guard let next = Run.applied(walk, hidden, edit) else { continue }
                probes.append(next)
                if stored == nil { stored = Self.keyLevel(settled, locked: locked, start: next.values) }
            }
            let level: Level = try #require(stored, "\(label) a neighbour builds")
            #expect(level.horizon == settled.horizon, "\(label) stored horizon")
            for loop in probes {
                let moves: [GustEdit] = Run.moves(walk, loop)
                #expect(moves == Run.moves(level, loop), "\(label) moves at \(loop.line)")
                for edit in moves { #expect(Run.applied(walk, loop, edit) == Run.applied(level, loop, edit)) }
            }
            checked += 1
        }
        #expect(checked > 0, "band \(band): some draft settles")
    }

    // MARK: T-021 — probe and repair (CHK017)

    @Test(arguments: 0..<5) func repairLocksTheFewestTiesLowestSlot(band: Int) throws {
        let shape: PhaseGardenBandShape = Self.shape(band)
        #expect(Compiler.maxRepairs == 8)
        var settledCount: Int = 0
        var ambiguous: Int = 0
        for item in Self.settledCases(band: band, attempts: 0..<40) {
            let label: String = "band \(band) k \(item.attempt)"
            let settled: Compiler.Settled = item.settled
            // Round by round against the restated rule.
            var locked: [Int] = settled.prelocked
            var rounds: Int = 0
            while rounds <= Compiler.maxRepairs {
                let solutions: [[Int]] = Self.consistent(settled, locked: locked)
                let probed: Result<CurriculumProbe, CurriculumRejection> = Compiler.probe(settled, locked: locked)
                if solutions.count == 1 {
                    #expect(probed == .success(.settled), "\(label) settled at \(locked)")
                    break
                }
                #expect(probed == .success(.ambiguous(goal: settled.hidden, solutions: solutions)),
                        "\(label) ambiguous at \(locked)")
                guard let rival = CurriculumDraw.competitor(goal: settled.hidden, solutions: solutions) else { break }
                let expected: [Int]? = Self.mirrorRepair(settled, locked: locked, competitor: rival,
                                                         mostLocked: shape.mostLocked)
                #expect(Compiler.repair(settled, locked: locked, competitor: rival, mostLocked: shape.mostLocked)
                            == expected, "\(label) repair at \(locked)")
                guard let next = expected else { break }
                locked = next
                rounds += 1
            }
            let mirror: (locked: [Int], rounds: Int)? = Self.mirrorRepaired(settled, mostLocked: shape.mostLocked,
                                                                            maxRounds: Compiler.maxRepairs)
            let found: Result<Compiler.Repaired, CurriculumRejection> =
                Compiler.repaired(settled, mostLocked: shape.mostLocked)
            if let expected = mirror {
                let repaired: Compiler.Repaired = try found.get()
                #expect(repaired.locked == expected.locked && repaired.rounds == expected.rounds, "\(label)")
                #expect(repaired.locked.count <= max(shape.mostLocked, settled.prelocked.count), "\(label) locks")
                settledCount += 1
            } else {
                #expect(Self.outcome(found) == "ambiguous", "\(label)")
                ambiguous += 1
            }
            // The helper's order: with no round allowed, an ambiguous first probe is refused at once.
            let none: Result<Compiler.Repaired, CurriculumRejection> =
                Compiler.repaired(settled, mostLocked: shape.mostLocked, maxRounds: 0)
            if Self.consistent(settled, locked: settled.prelocked).count == 1 {
                #expect((try? none.get())?.rounds == 0, "\(label) settled without a round")
            } else {
                #expect(Self.outcome(none) == "ambiguous", "\(label) rounds spent")
            }
        }
        print("PROBE compiler-repair band \(band) settled \(settledCount) ambiguous \(ambiguous)")
    }

    // MARK: T-021 — start and acceptance

    @Test(arguments: 0..<5) func startedWalksThroughPuzzleWalkOneDrawPerStep(band: Int) throws {
        let shape: PhaseGardenBandShape = Self.shape(band)
        for item in Self.settledCases(band: band, attempts: 0..<40) {
            let label: String = "band \(band) k \(item.attempt)"
            guard case .success(let repaired) = Compiler.repaired(item.settled, mostLocked: shape.mostLocked) else {
                continue
            }
            var random: SeededRandom = item.random
            var mirror: SeededRandom = item.random
            let started: Result<[Int], CurriculumRejection> =
                Compiler.started(item.settled, locked: repaired.locked, walk: shape.walk, random: &random)
            let walked: (edits: [GustEdit], end: [Int])? =
                Self.mirrorWalk(item.settled, locked: repaired.locked, walk: shape.walk, random: &mirror)
            let path: (edits: [GustEdit], end: [Int]) = try #require(walked, "\(label) walk")
            #expect(shape.walk.contains(path.edits.count), "\(label) walk length")
            switch started {
            case .success(let start):
                #expect(start == path.end, "\(label) start")
                #expect(random == mirror, "\(label): one draw for the length, one per step")
            case .failure(let rejection):
                // Only a walk back to the hidden loop may be refused here (invalidLevel, startSolved).
                #expect(rejection.reason == "invalidLevel" && path.end == item.settled.hidden, "\(label)")
            }
        }
    }

    @Test func precheckAndAcceptReachTheirReasons() throws {
        let cascade: Level = try F.cxCascade()
        let solution: GustLoop = GustLoop(values: [2, 2])
        // The Hamming pre-check: "00" to "22" is 2 edits.
        #expect(Compiler.precheck(cascade, target: solution, moves: 1...2) == nil)
        #expect(Self.outcome(Compiler.precheck(cascade, target: solution, moves: 3...4)) == "outOfBand")
        // Accepted: two edits (s0 f1, s1 f1), unique, certified, a contrast; replayed at budget 2 + 4.
        let witness: BloomWitness = try Compiler.accept(cascade, target: solution, moves: 1...12, slack: 4).get()
        #expect(witness.moves == Self.edits([[0, 2], [1, 2]]) && witness.target == solution && witness.isUnique)
        #expect(witness.certificate != nil && witness.contrast != nil)
        // The public accept is the internal one at the work budget 500,000.
        #expect(Compiler.workBudget == PhaseGardenSolver.defaultBudget && Compiler.workBudget == 500_000)
        #expect(Compiler.accept(cascade, target: solution, moves: 1...12, slack: 4)
                    == Compiler.accept(cascade, target: solution, moves: 1...12, slack: 4,
                                       budget: Compiler.workBudget))
        // The shared verdicts in order.
        #expect(Self.outcome(Compiler.accept(cascade, target: solution, moves: 1...12, slack: 4,
                                             budget: 1)) == "undecided")
        #expect(Self.outcome(Compiler.accept(try F.cxLate(), target: GustLoop(values: [0, 0]), moves: 1...12,
                                             slack: 4)) == "unsolvable")
        #expect(X.plainCount(try F.fxSmall()) == 68)
        #expect(Self.outcome(Compiler.accept(try F.fxSmall(), target: GustLoop(values: [0, 2, 0, 2, 0, 2]),
                                             moves: 1...12, slack: 4)) == "ambiguous")
        // targetFails: a target that is not the solver's solution.
        #expect(Self.outcome(Compiler.accept(cascade, target: GustLoop(values: [1, 1]), moves: 1...12,
                                             slack: 4)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(cascade, target: solution, moves: 3...4, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(cascade, target: solution, moves: 1...12, slack: 39)) == "overBudget")
    }

    // MARK: T-021 — counterexamples (spec §Counterexamples; MODEL: out.txt :156-161)

    @Test func counterexampleOneNeedsThreeLocks() throws {
        // r03-g21-fx-small: 68 syncing loops at ticks 7 and 8, the first 002222, the second 020022 (both synced:8).
        let small: Level = try F.fxSmall()
        var syncing: [[Int]] = []
        var ticks: Set<String> = []
        var texts: [String] = []
        for values in IndependentGarden.allLoops(small) {
            let text: String = IndependentGarden.run(small, values).judgement
            guard text.hasPrefix("synced:") else { continue }
            syncing.append(values)
            ticks.insert(text)
            texts.append(text)
        }
        #expect(syncing.count == 68)
        #expect(ticks == ["synced:7", "synced:8"])
        try #require(syncing.count >= 2)
        #expect(Self.line(syncing[0]) == "002222" && texts[0] == "synced:8")
        #expect(Self.line(syncing[1]) == "020022" && texts[1] == "synced:8")
        // The repair rule (fewest left, lowest slot) makes 020202 unique after locking slots 0, 2, 4 (3 of 6).
        let hidden: [Int] = [0, 2, 0, 2, 0, 2]
        var locked: [Int] = []
        var left: [[Int]] = syncing
        while left.count > 1 && locked.count < 6 {
            var rival: [Int]? = nil
            for loop in left where rival == nil && loop != hidden { rival = loop }
            guard let competitor = rival else { break }
            var best: (count: Int, slot: Int)? = nil
            for slot in 0..<6 where !locked.contains(slot) && competitor[slot] != hidden[slot] {
                var count: Int = 0
                for loop in left where loop[slot] == hidden[slot] { count += 1 }
                if best == nil || count < (best?.count ?? Int.max) { best = (count, slot) }
            }
            guard let chosen = best else { break }
            locked = (locked + [chosen.slot]).sorted()
            var kept: [[Int]] = []
            for loop in left where loop[chosen.slot] == hidden[chosen.slot] { kept.append(loop) }
            left = kept
        }
        #expect(locked == [0, 2, 4] && left == [hidden])
        // The locked level (the start keeps slots 0, 2, 4 calm, as the target): one solution, 020202.
        let unique: Level = try Level(id: "r03-g21-fx-locked", periods: small.periods, phases: small.phases,
                                      stamina: small.stamina, linkFrom: small.linkFrom, linkTo: small.linkTo,
                                      linkNudge: small.linkNudge, loop: small.loop, gusts: small.gusts,
                                      locked: [0, 2, 4], hold: small.hold, horizon: small.horizon,
                                      budget: small.budget)
        #expect(X.plainCount(unique) == 1)
        let witness: BloomWitness = try Compiler.accept(unique, target: GustLoop(values: hidden), moves: 1...12,
                                                        slack: 4).get()
        #expect(witness.isUnique && witness.target.values == hidden)
    }

    @Test func counterexampleTwoIsAmbiguousAfterOneLock() throws {
        // Band index 0, level index 2, attempt 3 (MODEL: out.txt :158).
        let shape: PhaseGardenBandShape = Self.shape(0)
        let seed: UInt64 = Self.catalogSeed(index: 2, attempt: 3)
        var random: SeededRandom = SeededRandom(seed: seed)
        let draft: Compiler.GardenDraft = try Compiler.draft(shape, random: &random).get()
        let settled: Compiler.Settled = try Compiler.settle(draft, shape: shape, random: &random).get()
        #expect(settled.sketch.periods == [6, 3] && settled.sketch.phases == [2, 0])
        #expect(settled.sketch.stamina == [0, 0] && settled.sketch.hold == 1 && settled.sketch.loop == 3)
        #expect(settled.horizon == 4 && settled.syncTick == 3)
        var lines: [String] = []
        for tie in settled.ties { lines.append(Self.line(tie)) }
        #expect(lines == ["001", "010", "011", "012", "100", "101", "102"])
        #expect(Self.line(settled.hidden) == "012")
        // One lock, slot 2, leaves 012 and 102; band index 0 allows one lock, so the repair ends ambiguous.
        #expect(shape.mostLocked == 1)
        #expect(Compiler.repair(settled, locked: [], competitor: [0, 0, 1], mostLocked: 1) == [2])
        #expect(Compiler.probe(settled, locked: [2])
                    == .success(.ambiguous(goal: [0, 1, 2], solutions: [[0, 1, 2], [1, 0, 2]])))
        #expect(Compiler.repair(settled, locked: [2], competitor: [1, 0, 2], mostLocked: 1) == nil)
        #expect(Self.outcome(Compiler.repaired(settled, mostLocked: shape.mostLocked)) == "ambiguous")
        var whole: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.candidate(shape, band: 0, random: &whole, seen: [])) == "ambiguous")
    }

    @Test func counterexampleThreeFoldsBackWalksHomeOrIsFlagged() throws {
        // 3a: level index 22, attempt 1: hidden 1332, locks 0 and 3, walk s1=1 s1=2, start 1232, 1 edit against
        // band index 1's moves 2 … 3 → outOfBand (MODEL: out.txt :159).
        let shape: PhaseGardenBandShape = Self.shape(1)
        let seedA: UInt64 = Self.catalogSeed(index: 22, attempt: 1)
        var random: SeededRandom = SeededRandom(seed: seedA)
        let draft: Compiler.GardenDraft = try Compiler.draft(shape, random: &random).get()
        let settled: Compiler.Settled = try Compiler.settle(draft, shape: shape, random: &random).get()
        #expect(Self.line(settled.hidden) == "1332")
        let repaired: Compiler.Repaired = try Compiler.repaired(settled, mostLocked: shape.mostLocked).get()
        #expect(repaired.locked == [0, 3])
        var mirror: SeededRandom = random
        let start: [Int] = try Compiler.started(settled, locked: repaired.locked, walk: shape.walk,
                                                random: &random).get()
        let walked: (edits: [GustEdit], end: [Int]) = try #require(
            Self.mirrorWalk(settled, locked: repaired.locked, walk: shape.walk, random: &mirror))
        #expect(walked.edits == Self.edits([[1, 1], [1, 2]]) && Self.line(start) == "1232" && walked.end == start)
        #expect(random == mirror)
        #expect(Self.distance(start, settled.hidden) == 1)
        let level: Level = try #require(Self.keyLevel(settled, locked: repaired.locked, start: start))
        let target: GustLoop = GustLoop(values: settled.hidden)
        #expect(Self.outcome(Compiler.precheck(level, target: target, moves: shape.moves)) == "outOfBand")
        #expect(Self.outcome(Compiler.finish(level, target: target, shape: shape, band: 1, seen: [])) == "outOfBand")
        var wholeA: SeededRandom = SeededRandom(seed: seedA)
        #expect(Self.outcome(Compiler.candidate(shape, band: 1, random: &wholeA, seen: [])) == "outOfBand")

        // 3b: probe band index 1, attempt 11: hidden 3013, locks 1 and 3, walk s0=0 s0=1 s0=3 back to the hidden
        // loop → invalidLevel (startSolved) (MODEL: out.txt :160).
        let seedB: UInt64 = Fixtures.probeSeed(band: 1, attempt: 11)
        var randomB: SeededRandom = SeededRandom(seed: seedB)
        let draftB: Compiler.GardenDraft = try Compiler.draft(shape, random: &randomB).get()
        let settledB: Compiler.Settled = try Compiler.settle(draftB, shape: shape, random: &randomB).get()
        #expect(Self.line(settledB.hidden) == "3013")
        let repairedB: Compiler.Repaired = try Compiler.repaired(settledB, mostLocked: shape.mostLocked).get()
        #expect(repairedB.locked == [1, 3])
        var mirrorB: SeededRandom = randomB
        let walkedB: (edits: [GustEdit], end: [Int]) = try #require(
            Self.mirrorWalk(settledB, locked: repairedB.locked, walk: shape.walk, random: &mirrorB))
        #expect(walkedB.edits == Self.edits([[0, 0], [0, 1], [0, 3]]) && walkedB.end == settledB.hidden)
        switch Compiler.started(settledB, locked: repairedB.locked, walk: shape.walk, random: &randomB) {
        case .success(let back): #expect(back == settledB.hidden)
        case .failure(let rejection): #expect(rejection.reason == "invalidLevel")
        }
        do {
            _ = try Compiler.build(settledB, locked: repairedB.locked, start: settledB.hidden, id: Manifest.keyID,
                                   budget: Manifest.keyBudget)
            Issue.record("the hidden loop as a start must be refused")
        } catch {
            #expect(error.code == .startSolved)
        }
        var wholeB: SeededRandom = SeededRandom(seed: seedB)
        #expect(Self.outcome(Compiler.candidate(shape, band: 1, random: &wholeB, seen: [])) == "invalidLevel")

        // 3c: r03-g21-cx-flag solves with count 1 (s0 f1, s1 f1) but is flagged → unverified; unflagged at budget 6
        // the witness verifies (MODEL: out.txt :161).
        let flag: Level = try X.cxFlag()
        guard case .solved(let solved) = try PhaseGardenSolver.solve(flag) else {
            Issue.record("cx-flag must solve")
            return
        }
        #expect(solved.solutionCount == 1 && solved.moves == Self.edits([[0, 2], [1, 2]]))
        #expect(Self.outcome(Compiler.accept(flag, target: solved.target, moves: 1...12, slack: 4)) == "unverified")
        let unflagged: Level = try Self.rebudgeted(try F.cxCascade(), budget: 6, flagged: false)
        #expect(PhaseGardenReplay.verify(unflagged, witness: solved))
    }

    // MARK: T-021 — keys (lift L1; research D5)

    @Test func keyImagesMapEveryPartOfTheGeometry() throws {
        let entries: [Entry] = try Self.storedCatalog().entries
        try #require(entries.count == 100)
        for index in [0, 60] {
            let level: Level = entries[index].level
            let orders: [[Int]] = IndexPermutations.all(count: level.flowerCount)
            #expect(orders.count == (level.flowerCount == 2 ? 2 : 6), "\(level.id) images")
            var images: [Compiler.KeyImage] = []
            for order in orders {
                let image: Compiler.KeyImage = Compiler.keyImage(level, relabeling: order)
                images.append(image)
                let inverse: [Int] = Fixtures.inverse(order)
                var flowers: [[Int]] = []
                for new in 0..<order.count {
                    flowers.append([level.periods[order[new]], level.phases[order[new]], level.stamina[order[new]]])
                }
                var links: [[Int]] = []
                for link in 0..<level.linkCount {
                    links.append([inverse[level.linkFrom[link]], inverse[level.linkTo[link]], level.linkNudge[link]])
                }
                var locked: [[Int]] = []
                for slot in level.locked {
                    locked.append([slot, Fixtures.relabeledValues([level.gusts[slot]], relabeling: order)[0]])
                }
                #expect(image.flowers == flowers, "\(level.id) \(order) flowers")
                #expect(image.links == Fixtures.sortedRows(links), "\(level.id) \(order) links")
                #expect(image.locked == locked, "\(level.id) \(order) locked")
                #expect(image.loop == level.loop && image.hold == level.hold && image.horizon == level.horizon)
            }
            #expect(Compiler.geometryKey(level) == CanonicalJSON.leastFingerprint(images), "\(level.id) key")
        }
    }

    @Test func geometryKeyIgnoresRelabelingsAndUnkeyedFields() throws {
        // pg-061 and its relabelings 102 and 210: one key, new "pg-key" fingerprints, one solution each
        // (MODEL: out.txt :162-163).
        let entry: Entry = try Self.storedCatalog().entries[60]
        #expect(entry.level.id == "pg-061")
        let keyed: Level = try #require(Compiler.rebuilt(entry.level, id: Manifest.keyID,
                                                         budget: Manifest.keyBudget))
        let key: String = Compiler.geometryKey(entry.level)
        #expect(Compiler.geometryKey(keyed) == key)
        for order in [[1, 0, 2], [2, 1, 0]] {
            let copy: Level = try Fixtures.relabeled(keyed, relabeling: order)
            #expect(Compiler.geometryKey(copy) == key, "relabeling \(order) key")
            #expect(copy.fingerprint != keyed.fingerprint, "relabeling \(order) fingerprint")
            #expect(X.plainCount(copy) == 1, "relabeling \(order) solutions")
        }
        // Not keyed: id, budget and the free slots' gusts.
        let renamed: Level = try #require(Compiler.rebuilt(entry.level, id: "pg-other", budget: 12))
        #expect(Compiler.geometryKey(renamed) == key && renamed.fingerprint != entry.level.fingerprint)
        var regusted: Level? = nil
        for slot in entry.level.freeSlots where regusted == nil {
            for value in 0...entry.level.flowerCount where regusted == nil && value != entry.level.gusts[slot] {
                var gusts: [Int] = entry.level.gusts
                gusts[slot] = value
                regusted = try? Level(id: entry.level.id, periods: entry.level.periods, phases: entry.level.phases,
                                      stamina: entry.level.stamina, linkFrom: entry.level.linkFrom,
                                      linkTo: entry.level.linkTo, linkNudge: entry.level.linkNudge,
                                      loop: entry.level.loop, gusts: gusts, locked: entry.level.locked,
                                      hold: entry.level.hold, horizon: entry.level.horizon,
                                      budget: entry.level.budget)
            }
        }
        let changed: Level = try #require(regusted, "a free slot can change")
        #expect(Compiler.geometryKey(changed) == key && changed.fingerprint != entry.level.fingerprint)
        // Keyed: the horizon (one tick more, when the start stays unsynced).
        if let later = try? Level(id: entry.level.id, periods: entry.level.periods, phases: entry.level.phases,
                                  stamina: entry.level.stamina, linkFrom: entry.level.linkFrom,
                                  linkTo: entry.level.linkTo, linkNudge: entry.level.linkNudge,
                                  loop: entry.level.loop, gusts: entry.level.gusts, locked: entry.level.locked,
                                  hold: entry.level.hold, horizon: entry.level.horizon + 1,
                                  budget: entry.level.budget) {
            #expect(Compiler.geometryKey(later) != key, "the horizon is keyed")
        }
        // The seen keys of an entry: its geometry key and the "pg-key" fingerprint.
        #expect(Set(Compiler.seenKeys(of: entry)) == [key, keyed.fingerprint])
    }

    // MARK: T-021 — pins unchanged

    @Test func committedPinsAreUnchanged() throws {
        // The R03-G21-01/02 suites run unchanged in this target; their fingerprints and digests are re-read here.
        let levels: [Level] = try F.all()
        try #require(levels.count == PhaseGardenLevelTests.pinnedFingerprints.count)
        for index in 0..<levels.count {
            checkPin("fingerprint \(index) \(levels[index].id)", levels[index].fingerprint,
                     PhaseGardenLevelTests.pinnedFingerprints[index])
            guard let pinned = PhaseGardenRunTests.pinnedDigests[levels[index].id] else { continue }
            checkPin("digest " + levels[index].id, Run.judgementDigest(levels[index]) ?? "nil", pinned)
        }
    }

    // MARK: T-027 — ideas (spec §Ideas; SC-R03G2103-005)

    @Test func authoredLevelsUseTheirIdeas() throws {
        let entries: [Entry] = try Self.storedCatalog().entries
        try #require(entries.count == 100)
        for index in 0..<10 {
            let band: Int = index / 2
            let position: Int = index % 2
            let entry: Entry = entries[20 * band + position]
            let used: Set<Idea> = Compiler.ideas(entry.level, witness: PhaseGardenCurriculum.witness(entry))
            let tag: Idea = Self.authoredIdeas[index]
            #expect(used.contains(tag), "\(entry.level.id) uses \(tag)")
            if position == 0 {
                let second: Idea = Self.authoredIdeas[index + 1]
                #expect(!used.contains(second), "\(entry.level.id) lacks \(second)")
            }
            #expect(Compiler.isTaught(used, band: band), "\(entry.level.id) taught")
        }
    }

    /// A constructed idea level: cycles 3 per flower, phases 0, stamina 0 unless given, links as (from, to, nudge)
    /// rows, loop 2, start "20", hold 0 and horizon 3 unless given, budget 5.
    static func ideaLevel(_ id: String, flowers: Int = 2, periods: [Int]? = nil, stamina: [Int]? = nil,
                          links: [[Int]] = [], loop: Int = 2, gusts: [Int] = [2, 0], locked: [Int] = [],
                          hold: Int = 0, horizon: Int = 3) throws -> Level {
        var from: [Int] = []
        var to: [Int] = []
        var nudge: [Int] = []
        for link in links where link.count == 3 {
            from.append(link[0])
            to.append(link[1])
            nudge.append(link[2])
        }
        var values: [Int] = gusts
        while values.count < loop { values.append(0) }
        return try Level(id: id, periods: periods ?? Array(repeating: 3, count: flowers),
                         phases: Array(repeating: 0, count: flowers),
                         stamina: stamina ?? Array(repeating: 0, count: flowers), linkFrom: from, linkTo: to,
                         linkNudge: nudge, loop: loop, gusts: values, locked: locked, hold: hold, horizon: horizon,
                         budget: 5)
    }

    @Test func everyIdeaHasAConstructedCase() throws {
        // Each level differs from the base (two flowers of cycle 3, phases 0, start "20", target "00" synced at tick
        // 3) in one field; the witness sets slot 0 calm. Checked once against the model's ideas_of (file header).
        let calm: [GustEdit] = [GustEdit(slot: 0, value: 0)]
        var names: [String] = []
        var levels: [Level] = []
        var expected: [Set<Idea>] = []
        names.append("base")
        levels.append(try Self.ideaLevel("pg-base"))
        expected.append([])
        names.append("lock")
        levels.append(try Self.ideaLevel("pg-lock", locked: [1]))
        expected.append([.lock])
        names.append("trio")
        levels.append(try Self.ideaLevel("pg-trio", flowers: 3))
        expected.append([.trio])
        names.append("stamina")
        levels.append(try Self.ideaLevel("pg-stamina", periods: [3, 6], stamina: [1, 0], horizon: 6))
        expected.append([.stamina])
        names.append("pollen")
        levels.append(try Self.ideaLevel("pg-pollen", links: [[0, 1, 1]]))
        expected.append([.pollen])
        names.append("hold")
        levels.append(try Self.ideaLevel("pg-hold", hold: 2, horizon: 5))
        expected.append([.hold])
        names.append("endurance")
        levels.append(try Self.ideaLevel("pg-endurance", stamina: [2, 0]))
        expected.append([.endurance])
        names.append("octave")
        levels.append(try Self.ideaLevel("pg-octave", loop: 8))
        expected.append([.octave])
        names.append("swarm")
        levels.append(try Self.ideaLevel("pg-swarm", flowers: 3, links: [[0, 1, 1], [0, 2, 1], [1, 0, 1]],
                                         gusts: [3, 0]))
        expected.append([.trio, .pollen, .swarm])
        var covered: Set<Idea> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let target: GustLoop = GustLoop(values: Array(repeating: 0, count: level.loop))
            #expect(Self.isSynced(Run.physicalJudge(level, target)), "\(names[index]) target syncs")
            let witness: BloomWitness = BloomWitness(target: target, moves: calm, changedEntries: 1, solutionCount: 1,
                                                     work: 0, contrast: nil, certificate: nil, contradictsFlag: false)
            #expect(Compiler.ideas(level, witness: witness) == expected[index], "\(names[index])")
            covered.formUnion(expected[index])
        }
        // gust and cascade: r03-g21-cx-cascade's witness (s0 f1, s1 f1; f1 alone at tick 1, nudged into bloom at 3).
        let cascade: Level = try F.cxCascade()
        let solved: GustLoop = GustLoop(values: [2, 2])
        let cascadeWitness: BloomWitness = BloomWitness(target: solved, moves: Self.edits([[0, 2], [1, 2]]),
                                                        changedEntries: 2, solutionCount: 1, work: 0, contrast: nil,
                                                        certificate: nil, contradictsFlag: false)
        let cascadeIdeas: Set<Idea> = [.gust, .stamina, .pollen, .cascade]
        #expect(Compiler.ideas(cascade, witness: cascadeWitness) == cascadeIdeas)
        covered.formUnion(cascadeIdeas)
        #expect(covered == Set(Idea.allCases), "every idea has a case")
        // The idea thresholds of spec §Ideas (trio 3 flowers, hold 2, endurance 2, octave 8, swarm 3 links).
        #expect(Compiler.trioFlowers == 3 && Compiler.holdTicks == 2 && Compiler.enduranceStamina == 2)
        #expect(Compiler.octaveLoop == 8 && Compiler.swarmLinks == 3)
    }

    @Test func introductionAndTaughtFollowTheSharedGate() {
        let bands: [Int] = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4]
        let ideas: [Idea] = Idea.allCases
        #expect(ideas == Self.authoredIdeas)
        for index in 0..<ideas.count {
            #expect(Compiler.introduction(of: ideas[index]) == bands[index], "\(ideas[index])")
        }
        for mask in 0..<(1 << ideas.count) {
            var subset: Set<Idea> = []
            var latest: Int = -1
            for index in 0..<ideas.count where mask & (1 << index) != 0 {
                subset.insert(ideas[index])
                latest = max(latest, bands[index])
            }
            for band in -1...5 {
                let shared: Bool = CurriculumIdeas.isTaught(subset, band: band,
                                                            introduction: { (idea: Idea) -> Int in
                                                                Compiler.introduction(of: idea)
                                                            })
                #expect(Compiler.isTaught(subset, band: band) == shared, "mask \(mask) band \(band)")
                #expect(shared == (latest <= band), "mask \(mask) band \(band)")
            }
        }
    }

    @Test func authoredRecipesAreCheckedAndRefusedOnTheIdeaRule() throws {
        let manifest: Manifest = Manifest.standard
        try #require(manifest.authored.count == 10)
        let entries: [Entry] = try Self.storedCatalog().entries
        try #require(entries.count == 100)
        // The ten standard recipes are accepted, each band with its own seen set, and give the stored levels.
        var seen: Set<String> = []
        for index in 0..<10 {
            let recipe: PhaseGardenRecipe = manifest.authored[index]
            if recipe.position == 0 { seen = [] }
            #expect(recipe.band == index / 2 && recipe.position == index % 2, "recipe \(index) place")
            #expect(recipe.idea == Self.authoredIdeas[index], "recipe \(index) idea")
            let accepted: Compiler.Accepted = try Compiler.checkAuthored(recipe, index: index, manifest: manifest,
                                                                         seen: &seen)
            let entry: Entry = entries[20 * recipe.band + recipe.position]
            #expect(accepted.witness.moveCount == entry.moveCount && accepted.witness.target == entry.target)
            let stored: Level? = Compiler.rebuilt(accepted.level, id: entry.level.id, budget: entry.level.budget)
            #expect(stored == entry.level, "\(entry.level.id) rebuilt")
            #expect(seen.contains(Compiler.geometryKey(accepted.level)), "\(entry.level.id) seen")
        }
        // Recipe 0 (band 0, gust) at search 0 — and at 9, 17, 23, 27, 33 — gives a level with ideas {gust, lock}:
        // position 0 must lack lock, so the recipe is refused "idea" (tasks T-002; model compiler.candidate).
        let first: PhaseGardenRecipe = manifest.authored[0]
        for search in [0, 9, 17, 23, 27, 33] {
            let moved: PhaseGardenRecipe = PhaseGardenRecipe(band: first.band, position: first.position,
                                                             idea: first.idea, note: first.note, search: search)
            #expect(Self.authoredRefusal(moved, index: 0) == .recipe(index: 0, reason: "idea"), "search \(search)")
        }
        #expect(Self.authoredRefusal(first, index: 0) == nil)
    }

    @Test func relabeledCopiesOfPg061AreUntaughtThenDuplicate() throws {
        // SC-R03G2103-003, analyze A5: the relabelings 102 and 210 of pg-061 (hold, band index 3) share its key with
        // new fingerprints; through `finish` in band index 2 they are untaught (the idea gate first, even when seen),
        // in band index 3 duplicate (MODEL: out.txt :162-163).
        let entry: Entry = try Self.storedCatalog().entries[60]
        let keyed: Level = try #require(Compiler.rebuilt(entry.level, id: Manifest.keyID,
                                                         budget: Manifest.keyBudget))
        let seen: Set<String> = Set(Compiler.seenKeys(of: entry))
        for order in [[1, 0, 2], [2, 1, 0]] {
            let label: String = "relabeling \(order)"
            let copy: Level = try Fixtures.relabeled(keyed, relabeling: order)
            let target: GustLoop = GustLoop(values: Fixtures.relabeledValues(entry.target.values, relabeling: order))
            #expect(Self.outcome(Compiler.finish(copy, target: target, shape: Self.shape(2), band: 2,
                                                 seen: [])) == "untaught", "\(label) band 2")
            #expect(Self.outcome(Compiler.finish(copy, target: target, shape: Self.shape(2), band: 2,
                                                 seen: seen)) == "untaught", "\(label): the idea gate first")
            #expect(Self.outcome(Compiler.finish(copy, target: target, shape: Self.shape(3), band: 3,
                                                 seen: seen)) == "duplicate", "\(label) band 3")
            #expect(Self.outcome(Compiler.finish(copy, target: target, shape: Self.shape(3), band: 3,
                                                 seen: [])) == "accepted", "\(label) passes alone")
        }
        // The original, compiled again into the band that has seen it.
        #expect(Self.outcome(Compiler.finish(keyed, target: entry.target, shape: Self.shape(3), band: 3,
                                             seen: seen)) == "duplicate")
    }

    @Test func aKeyRepeatedAcrossBandsFailsTheJoin() throws {
        // With a copy of pg-001 opening band index 4 (level index 80) the shared join fails exhausted(band: 4,
        // level: 80, ["duplicate": 1]); the stored catalog joins.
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
    /// the geometry key of each entry's level and its (band, index); nil when the join succeeds.
    static func joinRefusal(_ entries: [Entry]) -> PhaseGardenCurriculumError? {
        do throws(PhaseGardenCurriculumError) {
            _ = try CurriculumBandAssembly.joinBands(
                bandCount: Manifest.bandCount, as: PhaseGardenCurriculumError.self,
                band: { (band: Int) throws(PhaseGardenCurriculumError) -> (entries: [Entry],
                                                                           rejections: [String: Int]) in
                    let lower: Int = band * Manifest.perBand
                    return (entries: Array(entries[lower..<(lower + Manifest.perBand)]), rejections: [:])
                },
                key: { (entry: Entry) -> String in Compiler.geometryKey(entry.level) },
                position: { (entry: Entry) -> (band: Int, level: Int) in (band: entry.band, level: entry.index) })
            return nil
        } catch {
            return error
        }
    }

    // MARK: T-031 — every reason by stage

    @Test func rejectNamesEveryReason() {
        #expect(Set(Self.reasons).count == Self.reasons.count)
        for reason in Self.reasons {
            #expect(Compiler.reject(reason) == CurriculumRejection(reason: reason), "\(reason)")
        }
        // Reached by a named case: blocked (first drafts of band indices 0, 3, 4), ambiguous (counterexample 2 and
        // band index 1's first draft), outOfBand (counterexample 3a, band index 2's first draft), invalidLevel (3b),
        // unverified (3c), targetFails, undecided and unsolvable (precheckAndAcceptReachTheirReasons), untaught and
        // duplicate (relabeledCopiesOfPg061AreUntaughtThenDuplicate). Guarded below with their arguments: walk,
        // trivial, unsolvable, undecided, uncertified, overBudget, noContrast.
        for outcome in Self.generatedOutcomes where outcome != "accepted" {
            #expect(Self.reasons.contains(outcome), "\(outcome)")
        }
        var reached: Set<String> = []
        for row in Self.firstDrafts { reached.insert(row.verdict) }
        #expect(reached == ["blocked", "ambiguous", "outOfBand"])
    }

    @Test(arguments: 0..<5) func guardedReasonsNeverOccurOverSampledDrafts(band: Int) throws {
        let shape: PhaseGardenBandShape = Self.shape(band)
        var counts: [String: Int] = [:]
        for attempt in 0..<40 {
            let label: String = "band \(band) k \(attempt)"
            var random: SeededRandom = SeededRandom(seed: Fixtures.probeSeed(band: band, attempt: attempt))
            let found: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: band, random: &random, seen: [])
            let reason: String = Self.outcome(found)
            counts[reason, default: 0] += 1
            #expect(Self.generatedOutcomes.contains(reason), "\(label): a guarded reason \(reason)")
            guard case .success(let accepted) = found else { continue }
            let level: Level = accepted.value.level
            let witness: BloomWitness = accepted.value.witness
            // trivial: a level never starts synced; unsolvable: the target syncs; uncertified and noContrast: a
            // certified unique witness with a contrast; overBudget: moves + slack ≤ 40.
            #expect(!Self.isSynced(Run.physicalJudge(level, level.startGusts)), "\(label) trivial")
            #expect(Self.isSynced(Run.physicalJudge(level, witness.target)), "\(label) unsolvable")
            #expect(witness.certificate != nil && witness.isUnique && witness.contrast != nil, "\(label) certified")
            #expect(witness.moveCount + shape.slack <= Level.maxBudget, "\(label) overBudget")
            #expect(shape.moves.contains(witness.moveCount), "\(label) moves")
            #expect(Self.distance(level.gusts, witness.target.values) == witness.moveCount, "\(label) Hamming")
        }
        // walk: on every settled draft's walk level (n ≥ 2 flowers, at least 1 free slot) each loop lists at least
        // 2 edits, so a walk of the band's longest length always finds a step; undecided: at most (n + 1)^free ≤
        // 4,096 loops against the solver's 500,000 nodes.
        for item in Self.settledCases(band: band, attempts: 0..<40) {
            let label: String = "band \(band) k \(item.attempt)"
            var locked: [Int] = item.settled.prelocked
            if case .success(let repaired) = Compiler.repaired(item.settled, mostLocked: shape.mostLocked) {
                locked = repaired.locked
            }
            let walk: Level = try #require(Compiler.walkLevel(item.settled, locked: locked), "\(label)")
            #expect(Run.moves(walk, walk.startGusts).count >= 2, "\(label) walk")
            var random: SeededRandom = SeededRandom(seed: Fixtures.probeSeed(band: band, attempt: 1_000 + item.attempt))
            let steps: [GustEdit]? = PuzzleWalk.walk(PhaseGardenPuzzle(level: walk), from: walk.startGusts,
                                                     steps: shape.walk.upperBound, random: &random)
            #expect(steps?.count == shape.walk.upperBound, "\(label) walk")
            var loops: Int = 1
            for _ in walk.freeSlots { loops *= walk.flowerCount + 1 }
            #expect(loops <= 4_096 && loops <= Compiler.workBudget, "\(label) undecided")
        }
        var text: String = ""
        for reason in counts.keys.sorted() { text += " \(reason)=\(counts[reason] ?? 0)" }
        print("PROBE compiler-reasons band \(band) attempts=40" + text)
    }

    @Test func storedCatalogRejectionsAreNamedReasons() throws {
        let catalog: PhaseGardenCurriculum = try Self.storedCatalog()
        var text: String = ""
        for reason in catalog.rejections.keys.sorted() {
            #expect(Self.reasons.contains(reason), "\(reason) is a named reason")
            text += " \(reason)=\(catalog.rejections[reason] ?? 0)"
        }
        // MODEL: out.txt :21 (printed beside, never asserted).
        print("PROBE curriculum-rejections" + text + " model ambiguous=1762 blocked=3813 duplicate=1 outOfBand=254")
    }
}
