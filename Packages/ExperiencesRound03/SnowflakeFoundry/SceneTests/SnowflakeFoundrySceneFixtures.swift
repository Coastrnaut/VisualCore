// SnowflakeFoundrySceneFixtures — feature R03-G24-04 T-R03G2404-014 (agent B) (FR-R03G2404-006; SC-R03G2404-001 and
// 004; contracts/scene.md §3, §4 and §7). What the scene tests share:
// - `SnowflakeFoundrySceneFixtures`: ten literal kernel levels with R03-G24-01's fingerprints, the curriculum and the
//   walks, each computed once per process;
// - `SnowflakeFoundrySceneTruth`: growth, ages, arms, judgement, readout text and board rule, from the rule text;
// - `SnowflakeFoundrySceneModel` and `SnowflakeFoundryScenePlaces`: layout, shapes, counts and records, from the spec;
// - `SnowflakeFoundryTaker`: reads shape n of a compiled part as its vertex run n and compares it with the model.
//
// Truth, places and model never call the scene target or the mould's functions; only the walks and the comparison
// touch a compiled scene. Truth and records are integers. Places are compared within 1e-9.
import Dispatch
import Foundation
import SnowflakeFoundryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import SnowflakeFoundryScene

// MARK: - The ten kernel levels

/// Literal levels and shared walks of the scene tests.
enum SnowflakeFoundrySceneFixtures {
    typealias Level = SnowflakeFoundryLevel
    typealias Rule = SnowflakeFoundryRule
    typealias Cell = SnowflakeFoundryCell
    typealias Kind = SnowflakeFoundryScenePartKind
    typealias Truth = SnowflakeFoundrySceneTruth
    typealias Model = SnowflakeFoundrySceneModel

    /// The fingerprints pinned by R03-G24-01, in the order of `all()`.
    static let fingerprints: [String] = [
        "29b5a709c233b79670f511730c6c63a55b3c3e2da67f890ade14fa5cad67f387",
        "31a7398dfa45aaa19aca0a5a51ed8cfb43810b661cfab19a3cc2ccbadf01a8c1",
        "4cdb8734ded0f842f989a1e519d39530120d89721d2b7df6afac4302d07b8608",
        "d365516a067360d0192f779abe604bb44bf878d2f99f283c3b2dba698e5ee523",
        "589e39336ff6097431175a7b3748a16eec4b00d9a46a95cb9fd1dca72f8f1863",
        "1fb5f9a22c8736cc469af50bbbe751a2cdc74bde91f4897256af5602e9ce92e4",
        "1341d3b368ee44e82fdedb401e1ba19e3719e6ee3e8769b40b4831348493930e",
        "65b9a92cfab840951efffcc5d6ef0140fd2e6c7cf94b593ee0de3659a02e3afd",
        "655d35e69d35808a4b83f10c775164e29c502d1afae8ded365efb8781980dcad",
        "2ce2570c4a9c13a1e4077757c1d60f796124b2fc42798eb345811780a7c41538",
    ]

    /// The cells of a text "q.r q.r …"; an unreadable number reads as 99, which no level accepts.
    static func cells(_ text: String) -> [Cell] {
        var found: [Cell] = []
        for part in text.split(separator: " ") {
            let halves: [Substring] = part.split(separator: ".")
            let q: Int = halves.first.flatMap { Int($0) } ?? 99
            let r: Int = halves.last.flatMap { Int($0) } ?? 99
            found.append(Cell(q: q, r: r))
        }
        return found
    }

    /// A checked level "r03-g24-<name>" of literal values.
    static func level(_ name: String, _ mould: [Int], seeds: String, ticks: Int, dials: [Int], locked: [Int] = [],
                      target: String, budget: Int, impossible: Bool = false) throws -> Level {
        let seedCells: [Cell] = cells(seeds)
        let targetCells: [Cell] = cells(target)
        return try Level(id: "r03-g24-" + name, mould: mould, seedQ: seedCells.map(\.q), seedR: seedCells.map(\.r),
                         ticks: ticks, dials: dials, locked: locked, targetQ: targetCells.map(\.q),
                         targetR: targetCells.map(\.r), budget: budget, certifiedImpossible: impossible)
    }

    /// The certified fixture: solution 112021, four edits from its start 100220.
    static func fxSmall() throws -> Level {
        try level("fx-small", [2, 3, 3, 2, 3, 3], seeds: "0.0 1.1", ticks: 4, dials: [1, 0, 0, 2, 2, 0],
                  target: "1.-3 -1.-2 1.-2 -1.-1 0.0 2.0 -2.1 0.1 1.1 -1.2 0.2 0.3", budget: 6)
    }

    /// Certified impossible: a symmetric growth never makes one lone arm.
    static func cxSymmetry() throws -> Level {
        try level("cx-symmetry", [2, 2, 2, 2, 2, 2], seeds: "0.0", ticks: 3, dials: [1, 0, 0, 0, 0, 0],
                  target: "0.0 1.0", budget: 4, impossible: true)
    }

    /// Certified impossible: the target lies out of reach in two ticks.
    static func cxReach() throws -> Level {
        try level("cx-reach", [2, 3, 3, 2, 3, 3], seeds: "0.0 1.1", ticks: 2, dials: [1, 0, 0, 2, 2, 0],
                  target: "0.-3 0.0 1.1", budget: 4, impossible: true)
    }

    /// Certified impossible: two seeds that ask for different rules.
    static func cxTwins() throws -> Level {
        try level("cx-twins", [2, 3, 3, 2, 3, 3], seeds: "0.0 1.1", ticks: 4, dials: [1, 0, 0, 2, 2, 0],
                  target: "-1.0 0.0 1.1", budget: 6, impossible: true)
    }

    /// One seed off the middle.
    static func solo() throws -> Level {
        try level("solo", [3, 2, 3, 3, 2, 3], seeds: "1.0", ticks: 4, dials: [2, 1, 1, 1, 2, 2],
                  target: "1.-3 2.-3 3.-3 0.-2 3.-2 -1.-1 -2.0 1.0 2.0 -2.1 1.1 -2.2 0.2 -2.3 -1.3", budget: 5)
    }

    /// Dials 0 and 1 locked.
    static func locked() throws -> Level {
        try level("locked", [2, 3, 3, 2, 3, 3], seeds: "0.0 -1.2", ticks: 4, dials: [1, 0, 1, 2, 0, 2],
                  locked: [0, 1], target: "0.-3 1.-3 2.-3 -1.-2 2.-2 -2.-1 2.-1 -2.0 0.0 1.0 2.0 -2.1 0.1 -2.2 -1.2 "
                      + "0.2 1.2 -2.3 -1.3", budget: 3)
    }

    /// A regular mould with a large target.
    static func plain() throws -> Level {
        try level("plain", [3, 3, 3, 3, 3, 3], seeds: "-1.0 1.0", ticks: 4, dials: [2, 1, 1, 1, 2, 1],
                  target: "0.-3 1.-3 2.-3 3.-3 -1.-2 0.-2 2.-2 3.-2 -2.-1 0.-1 1.-1 3.-1 -3.0 -2.0 -1.0 0.0 1.0 2.0 "
                      + "3.0 -3.1 -1.1 0.1 2.1 -3.2 -2.2 0.2 1.2 -3.3 -2.3 -1.3 0.3", budget: 6)
    }

    /// Growth with thaw; the solution is 102122.
    static func thaw() throws -> Level {
        try level("thaw", [3, 3, 2, 3, 3, 2], seeds: "1.-1 0.0", ticks: 5, dials: [2, 1, 0, 1, 2, 2],
                  target: "-1.-2 0.-2 3.-2 -2.-1 1.-1 3.-1 -3.0 0.0 2.0 3.0 0.1 -3.2 -1.2 0.2 1.2", budget: 5)
    }

    /// The largest mould, three seeds, eight ticks; the solution is 112021.
    static func wide() throws -> Level {
        try level("wide", [6, 6, 6, 6, 6, 6], seeds: "2.-2 -3.1 1.3", ticks: 8, dials: [0, 0, 0, 0, 0, 0],
                  target: "0.-6 2.-6 5.-6 -1.-5 0.-5 2.-5 3.-5 6.-5 -2.-4 0.-4 6.-4 -2.-3 -1.-3 2.-3 4.-3 5.-3 6.-3 "
                      + "-4.-2 0.-2 2.-2 4.-2 5.-2 6.-2 -5.-1 -4.-1 2.-1 4.-1 5.-1 6.-1 -6.0 -5.0 -4.0 -2.0 -1.0 0.0 "
                      + "1.0 2.0 4.0 5.0 -6.1 -5.1 -3.1 -1.1 0.1 1.1 2.1 5.1 -6.2 -5.2 -4.2 -2.2 -1.2 -6.3 -4.3 -3.3 "
                      + "1.3 3.3 -2.4 -1.4 0.4 -6.5 -4.5 1.5 -5.6 -3.6 -2.6", budget: 40)
    }

    /// One edit of budget.
    static func tight() throws -> Level {
        try level("tight", [2, 2, 2, 2, 2, 2], seeds: "0.0 1.0", ticks: 3, dials: [1, 1, 0, 2, 2, 2],
                  target: "0.-2 1.-2 2.-2 2.-1 -2.0 -1.0 0.0 1.0 2.0 1.1 -2.2 -1.2 0.2", budget: 1)
    }

    /// The ten levels in the order of `fingerprints`.
    static func all() throws -> [Level] {
        [try fxSmall(), try cxSymmetry(), try cxReach(), try cxTwins(), try solo(), try locked(), try plain(),
         try thaw(), try wide(), try tight()]
    }

