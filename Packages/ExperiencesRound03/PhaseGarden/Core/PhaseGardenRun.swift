// PhaseGardenRun — feature R03-G21-01 T-R03G2101-007 (FR-R03G2101-004 … 007, 010, 011; SC-R03G2101-004; spec
// decisions 1 … 8 and the clarifications; research S2 … S4, S6; contract
// specs/r03-g21-01-domain-rules-normalized-action-cont/contracts/phase-garden-core.md). The exact run of a level under
// a gust loop: every slot by the shared `RingTurns.wrapped(_:count:)`, growth, blooms in index order, the same-tick
// pollen cascade, resets and lone counts; the readout per tick, the judgement (synced, wilted, unsynced, impossible),
// its prefix-sound constraint form for `ProductSearch` and `RefutationChecker`, the edit moves, the slot and flower
// ids, the readout hash, the judgement digest (`ReachableDigest`) and short text descriptions. CPU integer truth only;
// the renderer portrays it.
//
// Run (decisions 2 … 4; FR-R03G2101-004): tick 0 holds the start phases, no bloom and lone counts 0. For
// t = 0 … horizon − 1: every phase + 1; the flower named by the gust of slot `RingTurns.wrapped(t, count: loop)` + 1
// more; flowers with phase ≥ period bloom in index order; the cascade takes the blooms in bloom order and, for each,
// its links in stored order whose target has not bloomed this tick add the nudge to the target, which blooms (and joins
// the end of the order) when its phase reaches its period; every bloomed flower resets to 0 (excess growth is lost);
// when fewer than n flowers bloomed, every bloomed flower's lone count + 1. Bounds: 120 ticks of 4 growth steps, at
// most 4 blooms and 12 pushes per tick (each link fires at most once, its source blooming at most once), phases at most
// 11 + 2 + 3 · 3 = 22 within a tick.
//
// Judgement (decisions 5, 6; FR-R03G2101-005, 007): scanning ticks 1 … horizon, the first tick T on which all n
// flowers bloom is the sync; T + hold > horizon gives `unsynced` at once. Before the sync, and at ticks T + 1 … T +
// hold, a lone bloom (in a tick in which not every flower blooms) that brings a flower's lone count above its stamina
// gives `wilted(tick, flower)` (the lowest such index on that tick). At T + hold with no wilt: `synced(T)`. No sync by
// the horizon: `unsynced`. `judge` reports `impossible` on a `certifiedImpossible` level, before the run;
// `physicalJudge` always runs. The readout always covers ticks 0 … horizon, whatever the judgement.
//
// Malformed loops (contract): a missing slot or a value outside 1 … n counts as calm, extra slots are ignored.
// `ticks`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap; the readout hash and
// `describe` read the normalized loop (exactly `loop` values, each 0 … n, 0 where the given loop has no value in
// 1 … n). `moves` and `applied` read the normalized loop too, so on a well-formed loop they read the loop itself.
//
// Moves (FR-R03G2101-010): every free slot in order, each value 0 … n in order, the slot's current value skipped
// (free slots · n edits). `applied` returns nil exactly for an edit not in `moves`: a slot outside 0 ..< loop, a value
// outside 0 … n, a locked slot or the slot's current value.
//
// Constraint form (decision 8; research S4; contract §Constraint form): the variables are the free slots in order,
// each with the domain 0 … n. Locked slots are decided from the start with their stored values; a free slot is
// decided when its variable is in the prefix. A prefix longer than the variables or with a value outside 0 … n
// violates nothing (the search never builds one). With every slot decided, or when t*, the first tick t whose slot
// `RingTurns.wrapped(t, count: loop)` is undecided, is at or after the horizon: the physical judgement; `wilted`
// violates 1, `unsynced` 0, `synced` nothing. Otherwise ticks 1 … t* (the same in every completion) are scanned with
// the real rules: a sync at T ≤ t* with T + hold > horizon violates 0; a wilt at a tick ≤ t* violates 1; a sync whose
// hold ends by t* with no wilt violates nothing; with no sync by t*, t* + 1 + hold > horizon violates 0; anything else
// violates nothing. `firstViolation` reports the smallest, nil when nothing fails, so a full prefix is nil exactly when
// `physicalJudge` is `synced`.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "garden <n> loop <L> hold <h> horizon <H>" + LF + "flowers "
// + per flower "<i>:<period>,<phase>,<stamina>" joined by ";" + LF + "links " + per link "<from>><to>+<nudge>" joined
// by ";" (empty without links) + LF + "gusts " + the normalized loop line + LF + "ticks " + per tick 0 … horizon the
// phases joined by "," + "/" + the bloom list joined by "," + "/" + the lone counts joined by ",", ticks joined by ";"
// + LF + "judgement " + the physical judgement's canonical text + LF. Digest: `ReachableDigest` from the start loop,
// successors the `moves` of each loop applied in order, one line "<line> <judge canonicalText>" + LF per loop; nil
// above 4,096 loops.

