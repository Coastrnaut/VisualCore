// WavefrontWeaverTestFixtures — feature R03-G18-01 T-R03G1801-006 (agent B). The fixed levels shared by every test
// file of `WavefrontWeaverCoreTests` (level, field, play, puzzle and counterexample tests), the pin check, a small
// deterministic LCG (seed 1) and an independent plain evaluation of the rules: its own |Δx| + |Δy| + |Δz|, its own
// literal cosine values, its own ((k · d + φ) % 12 + 12) % 12, its own six offset triples and free-cell test, its own
// judgement text, its own constraint decoding and its own breadth-first walk of every reachable state, written without
// `manhattanDistance`, `travelIndex`, `weightedSum`, `LatticeAxis`, `stepped`, `isInside`, `RingTurns` or the kernel's
// helpers, so the tests compare two separate evaluations.
//
// Public names (binding for agents C and D, brief of R03-G18-01):
// - Levels (each `static func <name>() throws(WavefrontWeaverError) -> WavefrontWeaverLevel`):
//   `WeaverFixtures.fxSmall()`, `cxParity()`, `cxCoherence()`, `cxWrap()`, `line()`, `tall()`, `slab()`, `duo()`,
//   `cube()`, `lineLong()`; `fixtures()` (all ten, in that order) and `ids`.
// - States: `state(_ cells:, _ phases:)`, `fxSolution`.
// - Helpers: `checkPin(_ label: String, _ actual: String, _ pinned: String)`, `LCG` (`init(seed:)`, `next(below:)`),
//   `plainCells`, `plainArrivals`, `plainIntensity`, `plainIsNode`, `plainJudge`, `plainVerdict`, `plainLine`,
//   `plainMoves`, `plainApplied`, `plainReachable`, `plainDepths`, `plainFlags`, `plainFirstViolation`.
//
// The ten fixed levels (cells [x, y, z]; every one valid under data-model.md, its start not woven — checked with the
// independent Python model, 2026-12-23):
// - r03-g18-fx-small, the certified fixture of the spec (3 × 3 × 2, λ 3; 3,264 reachable states, one woven);
// - r03-g18-cx-parity, counterexample 1 (`certifiedImpossible`; 36 states, none woven);
// - r03-g18-cx-coherence, counterexample 2 (144 states, one woven: both phases 11);
// - r03-g18-cx-wrap, counterexample 3 (2 cells; 12 states, one woven: phase 11);
// - r03-g18-line (3 × 1 × 1; 12 states, one woven: phase 4, 4 steps away);
// - r03-g18-tall (1 × 1 × 4; `certifiedImpossible`, 72 states, none woven);
// - r03-g18-slab (4 × 3 × 1; `certifiedImpossible`, 1,296 states, none woven);
// - r03-g18-duo (3 × 3 × 2; more than 4,096 reachable states; 14 legal woven placements);
// - r03-g18-cube (every maximum at once: 64 cells, 4 sources, 16 rocks, 8 targets, 8 forbidden cells, budget 60;
//   `certifiedImpossible`; more than 4,096 reachable states);
// - r03-g18-line-long (r03-g18-line with budget 60, the budget's maximum).
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

/// The fixed levels and the independent evaluation shared by every test file of `WavefrontWeaverCoreTests`.
enum WeaverFixtures {
    typealias Level = WavefrontWeaverLevel
    typealias E = WavefrontWeaverError

    /// Compares `actual` with `pinned`; a pin that is still "RECORD" prints the value and records an Issue, so no
    /// placeholder can pass.
    static func checkPin(_ label: String, _ actual: String, _ pinned: String) {
        if pinned == "RECORD" {
            print("WavefrontWeaverCoreTests pin \(label): \(actual)")
            Issue.record("pin \(label) not pinned yet: \(actual)")
        } else {
            #expect(actual == pinned, "pinned \(label)")
        }
    }

    // MARK: The certified fixture and the counterexamples

