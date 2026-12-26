// PhaseGardenCompiler — feature R03-G21-03 T-R03G2103-013, 019, 022, 028 and 032 (agent D) (FR-R03G2103-002 … 005,
// 007 … 012; research D2 … D5, D7, D11; analyze A1, A5, A17; contract
// specs/r03-g21-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Phase Garden
// curriculum: the level-free fast judgement of a garden sketch, the seeded draft of a hidden loop, the exact earliest-
// sync counter, the tight stamina, the lock repair through the shared `CurriculumRepair.repaired`, the walked start
// through the shared `PuzzleWalk.walk` and `PuzzleReplay.replayed`, the acceptance checks through the shared
// `CurriculumAcceptance.accept` after the R03-G21-02 solver, the idea gate, the geometry key over the flower
// relabelings (lift L1, `IndexPermutations.all(count:)`) and the deterministic compilation of a manifest (one band of
// it, or one generated slot of a band) through the shared `CurriculumBandAssembly` and `CurriculumBandFiller`. Every
// game-free step is the shared VisualCore one, never a copy; the draft, the counter, the repair rule, the ideas and the
// key's image layout are game rules and stay here.
//
// Generation (FR-R03G2103-004, the normative draw list): every draw is `SeededRandom.int(_:)` over an inclusive range,
// also for a range of one value: 1 one period per flower, 2 the link count, 3 per link a pair index over the unused
// ordered pairs (from, to) ascending and a nudge 1 … 3 (links then sorted), 4 the hold, 5 the draft loop (one value
// 0 … n per slot), then without a draw the feasible sync ticks of the shape's range (per flower the phases whose lone
// blooms end exactly at the tick with at most the shape's stamina, combined in odometer order and kept when the fast
// judgement syncs them within the cap; none `blocked`), 6 the sync tick among the feasible ones, 7 the phase
// combination among that tick's kept ones, 8 the pre-lock count and one draw per pre-locked slot over the unused slots
// ascending. The settle step draws 9 the hidden loop among the counter's ties; the start step draws 10 the walk length
// and one draw per walk step. Nothing else draws (the counter, the repair and the acceptance are draw-free).
//
// Candidate (data-model §State transitions; analyze A5): draft, settle (`blocked`), repair (`ambiguous`), walked start
// (`walk`), the start equal to the hidden loop or a refused "pg-key" level (`invalidLevel`), then ``finish``: the
// Hamming pre-check (`outOfBand`), the solve and the shared acceptance, the idea gate (`untaught`) and the key or
// fingerprint already seen (`duplicate`), in that order (the model's `finish`, compiler.py:264-302).
//
// Compilation: per band the 2 authored recipes (each one candidate at its search index k of the authored seeds
// derive(derive(S, 1000 + i), k)), then the 18 generated levels of the shared filler (level seed derive(S, 20 · band +
// position), attempt seed derive(levelSeed, k)) sorted by (moves, "pg-key" fingerprint); ids pg-001 … pg-100; budget
// moves + slack; world index / 10 + 1, tier = world; palette and variety from `LevelVarietyPlanner` (scope "r03-g21").
// Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Phase Garden level compiler (see the file header for the rules). A namespace without state: every member is
/// pure and deterministic; the costs are given per member.
public enum PhaseGardenCompiler {
    typealias Manifest = PhaseGardenCurriculumManifest

    /// The solver work budget per acceptance solve: 500,000 visited search nodes (`PhaseGardenSolver.defaultBudget`,
    /// above the whole tree of the largest valid level).
    ///
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = PhaseGardenSolver.defaultBudget

    /// The most repair rounds (locks) per generated candidate: 8. The stored-catalog decoder reads this constant for
    /// its `repairs` check.
    ///
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The flower count from which a level uses `trio`: 3.
    static let trioFlowers: Int = 3
    /// The hold from which a level uses `hold`: 2 ticks.
    static let holdTicks: Int = 2
    /// The stamina from which a level uses `endurance`: 2 lone blooms.
    static let enduranceStamina: Int = 2
    /// The loop length from which a level uses `octave`: 8 slots.
    static let octaveLoop: Int = 8
    /// The link count from which a level uses `swarm`: 3 links.
    static let swarmLinks: Int = 3
    /// The id of the walk level: "pg-walk".
    static let walkID: String = "pg-walk"
    /// The base index of the authored search seeds: 1,000 (recipe i searches derive(derive(S, 1000 + i), k)).
    static let authoredSeedBase: UInt64 = 1_000
    /// The probe seed base: 0x2103 (attempt k of band b, 0-based, is seeded derive(0x2103 ^ (b + 1), k)).
    static let probeSeedBase: UInt64 = 0x2103

    // MARK: Level-free rules (research D2)

    /// The rules values of a garden without a start, id, horizon or budget (a draft, a settled candidate or a level).
    struct GardenSketch: Sendable, Equatable {
        /// The period of every flower, 3 … 12.
        let periods: [Int]
        /// The start phase of every flower, 0 … period − 1.
        let phases: [Int]
        /// The stamina (most lone blooms) of every flower.
        let stamina: [Int]
        /// The source flower of every link, in stored (sorted) order.
        let linkFrom: [Int]
        /// The target flower of every link.
        let linkTo: [Int]
        /// The nudge of every link, 1 … 3.
        let linkNudge: [Int]
        /// The loop length.
        let loop: Int
        /// The hold after the common bloom.
        let hold: Int

        /// This sketch with other phases and/or stamina.
        func with(phases: [Int]? = nil, stamina: [Int]? = nil) -> GardenSketch {
            GardenSketch(periods: periods, phases: phases ?? self.phases, stamina: stamina ?? self.stamina,
                         linkFrom: linkFrom, linkTo: linkTo, linkNudge: linkNudge, loop: loop, hold: hold)
        }
    }

    /// The sketch of `level`: its periods, phases, stamina, links, loop and hold.
    ///
    /// Deterministic. Cost: O(flowers + links).
    static func sketch(of level: PhaseGardenLevel) -> GardenSketch {
        GardenSketch(periods: level.periods, phases: level.phases, stamina: level.stamina, linkFrom: level.linkFrom,
                     linkTo: level.linkTo, linkNudge: level.linkNudge, loop: level.loop, hold: level.hold)
    }

    /// What the target run shows for the idea gate (up to the decided tick): a lone bloom, a cascade bloom.
    struct BloomFacts: Sendable, Equatable {
        /// Some tick bloomed one or more flowers but not all of them.
        let lone: Bool
        /// Some flower bloomed by a pollen push (a cascade).
        let cascade: Bool
    }

    /// The physical judgement of `values` on `sketch` at `horizon`, allocation-light and stopping at the decision:
    /// equal to `PhaseGardenRun.physicalJudge` of any level with these fields and horizon (research D2).
    ///
    /// Range: `values` exactly `loop` values (else `unsynced`). Deterministic. Cost: at most `horizon` ticks of
    /// flowers growth steps and links pushes.
    static func judge(_ sketch: GardenSketch, values: [Int], horizon: Int) -> BloomJudgement {
        run(sketch, values: values, horizon: horizon).judgement
    }