import VisualCoreMath
import VisualCoreSimulation

/// What the garden shows at one tick of a run.
///
/// Range: one phase and one lone count per flower; the flowers that bloomed during the step that led to this tick in
/// bloom (cascade) order, each at most once ([] at tick 0). Cost: O(1) per member. Deterministic.
public struct BloomTick: Sendable, Hashable {
    /// The tick, 0 … horizon.
    public let tick: Int
    /// Every flower's phase after the tick's resets (a bloomed flower reads 0).
    public let phases: [Int]
    /// The flowers that bloomed during the step to this tick, in bloom (cascade) order; [] at tick 0.
    public let bloomed: [Int]
    /// Every flower's lone-bloom count after the tick.
    public let lone: [Int]

    /// The tick of `tick`, `phases`, `bloomed` and `lone`, unchecked. Cost: O(1).
    public init(tick: Int, phases: [Int], bloomed: [Int], lone: [Int]) {
        self.tick = tick
        self.phases = phases
        self.bloomed = bloomed
        self.lone = lone
    }
}

/// The verdict on a gust loop: synced at a common-bloom tick, wilted, unsynced, or impossible.
///
/// Cost: O(1). Deterministic.
public enum BloomJudgement: Sendable, Hashable {
    /// Every flower bloomed together first at tick `tick`, and no flower wilted up to and including `tick` + hold.
    case synced(tick: Int)
    /// The first wilt: flower `flower` (the lowest index on that tick) bloomed alone beyond its stamina at `tick`.
    case wilted(tick: Int, flower: Int)
    /// No common bloom by the horizon, or the first one too late for its hold to end by the horizon.
    case unsynced
    /// The level carries `certifiedImpossible`: no loop syncs the garden.
    case impossible

    /// The stable text: "synced:<T>", "wilted:<t>:<flower>", "unsynced" or "impossible" (for example "synced:8" or
    /// "wilted:8:2"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case let .synced(tick):
            return "synced:\(tick)"
        case let .wilted(tick, flower):
            return "wilted:\(tick):\(flower)"
        case .unsynced:
            return "unsynced"
        case .impossible:
            return "impossible"
        }
    }
}

/// The whole run of a gust loop: every tick 0 … horizon and the physical judgement.
///
/// Cost: O(1) per stored member. Deterministic.
public struct BloomReadout: Sendable, Equatable {
    /// Every tick 0 … horizon, always the whole run (also after a wilt or a sync).
    public let ticks: [BloomTick]
    /// The physical judgement (``PhaseGardenRun/physicalJudge(_:_:)``; never `impossible`).
    public let judgement: BloomJudgement

    /// The readout of `ticks` and `judgement`, unchecked. Cost: O(1).
    public init(ticks: [BloomTick], judgement: BloomJudgement) {
        self.ticks = ticks
        self.judgement = judgement
    }
}