    /// The solution of fx-small and of wide.
    static let solution: Rule = Rule(dials: [1, 1, 2, 0, 2, 1])
    /// The solution of thaw.
    static let thawSolution: Rule = Rule(dials: [1, 0, 2, 1, 2, 2])
    /// The edits (dial index, value) from fx-small's start to its solution.
    static let fxEdits: [(dial: Int, value: Int)] = [(1, 1), (2, 2), (3, 0), (5, 1)]
}

// MARK: - The truth, from the rule text

/// One frozen cell of a frame and the tick it last froze.
struct SnowflakeFoundryFrozen: Sendable, Equatable {
    /// The cell.
    let cell: SnowflakeFoundryCell
    /// The tick since which it has been ice without a break.
    let at: Int
}

/// The pair of a frozen cell and its frozen neighbour in direction j = 0, 1 or 2.
struct SnowflakeFoundryArm: Sendable, Equatable {
    /// The first cell.
    let cell: SnowflakeFoundryCell
    /// The direction.
    let direction: Int
}

/// Growth, ages, arms and judgement of a level under a rule, written again from the rule text (spec §Math basis).
struct SnowflakeFoundrySceneTruth: Sendable {
    typealias Cell = SnowflakeFoundryCell

    /// The six neighbour steps: E, NE, NW, W, SW, SE in the order the kernel numbers them.
    static let steps: [(q: Int, r: Int)] = [(1, 0), (0, 1), (-1, 1), (-1, 0), (0, -1), (1, -1)]
    /// The grid's half width: one more than the largest bound.
    static let reach: Int = 7
    /// The grid's width.
    static let width: Int = 15

    /// The mould's cells, row by row: r ascending, then q.
    let cells: [Cell]
    /// The level's ticks.
    let ticks: Int
    /// The target cells in row order.
    let target: [Cell]
    /// The frozen cells after ticks 0 … T, in row order.
    let frames: [[SnowflakeFoundryFrozen]]
    /// "solved", "missing:q.r" or "excess:q.r" of the last frame.
    let physical: String
    /// `physical`, or "impossible" on a certified-impossible level.
    let judgement: String
    /// The readout hash, over the text of R03-G24-01's readout.
    let readout: String

    /// The place of (q, r) in a grid.
    static func slot(_ q: Int, _ r: Int) -> Int { (r + reach) * width + q + reach }

    /// "q.r".
    static func text(_ cell: Cell) -> String { "\(cell.q).\(cell.r)" }

    /// The cells with q ≤ d0, q + r ≤ d1, r ≤ d2, −q ≤ d3, −q − r ≤ d4 and −r ≤ d5, row by row.
    static func cells(_ d: [Int]) -> [Cell] {
        var found: [Cell] = []
        for r in -d[5]...d[2] {
            for q in -d[3]...d[0] where q + r <= d[1] && -q - r <= d[4] { found.append(Cell(q: q, r: r)) }
        }
        return found
    }

    /// Grows `level` under `rule` through all its ticks.
    init(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) {
        let all: [Cell] = Self.cells(level.mould)
        cells = all
        ticks = level.ticks
        var fixed: [Bool] = [Bool](repeating: false, count: Self.width * Self.width)
        var wanted: [Bool] = fixed
        // −1: no ice; else the tick the cell last froze.
        var since: [Int] = [Int](repeating: -1, count: Self.width * Self.width)
        for i in level.seedQ.indices {
            fixed[Self.slot(level.seedQ[i], level.seedR[i])] = true
            since[Self.slot(level.seedQ[i], level.seedR[i])] = 0
        }
        for i in level.targetQ.indices { wanted[Self.slot(level.targetQ[i], level.targetR[i])] = true }
        target = all.filter { wanted[Self.slot($0.q, $0.r)] }
        var grown: [[SnowflakeFoundryFrozen]] = [Self.frozen(all, since)]
        for tick in 1...max(level.ticks, 1) where tick <= level.ticks {
            var next: [Int] = since
            for cell in all {
                let place: Int = Self.slot(cell.q, cell.r)
                var count: Int = 0
                for step in Self.steps where since[Self.slot(cell.q + step.q, cell.r + step.r)] >= 0 { count += 1 }
                if count == 0 { continue }
                let value: Int = rule.dials[count - 1]
                if value == 1 && since[place] < 0 { next[place] = tick }
                if value == 2 && !fixed[place] { next[place] = -1 }
            }
            since = next
            grown.append(Self.frozen(all, since))
        }
        frames = grown
        var missing: String?
        var excess: String?
        for cell in all {
            let place: Int = Self.slot(cell.q, cell.r)
            if wanted[place] && since[place] < 0 && missing == nil { missing = "missing:" + Self.text(cell) }
            if !wanted[place] && since[place] >= 0 && excess == nil { excess = "excess:" + Self.text(cell) }
        }
        let verdict: String = missing ?? excess ?? "solved"
        physical = verdict
        judgement = level.certifiedImpossible ? "impossible" : verdict
        readout = Self.readoutHash(level, rule, grown, target, verdict)
    }

    /// The cells of `all` that `since` marks as ice.
    private static func frozen(_ all: [Cell], _ since: [Int]) -> [SnowflakeFoundryFrozen] {
        var found: [SnowflakeFoundryFrozen] = []
        for cell in all where since[slot(cell.q, cell.r)] >= 0 {
            found.append(SnowflakeFoundryFrozen(cell: cell, at: since[slot(cell.q, cell.r)]))
        }
        return found
    }

    /// SHA-256 of mould, seeds, ticks, rule, every frame, target and physical judgement.
    private static func readoutHash(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule,
                                    _ frames: [[SnowflakeFoundryFrozen]], _ target: [Cell],
                                    _ verdict: String) -> String {
        var seeds: [String] = []
        for i in level.seedQ.indices { seeds.append("\(level.seedQ[i]).\(level.seedR[i])") }
        var out: String = "mould " + level.mould.map(String.init).joined(separator: ",") + "\n"
        out += "seeds " + seeds.joined(separator: ";") + "\nticks \(level.ticks)\n"
        out += "rule " + rule.dials.map(String.init).joined() + "\n"
        for (tick, frame) in frames.enumerated() {
            out += "frame \(tick) " + frame.map { text($0.cell) }.joined(separator: ";") + "\n"
        }
        out += "target " + target.map { text($0) }.joined(separator: ";") + "\njudgement " + verdict + "\n"
        return sha(out)
    }

    /// SHA-256 hex of `text`.
    static func sha(_ text: String) -> String { StableHash.sha256Hex(Array(text.utf8)) }

    /// The frozen cells of `tick` as a set.
    func ice(_ tick: Int) -> Set<Cell> { Set(frames[tick].map(\.cell)) }

    /// Every neighbouring pair of frozen cells of `tick` once: cells in row order, then directions 0, 1, 2.
    func arms(_ tick: Int) -> [SnowflakeFoundryArm] {
        let there: Set<Cell> = ice(tick)
        var found: [SnowflakeFoundryArm] = []
        for item in frames[tick] {
            for j in 0...2 {
                let step: (q: Int, r: Int) = Self.steps[j]
                guard there.contains(Cell(q: item.cell.q + step.q, r: item.cell.r + step.r)) else { continue }
                found.append(SnowflakeFoundryArm(cell: item.cell, direction: j))
            }
        }
        return found
    }

    /// The cells that were ice at some tick.
    var ever: Set<Cell> {
        var found: Set<Cell> = []
        for frame in frames { for item in frame { found.insert(item.cell) } }
        return found
    }

    /// The first failing check of the board rule: six values, each 0 … 2, locked dials as stored; nil for a board.
    static func boardReason(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> String? {
        if rule.dials.count != 6 { return "dials" }
        for i in 0...5 where ![0, 1, 2].contains(rule.dials[i]) { return "dial \(i)" }
        for i in 0...5 where level.locked.contains(i) && rule.dials[i] != level.dials[i] { return "locked \(i)" }
        return nil
    }
}

// MARK: - The places, from spec C1, C2 and C4

/// Where everything stands on a mould of six bounds.
struct SnowflakeFoundryScenePlaces: Sendable {
    /// √3 ÷ 2, the distance of two rows.
    static let row: Double = 0.75.squareRoot()
    /// The facet forms a·q + b·r of facets 0 … 5.
    static let forms: [(a: Int, b: Int)] = [(1, 0), (1, 1), (0, 1), (-1, 0), (-1, -1), (0, -1)]

    /// The six bounds.
    let bounds: [Int]
    /// The middle of the outline's box: x of the lattice, east.
    let cx: Double
    /// The middle of the outline's box: row number.
    let cr: Double
    /// P.
    let pitch: Double
    /// The z of the console's north edge.
    let north: Double

    /// The layout of a mould.
    init(_ bounds: [Int]) {
        self.bounds = bounds
        var xs: [Double] = []
        var rs: [Double] = []
        for i in 0...5 {
            let corner: (q: Double, r: Double) = Self.corner(bounds, i, 1)
            xs.append(corner.q + corner.r / 2)
            rs.append(corner.r)
        }
        let west: Double = xs.min() ?? 0
        let east: Double = xs.max() ?? 0
        let south: Double = rs.min() ?? 0
        let top: Double = rs.max() ?? 0
        cx = (west + east) / 2
        cr = (south + top) / 2
        let deep: Double = (top - south) * Self.row
        pitch = max(1.2, 0.24 * max(east - west, deep))
        north = deep / 2 + 0.30
    }

