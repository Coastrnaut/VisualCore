// TimeLockLabyrinthRun — feature R03-G20-01 T-R03G2001-007 (FR-R03G2001-004 … 007, 010, 011; SC-R03G2001-004;
// spec decisions 1 … 8; research S2 … S4, S6; contract
// specs/r03-g20-01-domain-rules-normalized-action-cont/contracts/time-lock-labyrinth-core.md). The exact run of a level
// under gate patterns: the traveler one route index per tick unless a closed gate blocks it, every slot by the shared
// `RingTurns.wrapped(_:count:)` (through ``LabyrinthPatterns/isOpen(_:atTick:loop:)``), every sentinel step one shared
// `ShuttleStep.stepped()`, every cell by the shared `CellGrid`, every contact the shared
// `BodyContact.first(previous:current:)` with the traveler as body 0; the readout per tick, the judgement (escaped,
// caught, stranded, impossible), its prefix-sound constraint form for `ProductSearch` and `RefutationChecker`, the
// toggle moves, the gate ids, the readout hash, the judgement digest (`ReachableDigest`) and short text descriptions.
// CPU integer truth only; the renderer portrays it.
//
// Run (decisions 1 … 3; FR-R03G2001-004): at tick 0 the traveler stands at route index 0 and every sentinel at its
// start offset. For t = 0 … horizon − 1 the traveler at index i < last moves to i + 1 unless a gate stands on route
// index i + 1 and is closed in slot `RingTurns.wrapped(t, count: loop)` (then it waits at i); at the exit it stays.
// Every sentinel takes one `ShuttleStep.stepped()` per tick and never stops. Judgement (decisions 4, 5;
// FR-R03G2001-005, 007): scanning t = 0 … horizon, first `BodyContact.first(previous: cells[t − 1] (nil at 0),
// current: cells[t])` over [traveler, sentinel 0, …] gives `caught(t, second − 1)` (corridors are disjoint, so every
// contact involves the traveler); otherwise, with a the first tick on the exit, the tick a + hold gives `escaped(a)`;
// neither by the horizon gives `stranded`. `judge` reports `impossible` on a `certifiedImpossible` level, before the
// run; `physicalJudge` always runs. Bounds: 120 traveler moves, 360 shuttle steps and 6 · 121 = 726 pair tests per
// run.
//
// Malformed patterns (contract): a missing gate or slot counts as closed, extra gates and slots are ignored and values
// other than 1 count as closed. `steps`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap;
// the readout hash and `describe(gate:)` read the normalized patterns (exactly one list of `loop` values 0 or 1 per
// gate, 1 only where the given patterns hold 1).
//
// Moves (FR-R03G2001-010): every free gate in index order, each slot 0 ..< loop in order, whatever the patterns.
// `applied` returns nil exactly for a toggle not in `moves` (an unknown gate, a bad slot, a locked gate); on malformed
// patterns it first gives every gate up to the toggled one `loop` slots (missing slots and gates closed), so it never
// traps.
//
// Constraint form (decision 8; research S4): the variables are, per free gate in index order, per slot 0 ..< loop, 1
// when the gate is open in that slot (domain 2). Locked gates are decided from the start with their stored patterns;
// a free gate is decided once all its loop values are in the prefix and each is 0 or 1; entries past the variables are
// ignored. With every gate decided: the physical judgement; `caught` violates 1, `stranded` violates 0, `escaped`
// nothing. Otherwise the run (undecided gates read as closed, which is never consulted before t*) is followed from
// tick 0 to the first tick t* at which the traveler stands at route index i with an undecided gate on i + 1: a contact
// at a tick ≤ t* violates 1; otherwise t* + (last − i) + hold > horizon violates 0. A run without such a tick in
// 0 … horizon is the same in every completion and never reaches the exit, so its full judgement holds: a contact
// (caught) violates 1, otherwise (stranded) 0. `firstViolation` reports the smallest, nil when nothing fails, so a
// full prefix is nil exactly when `physicalJudge` is `escaped`.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "grid <columns>x<rows> loop <L> hold <h> horizon <H>" + LF +
// "route " + the route cells joined by "," + LF + "gates " + per gate "<g>:<route index>" (+ "l" when locked) joined by
// ";" + LF + "sentinels " + per sentinel "<j>:<pivot>,<axis>,<A>,<offset>,<direction>" joined by ";" + LF +
// "patterns " + the normalized patterns line + LF + "ticks " + per tick 0 … horizon "<route index>@" + the cells
// (traveler, sentinels) joined by ",", ticks joined by ";" + LF + "judgement " + the physical judgement's canonical
// text + LF. Digest: `ReachableDigest` from the start patterns, successors the `moves` of each pattern set applied in
// order, one line "<line> <judge canonicalText>" + LF per pattern set; nil above 4,096 pattern sets.

