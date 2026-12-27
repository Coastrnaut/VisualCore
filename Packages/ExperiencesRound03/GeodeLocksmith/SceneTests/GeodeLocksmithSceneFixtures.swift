// GeodeLocksmithSceneFixtures — feature R03-G25-04 T-R03G2504-006 and 011 (agent B) (FR-R03G2504-006;
// SC-R03G2504-001 and 004; contracts/scene.md §2 … §5 and §7). What the scene tests share:
// - `GeodeLocksmithSceneFixtures`: ten literal kernel levels with R03-G25-01's fingerprints, the full geode of 18 or 36
//   crystals, the 550 settings of contract §4 and the curriculum;
// - `GeodeLocksmithSceneModel`: rules, layout, solids, pieces, counts and records again, from the contract's text;
// - `GeodeLocksmithTaker`: reads piece n of a part as its vertex run n and compares it with the model.
//
// The model calls neither the scene target nor `HexLayout`, `HexCell.rotated(by:)`, `HexCell.distance` or
// `GeodeLocksmithGeode`. Rules and records are integers; places are compared within 1e-9.
import Dispatch
import Foundation
import GeodeLocksmithCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import GeodeLocksmithScene

// MARK: - The levels

/// Literal levels, settings and the curriculum.
enum GeodeLocksmithSceneFixtures {
    typealias Level = GeodeLocksmithLevel
    typealias State = GeodeLocksmithState
    typealias Entry = GeodeLocksmithCurriculumEntry
    typealias Kind = GeodeLocksmithScenePartKind
    typealias Model = GeodeLocksmithSceneModel

    /// The fingerprints of R03-G25-01's levels, in the order of `all()`: the judgement digests over every reachable
    /// state that GeodeLocksmithGeodeTests.swift:58 … :67 pins.
    static let fingerprints: [String] = [
        "2a673e0a83bdc96766318ad705fef6f60ed085a894f8d712c254d539eccae97b",
        "fb6f05cdc0b0e159a4a1d458484fd639ea411c608a3ab5ca558ff0bbeadf24c4",
        "19f5e159dac144f786778b8e20d2aebd076e69b0343b0f6e70cfa453f977b682",
        "4dd8f6731dba03600f5868047cebec8e510fb2d082df818ce4370b5a1285b5c1",
        "068220903c52d1f12bacba17ca8c1296fd99fdea78301c94348800de6b1e9b00",
        "000fb1b691f1772ee5c6c02d6ba6a91d8edc1faa788728c96ad6f5382554b8f7",
        "5008cffd15f34aa81067c45e9378eacb3ceb9a1850c13f6236a121f67883e0fc",
        "d67d2b0daec170ef7dcc8cb61dc6491b1b99f82ac307686eecb086ac69b1a41a",
        "c2aec7930eb4778aac740422e763e8db94868c895837fed8a7d9e3eb24b33825",
        "0c9f5d98a39afdd6bda36760e5d680fc61655dfc6c0739b9b781b174d407b1f3",
    ]

    /// The cells of a text "q.r q.r …"; an unreadable number reads as 99, which no level accepts.
    static func cells(_ text: String) -> [HexCell] {
        var found: [HexCell] = []
        for part in text.split(separator: " ") {
            let halves: [Substring] = part.split(separator: ".")
            let q: Int = halves.first.flatMap { Int($0) } ?? 99
            let r: Int = halves.last.flatMap { Int($0) } ?? 99
            found.append(HexCell(q: q, r: r))
        }
        return found
    }

    /// The setting of a line "<turns>/<normal>/<offset>"; an unreadable number reads as 99, which no level accepts.
    static func state(_ line: String) -> State {
        let parts: [Substring] = line.split(separator: "/")
        let turns: [Int] = (parts.first ?? "").map { $0.wholeNumberValue ?? 99 }
        let normal: Int = parts.count == 3 ? Int(parts[1]) ?? 99 : 99
        let offset: Int = parts.count == 3 ? Int(parts[2]) ?? 99 : 99
        return State(turns: turns, cutNormal: normal, cutOffset: offset)
    }

    /// A checked level "r03-g25-<name>" of literal values.
    static func level(_ name: String, rings: Int, crystals: String, start: String, locked: [Int] = [],
                      target: String, budget: Int, impossible: Bool = false) throws -> Level {
        let stored: [HexCell] = cells(crystals)
        let wanted: [HexCell] = cells(target)
        let first: State = state(start)
        return try Level(id: "r03-g25-" + name, rings: rings, crystalQ: stored.map(\.q), crystalR: stored.map(\.r),
                         turns: first.turns, cutNormal: first.cutNormal, cutOffset: first.cutOffset, locked: locked,
                         targetQ: wanted.map(\.q), targetR: wanted.map(\.r), budget: budget,
                         certifiedImpossible: impossible)
    }

    /// The certified fixture: solution 43/2/1 from its start 51/1/1.
    static func fxSmall() throws -> Level {
        try level("fx-small", rings: 2, crystals: "2.-2 0.-1 1.-1 2.0 -2.1", start: "51/1/1",
                  target: "2.-1 -2.0 -1.0 -1.1", budget: 6)
    }

    /// Certified impossible: the rings do not hold the wanted numbers.
    static func cxMass() throws -> Level {
        try level("cx-mass", rings: 2, crystals: "2.-2 0.-1 1.-1 2.0 -2.1", start: "51/1/1",
                  target: "1.0 -1.1 0.1", budget: 4, impossible: true)
    }

    /// Certified impossible: no turn gives the wanted shape.
    static func cxShape() throws -> Level {
        try level("cx-shape", rings: 2, crystals: "2.-2 2.-1 1.0", start: "00/0/0", target: "2.-2 0.2", budget: 4,
                  impossible: true)
    }