    /// r03-g18-fx-small (the certified fixture, spec §Certified fixture): a 3 × 3 × 2 lattice, λ 3, budget 10; source
    /// 0 at (0, 0, 1) phase 4, movable, locked; source 1 at (2, 0, 0) phase 10, movable, tunable; rock (0, 1, 1);
    /// targets (2, 2, 0), (0, 1, 0), (1, 1, 1); forbidden (2, 1, 1). The start reads unwoven:0,1,2:; only
    /// ``fxSolution`` weaves.
    static func fxSmall() throws(E) -> Level {
        try Level(id: "r03-g18-fx-small", size: [3, 3, 2], wavelength: 3, sourceCells: [[0, 0, 1], [2, 0, 0]],
                  sourcePhases: [4, 10], anchored: [], locked: [0], rockCells: [[0, 1, 1]],
                  targetCells: [[2, 2, 0], [0, 1, 0], [1, 1, 1]], forbiddenCells: [[2, 1, 1]], budget: 10)
    }

    /// The only woven state of r03-g18-fx-small: source 0 where it starts (phase 4), source 1 at (2, 2, 0) phase 0.
    static let fxSolution: WeaveState = state([[0, 0, 1], [2, 2, 0]], [4, 0])

    /// r03-g18-cx-parity (counterexample 1): 3 × 1 × 1, λ 2; source 0 at (0, 0, 0) phase 0, movable and tunable;
    /// targets (1, 0, 0), (2, 0, 0); budget 10; `certifiedImpossible`. All 36 states fail; the start reads
    /// unwoven:0: physically.
    static func cxParity() throws(E) -> Level {
        try Level(id: "r03-g18-cx-parity", size: [3, 1, 1], wavelength: 2, sourceCells: [[0, 0, 0]],
                  sourcePhases: [0], targetCells: [[1, 0, 0], [2, 0, 0]], budget: 10, certifiedImpossible: true)
    }

    /// r03-g18-cx-coherence (counterexample 2): 3 × 1 × 1, λ 12; source 0 at (0, 0, 0) phase 11, source 1 at
    /// (2, 0, 0) phase 0, both anchored, both tunable; target (1, 0, 0); budget 10. The start reads unwoven:0: with
    /// target intensity 15; only both phases 11 weave.
    static func cxCoherence() throws(E) -> Level {
        try Level(id: "r03-g18-cx-coherence", size: [3, 1, 1], wavelength: 12, sourceCells: [[0, 0, 0], [2, 0, 0]],
                  sourcePhases: [11, 0], anchored: [0, 1], targetCells: [[1, 0, 0]], budget: 10)
    }

    /// r03-g18-cx-wrap (counterexample 3): 2 × 1 × 1, λ 12; source 0 at (0, 0, 0) phase 0, anchored, tunable; target
    /// (1, 0, 0); budget 5. The start reads unwoven:0:; only phase 11 weaves (0 − 1 wraps to 11).
    static func cxWrap() throws(E) -> Level {
        try Level(id: "r03-g18-cx-wrap", size: [2, 1, 1], wavelength: 12, sourceCells: [[0, 0, 0]],
                  sourcePhases: [0], anchored: [0], targetCells: [[1, 0, 0]], budget: 5)
    }

    // MARK: Further levels

    /// r03-g18-line: 3 × 1 × 1, λ 3; source (0, 0, 0) phase 0, anchored, tunable; target (2, 0, 0); budget 5. The
    /// start reads unwoven:0:; 12 reachable states, one woven (phase 4, 4 steps away by one sequence).
    static func line() throws(E) -> Level {
        try Level(id: "r03-g18-line", size: [3, 1, 1], wavelength: 3, sourceCells: [[0, 0, 0]], sourcePhases: [0],
                  anchored: [0], targetCells: [[2, 0, 0]], budget: 5)
    }

    /// r03-g18-tall: 1 × 1 × 4, λ 4; sources (0, 0, 0) phase 0 and (0, 0, 3) phase 3; source 0 locked; targets
    /// (0, 0, 1), (0, 0, 2) (neighbours); budget 8; `certifiedImpossible` (72 reachable states, none woven).
    static func tall() throws(E) -> Level {
        try Level(id: "r03-g18-tall", size: [1, 1, 4], wavelength: 4, sourceCells: [[0, 0, 0], [0, 0, 3]],
                  sourcePhases: [0, 3], locked: [0], targetCells: [[0, 0, 1], [0, 0, 2]], budget: 8,
                  certifiedImpossible: true)
    }