import VisualCoreMath
import VisualCoreSimulation

/// What the labyrinth shows at one tick of a run.
///
/// Range: the traveler's route index (0 … route.count − 1), one cell per body (traveler first, then every sentinel;
/// cells of the grid for a checked level), the wait flag and the first contact. Cost: O(1) per member. Deterministic.
public struct LabyrinthTick: Sendable, Hashable {
    /// The tick, 0 … horizon.
    public let tick: Int
    /// The traveler's index on the route.
    public let routeIndex: Int
    /// The cell of every body: the traveler first, then every sentinel in index order.
    public let cells: [Int]
    /// Whether a closed gate blocked the traveler during the step that led to this tick (false at tick 0 and once on
    /// the exit).
    public let waited: Bool
    /// The first contact at this tick: `BodyContact.first(previous:current:)` of the previous tick's cells (nil at
    /// tick 0) and these; nil when the traveler touches no sentinel.
    public let contact: BodyContact?

    /// The tick of `tick`, `routeIndex`, `cells`, `waited` and `contact`, unchecked. Cost: O(1).
    public init(tick: Int, routeIndex: Int, cells: [Int], waited: Bool, contact: BodyContact?) {
        self.tick = tick
        self.routeIndex = routeIndex
        self.cells = cells
        self.waited = waited
        self.contact = contact
    }
}

/// The verdict on gate patterns: escaped at an arrival tick, caught by a sentinel, stranded, or impossible.
///
/// Cost: O(1). Deterministic.
public enum LabyrinthJudgement: Sendable, Hashable {
    /// The traveler first reached the exit at tick `tick` and held it for the level's hold with no contact up to and
    /// including tick `tick` + hold.
    case escaped(tick: Int)
    /// The first contact: the traveler and sentinel `sentinel` share a cell at tick `tick` or swapped cells between
    /// `tick` − 1 and `tick`.
    case caught(tick: Int, sentinel: Int)
    /// No contact and no completed hold by the horizon.
    case stranded
    /// The level carries `certifiedImpossible`: no pattern set lets the traveler escape.
    case impossible

    /// The stable text: "escaped:<a>", "caught:<t>:<sentinel>", "stranded" or "impossible" (for example "escaped:15"
    /// or "caught:10:1"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case let .escaped(tick):
            return "escaped:\(tick)"
        case let .caught(tick, sentinel):
            return "caught:\(tick):\(sentinel)"
        case .stranded:
            return "stranded"
        case .impossible:
            return "impossible"
        }
    }
}

/// The whole run of gate patterns: every tick 0 … horizon and the physical judgement.
///
/// Cost: O(1) per stored member. Deterministic.
public struct LabyrinthReadout: Sendable, Equatable {
    /// Every tick 0 … horizon, always the whole run (also after a contact or an escape).
    public let ticks: [LabyrinthTick]
    /// The physical judgement (``TimeLockLabyrinthRun/physicalJudge(_:_:)``; never `impossible`).
    public let judgement: LabyrinthJudgement

    /// The readout of `ticks` and `judgement`, unchecked. Cost: O(1).
    public init(ticks: [LabyrinthTick], judgement: LabyrinthJudgement) {
        self.ticks = ticks
        self.judgement = judgement
    }
}

