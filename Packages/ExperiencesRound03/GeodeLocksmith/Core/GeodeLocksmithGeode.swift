// GeodeLocksmithGeode — feature R03-G25-01 T-R03G2501-010 (spec decisions and clarifications; research S2 … S4, S7;
// contract specs/r03-g25-01-domain-rules-normalized-action-cont/contracts/geode-locksmith-core.md). The exact geode of
// a level under a state: every ring's placed crystals (each stored crystal turned by its ring's turn with the shared
// `HexCell.rotated(by:)`), the cut (one shared `HalfSpace` with c = 0; a cell is on its side when
// `HalfSpace.isStrictlyInside` holds), the key, the readout, the judgement (solved, missing, excess, impossible), the
// moves, the prefix-sound constraint form for `ProductSearch` and `RefutationChecker`, the ring ids, the readout hash,
// the judgement digest (`ReachableDigest`) and short text descriptions. CPU integer truth only; the renderer portrays
// it.
//
// Geode and cut (data-model.md §Geode and cut): ring index i holds the stored crystals at distance i + 1; at turn t
// each is `rotated(by: t)` ((q, r) → (−r, q + r) per sixth-turn). The normals, index 0 … 5, are (1, 0) (1, 1) (0, 1)
// (−1, 0) (−1, −1) (0, −1); the cut plane is `HalfSpace(a: n.a, b: n.b, c: 0, d: offset + 1)` and a cell is on the
// cut's side when it is strictly inside at `GridPoint(x: q, y: r, z: 0)`, that is n·(q, r) ≤ offset on integer cells
// (the rule's offset and the plane's d stay apart: d = offset + 1). The key is the placed crystals on the cut's side,
// row-major (by r, then q). Bounds: 3 rings, 36 cells, 9,072 states.
//
// Judgement (decision 7): the first target cell (row-major) not in the key gives `missing(cell)`; else the first key
// cell outside the target gives `excess(cell)`; else `solved`. `judge` reports `impossible` on a `certifiedImpossible`
// level; `physicalJudge` always evaluates the geometry.
//
// Malformed states (contract): `placed`, `key`, `readout`, `judge`, `physicalJudge`, `readoutHash`, `onCutSide` and
// `describe` never trap: a turn missing from a short state counts as 0, any turn is taken modulo 6 (the shared
// `RingTurns.wrapped` inside `HexCell.rotated(by:)`), extra turns are ignored; a normal outside 0 … 5 (or an offset
// whose plane the shared type refuses, |offset + 1| > 2³⁰) puts no cell on the cut's side. `moves` is empty and
// `applied` nil for a state that is not well formed (R turns 0 … 5, a normal 0 … 5, an offset −R … R).
//
// Constraint form (contract §Constraint form; research S4): `prefix` holds raw values: the cut's normal (0 … 5), its
// offset index (0 … 2R, offset = index − R), then the free rings' turns inside out (0 … 5). Locked rings keep their
// stored turns; free rings beyond the prefix are unknown. A prefix of length 0 or 1 violates nothing. With the cut
// fixed: constraint 0 (no target cell missing) is violated when a target cell is off the cut's side, or lies on a fixed
// ring (locked or assigned) whose placed crystals do not include it; constraint 1 (no excess crystal) when a fixed ring
// places a crystal on the cut's side outside the target. Each violation depends only on fixed values, so no completion
// repairs it (sound); a full prefix fixes every ring and is exact (`firstViolation` 0 for `missing`, 1 for `excess`,
// nil exactly for `solved`). A prefix too long or holding a value outside its domain violates nothing.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "rings <R>" + LF + "crystals " + stored crystal texts
// (row-major) joined by ";" + LF + "state <line>" + LF + per ring index i = 0 … R − 1 "ring <i + 1> " + placed crystal
// texts (row-major) joined by ";" + LF + "cut <normal> <offset>" + LF + "key " + key texts joined by ";" + LF +
// "target " + target texts joined by ";" + LF + "judgement " + the physical judgement's canonical text + LF. Digest:
// `ReachableDigest` from the start state, successors the `moves` of each applied in order, one line "<line>
// <physicalJudge canonicalText>" + LF per state; nil above 9,072 states (research S7 says why physical).

import VisualCoreMath
import VisualCoreSimulation

