// WavefrontWeaverField — feature R03-G18-01 T-R03G1801-010 (FR-R03G1801-004 … 007, 010, 011; SC-R03G1801-004;
// spec decisions 1 … 7; research S2 … S4, S6; contract
// specs/r03-g18-01-domain-rules-normalized-action-cont/contracts/wavefront-weaver-core.md). The exact interference
// field of a level at a weave state: every travel distance by the shared `GridPoint.manhattanDistance`, every arrival
// index by the shared `CyclicProfile.travelIndex` wrapped by `RingTurns.wrapped`, every intensity by the shared
// `CyclicProfile.weightedSum` over the shared cosine table (12 steps, scale 8), every move one
// `GridPoint.stepped(along:)` of a `LatticeAxis` tested with `GridPoint.isInside(size:)`, every dial step a shared
// `DialTurn` through `RingTurns`; the readout, the judgement (missing targets, burning forbidden cells), its
// prefix-sound constraint form for `ProductSearch` and `RefutationChecker`, the source ids, the readout hash, the
// judgement digest (`ReachableDigest`) and short text descriptions. CPU integer truth only; the renderer portrays it.
//
// Nodes (decisions 2, 3; FR-R03G1801-005): source s at cell p with phase φ arrives at cell c with index
// a = wrapped(travelIndex(12 / λ, |p − c|₁, φ), 12); the intensity is Σₛ table[aₛ] with table
// [8, 7, 4, 0, −4, −7, −8, −7, −4, 0, 4, 7]; c is a bright node exactly when every aₛ is 0 (equivalently the intensity
// is 8 · sources). A source's own cell has distance 0 and index φ. Woven: every target a node and no forbidden cell a
// node; `judge` reports `impossible` on a `certifiedImpossible` level, before the field.
//
// Malformed states (contract): a state with fewer cells or phases than sources takes the level's start values for the
// missing ones, extra entries are dropped, every phase is wrapped modulo 12 (−1 reads as 11). A distance that
// overflows (reported as distance −1) or an index that overflows gives arrival 6 and intensity contribution −8, never
// a node. `cell`, `readout`, `judge`, `physicalJudge`, `readoutHash` and `describe` never trap; `moves` lists nothing
// for a state whose list lengths differ from the source count, and `applied` refuses every move there.
//
// Moves (decision 5; FR-R03G1801-010): per source k in order, if movable, each axis in `LatticeAxis` order whose
// target cell is inside the lattice and holds no rock and no source; then, if tunable, turn (k, +1) and (k, −1).
// Targets and forbidden cells do not block. `applied` returns nil for any move not in `moves(level, state)`.
//
// Constraint form (decision 7; research S4): the variables are, per source in order, its cell index (if movable,
// domain the cell count, x fastest) and then its phase (if tunable, domain 12). A value outside its domain leaves its
// variable undecided; entries past the variables are ignored. A source is decided once all its variables are (an
// anchored source's cell and a locked source's phase come from the start). Constraint 0: a decided source on a rock or
// on the cell of another decided source; 1: a target that some decided source reaches with a non-zero arrival; 2: a
// forbidden cell every source reaches at arrival 0, all sources decided. `firstViolation` reports the smallest, nil
// when nothing decided fails, so a full prefix is nil exactly when the placement is legal and woven.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "lattice <sx>,<sy>,<sz> lambda <λ>" + LF + "sources " + per
// source "<i>:<x>,<y>,<z>p<φ>" (+ "a" anchored, + "l" locked) joined by ";" + LF + "nodes " + node cells "<x>,<y>,<z>"
// in cells order joined by ";" + LF + "intensity " + every cell's intensity joined by "," + LF + "targets " + per
// target "<i>:l|d" joined by ";" + LF + "forbidden " + per forbidden cell "<i>:b|q" joined by ";" + LF +
// "judgement " + the physical judgement's canonical text + LF. Digest: `ReachableDigest` from the start, successors
// the `moves` of each state applied in order, one line "<line> <judge canonicalText>" + LF per state; nil above
// 4,096 states.

import VisualCoreMath
import VisualCoreSimulation

