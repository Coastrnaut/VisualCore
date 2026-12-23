// PendulumTimeglassRun — feature R03-G19-01 T-R03G1901-010 (FR-R03G1901-004 … 007, 010, 011; SC-R03G1901-004;
// spec decisions 1 … 7; research S2 … S4, S6; contract
// specs/r03-g19-01-domain-rules-normalized-action-cont/contracts/pendulum-timeglass-core.md). The exact run of a level
// under a hold schedule: every step one shared `ShuttleStep.stepped()`, every slot by the shared
// `RingTurns.wrapped(_:count:)` (through ``TimeglassSchedule/isHeld(_:atTick:loop:)``), every contact the shared
// `BodyContact.first(previous:current:)`; the readout per tick, the judgement (synced, contact, unsynced, impossible),
// its prefix-sound constraint form for `ProductSearch` and `RefutationChecker`, the toggle moves, the pendulum ids, the
// readout hash, the judgement digest (`ReachableDigest`) and short text descriptions. CPU integer truth only; the
// renderer portrays it.
//
// Run (decisions 1, 2; FR-R03G1901-004): positions[0] is pivot + start offset of every pendulum; for t = 0 … horizon −
// 1 every pendulum not held in slot t mod loop takes one `ShuttleStep.stepped()` (a held bob keeps offset and
// direction), and positions[t + 1] is pivot + offset. Judgement (decisions 3, 4; FR-R03G1901-005, 007): scanning t = 0
// … horizon, first `BodyContact.first(previous: positions[t − 1] (nil at 0), current: positions[t])` (a shared
// position, or a swap between t − 1 and t) gives `contact(t, first, second)`; otherwise, when first ≤ t ≤ last of the
// window and every bob stands on its mark, `synced(t)`; neither by the horizon gives `unsynced`. `judge` reports
// `impossible` on a `certifiedImpossible` level, before the run; `physicalJudge` always runs.
//
// Malformed schedules (contract): a schedule with fewer slots than the loop reads the missing slots as empty, extra
// slots are ignored and pendulum indices outside 0 ..< n are ignored. `positions`, `readout`, `judge`,
// `physicalJudge`, `readoutHash` and `describe` never trap; the readout hash and `describe(pendulum:)` read the
// normalized schedule (exactly `loop` slots, each the sorted, distinct pendulums of 0 ..< n it lists). `moves` lists
// nothing for a schedule whose slot count differs from the loop, and `applied` refuses every toggle there.
//
// Moves (FR-R03G1901-010): every free pendulum in index order, each slot 0 ..< loop in order. `applied` returns nil for
// any toggle not in `moves(level, schedule)` (an unknown pendulum, a bad slot, a locked pendulum).
//
// Constraint form (decision 7; research S4): the variables are, per free pendulum in index order, per slot
// 0 ..< loop, 1 when the pendulum is held in that slot (domain 2). A free pendulum is decided once all its loop values
// are in the prefix and each is 0 or 1; locked pendulums are decided from the start with their start holds; entries
// past the variables are ignored. The run of the decided pendulums uses only their own holds. Constraint 0: a decided
// pendulum stands on its mark at no tick of the window; 1: scanning ticks 0 … horizon, a contact among the decided
// pendulums (`BodyContact.first` over their positions) comes before any window tick at which every decided pendulum
// stands on its mark, or no such tick exists. `firstViolation` reports the smallest, nil when nothing decided fails,
// so a full prefix is nil exactly when `physicalJudge` is `synced`.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "line <width> loop <L> horizon <H> window <a>,<b>" + LF +
// "pendulums " + per pendulum "<k>:<pivot>,<A>,<offset>,<direction>m<mark>" (+ "l" when locked) joined by ";" + LF +
// "holds " + the normalized schedule line + LF + "ticks " + per tick 0 … horizon the positions joined by ",", ticks
// joined by ";" + LF + "judgement " + the physical judgement's canonical text + LF. Digest: `ReachableDigest` from the
// start schedule, successors the `moves` of each schedule applied in order, one line "<line> <judge canonicalText>" +
// LF per schedule; nil above 4,096 schedules.