    /// The meeting point of the lines of facets i − 1 and i, each pushed out by `offset` rows (Cramer's rule).
    static func corner(_ bounds: [Int], _ i: Int, _ offset: Double) -> (q: Double, r: Double) {
        let before: Int = (i + 5) % 6
        let u: (a: Int, b: Int) = forms[before]
        let v: (a: Int, b: Int) = forms[i]
        let down: Double = Double(u.a * v.b - u.b * v.a)
        let s: Double = Double(bounds[before]) + offset
        let t: Double = Double(bounds[i]) + offset
        return ((s * Double(v.b) - t * Double(u.b)) / down, (t * Double(u.a) - s * Double(v.a)) / down)
    }

    /// The world point of the axial place (q, r) at height y.
    func at(_ q: Double, _ r: Double, _ y: Double) -> Vec3 { Vec3(q + r / 2 - cx, y, (cr - r) * Self.row) }

    /// The world point of a cell at height y.
    func at(_ cell: SnowflakeFoundryCell, _ y: Double) -> Vec3 { at(Double(cell.q), Double(cell.r), y) }

    /// The world point of corner i at `offset` and height y.
    func corner(_ i: Int, _ offset: Double, _ y: Double) -> Vec3 {
        let place: (q: Double, r: Double) = Self.corner(bounds, i, offset)
        return at(place.q, place.r, y)
    }

    /// The middle of dial i at height y: three columns P apart, the second row 1.1 P further south.
    func dial(_ i: Int, _ y: Double) -> Vec3 {
        let column: Double = Double(i % 3) - 1
        let line: Double = i > 2 ? 1 : 0
        return Vec3(column * pitch, y, north + (0.65 + 1.1 * line) * pitch)
    }

    /// The value of facet form i at the world point p, in rows; a cell on facet i has the value d(i).
    func value(_ i: Int, _ p: Vec3) -> Double {
        let r: Double = cr - p.z / Self.row
        let q: Double = p.x + cx - r / 2
        return Double(Self.forms[i].a) * q + Double(Self.forms[i].b) * r
    }

    /// The least distance of `points` from the inner sides of the six walls (axis at d + 7/8, half thickness 0.05).
    func wallMargin(_ points: ArraySlice<Vec3>) -> Double {
        var least: Double = Double.infinity
        for i in 0...5 {
            let wall: Double = Double(bounds[i]) + 0.875
            for p in points { least = min(least, (wall - value(i, p)) * Self.row - 0.05) }
        }
        return least
    }
}

// MARK: - The model, from contracts/scene.md §3 and §4

/// Vertices and triangles.
struct SnowflakeFoundryCount: Sendable, Equatable {
    /// Vertices.
    var v: Int
    /// Triangles.
    var t: Int

    static func + (a: SnowflakeFoundryCount, b: SnowflakeFoundryCount) -> SnowflakeFoundryCount {
        SnowflakeFoundryCount(v: a.v + b.v, t: a.t + b.t)
    }

    static func * (n: Int, a: SnowflakeFoundryCount) -> SnowflakeFoundryCount {
        SnowflakeFoundryCount(v: n * a.v, t: n * a.t)
    }
}

/// One expected shape: its counts and what its vertices must be.
struct SnowflakeFoundryPiece: Sendable {
    /// What a shape is.
    enum Role: String, Sendable {
        case slab, bar, stud, plinth, star, panel, tile, disc, spire, ring, ball, lock, pip, arm, corner, rod, cup,
             fence
    }

    /// How its vertices are described.
    enum Form: Sendable {
        /// Exactly these points.
        case points([Vec3])
        /// All on this sphere, from pole to pole.
        case sphere(Vec3, Double)
        /// All at this distance from the segment, from cap to cap.
        case capsule(Vec3, Vec3, Double)
        /// All on a box with half sizes `half` along x, y and the outward axis, rounded by `bevel`.
        case box(centre: Vec3, along: Vec3, half: Vec3, bevel: Double)
    }

    /// What it is.
    let role: Role
    /// Its counts.
    let count: SnowflakeFoundryCount
    /// Its vertices.
    let form: Form
}

/// One expected part.
struct SnowflakeFoundryExpectedPart: Sendable {
    /// The kind.
    let kind: SnowflakeFoundryScenePartKind
    /// The dial 0 … 5, else 0.
    let index: Int
    /// The records.
    let records: String
    /// The counts.
    let count: SnowflakeFoundryCount
    /// What the mesh depends on besides the level and the row (data-model.md §What depends on what).
    let key: String

    /// "<word> <index>".
    var name: String { "\(SnowflakeFoundrySceneModel.word(kind)) \(index)" }
}

/// Counts, records and shapes of the scene, written again from the documents.
enum SnowflakeFoundrySceneModel {
    typealias Cell = SnowflakeFoundryCell
    typealias Count = SnowflakeFoundryCount
    typealias Piece = SnowflakeFoundryPiece
    typealias Part = SnowflakeFoundryExpectedPart
    typealias Places = SnowflakeFoundryScenePlaces
    typealias Truth = SnowflakeFoundrySceneTruth
    typealias Kind = SnowflakeFoundryScenePartKind

    // Spec §Model predictions, Pieces: the columns per row, and the shapes that no row reduces.
    static let bar: [Count] = [Count(v: 380, t: 588), Count(v: 212, t: 300), Count(v: 212, t: 300),
                               Count(v: 92, t: 108)]
    static let ball: [Count] = [Count(v: 145, t: 264), Count(v: 101, t: 180), Count(v: 65, t: 112),
                                Count(v: 37, t: 60)]
    static let rod: [Count] = [Count(v: 44, t: 72), Count(v: 44, t: 72), Count(v: 22, t: 32), Count(v: 22, t: 32)]
    static let arm: [Count] = [Count(v: 72, t: 44), Count(v: 72, t: 44), Count(v: 24, t: 12), Count(v: 24, t: 12)]
    static let spire: [Count] = [Count(v: 108, t: 36), Count(v: 108, t: 36), Count(v: 72, t: 24), Count(v: 72, t: 24)]
    static let hexagon: Count = Count(v: 36, t: 20)
    static let panel: Count = Count(v: 24, t: 12)
    static let stud: Count = Count(v: 17, t: 24)
    static let star: Count = Count(v: 72, t: 44)
    static let disc: Count = Count(v: 72, t: 44)
    static let ring: Count = Count(v: 288, t: 96)
    static let cup: Count = Count(v: 144, t: 48)
    static let fence: Count = Count(v: 96, t: 32)

    /// The record word of a kind.
    static func word(_ kind: Kind) -> String {
        switch kind {
        case .mould: return "mould"
        case .rim: return "rim"
        case .studs: return "studs"
        case .target: return "target"
        case .seeds: return "seeds"
        case .console: return "console"
        case .dial: return "dial"
        case .clock: return "clock"
        case .arms: return "arms"
        case .ice: return "ice"
        case .verdict: return "verdict"
        }
    }

    /// The colour role of a kind: the one of the same name.
    static func role(_ kind: Kind) -> SnowflakeFoundrySceneColorRole {
        switch kind {
        case .mould: return .mould
        case .rim: return .rim
        case .studs: return .studs
        case .target: return .target
        case .seeds: return .seeds
        case .console: return .console
        case .dial: return .dial
        case .clock: return .clock
        case .arms: return .arms
        case .ice: return .ice
        case .verdict: return .verdict
        }
    }

    /// The counts of a dial: six tiles, the middle of `value`, bar or ball.
    static func dialCount(_ value: Int, locked: Bool, row: Int) -> Count {
        let middle: Count = value == 0 ? disc : value == 1 ? spire[row] : ring
        return 6 * hexagon + middle + (locked ? bar[row] : ball[row])
    }

    /// The parts of a scene in scene order. A part without a shape is left out; the verdict exists at the last tick.
    static func parts(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule, _ truth: Truth, tick: Int,
                      row: Int) -> [Part] {
        let d: [Int] = level.mould
        var steps: [String] = []
        for i in 0...5 { steps.append(String(d[(i + 5) % 6] + d[(i + 1) % 6] - d[i])) }
        let empty: Int = truth.cells.count - truth.target.count
        let line: String = rule.dials.map(String.init).joined()
        let moment: String = "\(line)@\(tick)"
        var found: [Part] = []
        func add(_ kind: Kind, _ index: Int, _ records: String, _ count: Count, _ key: String) {
            found.append(Part(kind: kind, index: index, records: records, count: count, key: key))
        }
        add(.mould, 0, d.map(String.init).joined(separator: ","), hexagon, "")
        add(.rim, 0, steps.joined(separator: ","), 6 * bar[row], "")
        if empty > 0 { add(.studs, 0, String(empty), empty * stud, "") }
        add(.target, 0, list(truth.target), truth.target.count * hexagon, "")
        add(.seeds, 0, list(truth.cells.filter { level.seeds.contains($0) }), level.seedQ.count * star, "")
        add(.console, 0, "6", panel, "")
        for i in 0...5 {
            let locked: Bool = level.locked.contains(i)
            let value: Int = rule.dials[i]
            add(.dial, i, "\(value)" + (locked ? "l" : ""), dialCount(value, locked: locked, row: row), "\(value)")
        }
        add(.clock, 0, "\(tick)/\(level.ticks)", level.ticks * hexagon, "\(tick)")
        let arms: [String] = truth.arms(tick).map { "\(Truth.text($0.cell))/\($0.direction)" }
        if !arms.isEmpty { add(.arms, 0, arms.joined(separator: ","), arms.count * arm[row], moment) }
        let ice: [String] = truth.frames[tick].map { "\(Truth.text($0.cell)):\($0.at)" }
        add(.ice, 0, ice.joined(separator: ","), ice.count * spire[row], moment)
        if tick == level.ticks {
            let shape: Count
            if truth.physical == "solved" {
                shape = 6 * ball[row] + 6 * rod[row]
            } else {
                shape = truth.physical.hasPrefix("missing") ? cup : fence
            }
            add(.verdict, 0, truth.physical, shape, moment)
        }
        return found
    }