    /// Certified impossible: no cut parts the crystals as wanted.
    static func cxCleave() throws -> Level {
        try level("cx-cleave", rings: 2, crystals: "2.-2 0.-1 -1.0 1.0 0.1 -2.2", start: "01/0/0",
                  target: "2.-2 -2.2", budget: 6, impossible: true)
    }

    /// The inner ring locked.
    static func solo() throws -> Level {
        try level("solo", rings: 2, crystals: "1.-1 2.0 0.1 1.1 -1.2", start: "20/5/-1", locked: [0],
                  target: "2.0 0.1 1.1", budget: 5)
    }

    /// The outer ring locked.
    static func locked() throws -> Level {
        try level("locked", rings: 2, crystals: "2.-2 0.-1 -2.0 -1.0 -1.1 -2.2 0.2", start: "00/2/0", locked: [1],
                  target: "2.-2 1.-1 -2.2 0.2", budget: 5)
    }

    /// Both rings free, eight crystals.
    static func plain() throws -> Level {
        try level("plain", rings: 2, crystals: "0.-2 2.-2 1.-1 1.0 2.0 -2.1 0.1 1.1", start: "04/3/-1",
                  target: "0.-2 1.-2 -2.0 -1.0 -1.1 -2.2", budget: 8)
    }

    /// Three rings, nine crystals.
    static func deep() throws -> Level {
        try level("deep", rings: 3, crystals: "1.-3 2.-2 0.-1 1.-1 2.-1 -2.1 1.2 -3.3 0.3", start: "315/5/0",
                  target: "2.-1 3.-1 3.0 -1.1 0.1 0.3", budget: 8)
    }

    /// Three rings, seventeen crystals.
    static func wide() throws -> Level {
        try level("wide", rings: 3,
                  crystals: "0.-3 1.-3 2.-3 -1.-2 1.-2 2.-2 -1.-1 0.-1 -2.0 -1.0 -3.1 0.1 2.1 -2.2 0.2 -3.3 -2.3",
                  start: "341/5/3", target: "0.-3 1.-3 2.-3 -1.-2 2.-2 1.-1 2.0 -1.1 0.1 2.1 -1.2 0.2", budget: 12)
    }

    /// One edit of budget.
    static func tight() throws -> Level {
        try level("tight", rings: 2, crystals: "-2.0 -1.0 0.1 1.1 -2.2 -1.2", start: "13/0/1",
                  target: "0.-2 -1.-1 0.-1 -2.1 -1.1", budget: 1)
    }

    /// The ten levels in the order of `fingerprints`.
    static func all() throws -> [Level] {
        [try fxSmall(), try cxMass(), try cxShape(), try cxCleave(), try solo(), try locked(), try plain(), try deep(),
         try wide(), try tight()]
    }

    /// The solution of fx-small.
    static let solution: State = State(turns: [4, 3], cutNormal: 2, cutOffset: 1)

    /// A geode with a crystal and a target cell on each of its 18 or 36 cells and the start "00/2/0" or "000/2/0"; no
    /// ring is locked. With three rings it is the dense level of contract §7.
    static func full(rings: Int) throws -> Level {
        let everywhere: String = Model.cells(rings: rings).map(\.text).joined(separator: " ")
        return try level("full-\(rings)", rings: rings, crystals: everywhere,
                         start: String(repeating: "0", count: rings) + "/2/0", target: everywhere, budget: 6)
    }

    /// The 34 or 44 settings of contract §4: the start; without its last turn; with one more turn 0; each ring at every
    /// turn −1 … 6; every normal −1 … 6; every offset −R − 1 … R + 1. Repetitions of the start stay.
    static func settings(_ level: Level) -> [State] {
        let start: State = level.startState
        var found: [State] = [start]
        found.append(State(turns: Array(start.turns.dropLast()), cutNormal: start.cutNormal,
                           cutOffset: start.cutOffset))
        found.append(State(turns: start.turns + [0], cutNormal: start.cutNormal, cutOffset: start.cutOffset))
        for ring in 0..<level.rings {
            for turn in -1...6 { found.append(edited(start, ring: ring, turn: turn)) }
        }
        for normal in -1...6 {
            found.append(State(turns: start.turns, cutNormal: normal, cutOffset: start.cutOffset))
        }
        for offset in (-level.rings - 1)...(level.rings + 1) {
            found.append(State(turns: start.turns, cutNormal: start.cutNormal, cutOffset: offset))
        }
        return found
    }

    /// `state` with ring `ring` at `turn`.
    static func edited(_ state: State, ring: Int, turn: Int) -> State {
        var turns: [Int] = state.turns
        turns[ring] = turn
        return State(turns: turns, cutNormal: state.cutNormal, cutOffset: state.cutOffset)
    }

    /// The catalog indices of the five pinned levels.
    static let pinnedIndices: [Int] = [0, 20, 40, 60, 80]

    /// The curriculum's entries, loaded once; none when it does not load (every count check then fails).
    static let entries: [Entry] = {
        do {
            return try GeodeLocksmithCurriculum.load().entries
        } catch {
            return []
        }
    }()

    /// The settings that an entry's witness passes, the start first; the edits are applied here.
    static func witness(_ entry: Entry) -> [State] {
        var found: [State] = [entry.level.startState]
        for move in entry.moves {
            let now: State = found[found.count - 1]
            switch move {
            case let .turnRing(ring, step):
                found.append(edited(now, ring: ring, turn: (now.turns[ring] + step + 6) % 6))
            case let .turnCut(step):
                found.append(State(turns: now.turns, cutNormal: (now.cutNormal + step + 6) % 6,
                                   cutOffset: now.cutOffset))
            case let .shiftCut(step):
                found.append(State(turns: now.turns, cutNormal: now.cutNormal, cutOffset: now.cutOffset + step))
            }
        }
        return found
    }
}