import VisualCoreMath
import VisualCoreSimulation

/// What the line shows at one tick of a run.
///
/// Range: one position (0 … width − 1 for a checked level) and one held flag per pendulum. Cost: O(1) per member.
/// Deterministic.
public struct TimeglassTick: Sendable, Hashable {
    /// The tick, 0 … horizon.
    public let tick: Int
    /// The position pivot + offset of every pendulum's bob, in pendulum order.
    public let positions: [Int]
    /// Whether each pendulum was held during the step that led to this tick (all false at tick 0).
    public let held: [Bool]
    /// The first contact at this tick: `BodyContact.first(previous:current:)` of the previous tick's positions (nil at
    /// tick 0) and these; nil when no pair touches.
    public let contact: BodyContact?

    /// The tick of `tick`, `positions`, `held` and `contact`, unchecked. Cost: O(1).
    public init(tick: Int, positions: [Int], held: [Bool], contact: BodyContact?) {
        self.tick = tick
        self.positions = positions
        self.held = held
        self.contact = contact
    }
}

/// The verdict on a schedule: synchronized at a tick, the first contact, unsynchronized, or impossible.
///
/// Cost: O(1). Deterministic.
public enum TimeglassJudgement: Sendable, Hashable {
    /// Every bob stands on its mark at tick `tick` inside the window, with no contact at or before it.
    case synced(tick: Int)
    /// The first contact: bobs `first` < `second` share a position at tick `tick` or swapped between `tick` − 1 and
    /// `tick`.
    case contact(tick: Int, first: Int, second: Int)
    /// No contact and no synchronized window tick by the horizon.
    case unsynced
    /// The level carries `certifiedImpossible`: no schedule synchronizes it.
    case impossible

    /// The stable text: "synced:<t>", "contact:<t>:<i>,<j>", "unsynced" or "impossible" (for example "synced:11" or
    /// "contact:6:0,1"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case let .synced(tick):
            return "synced:\(tick)"
        case let .contact(tick, first, second):
            return "contact:\(tick):\(first),\(second)"
        case .unsynced:
            return "unsynced"
        case .impossible:
            return "impossible"
        }
    }
}

/// The whole run of a schedule: every tick 0 … horizon and the physical judgement.
///
/// Cost: O(1) per stored member. Deterministic.
public struct TimeglassReadout: Sendable, Equatable {
    /// Every tick 0 … horizon, always the whole run (also after a contact).
    public let ticks: [TimeglassTick]
    /// The physical judgement (``PendulumTimeglassRun/physicalJudge(_:_:)``; never `impossible`).
    public let judgement: TimeglassJudgement

    /// The readout of `ticks` and `judgement`, unchecked. Cost: O(1).
    public init(ticks: [TimeglassTick], judgement: TimeglassJudgement) {
        self.ticks = ticks
        self.judgement = judgement
    }
}