    /// Cells as "q.r" joined by commas.
    static func list(_ cells: [Cell]) -> String { cells.map { Truth.text($0) }.joined(separator: ",") }

    /// The records text of a scene (contract §4).
    static func recordsText(_ parts: [Part], _ truth: Truth) -> String {
        var out: String = ""
        for part in parts { out += "\(part.name) \(part.records)\n" }
        return out + "readout \(truth.readout)\njudgement \(truth.judgement)\n"
    }

    // MARK: Shapes

    /// The points of a level polygon with `radii` at equal angles from `from`, at heights `low` and `high`.
    static func prism(_ role: Piece.Role, _ count: Count, _ centre: Vec3, radii: [Double], from: Double, low: Double,
                      high: Double) -> Piece {
        var points: [Vec3] = []
        for (i, radius) in radii.enumerated() {
            let angle: Double = from + 2 * Double.pi * Double(i) / Double(radii.count)
            let x: Double = centre.x + radius * cos(angle)
            let z: Double = centre.z - radius * sin(angle)
            points.append(Vec3(x, low, z))
            points.append(Vec3(x, high, z))
        }
        return Piece(role: role, count: count, form: .points(points))
    }

    /// A hexagon with corners to the north and south.
    static func hexagon(_ role: Piece.Role, _ centre: Vec3, _ radius: Double, _ low: Double, _ high: Double) -> Piece {
        prism(role, hexagon, centre, radii: [Double](repeating: radius, count: 6), from: Double.pi / 6, low: low,
              high: high)
    }

    /// A ring between two radii with `sides` corners, the first to the south.
    static func band(_ role: Piece.Role, _ count: Count, _ centre: Vec3, _ inner: Double, _ outer: Double,
                     _ low: Double, _ high: Double, sides: Int) -> Piece {
        var points: [Vec3] = []
        for i in 0..<sides {
            let angle: Double = 2 * Double.pi * Double(i) / Double(sides)
            for radius in [inner, outer] {
                for y in [low, high] {
                    points.append(Vec3(centre.x + radius * sin(angle), y, centre.z + radius * cos(angle)))
                }
            }
        }
        return Piece(role: role, count: count, form: .points(points))
    }

    /// The spire of radius r on the foot `centre`, h high: shoulders at 0.30 h and, on rows 0 and 1, 0.60 r at 0.72 h.
    static func spire(_ centre: Vec3, _ r: Double, _ h: Double, row: Int) -> Piece {
        var rings: [(radius: Double, y: Double)] = [(0.86 * r, 0), (r, 0.30 * h)]
        if row < 2 { rings.append((0.60 * r, 0.72 * h)) }
        var points: [Vec3] = [centre, centre + Vec3(0, h, 0)]
        for ring in rings {
            for i in 0...5 {
                let angle: Double = Double(i) * Double.pi / 3
                points.append(centre + Vec3(ring.radius * sin(angle), ring.y, ring.radius * cos(angle)))
            }
        }
        return Piece(role: .spire, count: spire[row], form: .points(points))
    }

    /// The height of a spire whose cell froze `age` ticks ago.
    static func spireHeight(age: Int) -> Double { 0.42 + 0.06 * Double(age) }

    /// The shapes of a part in merge order.
    static func pieces(_ part: Part, _ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule, _ truth: Truth,
                       tick: Int, row: Int, _ places: Places) -> [Piece] {
        switch part.kind {
        case .mould:
            var points: [Vec3] = []
            for i in 0...5 { points += [places.corner(i, 1, 0), places.corner(i, 1, 0.20)] }
            return [Piece(role: .slab, count: hexagon, form: .points(points))]
        case .rim: return walls(row: row, places)
        case .studs:
            let wanted: Set<Cell> = Set(truth.target)
            return truth.cells.filter { !wanted.contains($0) }.map { (cell: Cell) -> Piece in
                Piece(role: .stud, count: stud, form: .sphere(places.at(cell, 0.20), 0.07))
            }
        case .target: return truth.target.map { hexagon(.plinth, places.at($0, 0), 0.54, 0.20, 0.32) }
        case .seeds:
            // The tips point along the gaps between the neighbours and to north and south: 90° + i · 60°.
            let radii: [Double] = [0.46, 0.27, 0.46, 0.27, 0.46, 0.27, 0.46, 0.27, 0.46, 0.27, 0.46, 0.27]
            return truth.cells.filter { level.seeds.contains($0) }.map { (cell: Cell) -> Piece in
                prism(.star, star, places.at(cell, 0), radii: radii, from: Double.pi / 2, low: 0.32, high: 0.35)
            }
        case .console:
            var points: [Vec3] = []
            for x in [-1.5 * places.pitch, 1.5 * places.pitch] {
                for z in [places.north, places.north + 2.4 * places.pitch] {
                    points += [Vec3(x, 0, z), Vec3(x, 0.20, z)]
                }
            }
            return [Piece(role: .panel, count: panel, form: .points(points))]
        case .dial:
            return dial(part.index, rule.dials[part.index], locked: level.locked.contains(part.index), row: row, places)
        case .clock:
            let p: Double = places.pitch
            return (0..<level.ticks).map { (i: Int) -> Piece in
                let x: Double = (Double(i) - Double(level.ticks - 1) / 2) * p / 3
                let foot: Vec3 = Vec3(x, 0, places.north + 0.15 * p)
                return hexagon(.pip, foot, 0.10 * p, 0.20, 0.20 + (i < tick ? 0.24 : 0.05) * p)
            }
        case .arms: return truth.arms(tick).map { arm($0, row: row, places) }
        case .ice:
            return truth.frames[tick].map { (item: SnowflakeFoundryFrozen) -> Piece in
                spire(places.at(item.cell, 0.20), 0.22, spireHeight(age: tick - item.at), row: row)
            }
        case .verdict: return verdict(truth, row: row, places)
        }
    }

    /// The six bars: facet i from corner i to corner i + 1 at offset 7/8, 0.24 shorter, y 0.20 … 0.44.
    static func walls(row: Int, _ places: Places) -> [Piece] {
        var found: [Piece] = []
        for i in 0...5 {
            let a: Vec3 = places.corner(i, 0.875, 0.32)
            let b: Vec3 = places.corner((i + 1) % 6, 0.875, 0.32)
            let side: Double = (b - a).length
            let half: Vec3 = Vec3((side - 0.24) / 2, 0.12, 0.05)
            found.append(Piece(role: .bar, count: bar[row],
                               form: .box(centre: (a + b) * 0.5, along: (b - a) / side, half: half, bevel: 0.02)))
        }
        return found
    }

    /// A dial: tiles E, NE, NW, W, SW, SE, the middle, the mark.
    static func dial(_ i: Int, _ value: Int, locked: Bool, row: Int, _ places: Places) -> [Piece] {
        let p: Double = places.pitch
        let foot: Vec3 = places.dial(i, 0.20)
        var found: [Piece] = []
        for (n, step) in Truth.steps.enumerated() {
            let east: Double = Double(step.q) + Double(step.r) / 2
            let tile: Vec3 = foot + Vec3(0.27 * p * east, 0, -0.27 * p * Double(step.r) * Places.row)
            found.append(hexagon(.tile, tile, 0.13 * p, 0.20, 0.20 + (n <= i ? 0.20 : 0.04) * p))
        }
        switch value {
        case 0:
            found.append(prism(.disc, disc, foot, radii: [Double](repeating: 0.10 * p, count: 12), from: 0, low: 0.20,
                               high: 0.20 + 0.05 * p))
        case 1: found.append(spire(foot, 0.12 * p, 0.46 * p, row: row))
        default: found.append(band(.ring, ring, foot, 0.06 * p, 0.12 * p, 0.20, 0.20 + 0.10 * p, sides: 12))
        }
        let mark: Vec3 = foot + Vec3(0, 0.07 * p, 0.50 * p)
        if locked {
            let half: Vec3 = Vec3(0.30 * p, 0.07 * p, 0.07 * p)
            found.append(Piece(role: .lock, count: bar[row],
                               form: .box(centre: mark, along: Vec3(1, 0, 0), half: half, bevel: 0.02)))
        } else {
            found.append(Piece(role: .ball, count: ball[row], form: .sphere(mark, 0.07 * p)))
        }
        return found
    }

    /// An arm: middle between both cells, turned by j · 60°, y 0.36 … 0.44.
    static func arm(_ item: SnowflakeFoundryArm, row: Int, _ places: Places) -> Piece {
        let step: (q: Int, r: Int) = Truth.steps[item.direction]
        let q: Double = Double(item.cell.q) + Double(step.q) / 2
        let r: Double = Double(item.cell.r) + Double(step.r) / 2
        let radii: [Double] = row < 2 ? [0.26, 0.09, 0.15, 0.09, 0.15, 0.09, 0.26, 0.09, 0.15, 0.09, 0.15, 0.09]
            : [0.26, 0.15, 0.26, 0.15]
        return prism(.arm, arm[row], places.at(q, r, 0), radii: radii, from: Double(item.direction) * Double.pi / 3,
                     low: 0.36, high: 0.44)
    }