    /// The target-run facts of `values` up to the decided tick (the whole run when undecided).
    ///
    /// Deterministic. Cost: as ``judge(_:values:horizon:)``.
    static func facts(_ sketch: GardenSketch, values: [Int], horizon: Int) -> BloomFacts {
        run(sketch, values: values, horizon: horizon).facts
    }

    /// The counter run behind ``judge(_:values:horizon:)`` and ``facts(_:values:horizon:)`` (the model's `fast.judge`):
    /// per tick every phase + 1, the slot's gust + 1 more, the blooms (phase ≥ period) in flower order, then the
    /// pollen pushes in bloom order over the links in stored order (a flower that reaches its period blooms in the
    /// same tick), the bloomed phases reset to 0; a tick blooming every flower is the sync (unsynced when its hold
    /// cannot end by the horizon), a tick blooming some flowers counts their lone blooms and the lowest flower beyond
    /// its stamina wilts; synced at the end of the hold.
    ///
    /// Deterministic. Cost: as ``judge(_:values:horizon:)``.
    static func run(_ sketch: GardenSketch, values: [Int],
                    horizon: Int) -> (judgement: BloomJudgement, facts: BloomFacts) {
        let count: Int = sketch.periods.count
        guard sketch.loop >= 1, values.count == sketch.loop, sketch.phases.count == count,
              sketch.stamina.count == count else {
            return (.unsynced, BloomFacts(lone: false, cascade: false))
        }
        var phases: [Int] = sketch.phases
        var lone: [Int] = Array(repeating: 0, count: count)
        var bloomed: [Int] = Array(repeating: 0, count: count)
        var has: [Bool] = Array(repeating: false, count: count)
        var sync: Int = -1
        var loneSeen: Bool = false
        var cascadeSeen: Bool = false
        let links: Int = min(sketch.linkFrom.count, sketch.linkTo.count, sketch.linkNudge.count)
        for tick in 0..<max(horizon, 0) {
            for flower in 0..<count { phases[flower] += 1 }
            let gust: Int = values[tick % sketch.loop]
            if gust >= 1 && gust <= count { phases[gust - 1] += 1 }
            var size: Int = 0
            for flower in 0..<count {
                has[flower] = phases[flower] >= sketch.periods[flower]
                if has[flower] {
                    bloomed[size] = flower
                    size += 1
                }
            }
            if links > 0 {
                var next: Int = 0
                while next < size {
                    let source: Int = bloomed[next]
                    next += 1
                    for link in 0..<links where sketch.linkFrom[link] == source {
                        let target: Int = sketch.linkTo[link]
                        if target < 0 || target >= count || has[target] { continue }
                        phases[target] += sketch.linkNudge[link]
                        if phases[target] >= sketch.periods[target] {
                            bloomed[size] = target
                            size += 1
                            has[target] = true
                            cascadeSeen = true
                        }
                    }
                }
            }
            for index in 0..<size { phases[bloomed[index]] = 0 }
            let shown: Int = tick + 1
            if size == count {
                if sync < 0 {
                    sync = shown
                    if shown + sketch.hold > horizon {
                        return (.unsynced, BloomFacts(lone: loneSeen, cascade: cascadeSeen))
                    }
                }
            } else if size > 0 {
                loneSeen = true
                var wilted: Int = -1
                for index in 0..<size {
                    let flower: Int = bloomed[index]
                    lone[flower] += 1
                    if lone[flower] > sketch.stamina[flower] && (wilted < 0 || flower < wilted) { wilted = flower }
                }
                if wilted >= 0 {
                    return (.wilted(tick: shown, flower: wilted), BloomFacts(lone: loneSeen, cascade: cascadeSeen))
                }
            }
            if sync >= 0 && shown == sync + sketch.hold {
                return (.synced(tick: sync), BloomFacts(lone: loneSeen, cascade: cascadeSeen))
            }
        }
        return (.unsynced, BloomFacts(lone: loneSeen, cascade: cascadeSeen))
    }

    /// The bloom ticks 1 … `ticks` of flower `flower` alone (no links) under the loop `values` (the model's
    /// `alone_blooms`): its phase starts at `phase`, grows by 1 per tick and by 1 more in a tick whose slot gusts it
    /// (value `flower` + 1), and a bloom (phase ≥ `period`) resets it to 0. [] for an empty loop or `ticks` ≤ 0.
    ///
    /// Deterministic. Cost: O(ticks).
    static func aloneBlooms(period: Int, phase: Int, flower: Int, values: [Int], ticks: Int) -> [Int] {
        guard !values.isEmpty else { return [] }
        var result: [Int] = []
        var current: Int = phase
        for tick in 0..<max(ticks, 0) {
            current += 1
            if values[tick % values.count] == flower + 1 { current += 1 }
            if current >= period {
                result.append(tick + 1)
                current = 0
            }
        }
        return result
    }

    /// The lone-bloom count of every flower after tick `ticks` of the whole run of `values` (links included, never
    /// stopping at a sync or a wilt; the model's `lone_counts` over `rules.run`): a tick that blooms some but not all
    /// flowers adds one to each of them. `cap` is the stamina the model's counting level carries; the count reads no
    /// stamina, so it does not change the result (kept for the model's form). `values` are normalized (a value outside
    /// 1 … n reads calm; missing slots read calm).
    ///
    /// Deterministic. Cost: O(ticks · (flowers + links)).
    static func loneCounts(_ sketch: GardenSketch, values: [Int], cap: Int, ticks: Int) -> [Int] {
        let count: Int = sketch.periods.count
        var lone: [Int] = Array(repeating: 0, count: count)
        guard sketch.loop >= 1, sketch.phases.count == count else { return lone }
        var gusts: [Int] = Array(repeating: 0, count: sketch.loop)
        for slot in 0..<sketch.loop where slot < values.count && values[slot] >= 1 && values[slot] <= count {
            gusts[slot] = values[slot]
        }
        var phases: [Int] = sketch.phases
        var has: [Bool] = Array(repeating: false, count: count)
        let links: Int = min(sketch.linkFrom.count, sketch.linkTo.count, sketch.linkNudge.count)
        for tick in 0..<max(ticks, 0) {
            for flower in 0..<count { phases[flower] += 1 }
            let gust: Int = gusts[tick % sketch.loop]
            if gust >= 1 { phases[gust - 1] += 1 }
            var bloomed: [Int] = []
            for flower in 0..<count {
                has[flower] = phases[flower] >= sketch.periods[flower]
                if has[flower] { bloomed.append(flower) }
            }
            var next: Int = 0
            while next < bloomed.count {
                let source: Int = bloomed[next]
                next += 1
                for link in 0..<links where sketch.linkFrom[link] == source {
                    let target: Int = sketch.linkTo[link]
                    if target < 0 || target >= count || has[target] { continue }
                    phases[target] += sketch.linkNudge[link]
                    if phases[target] >= sketch.periods[target] {
                        bloomed.append(target)
                        has[target] = true
                    }
                }
            }
            for flower in bloomed { phases[flower] = 0 }
            if bloomed.count < count {
                for flower in bloomed { lone[flower] += 1 }
            }
        }
        return lone
    }

    // MARK: Draft, counter, settle (research D2, D4)

