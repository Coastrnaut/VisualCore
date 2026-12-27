// GeodeLocksmithSceneProbeTests — feature R03-G25-04 T-R03G2504-008 (phase 1) and T-R03G2504-024 (phase 2)
// (FR-R03G2504-008, -009, -010; SC-R03G2504-001, -004; contract
// specs/r03-g25-04-procedural-geometry-scene-compiler/contracts/scene.md §2, §3, §5, §8).
//
// `promisedLines` holds the 341 lines of contract §8 in its order and formats, so that a run's log can be compared
// with the model's `probe.txt` line by line.
//
// - `probeLines` prints every promised line once and asserts the number of lines per kind and the SHA-256 that the
//   contract gives for all of them.
// - `piecesAndRulesBound` builds the 18 pieces and the 12 rules-bound parts of each row again through the compiler's
//   seams and prints only a difference (`PROBE error …`), so that no line appears twice. The printed lines 1 to 8 come
//   from the shared builders alone (`ProbeShapes`, unchanged since phase 1), so the two sides are independent.
//
// One walk per process compiles what the lines need, one Dispatch job per level: the stored witness on row 3 through
// one cache (its part builds are the level's cache keys), then start and target on rows 0 to 2 through the same cache.
// No mesh is kept after its level. A thrown error or a broken rule becomes a `PROBE error <text>` line, which is
// outside the promised kinds.
//
// The rules bound takes every part at its largest whether a level reaches it or not: three rings, 36 seats, 36 pointed
// crystals that all stand, three cube studs, the cut and the two stars. The ten fixtures, fx-small's solution and the
// full geodes are `GeodeLocksmithSceneFixtures`' own; every other helper is `fileprivate`. Explicit types, plain loops,
// no clock, no random draw.
import Dispatch
import Foundation
import GeodeLocksmithCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import GeodeLocksmithScene

/// The one failure of the probe's builders: a part that could not be built or is not closed.
fileprivate enum ProbeFailure: SceneMeshFailure, Equatable {
    case mesh(part: String, reason: String)
}

/// A detail row of spec C6.
fileprivate struct ProbeDetail {
    /// Crystals of the druse.
    let druse: Int
    /// The bevels of a crystal: 2 all, 1 uprights and ridges, 0 none.
    let bevel: Int
    /// Segments of a free ring's stud.
    let ball: Int
}

/// The probe of the Geode Locksmith scene (see the file header).
@Suite("GeodeLocksmithSceneProbeTests", .serialized)
struct GeodeLocksmithSceneProbeTests {
    /// Builds the pieces and the rules bound through the seams and expects the lines of the shared builders. Cost: 120
    /// closed meshes on each side. Deterministic.
    @Test func piecesAndRulesBound() {
        var differences: [String] = []
        for row in ProbeShapes.details.indices {
            let piece: String = Self.pieceLine(row: row)
            let bound: String = Self.boundLine(row: row)
            let seamPiece: String = Self.line("piece", row: row) { () throws -> String in
                try Self.pieceText(try ProbeSeams.pieces(row: row))
            }
            let seamBound: String = Self.line("rules_bound", row: row) { () throws -> String in
                Self.boundText(try ProbeSeams.bound(row: row))
            }
            if seamPiece != piece { differences.append("PROBE error seams [\(seamPiece)] builders [\(piece)]") }
            if seamBound != bound { differences.append("PROBE error seams [\(seamBound)] builders [\(bound)]") }
            if piece.hasPrefix("PROBE error") { differences.append(piece) }
            if bound.hasPrefix("PROBE error") { differences.append(bound) }
        }
        for difference in differences { print(difference) }
        #expect(differences.isEmpty)
    }

    /// Prints the 341 promised lines once. Cost: one compile of 1,066 settings, most parts from a cache.
    /// Deterministic.
    @Test func probeLines() {
        let lines: [String] = ProbeLines.promised()
        for line in lines { print(line) }
        var counts: [String: Int] = [:]
        var text: String = ""
        for line in lines {
            let words: [Substring] = line.split(separator: " ")
            counts[words.count > 1 ? String(words[1]) : "", default: 0] += 1
            text += line + "\n"
        }
        let expected: [String: Int] = [
            "piece": 4, "rules_bound": 4, "scene": 211, "rows_sum": 4, "largest": 4, "least": 4, "bounds": 1,
            "gaps": 1, "cache_keys": 101, "counterexample": 3, "steps": 1, "memory": 1, "records_digest": 1,
            "counts_digest": 1,
        ]
        #expect(counts == expected)
        #expect(lines.count == 341)
        #expect(StableHash.sha256Hex(Array(text.utf8)) == ProbeLines.promisedDigest)
    }

    // MARK: Lines 1 to 8

    /// The `piece` line of detail row `row` from the shared builders, or an error line.
    fileprivate static func pieceLine(row: Int) -> String {
        line("piece", row: row) { try pieceText(try ProbeShapes.pieces(row: row)) }
    }

    /// The `rules_bound` line of detail row `row` from the shared builders, or an error line.
    fileprivate static func boundLine(row: Int) -> String {
        line("rules_bound", row: row) { boundText(try ProbeShapes.rulesBound(row: row)) }
    }

    /// "PROBE <kind> row=<row> <text>", or "PROBE error <kind> row=<row> <error>".
    fileprivate static func line(_ kind: String, row: Int, _ text: () throws -> String) -> String {
        do {
            return "PROBE \(kind) row=\(row) " + (try text())
        } catch {
            return "PROBE error \(kind) row=\(row) \(error)"
        }
    }

    /// "<name>=<vertices>/<triangles> …".
    fileprivate static func pieceText(_ pieces: [(name: String, mesh: Mesh)]) throws -> String {
        var texts: [String] = []
        for piece in pieces { texts.append("\(piece.name)=\(piece.mesh.positions.count)/\(piece.mesh.triangleCount)") }
        return texts.joined(separator: " ")
    }

    /// The sums, the number and the largest of `parts`.
    fileprivate static func boundText(_ parts: [Mesh]) -> String {
        var vertices: Int = 0
        var triangles: Int = 0
        var largest: Int = 0
        for part in parts {
            vertices += part.positions.count
            triangles += part.triangleCount
            largest = max(largest, part.positions.count)
        }
        return "vertices=\(vertices) triangles=\(triangles) parts=\(parts.count) largest=\(largest)"
    }
}