    /// The cell a verdict text names.
    static func named(_ verdict: String) -> Cell? {
        guard let colon = verdict.firstIndex(of: ":") else { return nil }
        return SnowflakeFoundrySceneFixtures.cells(String(verdict[verdict.index(after: colon)...])).first
    }

    /// The solved frame, the cup or the fence.
    static func verdict(_ truth: Truth, row: Int, _ places: Places) -> [Piece] {
        if let cell = named(truth.physical) {
            let foot: Vec3 = places.at(cell, 0)
            if truth.physical.hasPrefix("missing") { return [band(.cup, cup, foot, 0.44, 0.54, 0.32, 0.60, sides: 6)] }
            return [band(.fence, fence, foot, 0.34, 0.46, 0.20, 0.32, sides: 4)]
        }
        var found: [Piece] = []
        for i in 0...5 {
            found.append(Piece(role: .corner, count: ball[row], form: .sphere(places.corner(i, 0.875, 0.56), 0.12)))
        }
        for i in 0...5 {
            let a: Vec3 = places.corner(i, 0.875, 0.56)
            let b: Vec3 = places.corner((i + 1) % 6, 0.875, 0.56)
            let unit: Vec3 = (b - a).normalized
            found.append(Piece(role: .rod, count: rod[row], form: .capsule(a + unit * 0.05, b - unit * 0.05, 0.03)))
        }
        return found
    }

    /// The 16 parts of the rules bound by count (spec: 127 plinths and spires, 126 studs, 342 arms, three seeds, eight
    /// pips, six thaw rings, five locks, the solved frame).
    static func rulesBound(row: Int) -> [Count] {
        var found: [Count] = [hexagon, 6 * bar[row], 126 * stud, 127 * hexagon, 3 * star, panel]
        for i in 0...5 { found.append(dialCount(2, locked: i < 5 && bar[row].v > ball[row].v, row: row)) }
        return found + [8 * hexagon, 342 * arm[row], 127 * spire[row], 6 * ball[row] + 6 * rod[row]]
    }

    /// Whether two values lie within 1e-9.
    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-9 }

    /// Whether two points lie within 1e-9 per component.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { near(a.x, b.x) && near(a.y, b.y) && near(a.z, b.z) }

    /// The meshes of a wrong scene: spires with their ages, from the shared builders alone.
    static func spireMesh(_ cells: [SnowflakeFoundryFrozen], tick: Int, _ places: Places) throws -> Mesh {
        var shapes: [Mesh] = []
        for item in cells {
            let h: Double = spireHeight(age: tick - item.at)
            let profile: [Vec2] = [Vec2(0, 0.20), Vec2(0.86 * 0.22, 0.20), Vec2(0.22, 0.20 + 0.30 * h),
                                   Vec2(0.60 * 0.22, 0.20 + 0.72 * h), Vec2(0, 0.20 + h)]
            let spire: Mesh = try Mesh.revolution(profile: profile, segments: 6).withFlatNormals()
            shapes.append(spire.translated(by: places.at(item.cell, 0)))
        }
        return try Mesh.merged(shapes)
    }
}

// MARK: - Reading a compiled part

/// The least and greatest coordinates of a run.
struct SnowflakeFoundryBox: Sendable {
    /// The least coordinates.
    var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
    /// The greatest coordinates.
    var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)

    /// The box of `points`.
    init(_ points: ArraySlice<Vec3>) {
        for p in points {
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }
    }

    /// The middle.
    var middle: Vec3 { (low + high) * 0.5 }
}

/// Points and edges of a shape seen from above.
struct SnowflakeFoundryFootprint {
    /// The different points (x, z).
    var points: [Vec2] = []
    /// The different triangle edges.
    var edges: [(a: Vec2, b: Vec2)] = []

    /// The footprint of triangles `triangles` of `mesh`.
    init(_ mesh: Mesh, _ triangles: Range<Int>) {
        var numbers: [Int64: Int] = [:]
        var seen: Set<Int> = []
        for t in triangles {
            var corner: [Int] = []
            for k in 0..<3 {
                let p: Vec3 = mesh.positions[Int(mesh.indices[3 * t + k])]
                let key: Int64 = Int64((p.x * 1e6).rounded()) << 32 ^ Int64((p.z * 1e6).rounded())
                if numbers[key] == nil {
                    numbers[key] = points.count
                    points.append(Vec2(p.x, p.z))
                }
                corner.append(numbers[key] ?? 0)
            }
            for k in 0..<3 {
                let a: Int = min(corner[k], corner[(k + 1) % 3])
                let b: Int = max(corner[k], corner[(k + 1) % 3])
                if a != b && seen.insert(a * 4_096 + b).inserted { edges.append((points[a], points[b])) }
            }
        }
    }

    /// The least distance between two footprints that do not cross.
    static func gap(_ a: SnowflakeFoundryFootprint, _ b: SnowflakeFoundryFootprint) -> Double {
        var least: Double = Double.infinity
        for (one, other) in [(a, b), (b, a)] {
            for p in one.points { for e in other.edges { least = min(least, distance(p, e.a, e.b)) } }
        }
        return least
    }

    /// The distance of `p` from the segment `a` `b`.
    static func distance(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> Double {
        let along: Vec2 = b - a
        let t: Double = max(0, min(1, (p - a).dot(along) / along.dot(along)))
        return (p - a - along * t).length
    }
}

/// Reads shape n of a part as vertex run n and triangle run n, by the counts of contract §3.
enum SnowflakeFoundryTaker {
    typealias Piece = SnowflakeFoundryPiece

    /// Per piece its vertex range and its triangle range.
    static func runs(_ pieces: [Piece]) -> [(vertices: Range<Int>, triangles: Range<Int>)] {
        var found: [(vertices: Range<Int>, triangles: Range<Int>)] = []
        var v: Int = 0
        var t: Int = 0
        for piece in pieces {
            found.append((v..<(v + piece.count.v), t..<(t + piece.count.t)))
            v += piece.count.v
            t += piece.count.t
        }
        return found
    }

    /// Every difference between `mesh` and `pieces`: the sums, then per run its indices, its place and its winding.
    static func problems(_ mesh: Mesh, _ pieces: [Piece]) -> [String] {
        let runs: [(vertices: Range<Int>, triangles: Range<Int>)] = runs(pieces)
        let vertices: Int = runs.last?.vertices.upperBound ?? 0
        let triangles: Int = runs.last?.triangles.upperBound ?? 0
        guard mesh.positions.count == vertices, mesh.triangleCount == triangles else {
            return ["\(mesh.positions.count)/\(mesh.triangleCount) instead of \(vertices)/\(triangles)"]
        }
        var found: [String] = []
        for (n, run) in runs.enumerated() {
            if let text = problem(mesh, pieces[n], run.vertices, run.triangles) {
                found.append("\(pieces[n].role.rawValue) \(n): \(text)")
            }
        }
        return found
    }

    /// The first difference of one run from its piece, or nil.
    static func problem(_ mesh: Mesh, _ piece: Piece, _ vertices: Range<Int>, _ triangles: Range<Int>) -> String? {
        var volume: Double = 0
        for t in triangles {
            let a: Int = Int(mesh.indices[3 * t])
            let b: Int = Int(mesh.indices[3 * t + 1])
            let c: Int = Int(mesh.indices[3 * t + 2])
            guard vertices.contains(a), vertices.contains(b), vertices.contains(c) else { return "foreign vertex" }
            let o: Vec3 = mesh.positions[vertices.lowerBound]
            volume += (mesh.positions[a] - o).dot((mesh.positions[b] - o).cross(mesh.positions[c] - o))
        }
        if volume <= 0 { return "wound inwards" }
        let points: ArraySlice<Vec3> = mesh.positions[vertices]
        switch piece.form {
        case .points(let expected): return compare(points, expected)
        case .sphere(let centre, let radius):
            for p in points where abs((p - centre).length - radius) > 1e-9 { return "off the sphere at \(p)" }
            let box: SnowflakeFoundryBox = SnowflakeFoundryBox(points)
            let whole: Bool = abs(box.high.y - centre.y - radius) < 1e-9 && abs(centre.y - box.low.y - radius) < 1e-9
            return whole && (box.middle - centre).length < 0.2 * radius ? nil : "not a whole sphere"
        case .capsule(let a, let b, let radius): return capsule(points, a, b, radius)
        case .box(let centre, let along, let half, let bevel): return boxed(points, centre, along, half, bevel)
        }
    }

    /// Both ways: every vertex is an expected point and every expected point is a vertex.
    static func compare(_ points: ArraySlice<Vec3>, _ expected: [Vec3]) -> String? {
        var hit: [Bool] = [Bool](repeating: false, count: expected.count)
        var last: Int = 0
        for p in points {
            var found: Bool = false
            for step in 0..<expected.count {
                let i: Int = (last + step) % expected.count
                let e: Vec3 = expected[i]
                if abs(p.x - e.x) > 1e-9 || abs(p.y - e.y) > 1e-9 || abs(p.z - e.z) > 1e-9 { continue }
                hit[i] = true
                last = i
                found = true
                break
            }
            if !found { return "unexpected point \(p)" }
        }
        for (i, there) in hit.enumerated() where !there { return "no vertex at \(expected[i])" }
        return nil
    }