// MARK: - The rules, written again

/// What a level shows at a setting: placed crystals, key, judgement and readout, from the rule text of R03-G25-01.
struct GeodeLocksmithSceneTruth: Sendable {
    /// The cut's normals 0 … 5 as (a, b) of a·q + b·r.
    static let normals: [(a: Int, b: Int)] = [(1, 0), (1, 1), (0, 1), (-1, 0), (-1, -1), (0, -1)]

    /// Per ring the placed crystals, row by row.
    let placed: [[HexCell]]
    /// The standing crystals, row by row.
    let key: [HexCell]
    /// The target cells, row by row.
    let target: [HexCell]
    /// "solved", "missing:q.r" or "excess:q.r".
    let physical: String
    /// The cell that `physical` names.
    let named: HexCell?
    /// `physical`, or "impossible" on a certified-impossible level.
    let judgement: String
    /// The readout hash.
    let readout: String

    /// The truth of `level` at a board `state`.
    init(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) {
        var stored: [HexCell] = []
        for i in level.crystalQ.indices { stored.append(HexCell(q: level.crystalQ[i], r: level.crystalR[i])) }
        var goal: [HexCell] = []
        for i in level.targetQ.indices { goal.append(HexCell(q: level.targetQ[i], r: level.targetR[i])) }
        goal = Self.rows(goal)
        var rings: [[HexCell]] = []
        var held: [HexCell] = []
        for ring in 0..<level.rings {
            var mine: [HexCell] = []
            for cell in stored where Self.ring(cell) == ring + 1 { mine.append(Self.turned(cell, state.turns[ring])) }
            mine = Self.rows(mine)
            rings.append(mine)
            for cell in mine where Self.keeps(state, cell) { held.append(cell) }
        }
        held = Self.rows(held)
        placed = rings
        key = held
        target = goal
        let missing: HexCell? = goal.first { !held.contains($0) }
        let excess: HexCell? = held.first { !goal.contains($0) }
        named = missing ?? excess
        let text: String
        if let missing {
            text = "missing:" + Self.text(missing)
        } else if let excess {
            text = "excess:" + Self.text(excess)
        } else {
            text = "solved"
        }
        physical = text
        judgement = level.certifiedImpossible ? "impossible" : text
        var out: String = "rings \(level.rings)\ncrystals \(Self.list(Self.rows(stored)))\n"
        out += "state \(Self.line(state))\n"
        for (i, cells) in rings.enumerated() { out += "ring \(i + 1) \(Self.list(cells))\n" }
        out += "cut \(state.cutNormal) \(state.cutOffset)\nkey \(Self.list(held))\ntarget \(Self.list(goal))\n"
        readout = Self.sha(out + "judgement \(text)\n")
    }

    /// Whether `cell` is on the kept side: a·q + b·r ≤ offset.
    static func keeps(_ state: GeodeLocksmithState, _ cell: HexCell) -> Bool {
        let normal: (a: Int, b: Int) = normals[state.cutNormal]
        return normal.a * cell.q + normal.b * cell.r <= state.cutOffset
    }

    /// The ring 1 … 3 of `cell`: its distance from the middle.
    static func ring(_ cell: HexCell) -> Int { max(abs(cell.q), abs(cell.r), abs(cell.q + cell.r)) }

    /// `cell` after `turn` sixth-turns (q, r) → (−r, q + r).
    static func turned(_ cell: HexCell, _ turn: Int) -> HexCell {
        var q: Int = cell.q
        var r: Int = cell.r
        for _ in 0..<turn { (q, r) = (-r, q + r) }
        return HexCell(q: q, r: r)
    }

    /// `cells` by r, then q.
    static func rows(_ cells: [HexCell]) -> [HexCell] { cells.sorted { ($0.r, $0.q) < ($1.r, $1.q) } }

    /// "q.r".
    static func text(_ cell: HexCell) -> String { "\(cell.q).\(cell.r)" }

    /// "q.r;q.r;…".
    static func list(_ cells: [HexCell]) -> String { cells.map { text($0) }.joined(separator: ";") }

    /// "<turns>/<normal>/<offset>".
    static func line(_ state: GeodeLocksmithState) -> String {
        state.turns.map(String.init).joined() + "/\(state.cutNormal)/\(state.cutOffset)"
    }

    /// SHA-256 hex of `text`.
    static func sha(_ text: String) -> String { StableHash.sha256Hex(Array(text.utf8)) }

    /// The first failing check of contract §4, 2 … 6, in its order; nil for a board.
    static func boardReason(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState) -> String? {
        if state.turns.count != level.rings { return "rings" }
        for (i, turn) in state.turns.enumerated() where turn < 0 || turn > 5 { return "turn \(i)" }
        if state.cutNormal < 0 || state.cutNormal > 5 { return "normal" }
        if abs(state.cutOffset) > level.rings { return "offset" }
        for i in level.locked.sorted() where state.turns[i] != level.turns[i] { return "locked \(i)" }
        return nil
    }
}

// MARK: - The model, from contracts/scene.md §2 and §3

/// Vertices and triangles.
struct GeodeLocksmithCount: Sendable, Equatable {
    /// Vertices.
    var v: Int
    /// Triangles.
    var t: Int

    static func + (a: GeodeLocksmithCount, b: GeodeLocksmithCount) -> GeodeLocksmithCount {
        GeodeLocksmithCount(v: a.v + b.v, t: a.t + b.t)
    }
}

/// A half-space a·x + b·y + c·z ≤ d in thousandths of a step.
struct GeodeLocksmithPlane: Sendable {
    /// The x coefficient.
    let a: Int
    /// The y coefficient.
    let b: Int
    /// The z coefficient.
    let c: Int
    /// The bound.
    let d: Int