// MARK: - The seams

/// The pieces and the rules bound through the seams of contract §2.1. A namespace; no state.
fileprivate enum ProbeSeams {
    /// The compiler under test.
    typealias Compiler = GeodeLocksmithSceneCompiler

    /// The cells of ring index `ring`, row-major.
    static func cells(ring: Int) -> [HexCell] {
        let steps: Int = ring + 1
        var cells: [HexCell] = []
        for r in -steps...steps {
            for q in -steps...steps {
                let cell: HexCell = HexCell(q: q, r: r)
                if cell.distance == steps { cells.append(cell) }
            }
        }
        return cells
    }

    /// `mesh` taken apart into pieces of `sizes` (vertices, triangles) in merge order; each piece must use exactly its
    /// own vertices and be closed, and nothing may be left over.
    static func apart(_ name: String, _ mesh: Mesh, sizes: [(Int, Int)]) throws(ProbeFailure) -> [Mesh] {
        var pieces: [Mesh] = []
        var vertex: Int = 0
        var index: Int = 0
        for (vertices, triangles) in sizes {
            guard vertex + vertices <= mesh.positions.count, index + 3 * triangles <= mesh.indices.count else {
                throw .mesh(part: name, reason: "\(mesh.positions.count)/\(mesh.triangleCount) is less than its pieces")
            }
            let range: Range<Int> = vertex..<(vertex + vertices)
            var indices: [UInt32] = []
            for old in mesh.indices[index..<(index + 3 * triangles)] {
                guard range.contains(Int(old)) else { throw .mesh(part: name, reason: "a piece leaves its range") }
                indices.append(old - UInt32(vertex))
            }
            var piece: Mesh = mesh
            piece.positions = Array(mesh.positions[range])
            piece.normals = Array(mesh.normals[range])
            piece.uvs = Array(mesh.uvs[range])
            piece.indices = indices
            pieces.append(try closed(name, piece))
            vertex += vertices
            index += 3 * triangles
        }
        guard vertex == mesh.positions.count, index == mesh.indices.count else {
            throw .mesh(part: name, reason: "\(mesh.positions.count)/\(mesh.triangleCount) is more than its pieces")
        }
        return pieces
    }

    /// `mesh` when it is closed.
    static func closed(_ name: String, _ mesh: Mesh) throws(ProbeFailure) -> Mesh {
        try SceneMeshBuild.closed(name, as: ProbeFailure.self) { () throws(MeshError) -> Mesh in mesh }
    }

    /// The 18 pieces of row `row`, in the order and with the names of contract §8.
    static func pieces(row: Int) throws -> [(name: String, mesh: Mesh)] {
        let detail: GeodeLocksmithSceneDetail = GeodeLocksmithSceneDetail.table[row]
        let ball: (Int, Int) = row == 0 ? (65, 112) : (37, 60)
        let ring: (Int, Int) = (144, 72)
        let one: [HexCell] = [HexCell(q: 1, r: 0)]
        var solids: [Mesh] = []
        for locked in [false, true] {
            for kept in [1, 0] {
                let mesh: Mesh = try Compiler.crystalsMesh(cells: one, kept: kept, turn: 0, locked: locked,
                                                           detail: detail)
                solids.append(try closed("crystal", mesh))
            }
        }
        let free: [Mesh] = try apart("shell", try Compiler.shellMesh(ring: 0, turn: 0, locked: false, detail: detail),
                                     sizes: [ring, ball])
        let fast: [Mesh] = try apart("shell", try Compiler.shellMesh(ring: 0, turn: 0, locked: true, detail: detail),
                                     sizes: [ring, (92, 108)])
        let druse: [Mesh] = try apart("druse", try Compiler.druseMesh(rings: 2, detail: detail),
                                      sizes: Array(repeating: (48, 22), count: ProbeShapes.details[row].druse))
        let geode: [Mesh] = try apart("geode", try Compiler.geodeMesh(rings: 2),
                                      sizes: [(36, 20), (36, 20), ring, ring])
        let seats: [Mesh] = try apart("seats", try Compiler.seatsMesh(try GeodeLocksmithSceneFixtures.full(rings: 2)),
                                      sizes: Array(repeating: ring, count: 18))
        let cut: [Mesh] = try apart("cut", try Compiler.cutMesh(rings: 2, normal: 0, offset: 0),
                                    sizes: [(24, 12), (18, 8), (18, 8)])
        let cell: HexCell = HexCell(q: 0, r: 1)
        var signs: [Mesh] = []
        for judgement in [GeodeLocksmithJudgement.solved, .missing(cell), .excess(cell)] {
            signs.append(try closed("verdict", try Compiler.verdictMesh(judgement)))
        }
        return [
            (name: "pointed-full", mesh: solids[0]), (name: "pointed-stub", mesh: solids[1]),
            (name: "block-full", mesh: solids[2]), (name: "block-stub", mesh: solids[3]),
            (name: "ball", mesh: free[1]), (name: "cube", mesh: fast[1]), (name: "druse", mesh: druse[0]),
            (name: "floor", mesh: geode[0]), (name: "core", mesh: geode[1]), (name: "rim", mesh: geode[2]),
            (name: "crust", mesh: geode[3]), (name: "seat", mesh: seats[0]), (name: "band", mesh: free[0]),
            (name: "ridge", mesh: cut[0]), (name: "end", mesh: cut[1]), (name: "disc", mesh: signs[0]),
            (name: "triangle", mesh: signs[1]), (name: "star", mesh: signs[2]),
        ]
    }

    /// The 12 parts of the rules bound on row `row`, in scene order, each closed.
    static func bound(row: Int) throws -> [Mesh] {
        let detail: GeodeLocksmithSceneDetail = GeodeLocksmithSceneDetail.table[row]
        let rings: Int = GeodeLocksmithLevel.maxRings
        var meshes: [Mesh] = [try Compiler.geodeMesh(rings: rings),
                              try Compiler.druseMesh(rings: rings, detail: detail),
                              try Compiler.seatsMesh(try GeodeLocksmithSceneFixtures.full(rings: rings))]
        for ring in 0..<rings {
            meshes.append(try Compiler.shellMesh(ring: ring, turn: 0, locked: true, detail: detail))
        }
        for ring in 0..<rings {
            let cells: [HexCell] = Self.cells(ring: ring)
            meshes.append(try Compiler.crystalsMesh(cells: cells, kept: (1 << cells.count) - 1, turn: 0,
                                                    locked: false, detail: detail))
        }
        meshes.append(try Compiler.cutMesh(rings: rings, normal: 0, offset: 0))
        let excess: GeodeLocksmithJudgement = .excess(HexCell(q: 1, r: 0))
        meshes.append(try Compiler.verdictMesh(excess))
        if let fault = try Compiler.faultMesh(excess) { meshes.append(fault) }
        var parts: [Mesh] = []
        for (index, mesh) in meshes.enumerated() { parts.append(try closed("rules-bound part \(index)", mesh)) }
        return parts
    }
}