    /// Every vertex `radius` from the segment, and the caps at both ends.
    static func capsule(_ points: ArraySlice<Vec3>, _ a: Vec3, _ b: Vec3, _ radius: Double) -> String? {
        let length: Double = (b - a).length
        let unit: Vec3 = (b - a) / length
        var low: Double = Double.infinity
        var high: Double = -Double.infinity
        for p in points {
            let s: Double = (p - a).dot(unit)
            low = min(low, s)
            high = max(high, s)
            let foot: Vec3 = a + unit * max(0, min(length, s))
            if abs((p - foot).length - radius) > 1e-9 { return "off the rod at \(p)" }
        }
        return abs(low + radius) < 1e-9 && abs(high - length - radius) < 1e-9 ? nil : "rod from \(low) to \(high)"
    }

    /// Every vertex `bevel` from the inner box, and all six sides reached.
    static func boxed(_ points: ArraySlice<Vec3>, _ centre: Vec3, _ along: Vec3, _ half: Vec3,
                      _ bevel: Double) -> String? {
        let up: Vec3 = Vec3(0, 1, 0)
        let out: Vec3 = along.cross(up)
        var high: Vec3 = Vec3(-1, -1, -1)
        var low: Vec3 = Vec3(1, 1, 1)
        for p in points {
            let d: Vec3 = p - centre
            let q: Vec3 = Vec3(d.dot(along), d.dot(up), d.dot(out))
            low = Vec3(min(low.x, q.x), min(low.y, q.y), min(low.z, q.z))
            high = Vec3(max(high.x, q.x), max(high.y, q.y), max(high.z, q.z))
            let rest: Vec3 = Vec3(max(0, abs(q.x) - half.x + bevel), max(0, abs(q.y) - half.y + bevel),
                                  max(0, abs(q.z) - half.z + bevel))
            if abs(rest.length - bevel) > 1e-9 { return "off the box at \(p)" }
        }
        let whole: Bool = SnowflakeFoundrySceneModel.near(high, half) && SnowflakeFoundrySceneModel.near(low, -half)
        return whole ? nil : "box \(low) … \(high) instead of \(half)"
    }

    /// The first problem of the shared validation with closure required, or nil.
    static func openProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid { return report.description }
        if !report.summary.isClosed || report.summary.boundaryEdges != 0 { return "a boundary edge" }
        return mesh.triangleCount == 0 ? "no triangle" : nil
    }

    /// Whether two shapes of `mesh` share a position (compared in steps of 1e-7).
    static func sharesPosition(_ mesh: Mesh, _ runs: [(vertices: Range<Int>, triangles: Range<Int>)]) -> Bool {
        var owner: [SIMD3<Int64>: Int] = [:]
        for (n, run) in runs.enumerated() {
            for p in mesh.positions[run.vertices] {
                let key: SIMD3<Int64> = SIMD3<Int64>(Int64((p.x * 1e7).rounded()), Int64((p.y * 1e7).rounded()),
                                                     Int64((p.z * 1e7).rounded()))
                if let other = owner[key], other != n { return true }
                owner[key] = n
            }
        }
        return false
    }
}

// MARK: - The walks

/// One compiled scene of a sweep, without its meshes.
struct SnowflakeFoundrySweepRow: Sendable {
    /// The level id.
    let id: String
    /// "start", "target" or "solution".
    let label: String
    /// The shown tick.
    let tick: Int
    /// The tier.
    let tier: Int
    /// The parts' kinds.
    var kinds: [SnowflakeFoundryScenePartKind] = []
    /// The parts' indices.
    var indices: [Int] = []
    /// The parts' vertices.
    var vertices: [Int] = []
    /// The parts' triangles.
    var triangles: [Int] = []
    /// The snapshot's records text.
    var recordsText: String = ""
    /// The snapshot's records digest.
    var recordsDigest: String = ""
    /// The snapshot's verdict.
    var verdict: String?
    /// The snapshot's judgement.
    var judgement: String = ""
    /// The detail row.
    var detailTier: Int = -1
    /// The snapshot's draw calls.
    var drawCalls: Int = 0
    /// The snapshot's vertex count.
    var vertexCount: Int = 0
    /// The sphere's centre.
    var centre: Vec3 = Vec3.zero
    /// The sphere's radius.
    var radius: Double = 0
    /// Every difference from the truth and the model, "<category>: <text>": a kind's word for a wrong place, or
    /// "compile", "parts", "counts", "records", "snapshot", "closed", "bounds".
    var problems: [String] = []

    /// Whether the scene was compiled; false for a line that the short sweep takes from the model.
    var compiled: Bool = true
    /// The meshes whose closure was checked here.
    var closed: Int = 0

    /// The triangle sum.
    var triangleCount: Int { triangles.reduce(0, +) }

    /// The shapes of `kind`, by the size of one shape.
    func shapes(_ kind: SnowflakeFoundryScenePartKind, _ size: Int) -> Int {
        guard let place = kinds.firstIndex(of: kind) else { return 0 }
        return vertices[place] % size == 0 ? vertices[place] / size : -1
    }
}

/// What the sweep measures on the two last-tick scenes (rows 0 and 3) of one rule while it has them.
struct SnowflakeFoundryMeasure: Sendable {
    /// Per kind the least distance of a vertex from the walls' inner sides, row 3.
    var walls: [String: Double] = [:]
    /// Per pair of shapes the least gap, rows 0 and 3.
    var gaps: [String: Double] = [:]
    /// The shapes whose place or height differs between rows 0 and 3.
    var moved: [String] = []
    /// Per shape name the least visible area, row 0.
    var fine: [String: SnowflakeFoundryArea] = [:]
    /// The same on row 3, for the seven levels with the smallest shapes.
    var coarse: [String: SnowflakeFoundryArea] = [:]
}

/// Both sweeps of one level.
struct SnowflakeFoundryLevelSweep: Sendable {
    /// The measures of start and target.
    var measures: [SnowflakeFoundryMeasure] = []
    /// Start and target at the last tick on tiers 0 … 3; in the short sweep some rows only hold the model's values
    /// (`compiled` false).
    var last: [SnowflakeFoundrySweepRow] = []
    /// Start and target at every tick on tier 3.
    var every: [SnowflakeFoundrySweepRow] = []
    /// The distinct meshes that were compared with the model.
    var distinct: Int = 0
    /// The witness through the same cache.
    var walk: SnowflakeFoundryWitnessWalk
}

/// One witness edit at the last tick on tier 3.
struct SnowflakeFoundryStepRow: Sendable {
    /// The level id.
    let id: String
    /// The edited dial.
    let dial: Int
    /// The parts "<word> <index>" that are new, gone or have other records.
    let changed: [String]
    /// The parts whose mesh or role changed although the records did not, or the reverse.
    let unexplained: [String]
    /// Whether the readout changed.
    let readoutChanged: Bool
}

/// One level's witness through the level's one cache.
struct SnowflakeFoundryWitnessWalk: Sendable {
    /// The level id.
    let id: String
    /// The rules, start and target included.
    var rules: Int = 0
    /// The edits.
    var steps: [SnowflakeFoundryStepRow] = []
    /// Whether every tick of every rule was compiled, not the last ones only.
    var replayed: Bool = false
    /// `partBuilds` after those ticks on tier 3; the model's keys when `replayed` is false.
    var everyBuilds: Int = 0
    /// The distinct keys of that walk in the model.
    var everyKeys: Int = 0
    /// `partBuilds` after the last ticks of all rules, before any other tick.
    var lastBuilds: Int = 0
    /// The distinct keys of the last ticks in the model.
    var lastKeys: Int = 0
    /// `levelBuilds` after every tick of every rule.
    var levelBuilds: Int = 0
    /// The builds on tier 3 that showing start and target again at every tick added.
    var rebuilt: Int = 0
    /// The snapshots compared with a fresh compile.
    var compared: Int = 0
    /// Every failure.
    var problems: [String] = []
}

/// Values written by index from worker threads under a lock.
final class SnowflakeFoundryIndexBox<Value: Sendable>: @unchecked Sendable {
    private let lock: NSLock = NSLock()
    private var slots: [Value?]
    private var taken: Int = 0

    /// `count` empty slots.
    init(count: Int) { slots = [Value?](repeating: nil, count: count) }

    /// The next index nobody works on, or nil.
    func next() -> Int? {
        lock.lock()
        defer { lock.unlock() }
        guard taken < slots.count else { return nil }
        taken += 1
        return taken - 1
    }

    /// Stores `value` at `index`.
    func set(_ index: Int, _ value: Value) {
        lock.lock()
        slots[index] = value
        lock.unlock()
    }

    /// The stored values in index order.
    func all() -> [Value] {
        lock.lock()
        defer { lock.unlock() }
        return slots.compactMap { $0 }
    }
}

extension SnowflakeFoundrySceneFixtures {
    /// The catalog indices of the five still levels.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]

    /// The curriculum's entries, loaded once; none when it does not load (every count check then fails).
    static let entries: [SnowflakeFoundryCurriculumEntry] = {
        do {
            return try SnowflakeFoundryCurriculum.load().entries
        } catch {
            return []
        }
    }()