/// The exact run and judgement of a Pendulum Timeglass level under a hold schedule (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum PendulumTimeglassRun {
    /// The number of constraints of the constraint form: 0 a decided pendulum never on its mark in the window, 1 a
    /// contact before the decided pendulums align (or no alignment).
    static let constraints: Int = 2

    /// Every bob's position at every tick 0 … horizon: horizon + 1 rows of one position per pendulum (see the file
    /// header; one `ShuttleStep.stepped()` per unheld pendulum per step).
    ///
    /// Cost: O(horizon · pendulums · slot length), at most 480 shuttle steps. Deterministic; never traps.
    public static func positions(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> [[Int]] {
        run(level, schedule).positions
    }

    /// The readout: every tick 0 … horizon with its positions, held flags and first contact, and the physical
    /// judgement.
    ///
    /// Cost: O(horizon · pendulums²), at most 480 shuttle steps and 726 pair tests. Deterministic; never traps.
    public static func readout(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> TimeglassReadout {
        let walked: (positions: [[Int]], held: [[Bool]]) = run(level, schedule)
        var ticks: [TimeglassTick] = []
        for tick in 0..<walked.positions.count {
            let previous: [Int]? = tick > 0 ? walked.positions[tick - 1] : nil
            let contact: BodyContact? = BodyContact.first(previous: previous, current: walked.positions[tick])
            ticks.append(TimeglassTick(tick: tick, positions: walked.positions[tick], held: walked.held[tick],
                                       contact: contact))
        }
        return TimeglassReadout(ticks: ticks, judgement: scan(level, walked.positions))
    }

    /// The verdict on `schedule`: ``TimeglassJudgement/impossible`` on a `certifiedImpossible` level (before the run),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic; never traps.
    public static func judge(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> TimeglassJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, schedule)
    }

    /// The verdict of the run alone, ignoring `certifiedImpossible`: the first contact, else the first synchronized
    /// window tick, else unsynced (see the file header). Never ``TimeglassJudgement/impossible``.
    ///
    /// Cost: O(horizon · pendulums²), at most 480 shuttle steps and 726 pair tests. Deterministic; never traps.
    public static func physicalJudge(_ level: PendulumTimeglassLevel,
                                     _ schedule: TimeglassSchedule) -> TimeglassJudgement {
        scan(level, run(level, schedule).positions)
    }

    /// The moves the level allows at `schedule`: every free pendulum in index order, each slot 0 ..< loop in order
    /// (free pendulums · loop toggles, at most 4 · 8 = 32); none for a schedule whose slot count differs from the loop.
    ///
    /// Cost: O(pendulums · (locked + loop)). Deterministic; never traps.
    public static func moves(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> [TimeglassToggle] {
        guard schedule.holds.count == level.loop else { return [] }
        var result: [TimeglassToggle] = []
        for pendulum in level.freePendulums {
            for slot in 0..<level.loop { result.append(TimeglassToggle(pendulum: pendulum, slot: slot)) }
        }
        return result
    }

    /// `schedule` after `toggle`: the pendulum added to the slot's holds when absent, removed when present, the list
    /// kept sorted. Nil for any toggle not in ``moves(_:_:)`` of `schedule`: an unknown pendulum, a slot outside
    /// 0 ..< loop, a locked pendulum or a schedule whose slot count differs from the loop.
    ///
    /// Cost: as ``moves(_:_:)`` plus O(slot length · log). Deterministic; never traps.
    public static func applied(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule,
                               _ toggle: TimeglassToggle) -> TimeglassSchedule? {
        guard moves(level, schedule).contains(toggle) else { return nil }
        var holds: [[Int]] = schedule.holds
        let current: [Int] = holds[toggle.slot]
        if current.contains(toggle.pendulum) {
            holds[toggle.slot] = current.filter { $0 != toggle.pendulum }
        } else {
            holds[toggle.slot] = (current + [toggle.pendulum]).sorted()
        }
        return TimeglassSchedule(holds: holds)
    }

    /// The number of constraints of the constraint form: 2 (0 a decided pendulum never on its mark in the window, 1 a
    /// contact before the decided pendulums align). Cost: O(1).
    public static func constraintCount(_ level: PendulumTimeglassLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable: 2 per free pendulum per slot, free pendulums in index order, slots
    /// 0 ..< loop (twelve 2s for the certified fixture).
    ///
    /// Cost: O(pendulums · (locked + loop)). Deterministic.
    public static func domainSizes(_ level: PendulumTimeglassLevel) -> [Int] {
        Array(repeating: 2, count: level.freePendulums.count * level.loop)
    }

    /// The full schedule of the value vector `values` (one value per variable of ``domainSizes(_:)``, in order): every
    /// slot holds the locked pendulums of its start holds and each free pendulum whose value for that slot is 1,
    /// sorted. Nil unless `values` has one entry per variable, each 0 or 1.
    ///
    /// Cost: O(pendulums · loop). Deterministic.
    public static func schedule(_ level: PendulumTimeglassLevel, values: [Int]) -> TimeglassSchedule? {
        let sizes: [Int] = domainSizes(level)
        guard values.count == sizes.count else { return nil }
        for value in values where value != 0 && value != 1 { return nil }
        return decode(level, prefix: values).schedule
    }

    /// The smallest constraint the decided pendulums violate at search prefix `prefix` (see the file header): 0 a
    /// decided pendulum never on its mark in the window, otherwise 1 a contact among the decided pendulums before
    /// they align in the window (or no alignment), otherwise nil. On a full prefix nil exactly when
    /// ``physicalJudge(_:_:)`` is `synced` (`certifiedImpossible` ignored).
    ///
    /// Cost: one run plus O(horizon · decided²). Deterministic; never traps.
    public static func firstViolation(_ level: PendulumTimeglassLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether the decided pendulums at search prefix `prefix` violate constraint `constraint` (see the file header).
    /// False for a constraint outside 0 ..< 2. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: PendulumTimeglassLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of pendulum `pendulum`: "p<k>" for every pendulum k in 0 … n − 1, locked ones included; nil outside the
    /// pendulums. Cost: O(1). Deterministic.
    public static func pendulumID(_ level: PendulumTimeglassLevel, pendulum: Int) -> String? {
        guard pendulum >= 0, pendulum < level.pendulumCount else { return nil }
        return "p" + String(pendulum)
    }

    /// The pendulum of id `id`: "p" followed by a canonical pendulum index (no sign, no leading zero, no other
    /// character) in 0 … n − 1; nil for any other text. Exactly the inverse of ``pendulumID(_:pendulum:)``.
    /// Cost: O(length of `id`). Deterministic.
    public static func pendulum(_ level: PendulumTimeglassLevel, id: String) -> Int? {
        guard id.first == "p" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let pendulum = CurriculumText.canonicalInteger(digits), pendulum >= 0,
              pendulum < level.pendulumCount else { return nil }
        return pendulum
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// line, every pendulum, the normalized holds, every tick's positions and the ``physicalJudge(_:_:)`` canonical
    /// text, each on its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> String {
        let normal: TimeglassSchedule = normalized(level, schedule)
        let walked: [[Int]] = run(level, normal).positions
        var pendulums: [String] = []
        for k in 0..<level.pendulumCount {
            var part: String = "\(k):\(level.pivots[k]),\(level.amplitudes[k]),\(level.offsets[k]),"
            part += "\(level.directions[k])m\(level.marks[k])"
            if level.locked.contains(k) { part += "l" }
            pendulums.append(part)
        }
        var ticks: [String] = []
        for row in walked { ticks.append(CurriculumText.joined(row)) }
        let window: String = CurriculumText.joined(level.window)
        var text: String = "line \(level.width) loop \(level.loop) horizon \(level.horizon) window " + window + "\n"
        text += "pendulums " + pendulums.joined(separator: ";") + "\n"
        text += "holds " + normal.line + "\n"
        text += "ticks " + ticks.joined(separator: ";") + "\n"
        text += "judgement " + scan(level, walked).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per schedule reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``moves(_:_:)`` of each schedule applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// more than 4,096 schedules are reachable (the certified fixture has exactly 4,096).
    ///
    /// Cost: O(schedules · (moves · loop + one run)), at most 4,097 schedules. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: PendulumTimeglassLevel) -> String? {
        ReachableDigest.sha256(from: level.startSchedule, limit: PendulumTimeglassLevel.digestLimit,
                               line: { schedule in
            schedule.line + " " + judge(level, schedule).canonicalText + "\n"
        }, successors: { schedule in
            var next: [TimeglassSchedule] = []
            for toggle in moves(level, schedule) {
                if let successor = applied(level, schedule, toggle) { next.append(successor) }
            }
            return next
        })
    }

    /// A short text of pendulum `pendulum` at `schedule`, readable without colour: "pendulum p<k>: pivot <p>,
    /// amplitude <A>, mark <m>, " + "free" or "locked" + "; held in slots <s>, <s>" (the slots of the normalized
    /// schedule that hold it) or "; held in no slot". "" for an index outside the pendulums.
    ///
    /// Cost: O(loop · pendulums). Deterministic; never traps.
    public static func describe(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule,
                                pendulum: Int) -> String {
        guard pendulum >= 0, pendulum < level.pendulumCount else { return "" }
        let normal: TimeglassSchedule = normalized(level, schedule)
        var slots: [String] = []
        for slot in 0..<normal.holds.count where normal.holds[slot].contains(pendulum) { slots.append(String(slot)) }
        let head: String = "pendulum p\(pendulum): pivot \(level.pivots[pendulum]), "
        let body: String = "amplitude \(level.amplitudes[pendulum]), mark \(level.marks[pendulum]), "
        let state: String = level.locked.contains(pendulum) ? "locked" : "free"
        let holds: String = slots.isEmpty ? "; held in no slot" : "; held in slots " + slots.joined(separator: ", ")
        return head + body + state + holds
    }

    /// A short text of tick `tick` of the run of `schedule`, readable without colour: "tick <t>: " + per pendulum
    /// "p<k> at <x> (mark <m>)" + ", held" when it was held during the step to this tick + ", on mark" when it stands
    /// on its mark, joined by "; ", then "; no contact", "; contact: p<i> and p<j> share position <x>" or "; contact:
    /// p<i> and p<j> swap places between ticks <t − 1> and <t>". "" for a tick outside 0 … horizon.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic; never traps.
    public static func describe(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule, tick: Int) -> String {
        guard tick >= 0, tick <= level.horizon else { return "" }
        let shown: TimeglassTick = readout(level, schedule).ticks[tick]
        var parts: [String] = []
        for k in 0..<shown.positions.count {
            let position: Int = shown.positions[k]
            var part: String = "p\(k) at \(position) (mark \(level.marks[k]))"
            if shown.held[k] { part += ", held" }
            if position == level.marks[k] { part += ", on mark" }
            parts.append(part)
        }
        var contact: String = "no contact"
        if let touch = shown.contact {
            let pair: String = "contact: p\(touch.first) and p\(touch.second)"
            if touch.swapped {
                contact = pair + " swap places between ticks \(tick - 1) and \(tick)"
            } else {
                contact = pair + " share position \(shown.positions[touch.first])"
            }
        }
        return "tick \(tick): " + parts.joined(separator: "; ") + "; " + contact
    }

    // MARK: Helpers

    /// The run of `schedule`: every pendulum's position per tick 0 … horizon and, per tick, whether each pendulum was
    /// held during the step that led to it (all false at tick 0). A pendulum without a shuttle (never on a checked
    /// level) stays at pivot + start offset.
    static func run(_ level: PendulumTimeglassLevel,
                    _ schedule: TimeglassSchedule) -> (positions: [[Int]], held: [[Bool]]) {
        let count: Int = level.pendulumCount
        var shuttles: [ShuttleStep?] = []
        var row: [Int] = []
        for k in 0..<count {
            let shuttle: ShuttleStep? = level.startShuttle(k)
            shuttles.append(shuttle)
            row.append(level.pivots[k] + (shuttle?.offset ?? level.offsets[k]))
        }
        var positions: [[Int]] = [row]
        var held: [[Bool]] = [Array(repeating: false, count: count)]
        guard level.horizon >= 1 else { return (positions, held) }
        for tick in 0..<level.horizon {
            var flags: [Bool] = []
            for k in 0..<count {
                let still: Bool = schedule.isHeld(k, atTick: tick, loop: level.loop)
                flags.append(still)
                if !still, let shuttle = shuttles[k] {
                    let next: ShuttleStep = shuttle.stepped()
                    shuttles[k] = next
                    row[k] = level.pivots[k] + next.offset
                }
            }
            positions.append(row)
            held.append(flags)
        }
        return (positions, held)
    }

    /// The judgement of a run's positions (rows of one position per pendulum, tick 0 first): the first contact, else
    /// the first window tick with every bob on its mark, else unsynced.
    static func scan(_ level: PendulumTimeglassLevel, _ positions: [[Int]]) -> TimeglassJudgement {
        for tick in 0..<positions.count {
            let previous: [Int]? = tick > 0 ? positions[tick - 1] : nil
            if let touch = BodyContact.first(previous: previous, current: positions[tick]) {
                return .contact(tick: tick, first: touch.first, second: touch.second)
            }
            if inWindow(level, tick), onMarks(level, positions[tick], pendulums: Array(0..<level.pendulumCount)) {
                return .synced(tick: tick)
            }
        }
        return .unsynced
    }

    /// Whether `tick` lies in the window first … last (false for a window without two entries).
    static func inWindow(_ level: PendulumTimeglassLevel, _ tick: Int) -> Bool {
        guard level.window.count == 2 else { return false }
        return tick >= level.window[0] && tick <= level.window[1]
    }

    /// Whether every pendulum of `pendulums` stands on its mark in `row` (true for none).
    static func onMarks(_ level: PendulumTimeglassLevel, _ row: [Int], pendulums: [Int]) -> Bool {
        for k in pendulums where row[k] != level.marks[k] { return false }
        return true
    }

    /// `schedule` with exactly `loop` slots: each slot's listed pendulums of 0 ..< n, sorted and distinct; a missing
    /// slot is empty and extra slots are dropped.
    static func normalized(_ level: PendulumTimeglassLevel, _ schedule: TimeglassSchedule) -> TimeglassSchedule {
        var holds: [[Int]] = []
        for slot in 0..<level.loop {
            var listed: [Int] = []
            if slot < schedule.holds.count {
                for k in 0..<level.pendulumCount where schedule.holds[slot].contains(k) { listed.append(k) }
            }
            holds.append(listed)
        }
        return TimeglassSchedule(holds: holds)
    }

    /// The decided pendulums at search prefix `prefix` (ascending: the locked ones and every free pendulum whose loop
    /// values are all present and each 0 or 1) and their schedule (the locked pendulums' start holds and the decided
    /// free pendulums' value-1 slots, each slot sorted).
    static func decode(_ level: PendulumTimeglassLevel,
                       prefix: [Int]) -> (decided: [Int], schedule: TimeglassSchedule) {
        let loop: Int = level.loop
        let free: [Int] = level.freePendulums
        var decidedSet: Set<Int> = Set(level.locked)
        var holds: [[Int]] = []
        for slot in 0..<loop {
            var listed: [Int] = []
            if slot < level.startHolds.count {
                for k in level.startHolds[slot] where level.locked.contains(k) { listed.append(k) }
            }
            holds.append(listed)
        }
        for index in 0..<free.count {
            let base: Int = index * loop
            guard base + loop <= prefix.count else { continue }
            var known: Bool = true
            for slot in 0..<loop where prefix[base + slot] != 0 && prefix[base + slot] != 1 { known = false }
            guard known else { continue }
            decidedSet.insert(free[index])
            for slot in 0..<loop where prefix[base + slot] == 1 { holds[slot].append(free[index]) }
        }
        var sortedHolds: [[Int]] = []
        for slot in holds { sortedHolds.append(slot.sorted()) }
        return (decidedSet.sorted(), TimeglassSchedule(holds: sortedHolds))
    }

    /// The two constraint flags (never on the mark, contact before alignment) of the pendulums `prefix` decides.
    private static func violations(_ level: PendulumTimeglassLevel, prefix: [Int]) -> [Bool] {
        let decoded: (decided: [Int], schedule: TimeglassSchedule) = decode(level, prefix: prefix)
        let decided: [Int] = decoded.decided
        let walked: [[Int]] = run(level, decoded.schedule).positions
        var flags: [Bool] = [false, false]
        for k in decided {
            var reached: Bool = false
            for tick in 0..<walked.count where inWindow(level, tick) && walked[tick][k] == level.marks[k] {
                reached = true
            }
            if !reached { flags[0] = true }
        }
        var aligned: Bool = false
        var previous: [Int]? = nil
        for tick in 0..<walked.count {
            var current: [Int] = []
            for k in decided { current.append(walked[tick][k]) }
            if BodyContact.first(previous: previous, current: current) != nil { break }
            if inWindow(level, tick), onMarks(level, walked[tick], pendulums: decided) {
                aligned = true
                break
            }
            previous = current
        }
        flags[1] = !aligned
        return flags
    }
}