// MARK: - The walk

/// One scene line's facts: a setting on all four rows.
fileprivate struct ProbeScene: Sendable {
    /// The level's id.
    let id: String
    /// "start", "target" or "solution".
    let label: String
    /// The number of parts, equal on every row.
    var parts: Int = 0
    /// Vertices per row.
    var vertices: [Int] = []
    /// Triangles per row.
    var triangles: [Int] = []
    /// The records text, equal on every row.
    var records: String = ""
    /// The judgement text.
    var judgement: String = ""
    /// What broke a rule of the walk.
    var problems: [String] = []

    /// The `scene` line.
    var line: String {
        let v: String = vertices.map(String.init).joined(separator: ",")
        let t: String = triangles.map(String.init).joined(separator: ",")
        let hash: String = String(StableHash.sha256Hex(Array(records.utf8)).prefix(16))
        return "PROBE scene \(id) \(label) parts=\(parts) v=\(v) t=\(t) records=\(hash) judgement=\(judgement)"
    }

    /// Adds the snapshot of the next row.
    mutating func add(_ snapshot: GeodeLocksmithSceneSnapshot) {
        var sum: Int = 0
        for part in snapshot.parts { sum += part.mesh.triangleCount }
        if vertices.isEmpty {
            parts = snapshot.parts.count
            records = snapshot.recordsText
            judgement = snapshot.judgement
        } else if parts != snapshot.parts.count || records != snapshot.recordsText {
            problems.append("\(id) \(label) row \(vertices.count) has other parts or records")
        }
        if snapshot.detailTier != vertices.count { problems.append("\(id) \(label) stepped down") }
        vertices.append(snapshot.vertexCount)
        triangles.append(sum)
    }
}

/// What the walk of one curriculum level found.
fileprivate struct ProbeLevel: Sendable {
    /// Start and target.
    var scenes: [ProbeScene] = []
    /// The witness settings, the start first.
    var settings: [GeodeLocksmithState] = []
    /// The keyed parts that the witness needs on row 3.
    var cacheKeys: Int = 0
    /// Per kind word, the parts that an edit of the witness changed, added or removed.
    var changes: [String: Int] = [:]
    /// Rings, centre and radius of every sphere met.
    var spheres: Set<String> = []
    /// The error that ended the walk or the rules it broke.
    var problems: [String] = []
}

/// The walks over the curriculum and the fixtures. A namespace; no state.
fileprivate enum ProbeWalk {
    /// "<rings> <radius> <centre>" with three decimals.
    static func sphere(_ snapshot: GeodeLocksmithSceneSnapshot) -> String {
        let centre: Vec3 = snapshot.boundsCentre
        return "\(snapshot.rings.count) \(decimals(snapshot.boundsRadius)) \(decimals(centre.x)),"
            + "\(decimals(centre.y)),\(decimals(centre.z))"
    }

    /// `value` with three decimals, never "-0.000".
    static func decimals(_ value: Double) -> String { String(format: "%.3f", (value * 1_000).rounded() / 1_000 + 0) }

    /// One level: its witness on row 3, then start and target on rows 0 to 2.
    static func level(_ entry: GeodeLocksmithCurriculumEntry) -> ProbeLevel {
        var result: ProbeLevel = ProbeLevel()
        do {
            let level: GeodeLocksmithLevel = entry.level
            let cache: GeodeLocksmithSceneCache = GeodeLocksmithSceneCache(level: level)
            var setting: GeodeLocksmithState = level.startState
            result.settings = [setting]
            for move in entry.moves {
                guard let next = GeodeLocksmithGeode.applied(level, setting, move) else {
                    result.problems.append("\(level.id) refuses a stored edit")
                    return result
                }
                setting = next
                result.settings.append(setting)
            }
            if setting != entry.target { result.problems.append("\(level.id) misses its target") }
            var coarse: [GeodeLocksmithSceneSnapshot] = []
            for (index, state) in result.settings.enumerated() {
                let snapshot: GeodeLocksmithSceneSnapshot = try cache.snapshot(setting: state, tier: 3)
                result.spheres.insert(sphere(snapshot))
                if index > 0, let before = coarse.last { count(before, snapshot, into: &result.changes) }
                if index == 0 || index == result.settings.count - 1 { coarse.append(snapshot) } else {
                    coarse = [coarse[0], snapshot]
                }
            }
            result.cacheKeys = cache.partBuilds
            guard let first = coarse.first, let last = coarse.last else { return result }
            for (label, row3) in [("start", first), ("target", last)] {
                var scene: ProbeScene = ProbeScene(id: level.id, label: label)
                for tier in 0..<3 { scene.add(try cache.snapshot(setting: row3.setting, tier: tier)) }
                scene.add(row3)
                result.problems += scene.problems
                result.scenes.append(scene)
            }
        } catch {
            result.problems.append("\(entry.level.id) \(error)")
        }
        return result
    }

    /// Adds to `changes` every part that differs between two snapshots or stands in one of them only.
    static func count(_ before: GeodeLocksmithSceneSnapshot, _ after: GeodeLocksmithSceneSnapshot,
                      into changes: inout [String: Int]) {
        var old: [GeodeLocksmithScenePartKey: Mesh] = [:]
        for part in before.parts { old[GeodeLocksmithScenePartKey(kind: part.kind, index: part.index)] = part.mesh }
        for part in after.parts {
            let held: Mesh? = old.removeValue(forKey: GeodeLocksmithScenePartKey(kind: part.kind, index: part.index))
            if held != part.mesh { changes[part.kind.rawValue, default: 0] += 1 }
        }
        for key in old.keys { changes[key.kind.rawValue, default: 0] += 1 }
    }

    /// The levels of `entries`, walked in parallel, in order.
    static func levels(_ entries: [GeodeLocksmithCurriculumEntry]) -> [ProbeLevel] {
        let store: ProbeStore = ProbeStore(count: entries.count)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) -> Void in
            store.set(index, level(entries[index]))
        }
        return store.values
    }

    /// One extra scene on all four rows.
    static func scene(_ level: GeodeLocksmithLevel, _ setting: GeodeLocksmithState, label: String) -> ProbeScene {
        var scene: ProbeScene = ProbeScene(id: level.id, label: label)
        do {
            let cache: GeodeLocksmithSceneCache = GeodeLocksmithSceneCache(level: level)
            for tier in 0..<4 { scene.add(try cache.snapshot(setting: setting, tier: tier)) }
        } catch {
            scene.problems.append("\(level.id) \(label) \(error)")
        }
        return scene
    }
}