    /// Whether `other` bounds the same half-space.
    func same(_ other: HalfSpace) -> Bool {
        let mine: [Int] = [a, b, c, d]
        let theirs: [Int] = [Int(other.a), Int(other.b), Int(other.c), Int(other.d)]
        for i in 0..<4 {
            for j in 0..<i where mine[i] * theirs[j] != mine[j] * theirs[i] { return false }
        }
        return a * theirs[0] + b * theirs[1] + c * theirs[2] > 0
    }

    /// a·x + b·y + c·z − d.
    func excess(_ p: Vec3) -> Double { Double(a) * p.x + Double(b) * p.y + Double(c) * p.z - Double(d) }
}

/// One solid of contract §2.2: its half-spaces, how many of them cut the start box, and its corners.
struct GeodeLocksmithSolid: Sendable {
    /// Every half-space that must keep a face.
    let planes: [GeodeLocksmithPlane]
    /// The cuts among them.
    let cuts: Int
    /// The corners in thousandths, found by meeting every three planes.
    let corners: [Vec3]
    /// Vertices and triangles when every face has its own corners.
    let count: GeodeLocksmithCount

    /// The solid of `planes`.
    init(_ planes: [GeodeLocksmithPlane], cuts: Int) {
        self.planes = planes
        self.cuts = cuts
        var found: [Vec3] = []
        for i in planes.indices {
            for j in 0..<i {
                for k in 0..<j {
                    guard let p = Self.meet(planes[i], planes[j], planes[k]) else { continue }
                    if planes.contains(where: { $0.excess(p) > 1e-5 }) { continue }
                    if found.contains(where: { ($0 - p).length < 1e-6 }) { continue }
                    found.append(p)
                }
            }
        }
        corners = found
        var sum: GeodeLocksmithCount = GeodeLocksmithCount(v: 0, t: 0)
        for plane in planes {
            let on: Int = found.filter { abs(plane.excess($0)) < 1e-5 }.count
            sum = sum + GeodeLocksmithCount(v: on, t: max(0, on - 2))
        }
        count = sum
    }

    /// The common point of three planes (Cramer's rule), or nil.
    static func meet(_ p: GeodeLocksmithPlane, _ q: GeodeLocksmithPlane, _ r: GeodeLocksmithPlane) -> Vec3? {
        func det(_ x: (Int, Int, Int), _ y: (Int, Int, Int), _ z: (Int, Int, Int)) -> Int {
            let first: Int = x.0 * (y.1 * z.2 - y.2 * z.1)
            let second: Int = x.1 * (y.0 * z.2 - y.2 * z.0)
            let third: Int = x.2 * (y.0 * z.1 - y.1 * z.0)
            return first - second + third
        }
        let down: Int = det((p.a, p.b, p.c), (q.a, q.b, q.c), (r.a, r.b, r.c))
        if down == 0 { return nil }
        let x: Int = det((p.d, p.b, p.c), (q.d, q.b, q.c), (r.d, r.b, r.c))
        let y: Int = det((p.a, p.d, p.c), (q.a, q.d, q.c), (r.a, r.d, r.c))
        let z: Int = det((p.a, p.b, p.d), (q.a, q.b, q.d), (r.a, r.b, r.d))
        return Vec3(Double(x) / Double(down), Double(y) / Double(down), Double(z) / Double(down))
    }

    /// The highest corner.
    var height: Double { corners.map(\.y).max() ?? 0 }
    /// The furthest corner from the upright axis.
    var reach: Double { corners.map { Vec2($0.x, $0.z).length }.max() ?? 0 }
}

/// One expected piece: its name, its counts and what its vertices must be.
struct GeodeLocksmithPiece: Sendable {
    /// What a piece is.
    enum Role: String, Sendable {
        case floor, core, rim, crust, druse, seat, band, stud, standing, stub, ridge, endPlus, endMinus, verdict, fault
    }

    /// How its vertices are described.
    enum Form: Sendable {
        /// Exactly these points.
        case points([Vec3])
        /// All on this sphere, from pole to pole.
        case sphere(Vec3, Double)
        /// All on an upright cube of this edge, rounded by the bevel.
        case cube(Vec3, edge: Double, bevel: Double)
    }

    /// What it is.
    let role: Role
    /// Its counts.
    let count: GeodeLocksmithCount
    /// Its vertices.
    let form: Form
}

/// One expected part.
struct GeodeLocksmithExpectedPart: Sendable {
    /// The kind.
    let kind: GeodeLocksmithScenePartKind
    /// The ring index, else 0.
    let index: Int
    /// The records.
    let records: String
    /// The pieces in merge order.
    let pieces: [GeodeLocksmithPiece]

    /// The counts.
    var count: GeodeLocksmithCount { pieces.reduce(GeodeLocksmithCount(v: 0, t: 0)) { $0 + $1.count } }
    /// "<kind> <index>".
    var name: String { "\(GeodeLocksmithSceneModel.word(kind)) \(index)" }
}

/// Layout, solids, pieces, counts and records of the scene, written again from the contract.
enum GeodeLocksmithSceneModel {
    typealias Count = GeodeLocksmithCount
    typealias Piece = GeodeLocksmithPiece
    typealias Part = GeodeLocksmithExpectedPart
    typealias Plane = GeodeLocksmithPlane
    typealias Solid = GeodeLocksmithSolid
    typealias Truth = GeodeLocksmithSceneTruth
    typealias Kind = GeodeLocksmithScenePartKind

    /// The rows of spec C6: druse crystals, bevel level, ball segments.
    static let rows: [(druse: Int, bevel: Int, ball: Int)] = [(96, 2, 4), (72, 1, 3), (48, 0, 3), (24, 0, 3)]
    /// The budgets of the family "Crystal solids" on tiers 0 … 3, vertices.
    static let budgets: [Int] = [262_144, 157_286, 91_750, 52_428]
    /// √3 ÷ 2.
    static let rowStep: Double = 0.75.squareRoot()