    /// r03-g18-slab: 4 × 3 × 1, λ 6; sources (0, 0, 0) phase 0 and (3, 2, 0) phase 0; source 1 anchored; targets
    /// (1, 1, 0), (2, 1, 0); forbidden (0, 2, 0); rocks (3, 0, 0), (1, 0, 0); budget 12; `certifiedImpossible`
    /// (1,296 reachable states, none woven).
    static func slab() throws(E) -> Level {
        try Level(id: "r03-g18-slab", size: [4, 3, 1], wavelength: 6, sourceCells: [[0, 0, 0], [3, 2, 0]],
                  sourcePhases: [0, 0], anchored: [1], rockCells: [[3, 0, 0], [1, 0, 0]],
                  targetCells: [[1, 1, 0], [2, 1, 0]], forbiddenCells: [[0, 2, 0]], budget: 12,
                  certifiedImpossible: true)
    }

    /// r03-g18-duo: 3 × 3 × 2, λ 3; sources (0, 0, 0) phase 5 and (2, 2, 1) phase 7, both free; targets (1, 1, 0),
    /// (2, 0, 1); forbidden (1, 2, 1); rocks (1, 0, 0), (0, 2, 1); budget 20 (more than 4,096 reachable states, so
    /// its digest is nil; 14 legal woven placements).
    static func duo() throws(E) -> Level {
        try Level(id: "r03-g18-duo", size: [3, 3, 2], wavelength: 3, sourceCells: [[0, 0, 0], [2, 2, 1]],
                  sourcePhases: [5, 7], rockCells: [[1, 0, 0], [0, 2, 1]], targetCells: [[1, 1, 0], [2, 0, 1]],
                  forbiddenCells: [[1, 2, 1]], budget: 20)
    }

    /// The 8 targets of r03-g18-cube, in stored order.
    static let cubeTargets: [[Int]] = [
        [1, 1, 1], [2, 2, 2], [1, 2, 1], [2, 1, 2], [1, 1, 2], [2, 2, 1], [1, 2, 2], [2, 1, 1],
    ]

    /// The 8 forbidden cells of r03-g18-cube, in stored order.
    static let cubeForbidden: [[Int]] = [
        [0, 0, 3], [3, 3, 0], [0, 3, 3], [3, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1], [2, 3, 3],
    ]

    /// The 16 rocks of r03-g18-cube, in stored order.
    static let cubeRocks: [[Int]] = [
        [1, 3, 0], [2, 0, 0], [0, 2, 0], [3, 1, 0], [0, 0, 2], [3, 3, 1], [1, 3, 3], [3, 2, 3],
        [0, 1, 3], [2, 0, 3], [3, 0, 1], [1, 0, 3], [0, 3, 2], [2, 3, 0], [3, 1, 3], [0, 2, 2],
    ]

    /// r03-g18-cube (every maximum at once): 4 × 4 × 4 = 64 cells, λ 12; sources (0, 0, 0) 0, (3, 3, 3) 3,
    /// (0, 3, 0) 6, (3, 0, 3) 9; anchored 0, 2; locked 1, 3; 8 targets (``cubeTargets``), 8 forbidden cells
    /// (``cubeForbidden``), 16 rocks (``cubeRocks``); budget 60; `certifiedImpossible` (no legal placement weaves;
    /// more than 4,096 reachable states). The start reads unwoven:0,1,2,3,4,5,6,7: physically.
    static func cube() throws(E) -> Level {
        try Level(id: "r03-g18-cube", size: [4, 4, 4], wavelength: 12,
                  sourceCells: [[0, 0, 0], [3, 3, 3], [0, 3, 0], [3, 0, 3]], sourcePhases: [0, 3, 6, 9],
                  anchored: [0, 2], locked: [1, 3], rockCells: cubeRocks, targetCells: cubeTargets,
                  forbiddenCells: cubeForbidden, budget: 60, certifiedImpossible: true)
    }

    /// r03-g18-line-long: r03-g18-line with budget 60 (the budget's maximum).
    static func lineLong() throws(E) -> Level {
        try Level(id: "r03-g18-line-long", size: [3, 1, 1], wavelength: 3, sourceCells: [[0, 0, 0]],
                  sourcePhases: [0], anchored: [0], targetCells: [[2, 0, 0]], budget: 60)
    }

    /// The ten fixed levels, in pin order (the four named levels first).
    static func fixtures() throws(E) -> [Level] {
        try [fxSmall(), cxParity(), cxCoherence(), cxWrap(), line(), tall(), slab(), duo(), cube(), lineLong()]
    }