/// The results of the parallel walk by index. `@unchecked Sendable`: every access holds the lock.
fileprivate final class ProbeStore: @unchecked Sendable {
    /// Guards `slots`.
    private let lock: NSLock = NSLock()
    /// One result per level.
    private var slots: [ProbeLevel]

    /// `count` empty results.
    init(count: Int) { slots = Array(repeating: ProbeLevel(), count: count) }

    /// Stores the result of level `index`.
    func set(_ index: Int, _ value: ProbeLevel) { lock.withLock { slots[index] = value } }

    /// Every result, in level order.
    var values: [ProbeLevel] { lock.withLock { slots } }
}

// MARK: - Gaps

/// The least distances between shapes seen from above, over every cut, cell and stud of both sizes. A namespace.
fileprivate enum ProbeGaps {
    /// The compiler under test.
    typealias Compiler = GeodeLocksmithSceneCompiler

    /// The convex outline of vertices `range` of `mesh` seen from above, counter-clockwise.
    static func hull(_ mesh: Mesh, _ range: Range<Int>) -> [Vec2] {
        var points: [Vec2] = []
        for position in mesh.positions[range] { points.append(Vec2(position.x, -position.z)) }
        points.sort { (a: Vec2, b: Vec2) -> Bool in a.x != b.x ? a.x < b.x : a.y < b.y }
        let lower: [Vec2] = chain(points)
        let upper: [Vec2] = chain(points.reversed())
        return Array(lower.dropLast()) + Array(upper.dropLast())
    }

    /// One half of the hull of sorted `points`.
    private static func chain(_ points: [Vec2]) -> [Vec2] {
        var kept: [Vec2] = []
        for point in points {
            while kept.count > 1 {
                let a: Vec2 = kept[kept.count - 2]
                let b: Vec2 = kept[kept.count - 1]
                let turn: Double = (b.x - a.x) * (point.y - a.y) - (b.y - a.y) * (point.x - a.x)
                if turn > 1e-12 { break }
                kept.removeLast()
            }
            kept.append(point)
        }
        return kept
    }

    /// The outline of a star: the first corner of each of its 12 side faces (four vertices each) in order.
    static func star(_ mesh: Mesh) -> [Vec2] {
        var points: [Vec2] = []
        for side in 0..<12 {
            let corner: Vec3 = mesh.positions[4 * side]
            points.append(Vec2(corner.x, -corner.z))
        }
        return points
    }

    /// The distance of `point` from the segment `a` `b`.
    private static func reach(_ point: Vec2, _ a: Vec2, _ b: Vec2) -> Double {
        let x: Double = b.x - a.x
        let y: Double = b.y - a.y
        let share: Double = ((point.x - a.x) * x + (point.y - a.y) * y) / (x * x + y * y)
        let t: Double = max(0, min(1, share))
        let dx: Double = point.x - a.x - t * x
        let dy: Double = point.y - a.y - t * y
        return (dx * dx + dy * dy).squareRoot()
    }

    /// The distance of two outlines that do not cross.
    static func distance(_ first: [Vec2], _ second: [Vec2]) -> Double {
        var least: Double = Double.infinity
        for (points, outline) in [(first, second), (second, first)] {
            for point in points {
                for index in outline.indices {
                    least = min(least, reach(point, outline[index], outline[(index + 1) % outline.count]))
                }
            }
        }
        return least
    }

    /// The `gaps` line. - Throws: a builder's error.
    static func line() throws -> String {
        let names: [String] = ["ridge-seat", "ridge-star", "ridge-stud", "ridge-core", "ridge-end", "seat-stud",
                               "seat-seat"]
        var least: [String: Double] = [:]
        func add(_ name: String, _ value: Double) { least[name] = min(least[name] ?? Double.infinity, value) }
        let detail: GeodeLocksmithSceneDetail = GeodeLocksmithSceneDetail.table[0]
        let named: HexCell = HexCell(q: 1, r: 0)
        let disc: Mesh = try Compiler.verdictMesh(.solved)
        let triangle: Mesh = try Compiler.verdictMesh(.missing(named))
        let core: [[Vec2]] = [hull(disc, disc.positions.indices), hull(triangle, triangle.positions.indices),
                              star(try Compiler.verdictMesh(.excess(named)))]
        for rings in GeodeLocksmithLevel.minRings...GeodeLocksmithLevel.maxRings {
            let level: GeodeLocksmithLevel = try GeodeLocksmithSceneFixtures.full(rings: rings)
            let cells: [HexCell] = level.target
            let merged: Mesh = try Compiler.seatsMesh(level)
            var seats: [[Vec2]] = []
            var stars: [[Vec2]] = []
            for (index, cell) in cells.enumerated() {
                seats.append(hull(merged, (144 * index)..<(144 * (index + 1))))
                if let mark = try Compiler.faultMesh(.excess(cell)) { stars.append(star(mark)) }
            }
            for a in cells.indices {
                for b in 0..<a where HexCell(q: cells[a].q - cells[b].q, r: cells[a].r - cells[b].r).distance == 1 {
                    add("seat-seat", distance(seats[a], seats[b]))
                }
            }
            var studs: [[Vec2]] = []
            for ring in 0..<rings {
                for turn in 0..<6 {
                    for locked in [false, true] {
                        let shell: Mesh = try Compiler.shellMesh(ring: ring, turn: turn, locked: locked,
                                                                 detail: detail)
                        studs.append(hull(shell, 144..<shell.positions.count))
                    }
                }
            }
            for stud in studs { for seat in seats { add("seat-stud", distance(stud, seat)) } }
            for normal in 0..<6 {
                for offset in -rings...rings {
                    let cut: Mesh = try Compiler.cutMesh(rings: rings, normal: normal, offset: offset)
                    let ridge: [Vec2] = hull(cut, 0..<24)
                    for end in [24..<42, 42..<60] { add("ridge-end", distance(ridge, hull(cut, end))) }
                    for sign in core { add("ridge-core", distance(ridge, sign)) }
                    for seat in seats { add("ridge-seat", distance(ridge, seat)) }
                    for mark in stars { add("ridge-star", distance(ridge, mark)) }
                    for stud in studs { add("ridge-stud", distance(ridge, stud)) }
                }
            }
        }
        var texts: [String] = []
        for name in names { texts.append(name + "=" + ProbeWalk.decimals(least[name] ?? Double.nan)) }
        return "PROBE gaps " + texts.joined(separator: " ")
    }
}