    /// The record word of a kind.
    static func word(_ kind: Kind) -> String {
        switch kind {
        case .geode: return "geode"
        case .druse: return "druse"
        case .seats: return "seats"
        case .shell: return "shell"
        case .crystals: return "crystals"
        case .cut: return "cut"
        case .verdict: return "verdict"
        case .fault: return "fault"
        }
    }

    /// The colour role of a kind: the one of the same name.
    static func role(_ kind: Kind) -> GeodeLocksmithSceneColorRole {
        switch kind {
        case .geode: return .geode
        case .druse: return .druse
        case .seats: return .seats
        case .shell: return .shell
        case .crystals: return .crystals
        case .cut: return .cut
        case .verdict: return .verdict
        case .fault: return .fault
        }
    }

    // MARK: Layout

    /// The cells of rings 1 … `rings`, row by row.
    static func cells(rings: Int) -> [HexCell] {
        var found: [HexCell] = []
        for r in -rings...rings {
            for q in -rings...rings where (1...rings).contains(Truth.ring(HexCell(q: q, r: r))) {
                found.append(HexCell(q: q, r: r))
            }
        }
        return found
    }

    /// The world place of (q, r) at height y (spec C1): q runs east, r to the north-east.
    static func at(_ q: Double, _ r: Double, _ y: Double) -> Vec3 { Vec3(q + r / 2, y, -r * rowStep) }

    /// The world place of a cell at height y.
    static func at(_ cell: HexCell, _ y: Double) -> Vec3 { at(Double(cell.q), Double(cell.r), y) }

    /// The unit vector 60° · k counter-clockwise from the east, seen from above.
    static func direction(_ k: Int) -> Vec3 {
        let steps: [(q: Double, r: Double)] = [(1, 0), (0, 1), (-1, 1), (-1, 0), (0, -1), (1, -1)]
        return at(steps[k % 6].q, steps[k % 6].r, 0)
    }

    /// The middle, unit normal, unit direction along the ridge and half length of a cut (contract §2.4).
    static func cut(rings: Int, normal: Int, offset: Int) -> (middle: Vec3, normal: Vec3, along: Vec3, half: Double) {
        // The normal of a·q + b·r in the plane: the angle −30° + 60° · n.
        let angle: Double = (Double(normal) * 60 - 30) * Double.pi / 180
        let across: Vec3 = Vec3(cos(angle), 0, -sin(angle))
        let along: Vec3 = Vec3(-sin(angle), 0, -cos(angle))
        let distance: Double = (Double(offset) + 0.5) * rowStep
        let half: Double = Double(rings) + 0.75 - abs(distance) / 3.0.squareRoot()
        return (across * distance, across, along, half)
    }

    // MARK: Solids

    /// The four shapes in the order of the source's table.
    static let shapes: [(name: String, block: Bool, full: Bool)] = [
        ("pointed full", false, true), ("pointed stub", false, false), ("block full", true, true),
        ("block stub", true, false),
    ]

    /// The half-spaces of contract §2.2 and how many of them are cuts; level 0, 1 or 2.
    static func solid(block: Bool, full: Bool, level: Int) -> Solid {
        if block {
            let top: Int = full ? 500 : 120
            let box: [(n: [Int], d: Int)] = [([1, 0, 0], 190), ([-1, 0, 0], 190), ([0, 1, 0], top), ([0, -1, 0], 0),
                                             ([0, 0, 1], 190), ([0, 0, -1], 190)]
            var planes: [Plane] = box.map { Plane(a: $0.n[0], b: $0.n[1], c: $0.n[2], d: $0.d) }
            if level > 0 {
                let depth: Int = level == 2 ? 40 : 24
                for i in 0..<6 {
                    for j in 0..<i where i / 2 != j / 2 {
                        planes.append(Plane(a: box[i].n[0] + box[j].n[0], b: box[i].n[1] + box[j].n[1],
                                            c: box[i].n[2] + box[j].n[2], d: box[i].d + box[j].d - depth))
                    }
                }
            }
            return Solid(planes, cuts: planes.count - 6)
        }
        let six: [(a: Int, c: Int)] = [(26, 15), (0, 30), (-26, 15), (-26, -15), (0, -30), (26, -15)]
        var planes: [Plane] = [Plane(a: 0, b: -1, c: 0, d: 0)]
        if !full { planes.append(Plane(a: 0, b: 1, c: 0, d: 120)) }
        let kept: Int = planes.count
        for k in 0..<6 {
            let n: (a: Int, c: Int) = six[k]
            let s: (a: Int, c: Int) = (n.a + six[(k + 1) % 6].a, n.c + six[(k + 1) % 6].c)
            planes.append(Plane(a: n.a, b: 0, c: n.c, d: 7_280))
            if full { planes.append(Plane(a: n.a, b: 28, c: n.c, d: 17_360)) }
            if level > 0 { planes.append(Plane(a: s.a, b: 0, c: s.c, d: 13_624)) }
            if level > 0 && full { planes.append(Plane(a: s.a, b: 56, c: s.c, d: 33_320)) }
            if level > 1 && full { planes.append(Plane(a: 2 * n.a, b: 28, c: 2 * n.c, d: 23_940)) }
            if level > 1 && !full { planes.append(Plane(a: n.a, b: 30, c: n.c, d: 10_480)) }
        }
        return Solid(planes, cuts: planes.count - kept)
    }

    /// The twelve solids: index 3 · shape + level.
    static let solids: [Solid] = {
        var found: [Solid] = []
        for shape in shapes {
            for level in 0..<3 { found.append(solid(block: shape.block, full: shape.full, level: level)) }
        }
        return found
    }()