/// What the geode shows under a state: every ring's placed crystals, the key, the target and the judgement.
///
/// Cost: O(1) per stored member. Deterministic.
public struct GeodeLocksmithReadout: Sendable, Equatable {
    /// The placed crystals per ring index 0 … R − 1, each row-major (at most 6, 12 and 18 cells).
    public let placed: [[HexCell]]
    /// The placed crystals on the cut's side, row-major (at most 36).
    public let key: [HexCell]
    /// The target cells, row-major.
    public let target: [HexCell]
    /// The physical judgement (``GeodeLocksmithGeode/physicalJudge(_:_:)``; never `impossible`).
    public let judgement: GeodeLocksmithJudgement

    /// The readout of `placed`, `key`, `target` and `judgement`, unchecked. Cost: O(1).
    public init(placed: [[HexCell]], key: [HexCell], target: [HexCell], judgement: GeodeLocksmithJudgement) {
        self.placed = placed
        self.key = key
        self.target = target
        self.judgement = judgement
    }
}

/// The exact geode, cut and judgement of a Geode Locksmith level under a state (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum GeodeLocksmithGeode {
    /// The number of constraints of the constraint form: 0 no missing target cell, 1 no excess crystal.
    static let constraints: Int = 2

    /// The cut normals, index 0 … 5: (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1) (0, −1), that is q ≤ d, q + r ≤ d, r ≤ d,
    /// −q ≤ d, −q − r ≤ d and −r ≤ d. Tuples: compare pair by pair.
    public static let normals: [(a: Int, b: Int)] = [(a: 1, b: 0), (a: 1, b: 1), (a: 0, b: 1), (a: -1, b: 0),
                                                     (a: -1, b: -1), (a: 0, b: -1)]

    /// The cut plane of `normal` and `offset`: `HalfSpace(a: n.a, b: n.b, c: 0, d: offset + 1)`, so a cell is
    /// strictly inside exactly when n·(q, r) ≤ offset (normal 1, offset 1 gives (a, b, c, d) = (1, 1, 0, 2)).
    ///
    /// Range: nil for a normal outside 0 … 5, and for an offset whose d the shared type refuses (|offset + 1| > 2³⁰;
    /// never for a well-formed state). Exact. Cost: O(1).
    public static func cutPlane(normal: Int, offset: Int) -> HalfSpace? {
        guard normal >= 0, normal < normals.count else { return nil }
        let limit: Int = Int(HalfSpace.offsetLimit)
        guard offset >= -limit, offset < limit else { return nil }
        let vector: (a: Int, b: Int) = normals[normal]
        return try? HalfSpace(a: Int32(vector.a), b: Int32(vector.b), c: 0, d: Int64(offset + 1))
    }

    /// Whether `cell` lies on the cut's side of `state`: `HalfSpace.isStrictlyInside` at `GridPoint(x: q, y: r,
    /// z: 0)` on [``cutPlane(normal:offset:)``]. False when there is no plane (a normal outside 0 … 5) and beyond the
    /// shared point limit (|q|, |r| > 2³¹, fail closed).
    ///
    /// Exact. Cost: O(1). Deterministic; never traps.
    public static func onCutSide(_ state: GeodeLocksmithState, _ cell: HexCell) -> Bool {
        guard let plane = cutPlane(normal: state.cutNormal, offset: state.cutOffset) else { return false }
        return inside(cell, plane)
    }

    /// The placed crystals of ring index `ring` under `state`: its stored crystals each turned by the ring's turn
    /// (missing → 0, any value modulo 6), row-major; [] for a ring outside 0 … R − 1. The fixture's start `51/1/1`
    /// places ring 0 at `0.-1 -1.0` and ring 1 at `-1.-1 2.0 0.2`.
    ///
    /// Cost: O(crystals). Deterministic; never traps.
    public static func placed(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, ring: Int) -> [HexCell] {
        guard ring >= 0, ring < level.rings else { return [] }
        return placedCells(level.crystals(ring: ring), turn: turn(state, ring: ring))
    }

    /// The key: every placed crystal on the cut's side, row-major (`-1.-1 0.-1 -1.0` at the fixture's start; [] for
    /// a normal outside 0 … 5).
    ///
    /// Cost: O(crystals · log crystals), at most 36 cells. Deterministic; never traps.
    public static func key(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [HexCell] {
        keyCells(rings: level.rings, crystals: level.crystals, state: state)
    }

    /// The readout: every ring's placed crystals, the key, the target and the physical judgement.
    ///
    /// Cost: as ``key(_:_:)`` plus the placement of every ring. Deterministic; never traps.
    public static func readout(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> GeodeLocksmithReadout {
        var rings: [[HexCell]] = []
        for ring in 0..<level.rings { rings.append(placed(level, state, ring: ring)) }
        let cells: [HexCell] = key(level, state)
        let target: [HexCell] = level.target
        return GeodeLocksmithReadout(placed: rings, key: cells, target: target,
                                     judgement: judgement(key: cells, target: target))
    }

    /// The verdict on `state`: ``GeodeLocksmithJudgement/impossible`` on a `certifiedImpossible` level (before the
    /// geometry), otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic; never traps.
    public static func judge(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> GeodeLocksmithJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, state)
    }

    /// The verdict of the geometry alone, ignoring `certifiedImpossible`: the first target cell missing from the key,
    /// else the first key cell outside the target, else solved (see the file header). Never
    /// ``GeodeLocksmithJudgement/impossible``.
    ///
    /// Cost: as ``key(_:_:)`` plus O(target + key). Deterministic; never traps.
    public static func physicalJudge(_ level: GeodeLocksmithLevel,
                                     _ state: GeodeLocksmithState) -> GeodeLocksmithJudgement {
        judgement(key: key(level, state), target: level.target)
    }

    /// The moves the level allows at `state`, in order: each free ring inside out, +1 then −1 (wrapping); the normal
    /// +1 then −1 (wrapping); the offset +1 then −1, each only when it stays within −R … R. So 2 · free rings + 2 +
    /// (1 or 2) moves (8 at the fixture's start). Empty for a state that is not well formed (see the file header).
    ///
    /// Cost: O(R + locked). Deterministic; never traps.
    public static func moves(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> [GeodeLocksmithEdit] {
        guard isWellFormed(level, state) else { return [] }
        var result: [GeodeLocksmithEdit] = []
        for ring in level.freeRings {
            result.append(.turnRing(ring: ring, step: 1))
            result.append(.turnRing(ring: ring, step: -1))
        }
        result.append(.turnCut(step: 1))
        result.append(.turnCut(step: -1))
        if state.cutOffset + 1 <= level.rings { result.append(.shiftCut(step: 1)) }
        if state.cutOffset - 1 >= -level.rings { result.append(.shiftCut(step: -1)) }
        return result
    }

    /// `state` with `edit` applied: a ring turn or a normal turn wraps modulo 6 (`RingTurns.wrapped`), an offset
    /// shift adds its step. Nil exactly for an edit not in ``moves(_:_:)``: a ring outside 0 … R − 1, a locked ring, a
    /// step other than +1 or −1, an offset shift past −R or R, or a state that is not well formed.
    ///
    /// Cost: O(R + locked). Deterministic; never traps.
    public static func applied(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState,
                               _ edit: GeodeLocksmithEdit) -> GeodeLocksmithState? {
        guard moves(level, state).contains(edit) else { return nil }
        let count: Int = GeodeLocksmithLevel.turnCount
        switch edit {
        case let .turnRing(ring, step):
            var turns: [Int] = state.turns
            turns[ring] = RingTurns.wrapped(turns[ring] + step, count: count)
            return GeodeLocksmithState(turns: turns, cutNormal: state.cutNormal, cutOffset: state.cutOffset)
        case let .turnCut(step):
            let normal: Int = RingTurns.wrapped(state.cutNormal + step, count: GeodeLocksmithLevel.normalCount)
            return GeodeLocksmithState(turns: state.turns, cutNormal: normal, cutOffset: state.cutOffset)
        case let .shiftCut(step):
            return GeodeLocksmithState(turns: state.turns, cutNormal: state.cutNormal,
                                       cutOffset: state.cutOffset + step)
        }
    }

    /// The number of constraints of the constraint form: 2 (0 no target cell missing, 1 no excess crystal).
    /// Cost: O(1).
    public static func constraintCount(_ level: GeodeLocksmithLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable: 6 for the normal, 2R + 1 for the offset index, then 6 per free ring
    /// ([6, 5, 6, 6] for the fixture, [6, 5, 6] for `r03-g25-solo` and `r03-g25-locked`, [6, 7, 6, 6, 6] for
    /// `r03-g25-deep`). Cost: O(R).
    public static func domainSizes(_ level: GeodeLocksmithLevel) -> [Int] {
        var result: [Int] = [GeodeLocksmithLevel.normalCount, 2 * level.rings + 1]
        for _ in level.freeRings { result.append(GeodeLocksmithLevel.turnCount) }
        return result
    }

    /// The full state of the value vector `values` (normal, offset index, then one turn per free ring inside out):
    /// offset = index − R; every locked ring keeps its stored turn. Nil unless `values` has one entry per variable,
    /// each inside its domain (``domainSizes(_:)``).
    ///
    /// Cost: O(R). Deterministic.
    public static func state(_ level: GeodeLocksmithLevel, values: [Int]) -> GeodeLocksmithState? {
        let sizes: [Int] = domainSizes(level)
        guard values.count == sizes.count, level.turns.count == level.rings else { return nil }
        for position in 0..<sizes.count where values[position] < 0 || values[position] >= sizes[position] {
            return nil
        }
        let free: [Int] = level.freeRings
        var turns: [Int] = level.turns
        for position in 0..<free.count { turns[free[position]] = values[2 + position] }
        return GeodeLocksmithState(turns: turns, cutNormal: values[0], cutOffset: values[1] - level.rings)
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): 0 a target cell is surely
    /// missing, otherwise 1 a crystal surely lies in the key outside the target, otherwise nil. On a full prefix nil
    /// exactly when ``physicalJudge(_:_:)`` of its state is `solved` (`certifiedImpossible` ignored).
    ///
    /// Cost: O(target · crystals + crystals), at most 36 · 36. Deterministic; never traps.
    public static func firstViolation(_ level: GeodeLocksmithLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether search prefix `prefix` violates constraint `constraint` (see the file header). False for a constraint
    /// outside 0 ..< 2. True for every constraint the prefix violates, so also for ``firstViolation(_:prefix:)``.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: GeodeLocksmithLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of ring index `ring`: "g1" … "gR" for ring indices 0 … R − 1; nil outside them. Cost: O(1).
    public static func ringID(_ ring: Int, rings: Int) -> String? {
        guard ring >= 0, ring < rings else { return nil }
        return "g" + String(ring + 1)
    }

    /// The ring index of id `id`: exactly one of the canonical ids "g1" … "gR" (ring indices 0 … R − 1); nil for any
    /// other text ("g0", "g01", "G1", "g", "g-1", "g4" on R = 3, …). Exactly the inverse of ``ringID(_:rings:)``.
    ///
    /// Cost: O(length of `id`), at most 4 digits read. Deterministic.
    public static func ring(id: String, rings: Int) -> Int? {
        guard id.hasPrefix("g") else { return nil }
        let digits: Substring = id.dropFirst()
        guard !digits.isEmpty, digits.count <= 4 else { return nil }
        for character in digits {
            guard let code = character.asciiValue, code >= 48, code <= 57 else { return nil }
        }
        guard let number = Int(digits), number >= 1 else { return nil }
        let ring: Int = number - 1
        guard ringID(ring, rings: rings) == id else { return nil }
        return ring
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// ring count, the stored crystals, the state line, every ring's placed crystals, the cut, the key, the target and
    /// the ``physicalJudge(_:_:)`` canonical text, each on its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String {
        StableHash.sha256Hex(Array(readoutText(level, state).utf8))
    }

    /// The SHA-256 of one line per state reachable from the start state (breadth-first through `ReachableDigest`,
    /// successors the ``moves(_:_:)`` of each state applied in order): "<line> <physicalJudge canonicalText>" + LF.
    /// Nil when more than 9,072 states are reachable (never for a checked level: at most 6³ · 6 · 7).
    ///
    /// Cost: O(states · (moves² + crystals)), at most 9,072 judgements. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: GeodeLocksmithLevel) -> String? {
        ReachableDigest.sha256(from: level.startState, limit: GeodeLocksmithLevel.digestLimit, line: { state in
            state.line + " " + physicalJudge(level, state).canonicalText + "\n"
        }, successors: { state in
            var next: [GeodeLocksmithState] = []
            for edit in moves(level, state) {
                if let successor = applied(level, state, edit) { next.append(successor) }
            }
            return next
        })
    }

    /// A short text of `cell` under `state`, readable without colour: "cell <q>.<r> on ring g<k>: crystal <q>.<r>
    /// turned <t> of 6" (or "no crystal") + ", on the cut's side" (or "off the cut's side") + ", in the key" (or
    /// "not in the key") + ", target cell" (or "not a target cell"). "" for the core and for a cell farther than R.
    ///
    /// Cost: O(crystals + target). Deterministic; never traps.
    public static func describe(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, cell: HexCell) -> String {
        guard GeodeLocksmithLevel.onRings(cell, rings: level.rings) else { return "" }
        let ring: Int = cell.distance - 1
        let turned: Int = RingTurns.wrapped(turn(state, ring: ring), count: GeodeLocksmithLevel.turnCount)
        var sitter: HexCell?
        for crystal in level.crystals(ring: ring) where crystal.rotated(by: turned) == cell { sitter = crystal }
        let side: Bool = onCutSide(state, cell)
        var text: String = "cell " + cell.text + " on ring g" + String(ring + 1) + ": "
        if let crystal = sitter {
            text += "crystal " + crystal.text + " turned " + String(turned) + " of 6"
        } else {
            text += "no crystal"
        }
        text += side ? ", on the cut's side" : ", off the cut's side"
        text += sitter != nil && side ? ", in the key" : ", not in the key"
        text += level.target.contains(cell) ? ", target cell" : ", not a target cell"
        return text
    }

    /// A short text of ring index `ring` under `state`, readable without colour: "ring g<k> at distance <k>: turn <t>
    /// of 6, <n> crystals, free" (or "locked"; "1 crystal" for one). "" for a ring outside 0 … R − 1.
    ///
    /// Cost: O(crystals + locked). Deterministic; never traps.
    public static func describe(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, ring: Int) -> String {
        guard let id = ringID(ring, rings: level.rings) else { return "" }
        let turned: Int = RingTurns.wrapped(turn(state, ring: ring), count: GeodeLocksmithLevel.turnCount)
        let count: Int = level.crystals(ring: ring).count
        var text: String = "ring " + id + " at distance " + String(ring + 1) + ": turn " + String(turned) + " of 6, "
        text += String(count) + (count == 1 ? " crystal" : " crystals")
        text += level.locked.contains(ring) ? ", locked" : ", free"
        return text
    }

    /// A short text of the cut of `state`, readable without colour: "cut direction <n> of 6 (normal <a>,<b>), offset
    /// <d>: <k> key cells" ("1 key cell" for one); a normal outside 0 … 5 reads "(no such direction)" with 0 key
    /// cells.
    ///
    /// Cost: as ``key(_:_:)``. Deterministic; never traps.
    public static func describeCut(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String {
        var text: String = "cut direction " + String(state.cutNormal) + " of 6 "
        if state.cutNormal >= 0, state.cutNormal < normals.count {
            let vector: (a: Int, b: Int) = normals[state.cutNormal]
            text += "(normal " + String(vector.a) + "," + String(vector.b) + ")"
        } else {
            text += "(no such direction)"
        }
        let count: Int = key(level, state).count
        text += ", offset " + String(state.cutOffset) + ": " + String(count) + (count == 1 ? " key cell" : " key cells")
        return text
    }

    // MARK: Kernel (raw fields: also used by the level's start check before the level exists)

    /// Whether `cell` is strictly inside `plane` at `GridPoint(x: q, y: r, z: 0)` (fail closed beyond 2³¹).
    static func inside(_ cell: HexCell, _ plane: HalfSpace) -> Bool {
        HalfSpace.isStrictlyInside(GridPoint(x: cell.q, y: cell.r, z: 0), planes: [plane])
    }

    /// The turn of ring index `ring` in `state`: the stored value (any Int; `HexCell.rotated(by:)` wraps it), 0 when
    /// the state is too short or the ring is negative.
    static func turn(_ state: GeodeLocksmithState, ring: Int) -> Int {
        guard ring >= 0, ring < state.turns.count else { return 0 }
        return state.turns[ring]
    }

    /// `crystals` each turned by `turn` sixth-turns, row-major.
    static func placedCells(_ crystals: [HexCell], turn: Int) -> [HexCell] {
        var result: [HexCell] = []
        for crystal in crystals { result.append(crystal.rotated(by: turn)) }
        return result.sorted()
    }

    /// The key of raw fields: every crystal of `crystals` at distance 1 … `rings`, turned by its ring's turn in
    /// `state`, kept when on the cut's side; row-major. [] when the cut has no plane.
    static func keyCells(rings: Int, crystals: [HexCell], state: GeodeLocksmithState) -> [HexCell] {
        guard let plane = cutPlane(normal: state.cutNormal, offset: state.cutOffset) else { return [] }
        var result: [HexCell] = []
        for crystal in crystals where GeodeLocksmithLevel.onRings(crystal, rings: rings) {
            let cell: HexCell = crystal.rotated(by: turn(state, ring: crystal.distance - 1))
            if inside(cell, plane) { result.append(cell) }
        }
        return result.sorted()
    }

    /// The physical judgement of `key` against `target` (decision 7, row-major): the first target cell not in the key,
    /// else the first key cell not in the target, else solved.
    static func judgement(key: [HexCell], target: [HexCell]) -> GeodeLocksmithJudgement {
        let held: Set<HexCell> = Set(key)
        for cell in target.sorted() where !held.contains(cell) { return .missing(cell) }
        let wanted: Set<HexCell> = Set(target)
        for cell in key.sorted() where !wanted.contains(cell) { return .excess(cell) }
        return .solved
    }

    /// Whether `state` is well formed for `level`: R turns, each 0 … 5, a normal 0 … 5 and an offset −R … R.
    static func isWellFormed(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> Bool {
        guard state.turns.count == level.rings else { return false }
        for turn in state.turns where turn < 0 || turn >= GeodeLocksmithLevel.turnCount { return false }
        guard state.cutNormal >= 0, state.cutNormal < GeodeLocksmithLevel.normalCount else { return false }
        return state.cutOffset >= -level.rings && state.cutOffset <= level.rings
    }

    /// The violated constraints of `prefix` (two flags; see the file header).
    static func violations(_ level: GeodeLocksmithLevel, prefix: [Int]) -> [Bool] {
        var found: [Bool] = Array(repeating: false, count: constraints)
        let sizes: [Int] = domainSizes(level)
        guard prefix.count <= sizes.count else { return found }
        for position in 0..<prefix.count where prefix[position] < 0 || prefix[position] >= sizes[position] {
            return found
        }
        guard prefix.count >= 2,
              let plane = cutPlane(normal: prefix[0], offset: prefix[1] - level.rings) else { return found }
        var fixed: [Int?] = Array(repeating: nil, count: level.rings)
        for ring in level.locked where ring >= 0 && ring < level.rings {
            fixed[ring] = turn(level.startState, ring: ring)
        }
        let free: [Int] = level.freeRings
        for position in 0..<free.count where 2 + position < prefix.count {
            fixed[free[position]] = prefix[2 + position]
        }
        var placedByRing: [[HexCell]?] = []
        for ring in 0..<level.rings {
            if let value = fixed[ring] {
                placedByRing.append(placedCells(level.crystals(ring: ring), turn: value))
            } else {
                placedByRing.append(nil)
            }
        }
        for cell in level.target {
            if !inside(cell, plane) {
                found[0] = true
                break
            }
            let ring: Int = cell.distance - 1
            guard ring >= 0, ring < level.rings, let cells = placedByRing[ring] else { continue }
            if !cells.contains(cell) {
                found[0] = true
                break
            }
        }
        let wanted: Set<HexCell> = Set(level.target)
        for ring in 0..<level.rings {
            guard let cells = placedByRing[ring] else { continue }
            for cell in cells where inside(cell, plane) && !wanted.contains(cell) { found[1] = true }
        }
        return found
    }

    /// The readout text of the file header (the readout hash's input).
    static func readoutText(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String {
        let shown: GeodeLocksmithReadout = readout(level, state)
        var text: String = "rings " + String(level.rings) + "\n"
        text += "crystals " + texts(level.crystals) + "\n"
        text += "state " + state.line + "\n"
        for ring in 0..<shown.placed.count {
            text += "ring " + String(ring + 1) + " " + texts(shown.placed[ring]) + "\n"
        }
        text += "cut " + String(state.cutNormal) + " " + String(state.cutOffset) + "\n"
        text += "key " + texts(shown.key) + "\n"
        text += "target " + texts(shown.target) + "\n"
        text += "judgement " + shown.judgement.canonicalText + "\n"
        return text
    }

    /// The cell texts of `cells` joined by ";".
    static func texts(_ cells: [HexCell]) -> String {
        var parts: [String] = []
        for cell in cells { parts.append(cell.text) }
        return parts.joined(separator: ";")
    }
}