// MARK: - The promised lines

/// The 341 lines of contract §8. A namespace; no state.
fileprivate enum ProbeLines {
    /// The SHA-256 of the 341 lines, each with its newline (contract §8).
    static let promisedDigest: String = "96efc4e1da316a42c74463b5b9163137d551c46a6598ad89b73f4f55b387487d"

    /// Every line in order; an error line stands where something failed.
    static func promised() -> [String] {
        var lines: [String] = []
        for row in 0..<4 { lines.append(GeodeLocksmithSceneProbeTests.pieceLine(row: row)) }
        for row in 0..<4 { lines.append(GeodeLocksmithSceneProbeTests.boundLine(row: row)) }
        let entries: [GeodeLocksmithCurriculumEntry]
        do {
            entries = try GeodeLocksmithCurriculum.load().entries
        } catch {
            return lines + ["PROBE error curriculum \(error)"]
        }
        let levels: [ProbeLevel] = ProbeWalk.levels(entries)
        var scenes: [ProbeScene] = []
        for level in levels {
            for problem in level.problems { lines.append("PROBE error walk \(problem)") }
            scenes += level.scenes
        }
        for scene in scenes + extras() {
            lines.append(scene.line)
            for problem in scene.problems { lines.append("PROBE error scene \(problem)") }
        }
        lines += rowLines(scenes)
        lines.append(boundsLine(levels))
        do {
            lines.append(try ProbeGaps.line())
        } catch {
            lines.append("PROBE error gaps \(error)")
        }
        var keys: Int = 0
        for (entry, level) in zip(entries, levels) {
            lines.append("PROBE cache_keys \(entry.level.id) \(level.cacheKeys)")
            keys += level.cacheKeys
        }
        lines.append("PROBE cache_keys total \(keys)")
        lines += counterexampleLines(entries, levels)
        lines.append(stepsLine(levels))
        lines.append(memoryLine())
        var records: String = ""
        var counts: String = ""
        for scene in scenes {
            records += scene.records
            var rows: [String] = []
            for (v, t) in zip(scene.vertices, scene.triangles) { rows.append("\(v)/\(t)") }
            counts += "\(scene.id) \(scene.label) " + rows.joined(separator: " ") + "\n"
        }
        lines.append("PROBE records_digest " + StableHash.sha256Hex(Array(records.utf8)))
        lines.append("PROBE counts_digest " + StableHash.sha256Hex(Array(counts.utf8)))
        return lines
    }

    /// The ten fixtures at their starts, then fx-small's solution.
    private static func extras() -> [ProbeScene] {
        var scenes: [ProbeScene] = []
        do {
            let levels: [GeodeLocksmithLevel] = try GeodeLocksmithSceneFixtures.all()
            for level in levels {
                scenes.append(ProbeWalk.scene(level, level.startState, label: "start"))
            }
            let small: GeodeLocksmithLevel = try GeodeLocksmithSceneFixtures.fxSmall()
            scenes.append(ProbeWalk.scene(small, GeodeLocksmithSceneFixtures.solution, label: "solution"))
        } catch {
            var broken: ProbeScene = ProbeScene(id: "fixture", label: "start")
            broken.problems.append("\(error)")
            scenes.append(broken)
        }
        return scenes
    }

    /// The sums per row, then the largest and the least scene per row; the first in order wins a tie.
    private static func rowLines(_ scenes: [ProbeScene]) -> [String] {
        var lines: [String] = []
        for row in 0..<4 {
            var vertices: Int = 0
            var triangles: Int = 0
            for scene in scenes where scene.vertices.count == 4 {
                vertices += scene.vertices[row]
                triangles += scene.triangles[row]
            }
            lines.append("PROBE rows_sum row=\(row) vertices=\(vertices) triangles=\(triangles)")
        }
        for largest in [true, false] {
            for row in 0..<4 {
                var best: ProbeScene?
                for scene in scenes where scene.vertices.count == 4 {
                    guard let held = best else {
                        best = scene
                        continue
                    }
                    let value: Int = scene.vertices[row]
                    if largest ? value > held.vertices[row] : value < held.vertices[row] { best = scene }
                }
                let name: String = best.map { (scene: ProbeScene) -> String in "\(scene.id) \(scene.label)" } ?? "none"
                lines.append("PROBE \(largest ? "largest" : "least") row=\(row) \(name) "
                             + "vertices=\(best?.vertices[row] ?? 0)")
            }
        }
        return lines
    }

    /// The `bounds` line: exactly one sphere per number of rings, all with one centre.
    private static func boundsLine(_ levels: [ProbeLevel]) -> String {
        var spheres: Set<String> = []
        for level in levels { spheres.formUnion(level.spheres) }
        let sorted: [[Substring]] = spheres.sorted().map { (text: String) -> [Substring] in text.split(separator: " ") }
        guard sorted.count == 2, sorted[0].count == 3, sorted[1].count == 3, sorted[0][0] == "2", sorted[1][0] == "3",
              sorted[0][2] == sorted[1][2] else { return "PROBE error bounds \(spheres.sorted())" }
        return "PROBE bounds r2=\(sorted[0][1]) r3=\(sorted[1][1]) centre=\(sorted[0][2])"
    }

    /// The three counterexamples of the spec, from the kernel.
    private static func counterexampleLines(_ entries: [GeodeLocksmithCurriculumEntry],
                                            _ levels: [ProbeLevel]) -> [String] {
        var covered: Int = 0
        var both: Int = 0
        var same: Int = 0
        for (entry, walk) in zip(entries, levels) {
            let level: GeodeLocksmithLevel = entry.level
            let target: Set<HexCell> = Set(level.target)
            for setting in walk.settings.dropLast() {
                var placed: Set<HexCell> = []
                for ring in 0..<level.rings { placed.formUnion(GeodeLocksmithGeode.placed(level, setting, ring: ring)) }
                if target.isSubset(of: placed) { covered += 1 }
            }
            let key: Set<HexCell> = Set(GeodeLocksmithGeode.key(level, level.startState))
            if !target.isSubset(of: key), !key.isSubset(of: target) { both += 1 }
            for (before, after) in zip(walk.settings, walk.settings.dropFirst())
            where GeodeLocksmithGeode.key(level, before) == GeodeLocksmithGeode.key(level, after) { same += 1 }
        }
        func found(_ id: String) -> (level: GeodeLocksmithLevel, settings: [GeodeLocksmithState])? {
            for (entry, walk) in zip(entries, levels) where entry.level.id == id {
                return (level: entry.level, settings: walk.settings)
            }
            return nil
        }
        guard let first = found("gl-015"), let second = found("gl-001"), let third = found("gl-002"),
              third.settings.count > 1 else { return ["PROBE error counterexample levels"] }
        let start: GeodeLocksmithState = first.level.startState
        let mixed: GeodeLocksmithState = second.level.startState
        let wanted: Set<HexCell> = Set(second.level.target)
        var unwanted: [String] = []
        for cell in GeodeLocksmithGeode.key(second.level, mixed) where !wanted.contains(cell) {
            unwanted.append(cell.text)
        }
        let key: [HexCell] = GeodeLocksmithGeode.key(third.level, third.settings[0])
        let next: [HexCell] = GeodeLocksmithGeode.key(third.level, third.settings[1])
        var texts: [String] = []
        for cell in key { texts.append(cell.text) }
        return [
            "PROBE counterexample cx1 gl-015 \(start.line) "
                + "\(GeodeLocksmithGeode.judge(first.level, start).canonicalText) covered-settings=\(covered)",
            "PROBE counterexample cx2 gl-001 \(mixed.line) "
                + "\(GeodeLocksmithGeode.judge(second.level, mixed).canonicalText) "
                + "unwanted=\(unwanted.joined(separator: ";")) both-starts=\(both)",
            "PROBE counterexample cx3 gl-002 \(third.settings[0].line) \(third.settings[1].line) "
                + "key=\(texts.joined(separator: ";")) same=\(key == next ? "True" : "False") same-key-edits=\(same)",
        ]
    }

    /// The `steps` line: edits, settings and the changed parts per kind.
    private static func stepsLine(_ levels: [ProbeLevel]) -> String {
        var settings: Int = 0
        var changes: [String: Int] = [:]
        for level in levels {
            settings += level.settings.count
            changes.merge(level.changes) { (a: Int, b: Int) -> Int in a + b }
        }
        var line: String = "PROBE steps edits=\(settings - levels.count) settings=\(settings)"
        for kind in GeodeLocksmithScenePartKind.allCases {
            line += " \(kind.rawValue)=\(changes[kind.rawValue] ?? 0)"
        }
        return line
    }

    /// The `memory` line: the bytes of the rules-bound parts on rows 0 and 3.
    private static func memoryLine() -> String {
        do {
            var texts: [String] = []
            for row in [0, 3] {
                var bytes: Int = 0
                for part in try ProbeSeams.bound(row: row) { bytes += part.byteSize }
                texts.append("row\(row)=\(bytes)")
            }
            return "PROBE memory " + texts.joined(separator: " ")
        } catch {
            return "PROBE error memory \(error)"
        }
    }
}