    /// The solid of a standing or cleaved crystal at bevel level `level`.
    static func solid(block: Bool, kept: Bool, level: Int) -> Solid {
        solids[3 * ((block ? 2 : 0) + (kept ? 0 : 1)) + level]
    }

    /// `solid` on the place `foot`, turned by `turn` sixth-turns and scaled by `share`.
    static func laid(_ role: Piece.Role, _ solid: Solid, _ foot: Vec3, turn: Int, share: Double = 1) -> Piece {
        let east: Vec3 = direction(turn)
        let south: Vec3 = Vec3(-east.z, 0, east.x)
        var points: [Vec3] = []
        for corner in solid.corners {
            let p: Vec3 = corner * (0.001 * share)
            points.append(foot + east * p.x + Vec3(0, p.y, 0) + south * p.z)
        }
        return Piece(role: role, count: solid.count, form: .points(points))
    }

    // MARK: Pieces

    /// A prism with `radii` at equal angles from `from`, standing between `low` and `high` around `middle`.
    static func prism(_ role: Piece.Role, _ middle: Vec3, radii: [Double], from: Double, _ low: Double,
                      _ high: Double) -> Piece {
        var points: [Vec3] = []
        for (i, radius) in radii.enumerated() {
            let angle: Double = from + 2 * Double.pi * Double(i) / Double(radii.count)
            let x: Double = middle.x + radius * cos(angle)
            let z: Double = middle.z - radius * sin(angle)
            points.append(Vec3(x, low, z))
            points.append(Vec3(x, high, z))
        }
        let n: Int = radii.count
        return Piece(role: role, count: Count(v: 6 * n, t: 4 * n - 4), form: .points(points))
    }

    /// Six flat blocks between two hexagons, each 0.9° short of the corners on both sides.
    static func ring(_ role: Piece.Role, _ middle: Vec3, _ inner: Double, _ outer: Double, _ low: Double,
                     _ high: Double) -> Piece {
        var points: [Vec3] = []
        for corner in 0..<6 {
            for side in [-0.9, 0.9] {
                let angle: Double = (Double(corner) * 60 + side) * Double.pi / 180
                for radius in [inner, outer] {
                    for y in [low, high] {
                        points.append(Vec3(middle.x + radius * cos(angle), y, middle.z - radius * sin(angle)))
                    }
                }
            }
        }
        return Piece(role: role, count: Count(v: 144, t: 72), form: .points(points))
    }

    /// The four pieces of the geode.
    static func geode(rings: Int) -> [Piece] {
        let a: Double = Double(rings) + 0.5
        let middle: Vec3 = Vec3.zero
        return [prism(.floor, middle, radii: [Double](repeating: a + 0.20, count: 6), from: 0, -0.16, -0.10),
                prism(.core, middle, radii: [Double](repeating: 0.44, count: 6), from: 0, -0.08, 0.02),
                ring(.rim, middle, a + 0.05, a + 0.45, -0.16, 0.10),
                ring(.crust, middle, a + 0.50, a + 0.95, -0.40, -0.06)]
    }

    /// The druse of a row: side by side, then along the side.
    static func druse(rings: Int, row: Int) -> [Piece] {
        let perSide: Int = rows[row].druse / 6
        let small: Solid = solid(block: false, kept: true, level: 0)
        var found: [Piece] = []
        for j in 0..<6 {
            for m in 0..<perSide {
                let f: Double = (Double(m) + 0.5) / Double(perSide) * 0.92 + 0.04
                let radius: Double = Double(rings) + 0.5 + 0.725 + (m % 2 == 1 ? 0.09 : -0.09)
                let place: Vec3 = (direction(j) * (1 - f) + direction(j + 1) * f) * radius
                let share: Double = [0.30, 0.22, 0.26][(m + j) % 3]
                found.append(laid(.druse, small, place + Vec3(0, -0.06, 0), turn: 0, share: share))
            }
        }
        return found
    }

    /// One hexagon per target cell.
    static func seats(_ target: [HexCell]) -> [Piece] {
        target.map { ring(.seat, at($0, 0), 0.32, 0.44, 0.005, 0.05) }
    }

    /// The middle of the turn stud of ring index `ring`.
    static func studPlace(ring: Int, turn: Int, locked: Bool) -> Vec3 {
        let i: Double = Double(ring)
        let ground: Vec3 = direction(turn) * (i + 2.0 / 3) + direction(turn + 1) * (2.0 / 3)
        return Vec3(ground.x, locked ? 0.075 : 0.09, ground.z)
    }

    /// The band and the stud of a ring.
    static func shell(ring: Int, turn: Int, locked: Bool, row: Int) -> [Piece] {
        let i: Double = Double(ring)
        let place: Vec3 = studPlace(ring: ring, turn: turn, locked: locked)
        let stud: Piece
        if locked {
            stud = Piece(role: .stud, count: Count(v: 92, t: 108), form: .cube(place, edge: 0.14, bevel: 0.02))
        } else {
            let count: Count = rows[row].ball == 4 ? Count(v: 65, t: 112) : Count(v: 37, t: 60)
            stud = Piece(role: .stud, count: count, form: .sphere(place, 0.085))
        }
        return [self.ring(.band, Vec3.zero, i + 0.545, i + 1.455, -0.08, 0), stud]
    }

    /// The crystals of a ring; a block turns with its ring, a pointed one never does.
    static func crystals(_ cells: [HexCell], kept: [Bool], turn: Int, locked: Bool, row: Int) -> [Piece] {
        var found: [Piece] = []
        for (n, cell) in cells.enumerated() {
            let shape: Solid = solid(block: locked, kept: kept[n], level: rows[row].bevel)
            found.append(laid(kept[n] ? .standing : .stub, shape, at(cell, 0.005), turn: locked ? turn : 0))
        }
        return found
    }