    /// A seeded draft: the sketch (stamina tightened to the draft loop's lone counts at its sync tick + hold), the
    /// draft loop, its sync tick and the pre-locked slots (ascending).
    struct GardenDraft: Sendable, Equatable {
        /// The drafted garden with the draft's tight stamina.
        let sketch: GardenSketch
        /// The draft loop, one value 0 … n per slot.
        let draftLoop: [Int]
        /// The tick at which the draft loop syncs within the cap (the model's `sync0`).
        let syncTick: Int
        /// The pre-locked slots, ascending.
        let prelocked: [Int]
    }

    /// The draft of one attempt in the normative draw order of FR-R03G2103-004 (see the file header): periods, link
    /// count, per link a pair index and a nudge, hold, draft loop, sync tick among the feasible ticks ascending, phase
    /// combination among that tick's syncing combinations in odometer order (the first flower most significant),
    /// pre-lock count and pre-locked slots. "blocked" when no sync tick of the shape's range is feasible (after the
    /// draft loop's draws); "invalidLevel" only for a shape the manifest check refuses (no draw, or more links than
    /// ordered pairs).
    ///
    /// Deterministic: the same shape and generator state give the same result and leave the same state
    /// (n + 1 + 2 · links + 1 + loop + 2 + 1 + pre-locks draws for a full draft). Cost: per sync tick of the shape's
    /// range, n · period alone runs of at most `sync` ticks and one fast judgement (at most `cap` ticks) per
    /// combination of the per-flower options.
    static func draft(_ shape: PhaseGardenBandShape,
                      random: inout SeededRandom) -> Result<GardenDraft, CurriculumRejection> {
        let count: Int = shape.flowers
        let loop: Int = shape.loop
        guard count >= 1, loop >= 1, shape.periods.lowerBound >= 1 else { return .failure(reject("invalidLevel")) }
        // (1) Periods, (2) the link count, (3) per link a pair over the unused ordered pairs and a nudge.
        var periods: [Int] = []
        for _ in 0..<count { periods.append(random.int(shape.periods)) }
        let linkCount: Int = random.int(shape.links)
        var used: Set<Int> = []
        var links: [[Int]] = []
        for _ in 0..<max(0, linkCount) {
            var pairs: [[Int]] = []
            for from in 0..<count {
                for to in 0..<count where from != to && !used.contains(from * count + to) { pairs.append([from, to]) }
            }
            guard !pairs.isEmpty else { return .failure(reject("invalidLevel")) }
            let pair: [Int] = pairs[random.int(0...(pairs.count - 1))]
            used.insert(pair[0] * count + pair[1])
            links.append([pair[0], pair[1], random.int(1...PhaseGardenLevel.maxNudge)])
        }
        links.sort { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
        var linkFrom: [Int] = []
        var linkTo: [Int] = []
        var linkNudge: [Int] = []
        for link in links {
            linkFrom.append(link[0])
            linkTo.append(link[1])
            linkNudge.append(link[2])
        }
        // (4) The hold, (5) the draft loop.
        let hold: Int = random.int(shape.hold)
        var draftLoop: [Int] = []
        for _ in 0..<loop { draftLoop.append(random.int(0...count)) }
        // The feasible sync ticks (no draw).
        let capped: GardenSketch = GardenSketch(
            periods: periods, phases: Array(repeating: 0, count: count),
            stamina: Array(repeating: shape.mostStamina, count: count), linkFrom: linkFrom, linkTo: linkTo,
            linkNudge: linkNudge, loop: loop, hold: hold)
        var feasible: [Int] = []
        var table: [[[Int]]] = []
        for sync in shape.sync {
            let kept: [[Int]] = syncingPhases(capped, draftLoop: draftLoop, sync: sync, shape: shape)
            if !kept.isEmpty {
                feasible.append(sync)
                table.append(kept)
            }
        }
        guard !feasible.isEmpty else { return .failure(reject("blocked")) }
        // (6) The sync tick, (7) the phase combination, (8) the pre-locked slots.
        let kept: [[Int]] = table[random.int(0...(feasible.count - 1))]
        let phases: [Int] = kept[random.int(0...(kept.count - 1))]
        var prelocked: [Int] = []
        let prelocks: Int = random.int(shape.prelocked)
        for _ in 0..<max(0, prelocks) {
            var rest: [Int] = []
            for slot in 0..<loop where !prelocked.contains(slot) { rest.append(slot) }
            guard !rest.isEmpty else { return .failure(reject("invalidLevel")) }
            prelocked.append(rest[random.int(0...(rest.count - 1))])
        }
        prelocked.sort()
        // The draft loop's own sync (a kept combination always syncs; no draw) and the tight stamina.
        let drafted: GardenSketch = capped.with(phases: phases)
        guard case let .synced(syncTick) = judge(drafted, values: draftLoop, horizon: shape.cap) else {
            return .failure(reject("blocked"))
        }
        let stamina: [Int] = loneCounts(drafted, values: draftLoop, cap: shape.mostStamina, ticks: syncTick + hold)
        return .success(GardenDraft(sketch: drafted.with(stamina: stamina), draftLoop: draftLoop, syncTick: syncTick,
                                    prelocked: prelocked))
    }

    /// The phase combinations of a draft that a sync tick `sync` admits (no draw): per flower the phases 0 … period − 1
    /// whose lone blooms (``aloneBlooms(period:phase:flower:values:ticks:)`` through `sync` ticks) end exactly at
    /// `sync` with at most the shape's stamina before it, combined in odometer order (the first flower most
    /// significant, the last fastest) and kept when the fast judgement at the stamina cap syncs the draft loop within
    /// the shape's cap (at any tick). [] when a flower has no option.
    ///
    /// Deterministic. Cost: n · period alone runs of `sync` ticks and one fast judgement per combination.
    static func syncingPhases(_ capped: GardenSketch, draftLoop: [Int], sync: Int,
                              shape: PhaseGardenBandShape) -> [[Int]] {
        let count: Int = capped.periods.count
        var options: [[Int]] = []
        for flower in 0..<count {
            var found: [Int] = []
            for phase in 0..<max(0, capped.periods[flower]) {
                let blooms: [Int] = aloneBlooms(period: capped.periods[flower], phase: phase, flower: flower,
                                                values: draftLoop, ticks: sync)
                if let last = blooms.last, last == sync, blooms.count - 1 <= shape.mostStamina { found.append(phase) }
            }
            if found.isEmpty { return [] }
            options.append(found)
        }
        var kept: [[Int]] = []
        var digits: [Int] = Array(repeating: 0, count: count)
        while true {
            var combination: [Int] = []
            for flower in 0..<count { combination.append(options[flower][digits[flower]]) }
            if case .synced = judge(capped.with(phases: combination), values: draftLoop, horizon: shape.cap) {
                kept.append(combination)
            }
            var position: Int = count - 1
            while position >= 0 {
                digits[position] += 1
                if digits[position] < options[position].count { break }
                digits[position] = 0
                position -= 1
            }
            if position < 0 { break }
        }
        return kept
    }

    /// The counter's answer: the earliest common bloom T_min over every loop of the free slots, the loops syncing
    /// then (odometer order) and the loops judged.
    struct EarliestSync: Sendable, Equatable {
        /// T_min, the earliest sync tick found (below the loop length when the counter stopped early).
        let tick: Int
        /// The loops that sync at T_min, in odometer order (one loop when the counter stopped early).
        let ties: [[Int]]
        /// The loops judged (the model's counter runs).
        let runs: Int
    }

    /// The exact counter (the model's `earliest`): every loop with the pre-locked slots at the draft loop's values and
    /// the free slots ascending in odometer order (the first free slot most significant, values 0 … n), judged with
    /// the draft's stamina at `horizon`, the horizon shrinking to (best sync so far) + hold, so only loops syncing at
    /// or before the best are kept; a new best replaces the ties, an equal one is appended. Stops at once when a loop
    /// syncs below the loop length (the caller rejects `blocked`). Nil when no loop syncs (never for a draft, whose
    /// own loop syncs).
    ///
    /// Deterministic (no draw). Cost: at most (n + 1)^free ≤ 4,096 fast judgements of at most `horizon` ticks.
    static func earliest(_ draft: GardenDraft, horizon: Int) -> EarliestSync? {
        let sketch: GardenSketch = draft.sketch
        let count: Int = sketch.periods.count
        let loop: Int = sketch.loop
        guard loop >= 1, draft.draftLoop.count == loop else { return nil }
        var free: [Int] = []
        for slot in 0..<loop where !draft.prelocked.contains(slot) { free.append(slot) }
        var values: [Int] = draft.draftLoop
        for slot in free { values[slot] = 0 }
        var digits: [Int] = Array(repeating: 0, count: free.count)
        var best: Int = -1
        var ties: [[Int]] = []
        var runs: Int = 0
        while true {
            runs += 1
            let bound: Int = best < 0 ? horizon : best + sketch.hold
            if case let .synced(tick) = judge(sketch, values: values, horizon: bound) {
                if best < 0 || tick < best {
                    best = tick
                    ties = [values]
                    if best < loop { return EarliestSync(tick: best, ties: ties, runs: runs) }
                } else {
                    ties.append(values)
                }
            }
            var position: Int = free.count - 1
            while position >= 0 {
                digits[position] += 1
                if digits[position] <= count {
                    values[free[position]] = digits[position]
                    break
                }
                digits[position] = 0
                values[free[position]] = 0
                position -= 1
            }
            if position < 0 { break }
        }
        return best < 0 ? nil : EarliestSync(tick: best, ties: ties, runs: runs)
    }

    /// A drafted garden after the counter: the stamina tightened to the hidden loop's lone counts, the horizon
    /// T_min + hold, T_min, the hidden loop, the ties that still sync with the tight stamina and the pre-locked slots.
    struct Settled: Sendable, Equatable {
        /// The garden with the tight stamina.
        let sketch: GardenSketch
        /// The horizon, T_min + hold.
        let horizon: Int
        /// T_min, the earliest sync tick of the garden.
        let syncTick: Int
        /// The hidden loop (the target).
        let hidden: [Int]
        /// The loops syncing at T_min with the tight stamina at the horizon, in odometer order.
        let ties: [[Int]]
        /// The pre-locked slots, ascending.
        let prelocked: [Int]
    }

    /// The model's `settle`: "blocked" when the draft loop syncs below the loop length (no counter run); the counter
    /// ``earliest(_:horizon:)`` at the draft's sync tick + hold ("blocked" when some loop syncs below the loop
    /// length); one draw of the hidden loop among the ties; the horizon T_min + hold; every stamina tightened to the
    /// hidden loop's lone counts at the horizon (``loneCounts(_:values:cap:ticks:)`` with the shape's most stamina);
    /// the ties re-filtered by the fast judgement with the tight stamina.
    ///
    /// Deterministic: one draw when the counter succeeds, none otherwise. Cost: the counter plus one count run and
    /// one fast judgement per tie.
    static func settle(_ draft: GardenDraft, shape: PhaseGardenBandShape,
                       random: inout SeededRandom) -> Result<Settled, CurriculumRejection> {
        let loop: Int = draft.sketch.loop
        guard draft.syncTick >= loop else { return .failure(reject("blocked")) }
        guard let counted = earliest(draft, horizon: draft.syncTick + draft.sketch.hold), counted.tick >= loop,
              !counted.ties.isEmpty else { return .failure(reject("blocked")) }
        let hidden: [Int] = counted.ties[random.int(0...(counted.ties.count - 1))]
        let horizon: Int = counted.tick + draft.sketch.hold
        let stamina: [Int] = loneCounts(draft.sketch, values: hidden, cap: shape.mostStamina, ticks: horizon)
        let tight: GardenSketch = draft.sketch.with(stamina: stamina)
        var ties: [[Int]] = []
        for tie in counted.ties {
            if case .synced = judge(tight, values: tie, horizon: horizon) { ties.append(tie) }
        }
        return .success(Settled(sketch: tight, horizon: horizon, syncTick: counted.tick, hidden: hidden, ties: ties,
                                prelocked: draft.prelocked))
    }

    // MARK: Repair (shared CurriculumRepair; research D4)

    /// The locks after the repair rounds (pre-locked slots included, ascending) and the rounds made.
    struct Repaired: Sendable, Equatable {
        /// The locked slots, ascending.
        let locked: [Int]
        /// The repair rounds made, 0 … ``PhaseGardenCompiler/maxRepairs``.
        let rounds: Int
    }

    /// The ties of `settled` that agree with its hidden loop on every slot of `locked`, in odometer order.
    ///
    /// Deterministic. Cost: O(ties · locked).
    static func consistent(_ settled: Settled, locked: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for tie in settled.ties {
            var agrees: Bool = true
            for slot in locked {
                let inside: Bool = slot >= 0 && slot < tie.count && slot < settled.hidden.count
                if !inside || tie[slot] != settled.hidden[slot] {
                    agrees = false
                    break
                }
            }
            if agrees { result.append(tie) }
        }
        return result
    }

    /// One probe: the ties consistent with `locked`; exactly one is `settled`, else `ambiguous(goal: the hidden
    /// loop, solutions: those ties in odometer order)`. Never a failure.
    ///
    /// Deterministic. Cost: O(ties · locked).
    static func probe(_ settled: Settled, locked: [Int]) -> Result<CurriculumProbe, CurriculumRejection> {
        let solutions: [[Int]] = consistent(settled, locked: locked)
        if solutions.count == 1 { return .success(.settled) }
        return .success(.ambiguous(goal: settled.hidden, solutions: solutions))
    }

    /// The lock against `competitor` (the model's repair rule): nil when `locked` already holds `mostLocked` slots or
    /// fewer than 2 slots are free; else, among the free slots where the competitor differs from the hidden loop, the
    /// one whose lock leaves the fewest consistent ties (the lowest slot on a tie), added to `locked` (sorted); nil
    /// when the competitor differs on no free slot.
    ///
    /// Deterministic. Cost: O(loop · ties · locked).
    static func repair(_ settled: Settled, locked: [Int], competitor: [Int], mostLocked: Int) -> [Int]? {
        let loop: Int = settled.sketch.loop
        var free: [Int] = []
        for slot in 0..<loop where !locked.contains(slot) { free.append(slot) }
        guard locked.count < mostLocked, free.count >= 2 else { return nil }
        let solutions: [[Int]] = consistent(settled, locked: locked)
        var best: (left: Int, slot: Int)? = nil
        for slot in free where slot < competitor.count && slot < settled.hidden.count {
            if competitor[slot] == settled.hidden[slot] { continue }
            var left: Int = 0
            for solution in solutions where solution[slot] == settled.hidden[slot] { left += 1 }
            if best == nil || left < (best?.left ?? Int.max) { best = (left: left, slot: slot) }
        }
        guard let chosen = best else { return nil }
        return (locked + [chosen.slot]).sorted()
    }

    /// The locks of `settled` after the shared `CurriculumRepair.repaired` from its pre-locked slots with at most
    /// `maxRounds` rounds (default ``maxRepairs``), ``probe(_:locked:)`` and
    /// ``repair(_:locked:competitor:mostLocked:)`` against `CurriculumDraw.competitor` (the first consistent tie
    /// other than the hidden loop): the helper's order of refusals (rounds spent, no competitor, no repair), each
    /// "ambiguous".
    ///
    /// Deterministic (no draw). Cost: at most `maxRounds` + 1 probes and `maxRounds` repairs.
    static func repaired(_ settled: Settled, mostLocked: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        let found: Result<[Int], CurriculumRejection> = CurriculumRepair.repaired(
            settled.prelocked, maxRounds: maxRounds,
            probe: { (locked: [Int]) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(settled, locked: locked)
            },
            repair: { (locked: [Int], competitor: [Int]) -> [Int]? in
                guard let next = Self.repair(settled, locked: locked, competitor: competitor,
                                             mostLocked: mostLocked) else { return nil }
                rounds += 1
                return next
            })
        switch found {
        case .success(let locked): return .success(Repaired(locked: locked, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    // MARK: Levels, walk and acceptance (research D3, D4)

    /// The level of `settled` with `locked` at the start loop `start`, `id` and `budget`, at the settled horizon.
    ///
    /// Deterministic. Cost: one level validation and one physical judgement of the start.
    /// - Throws: the level's first ``PhaseGardenError`` (`startSolved` when `start` syncs).
    static func build(_ settled: Settled, locked: [Int], start: [Int], id: String,
                      budget: Int) throws(PhaseGardenError) -> PhaseGardenLevel {
        let sketch: GardenSketch = settled.sketch
        return try PhaseGardenLevel(id: id, periods: sketch.periods, phases: sketch.phases, stamina: sketch.stamina,
                                    linkFrom: sketch.linkFrom, linkTo: sketch.linkTo, linkNudge: sketch.linkNudge,
                                    loop: sketch.loop, gusts: start, locked: locked, hold: sketch.hold,
                                    horizon: settled.horizon, budget: budget)
    }

    /// The walk level (research D3): the settled garden with `locked`, the hidden loop as start, id "pg-walk", budget
    /// 40 and horizon T_min + hold − 1, so the hidden loop's hold cannot end and the start is not synced. Its moves and
    /// applied edits equal those at the stored horizon (they read only the loop, the locks and the flower count).
    /// Nil when the level is refused (never for a settled draft: T_min ≥ loop ≥ 2 keeps the horizon in 1 … 120).
    ///
    /// Deterministic. Cost: one level validation and one judgement.
    static func walkLevel(_ settled: Settled, locked: [Int]) -> PhaseGardenLevel? {
        let sketch: GardenSketch = settled.sketch
        do throws(PhaseGardenError) {
            return try PhaseGardenLevel(id: walkID, periods: sketch.periods, phases: sketch.phases,
                                        stamina: sketch.stamina, linkFrom: sketch.linkFrom, linkTo: sketch.linkTo,
                                        linkNudge: sketch.linkNudge, loop: sketch.loop, gusts: settled.hidden,
                                        locked: locked, hold: sketch.hold, horizon: settled.horizon - 1,
                                        budget: Manifest.keyBudget)
        } catch {
            return nil
        }
    }

    /// The walked start: one draw of the walk length in `walk`, then `PuzzleWalk.walk` over the walk level's puzzle
    /// from the hidden loop (one draw per step over the listed edits whose result is not the loop before the last
    /// edit; nil "walk") and `PuzzleReplay.replayed` of those edits (nil "walk"). A refused walk level gives
    /// "invalidLevel" after the length draw (never for a settled draft).
    ///
    /// Deterministic: 1 + steps draws at most. Cost: one level validation and O(steps · 32) edit applications.
    static func started(_ settled: Settled, locked: [Int], walk: ClosedRange<Int>,
                        random: inout SeededRandom) -> Result<[Int], CurriculumRejection> {
        let steps: Int = random.int(walk)
        guard let level = walkLevel(settled, locked: locked) else { return .failure(reject("invalidLevel")) }
        let puzzle: PhaseGardenPuzzle = PhaseGardenPuzzle(level: level)
        let origin: GustLoop = GustLoop(values: settled.hidden)
        guard let moves = PuzzleWalk.walk(puzzle, from: origin, steps: steps, random: &random),
              let reached = PuzzleReplay.replayed(puzzle, moves: moves, from: origin) else {
            return .failure(reject("walk"))
        }
        return .success(reached.values)
    }

    /// The Hamming pre-check before the solve: the number of slots where the level's start and `target` differ (a
    /// slot missing from either counts as different) outside `moves` gives "outOfBand"; nil otherwise.
    ///
    /// Deterministic. Cost: O(loop).
    static func precheck(_ level: PhaseGardenLevel, target: GustLoop, moves: ClosedRange<Int>) -> CurriculumRejection? {
        let start: [Int] = level.gusts
        let values: [Int] = target.values
        var distance: Int = 0
        for slot in 0..<max(start.count, values.count) {
            if slot >= start.count || slot >= values.count {
                distance += 1
            } else if start[slot] != values[slot] {
                distance += 1
            }
        }
        return moves.contains(distance) ? nil : reject("outOfBand")
    }

    /// The acceptance checks of a candidate level in order: the R03-G21-02 solver from the level's start within
    /// ``workBudget`` and the shared `CurriculumAcceptance.accept` (trivial, unsolvable, undecided, uncertified,
    /// ambiguous, targetFails, outOfBand, overBudget, noContrast, unverified) with the largest budget 40 and the replay
    /// `PhaseGardenReplay.verify` on the level rebudgeted to moves + `slack` (the flag kept). The idea and duplicate
    /// checks need the band and the compilation's history and are made by ``finish(_:target:shape:band:seen:)``.
    ///
    /// Range: any checked level; `target` any loop (one other than the solver's target is "targetFails"); `moves` any
    /// range; `slack` any integer (a replay budget outside 1 … 40 does not replay: "unverified"). Deterministic. Cost:
    /// one solve within 500,000 visited nodes (one run of at most 120 ticks per node, certificate at most 65,536
    /// entries), at most 32 judgements for the contrast, one level validation and one replay.
    public static func accept(_ level: PhaseGardenLevel, target: GustLoop, moves: ClosedRange<Int>,
                              slack: Int) -> Result<BloomWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel"; a budget below the search's size gives the shared "undecided").
    static func accept(_ level: PhaseGardenLevel, target: GustLoop, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<BloomWitness, CurriculumRejection> {
        let result: BloomSolverResult
        do throws(BloomSolverError) {
            result = try PhaseGardenSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: BloomWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial:
            witness = nil
            kind = .trivial
        case .unsolvable:
            witness = nil
            kind = .unsolvable
        case .undecided:
            witness = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: BloomWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: Manifest.keyBudget,
            replays: { (found: BloomWitness) -> Bool in
                guard let stored = rebuilt(level, id: level.id, budget: found.moveCount + slack) else { return false }
                return PhaseGardenReplay.verify(stored, witness: found)
            })
    }

    /// The stages after the "pg-key" level (analyze A5), in the model's `finish` order (compiler.py:264-302):
    /// ``precheck(_:target:moves:)`` with the shape's moves ("outOfBand"), ``accept(_:target:moves:slack:budget:)``
    /// with the shape's moves and slack (its verdicts), ``ideas(_:witness:)`` not taught by band `band` ("untaught"),
    /// then the geometry key or the level's fingerprint in `seen` ("duplicate"); the witness when every stage passes.
    ///
    /// Range: `level` the "pg-key" level (id "pg-key", budget 40) of a candidate; any shape, band and seen set.
    /// Deterministic. Cost: one acceptance (see ``accept(_:target:moves:slack:)``), one idea run and one geometry key
    /// (at most 6 images) plus one fingerprint.
    static func finish(_ level: PhaseGardenLevel, target: GustLoop, shape: PhaseGardenBandShape, band: Int,
                       seen: Set<String>) -> Result<BloomWitness, CurriculumRejection> {
        if let refusal = precheck(level, target: target, moves: shape.moves) { return .failure(refusal) }
        let witness: BloomWitness
        switch accept(level, target: target, moves: shape.moves, slack: shape.slack, budget: workBudget) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else { return .failure(reject("untaught")) }
        if seen.contains(geometryKey(level)) || seen.contains(level.fingerprint) {
            return .failure(reject("duplicate"))
        }
        return .success(witness)
    }

    // MARK: Geometry key (research D5; lift L1)

    /// One relabeled image of a level for the geometry key (keys sorted by the canonical encoder).
    struct KeyImage: Encodable, Equatable, Sendable {
        /// Per new flower k: [period, phase, stamina] of old flower relabeling[k].
        let flowers: [[Int]]
        /// [from, to, nudge] per link with both ends mapped, sorted ascending.
        let links: [[Int]]
        /// [slot, mapped gust] per locked slot (0 stays calm, k maps to the new index of flower k − 1 plus 1),
        /// ascending.
        let locked: [[Int]]
        /// The loop length.
        let loop: Int
        /// The hold.
        let hold: Int
        /// The horizon.
        let horizon: Int
    }

    /// The image of `level` under `relabeling` (new flower k is old flower relabeling[k]): flowers, links mapped and
    /// sorted, locked slots with mapped gusts ascending, loop, hold, horizon. Free-slot gusts, budget, id and flag are
    /// not part of it. A `relabeling` that is not an order of 0 ..< n is read as the identity.
    ///
    /// Deterministic. Cost: O(flowers + links log links + locked).
    static func keyImage(_ level: PhaseGardenLevel, relabeling: [Int]) -> KeyImage {
        let count: Int = level.flowerCount
        var order: [Int] = relabeling
        if order.count != count || Set(order) != Set(0..<count) { order = Array(0..<count) }
        var inverse: [Int] = Array(repeating: 0, count: count)
        for (new, old) in order.enumerated() { inverse[old] = new }
        var flowers: [[Int]] = []
        for new in 0..<count {
            let old: Int = order[new]
            flowers.append([level.periods[old], level.phases[old], level.stamina[old]])
        }
        var links: [[Int]] = []
        for link in 0..<level.linkCount {
            links.append([inverse[level.linkFrom[link]], inverse[level.linkTo[link]], level.linkNudge[link]])
        }
        links.sort { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
        var locked: [[Int]] = []
        for slot in level.locked.sorted() {
            let gust: Int = slot >= 0 && slot < level.gusts.count ? level.gusts[slot] : 0
            locked.append([slot, gust >= 1 && gust <= count ? inverse[gust - 1] + 1 : 0])
        }
        return KeyImage(flowers: flowers, links: links, locked: locked, loop: level.loop, hold: level.hold,
                        horizon: level.horizon)
    }

    /// The geometry key of `level` (FR-R03G2103-007): the least `CanonicalJSON` fingerprint over its images under every
    /// flower relabeling (`IndexPermutations.all(count: n)`, 2 or 6 for the catalog's gardens, 24 for 4 flowers).
    /// Levels that differ only by a relabeling of their flowers, the gusts of their free slots, budget, id or flag
    /// share it; another period, phase, stamina, link, locked gust, loop, hold or horizon changes it.
    ///
    /// Range: any checked level. Deterministic (64 lowercase hex characters). Cost: n! images, each one encoding and
    /// one SHA-256.
    public static func geometryKey(_ level: PhaseGardenLevel) -> String {
        var images: [KeyImage] = []
        for relabeling in IndexPermutations.all(count: level.flowerCount) {
            images.append(keyImage(level, relabeling: relabeling))
        }
        if let least = CanonicalJSON.leastFingerprint(images) { return least }
        return CanonicalJSON.fingerprint(keyImage(level, relabeling: Array(0..<level.flowerCount)))
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "pg-key" level (id "pg-key", budget 40; left out when that level is refused, never for a
    /// compiled entry).
    ///
    /// Deterministic. Cost: one geometry key, one level validation and one fingerprint.
    static func seenKeys(of entry: PhaseGardenCurriculumEntry) -> [String] {
        var result: [String] = [geometryKey(entry.level)]
        if let keyed = rebuilt(entry.level, id: Manifest.keyID, budget: Manifest.keyBudget) {
            result.append(keyed.fingerprint)
        }
        return result
    }

    // MARK: Ideas (spec §Ideas; research D11)

    /// The ideas a level uses with its witness (spec §Ideas): `gust` a witness edit to a value ≥ 1, `lock` a locked
    /// slot, `trio` 3 or more flowers, `stamina` a lone bloom in the target run, `pollen` a link, `cascade` a cascade
    /// bloom in the target run, `hold` a hold of 2 or more, `endurance` some stamina of 2 or more, `octave` a loop of 8
    /// or more, `swarm` 3 or more links. The target-run facts are read up to the decided tick of the witness target at
    /// the level's horizon (``facts(_:values:horizon:)``).
    ///
    /// Range: any checked level and any witness. Deterministic. Cost: O(moves) plus one run of at most 120 ticks.
    public static func ideas(_ level: PhaseGardenLevel, witness: BloomWitness) -> Set<PhaseGardenIdea> {
        var result: Set<PhaseGardenIdea> = []
        for move in witness.moves where move.value >= 1 {
            result.insert(.gust)
            break
        }
        if !level.locked.isEmpty { result.insert(.lock) }
        if level.flowerCount >= trioFlowers { result.insert(.trio) }
        let seen: BloomFacts = facts(sketch(of: level), values: witness.target.values, horizon: level.horizon)
        if seen.lone { result.insert(.stamina) }
        if level.linkCount >= 1 { result.insert(.pollen) }
        if seen.cascade { result.insert(.cascade) }
        if level.hold >= holdTicks { result.insert(.hold) }
        if (level.stamina.max() ?? 0) >= enduranceStamina { result.insert(.endurance) }
        if level.loop >= octaveLoop { result.insert(.octave) }
        if level.linkCount >= swarmLinks { result.insert(.swarm) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea`: band 0 `gust`, `lock`; band 1 `trio`, `stamina`;
    /// band 2 `pollen`, `cascade`; band 3 `hold`, `endurance`; band 4 `octave`, `swarm`. Deterministic. Cost: O(1).
    static func introduction(of idea: PhaseGardenIdea) -> Int {
        switch idea {
        case .gust, .lock: 0
        case .trio, .stamina: 1
        case .pollen, .cascade: 2
        case .hold, .endurance: 3
        case .octave, .swarm: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``). Deterministic. Cost: O(ideas).
    static func isTaught(_ ideas: Set<PhaseGardenIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: PhaseGardenIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation (T-R03G2103-019, 028, 032)

    /// One accepted level before ordering: its "pg-key" level (id "pg-key", budget 40, at the walked start), the
    /// shape's slack, the acceptance witness, the repair rounds, the slot (authored position 0 or 1, or filler position
    /// 2 … 19; analyze A1) and the attempt (the accepted attempt, or an authored recipe's search index; analyze A17).
    struct Accepted: Sendable {
        /// The "pg-key" level (the solver reads neither id nor budget, so its witness is the stored level's).
        let level: PhaseGardenLevel
        /// The slack added to the moves for the stored budget.
        let slack: Int
        /// The acceptance witness.
        let witness: BloomWitness
        /// The repair rounds made, 0 … 8.
        let repairs: Int
        /// The authored position 0 or 1, or the filler position 2 … 19.
        let slot: Int
        /// The accepted attempt (0-based), or the authored recipe's search index k.
        let attempt: Int

        /// This value at another slot and attempt.
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(level: level, slack: slack, witness: witness, repairs: repairs, slot: slot, attempt: attempt)
        }
    }

    /// One generation attempt for band `band` (data-model §State transitions): ``draft(_:random:)``,
    /// ``settle(_:shape:random:)``, ``repaired(_:mostLocked:maxRounds:)`` with the shape's most locks,
    /// ``started(_:locked:walk:random:)`` with the shape's walk, a start equal to the hidden loop or a refused
    /// "pg-key" level (id "pg-key", budget 40) "invalidLevel", then ``finish(_:target:shape:band:seen:)``; the
    /// candidate (order = moves, fingerprint of the "pg-key" level, key the geometry key; slot and attempt 0, stamped
    /// by the caller) or the first rejection.
    ///
    /// Deterministic: draws only from `random` (the draft, the hidden loop, the walk length and one draw per walk
    /// step). Cost: one draft, one counter of at most 4,096 fast judgements, at most 9 probes, one walk, one level
    /// validation and one ``finish(_:target:shape:band:seen:)``.
    static func candidate(_ shape: PhaseGardenBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let drafted: GardenDraft
        switch draft(shape, random: &random) {
        case .success(let found): drafted = found
        case .failure(let rejection): return .failure(rejection)
        }
        let settled: Settled
        switch settle(drafted, shape: shape, random: &random) {
        case .success(let found): settled = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(settled, mostLocked: shape.mostLocked) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let start: [Int]
        switch started(settled, locked: fixed.locked, walk: shape.walk, random: &random) {
        case .success(let found): start = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard start != settled.hidden else { return .failure(reject("invalidLevel")) }
        let level: PhaseGardenLevel
        do throws(PhaseGardenError) {
            level = try build(settled, locked: fixed.locked, start: start, id: Manifest.keyID,
                              budget: Manifest.keyBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: BloomWitness
        switch finish(level, target: GustLoop(values: settled.hidden), shape: shape, band: band, seen: seen) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let accepted: Accepted = Accepted(level: level, slack: shape.slack, witness: witness, repairs: fixed.rounds,
                                          slot: 0, attempt: 0)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: level.fingerprint,
                                            key: geometryKey(level)))
    }

    /// Checks authored recipe `index` (i = 2 · band + position; research D11): one ``candidate(_:band:random:seen:)``
    /// of its band's shape at the seed derive(derive(S, 1000 + i), search) with the band's seen set (the authored
    /// levels before it); the recipe's idea must be among the level's ideas and, at position 0, the band's second idea
    /// (the idea of the band's position-1 recipe) absent. Records the key and the "pg-key" fingerprint in `seen`.
    /// Returns the accepted level at slot = its position and attempt = its search index.
    ///
    /// Deterministic. Cost: one candidate.
    /// - Throws: ``PhaseGardenCurriculumError/recipe(index:reason:)`` with the candidate's rejection reason, "idea"
    ///   when the idea rule fails, or "band" for a band outside the manifest (never for a checked manifest).
    @discardableResult
    static func checkAuthored(_ recipe: PhaseGardenRecipe, index: Int, manifest: PhaseGardenCurriculumManifest,
                              seen: inout Set<String>) throws(PhaseGardenCurriculumError) -> Accepted {
        let band: Int = recipe.band
        guard band >= 0, band < manifest.shapes.count, index >= 0 else {
            throw .recipe(index: index, reason: "band")
        }
        let base: UInt64 = SeedDerivation.derive(manifest.seed, index: authoredSeedBase + UInt64(index))
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(base, index: UInt64(max(0, recipe.search))))
        let found: CurriculumCandidate<Accepted>
        switch candidate(manifest.shapes[band], band: band, random: &random, seen: seen) {
        case .success(let accepted): found = accepted
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let used: Set<PhaseGardenIdea> = ideas(found.value.level, witness: found.value.witness)
        guard used.contains(recipe.idea) else { throw .recipe(index: index, reason: "idea") }
        if recipe.position == 0 {
            let second: Int = band * Manifest.authoredPerBand + 1
            if second < manifest.authored.count, used.contains(manifest.authored[second].idea) {
                throw .recipe(index: index, reason: "idea")
            }
        }
        seen.insert(found.key)
        seen.insert(found.fingerprint)
        return found.value.placed(slot: recipe.position, attempt: recipe.search)
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest (no clock, no system random source,
    /// no file input). Cost: the sum of the band compilations (about 9.6 million fast judgements for the standard
    /// manifest) plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``PhaseGardenCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: PhaseGardenCurriculumManifest)
        throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum {
        try compile(manifest, onBand: { (_: Int, _: [String: Int]) -> Void in })
    }

    /// ``compile(_:)`` calling `onBand` with each band's index and rejection counts as the band finishes (the probe
    /// test's progress lines); the result is the same.
    static func compile(_ manifest: PhaseGardenCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculum {
        let joined: (entries: [PhaseGardenCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: PhaseGardenCurriculumError.self,
                band: { (band: Int) throws(PhaseGardenCurriculumError)
                    -> (entries: [PhaseGardenCurriculumEntry], rejections: [String: Int]) in
                    let part: (entries: [PhaseGardenCurriculumEntry], rejections: [String: Int]) =
                        try Self.compileDetailed(manifest, band: band)
                    onBand(band, part.rejections)
                    return part
                },
                key: { (entry: PhaseGardenCurriculumEntry) -> String in
                    Self.geometryKey(entry.level)
                },
                position: { (entry: PhaseGardenCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return PhaseGardenCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                     rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its 18 generated levels sorted by (moves,
    /// "pg-key" fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette
    /// and variety exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on the
    /// manifest and `band` (level seeds derive(seed, 20 · band + position), attempt seeds derive(levelSeed, k),
    /// authored seeds derive(derive(seed, 1000 + i), k)). Cost: at most 18 · attempts (at most 10,000) candidates (see
    /// ``candidate(_:band:random:seen:)``), 2 authored candidates, the final builds and one variety plan.
    /// - Throws: ``PhaseGardenCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest;
    ///   ``PhaseGardenCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2 authored recipes;
    ///   ``PhaseGardenCurriculumError/recipe(index:reason:)`` for an authored recipe that fails its check;
    ///   ``PhaseGardenCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts (no partial catalog).
    public static func compileBand(_ manifest: PhaseGardenCurriculumManifest,
                                   band: Int) throws(PhaseGardenCurriculumError) -> [PhaseGardenCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels. The filler calls the candidate closure for
    /// positions, then attempts, in ascending order and ends a position at its first accepted attempt, so the closure
    /// counts both and stamps every accepted candidate with its slot (2 … 19) and attempt (0-based).
    static func compileDetailed(
        _ manifest: PhaseGardenCurriculumManifest, band: Int
    ) throws(PhaseGardenCurriculumError) -> (entries: [PhaseGardenCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: PhaseGardenBandShape = manifest.shapes[band]
        let authored: Int = Manifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: PhaseGardenCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(PhaseGardenCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, manifest: manifest, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                switch Self.candidate(shape, band: band, random: &random, seen: known) {
                case .success(let found):
                    let stamped: CurriculumCandidate<Accepted> = CurriculumCandidate(
                        value: found.value.placed(slot: slot, attempt: attempt), order: found.order,
                        fingerprint: found.fingerprint, key: found.key)
                    slot += 1
                    attempt = 0
                    return .success(stamped)
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let entries: [PhaseGardenCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "pg-key" fingerprints plus
    /// those of the generated entries of lower slots, ``seenKeys(of:)``), exactly as the band compilation fills it.
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, world, tier, palette and variety of that
    /// index), because its final index depends on the sort of the whole band; ``placed(_:manifest:index:)`` moves it to
    /// the index the stored catalog gives it, after which it equals the stored entry. Range: any checked manifest, any
    /// band and slot (outside refused). Deterministic. Cost: at most the shape's attempts candidates, one final build
    /// and one variety plan.
    /// - Throws: ``PhaseGardenCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest,
    ///   "position" for a slot outside 2 … 19); ``PhaseGardenCurriculumError/exhausted(band:level:rejections:)`` when
    ///   no attempt is accepted, with the slot's global index and own counts;
    ///   ``PhaseGardenCurriculumError/recipe(index:reason:)`` when the final level is refused (never for an accepted
    ///   candidate).
    public static func compileSlot(_ manifest: PhaseGardenCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = Manifest.perBand
        guard slot >= Manifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: PhaseGardenBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: PhaseGardenCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, idea: nil, note: nil,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id pg-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    ///
    /// Deterministic. Cost: one level validation and one variety plan.
    /// - Throws: ``PhaseGardenCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's
    ///   band; ``PhaseGardenCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled
    ///   entry); ``PhaseGardenCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: PhaseGardenCurriculumEntry, manifest: PhaseGardenCurriculumManifest,
                       index: Int) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry {
        let perBand: Int = Manifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let witness: BloomWitness = BloomWitness(
            target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
            solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
            contradictsFlag: entry.level.certifiedImpossible)
        let accepted: Accepted = Accepted(level: entry.level, slack: entry.level.budget - entry.moveCount,
                                          witness: witness, repairs: entry.repairs, slot: entry.slot,
                                          attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, idea: entry.idea,
                              note: entry.note, varieties: varieties(manifest))
    }

    /// The entries of `band` in final order: global indices, ids pg-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety; the first 2 carry their recipe's idea and note.
    ///
    /// Deterministic. Cost: one level validation per entry and one variety plan.
    /// - Throws: as ``entry(_:band:index:accepted:idea:note:varieties:)``.
    static func finalEntries(
        _ manifest: PhaseGardenCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(PhaseGardenCurriculumError) -> [PhaseGardenCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        let authored: Int = Manifest.authoredPerBand
        var entries: [PhaseGardenCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * Manifest.perBand + position
            var recipe: PhaseGardenRecipe? = nil
            let recipeIndex: Int = band * authored + position
            if position < authored, recipeIndex < manifest.authored.count { recipe = manifest.authored[recipeIndex] }
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     idea: recipe?.idea, note: recipe?.note, varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`: the level rebuilt with id
    /// pg-<index + 1> and budget moves + slack, the witness fields, `authored` exactly when `idea` is given (an
    /// authored recipe's entry), palette and variety of `index`.
    ///
    /// Deterministic. Cost: one level validation.
    /// - Throws: ``PhaseGardenCurriculumError/recipe(index:reason:)`` when the final level is refused ("invalidLevel")
    ///   or the witness has no contrast ("noContrast"; never for an accepted witness);
    ///   ``PhaseGardenCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func entry(_ manifest: PhaseGardenCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      idea: PhaseGardenIdea?, note: String?,
                      varieties: [LevelVariety]) throws(PhaseGardenCurriculumError) -> PhaseGardenCurriculumEntry {
        let witness: BloomWitness = accepted.witness
        let id: String = CurriculumText.levelID(prefix: PhaseGardenCurriculum.idPrefix, index: index)
        guard let level = rebuilt(accepted.level, id: id, budget: witness.moveCount + accepted.slack) else {
            throw .recipe(index: index, reason: "invalidLevel")
        }
        guard let contrast = witness.contrast else { throw .recipe(index: index, reason: "noContrast") }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = PhaseGardenCurriculum.world(of: index)
        return PhaseGardenCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: idea != nil, level: level, target: witness.target, moves: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: contrast, idea: idea, note: note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    ///
    /// Deterministic. Cost: O(bands · 20).
    static func varieties(_ manifest: PhaseGardenCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }

    /// `level` with another id and budget (nil when refused); every other field, the `certifiedImpossible` flag
    /// included, kept.
    ///
    /// Deterministic. Cost: one level validation and one judgement of the start.
    static func rebuilt(_ level: PhaseGardenLevel, id: String, budget: Int) -> PhaseGardenLevel? {
        do throws(PhaseGardenError) {
            return try PhaseGardenLevel(
                version: level.version, id: id, periods: level.periods, phases: level.phases, stamina: level.stamina,
                linkFrom: level.linkFrom, linkTo: level.linkTo, linkNudge: level.linkNudge, loop: level.loop,
                gusts: level.gusts, locked: level.locked, hold: level.hold, horizon: level.horizon, budget: budget,
                certifiedImpossible: level.certifiedImpossible)
        } catch {
            return nil
        }
    }

    /// The variety specification of the curriculum (FR-R03G2103-011): scope "r03-g21", palettes dawn, meadow, lilac,
    /// amber and nightbloom; petalGlow 0.8 … 1.2, ghostTrail 0.85 … 1.15, swayPace 0.9 … 1.1.
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g21", palettes: ["dawn", "meadow", "lilac", "amber", "nightbloom"],
                                   ranges: [VarietyRange(name: "petalGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "ghostTrail", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "swayPace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`. Deterministic. Cost: O(1).
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