/// What one lattice cell shows at a weave state.
///
/// Range: one distance and one arrival per source; intensity −32 … 32. Cost: O(1) per member. Deterministic.
public struct WeaveCellReadout: Sendable, Hashable {
    /// The cell.
    public let cell: GridPoint
    /// The Manhattan distance from every source to the cell, in source order (0 … 9 inside a checked lattice; −1 when
    /// the distance of a malformed state overflows).
    public let distances: [Int]
    /// The arrival index of every source, (waveNumber · d + φ) mod 12, 0 … 11, in source order (6 on overflow).
    public let arrivals: [Int]
    /// The intensity Σ table[arrival] over the cosine table (scale 8): −8 · sources … 8 · sources.
    public let intensity: Int
    /// Whether the cell is a bright node: every arrival is 0.
    public let isNode: Bool

    /// The readout of a cell, unchecked. Cost: O(1).
    public init(cell: GridPoint, distances: [Int], arrivals: [Int], intensity: Int, isNode: Bool) {
        self.cell = cell
        self.distances = distances
        self.arrivals = arrivals
        self.intensity = intensity
        self.isNode = isNode
    }
}

/// The state of a marked cell: a target is lit (a node) or dark; a forbidden cell is burning (a node) or quiet.
///
/// Cost: O(1) per member. Deterministic.
public enum WeaveMarkState: Sendable, Hashable {
    /// A target that is a bright node.
    case lit
    /// A target that is not a node.
    case dark
    /// A forbidden cell that is a bright node.
    case burning
    /// A forbidden cell that is not a node.
    case quiet

    /// The stable one-letter text: "l", "d", "b" or "q". Cost: O(1). Deterministic.
    public var text: String {
        switch self {
        case .lit: return "l"
        case .dark: return "d"
        case .burning: return "b"
        case .quiet: return "q"
        }
    }
}

/// What the lattice shows at a weave state: every cell, every target and every forbidden cell.
///
/// Cost: O(1) per stored member. Deterministic.
public struct WavefrontReadout: Sendable, Equatable {
    /// Every lattice cell, in the level's cells order (x fastest).
    public let cells: [WeaveCellReadout]
    /// Every target in target order: lit or dark.
    public let targets: [WeaveMarkState]
    /// Every forbidden cell in stored order: burning or quiet.
    public let forbidden: [WeaveMarkState]

    /// The readout of `cells`, `targets` and `forbidden`, unchecked. Cost: O(1).
    public init(cells: [WeaveCellReadout], targets: [WeaveMarkState], forbidden: [WeaveMarkState]) {
        self.cells = cells
        self.targets = targets
        self.forbidden = forbidden
    }

    /// The node cells, in cells order. Cost: O(cells). Deterministic.
    public var nodes: [GridPoint] {
        var result: [GridPoint] = []
        for shown in cells where shown.isNode { result.append(shown.cell) }
        return result
    }
}

/// The verdict on a weave state: woven, the missing targets and burning forbidden cells, or impossible.
///
/// Cost: O(1). Deterministic.
public enum WeaveJudgement: Sendable, Hashable {
    /// Every target is a node and no forbidden cell is.
    case woven
    /// `missing`: the targets that are not nodes; `burning`: the forbidden cells that are. Each ascending, not both
    /// empty.
    case unwoven(missing: [Int], burning: [Int])
    /// The level carries `certifiedImpossible`: no placement weaves it.
    case impossible

    /// The stable text: "woven", "impossible" or "unwoven:" + the missing targets joined by "," + ":" + the burning
    /// forbidden cells (an empty list is empty text, for example "unwoven:0,1,2:" or "unwoven::0").
    /// Cost: O(targets + forbidden). Deterministic.
    public var canonicalText: String {
        switch self {
        case .woven:
            return "woven"
        case let .unwoven(missing, burning):
            let head: String = "unwoven:" + CurriculumText.joined(missing)
            return head + ":" + CurriculumText.joined(burning)
        case .impossible:
            return "impossible"
        }
    }
}

/// One move of the puzzle: a source steps one cell along an axis, or its phase dial turns one twelfth.
///
/// Synthesized `Codable`. Cost: O(1). Deterministic.
public enum WeaveMove: Sendable, Hashable, Codable {
    /// Source `source` steps one cell along `axis`.
    case move(source: Int, axis: LatticeAxis)
    /// The phase dial of source `turn.control` turns by `turn.direction` (+1 or −1), wrapping round 12.
    case turn(DialTurn)
}