    /// The ridge and its two end triangles, tips to the kept side.
    static func cutPieces(rings: Int, normal: Int, offset: Int) -> [Piece] {
        let frame: (middle: Vec3, normal: Vec3, along: Vec3, half: Double) = cut(rings: rings, normal: normal,
                                                                                offset: offset)
        var points: [Vec3] = []
        for side in [-1.0, 1.0] {
            for end in [-1.0, 1.0] {
                let reach: Vec3 = frame.along * (end * (frame.half - 0.20))
                let ground: Vec3 = frame.middle + frame.normal * (0.025 * side) + reach
                points.append(Vec3(ground.x, 0.01, ground.z))
                points.append(Vec3(ground.x, 0.16, ground.z))
            }
        }
        let tip: Double = (Double(normal) * 60 + 150) * Double.pi / 180
        let radii: [Double] = [0.26, 0.26, 0.26]
        return [Piece(role: .ridge, count: Count(v: 24, t: 12), form: .points(points)),
                prism(.endPlus, frame.middle + frame.along * frame.half, radii: radii, from: tip, 0.105, 0.19),
                prism(.endMinus, frame.middle - frame.along * frame.half, radii: radii, from: tip, 0.105, 0.19)]
    }

    /// The radii of a six-pointed star, a tip at the east.
    static func star(_ outer: Double, _ inner: Double) -> [Double] {
        (0..<12).map { $0 % 2 == 0 ? outer : inner }
    }

    /// Disc, triangle or star on the core.
    static func verdict(_ physical: String) -> Piece {
        let north: Double = Double.pi / 2
        if physical == "solved" {
            return prism(.verdict, Vec3.zero, radii: [Double](repeating: 0.34, count: 12), from: north, 0.025, 0.085)
        }
        if physical.hasPrefix("missing") {
            return prism(.verdict, Vec3.zero, radii: [0.36, 0.36, 0.36], from: north, 0.025, 0.085)
        }
        return prism(.verdict, Vec3.zero, radii: star(0.38, 0.22), from: 0, 0.025, 0.085)
    }

    /// The mark on the named cell.
    static func fault(_ physical: String, _ cell: HexCell) -> Piece {
        if physical.hasPrefix("missing") {
            return prism(.fault, at(cell, 0), radii: [0.24, 0.24, 0.24], from: Double.pi / 2, 0.135, 0.185)
        }
        return prism(.fault, at(cell, 0), radii: star(0.45, 0.30), from: 0, 0.005, 0.06)
    }

    // MARK: Parts and records

    /// The parts of a scene in scene order.
    static func parts(_ level: GeodeLocksmithLevel, _ state: GeodeLocksmithState, _ truth: Truth,
                      row: Int) -> [Part] {
        let size: Int = level.rings
        var found: [Part] = []
        func add(_ kind: Kind, _ index: Int, _ records: String, _ pieces: [Piece]) {
            found.append(Part(kind: kind, index: index, records: records, pieces: pieces))
        }
        add(.geode, 0, "\(size)", geode(rings: size))
        add(.druse, 0, "\(size)", druse(rings: size, row: row))
        add(.seats, 0, Truth.list(truth.target), seats(truth.target))
        for i in 0..<size {
            let locked: Bool = level.locked.contains(i)
            add(.shell, i, "\(state.turns[i])" + (locked ? "l" : ""),
                shell(ring: i, turn: state.turns[i], locked: locked, row: row))
        }
        for i in 0..<size {
            let locked: Bool = level.locked.contains(i)
            let kept: [Bool] = truth.placed[i].map { truth.key.contains($0) }
            add(.crystals, i, crystalsText(truth.placed[i], kept, locked: locked),
                crystals(truth.placed[i], kept: kept, turn: state.turns[i], locked: locked, row: row))
        }
        add(.cut, 0, "\(state.cutNormal)/\(state.cutOffset)",
            cutPieces(rings: size, normal: state.cutNormal, offset: state.cutOffset))
        add(.verdict, 0, String(truth.physical.prefix { $0 != ":" }), [verdict(truth.physical)])
        if let cell = truth.named { add(.fault, 0, truth.physical, [fault(truth.physical, cell)]) }
        return found
    }

    /// The records of a crystals part.
    static func crystalsText(_ cells: [HexCell], _ kept: [Bool], locked: Bool) -> String {
        var texts: [String] = []
        for (n, cell) in cells.enumerated() { texts.append(Truth.text(cell) + (kept[n] ? "+" : "-")) }
        return texts.joined(separator: ";") + (locked ? "l" : "")
    }

    /// The records text of a scene (contract §3).
    static func recordsText(_ parts: [Part], _ truth: Truth) -> String {
        var out: String = ""
        for part in parts { out += "\(part.name) \(part.records)\n" }
        return out + "readout \(truth.readout)\njudgement \(truth.judgement)\n"
    }

    /// The keys of contract §5 that `states` of `level` ask for on `rows` rows: shells and crystals per row, cuts once.
    static func keys(_ level: GeodeLocksmithLevel, _ states: [GeodeLocksmithState], rows: [Int]) -> Set<String> {
        var found: Set<String> = []
        for state in states {
            let truth: Truth = Truth(level, state)
            found.insert("cut \(state.cutNormal)/\(state.cutOffset)")
            for i in 0..<level.rings {
                let kept: String = truth.placed[i].map { truth.key.contains($0) ? "+" : "-" }.joined()
                for row in rows {
                    found.insert("\(row) shell \(i) \(state.turns[i])")
                    found.insert("\(row) crystals \(i) \(state.turns[i]) \(kept)")
                }
            }
        }
        return found
    }