    /// The ids of ``fixtures()``, in order.
    static let ids: [String] = ["r03-g18-fx-small", "r03-g18-cx-parity", "r03-g18-cx-coherence", "r03-g18-cx-wrap",
                                "r03-g18-line", "r03-g18-tall", "r03-g18-slab", "r03-g18-duo", "r03-g18-cube",
                                "r03-g18-line-long"]

    /// The weave state of `cells` (each [x, y, z]; a list of another length reads as (−1, −1, −1)) and `phases`.
    static func state(_ cells: [[Int]], _ phases: [Int]) -> WeaveState {
        var positions: [GridPoint] = []
        for cell in cells {
            if cell.count == 3 {
                positions.append(GridPoint(x: cell[0], y: cell[1], z: cell[2]))
            } else {
                positions.append(GridPoint(x: -1, y: -1, z: -1))
            }
        }
        return WeaveState(positions: positions, phases: phases)
    }

    // MARK: A deterministic generator

    /// A 64-bit linear congruential generator (Knuth's MMIX constants), for reproducible test sequences only.
    struct LCG {
        /// The current state.
        var state: UInt64

        /// A generator starting at `seed` (the tests use seed 1).
        init(seed: UInt64) {
            self.state = seed
        }

        /// The next value in 0 ..< `bound` (bound ≥ 1), from the high 32 bits of the next state.
        mutating func next(below bound: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 32) % UInt64(bound))
        }
    }

    // MARK: Independent evaluation

    /// The cosine values of the twelve arrival indices at scale 8, written out literally.
    static let plainTable: [Int] = [8, 7, 4, 0, -4, -7, -8, -7, -4, 0, 4, 7]

    /// The one-cell offsets of axes 0 … 5 as literal triples: +x, +y, +z, −x, −y, −z.
    static let plainOffsets: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]

    /// The point `point` as [x, y, z].
    static func plainTriple(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    /// Every lattice cell as [x, y, z], x fastest, then y, then z, by three plain loops.
    static func plainCells(_ level: Level) -> [[Int]] {
        var result: [[Int]] = []
        for z in 0..<level.size[2] {
            for y in 0..<level.size[1] {
                for x in 0..<level.size[0] { result.append([x, y, z]) }
            }
        }
        return result
    }

    /// Whether `cell` lies in the box of `size`, by six plain comparisons.
    static func plainInside(_ cell: [Int], _ size: [Int]) -> Bool {
        cell[0] >= 0 && cell[0] < size[0] && cell[1] >= 0 && cell[1] < size[1] && cell[2] >= 0 && cell[2] < size[2]
    }

    /// The plain taxicab distance |Δx| + |Δy| + |Δz| of two cells (small coordinates only).
    static func plainDistance(_ a: [Int], _ b: [Int]) -> Int {
        abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])
    }

    /// The plain arrival index ((k · d + φ) % 12 + 12) % 12 of a source at `from` with phase `phase` at `cell`,
    /// k = 12 / λ.
    static func plainArrival(_ level: Level, from: [Int], phase: Int, at cell: [Int]) -> Int {
        let k: Int = 12 / level.wavelength
        let raw: Int = k * plainDistance(from, cell) + phase
        return (raw % 12 + 12) % 12
    }

    /// The plain arrival index of every source of `state` at `cell`, in source order (the state as given; small,
    /// well-formed states only).
    static func plainArrivals(_ level: Level, _ state: WeaveState, cell: [Int]) -> [Int] {
        var result: [Int] = []
        for source in 0..<state.positions.count {
            let from: [Int] = plainTriple(state.positions[source])
            result.append(plainArrival(level, from: from, phase: state.phases[source], at: cell))
        }
        return result
    }

    /// The plain distances of every source of `state` to `cell`, in source order.
    static func plainDistances(_ state: WeaveState, cell: [Int]) -> [Int] {
        var result: [Int] = []
        for position in state.positions { result.append(plainDistance(plainTriple(position), cell)) }
        return result
    }

    /// The plain intensity at `cell`: the sum of the literal cosine values of every arrival.
    static func plainIntensity(_ level: Level, _ state: WeaveState, cell: [Int]) -> Int {
        var sum: Int = 0
        for arrival in plainArrivals(level, state, cell: cell) { sum += plainTable[arrival] }
        return sum
    }

    /// Whether `cell` is a node by plain loops: every arrival is 0.
    static func plainIsNode(_ level: Level, _ state: WeaveState, cell: [Int]) -> Bool {
        for arrival in plainArrivals(level, state, cell: cell) where arrival != 0 { return false }
        return true
    }

    /// The plain judgement text, ignoring the certified flag: "woven" or "unwoven:" + the targets that are not nodes
    /// + ":" + the forbidden cells that are, each joined by ",".
    static func plainJudge(_ level: Level, _ state: WeaveState) -> String {
        var missing: [String] = []
        for index in 0..<level.targetCells.count where !plainIsNode(level, state, cell: level.targetCells[index]) {
            missing.append(String(index))
        }
        var burning: [String] = []
        for index in 0..<level.forbiddenCells.count where plainIsNode(level, state, cell: level.forbiddenCells[index]) {
            burning.append(String(index))
        }
        if missing.isEmpty && burning.isEmpty { return "woven" }
        return "unwoven:" + missing.joined(separator: ",") + ":" + burning.joined(separator: ",")
    }

    /// The plain verdict text: "impossible" on a certified level, otherwise ``plainJudge(_:_:)``.
    static func plainVerdict(_ level: Level, _ state: WeaveState) -> String {
        level.certifiedImpossible ? "impossible" : plainJudge(level, state)
    }

    /// The plain state line: per source "x,y,zp<φ>" joined by ";".
    static func plainLine(_ state: WeaveState) -> String {
        var parts: [String] = []
        for source in 0..<state.positions.count {
            let cell: GridPoint = state.positions[source]
            let place: String = String(cell.x) + "," + String(cell.y) + "," + String(cell.z)
            parts.append(place + "p" + String(state.phases[source]))
        }
        return parts.joined(separator: ";")
    }

    /// Whether `cell` is free for a move by plain checks: inside the box, no rock, no source of `state`.
    static func plainFree(_ level: Level, _ state: WeaveState, _ cell: [Int]) -> Bool {
        if !plainInside(cell, level.size) { return false }
        for rock in level.rockCells where rock == cell { return false }
        for position in state.positions where plainTriple(position) == cell { return false }
        return true
    }

    /// The plain moves at `state` as (source, kind, arg): per source in order, if not anchored, ("move", axis 0 … 5)
    /// for every offset whose cell is free; then, if not locked, ("turn", +1) and ("turn", −1).
    static func plainMoves(_ level: Level, _ state: WeaveState) -> [(source: Int, kind: String, arg: Int)] {
        var result: [(source: Int, kind: String, arg: Int)] = []
        for source in 0..<state.positions.count {
            if !level.anchored.contains(source) {
                let from: [Int] = plainTriple(state.positions[source])
                for axis in 0..<6 {
                    let offset: [Int] = plainOffsets[axis]
                    let next: [Int] = [from[0] + offset[0], from[1] + offset[1], from[2] + offset[2]]
                    if plainFree(level, state, next) { result.append((source, "move", axis)) }
                }
            }
            if !level.locked.contains(source) {
                result.append((source, "turn", 1))
                result.append((source, "turn", -1))
            }
        }
        return result
    }

    /// `state` after the plain move (`source`, `kind`, `arg`): a "move" adds offset `arg`; a "turn" sets the phase to
    /// ((φ + arg) % 12 + 12) % 12. Unchecked.
    static func plainApplied(_ level: Level, _ state: WeaveState, source: Int, kind: String, arg: Int) -> WeaveState {
        var positions: [GridPoint] = state.positions
        var phases: [Int] = state.phases
        if kind == "move" {
            let from: GridPoint = positions[source]
            let offset: [Int] = plainOffsets[arg]
            positions[source] = GridPoint(x: from.x + offset[0], y: from.y + offset[1], z: from.z + offset[2])
        } else {
            phases[source] = ((phases[source] + arg) % 12 + 12) % 12
        }
        return WeaveState(positions: positions, phases: phases)
    }

    /// The plain start state: every source at its stored cell and phase.
    static func plainStart(_ level: Level) -> WeaveState {
        state(level.sourceCells, level.sourcePhases)
    }

    /// The plain breadth-first walk from the start: every reachable state in visit order (successors in
    /// ``plainMoves(_:_:)`` order), or nil when more than `limit` are reached.
    static func plainReachable(_ level: Level, limit: Int) -> [WeaveState]? {
        let start: WeaveState = plainStart(level)
        var seen: Set<WeaveState> = [start]
        var queue: [WeaveState] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: WeaveState = queue[head]
            head += 1
            for move in plainMoves(level, current) {
                let next: WeaveState = plainApplied(level, current, source: move.source, kind: move.kind,
                                                    arg: move.arg)
                if seen.contains(next) { continue }
                seen.insert(next)
                if seen.count > limit { return nil }
                queue.append(next)
            }
        }
        return queue
    }

    /// The breadth-first depth (fewest steps from the start) of every reachable state, by the plain walk. Meant for
    /// levels of a few thousand states (the fixture has 3,264); it has no limit.
    static func plainDepths(_ level: Level) -> [WeaveState: Int] {
        let start: WeaveState = plainStart(level)
        var depth: [WeaveState: Int] = [start: 0]
        var queue: [WeaveState] = [start]
        var head: Int = 0
        while head < queue.count {
            let current: WeaveState = queue[head]
            head += 1
            let here: Int = depth[current] ?? 0
            for move in plainMoves(level, current) {
                let next: WeaveState = plainApplied(level, current, source: move.source, kind: move.kind,
                                                    arg: move.arg)
                if depth[next] != nil { continue }
                depth[next] = here + 1
                queue.append(next)
            }
        }
        return depth
    }

    /// The three plain constraint flags (placement, target out of phase, forbidden node) of the sources a search
    /// prefix decides. The prefix holds, per source in order, its cell index (if not anchored; 0 ..< cell count, x
    /// fastest) and then its phase (if not locked; 0 … 11); a value outside its domain or a missing entry leaves the
    /// variable undecided; anchored cells and locked phases come from the stored start. A source is decided when both
    /// its cell and its phase are known. Flag 0: a decided source on a rock or on an earlier decided source's cell;
    /// flag 1: a target some decided source reaches with a non-zero arrival; flag 2: a forbidden cell every source
    /// reaches at arrival 0, only when every source is decided.
    static func plainFlags(_ level: Level, prefix: [Int]) -> [Bool] {
        let cells: [[Int]] = plainCells(level)
        let count: Int = level.sourceCells.count
        var known: [[Int]?] = Array(repeating: nil, count: count)
        var dial: [Int?] = Array(repeating: nil, count: count)
        var slot: Int = 0
        for source in 0..<count {
            if level.anchored.contains(source) {
                known[source] = level.sourceCells[source]
            } else {
                if slot < prefix.count && prefix[slot] >= 0 && prefix[slot] < cells.count {
                    known[source] = cells[prefix[slot]]
                }
                slot += 1
            }
            if level.locked.contains(source) {
                dial[source] = level.sourcePhases[source]
            } else {
                if slot < prefix.count && prefix[slot] >= 0 && prefix[slot] <= 11 { dial[source] = prefix[slot] }
                slot += 1
            }
        }
        var decidedCells: [[Int]] = []
        var decidedPhases: [Int] = []
        for source in 0..<count {
            if let cell = known[source], let phase = dial[source] {
                decidedCells.append(cell)
                decidedPhases.append(phase)
            }
        }
        var flags: [Bool] = [false, false, false]
        for index in 0..<decidedCells.count {
            for rock in level.rockCells where rock == decidedCells[index] { flags[0] = true }
            for other in 0..<index where decidedCells[other] == decidedCells[index] { flags[0] = true }
        }
        for target in level.targetCells {
            for index in 0..<decidedCells.count {
                let arrival: Int = plainArrival(level, from: decidedCells[index], phase: decidedPhases[index],
                                                at: target)
                if arrival != 0 { flags[1] = true }
            }
        }
        if decidedCells.count == count {
            for forbidden in level.forbiddenCells {
                var everyInPhase: Bool = true
                for index in 0..<count {
                    let arrival: Int = plainArrival(level, from: decidedCells[index], phase: decidedPhases[index],
                                                    at: forbidden)
                    if arrival != 0 { everyInPhase = false }
                }
                if everyInPhase { flags[2] = true }
            }
        }
        return flags
    }

    /// The smallest constraint the decided sources of `prefix` violate, by plain loops (see ``plainFlags(_:prefix:)``);
    /// nil when none fails.
    static func plainFirstViolation(_ level: Level, prefix: [Int]) -> Int? {
        let flags: [Bool] = plainFlags(level, prefix: prefix)
        for constraint in 0..<3 where flags[constraint] { return constraint }
        return nil
    }
}