/// The exact run and judgement of a Phase Garden level under a gust loop (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum PhaseGardenRun {
    /// The number of constraints of the constraint form: 0 the garden can no longer sync with its hold by the
    /// horizon, 1 a wilt on the part of the run that is already fixed.
    static let constraints: Int = 2

    /// The run: horizon + 1 ticks 0 … horizon with every flower's phase, the bloom list and the lone counts (see the
    /// file header).
    ///
    /// Cost: O(horizon · (flowers + links)), at most 120 ticks of 4 growth steps, 4 blooms and 12 pushes.
    /// Deterministic; never traps.
    public static func ticks(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> [BloomTick] {
        run(level, normalized(level, gusts).values)
    }

    /// The readout: every tick 0 … horizon and the physical judgement.
    ///
    /// Cost: as ``ticks(_:_:)``. Deterministic; never traps.
    public static func readout(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> BloomReadout {
        let timeline: [BloomTick] = ticks(level, gusts)
        return BloomReadout(ticks: timeline, judgement: judgement(level, timeline))
    }

    /// The verdict on `gusts`: ``BloomJudgement/impossible`` on a `certifiedImpossible` level (before the run),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic; never traps.
    public static func judge(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> BloomJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, gusts)
    }

    /// The verdict of the run alone, ignoring `certifiedImpossible`: the first wilt, else the sync at the end of its
    /// hold, else unsynced (see the file header). Never ``BloomJudgement/impossible``.
    ///
    /// Cost: as ``ticks(_:_:)``. Deterministic; never traps.
    public static func physicalJudge(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> BloomJudgement {
        judgement(level, ticks(level, gusts))
    }

    /// The moves the level allows at `gusts`: every free slot in order, each value 0 … n in order, the slot's current
    /// (normalized) value skipped (free slots · n edits, at most 8 · 4 = 32: a
    /// level may leave every slot free).
    ///
    /// Cost: O(loop · (locked + flowers)). Deterministic; never traps.
    public static func moves(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> [GustEdit] {
        let current: [Int] = normalized(level, gusts).values
        var result: [GustEdit] = []
        for slot in level.freeSlots {
            for value in 0...level.flowerCount where value != current[slot] {
                result.append(GustEdit(slot: slot, value: value))
            }
        }
        return result
    }

    /// `gusts` (normalized: exactly `loop` values, 0 where no value in 1 … n is given) with slot `edit.slot` set to
    /// `edit.value`. Nil exactly for an edit not in ``moves(_:_:)``: a slot outside 0 ..< loop, a value outside
    /// 0 … n, a locked slot or the slot's current value.
    ///
    /// Cost: O(loop). Deterministic; never traps.
    public static func applied(_ level: PhaseGardenLevel, _ gusts: GustLoop, _ edit: GustEdit) -> GustLoop? {
        guard edit.slot >= 0, edit.slot < level.loop, edit.value >= 0, edit.value <= level.flowerCount,
              !level.locked.contains(edit.slot) else { return nil }
        var values: [Int] = normalized(level, gusts).values
        guard values[edit.slot] != edit.value else { return nil }
        values[edit.slot] = edit.value
        return GustLoop(values: values)
    }

    /// The number of constraints of the constraint form: 2 (0 the garden can no longer sync with its hold by the
    /// horizon, 1 a wilt on the fixed part of the run). Cost: O(1).
    public static func constraintCount(_ level: PhaseGardenLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable: n + 1 per free slot, free slots in order (six 4s for the certified
    /// fixture).
    ///
    /// Cost: O(loop · locked). Deterministic.
    public static func domainSizes(_ level: PhaseGardenLevel) -> [Int] {
        Array(repeating: level.flowerCount + 1, count: level.freeSlots.count)
    }

    /// The full loop of the value vector `values` (one value per variable of ``domainSizes(_:)``, in order): every
    /// locked slot keeps its stored gust and every free slot takes its value. Nil unless `values` has one entry per
    /// variable, each 0 … n.
    ///
    /// Cost: O(loop · locked). Deterministic.
    public static func gusts(_ level: PhaseGardenLevel, values: [Int]) -> GustLoop? {
        let free: [Int] = level.freeSlots
        guard values.count == free.count else { return nil }
        for value in values where value < 0 || value > level.flowerCount { return nil }
        var result: [Int] = level.gusts
        for position in 0..<free.count { result[free[position]] = values[position] }
        return GustLoop(values: result)
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): 0 the garden can no longer
    /// sync with its hold by the horizon, otherwise 1 a wilt on the fixed part of the run, otherwise nil. On a full
    /// prefix nil exactly when ``physicalJudge(_:_:)`` is `synced` (`certifiedImpossible` ignored). A prefix longer
    /// than the variables or holding a value outside 0 … n violates nothing.
    ///
    /// Cost: one run. Deterministic; never traps.
    public static func firstViolation(_ level: PhaseGardenLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether search prefix `prefix` violates constraint `constraint` (see the file header). False for a constraint
    /// outside 0 ..< 2. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: PhaseGardenLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of slot `slot`: "s<k>" for every slot k in 0 … loop − 1, locked ones included; nil outside the loop.
    /// Cost: O(1). Deterministic.
    public static func slotID(_ level: PhaseGardenLevel, slot: Int) -> String? {
        guard slot >= 0, slot < level.loop else { return nil }
        return "s" + String(slot)
    }

    /// The slot of id `id`, locked slots included: "s" followed by a canonical slot index (ASCII digits only, no sign,
    /// no leading zero, no other character) in 0 … loop − 1; nil for any other text. Exactly the inverse of
    /// ``slotID(_:slot:)``. Cost: O(length of `id`). Deterministic.
    public static func slot(_ level: PhaseGardenLevel, id: String) -> Int? {
        guard id.first == "s" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let slot = CurriculumText.canonicalInteger(digits), slot >= 0, slot < level.loop else { return nil }
        return slot
    }

    /// The id of gust value `value`: "calm" for 0, "f<k>" for value k + 1 with flower k in 0 … n − 1; nil for any
    /// other value. Cost: O(1). Deterministic.
    public static func flowerID(_ level: PhaseGardenLevel, value: Int) -> String? {
        if value == 0 { return "calm" }
        guard value >= 1, value <= level.flowerCount else { return nil }
        return "f" + String(value - 1)
    }

    /// The gust value of id `flowerID`: 0 for "calm", k + 1 for "f" followed by a canonical flower index k (ASCII
    /// digits only, no sign, no leading zero) in 0 … n − 1; nil for any other text (case matters). Exactly the inverse
    /// of ``flowerID(_:value:)``. Cost: O(length of `flowerID`). Deterministic.
    public static func value(_ level: PhaseGardenLevel, flowerID: String) -> Int? {
        if flowerID == "calm" { return 0 }
        guard flowerID.first == "f" else { return nil }
        let digits: Substring = flowerID[flowerID.index(after: flowerID.startIndex)...]
        guard let flower = CurriculumText.canonicalInteger(digits), flower >= 0, flower < level.flowerCount else {
            return nil
        }
        return flower + 1
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// garden's sizes, every flower, every link, the normalized loop, every tick's phases, bloom list and lone counts
    /// and the ``physicalJudge(_:_:)`` canonical text, each on its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> String {
        let normal: GustLoop = normalized(level, gusts)
        let timeline: [BloomTick] = run(level, normal.values)
        var flowers: [String] = []
        for flower in 0..<level.flowerCount {
            flowers.append("\(flower):\(level.periods[flower]),\(level.phases[flower]),\(level.stamina[flower])")
        }
        var links: [String] = []
        for link in 0..<level.linkCount {
            links.append("\(level.linkFrom[link])>\(level.linkTo[link])+\(level.linkNudge[link])")
        }
        var rows: [String] = []
        for shown in timeline {
            let phases: String = CurriculumText.joined(shown.phases)
            let bloomed: String = CurriculumText.joined(shown.bloomed)
            let lone: String = CurriculumText.joined(shown.lone)
            rows.append(phases + "/" + bloomed + "/" + lone)
        }
        var text: String = "garden \(level.flowerCount) loop \(level.loop) hold \(level.hold) "
        text += "horizon \(level.horizon)\n"
        text += "flowers " + flowers.joined(separator: ";") + "\n"
        text += "links " + links.joined(separator: ";") + "\n"
        text += "gusts " + normal.line + "\n"
        text += "ticks " + rows.joined(separator: ";") + "\n"
        text += "judgement " + judgement(level, timeline).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per loop reachable from the start (breadth-first through `ReachableDigest`, successors
    /// the ``moves(_:_:)`` of each loop applied in order): "<line> <judge canonicalText>" + LF. Nil when more than
    /// 4,096 loops are reachable (the certified fixture has exactly 4,096).
    ///
    /// Cost: O(loops · (moves · loop + one run)), at most 4,097 loops. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: PhaseGardenLevel) -> String? {
        ReachableDigest.sha256(from: level.startGusts, limit: PhaseGardenLevel.digestLimit, line: { gusts in
            gusts.line + " " + judge(level, gusts).canonicalText + "\n"
        }, successors: { gusts in
            var next: [GustLoop] = []
            for edit in moves(level, gusts) {
                if let successor = applied(level, gusts, edit) { next.append(successor) }
            }
            return next
        })
    }

    /// A short text of flower `flower` at `gusts`, readable without colour: "flower f<i>: cycle <p> ticks, start phase
    /// <ph>, stamina <s> lone blooms" + "; pollen to f<j> +<nudge>, …" or "; no pollen link" + "; gusted in slots
    /// s<k>, …" (the slots of the normalized loop holding i + 1) or "; gusted in no slot". "" for an index outside the
    /// flowers.
    ///
    /// Cost: O(links + loop). Deterministic; never traps.
    public static func describe(_ level: PhaseGardenLevel, _ gusts: GustLoop, flower: Int) -> String {
        guard flower >= 0, flower < level.flowerCount else { return "" }
        let normal: [Int] = normalized(level, gusts).values
        var text: String = "flower f\(flower): cycle \(level.periods[flower]) ticks, start phase "
        text += "\(level.phases[flower]), stamina \(level.stamina[flower]) lone blooms"
        var targets: [String] = []
        for link in 0..<level.linkCount where level.linkFrom[link] == flower {
            targets.append("f\(level.linkTo[link]) +\(level.linkNudge[link])")
        }
        text += targets.isEmpty ? "; no pollen link" : "; pollen to " + targets.joined(separator: ", ")
        var slots: [String] = []
        for slot in 0..<level.loop where normal[slot] == flower + 1 { slots.append("s\(slot)") }
        text += slots.isEmpty ? "; gusted in no slot" : "; gusted in slots " + slots.joined(separator: ", ")
        return text
    }

    /// A short text of tick `tick` of the run of `gusts`, readable without colour: "tick <t>: phases f0 <p>, f1 <p>, …"
    /// + "; no bloom" or "; bloomed f<i>, … in that order, shared by every flower" / "…, alone" + "; lone blooms f0
    /// <count> of <stamina>, …". "" for a tick outside 0 … horizon.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic; never traps.
    public static func describe(_ level: PhaseGardenLevel, _ gusts: GustLoop, tick: Int) -> String {
        guard tick >= 0, tick <= level.horizon else { return "" }
        let shown: BloomTick = ticks(level, gusts)[tick]
        var phases: [String] = []
        for flower in 0..<level.flowerCount { phases.append("f\(flower) \(shown.phases[flower])") }
        var text: String = "tick \(tick): phases " + phases.joined(separator: ", ")
        if shown.bloomed.isEmpty {
            text += "; no bloom"
        } else {
            var names: [String] = []
            for flower in shown.bloomed { names.append("f\(flower)") }
            let shared: Bool = shown.bloomed.count == level.flowerCount
            text += "; bloomed " + names.joined(separator: ", ") + " in that order, "
            text += shared ? "shared by every flower" : "alone"
        }
        var counts: [String] = []
        for flower in 0..<level.flowerCount {
            counts.append("f\(flower) \(shown.lone[flower]) of \(level.stamina[flower])")
        }
        return text + "; lone blooms " + counts.joined(separator: ", ")
    }

    // MARK: Helpers

    /// `gusts` with exactly `loop` values: the given value of each slot when it lies in 1 … n, 0 (calm) otherwise
    /// (missing slots calm, extra ones dropped).
    static func normalized(_ level: PhaseGardenLevel, _ gusts: GustLoop) -> GustLoop {
        let flowers: Int = level.flowerCount
        var values: [Int] = []
        for slot in 0..<max(level.loop, 0) {
            let value: Int = slot < gusts.values.count ? gusts.values[slot] : 0
            values.append(value >= 1 && value <= flowers ? value : 0)
        }
        return GustLoop(values: values)
    }

    /// The run of the normalized loop values `values` (exactly `loop` values, each 0 … n): ticks 0 … horizon.
    static func run(_ level: PhaseGardenLevel, _ values: [Int]) -> [BloomTick] {
        let count: Int = level.flowerCount
        var phases: [Int] = level.phases
        var lone: [Int] = Array(repeating: 0, count: count)
        var result: [BloomTick] = [BloomTick(tick: 0, phases: phases, bloomed: [], lone: lone)]
        guard level.horizon >= 1, level.loop >= 1, values.count == level.loop else { return result }
        for tick in 0..<level.horizon {
            for flower in 0..<count { phases[flower] += 1 }
            let gust: Int = values[RingTurns.wrapped(tick, count: level.loop)]
            if gust >= 1, gust <= count { phases[gust - 1] += 1 }
            var bloomed: [Int] = []
            var hasBloomed: [Bool] = Array(repeating: false, count: count)
            for flower in 0..<count where phases[flower] >= level.periods[flower] {
                bloomed.append(flower)
                hasBloomed[flower] = true
            }
            var next: Int = 0
            while next < bloomed.count {
                let source: Int = bloomed[next]
                next += 1
                for link in 0..<level.linkCount where level.linkFrom[link] == source {
                    let target: Int = level.linkTo[link]
                    guard !hasBloomed[target] else { continue }
                    phases[target] += level.linkNudge[link]
                    if phases[target] >= level.periods[target] {
                        bloomed.append(target)
                        hasBloomed[target] = true
                    }
                }
            }
            for flower in bloomed { phases[flower] = 0 }
            if bloomed.count < count {
                for flower in bloomed { lone[flower] += 1 }
            }
            result.append(BloomTick(tick: tick + 1, phases: phases, bloomed: bloomed, lone: lone))
        }
        return result
    }

    /// Where a scan of ticks 1 … some last tick ends: a decided judgement, or still open with the sync tick seen so
    /// far (nil when none).
    enum Scan {
        /// The judgement is decided within the scanned ticks.
        case decided(BloomJudgement)
        /// Nothing decided yet; the sync tick, when one was seen whose hold has not ended.
        case open(sync: Int?)
    }

    /// The judgement rules over ticks 1 … `last` of `run` (`last` clamped to the run): the first common bloom T is the
    /// sync (T + hold > horizon decides `unsynced`), a lone bloom beyond stamina before the sync or in its hold decides
    /// `wilted` (lowest index), T + hold with no wilt decides `synced(T)`.
    static func scan(_ level: PhaseGardenLevel, _ run: [BloomTick], through last: Int) -> Scan {
        let count: Int = level.flowerCount
        let end: Int = min(last, run.count - 1)
        var sync: Int? = nil
        guard end >= 1 else { return .open(sync: nil) }
        for tick in 1...end {
            let shown: BloomTick = run[tick]
            if shown.bloomed.count == count {
                if sync == nil {
                    sync = tick
                    if tick + level.hold > level.horizon { return .decided(.unsynced) }
                }
            } else {
                var wilted: Int? = nil
                for flower in shown.bloomed where shown.lone[flower] > level.stamina[flower] {
                    if wilted == nil || flower < (wilted ?? 0) { wilted = flower }
                }
                if let flower = wilted { return .decided(.wilted(tick: tick, flower: flower)) }
            }
            if let synced = sync, tick == synced + level.hold { return .decided(.synced(tick: synced)) }
        }
        return .open(sync: sync)
    }

    /// The physical judgement of a whole run (ticks 1 … horizon): undecided at the horizon means no sync, `unsynced`.
    static func judgement(_ level: PhaseGardenLevel, _ run: [BloomTick]) -> BloomJudgement {
        if case let .decided(judgement) = scan(level, run, through: level.horizon) { return judgement }
        return .unsynced
    }

    /// The two constraint flags (the garden can no longer sync with its hold by the horizon; a wilt on the fixed part
    /// of the run) at search prefix `prefix`.
    private static func violations(_ level: PhaseGardenLevel, prefix: [Int]) -> [Bool] {
        let free: [Int] = level.freeSlots
        guard prefix.count <= free.count else { return [false, false] }
        for value in prefix where value < 0 || value > level.flowerCount { return [false, false] }
        var values: [Int] = level.gusts
        var decided: [Bool] = Array(repeating: true, count: level.loop)
        for position in 0..<free.count {
            let slot: Int = free[position]
            if position < prefix.count {
                values[slot] = prefix[position]
            } else {
                values[slot] = 0
                decided[slot] = false
            }
        }
        let timeline: [BloomTick] = run(level, values)
        var firstOpen: Int? = nil
        for tick in 0..<min(level.loop, level.horizon) where firstOpen == nil {
            if !decided[RingTurns.wrapped(tick, count: level.loop)] { firstOpen = tick }
        }
        guard let open = firstOpen else { return flags(judgement(level, timeline)) }
        switch scan(level, timeline, through: open) {
        case let .decided(judgement):
            return flags(judgement)
        case let .open(sync):
            let late: Bool = sync == nil && open + 1 + level.hold > level.horizon
            return [late, false]
        }
    }

    /// The constraint flags of a decided judgement: `unsynced` violates 0, `wilted` violates 1, the others nothing.
    private static func flags(_ judgement: BloomJudgement) -> [Bool] {
        switch judgement {
        case .unsynced:
            return [true, false]
        case .wilted:
            return [false, true]
        case .synced, .impossible:
            return [false, false]
        }
    }
}