    /// Whether two numbers agree within 1e-9.
    static func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) <= 1e-9 }

    /// Whether two places agree within 1e-9 on every axis.
    static func near(_ a: Vec3, _ b: Vec3) -> Bool { near(a.x, b.x) && near(a.y, b.y) && near(a.z, b.z) }
}

// MARK: - Reading a compiled part

/// Reads piece n of a part as vertex run n and triangle run n, by the counts of contract §2.5.
enum GeodeLocksmithTaker {
    typealias Piece = GeodeLocksmithPiece
    typealias Run = (vertices: Range<Int>, triangles: Range<Int>)

    /// Per piece its vertex range and its triangle range: the first vertex is the sum of the counts before it.
    static func runs(_ pieces: [Piece]) -> [Run] {
        var found: [Run] = []
        var v: Int = 0
        var t: Int = 0
        for piece in pieces {
            found.append((v..<(v + piece.count.v), t..<(t + piece.count.t)))
            v += piece.count.v
            t += piece.count.t
        }
        return found
    }

    /// Every difference between `mesh` and `pieces`: the sums, then per run its indices, its winding and its place.
    static func problems(_ mesh: Mesh, _ pieces: [Piece]) -> [String] {
        let runs: [Run] = runs(pieces)
        let vertices: Int = runs.last?.vertices.upperBound ?? 0
        let triangles: Int = runs.last?.triangles.upperBound ?? 0
        guard mesh.positions.count == vertices, mesh.triangleCount == triangles else {
            return ["\(mesh.positions.count)/\(mesh.triangleCount) instead of \(vertices)/\(triangles)"]
        }
        var found: [String] = []
        for (n, run) in runs.enumerated() {
            if let text = problem(mesh, pieces[n], run) { found.append("\(pieces[n].role.rawValue) \(n): \(text)") }
        }
        return found
    }

    /// The first difference of one run from its piece, or nil.
    static func problem(_ mesh: Mesh, _ piece: Piece, _ run: Run) -> String? {
        var volume: Double = 0
        let origin: Vec3 = mesh.positions[run.vertices.lowerBound]
        for t in run.triangles {
            let a: Int = Int(mesh.indices[3 * t])
            let b: Int = Int(mesh.indices[3 * t + 1])
            let c: Int = Int(mesh.indices[3 * t + 2])
            guard run.vertices.contains(a), run.vertices.contains(b), run.vertices.contains(c) else {
                return "foreign vertex"
            }
            let normal: Vec3 = (mesh.positions[b] - origin).cross(mesh.positions[c] - origin)
            volume += (mesh.positions[a] - origin).dot(normal)
        }
        if volume <= 0 { return "wound inwards" }
        let points: ArraySlice<Vec3> = mesh.positions[run.vertices]
        switch piece.form {
        case .points(let expected): return compare(points, expected)
        case .sphere(let middle, let radius):
            for p in points where abs((p - middle).length - radius) > 1e-9 { return "off the ball at \(p)" }
            let heights: [Double] = points.map { $0.y - middle.y }
            let whole: Bool = abs((heights.max() ?? 0) - radius) < 1e-9 && abs((heights.min() ?? 0) + radius) < 1e-9
            return whole ? nil : "not a whole ball"
        case .cube(let middle, let edge, let bevel): return cube(points, middle, edge / 2, bevel)
        }
    }

    /// Both ways: every vertex is an expected point and every expected point is a vertex.
    static func compare(_ points: ArraySlice<Vec3>, _ expected: [Vec3]) -> String? {
        var hit: [Bool] = [Bool](repeating: false, count: expected.count)
        for p in points {
            var found: Bool = false
            for i in expected.indices {
                let e: Vec3 = expected[i]
                if abs(p.x - e.x) > 1e-9 || abs(p.y - e.y) > 1e-9 || abs(p.z - e.z) > 1e-9 { continue }
                hit[i] = true
                found = true
                break
            }
            if !found { return "unexpected point \(p)" }
        }
        for (i, there) in hit.enumerated() where !there { return "no vertex at \(expected[i])" }
        return nil
    }

    /// Every vertex `bevel` from the inner cube, and all six sides reached.
    static func cube(_ points: ArraySlice<Vec3>, _ middle: Vec3, _ half: Double, _ bevel: Double) -> String? {
        var low: Vec3 = Vec3(1, 1, 1)
        var high: Vec3 = Vec3(-1, -1, -1)
        for p in points {
            let d: Vec3 = p - middle
            low = Vec3(min(low.x, d.x), min(low.y, d.y), min(low.z, d.z))
            high = Vec3(max(high.x, d.x), max(high.y, d.y), max(high.z, d.z))
            let core: Double = half - bevel
            let rest: Vec3 = Vec3(max(0, abs(d.x) - core), max(0, abs(d.y) - core), max(0, abs(d.z) - core))
            if abs(rest.length - bevel) > 1e-9 { return "off the cube at \(p)" }
        }
        let side: Vec3 = Vec3(half, half, half)
        let whole: Bool = GeodeLocksmithSceneModel.near(high, side) && GeodeLocksmithSceneModel.near(low, -side)
        return whole ? nil : "a cube from \(low) to \(high)"
    }

    /// The first problem of the shared validation with closure required, or nil.
    static func openProblem(_ mesh: Mesh) -> String? {
        let report: MeshReport = mesh.validate(requireClosed: true)
        if !report.isValid { return report.description }
        if !report.summary.isClosed || report.summary.boundaryEdges != 0 { return "a boundary edge" }
        return mesh.triangleCount == 0 ? "no triangle" : nil
    }

    /// Whether two pieces share a position (compared in steps of 1e-7).
    static func sharesPosition(_ mesh: Mesh, _ runs: [Run]) -> Bool {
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