    /// Runs `work` for every index on up to six threads and keeps the order. They are threads of their own: the tests
    /// that wait for a walk fill the shared pool, and a dispatch loop then ran on two cores only.
    static func each<Value: Sendable>(_ count: Int, _ work: @escaping @Sendable (Int) -> Value) -> [Value] {
        let box: SnowflakeFoundryIndexBox<Value> = SnowflakeFoundryIndexBox(count: count)
        let workers: Int = max(1, min(count, min(6, ProcessInfo.processInfo.activeProcessorCount)))
        let done: DispatchGroup = DispatchGroup()
        for _ in 0..<workers {
            done.enter()
            let thread: Thread = Thread {
                while let index = box.next() { box.set(index, work(index)) }
                done.leave()
            }
            thread.stackSize = 8 << 20
            thread.start()
        }
        done.wait()
        return box.all()
    }

    /// `rule` with dial `dial` at `value`.
    static func edited(_ rule: Rule, _ dial: Int, _ value: Int) -> Rule {
        var dials: [Int] = rule.dials
        dials[dial] = value
        return Rule(dials: dials)
    }

    /// The rules an entry's witness passes, the start first.
    static func witness(_ entry: SnowflakeFoundryCurriculumEntry) -> [Rule] {
        var rules: [Rule] = [Rule(dials: entry.level.dials)]
        for move in entry.moves { rules.append(edited(rules[rules.count - 1], move.dial, move.value)) }
        return rules
    }

    /// The rules of fx-small's path, the start first.
    static func fxPath() -> [Rule] {
        var rules: [Rule] = [Rule(dials: [1, 0, 0, 2, 2, 0])]
        for edit in fxEdits { rules.append(edited(rules[rules.count - 1], edit.dial, edit.value)) }
        return rules
    }

    /// The part of `scene` of a kind and index, or nil.
    static func part(_ scene: SnowflakeFoundrySceneSnapshot, _ kind: Kind,
                     _ index: Int = 0) -> SnowflakeFoundryScenePart? {
        for part in scene.parts where part.kind == kind && part.index == index { return part }
        return nil
    }

    // MARK: The sweeps

    /// Whether every scene of SC-001 is compiled (800 at the last ticks, all witnesses at every tick) or the short
    /// sweep of a shared runner, which leaves out the middle rows of 91 levels and the other ticks of 80 witnesses. The
    /// evidence runs of the scene and of its probe set `VC_FULL_SWEEP=1`.
    static let full: Bool = ProcessInfo.processInfo.environment["VC_FULL_SWEEP"] == "1"

    /// The levels that the short sweep compiles on the middle rows too: the seven of the spec's scene table and the two
    /// other extremes, sf-014 and sf-099. The middle rows have no builder of their own; only the segment counts differ.
    static let middle: Set<String> = ["sf-001", "sf-014", "sf-019", "sf-021", "sf-041", "sf-061", "sf-081", "sf-087",
                                      "sf-099"]

    /// The sweeps of all 100 levels: 800 scenes at the last tick (436 in the short sweep), 1,004 on tier 3 at every
    /// tick.
    static let sweeps: [SnowflakeFoundryLevelSweep] = {
        let known: [SnowflakeFoundrySceneSnapshot?] = fresh
        return each(entries.count) { (index: Int) in
            let level: String = entries[index].level.id
            let mine: [SnowflakeFoundrySceneSnapshot?] = replayed.contains(level)
                ? [known[2 * (index / 5)], known[2 * (index / 5) + 1]] : []
            return sweep(index, mine)
        }
    }()
    /// The 800 scenes: catalog order, start before target, tiers ascending.
    static let last: [SnowflakeFoundrySweepRow] = sweeps.flatMap(\.last)
    /// Those of them that were compiled: 800, or 436 in the short sweep.
    static let compiled: [SnowflakeFoundrySweepRow] = last.filter(\.compiled)
    /// The 1,004 scenes: catalog order, start before target, ticks ascending.
    static let every: [SnowflakeFoundrySweepRow] = sweeps.flatMap(\.every)

    /// One level through one cache: its witness on tier 3, then start and target at every tick on tier 3, where every
    /// part is in the cache already, and at the last tick on the other tiers. So each distinct mesh is built, and
    /// validated by the compiler, once.
    static func sweep(_ index: Int, _ fresh: [SnowflakeFoundrySceneSnapshot?]) -> SnowflakeFoundryLevelSweep {
        let entry: SnowflakeFoundryCurriculumEntry = entries[index]
        let level: Level = entry.level
        let cache: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        let places: SnowflakeFoundryScenePlaces = SnowflakeFoundryScenePlaces(level.mould)
        var seen: Set<String> = []
        var found: SnowflakeFoundryLevelSweep = SnowflakeFoundryLevelSweep(
            walk: walk(entry, cache, fresh, places, &seen))
        for (label, rule) in [("start", Rule(dials: level.dials)), ("target", entry.target)] {
            let truth: Truth = Truth(level, rule)
            for tick in 0...level.ticks {
                found.every.append(row(cache, level, rule, truth, label, tick, 3, places, &seen))
            }
        }
        found.walk.rebuilt = found.walk.replayed ? cache.partBuilds - found.walk.everyBuilds : 0
        for (label, rule) in [("start", Rule(dials: level.dials)), ("target", entry.target)] {
            let truth: Truth = Truth(level, rule)
            for tier in 0...3 {
                if full || tier == 0 || tier == 3 || middle.contains(level.id) {
                    found.last.append(row(cache, level, rule, truth, label, level.ticks, tier, places, &seen))
                    continue
                }
                var line: SnowflakeFoundrySweepRow = SnowflakeFoundrySweepRow(id: level.id, label: label,
                                                                              tick: level.ticks, tier: tier)
                let parts: [SnowflakeFoundryExpectedPart] = Model.parts(level, rule, truth, tick: level.ticks,
                                                                              row: tier)
                line.compiled = false
                line.recordsText = Model.recordsText(parts, truth)
                line.judgement = truth.judgement
                for part in parts {
                    line.kinds.append(part.kind)
                    line.vertices.append(part.count.v)
                    line.triangles.append(part.count.t)
                }
                line.vertexCount = line.vertices.reduce(0, +)
                found.last.append(line)
            }
            if let fine = try? cache.snapshot(rule: rule, tick: level.ticks, tier: 0),
               let coarse = try? cache.snapshot(rule: rule, tick: level.ticks, tier: 3) {
                found.measures.append(SnowflakeFoundrySceneTests.measure(level, truth, label, fine, coarse))
            }
        }
        found.distinct = seen.count
        return found
    }

    /// The fixture scenes of the probe on tiers 0 … 3: fx-small start and solution, cx-symmetry start, wide start and
    /// solution, thaw solution.
    static let fixtureScenes: [SnowflakeFoundrySweepRow] = {
        var jobs: [(level: Level, rule: Rule, label: String)] = []
        do {
            let small: Level = try fxSmall()
            let symmetry: Level = try cxSymmetry()
            let large: Level = try wide()
            jobs = [(small, Rule(dials: small.dials), "start"), (small, solution, "solution"),
                    (symmetry, Rule(dials: symmetry.dials), "start"), (large, Rule(dials: large.dials), "start"),
                    (large, solution, "solution"), (try thaw(), thawSolution, "solution")]
        } catch {
            return []
        }
        let work: [(level: Level, rule: Rule, label: String)] = jobs
        let rows: [[SnowflakeFoundrySweepRow]] = each(work.count) { (index: Int) in
            let level: Level = work[index].level
            let cache: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
            let truth: Truth = Truth(level, work[index].rule)
            var seen: Set<String> = []
            var found: [SnowflakeFoundrySweepRow] = []
            for tier in 0...3 {
                found.append(row(cache, level, work[index].rule, truth, work[index].label, level.ticks, tier,
                                 SnowflakeFoundryScenePlaces(level.mould), &seen,
                                 closure: tier == 0 || tier == 3))
            }
            return found
        }
        return rows.flatMap { $0 }
    }()

    /// Compiles one scene and compares it with truth and model.
    static func row(_ cache: SnowflakeFoundrySceneCache, _ level: Level, _ rule: Rule, _ truth: Truth, _ label: String,
                    _ tick: Int, _ tier: Int, _ places: SnowflakeFoundryScenePlaces, _ seen: inout Set<String>,
                    closure: Bool = false) -> SnowflakeFoundrySweepRow {
        do {
            let scene: SnowflakeFoundrySceneSnapshot = try cache.snapshot(rule: rule, tick: tick, tier: tier)
            return read(scene, level, rule, truth, label, tick, tier, places, &seen, closure: closure)
        } catch {
            var row: SnowflakeFoundrySweepRow = SnowflakeFoundrySweepRow(id: level.id, label: label, tick: tick,
                                                                         tier: tier)
            row.problems.append("compile: \(error)")
            return row
        }
    }