// MARK: - Shapes

/// The shapes of contract §2.2 and §2.5, built from the shared builders. A namespace; no state.
fileprivate enum ProbeShapes {
    /// The detail rows 0 … 3 of spec C6.
    static let details: [ProbeDetail] = [
        ProbeDetail(druse: 96, bevel: 2, ball: 4), ProbeDetail(druse: 72, bevel: 1, ball: 3),
        ProbeDetail(druse: 48, bevel: 0, ball: 3), ProbeDetail(druse: 24, bevel: 0, ball: 3),
    ]
    /// The rings of the rules bound.
    static let rings: Int = 3
    /// The six side normals (a, c) of a pointed crystal, in the contract's order.
    static let sides: [(a: Int32, c: Int32)] = [(a: 26, c: 15), (a: 0, c: 30), (a: -26, c: 15), (a: -26, c: -15),
                                                (a: 0, c: -30), (a: 26, c: -15)]

    // MARK: Exact solids

    /// `error` of an exact builder as the shared mesh error, so one closure type serves every shape.
    static func refused(_ error: any Error) -> MeshError { .invalidInput("\(error)") }

    /// A pointed crystal in thousandths of a step: box, sides, then by bevel level the caps, edges and shoulder.
    static func pointed(full: Bool, bevel: Int) throws(MeshError) -> Mesh {
        var cuts: [(a: Int32, b: Int32, c: Int32, d: Int64)] = []
        for side in sides { cuts.append((a: side.a, b: 0, c: side.c, d: 7_280)) }
        var pairs: [(a: Int32, c: Int32)] = []
        for index in sides.indices {
            let next: (a: Int32, c: Int32) = sides[(index + 1) % sides.count]
            pairs.append((a: sides[index].a + next.a, c: sides[index].c + next.c))
        }
        if bevel >= 1 { for pair in pairs { cuts.append((a: pair.a, b: 0, c: pair.c, d: 13_624)) } }
        if full {
            for side in sides { cuts.append((a: side.a, b: 28, c: side.c, d: 17_360)) }
            if bevel >= 1 { for pair in pairs { cuts.append((a: pair.a, b: 56, c: pair.c, d: 33_320)) } }
            if bevel >= 2 { for side in sides { cuts.append((a: 2 * side.a, b: 28, c: 2 * side.c, d: 23_940)) } }
        } else if bevel >= 2 {
            for side in sides { cuts.append((a: side.a, b: 30, c: side.c, d: 10_480)) }
        }
        do {
            var solid: ExactPolytope = try ExactPolytope(boxMin: (-400, 0, -400), boxMax: (400, full ? 700 : 120, 400))
            for cut in cuts { solid = try solid.clipped(by: HalfSpace(a: cut.a, b: cut.b, c: cut.c, d: cut.d)) }
            return PolytopeMeshes.mesh(solid)
        } catch {
            throw refused(error)
        }
    }

    /// A block in thousandths of a step: the box with even chamfers of 40 or 24, or none.
    static func block(full: Bool, bevel: Int) throws(MeshError) -> Mesh {
        do {
            let box: ExactPolytope = try ExactPolytope(boxMin: (-190, 0, -190), boxMax: (190, full ? 500 : 120, 190))
            if bevel == 0 { return PolytopeMeshes.mesh(box) }
            return PolytopeMeshes.mesh(try PolytopeMeshes.chamfered(box, depth: bevel == 2 ? 40 : 24))
        } catch {
            throw refused(error)
        }
    }

    // MARK: Single shapes

    /// `mesh` in thousandths at `place`, upright and unturned, times `scale`.
    static func stood(_ mesh: Mesh, at place: Vec3, scale: Double) throws(MeshError) -> Mesh {
        try mesh.framed(origin: place, x: HexLayout.direction(0), y: Vec3(0, 1, 0), z: Vec3(0, 0, 1), scale: scale)
    }

    /// A flat prism of `outline` (x east, y north) about (`place`.x, `place`.z) from `bottom` to `top`.
    static func slab(_ outline: [Vec2], at place: Vec3, bottom: Double, top: Double) throws(MeshError) -> Mesh {
        let centre: Vec3 = Vec3(place.x, (bottom + top) / 2, place.z)
        return try Mesh.flatPrism(outline: outline, depth: top - bottom, centre: centre)
    }

    /// A hexagonal plate about the axis with corners to the east and west.
    static func plate(_ radius: Double, bottom: Double, top: Double) throws(MeshError) -> Mesh {
        let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: radius, count: 6), samples: 1)
        return try slab(outline, at: Vec3.zero, bottom: bottom, top: top)
    }

    /// A hollow hexagon of six sectors about `place`.
    static func ring(inner: Double, outer: Double, bottom: Double, top: Double,
                     at place: Vec3) throws(MeshError) -> Mesh {
        let heights: [Double] = Array(repeating: top - bottom, count: 6)
        return try Mesh.sectorRing(around: Vec3(place.x, bottom, place.z), inner: inner, outer: outer,
                                   heights: heights, share: 0.97, firstSpoke: 0, steps: 1)
    }

    /// A six-pointed star whose tips lie at the corners of a cell.
    static func star(outer: Double, inner: Double, at place: Vec3, bottom: Double,
                     top: Double) throws(MeshError) -> Mesh {
        var radii: [Double] = []
        for _ in 0..<6 { radii += [outer, inner] }
        return try slab(try MeshOutline.polar(radii: radii, samples: 1), at: place, bottom: bottom, top: top)
    }

    /// A free ring's stud at `place`.
    static func ball(at place: Vec3, detail: ProbeDetail) throws(MeshError) -> Mesh {
        try Mesh.beads(at: [Vec3(place.x, 0.09, place.z)], shapes: [.sphere(radius: 0.085, segments: detail.ball)])
    }

    /// A locked ring's stud at `place`.
    static func cube(at place: Vec3) throws(MeshError) -> Mesh {
        try Mesh.beads(at: [Vec3(place.x, 0.075, place.z)], shapes: [.cube(edge: 0.14, bevel: 0.02, segments: 1)])
    }

    /// The floor, core, rim and crust for `rings` rings, in merge order.
    static func geode(rings: Int) throws(MeshError) -> [Mesh] {
        let edge: Double = Double(rings) + 0.5
        return [try plate(edge + 0.20, bottom: -0.16, top: -0.10), try plate(0.44, bottom: -0.08, top: 0.02),
                try ring(inner: edge + 0.05, outer: edge + 0.45, bottom: -0.16, top: 0.10, at: Vec3.zero),
                try ring(inner: edge + 0.50, outer: edge + 0.95, bottom: -0.40, top: -0.06, at: Vec3.zero)]
    }

    /// The band of ring index `ring`.
    static func band(_ ring: Int) throws(MeshError) -> Mesh {
        try Self.ring(inner: Double(ring) + 0.545, outer: Double(ring) + 1.455, bottom: -0.08, top: 0,
                      at: Vec3.zero)
    }

    /// The hexagon of a wanted cell at `place`.
    static func seat(at place: Vec3) throws(MeshError) -> Mesh {
        try ring(inner: 0.32, outer: 0.44, bottom: 0.005, top: 0.05, at: place)
    }

    /// The ridge and its two end triangles for `rings` rings at normal 0 and offset 0, in merge order.
    static func cut(rings: Int) throws(MeshError) -> [Mesh] {
        let root: Double = 3.0.squareRoot()
        let across: Vec3 = (HexLayout.direction(0) + HexLayout.direction(5)) * (1 / root)
        let along: Vec3 = HexLayout.direction(1)
        let distance: Double = 0.5 * root / 2
        let half: Double = Double(rings) + 0.75 - distance / root
        let reach: Double = half - 0.20
        let corners: [(across: Double, along: Double)] = [
            (across: -0.025, along: -reach), (across: 0.025, along: -reach), (across: 0.025, along: reach),
            (across: -0.025, along: reach),
        ]
        var outline: [Vec2] = []
        for corner in corners {
            let point: Vec3 = across * (distance + corner.across) + along * corner.along
            outline.append(Vec2(point.x, -point.z))
        }
        var meshes: [Mesh] = [try slab(outline, at: Vec3.zero, bottom: 0.01, top: 0.16)]
        let mark: [Vec2] = try MeshOutline.polar(radii: [0.26, 0.26, 0.26], samples: 1, from: 5 * Double.pi / 6)
        for side in [half, -half] {
            meshes.append(try slab(mark, at: across * distance + along * side, bottom: 0.105, top: 0.19))
        }
        return meshes
    }

    // MARK: The pieces

    /// The 18 pieces of detail row `row` in the order and with the names of contract §8, each closed.
    static func pieces(row: Int) throws(ProbeFailure) -> [(name: String, mesh: Mesh)] {
        let detail: ProbeDetail = details[row]
        let zero: Vec3 = Vec3.zero
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(ProbeFailure) {
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: ProbeFailure.self, make)
            pieces.append((name: name, mesh: mesh))
        }
        for full in [true, false] {
            try add(full ? "pointed-full" : "pointed-stub") { () throws(MeshError) -> Mesh in
                try stood(try pointed(full: full, bevel: detail.bevel), at: zero, scale: 0.001)
            }
        }
        for full in [true, false] {
            try add(full ? "block-full" : "block-stub") { () throws(MeshError) -> Mesh in
                try stood(try block(full: full, bevel: detail.bevel), at: zero, scale: 0.001)
            }
        }
        try add("ball") { () throws(MeshError) -> Mesh in try ball(at: zero, detail: detail) }
        try add("cube") { () throws(MeshError) -> Mesh in try cube(at: zero) }
        try add("druse") { () throws(MeshError) -> Mesh in
            try stood(try pointed(full: true, bevel: 0), at: zero, scale: 0.0003)
        }
        for (index, name) in ["floor", "core", "rim", "crust"].enumerated() {
            try add(name) { () throws(MeshError) -> Mesh in try geode(rings: 2)[index] }
        }
        try add("seat") { () throws(MeshError) -> Mesh in try seat(at: zero) }
        try add("band") { () throws(MeshError) -> Mesh in try band(0) }
        for (index, name) in ["ridge", "end"].enumerated() {
            try add(name) { () throws(MeshError) -> Mesh in try cut(rings: 2)[index] }
        }
        for (shape, name) in ["disc", "triangle"].enumerated() {
            try add(name) { () throws(MeshError) -> Mesh in
                let outline: [Vec2] = try MeshOutline.glyphShape(shape, circumradius: shape == 0 ? 0.34 : 0.36)
                return try slab(outline, at: zero, bottom: 0.025, top: 0.085)
            }
        }
        try add("star") { () throws(MeshError) -> Mesh in
            try star(outer: 0.38, inner: 0.22, at: zero, bottom: 0.025, top: 0.085)
        }
        return pieces
    }

    // MARK: The rules bound

    /// The places of the cells of ring index `ring`, at height 0.
    static func places(ring: Int) -> [Vec3] {
        let steps: Int = ring + 1
        var places: [Vec3] = []
        for r in -steps...steps {
            for q in -steps...steps {
                let cell: HexCell = HexCell(q: q, r: r)
                if cell.distance == steps { places.append(HexLayout.point(cell, origin: Vec3.zero)) }
            }
        }
        return places
    }

    /// The druse of `detail` for `rings` rings: side by side, then along the side.
    static func druse(rings: Int, detail: ProbeDetail) throws(MeshError) -> [Mesh] {
        let crystal: Mesh = try pointed(full: true, bevel: 0)
        let count: Int = detail.druse / 6
        let scales: [Double] = [0.30, 0.22, 0.26]
        var meshes: [Mesh] = []
        for side in 0..<6 {
            for index in 0..<count {
                let share: Double = (Double(index) + 0.5) / Double(count) * 0.92 + 0.04
                let radius: Double = Double(rings) + 0.5 + 0.725 + (index % 2 == 1 ? 0.09 : -0.09)
                let line: Vec3 = HexLayout.direction(side) * (1 - share) + HexLayout.direction(side + 1) * share
                let place: Vec3 = line * radius + Vec3(0, -0.06, 0)
                meshes.append(try stood(crystal, at: place, scale: scales[(index + side) % 3] * 0.001))
            }
        }
        return meshes
    }

    /// The 12 parts of the rules bound on detail row `row`, in scene order, each closed.
    static func rulesBound(row: Int) throws(ProbeFailure) -> [Mesh] {
        let detail: ProbeDetail = details[row]
        var parts: [Mesh] = []
        func add(_ name: String, _ make: () throws(MeshError) -> [Mesh]) throws(ProbeFailure) {
            parts.append(try SceneMeshBuild.closed(name, as: ProbeFailure.self) { () throws(MeshError) -> Mesh in
                try Mesh.merged(try make())
            })
        }
        try add("geode 0") { () throws(MeshError) -> [Mesh] in try geode(rings: rings) }
        try add("druse 0") { () throws(MeshError) -> [Mesh] in try druse(rings: rings, detail: detail) }
        try add("seats 0") { () throws(MeshError) -> [Mesh] in
            var seats: [Mesh] = []
            for ring in 0..<rings { for place in places(ring: ring) { seats.append(try seat(at: place)) } }
            return seats
        }
        for ring in 0..<rings {
            try add("shell \(ring)") { () throws(MeshError) -> [Mesh] in
                let place: Vec3 = HexLayout.direction(0) * (Double(ring) + 2.0 / 3) + HexLayout.direction(1) * (2.0 / 3)
                return [try band(ring), try cube(at: place)]
            }
        }
        for ring in 0..<rings {
            try add("crystals \(ring)") { () throws(MeshError) -> [Mesh] in
                let crystal: Mesh = try pointed(full: true, bevel: detail.bevel)
                var crystals: [Mesh] = []
                for place in places(ring: ring) {
                    crystals.append(try stood(crystal, at: place + Vec3(0, 0.005, 0), scale: 0.001))
                }
                return crystals
            }
        }
        try add("cut 0") { () throws(MeshError) -> [Mesh] in try cut(rings: rings) }
        try add("verdict 0") { () throws(MeshError) -> [Mesh] in
            [try star(outer: 0.38, inner: 0.22, at: Vec3.zero, bottom: 0.025, top: 0.085)]
        }
        try add("fault 0") { () throws(MeshError) -> [Mesh] in
            [try star(outer: 0.45, inner: 0.30, at: HexLayout.direction(0), bottom: 0.005, top: 0.06)]
        }
        return parts
    }
}