/// The exact interference field and judgement of a Wavefront Weaver level at a weave state (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum WavefrontWeaverField {
    /// The number of constraints of the constraint form: 0 placement, 1 a target out of phase, 2 a forbidden node.
    static let constraints: Int = 3

    /// The arrival used when a distance or an index overflows: 6, the half turn (table entry −8, never a node).
    static let overflowArrival: Int = 6

    /// The cosine table of the field: `CyclicProfile.cosineTable(steps: 12, scale: 8)`, exactly
    /// [8, 7, 4, 0, −4, −7, −8, −7, −4, 0, 4, 7]. Computed once; deterministic.
    public static let cosineTable: [Int] = {
        guard let table = CyclicProfile.cosineTable(steps: WavefrontWeaverLevel.steps,
                                                    scale: WavefrontWeaverLevel.scale) else {
            preconditionFailure("12 steps at scale 8 lie in the table's range")
        }
        return table
    }()

    /// The readout of `cell` at `state`: every source's distance and arrival, the intensity and the node flag (see
    /// the file header; malformed states are normalized first). Any cell is accepted, inside the lattice or not.
    ///
    /// Cost: O(sources), at most 4 terms. Deterministic; never traps.
    public static func cell(_ level: WavefrontWeaverLevel, _ state: WeaveState,
                            at cell: GridPoint) -> WeaveCellReadout {
        let normal: WeaveState = normalized(level, state)
        return readCell(level, normal, cell)
    }

    /// The readout: every lattice cell in cells order, every target (lit or dark) and every forbidden cell (burning
    /// or quiet).
    ///
    /// Cost: O(cells · sources + targets + forbidden), at most 64 · 4 cell terms. Deterministic; never traps.
    public static func readout(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WavefrontReadout {
        let normal: WeaveState = normalized(level, state)
        var cells: [WeaveCellReadout] = []
        for place in level.cells { cells.append(readCell(level, normal, place)) }
        var targets: [WeaveMarkState] = []
        for target in level.targetCells {
            targets.append(readCell(level, normal, WavefrontWeaverLevel.point(target)).isNode ? .lit : .dark)
        }
        var forbidden: [WeaveMarkState] = []
        for cell in level.forbiddenCells {
            forbidden.append(readCell(level, normal, WavefrontWeaverLevel.point(cell)).isNode ? .burning : .quiet)
        }
        return WavefrontReadout(cells: cells, targets: targets, forbidden: forbidden)
    }

    /// The verdict on `state`: ``WeaveJudgement/impossible`` on a `certifiedImpossible` level (before the field),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic.
    public static func judge(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WeaveJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, state)
    }

    /// The verdict of the field alone, ignoring `certifiedImpossible`: woven when every target is a node and no
    /// forbidden cell is, else unwoven with the missing targets and burning forbidden cells, each ascending. Never
    /// ``WeaveJudgement/impossible``.
    ///
    /// Cost: O((targets + forbidden) · sources), at most 16 · 4 terms. Deterministic; never traps.
    public static func physicalJudge(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WeaveJudgement {
        let normal: WeaveState = normalized(level, state)
        var missing: [Int] = []
        for index in 0..<level.targetCells.count {
            let place: GridPoint = WavefrontWeaverLevel.point(level.targetCells[index])
            if !readCell(level, normal, place).isNode { missing.append(index) }
        }
        var burning: [Int] = []
        for index in 0..<level.forbiddenCells.count {
            let place: GridPoint = WavefrontWeaverLevel.point(level.forbiddenCells[index])
            if readCell(level, normal, place).isNode { burning.append(index) }
        }
        if missing.isEmpty && burning.isEmpty { return .woven }
        return .unwoven(missing: missing, burning: burning)
    }

    /// The moves the level allows at `state`: per source k in order, if movable, each axis in `LatticeAxis` order
    /// whose target cell is inside the lattice and holds no rock and no source; then, if tunable, turn (k, +1) and
    /// turn (k, −1). At most 4 · (6 + 2) = 32 moves; none for a state whose cell or phase list does not hold one
    /// entry per source.
    ///
    /// Cost: O(sources · 6 · (rocks + sources)). Deterministic; never traps.
    public static func moves(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> [WeaveMove] {
        let count: Int = level.sourceCells.count
        guard state.positions.count == count, state.phases.count == count else { return [] }
        let box: GridPoint = level.latticeSize
        var result: [WeaveMove] = []
        for source in 0..<count {
            if !level.anchored.contains(source) {
                for axis in LatticeAxis.allCases {
                    guard let next = state.positions[source].stepped(along: axis), next.isInside(size: box),
                          !level.isRock(next), !state.positions.contains(next) else { continue }
                    result.append(.move(source: source, axis: axis))
                }
            }
            if !level.locked.contains(source) {
                for direction in [1, -1] {
                    if let turn = DialTurn(control: source, direction: direction) { result.append(.turn(turn)) }
                }
            }
        }
        return result
    }

    /// `state` after `move`: the source stepped one cell along the axis (`GridPoint.stepped(along:)`), or its phase
    /// turned by ±1 and wrapped (`RingTurns.stepped`: 11 + 1 → 0, 0 − 1 → 11). Nil for any move not in
    /// ``moves(_:_:)`` of `state`: an unknown source, an anchored source's move, a locked source's turn, a blocked
    /// cell (rock, source or lattice edge) or a malformed state.
    ///
    /// Cost: as ``moves(_:_:)``. Deterministic; never traps.
    public static func applied(_ level: WavefrontWeaverLevel, _ state: WeaveState,
                               _ move: WeaveMove) -> WeaveState? {
        guard moves(level, state).contains(move) else { return nil }
        return successor(state, move)
    }

    /// The number of constraints of the constraint form: 3 (0 a source on a rock or another source, 1 a target out
    /// of phase, 2 a forbidden node). Cost: O(1).
    public static func constraintCount(_ level: WavefrontWeaverLevel) -> Int {
        constraints
    }

    /// The domain size of every search variable, per source in order: the cell count if the source is movable, then
    /// 12 if it is tunable (for example [18, 18, 12] for the certified fixture).
    ///
    /// Cost: O(sources · (anchored + locked)). Deterministic.
    public static func domainSizes(_ level: WavefrontWeaverLevel) -> [Int] {
        let cellCount: Int = level.cells.count
        var result: [Int] = []
        for source in 0..<level.sourceCells.count {
            if !level.anchored.contains(source) { result.append(cellCount) }
            if !level.locked.contains(source) { result.append(WavefrontWeaverLevel.steps) }
        }
        return result
    }

    /// The full state of the value vector `values` (one value per variable of ``domainSizes(_:)``, in order): each
    /// movable source at the cell of its index, each tunable source at its phase, the rest at their start values.
    /// Nil unless `values` has one entry per variable, each inside its domain. Legality (rocks, shared cells) is not
    /// checked; that is constraint 0.
    ///
    /// Cost: O(cells + sources). Deterministic.
    public static func state(_ level: WavefrontWeaverLevel, values: [Int]) -> WeaveState? {
        let sizes: [Int] = domainSizes(level)
        guard values.count == sizes.count else { return nil }
        for position in 0..<sizes.count where values[position] < 0 || values[position] >= sizes[position] {
            return nil
        }
        let decoded: (positions: [GridPoint?], phases: [Int?]) = decode(level, prefix: values)
        let start: WeaveState = level.startState
        var positions: [GridPoint] = []
        var phases: [Int] = []
        for source in 0..<level.sourceCells.count {
            positions.append(decoded.positions[source] ?? start.positions[source])
            phases.append(decoded.phases[source] ?? start.phases[source])
        }
        return WeaveState(positions: positions, phases: phases)
    }

    /// The smallest constraint the decided sources violate at search prefix `prefix` (see the file header): 0 a
    /// decided source on a rock or another decided source's cell, otherwise 1 a target some decided source reaches out
    /// of phase, otherwise 2 a forbidden cell every source reaches in phase (all decided), otherwise nil. On a full
    /// prefix nil exactly when the placement is legal and woven (`certifiedImpossible` ignored).
    ///
    /// Cost: O(sources² + (targets + forbidden) · sources). Deterministic; never traps.
    public static func firstViolation(_ level: WavefrontWeaverLevel, prefix: [Int]) -> Int? {
        let found: [Bool] = violations(level, prefix: prefix)
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether the decided sources at search prefix `prefix` violate constraint `constraint` (see the file header).
    /// False for a constraint outside 0 ..< 3. True for every constraint ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: as ``firstViolation(_:prefix:)``. Deterministic; never traps.
    public static func violates(_ level: WavefrontWeaverLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints else { return false }
        return violations(level, prefix: prefix)[constraint]
    }

    /// The id of source `source`: "s<k>" for every source k in 0 … n − 1, anchored and locked ones included; nil
    /// outside the sources. Cost: O(1). Deterministic.
    public static func sourceID(_ level: WavefrontWeaverLevel, source: Int) -> String? {
        guard source >= 0, source < level.sourceCells.count else { return nil }
        return "s" + String(source)
    }

    /// The source of id `id`: "s" followed by a canonical source index (no sign, no leading zero, no other
    /// character) in 0 … n − 1; nil for any other text. Exactly the inverse of ``sourceID(_:source:)``.
    /// Cost: O(length of `id`). Deterministic.
    public static func source(_ level: WavefrontWeaverLevel, id: String) -> Int? {
        guard id.first == "s" else { return nil }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let source = CurriculumText.canonicalInteger(digits), source >= 0,
              source < level.sourceCells.count else { return nil }
        return source
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header: the
    /// lattice line, every source, the nodes, every intensity, every target, every forbidden cell and the
    /// ``physicalJudge(_:_:)`` canonical text, each on its own LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform; never traps.
    public static func readoutHash(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> String {
        let normal: WeaveState = normalized(level, state)
        let shown: WavefrontReadout = readout(level, normal)
        var sources: [String] = []
        for index in 0..<normal.positions.count {
            let cell: GridPoint = normal.positions[index]
            var part: String = "\(index):\(cell.x),\(cell.y),\(cell.z)p\(normal.phases[index])"
            if level.anchored.contains(index) { part += "a" }
            if level.locked.contains(index) { part += "l" }
            sources.append(part)
        }
        var nodes: [String] = []
        for cell in shown.nodes { nodes.append("\(cell.x),\(cell.y),\(cell.z)") }
        var intensities: [Int] = []
        for cell in shown.cells { intensities.append(cell.intensity) }
        var targets: [String] = []
        for index in 0..<shown.targets.count { targets.append("\(index):" + shown.targets[index].text) }
        var forbidden: [String] = []
        for index in 0..<shown.forbidden.count { forbidden.append("\(index):" + shown.forbidden[index].text) }
        let size: GridPoint = level.latticeSize
        var text: String = "lattice \(size.x),\(size.y),\(size.z) lambda \(level.wavelength)\n"
        text += "sources " + sources.joined(separator: ";") + "\n"
        text += "nodes " + nodes.joined(separator: ";") + "\n"
        text += "intensity " + CurriculumText.joined(intensities) + "\n"
        text += "targets " + targets.joined(separator: ";") + "\n"
        text += "forbidden " + forbidden.joined(separator: ";") + "\n"
        text += "judgement " + physicalJudge(level, normal).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per state reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``moves(_:_:)`` of each state applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// more than 4,096 states are reachable (the certified fixture has 3,264).
    ///
    /// Cost: O(states · (moves · (rocks + sources) + judgement)), at most 4,097 states. Deterministic and identical
    /// on every platform.
    public static func judgementDigest(_ level: WavefrontWeaverLevel) -> String? {
        ReachableDigest.sha256(from: level.startState, limit: WavefrontWeaverLevel.digestLimit, line: { state in
            state.line + " " + judge(level, state).canonicalText + "\n"
        }, successors: { state in
            var next: [WeaveState] = []
            for move in moves(level, state) { next.append(successor(state, move)) }
            return next
        })
    }

    /// A short text of target `target` at `state`, readable without colour: "target <i> at (x, y, z): " +
    /// "bright node" or "dark, not a node" + "; arrivals " + per source "source <k> <a>/12" joined by ", " (the arrival
    /// index in twelfths of a turn). "" for an index outside the targets.
    ///
    /// Cost: O(sources). Deterministic; never traps.
    public static func describe(_ level: WavefrontWeaverLevel, _ state: WeaveState, target: Int) -> String {
        guard target >= 0, target < level.targetCells.count else { return "" }
        let stored: [Int] = level.targetCells[target]
        let shown: WeaveCellReadout = cell(level, state, at: WavefrontWeaverLevel.point(stored))
        let head: String = "target \(target) at " + place(stored) + ": "
        let verdict: String = shown.isNode ? "bright node" : "dark, not a node"
        return head + verdict + arrivalText(shown)
    }

    /// A short text of forbidden cell `forbidden` at `state`: "forbidden cell <i> at (x, y, z): " + "burning, a
    /// bright node" or "quiet, not a node" + "; arrivals " + per source "source <k> <a>/12" joined by ", ". "" for an
    /// index outside the forbidden cells.
    ///
    /// Cost: O(sources). Deterministic; never traps.
    public static func describe(_ level: WavefrontWeaverLevel, _ state: WeaveState, forbidden: Int) -> String {
        guard forbidden >= 0, forbidden < level.forbiddenCells.count else { return "" }
        let stored: [Int] = level.forbiddenCells[forbidden]
        let shown: WeaveCellReadout = cell(level, state, at: WavefrontWeaverLevel.point(stored))
        let head: String = "forbidden cell \(forbidden) at " + place(stored) + ": "
        let verdict: String = shown.isNode ? "burning, a bright node" : "quiet, not a node"
        return head + verdict + arrivalText(shown)
    }

    /// A short text of source `source` at `state`: "source <k> at (x, y, z): phase <φ>/12" + ", anchored" or
    /// ", movable" + ", locked" or ", tunable" (the normalized cell and phase of a malformed state). "" for an index
    /// outside the sources.
    ///
    /// Cost: O(sources + anchored + locked). Deterministic; never traps.
    public static func describe(_ level: WavefrontWeaverLevel, _ state: WeaveState, source: Int) -> String {
        guard source >= 0, source < level.sourceCells.count else { return "" }
        let normal: WeaveState = normalized(level, state)
        let cell: GridPoint = normal.positions[source]
        let head: String = "source \(source) at (\(cell.x), \(cell.y), \(cell.z)): phase \(normal.phases[source])/12"
        let motion: String = level.anchored.contains(source) ? ", anchored" : ", movable"
        let dial: String = level.locked.contains(source) ? ", locked" : ", tunable"
        return head + motion + dial
    }

    // MARK: Helpers

    /// One cell and one phase per source: the state's entry, or the level's start value where the state is too
    /// short; extra entries are dropped; every phase wrapped modulo 12 (`RingTurns.wrapped`).
    static func normalized(_ level: WavefrontWeaverLevel, _ state: WeaveState) -> WeaveState {
        let start: WeaveState = level.startState
        var positions: [GridPoint] = []
        var phases: [Int] = []
        for source in 0..<start.positions.count {
            positions.append(source < state.positions.count ? state.positions[source] : start.positions[source])
            let raw: Int = source < state.phases.count ? state.phases[source] : start.phases[source]
            phases.append(RingTurns.wrapped(raw, count: WavefrontWeaverLevel.steps))
        }
        return WeaveState(positions: positions, phases: phases)
    }

    /// The readout of `place` for a normalized state: distances by `manhattanDistance` (−1 on overflow), arrivals by
    /// `travelIndex` wrapped modulo 12 (6 on overflow), the intensity by `weightedSum` over ``cosineTable``.
    static func readCell(_ level: WavefrontWeaverLevel, _ normal: WeaveState,
                         _ place: GridPoint) -> WeaveCellReadout {
        let waveNumber: Int = level.waveNumber
        var distances: [Int] = []
        var arrivals: [Int] = []
        var node: Bool = true
        for source in 0..<min(normal.positions.count, normal.phases.count) {
            var arrival: Int = overflowArrival
            let travelled: Int? = normal.positions[source].manhattanDistance(to: place)
            if let distance = travelled,
               let index = CyclicProfile.travelIndex(waveNumber: waveNumber, distance: distance,
                                                     offset: normal.phases[source]) {
                arrival = RingTurns.wrapped(index, count: WavefrontWeaverLevel.steps)
            }
            distances.append(travelled ?? -1)
            arrivals.append(arrival)
            if arrival != 0 { node = false }
        }
        let weights: [Int] = Array(repeating: 1, count: arrivals.count)
        let intensity: Int = CyclicProfile.weightedSum(table: cosineTable, weights: weights, indices: arrivals) ?? 0
        return WeaveCellReadout(cell: place, distances: distances, arrivals: arrivals, intensity: intensity,
                                isNode: node)
    }

    /// `state` after `move`, unchecked (callers pass a move of ``moves(_:_:)``, so the source and the step exist).
    static func successor(_ state: WeaveState, _ move: WeaveMove) -> WeaveState {
        var positions: [GridPoint] = state.positions
        var phases: [Int] = state.phases
        switch move {
        case let .move(source, axis):
            if let next = positions[source].stepped(along: axis) { positions[source] = next }
        case let .turn(turn):
            let current: Int = RingTurns.wrapped(phases[turn.control], count: WavefrontWeaverLevel.steps)
            phases[turn.control] = RingTurns.stepped(current, direction: turn.direction,
                                                     count: WavefrontWeaverLevel.steps)
        }
        return WeaveState(positions: positions, phases: phases)
    }

    /// The cell and phase each source has at search prefix `prefix` (nil where undecided by the prefix; anchored
    /// cells and locked phases are nil here and come from the start).
    static func decode(_ level: WavefrontWeaverLevel, prefix: [Int]) -> (positions: [GridPoint?], phases: [Int?]) {
        let cells: [GridPoint] = level.cells
        let count: Int = level.sourceCells.count
        var positions: [GridPoint?] = Array(repeating: nil, count: count)
        var phases: [Int?] = Array(repeating: nil, count: count)
        var slot: Int = 0
        for source in 0..<count {
            if !level.anchored.contains(source) {
                if slot < prefix.count, prefix[slot] >= 0, prefix[slot] < cells.count {
                    positions[source] = cells[prefix[slot]]
                }
                slot += 1
            }
            if !level.locked.contains(source) {
                if slot < prefix.count, prefix[slot] >= 0, prefix[slot] < WavefrontWeaverLevel.steps {
                    phases[source] = prefix[slot]
                }
                slot += 1
            }
        }
        return (positions, phases)
    }

    /// The three constraint flags (placement, target out of phase, forbidden node) of the sources `prefix` decides.
    private static func violations(_ level: WavefrontWeaverLevel, prefix: [Int]) -> [Bool] {
        let decoded: (positions: [GridPoint?], phases: [Int?]) = decode(level, prefix: prefix)
        let start: WeaveState = level.startState
        var decidedSources: [Int] = []
        var positions: [GridPoint] = []
        var phases: [Int] = []
        for source in 0..<start.positions.count {
            let movable: Bool = !level.anchored.contains(source)
            let tunable: Bool = !level.locked.contains(source)
            let cell: GridPoint? = movable ? decoded.positions[source] : start.positions[source]
            let phase: Int? = tunable ? decoded.phases[source] : start.phases[source]
            guard let decidedCell = cell, let decidedPhase = phase else { continue }
            decidedSources.append(source)
            positions.append(decidedCell)
            phases.append(decidedPhase)
        }
        var flags: [Bool] = [false, false, false]
        for index in 0..<positions.count {
            if level.isRock(positions[index]) { flags[0] = true }
            for other in 0..<index where positions[other] == positions[index] { flags[0] = true }
        }
        let decided: WeaveState = WeaveState(positions: positions, phases: phases)
        for target in level.targetCells {
            let shown: WeaveCellReadout = readCell(level, decided, WavefrontWeaverLevel.point(target))
            for arrival in shown.arrivals where arrival != 0 { flags[1] = true }
        }
        if decidedSources.count == start.positions.count {
            for cell in level.forbiddenCells where readCell(level, decided, WavefrontWeaverLevel.point(cell)).isNode {
                flags[2] = true
            }
        }
        return flags
    }

    /// The arrival suffix of a description: "; arrivals " + per source "source <k> <a>/12" joined by ", ".
    static func arrivalText(_ shown: WeaveCellReadout) -> String {
        var parts: [String] = []
        for index in 0..<shown.arrivals.count { parts.append("source \(index) \(shown.arrivals[index])/12") }
        return "; arrivals " + parts.joined(separator: ", ")
    }

    /// A stored cell as "(x, y, z)".
    static func place(_ cell: [Int]) -> String {
        var parts: [String] = []
        for value in cell { parts.append(String(value)) }
        return "(" + parts.joined(separator: ", ") + ")"
    }
}