    /// Compares one scene with truth and model; a mesh whose key is in `seen` was compared before. `closure` adds the
    /// shared validation, which the compiler has run on the same mesh already.
    static func read(_ scene: SnowflakeFoundrySceneSnapshot, _ level: Level, _ rule: Rule, _ truth: Truth,
                     _ label: String, _ tick: Int, _ tier: Int, _ places: SnowflakeFoundryScenePlaces,
                     _ seen: inout Set<String>, closure: Bool = false) -> SnowflakeFoundrySweepRow {
        var row: SnowflakeFoundrySweepRow = SnowflakeFoundrySweepRow(id: level.id, label: label, tick: tick, tier: tier)
        for part in scene.parts {
            row.kinds.append(part.kind)
            row.indices.append(part.index)
            row.vertices.append(part.mesh.positions.count)
            row.triangles.append(part.mesh.triangleCount)
        }
        row.recordsText = scene.recordsText
        row.recordsDigest = scene.recordsDigest
        row.verdict = scene.verdict
        row.judgement = scene.judgement
        row.detailTier = scene.detailTier
        row.drawCalls = scene.drawCalls
        row.vertexCount = scene.vertexCount
        row.centre = scene.boundsCentre
        row.radius = scene.boundsRadius
        let expected: [SnowflakeFoundryExpectedPart] = Model.parts(level, rule, truth, tick: tick, row: tier)
        row.problems += outline(scene, level, rule, truth, expected, tick: tick, tier: tier)
        guard expected.count == scene.parts.count else { return row }
        for (n, want) in expected.enumerated() where scene.parts[n].kind == want.kind {
            guard seen.insert("\(tier) \(want.name) \(want.key)").inserted else { continue }
            let mesh: Mesh = scene.parts[n].mesh
            let scenery: String = "\(level.id) \(label) \(tick) \(tier) \(want.name)"
            if closure {
                row.closed += 1
                if let text = SnowflakeFoundryTaker.openProblem(mesh) {
                    row.problems.append("closed: \(scenery) \(text)")
                }
            }
            let pieces: [SnowflakeFoundryPiece] = Model.pieces(want, level, rule, truth, tick: tick, row: tier, places)
            for text in SnowflakeFoundryTaker.problems(mesh, pieces).prefix(3) {
                row.problems.append("\(Model.word(want.kind)): \(scenery) \(text)")
            }
        }
        if tier == 3 && tick == level.ticks { row.problems += sphere(scene) }
        return row
    }

    /// The differences of parts, counts, records and snapshot fields.
    static func outline(_ scene: SnowflakeFoundrySceneSnapshot, _ level: Level, _ rule: Rule, _ truth: Truth,
                        _ expected: [SnowflakeFoundryExpectedPart], tick: Int, tier: Int) -> [String] {
        var found: [String] = []
        let names: [String] = scene.parts.map { "\(Model.word($0.kind)) \($0.index)" }
        if names != expected.map(\.name) { found.append("parts: \(names)") }
        for (part, want) in zip(scene.parts, expected) {
            let count: SnowflakeFoundryCount = SnowflakeFoundryCount(v: part.mesh.positions.count,
                                                                     t: part.mesh.triangleCount)
            if count != want.count { found.append("counts: \(want.name) \(count.v)/\(count.t)") }
            if part.records != want.records { found.append("records: \(want.name) \(part.records)") }
            if part.role != Model.role(want.kind) { found.append("snapshot: role of \(want.name)") }
        }
        let text: String = Model.recordsText(expected, truth)
        if scene.recordsText != text { found.append("records: text") }
        if scene.recordsDigest != Truth.sha(text) { found.append("records: digest") }
        var ice: [SnowflakeFoundryFrozen] = []
        for item in scene.ice {
            ice.append(SnowflakeFoundryFrozen(cell: item.cell, at: item.frozenAt))
            if item.age != tick - item.frozenAt { found.append("snapshot: age of \(item.cell.text)") }
        }
        if ice != truth.frames[tick] { found.append("snapshot: ice") }
        if scene.verdict != (tick == level.ticks ? truth.physical : nil) { found.append("snapshot: verdict") }
        if scene.judgement != truth.judgement || scene.readout != truth.readout { found.append("snapshot: closing") }
        if scene.fingerprint != level.fingerprint || scene.rule != rule { found.append("snapshot: level or rule") }
        if scene.tick != tick || scene.tier != tier { found.append("snapshot: tick or tier") }
        if scene.vertexCount != expected.reduce(0, { $0 + $1.count.v }) { found.append("snapshot: vertices") }
        return found
    }

    /// The bounding sphere again: the box's middle and the farthest vertex.
    static func sphere(_ scene: SnowflakeFoundrySceneSnapshot) -> [String] {
        var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var high: Vec3 = -low
        for part in scene.parts {
            let box: SnowflakeFoundryBox = SnowflakeFoundryBox(part.mesh.positions[...])
            low = Vec3(min(low.x, box.low.x), min(low.y, box.low.y), min(low.z, box.low.z))
            high = Vec3(max(high.x, box.high.x), max(high.y, box.high.y), max(high.z, box.high.z))
        }
        let centre: Vec3 = (low + high) * 0.5
        var radius: Double = 0
        for part in scene.parts { for p in part.mesh.positions { radius = max(radius, (p - centre).length) } }
        let equal: Bool = Model.near(centre, scene.boundsCentre) && Model.near(radius, scene.boundsRadius)
        return equal ? [] : ["bounds: sphere"]
    }

    // MARK: The witnesses

    /// The levels whose start and target are compiled fresh, and whose witness the short sweep compiles at every tick:
    /// every fifth up to sf-100, which has the most keys.
    static let replayed: Set<String> = Set(stride(from: 5, through: 100, by: 5).map { String(format: "sf-%03d", $0) })

    /// The 100 witnesses: 410 rules, 310 edits.
    static let walks: [SnowflakeFoundryWitnessWalk] = sweeps.map(\.walk)

    /// Start and target of the `replayed` levels at the last tick on tier 3, each compiled without a cache.
    static let fresh: [SnowflakeFoundrySceneSnapshot?] = {
        let chosen: [SnowflakeFoundryCurriculumEntry] = entries.filter { replayed.contains($0.level.id) }
        return each(2 * chosen.count) { (n: Int) in
            let entry: SnowflakeFoundryCurriculumEntry = chosen[n / 2]
            let rule: Rule = n % 2 == 0 ? Rule(dials: entry.level.dials) : entry.target
            return try? SnowflakeFoundrySceneCompiler.compile(entry.level, rule: rule, tick: entry.level.ticks, tier: 3)
        }
    }()

    /// One witness on tier 3 through `cache`: the last tick of every rule, each scene compared with the model and with
    /// the one before; start and target of `replayed` levels also with the
    /// fresh scenes; then every tick of every rule (in the short sweep for those levels only).
    static func walk(_ entry: SnowflakeFoundryCurriculumEntry, _ cache: SnowflakeFoundrySceneCache,
                     _ fresh: [SnowflakeFoundrySceneSnapshot?], _ places: SnowflakeFoundryScenePlaces,
                     _ seen: inout Set<String>) -> SnowflakeFoundryWitnessWalk {
        let level: Level = entry.level
        let rules: [Rule] = witness(entry)
        var found: SnowflakeFoundryWitnessWalk = SnowflakeFoundryWitnessWalk(id: level.id)
        found.rules = rules.count
        found.replayed = full || replayed.contains(level.id)
        var before: SnowflakeFoundrySceneSnapshot?
        var everyKeys: Set<String> = []
        var lastKeys: Set<String> = []
        let cached: Set<Kind> = [.dial, .clock, .arms, .ice]
        let truths: [Truth] = rules.map { Truth(level, $0) }
        do {
            for (n, rule) in rules.enumerated() {
                let scene: SnowflakeFoundrySceneSnapshot = try cache.snapshot(rule: rule, tick: level.ticks, tier: 3)
                found.problems += read(scene, level, rule, truths[n], rule.line, level.ticks, 3, places,
                                       &seen).problems
                if !fresh.isEmpty && (n == 0 || n == rules.count - 1) {
                    if fresh.count != 2 || scene != fresh[n == 0 ? 0 : 1] {
                        found.problems.append("\(level.id) \(rule.line): cache")
                    }
                    found.compared += 1
                }
                if let before { found.steps.append(step(level, entry.moves[n - 1].dial, before, scene)) }
                before = scene
            }
            found.lastBuilds = cache.partBuilds
            for (n, rule) in rules.enumerated() {
                for tick in 0...level.ticks {
                    let parts: [SnowflakeFoundryExpectedPart] = Model.parts(level, rule, truths[n], tick: tick, row: 3)
                    for part in parts where cached.contains(part.kind) {
                        everyKeys.insert("\(part.name) \(part.key)")
                        if tick == level.ticks { lastKeys.insert("\(part.name) \(part.key)") }
                    }
                    if !found.replayed { continue }
                    let scene: SnowflakeFoundrySceneSnapshot = try cache.snapshot(rule: rule, tick: tick, tier: 3)
                    if scene.recordsText != Model.recordsText(parts, truths[n]) {
                        found.problems.append("\(level.id) \(rule.line) \(tick): records")
                    }
                }
            }
            found.everyBuilds = found.replayed ? cache.partBuilds : everyKeys.count
            found.levelBuilds = cache.levelBuilds
        } catch {
            found.problems.append("\(level.id): \(error)")
        }
        found.everyKeys = everyKeys.count
        found.lastKeys = lastKeys.count
        return found
    }

    /// What differs between the scenes on both sides of an edit.
    static func step(_ level: Level, _ dial: Int, _ a: SnowflakeFoundrySceneSnapshot,
                     _ b: SnowflakeFoundrySceneSnapshot) -> SnowflakeFoundryStepRow {
        var changed: [String] = []
        var unexplained: [String] = []
        for kind in Kind.allCases {
            for index in 0...(kind == .dial ? 5 : 0) {
                let one: SnowflakeFoundryScenePart? = part(a, kind, index)
                let other: SnowflakeFoundryScenePart? = part(b, kind, index)
                let name: String = "\(Model.word(kind)) \(index)"
                let records: Bool = one?.records != other?.records
                if records { changed.append(name) }
                if records == (one?.mesh == other?.mesh) || one?.role != other?.role && one != nil && other != nil {
                    unexplained.append(name)
                }
            }
        }
        return SnowflakeFoundryStepRow(id: level.id, dial: dial, changed: changed, unexplained: unexplained,
                                       readoutChanged: a.readout != b.readout)
    }
}