/// The exact run and judgement of a Time-Lock Labyrinth level under gate patterns (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum TimeLockLabyrinthRun {
    /// The number of constraints of the constraint form: 0 the arrival and hold cannot end by the horizon, 1 a contact
    /// on the part of the run that is already fixed.
    static let constraints: Int = 2

    /// The run as rows: horizon + 1 rows, each the traveler's route index followed by every sentinel's cell (see the
    /// file header; the traveler's cell is `route[routeIndex]`).
    ///
    /// Cost: O(horizon · sentinels), at most 120 traveler moves and 360 shuttle steps. Deterministic; never traps.
    public static func steps(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> [[Int]] {
        let walked: Walk = run(level, patterns)
        var rows: [[Int]] = []
        for tick in 0..<walked.indices.count {
            rows.append([walked.indices[tick]] + Array(walked.cells[tick].dropFirst()))
        }
        return rows
    }

    /// The readout: every tick 0 … horizon with the traveler's route index, every body's cell, the wait flag and the
    /// first contact, and the physical judgement.
    ///
    /// Cost: O(horizon · sentinels), at most 360 shuttle steps and 726 pair tests. Deterministic; never traps.
    public static func readout(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> LabyrinthReadout {
        let walked: Walk = run(level, patterns)
        var ticks: [LabyrinthTick] = []
        for tick in 0..<walked.cells.count {
            let previous: [Int]? = tick > 0 ? walked.cells[tick - 1] : nil
            let contact: BodyContact? = BodyContact.first(previous: previous, current: walked.cells[tick])
            ticks.append(LabyrinthTick(tick: tick, routeIndex: walked.indices[tick], cells: walked.cells[tick],
                                       waited: walked.waited[tick], contact: contact))
        }
        return LabyrinthReadout(ticks: ticks, judgement: scan(level, walked))
    }

    /// The verdict on `patterns`: ``LabyrinthJudgement/impossible`` on a `certifiedImpossible` level (before the run),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic; never traps.
    public static func judge(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> LabyrinthJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, patterns)
    }

    /// The verdict of the run alone, ignoring `certifiedImpossible`: the first contact, else the escape at the end of
    /// the hold, else stranded (see the file header). Never ``LabyrinthJudgement/impossible``.
    ///
    /// Cost: O(horizon · sentinels), at most 360 shuttle steps and 726 pair tests. Deterministic; never traps.
    public static func physicalJudge(_ level: TimeLockLabyrinthLevel,
                                     _ patterns: LabyrinthPatterns) -> LabyrinthJudgement {
        scan(level, run(level, patterns))
    }

    /// The moves the level allows: every free gate in index order, each slot 0 ..< loop in order (free gates · loop
    /// toggles, at most 6 · 8 = 48). The same list for every `patterns`.
    ///
    /// Cost: O(gates · (locked + loop)). Deterministic; never traps.
    public static func moves(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> [LabyrinthToggle] {
        var result: [LabyrinthToggle] = []
        for gate in level.freeGates {
            for slot in 0..<level.loop { result.append(LabyrinthToggle(gate: gate, slot: slot)) }
        }
        return result
    }

    /// `patterns` after `toggle`: the slot set to 0 when it holds 1, to 1 otherwise. Nil exactly for a toggle not in
    /// ``moves(_:_:)``: an unknown gate, a slot outside 0 ..< loop or a locked gate. Malformed patterns are first given
    /// `loop` slots for every gate up to the toggled one (missing ones closed), so nothing traps.
    ///
    /// Cost: O(gates · loop). Deterministic; never traps.
    public static func applied(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns,
                               _ toggle: LabyrinthToggle) -> LabyrinthPatterns? {
        guard toggle.gate >= 0, toggle.gate < level.gateCount, toggle.slot >= 0, toggle.slot < level.loop,
              !level.locked.contains(toggle.gate) else { return nil }
        var gates: [[Int]] = patterns.gates
        while gates.count <= toggle.gate { gates.append([]) }
        while gates[toggle.gate].count <= toggle.slot { gates[toggle.gate].append(0) }
        gates[toggle.gate][toggle.slot] = gates[toggle.gate][toggle.slot] == 1 ? 0 : 1
        return LabyrinthPatterns(gates: gates)
    }

    /// The number of constraints of the constraint form: 2 (0 the arrival and hold cannot end by the horizon, 1 a
    /// contact on the fixed part of the run). Cost: O(1).
    public static func constraintCount(_ level: TimeLockLabyrinthLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable: 2 per free gate per slot, free gates in index order, slots
    /// 0 ..< loop (twelve 2s for the certified fixture).
    ///
    /// Cost: O(gates · (locked + loop)). Deterministic.
    public static func domainSizes(_ level: TimeLockLabyrinthLevel) -> [Int] {
        Array(repeating: 2, count: level.freeGates.count * level.loop)
    }

    /// The full patterns of the value vector `values` (one value per variable of ``domainSizes(_:)``, in order): every
    /// locked gate keeps its stored pattern and every free gate takes its `loop` values. Nil unless `values` has one
    /// entry per variable, each 0 or 1.
    ///
    /// Cost: O(gates · loop). Deterministic.
    public static func patterns(_ level: TimeLockLabyrinthLevel, values: [Int]) -> LabyrinthPatterns? {
        guard values.count == domainSizes(level).count else { return nil }
        for value in values where value != 0 && value != 1 { return nil }
        return decode(level, prefix: values).patterns
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): 0 the traveler cannot arrive
    /// and hold the exit by the horizon, otherwise 1 a contact on the fixed part of the run, otherwise nil. On a full
    /// prefix nil exactly when ``physicalJudge(_:_:)`` is `escaped` (`certifiedImpossible` ignored).
    ///
    /// Cost: one run. Deterministic; never traps.
    public static func firstViolation(_ level: TimeLockLabyrinthLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether search prefix `prefix` violates constraint `constraint` (see the file header). False for a constraint
    /// outside 0 ..< 2. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: TimeLockLabyrinthLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of gate `gate`: "g<k>" for every gate k in 0 … gates − 1, locked ones included; nil outside the gates.
    /// Cost: O(1). Deterministic.
    public static func gateID(_ level: TimeLockLabyrinthLevel, gate: Int) -> String? {
        guard gate >= 0, gate < level.gateCount else { return nil }
        return "g" + String(gate)
    }

    /// The gate of id `id`, locked gates included: "g" followed by a canonical gate index (ASCII digits only, no sign,
    /// no leading zero, no other character) in 0 … gates − 1; nil for any other text. Exactly the inverse of
    /// ``gateID(_:gate:)``. Cost: O(length of `id`). Deterministic.
    public static func gate(_ level: TimeLockLabyrinthLevel, id: String) -> Int? {
        guard id.first == "g" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let gate = CurriculumText.canonicalInteger(digits), gate >= 0, gate < level.gateCount else {
            return nil
        }
        return gate
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// grid, the route, every gate, every sentinel, the normalized patterns, every tick's route index and cells and the
    /// ``physicalJudge(_:_:)`` canonical text, each on its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> String {
        let normal: LabyrinthPatterns = normalized(level, patterns)
        let walked: Walk = run(level, normal)
        var gates: [String] = []
        for gate in 0..<level.gateCount {
            var part: String = "\(gate):\(level.gateIndices[gate])"
            if level.locked.contains(gate) { part += "l" }
            gates.append(part)
        }
        var sentinels: [String] = []
        for j in 0..<level.sentinelCount {
            var part: String = "\(j):\(level.sentinelPivots[j]),\(level.sentinelAxes[j]),"
            part += "\(level.sentinelAmplitudes[j]),\(level.sentinelOffsets[j]),\(level.sentinelDirections[j])"
            sentinels.append(part)
        }
        var ticks: [String] = []
        for tick in 0..<walked.cells.count {
            ticks.append("\(walked.indices[tick])@" + CurriculumText.joined(walked.cells[tick]))
        }
        var text: String = "grid \(level.columns)x\(level.rows) loop \(level.loop) hold \(level.hold) "
        text += "horizon \(level.horizon)\n"
        text += "route " + CurriculumText.joined(level.route) + "\n"
        text += "gates " + gates.joined(separator: ";") + "\n"
        text += "sentinels " + sentinels.joined(separator: ";") + "\n"
        text += "patterns " + normal.line + "\n"
        text += "ticks " + ticks.joined(separator: ";") + "\n"
        text += "judgement " + scan(level, walked).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per pattern set reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``moves(_:_:)`` of each pattern set applied in order): "<line> <judge canonicalText>" + LF. Nil
    /// when more than 4,096 pattern sets are reachable (the certified fixture has exactly 4,096).
    ///
    /// Cost: O(pattern sets · (moves · gates · loop + one run)), at most 4,097 pattern sets. Deterministic and
    /// identical on every platform.
    public static func judgementDigest(_ level: TimeLockLabyrinthLevel) -> String? {
        ReachableDigest.sha256(from: level.startPatterns, limit: TimeLockLabyrinthLevel.digestLimit,
                               line: { patterns in
            patterns.line + " " + judge(level, patterns).canonicalText + "\n"
        }, successors: { patterns in
            var next: [LabyrinthPatterns] = []
            for toggle in moves(level, patterns) {
                if let successor = applied(level, patterns, toggle) { next.append(successor) }
            }
            return next
        })
    }

    /// A short text of gate `gate` at `patterns`, readable without colour: "gate g<k>: route index <i>, cell <c>
    /// (column <x>, row <y>), " + "free" or "locked" + "; open in slots <s>, <s>" (the slots of the normalized patterns
    /// in which it is open) or "; open in no slot". "" for an index outside the gates.
    ///
    /// Cost: O(gates · loop). Deterministic; never traps.
    public static func describe(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns, gate: Int) -> String {
        guard gate >= 0, gate < level.gateCount else { return "" }
        let normal: LabyrinthPatterns = normalized(level, patterns)
        var slots: [String] = []
        for slot in 0..<level.loop where normal.gates[gate][slot] == 1 { slots.append(String(slot)) }
        let index: Int = level.gateIndices[gate]
        let head: String = "gate g\(gate): route index \(index), " + place(level.grid, level.route[index]) + ", "
        let state: String = level.locked.contains(gate) ? "locked" : "free"
        let open: String = slots.isEmpty ? "; open in no slot" : "; open in slots " + slots.joined(separator: ", ")
        return head + state + open
    }

    /// A short text of tick `tick` of the run of `patterns`, readable without colour: "tick <t>: traveler at route
    /// index <i>, cell <c> (column <x>, row <y>)" + ", waited at a closed gate" when a closed gate blocked it during
    /// the step to this tick + ", on the exit" when it stands there, then per sentinel "; s<j> at cell <c> (column <x>,
    /// row <y>)", then "; no contact", "; contact: traveler and s<j> share cell <c>" or "; contact: traveler and s<j>
    /// swap cells between ticks <t − 1> and <t>". "" for a tick outside 0 … horizon.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic; never traps.
    public static func describe(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns, tick: Int) -> String {
        guard tick >= 0, tick <= level.horizon else { return "" }
        let shown: LabyrinthTick = readout(level, patterns).ticks[tick]
        let grid: CellGrid = level.grid
        var text: String = "tick \(tick): traveler at route index \(shown.routeIndex), " + place(grid, shown.cells[0])
        if shown.waited { text += ", waited at a closed gate" }
        if shown.routeIndex == level.route.count - 1 { text += ", on the exit" }
        for body in 1..<max(shown.cells.count, 1) {
            text += "; s\(body - 1) at " + place(grid, shown.cells[body])
        }
        guard let touch = shown.contact else { return text + "; no contact" }
        let pair: String = "; contact: traveler and s\(touch.second - 1)"
        if touch.swapped { return text + pair + " swap cells between ticks \(tick - 1) and \(tick)" }
        return text + pair + " share cell \(shown.cells[touch.second])"
    }

    // MARK: Helpers

    /// One run: per tick 0 … horizon the traveler's route index, every body's cell (traveler first) and the wait flag.
    struct Walk {
        /// The traveler's route index per tick.
        let indices: [Int]
        /// The cells per tick: the traveler, then every sentinel.
        let cells: [[Int]]
        /// Whether a closed gate blocked the traveler during the step to each tick (false at tick 0).
        let waited: [Bool]
    }

    /// The run of `patterns` (see the file header). A sentinel without a shuttle or a cell (never on a checked level)
    /// stays on its pivot.
    static func run(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> Walk {
        let route: [Int] = level.route
        let grid: CellGrid = level.grid
        let last: Int = route.count - 1
        var shuttles: [ShuttleStep?] = []
        var sentinels: [Int] = []
        for j in 0..<level.sentinelCount {
            let shuttle: ShuttleStep? = level.startShuttle(j)
            shuttles.append(shuttle)
            sentinels.append(sentinelCell(level, grid, j, offset: shuttle?.offset ?? level.sentinelOffsets[j]))
        }
        var index: Int = 0
        var indices: [Int] = [0]
        var cells: [[Int]] = [[route[0]] + sentinels]
        var waited: [Bool] = [false]
        guard level.horizon >= 1 else { return Walk(indices: indices, cells: cells, waited: waited) }
        for tick in 0..<level.horizon {
            var wait: Bool = false
            if index < last {
                if let gate = gateAt(level, routeIndex: index + 1),
                   !patterns.isOpen(gate, atTick: tick, loop: level.loop) {
                    wait = true
                } else {
                    index += 1
                }
            }
            for j in 0..<shuttles.count {
                guard let shuttle = shuttles[j] else { continue }
                let next: ShuttleStep = shuttle.stepped()
                shuttles[j] = next
                sentinels[j] = sentinelCell(level, grid, j, offset: next.offset)
            }
            indices.append(index)
            cells.append([route[index]] + sentinels)
            waited.append(wait)
        }
        return Walk(indices: indices, cells: cells, waited: waited)
    }

    /// The cell of sentinel `j` at `offset` by `CellGrid` arithmetic; its pivot when that cell is off the grid.
    static func sentinelCell(_ level: TimeLockLabyrinthLevel, _ grid: CellGrid, _ j: Int, offset: Int) -> Int {
        TimeLockLabyrinthLevel.cell(in: grid, pivot: level.sentinelPivots[j], axis: level.sentinelAxes[j],
                                    offset: offset) ?? level.sentinelPivots[j]
    }

    /// The gate standing on route index `routeIndex`, or nil.
    static func gateAt(_ level: TimeLockLabyrinthLevel, routeIndex: Int) -> Int? {
        level.gateIndices.firstIndex(of: routeIndex)
    }

    /// The judgement of a run: the first contact, else the escape at the arrival tick + hold, else stranded.
    static func scan(_ level: TimeLockLabyrinthLevel, _ walked: Walk) -> LabyrinthJudgement {
        let last: Int = level.route.count - 1
        var arrival: Int? = nil
        for tick in 0..<walked.cells.count {
            let previous: [Int]? = tick > 0 ? walked.cells[tick - 1] : nil
            if let touch = BodyContact.first(previous: previous, current: walked.cells[tick]) {
                return .caught(tick: tick, sentinel: touch.second - 1)
            }
            if arrival == nil, walked.indices[tick] == last { arrival = tick }
            if let arrived = arrival, tick == arrived + level.hold { return .escaped(tick: arrived) }
        }
        return .stranded
    }

    /// `patterns` with exactly one list of `loop` values per gate: 1 where the given patterns hold 1 in that gate and
    /// slot, 0 elsewhere (missing gates and slots are closed, extra ones dropped).
    static func normalized(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> LabyrinthPatterns {
        var gates: [[Int]] = []
        for gate in 0..<level.gateCount {
            var values: [Int] = []
            for slot in 0..<level.loop {
                values.append(patterns.isOpen(gate, atTick: slot, loop: level.loop) ? 1 : 0)
            }
            gates.append(values)
        }
        return LabyrinthPatterns(gates: gates)
    }

    /// "cell <c> (column <x>, row <y>)" by `CellGrid` arithmetic; "cell <c>" for a cell off the grid.
    static func place(_ grid: CellGrid, _ cell: Int) -> String {
        guard grid.contains(cell) else { return "cell \(cell)" }
        return "cell \(cell) (column \(grid.column(of: cell)), row \(grid.row(of: cell)))"
    }

    /// The gates search prefix `prefix` decides (per gate: locked, or free with all its loop values present and each
    /// 0 or 1) and their patterns (locked gates as stored, decided free gates their values, undecided gates closed).
    static func decode(_ level: TimeLockLabyrinthLevel,
                       prefix: [Int]) -> (decided: [Bool], patterns: LabyrinthPatterns) {
        let loop: Int = level.loop
        let free: [Int] = level.freeGates
        var decided: [Bool] = []
        var gates: [[Int]] = []
        for gate in 0..<level.gateCount {
            let isLocked: Bool = level.locked.contains(gate)
            decided.append(isLocked)
            gates.append(isLocked ? level.gatePatterns[gate] : Array(repeating: 0, count: loop))
        }
        for position in 0..<free.count {
            let base: Int = position * loop
            guard base + loop <= prefix.count else { continue }
            var known: Bool = true
            for slot in 0..<loop where prefix[base + slot] != 0 && prefix[base + slot] != 1 { known = false }
            guard known else { continue }
            decided[free[position]] = true
            gates[free[position]] = Array(prefix[base..<(base + loop)])
        }
        return (decided, LabyrinthPatterns(gates: gates))
    }

    /// The two constraint flags (the arrival and hold cannot end by the horizon; a contact on the fixed part of the
    /// run) at search prefix `prefix`.
    private static func violations(_ level: TimeLockLabyrinthLevel, prefix: [Int]) -> [Bool] {
        let decoded: (decided: [Bool], patterns: LabyrinthPatterns) = decode(level, prefix: prefix)
        let walked: Walk = run(level, decoded.patterns)
        if decoded.decided.contains(false) {
            let last: Int = level.route.count - 1
            for tick in 0..<walked.cells.count {
                let previous: [Int]? = tick > 0 ? walked.cells[tick - 1] : nil
                if BodyContact.first(previous: previous, current: walked.cells[tick]) != nil { return [false, true] }
                let index: Int = walked.indices[tick]
                if index < last, let gate = gateAt(level, routeIndex: index + 1), !decoded.decided[gate] {
                    let late: Bool = tick + (last - index) + level.hold > level.horizon
                    return [late, false]
                }
            }
        }
        switch scan(level, walked) {
        case .caught:
            return [false, true]
        case .stranded:
            return [true, false]
        case .escaped, .impossible:
            return [false, false]
        }
    }
}
