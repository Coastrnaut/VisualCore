// WavefrontWeaverInteractionTests — feature R03-G18-06 T-R03G1806-017, 023, 027, 030, 038, 042 (agent G)
// (FR-R03G1806-001 … 010, 012; SC-R03G1806-001 … 005; spec US1 … US5, Edge Cases; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md). Host tests of the pure input controller of
// Wavefront Weaver.
//
// The tests are independent evidence. Expectations come from oracles written here, none of which calls the picker, the
// direction chooser, the controller or its texts:
//   - `Facts`: arrivals, bright and burning cells computed again from the level's integers;
//   - `Words`: the readings and texts of the spec written out again;
//   - `Oracle`: a two-sided ray test over the snapshot's triangles (`SceneTestGeometry`), nearest in depth, else the
//     nearest projected source within 22 points, else the nearest mark within 22, else nothing. A triangle of a source
//     belongs to its ring and hand when it lies more than 0.23 from the vertical axis of the cell, else to its body; a
//     triangle of the marks and beads belongs to the nearest cell. Part codes are not used;
//   - `wantedAxis`: the angle rule of FR-R03G1806-003 written with `atan2` over steps projected cell by cell;
//   - ring sweeps turn the point under the finger about the world's down axis through the cell centre, clockwise seen
//     from above for +1, and project it point by point, so no test takes its direction from `RingTwist`.
//
// Fixture: Fixtures/interaction-transcripts.json (schema 1, sorted keys, viewport 390 × 844 unless a transcript names
// one, synthetic times, no coordinates): 41 transcripts, written by make_weaver_transcripts.py, a separate Python
// reading of the rules that reproduces recorded pins of the Core's tests. Steps:
//   - `pointer` {id, phase, at, t}: `at` is "ball k" (a visible point of source k's body), "ring k" (of its ring or
//     hand), "source k" (either) or "here" (the last point);
//   - `sweep` {source, path, amount, t}: moves `moveGap` apart from the last point; "+x" … "-z" is a lattice axis and
//     `amount` counts drawn steps, "x" is screen x and "ring" the projected ring in points, "back" returns;
//   - `drag` {by, t}, `pinch` {factor, t} and `doubleTap` {t} on empty space; `cancel`; `command` {name};
//   - `tick` {n} (the caller's tick); `forge` {action} (an action no input produced);
// with optional checks after a step: `selection`, `pending` ("s0 -x", "s0 +1" or "none") and `preview`.
//
// Actions are text: "s0 -x 5" moves source 0 at tick 5, "s0 +1 5" turns it; "undo 1", "redo 1", "restart 1",
// "commit 1".
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
import WavefrontWeaverCore
@testable import WavefrontWeaverScene

@Suite("WavefrontWeaverInteraction")
struct WavefrontWeaverInteractionTests {
    typealias Level = WavefrontWeaverLevel
    typealias Snapshot = WavefrontSceneSnapshot
    typealias Action = WavefrontWeaverAction
    typealias Play = WavefrontWeaverPlay
    typealias Output = WeaveInteractionOutput
    typealias Picking = WavefrontWeaverPicking
    typealias Map = WavefrontWeaverInputMap
    typealias Box = (low: Vec2, high: Vec2)

    // MARK: Constants

    /// The interaction digest, printed as `PROBE ww-interaction-digest <hex>` and asserted. Two agreeing host runs
    /// (`interaction-host-1`, `interaction-host-2`) gave it.
    static let pinnedInteractionDigest: String =
        "a0dab6dcceb2d5ef34a3a6b5ad00e90f8d68d5d72dcf326e76ebedc5c1be58b9"
    static let phone: Vec2 = Vec2(390, 844)
    static let wide: Vec2 = Vec2(844, 390)
    static let tablet: Vec2 = Vec2(1024, 768)
    static let touchRadius: Double = 22
    static let moveGap: Double = 0.02
    static let perPoint: Double = Double.pi / 600
    static let parityID: String = "r03-g18-cx-parity"
    static let axisNames: [String] = ["+x", "+y", "+z", "-x", "-y", "-z"]
    static let units: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The seven levels whose source moves and turns.
    static let twoControlLevels: [String] = ["ww-026", "ww-027", "ww-028", "ww-031", "ww-032", "ww-035", "ww-038"]

    enum FixtureError: Error { case missing(String) }

    // MARK: Levels

    static let entries: Result<[WeaveCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[WeaveCurriculumEntry], any Error> {
        do { return .success(try WavefrontWeaverCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> WeaveCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw FixtureError.missing(id)
    }

    /// Counterexample 1 of R03-G18-01 (rebuilt here: a test target cannot import another): nothing weaves it.
    static func parityLevel() throws -> Level {
        try Level(id: parityID, size: [3, 1, 1], wavelength: 2, sourceCells: [[0, 0, 0]], sourcePhases: [0],
                  targetCells: [[1, 0, 0], [2, 0, 0]], budget: 10, certifiedImpossible: true)
    }

    static func level(_ id: String) throws -> Level {
        id == parityID ? try parityLevel() : try entry(id).level
    }

    /// The stored solution of `id` as actions, then a check.
    static func solution(_ id: String) throws -> [String] {
        var out: [String] = []
        for move in try entry(id).moves { out.append(text(move) + " \(out.count + 1)") }
        out.append("commit \(out.count + 1)")
        return out
    }

    static func moves(_ level: Level, _ k: Int) -> Bool { !level.anchored.contains(k) }
    static func turns(_ level: Level, _ k: Int) -> Bool { !level.locked.contains(k) }

    // MARK: Oracle 1 — the field of a state, from the level's integers

    struct Facts {
        let level: Level
        let cells: [[Int]]
        let phases: [Int]

        init(_ level: Level, _ state: WeaveState) {
            self.level = level
            cells = state.positions.map { (p: GridPoint) -> [Int] in [p.x, p.y, p.z] }
            phases = state.phases
        }

        /// Every source's arrival at `cell`: (12 ÷ λ · taxicab distance + phase) mod 12.
        func arrivals(_ cell: [Int]) -> [Int] {
            var out: [Int] = []
            for k in 0..<cells.count {
                var distance: Int = 0
                for i in 0..<3 { distance += abs(cells[k][i] - cell[i]) }
                out.append((12 / level.wavelength * distance + phases[k]) % 12)
            }
            return out
        }

        func isNode(_ cell: [Int]) -> Bool { arrivals(cell).allSatisfy { (a: Int) -> Bool in a == 0 } }
        var dark: [Int] { level.targetCells.indices.filter { (i: Int) -> Bool in !isNode(level.targetCells[i]) } }
        var burning: [Int] {
            level.forbiddenCells.indices.filter { (i: Int) -> Bool in isNode(level.forbiddenCells[i]) }
        }

        /// What stands in the way of a step of source `k` along raw axis `axis`: "edge", "taken" or nil.
        func obstacle(_ k: Int, _ axis: Int) -> String? {
            let cell: [Int] = WavefrontWeaverInteractionTests.stepped(cells[k], axis)
            for i in 0..<3 where cell[i] < 0 || cell[i] >= level.size[i] { return "edge" }
            return level.rockCells.contains(cell) || cells.contains(cell) ? "taken" : nil
        }
    }

    static func stepped(_ cell: [Int], _ axis: Int) -> [Int] {
        [cell[0] + units[axis][0], cell[1] + units[axis][1], cell[2] + units[axis][2]]
    }

    /// The state one step of source `k` away, by the rules written again; nil when the rules refuse the step.
    static func applied(_ level: Level, _ state: WeaveState, _ k: Int, _ step: String) -> WeaveState? {
        let f: Facts = Facts(level, state)
        var positions: [GridPoint] = state.positions
        var phases: [Int] = state.phases
        if let axis = axisNames.firstIndex(of: step) {
            guard moves(level, k), f.obstacle(k, axis) == nil else { return nil }
            let cell: [Int] = stepped(f.cells[k], axis)
            positions[k] = GridPoint(x: cell[0], y: cell[1], z: cell[2])
        } else {
            guard turns(level, k), let direction = Int(step) else { return nil }
            phases[k] = (phases[k] + direction + 12) % 12
        }
        return WeaveState(positions: positions, phases: phases)
    }

    // MARK: Oracle 2 — the spec's words

    enum Words {
        static let selectSource: String = "Select a source first"
        static let oneLayer: String = "This lattice has one layer"
        static let impossible: String = "No arrangement draws this contour"
        static let notSolved: String = "Not solved yet \u{2014} "
        static let moveNames: [String: String] = [
            "+x": "Move right", "-x": "Move left", "+y": "Move back", "-y": "Move forward", "+z": "Move up",
            "-z": "Move down",
        ]

        static func place(_ cell: [Int]) -> String { "at (\(cell[0]), \(cell[1]), \(cell[2]))" }

        static func split(_ name: String) -> (String, Int) {
            let words: [Substring] = name.split(separator: " ")
            guard words.count == 2, let i = Int(words[1]) else { return ("", 0) }
            return (String(words[0]), i)
        }

        /// The reading without its label of a part name ("source k", "target i" or "forbidden i").
        static func value(_ f: Facts, _ name: String) -> String {
            let (kind, i): (String, Int) = split(name)
            let level: Level = f.level
            if kind == "source" {
                let parts: [String] = [
                    place(f.cells[i]), "phase \(f.phases[i]) of 12", moves(level, i) ? "movable" : "anchored",
                    turns(level, i) ? "turns" : "locked",
                ]
                return parts.joined(separator: ", ")
            }
            let target: Bool = kind == "target"
            let cell: [Int] = target ? level.targetCells[i] : level.forbiddenCells[i]
            let states: [String] = target ? ["dark", "bright node"] : ["quiet", "burning"]
            var parts: [String] = [place(cell), states[f.isNode(cell) ? 1 : 0]]
            for (k, a) in f.arrivals(cell).enumerated() { parts.append("source \(k) arrives at \(a) of 12") }
            return parts.joined(separator: ", ")
        }

        /// "Source k", "Target k" or "Forbidden cell k".
        static func label(_ name: String) -> String {
            let (kind, i): (String, Int) = split(name)
            let labels: [String: String] = ["source": "Source", "target": "Target", "forbidden": "Forbidden cell"]
            return (labels[kind] ?? "") + " \(i)"
        }

        static func reading(_ f: Facts, _ name: String) -> String { label(name) + " " + value(f, name) }

        static func board(_ f: Facts) -> String {
            let all: Int = f.level.targetCells.count
            let text: String = "\(all - f.dark.count) of \(all) targets bright"
            switch f.burning.count {
            case 0: return text
            case 1: return text + ", 1 forbidden cell burning"
            default: return text + ", \(f.burning.count) forbidden cells burning"
            }
        }

        static func fixed(_ k: Int) -> String { "Source \(k) is anchored and its dial is locked" }

        /// The text after a check of the state of `f`.
        static func check(_ f: Facts) -> String {
            if f.level.certifiedImpossible { return impossible }
            if let i = f.dark.first { return notSolved + "target \(i) " + place(f.level.targetCells[i]) + " is dark" }
            guard let i = f.burning.first else { return SceneAnnouncements.finished }
            return notSolved + "forbidden cell \(i) " + place(f.level.forbiddenCells[i]) + " is burning"
        }

        /// Shared texts named by "@<name>"; any other text is itself.
        static func resolve(_ texts: [String]) -> [String] {
            let shared: [String: String] = [
                "@finished": SceneAnnouncements.finished, "@notPossible": SceneAnnouncements.notPossible,
                "@noMovesLeft": SceneAnnouncements.noMovesLeft, "@nothingToUndo": SceneAnnouncements.nothingToUndo,
                "@nothingToRedo": SceneAnnouncements.nothingToRedo,
            ]
            var out: [String] = []
            for text in texts { out.append(shared[text] ?? text) }
            return out
        }
    }

    // MARK: Oracle 3 — the cells and the ray test

    /// The world centre of a cell from the layout rule of R03-G18-04, written again: pitch 1, layers 0.70 up.
    static func centre(_ level: Level, _ cell: [Int]) -> Vec3 {
        let x: Double = Double(cell[0]) - Double(level.size[0] - 1) / 2
        let z: Double = Double(level.size[1] - 1) / 2 - Double(cell[1])
        return Vec3(x, 0.70 + Double(cell[2]), z)
    }

    /// The nearest lattice cell to `point`.
    static func nearestCell(_ level: Level, _ point: Vec3) -> [Int] {
        let raw: [Double] = [point.x + Double(level.size[0] - 1) / 2, Double(level.size[1] - 1) / 2 - point.z,
                             point.y - 0.70]
        var out: [Int] = []
        for i in 0..<3 { out.append(min(max(Int(raw[i].rounded()), 0), level.size[i] - 1)) }
        return out
    }

    /// The world box of `points`.
    static func bounds(_ points: [Vec3]) -> (low: Vec3, high: Vec3) {
        var low: Vec3 = Vec3(1e9, 1e9, 1e9)
        var high: Vec3 = Vec3(-1e9, -1e9, -1e9)
        for p in points {
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
        }
        return (low, high)
    }

    /// One piece of the ray test: its pick id, the object it names and its corners, boxed 32 triangles at a time.
    struct Piece {
        let id: Int
        let name: String
        let corners: [Vec3]
        var boxes: [(low: Vec3, high: Vec3, begin: Int, end: Int)] = []

        init(id: Int, name: String, corners: [Vec3]) {
            self.id = id
            self.name = name
            self.corners = corners
            let pad: Vec3 = Vec3(1e-6, 1e-6, 1e-6)
            for k in stride(from: 0, to: corners.count, by: 96) {
                let end: Int = min(k + 96, corners.count)
                let box: (low: Vec3, high: Vec3) = WavefrontWeaverInteractionTests.bounds(Array(corners[k..<end]))
                boxes.append((box.low - pad, box.high + pad, k, end))
            }
        }

        func entry(_ o: Vec3, _ d: Vec3) -> Double? {
            var best: Double? = nil
            for box in boxes where SceneTestGeometry.rayHitsBox(o, d, box.low, box.high) {
                for k in stride(from: box.begin, to: box.end, by: 3) {
                    let t: Double? = SceneTestGeometry.triangleEntry(o, d, corners[k], corners[k + 1], corners[k + 2])
                    if let t, t < best ?? Double.infinity { best = t }
                }
            }
            return best
        }

        /// The screen distance from `p` to the nearest projected triangle (0 inside one).
        func screenDistance(_ p: Vec2, _ view: View) -> Double {
            var best: Double = Double.infinity
            for k in stride(from: 0, to: corners.count, by: 3) {
                guard let a = view.screen(corners[k]), let b = view.screen(corners[k + 1]),
                      let c = view.screen(corners[k + 2]) else { continue }
                let s1: Double = (b - a).cross(p - a)
                let s2: Double = (c - b).cross(p - b)
                let s3: Double = (a - c).cross(p - c)
                let inside: Bool = min(s1, min(s2, s3)) >= 0 || max(s1, max(s2, s3)) <= 0
                if inside && (b - a).cross(c - a) != 0 { return 0 }
                best = min(best, Self.segment(p, a, b))
                best = min(best, Self.segment(p, b, c))
                best = min(best, Self.segment(p, c, a))
            }
            return best
        }

        static func segment(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> Double {
            let span: Vec2 = b - a
            let square: Double = span.dot(span)
            let u: Double = square > 0 ? min(1, max(0, (p - a).dot(span) / square)) : 0
            return (p - (a + span * u)).length
        }
    }

    /// A camera and viewport with the matrix kept.
    struct View {
        let camera: OrbitCamera
        let viewport: Vec2
        let matrix: Mat4

        init(_ camera: OrbitCamera, _ viewport: Vec2) {
            self.camera = camera
            self.viewport = viewport
            matrix = SceneTestGeometry.viewProjection(camera, viewport)
        }

        func screen(_ p: Vec3) -> Vec2? {
            ScreenProjection.project(p, viewProjection: matrix, viewport: viewport)?.point
        }

        func ray(_ p: Vec2) -> (o: Vec3, d: Vec3)? {
            guard let inverse = matrix.inverse,
                  let ray = ScreenProjection.ray(through: p, viewport: viewport,
                                                 inverseViewProjection: inverse) else { return nil }
            return (ray.origin, ray.direction.normalized)
        }

        /// The screen rectangle of `points`, not cut at the viewport.
        func rectangle(_ points: [Vec3]) -> Box {
            var a: Vec2 = Vec2(1e9, 1e9)
            var b: Vec2 = Vec2(-1e9, -1e9)
            for point in points {
                guard let p = screen(point) else { continue }
                a = Vec2(min(a.x, p.x), min(a.y, p.y))
                b = Vec2(max(b.x, p.x), max(b.y, p.y))
            }
            return (a, b)
        }
    }

    /// The eight corners of a world box.
    static func corners(_ low: Vec3, _ high: Vec3) -> [Vec3] {
        var out: [Vec3] = []
        for i in 0..<8 {
            out.append(Vec3(i & 1 == 0 ? low.x : high.x, i & 2 == 0 ? low.y : high.y, i & 4 == 0 ? low.z : high.z))
        }
        return out
    }

    struct Oracle {
        typealias Tests = WavefrontWeaverInteractionTests

        /// Bodies 100 + k, rings with hands 200 + k, targets 400 + i, forbidden frames 500 + i, rocks 900, beads 901.
        var pieces: [Piece] = []
        /// The shells and the bed, for the depth tests only: a touch passes through them.
        var clear: [Piece] = []
        let cells: [[Int]]

        init(_ snapshot: Snapshot, _ level: Level) {
            cells = Facts(level, snapshot.state).cells
            for part in snapshot.parts {
                let all: [Vec3] = Self.corners(part.mesh)
                switch part.kind {
                case .source: addSource(part.index, all, level)
                case .marks, .nodes: addMarked(all, level, bead: part.kind == .nodes)
                case .rocks: pieces.append(Piece(id: 900, name: "blocker", corners: all))
                case .shells: clear.append(Piece(id: 700 + part.index, name: "shell", corners: all))
                case .ground: clear.append(Piece(id: 800, name: "bed", corners: all))
                }
            }
        }

        static func corners(_ mesh: Mesh) -> [Vec3] {
            var out: [Vec3] = []
            for index in mesh.indices { out.append(mesh.positions[Int(index)]) }
            return out
        }

        private mutating func addSource(_ k: Int, _ all: [Vec3], _ level: Level) {
            let centre: Vec3 = Tests.centre(level, cells[k])
            var body: [Vec3] = []
            var dial: [Vec3] = []
            for t in stride(from: 0, to: all.count, by: 3) {
                let middle: Vec3 = (all[t] + all[t + 1] + all[t + 2]) / 3
                let across: Vec2 = Vec2(middle.x - centre.x, middle.z - centre.z)
                if across.length > 0.23 { dial += all[t...(t + 2)] } else { body += all[t...(t + 2)] }
            }
            pieces.append(Piece(id: 100 + k, name: "source \(k)", corners: body))
            pieces.append(Piece(id: 200 + k, name: "source \(k)", corners: dial))
        }

        /// Marks and beads by cell: the mark's name, or "blocker" for a bead in a cell without a mark.
        private mutating func addMarked(_ all: [Vec3], _ level: Level, bead: Bool) {
            var own: [[Int]: [Vec3]] = [:]
            for t in stride(from: 0, to: all.count, by: 3) {
                let middle: Vec3 = (all[t] + all[t + 1] + all[t + 2]) / 3
                own[Tests.nearestCell(level, middle), default: []] += all[t...(t + 2)]
            }
            let order: [[Int]] = level.cells.map { (p: GridPoint) -> [Int] in [p.x, p.y, p.z] }
            for cell in order {
                guard let corners = own[cell] else { continue }
                var id: Int = 901
                var name: String = "blocker"
                if let i = level.targetCells.firstIndex(of: cell) { (id, name) = (400 + i, "target \(i)") }
                if let i = level.forbiddenCells.firstIndex(of: cell) { (id, name) = (500 + i, "forbidden \(i)") }
                pieces.append(Piece(id: bead ? 901 : id, name: name, corners: corners))
            }
        }

        func piece(_ id: Int) -> Piece? {
            for piece in pieces where piece.id == id { return piece }
            return nil
        }

        /// The piece whose surface is nearest in depth at `p`, with the depth.
        func surface(_ p: Vec2, _ view: View) -> (piece: Piece, depth: Double)? {
            guard let ray = view.ray(p) else { return nil }
            var best: (piece: Piece, depth: Double)? = nil
            for piece in pieces {
                guard let t = piece.entry(ray.o, ray.d), t < best?.depth ?? Double.infinity else { continue }
                best = (piece, t)
            }
            return best
        }

        /// The names of the shells and the bed the ray through `p` meets before `depth`.
        func before(_ p: Vec2, _ depth: Double, _ view: View) -> [String] {
            guard let ray = view.ray(p) else { return [] }
            var out: [String] = []
            for piece in clear { if let t = piece.entry(ray.o, ray.d), t < depth { out.append(piece.name) } }
            return out
        }

        /// What a touch at `p` must name: the surface, else the nearest source within 22 points, else the nearest mark
        /// within 22, else "none".
        func name(_ p: Vec2, _ view: View) -> String {
            if let hit = surface(p, view) { return hit.piece.name }
            for range in [100..<300, 400..<600] {
                var best: String = "none"
                var nearest: Double = Tests.touchRadius
                for piece in pieces where range.contains(piece.id) {
                    let distance: Double = piece.screenDistance(p, view)
                    if distance < nearest { (best, nearest) = (piece.name, distance) }
                }
                if best != "none" { return best }
            }
            return "none"
        }

        /// A projected triangle centroid of piece `id` that the ray test names as that piece and whose distance from
        /// `from` lies in `range`: the nearest one, or the farthest.
        func touchPoint(_ id: Int, from: Vec2, range: ClosedRange<Double> = 0...1e6, farthest: Bool = false,
                        _ view: View) -> Vec2? {
            typealias Candidate = (distance: Double, index: Int, point: Vec2)
            guard let piece = piece(id) else { return nil }
            var list: [Candidate] = []
            for k in stride(from: 0, to: piece.corners.count, by: 3) {
                let middle: Vec3 = (piece.corners[k] + piece.corners[k + 1] + piece.corners[k + 2]) / 3
                guard let p = view.screen(middle), range.contains((p - from).length) else { continue }
                list.append(((p - from).length, k, p))
            }
            list.sort { (a: Candidate, b: Candidate) -> Bool in
                if a.distance == b.distance { return a.index < b.index }
                return farthest ? a.distance > b.distance : a.distance < b.distance
            }
            for item in list where SceneTestGeometry.inside(item.point, view.viewport, margin: 2) {
                if let hit = surface(item.point, view), hit.piece.id == id { return item.point }
            }
            return nil
        }
    }

    /// The first of 17 × 17 grid points that satisfies `test`.
    static func gridPoint(_ rig: Rig, _ what: String, _ test: (Vec2, View) -> Bool) throws -> Vec2 {
        let view: View = rig.view()
        for i in 0..<289 {
            let u: Double = Double(i % 17) / 16
            let v: Double = Double(i / 17) / 16
            let p: Vec2 = Vec2(30 + (rig.viewport.x - 60) * u, 30 + (rig.viewport.y - 60) * v)
            if test(p, view) { return p }
        }
        throw FixtureError.missing("\(rig.level.id): \(what)")
    }

    /// A point the oracle names empty, the first from the top left.
    static func emptyPoint(_ rig: Rig) throws -> Vec2 {
        try gridPoint(rig, "an empty point") { (p: Vec2, view: View) -> Bool in rig.oracle.name(p, view) == "none" }
    }

    // MARK: Oracle 4 — the drawn steps and the angle rule

    /// The drawn step of one cell along every raw axis longer than one cell, 8 points or longer, at the drawn state.
    static func drawnSteps(_ rig: Rig, _ k: Int) throws -> [Int: Vec2] {
        let view: View = rig.view()
        let cell: [Int] = rig.oracle.cells[k]
        let here: Vec2 = try #require(view.screen(centre(rig.level, cell)))
        var out: [Int: Vec2] = [:]
        for axis in 0..<6 where rig.level.size[axis % 3] > 1 {
            let step: Vec2 = try #require(view.screen(centre(rig.level, stepped(cell, axis)))) - here
            if step.length >= 8 { out[axis] = step }
        }
        return out
    }

    /// The axis a displacement means: the smallest angle, a tie to the lower axis, then the share of its step and the
    /// 10 points. Angles within a billionth of a radian are a tie: two axes can be drawn on one line.
    static func wantedAxis(_ d: Vec2, _ steps: [Int: Vec2], share: Double = 0.5) -> Int? {
        var best: Int? = nil
        var least: Double = Double.infinity
        for axis in steps.keys.sorted() {
            guard let step = steps[axis] else { continue }
            let angle: Double = abs(atan2(step.cross(d), step.dot(d)))
            if angle < least - 1e-9 { (best, least) = (axis, angle) }
        }
        guard let best, let step = steps[best] else { return nil }
        let along: Double = d.length * cos(least)
        return along >= share * step.length && along >= 10 ? best : nil
    }

    // MARK: Rig — the presenter's side

    struct Rig {
        typealias Tests = WavefrontWeaverInteractionTests

        let level: Level
        let cache: WavefrontSceneCache
        var viewport: Vec2
        var play: Play
        var snapshot: Snapshot
        var oracle: Oracle
        var interaction: WavefrontWeaverInteraction
        var tick: Int
        var clock: Double = 0
        var sent: [String] = []
        var refusals: [String] = []
        var feedback: [WeaveFeedback] = []
        var cameraMoved: Bool = false
        /// The camera limits the player reached: "pitch low", "yaw high", …
        var reached: Set<String> = []
        /// Breaches of the output contract: more than one action, an output that disagrees with the controller, an
        /// orbit outside its limits, a camera drag or pinch off its rate.
        var problems: [String] = []
        /// The least and the largest camera distance: 1.2 r and max(4 r, d · 4 ÷ 2.2) with the first view's d.
        let near: Double
        let far: Double

        init(_ level: Level, setup: [String] = [], viewport: Vec2 = Tests.phone,
             settings: WeaveInputSettings = .standard) throws {
            self.level = level
            self.viewport = viewport
            play = try Tests.played(level, setup)
            cache = WavefrontSceneCache(level: level)
            snapshot = try cache.snapshot(state: play.state, tier: 0)
            oracle = Oracle(snapshot, level)
            let aspect: Double = viewport.x / viewport.y
            interaction = WavefrontWeaverInteraction(level: level, snapshot: snapshot, settings: settings,
                                                     aspect: aspect)
            tick = (play.tick ?? 0) + 1
            let r: Double = snapshot.boundsRadius
            var first: Double = 2.2 * r
            if aspect < 1 { first = 2.2 * r * 0.5 / sin(atan(tan(Double.pi / 6) * max(aspect, 0.25))) }
            near = 1.2 * r
            far = max(4 * r, first * 4 / 2.2)
        }

        var facts: Facts { Facts(level, play.state) }
        var selection: String { Tests.text(interaction.selection) }
        var pending: String { Tests.text(interaction.pending) }
        var spoken: [String] { Tests.spoken(feedback) }
        var cues: [String] { Tests.cues(feedback) }
        var preview: WeaveState? { interaction.previewState(play) }
        func view() -> View { View(interaction.camera, viewport) }

        /// The projected cell centre of source `k` as drawn.
        func centre(_ k: Int) throws -> Vec2 {
            try #require(view().screen(Tests.centre(level, oracle.cells[k])), "\(level.id) source \(k)")
        }

        /// The visible point of piece `id` nearest to the image of its cell's centre; nil when hidden.
        func seen(_ id: Int) -> Vec2? {
            var cell: [Int] = oracle.cells[id < 300 ? id % 100 : 0]
            if id / 100 == 4 { cell = level.targetCells[id - 400] }
            if id / 100 == 5 { cell = level.forbiddenCells[id - 500] }
            guard let from = view().screen(Tests.centre(level, cell)) else { return nil }
            return oracle.touchPoint(id, from: from, view())
        }

        func ball(_ k: Int) throws -> Vec2 { try #require(seen(100 + k), "\(level.id): ball \(k) is hidden") }

        /// The visible point of source `k`'s ring or hand farthest from the centre's image.
        func ring(_ k: Int) throws -> Vec2 {
            let found: Vec2? = oracle.touchPoint(200 + k, from: try centre(k), farthest: true, view())
            return try #require(found, "\(level.id): ring \(k) is hidden")
        }

        @discardableResult
        mutating func touch(_ phase: PointerPhase, _ p: Vec2, id: Int = 1,
                            gap: Double = Tests.moveGap) throws -> Output {
            clock += gap
            let event: PointerEvent = PointerEvent(id: id, phase: phase, location: p, timestamp: clock)
            return try settle(interaction.handle(event, viewport: viewport, snapshot: snapshot, play: play, tick: tick))
        }

        mutating func tap(_ p: Vec2) throws {
            try touch(.began, p, gap: 1)
            try touch(.ended, p)
        }

        /// A drag from `from` through `points`; `release` false leaves the finger down.
        mutating func drag(_ from: Vec2, _ points: [Vec2], release: Bool = true) throws {
            try touch(.began, from, gap: 1)
            for p in points { try touch(.moved, p) }
            if release { try touch(.ended, points.last ?? from) }
        }

        /// A camera drag by `delta`: past 10 points every move turns the view by π ÷ 600 rad per point, right to a
        /// larger yaw and down to a smaller pitch, held at the limits.
        mutating func orbit(from: Vec2, by delta: Vec2, count: Int = 5, gap: Double = 1) throws {
            var yaw: Double = interaction.orbit.yaw
            var pitch: Double = interaction.orbit.pitch
            var counted: Vec2 = Vec2(0, 0)
            try touch(.began, from, gap: gap)
            for p in Tests.linePath(from, delta, count: count) {
                let total: Vec2 = p - from
                if counted.length > 0 || total.length > 10 {
                    yaw = min(max(yaw + (total.x - counted.x) * Tests.perPoint, 0.6 - Double.pi), 0.6 + Double.pi)
                    pitch = min(max(pitch - (total.y - counted.y) * Tests.perPoint, -1.2), 1.2)
                    counted = total
                }
                try touch(.moved, p)
                let off: Double = max(abs(interaction.orbit.yaw - yaw), abs(interaction.orbit.pitch - pitch))
                if off > 1e-9 { problems.append("a drag to \(total) is \(off) rad off") }
            }
            try touch(.ended, from + delta)
        }

        /// A pinch by `factor` with one finger on `hand`: the distance is the first one divided by the scale.
        mutating func pinch(_ hand: Vec2, factor: Double, gap: Double = 1) throws {
            let first: Double = interaction.orbit.distance
            let span: Double = factor > 1 ? 40 : 400
            let second: Vec2 = hand + Vec2(0, span)
            try touch(.began, hand, gap: gap)
            try touch(.began, second, id: 2)
            for p in Tests.linePath(second, Vec2(0, span * factor - span)) {
                try touch(.moved, p, id: 2)
                let wanted: Double = min(max(first * span / (p - hand).length, near), far)
                let off: Double = abs(interaction.orbit.distance - wanted) / wanted
                if off > 1e-9 { problems.append("a pinch is off by \(off)") }
            }
            try touch(.ended, hand + Vec2(0, span * factor), id: 2)
            try touch(.ended, hand)
        }

        mutating func doubleTap(_ p: Vec2, gap: Double = 1) throws {
            try touch(.began, p, gap: gap)
            for phase in [PointerPhase.ended, PointerPhase.began, PointerPhase.ended] {
                try touch(phase, p, gap: 0.05)
            }
        }

        @discardableResult
        mutating func key(_ command: WeaveKeyCommand) throws -> Output {
            try settle(interaction.command(command, play: play, tick: tick))
        }

        @discardableResult
        mutating func adjust(_ action: ControlAction, _ id: Int) throws -> Output {
            try settle(interaction.accessibility(action, control: id, play: play, tick: tick))
        }

        /// Next source until source `k` is selected (at most one round), silently for the test's own record.
        mutating func select(_ k: Int) throws {
            let before: [WeaveFeedback] = feedback
            for _ in 0..<level.sourceCells.count where selection != "source \(k)" { try key(.nextSource) }
            #expect(selection == "source \(k)", "next source reaches source \(k)")
            feedback = before
        }

        @discardableResult
        mutating func settle(_ output: Output) throws -> Output {
            feedback += output.feedback
            cameraMoved = cameraMoved || output.cameraChanged
            if output.actions.count > 1 { problems.append("\(output.actions.count) actions") }
            if output.selection != interaction.selection || output.pending != interaction.pending {
                problems.append("the output's selection or pending step is not the controller's")
            }
            let orbit: BoundedOrbit = interaction.orbit
            check("yaw", orbit.yaw, 0.6 - Double.pi, 0.6 + Double.pi)
            check("pitch", orbit.pitch, -1.2, 1.2)
            check("distance", orbit.distance, near, far)
            for action in output.actions { try send(action) }
            return output
        }

        /// Notes a camera value outside `low` … `high`, and which end it reached.
        private mutating func check(_ name: String, _ value: Double, _ low: Double, _ high: Double) {
            let slack: Double = 1e-9 * max(1, abs(high))
            if value < low - slack || value > high + slack { problems.append("\(name) \(value)") }
            if abs(value - low) <= slack { reached.insert(name + " low") }
            if abs(value - high) <= slack { reached.insert(name + " high") }
        }

        /// Applies `action` once and reports the outcome to the controller.
        mutating func send(_ action: Action) throws {
            sent.append(Tests.text(action))
            tick += 1
            switch play.apply(action) {
            case .success:
                try redraw()
                feedback += interaction.accepted(action, play: play)
            case .failure(let rejection):
                refusals.append(rejection.reason.rawValue)
                feedback += interaction.rejected(rejection, action: action, play: play)
            }
        }

        /// Draws the play's state.
        mutating func redraw() throws {
            guard play.state != snapshot.state else { return }
            snapshot = try cache.snapshot(state: play.state, tier: 0)
            oracle = Oracle(snapshot, level)
        }

        /// What a test compares after two ways to the same end.
        var record: String {
            "\(sent) \(refusals) \(selection) \(pending) \(spoken) \(cues) \(play.fingerprint) \(interaction.orbit)"
        }
    }

    // MARK: Text forms

    static func text(_ selection: WeaveSelection?) -> String {
        switch selection {
        case .source(let k)?: return "source \(k)"
        case .mark(.target(let i))?: return "target \(i)"
        case .mark(.forbidden(let i))?: return "forbidden \(i)"
        case nil: return "none"
        }
    }

    static func part(_ name: String) -> WeaveSelection {
        let (kind, i): (String, Int) = Words.split(name)
        return kind == "source" ? .source(i) : .mark(kind == "target" ? .target(i) : .forbidden(i))
    }

    static func text(_ pending: WeavePendingStep?) -> String {
        guard let pending else { return "none" }
        switch pending.step {
        case .move(let axis): return "s\(pending.source) " + axisNames[axis.rawValue]
        case .turn(let direction): return "s\(pending.source) " + signed(direction)
        }
    }

    static func signed(_ value: Int) -> String { value > 0 ? "+\(value)" : "\(value)" }

    static func text(_ move: WeaveMove) -> String {
        switch move {
        case .move(let source, let axis): return "s\(source) " + axisNames[axis.rawValue]
        case .turn(let turn): return "s\(turn.control) " + signed(turn.direction)
        }
    }

    static func text(_ action: Action) -> String {
        switch action {
        case .move(let source, let axis, let tick):
            return source + " " + (axisNames.indices.contains(axis) ? axisNames[axis] : "a\(axis)") + " \(tick)"
        case .turn(let source, let direction, let tick): return source + " " + signed(direction) + " \(tick)"
        case .undo(let tick): return "undo \(tick)"
        case .redo(let tick): return "redo \(tick)"
        case .restart(let tick): return "restart \(tick)"
        case .commit(let tick): return "commit \(tick)"
        }
    }

    static func action(_ text: String) throws -> Action {
        var words: [String] = []
        for word in text.split(separator: " ") { words.append(String(word)) }
        let tick: Int = try #require(Int(words.last ?? ""), "action \(text)")
        switch words[0] {
        case "undo": return .undo(tick: tick)
        case "redo": return .redo(tick: tick)
        case "restart": return .restart(tick: tick)
        case "commit": return .commit(tick: tick)
        default:
            if let axis = axisNames.firstIndex(of: words[1]) { return .move(source: words[0], axis: axis, tick: tick) }
            return .turn(source: words[0], direction: try #require(Int(words[1]), "action \(text)"), tick: tick)
        }
    }

    static func actions(_ texts: [String]) throws -> [Action] {
        var out: [Action] = []
        for text in texts { out.append(try action(text)) }
        return out
    }

    static func spoken(_ feedback: [WeaveFeedback]) -> [String] {
        var out: [String] = []
        for case .announce(let text) in feedback { out.append(text) }
        return out
    }

    /// The visible cues (a refusal without one carries `none`).
    static func cues(_ feedback: [WeaveFeedback]) -> [String] {
        var out: [String] = []
        for case .cue(let cue) in feedback where cue != ActionRejected.Cue.none { out.append(cue.rawValue) }
        return out
    }

    /// A fresh play of the Core alone after `texts`; refused actions change nothing.
    static func played(_ level: Level, _ texts: [String]) throws -> Play {
        var play: Play = Play(level: level)
        for action in try actions(texts) { _ = play.apply(action) }
        return play
    }

    static func command(_ name: String) throws -> WeaveKeyCommand {
        let table: [String: WeaveKeyCommand] = ["undo": .undo, "redo": .redo]
        return try #require(table[name], "command \(name)")
    }

    /// The key command of a step text: "-x" or "+1".
    static func stepCommand(_ step: String) throws -> WeaveKeyCommand {
        if let raw = axisNames.firstIndex(of: step) { return .move(try #require(LatticeAxis(rawValue: raw))) }
        return .turn(direction: try #require(Int(step)))
    }

    // MARK: Paths

    /// `count` moves from `from` to `from` + `delta` in a straight line.
    static func linePath(_ from: Vec2, _ delta: Vec2, count: Int = 5) -> [Vec2] {
        var out: [Vec2] = []
        for i in 1...count { out.append(from + delta * (Double(i) / Double(count))) }
        return out
    }

    /// Moves from `from` along `amount` drawn steps of source `k` on the axis named `axis`.
    static func axisPath(_ rig: Rig, _ k: Int, from: Vec2, _ axis: String, _ amount: Double = 1) throws -> [Vec2] {
        let raw: Int = try #require(axisNames.firstIndex(of: axis))
        let step: Vec2 = try #require(try drawnSteps(rig, k)[raw], "\(rig.level.id): \(axis) is drawn too short")
        return linePath(from, step * amount)
    }

    /// Moves from `from` round source `k`'s ring: the point under the finger in the horizontal plane of the cell centre
    /// turns about the vertical, clockwise seen from above for a positive `amount`, until its image has moved
    /// |amount| points (about 6 a move).
    static func ringPath(_ rig: Rig, _ k: Int, from: Vec2, _ amount: Double) throws -> [Vec2] {
        let view: View = rig.view()
        let centre: Vec3 = Self.centre(rig.level, rig.oracle.cells[k])
        let ray: (o: Vec3, d: Vec3) = try #require(view.ray(from))
        let arm: Vec3 = ray.o + ray.d * ((centre.y - ray.o.y) / ray.d.y) - centre
        // Seen from above, x runs right and z down the page: clockwise takes +x to +z.
        let across: Vec3 = Vec3(-arm.z, 0, arm.x)
        var angle: Double = 0
        var out: [Vec2] = []
        var last: Vec2 = from
        var total: Double = 0
        var since: Double = 0
        while total < abs(amount) {
            angle += (amount > 0 ? 1 : -1) * Double.pi / 720
            let image: Vec2 = try #require(view.screen(centre + arm * cos(angle) + across * sin(angle)))
            let step: Double = (image - last).length
            total += step
            since += step
            last = image
            if since >= 6 || total >= abs(amount) {
                out.append(image)
                since = 0
            }
        }
        return out
    }

    // MARK: Fixture

    struct Fixture: Decodable, Sendable {
        let schema: Int
        let viewport: [Double]
        let stepTravel: Double
        let transcripts: [Spec]
    }

    struct Spec: Decodable, Sendable {
        let name: String
        let kind: String
        let level: String
        let viewport: [Double]?
        let setup: [String]?
        let note: String
        let steps: [Step]
        let expect: Expect
    }

    struct Step: Decodable, Sendable {
        let op: String
        let id: Int?
        let phase: String?
        let at: String?
        let t: Double?
        let source: Int?
        let path: String?
        let amount: Double?
        let by: [Double]?
        let factor: Double?
        let name: String?
        let action: String?
        let n: Int?
        let selection: String?
        let pending: String?
        let preview: Bool?
    }

    struct Expect: Decodable, Sendable {
        let actions: [String]
        let moves: Int
        let fingerprint: String
        let refusals: [String]
        let cues: [String]
        let texts: [String]
        let cameraMoved: Bool
        let selection: String
    }

    static let fixture: Result<Fixture, any Error> = loadFixture()

    static func loadFixture() -> Result<Fixture, any Error> {
        guard let url = Bundle.module.url(forResource: "interaction-transcripts", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(FixtureError.missing("interaction-transcripts.json"))
        }
        do {
            return .success(try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url)))
        } catch {
            return .failure(error)
        }
    }

    static func transcripts(_ kind: String) throws -> [Spec] {
        var out: [Spec] = []
        for spec in try fixture.get().transcripts where spec.kind == kind { out.append(spec) }
        return out
    }

    /// The path of a sweep step from `last`; `moves` are the points of the touch so far.
    static func path(_ step: Step, _ rig: Rig, last: Vec2, moves: [Vec2]) throws -> [Vec2] {
        let k: Int = try #require(step.source)
        let amount: Double = try #require(step.amount)
        switch step.path ?? "" {
        case "x": return linePath(last, Vec2(amount, 0))
        case "ring":
            let reach: Double = (last - (try rig.centre(k))).length
            #expect(reach >= touchRadius, "\(rig.level.id): the ring reaches only \(reach) points")
            return try ringPath(rig, k, from: last, amount)
        case "back": return Array(moves.dropLast().reversed())
        case let axis: return try axisPath(rig, k, from: last, axis, amount)
        }
    }

    /// The point a pointer step names.
    static func point(_ name: String, _ rig: Rig, last: Vec2) throws -> Vec2 {
        if name == "here" { return last }
        let (kind, k): (String, Int) = Words.split(name)
        switch kind {
        case "ball": return try rig.ball(k)
        case "ring": return try rig.ring(k)
        case "source": return try rig.seen(100 + k) ?? rig.ring(k)
        default: throw FixtureError.missing("point \(name)")
        }
    }

    /// Plays `spec` on a fresh rig. `trace` holds every output, for the replay comparison; `watch` sees the rig after
    /// every move of a sweep.
    static func run(_ spec: Spec, watch: (Rig) throws -> Void = { (_: Rig) -> Void in })
        throws -> (rig: Rig, trace: [Output]) {
        let size: Vec2 = spec.viewport.map { (v: [Double]) -> Vec2 in Vec2(v[0], v[1]) } ?? phone
        var rig: Rig = try Rig(try level(spec.level), setup: spec.setup ?? [], viewport: size)
        var trace: [Output] = []
        var last: Vec2 = Vec2(0, 0)
        var moves: [Vec2] = []
        for (index, step) in spec.steps.enumerated() {
            let tag: String = "\(spec.name) step \(index)"
            if let t = step.t { rig.clock = t - moveGap }
            switch step.op {
            case "pointer":
                last = try point(step.at ?? "", rig, last: last)
                let phase: PointerPhase = step.phase == "began" ? .began : .ended
                if phase == .began { moves = [last] }
                trace.append(try rig.touch(phase, last, id: step.id ?? 1))
            case "sweep":
                let path: [Vec2] = try Self.path(step, rig, last: last, moves: moves)
                moves += path
                for p in path {
                    let output: Output = try rig.touch(.moved, p)
                    #expect(output.actions.isEmpty, "\(tag): no action before the release")
                    trace.append(output)
                    try watch(rig)
                }
                last = try #require(path.last)
            case "drag":
                let by: [Double] = try #require(step.by)
                try rig.orbit(from: try emptyPoint(rig), by: Vec2(by[0], by[1]), count: 20, gap: moveGap)
            case "pinch":
                try rig.pinch(try emptyPoint(rig), factor: try #require(step.factor), gap: moveGap)
            case "doubleTap":
                try rig.doubleTap(try emptyPoint(rig), gap: moveGap)
            case "cancel":
                trace.append(try rig.settle(rig.interaction.cancel()))
            case "command":
                trace.append(try rig.key(try command(step.name ?? "")))
            case "forge":
                try rig.send(try action(step.action ?? ""))
            case "tick":
                rig.tick = try #require(step.n)
            default:
                throw FixtureError.missing("step \(step.op)")
            }
            if let wanted = step.selection { #expect(rig.selection == wanted, "\(tag): selection") }
            if let wanted = step.pending { #expect(rig.pending == wanted, "\(tag): pending") }
            if let wanted = step.preview { #expect((rig.preview != nil) == wanted, "\(tag): preview") }
        }
        return (rig, trace)
    }

    /// The checks every transcript shares; the stored fingerprint, a fresh Core play and the played transcript agree.
    static func check(_ spec: Spec, _ rig: Rig) throws {
        let expect: Expect = spec.expect
        let fresh: Play = try played(rig.level, (spec.setup ?? []) + expect.actions)
        #expect(rig.sent == expect.actions, "\(spec.name): sent \(rig.sent)")
        #expect(rig.play.moves == expect.moves && fresh.moves == expect.moves, "\(spec.name): moves")
        #expect(rig.play.fingerprint == expect.fingerprint, "\(spec.name): the stored fingerprint")
        #expect(fresh.fingerprint == expect.fingerprint, "\(spec.name): the Core's fingerprint")
        #expect(rig.refusals == expect.refusals, "\(spec.name): refusals \(rig.refusals)")
        #expect(rig.cues == expect.cues, "\(spec.name): cues \(rig.cues)")
        #expect(rig.spoken == Words.resolve(expect.texts), "\(spec.name): texts \(rig.spoken)")
        #expect(rig.cameraMoved == expect.cameraMoved, "\(spec.name): camera")
        #expect(rig.selection == expect.selection, "\(spec.name): selection \(rig.selection)")
        #expect(rig.problems.isEmpty, "\(spec.name): \(rig.problems)")
        #expect(rig.pending == "none" && rig.preview == nil, "\(spec.name): nothing pending at the end")
    }

    /// Runs and checks every transcript of `kind`.
    @discardableResult
    static func play(_ kind: String, count: Int) throws -> [String: Rig] {
        var out: [String: Rig] = [:]
        for spec in try transcripts(kind) {
            let rig: Rig = try run(spec).rig
            try check(spec, rig)
            out[spec.name] = rig
        }
        #expect(out.count == count, "\(kind): \(out.count) transcripts")
        return out
    }

    // MARK: T-R03G1806-017 — the frame, the level facts and the settings

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1 && fixture.viewport == [390, 844] && fixture.stepTravel == 24)
        #expect(WeaveInputSettings.standard.stepTravel == fixture.stepTravel)
        var names: Set<String> = []
        var counts: [String: Int] = [:]
        for spec in fixture.transcripts {
            #expect(names.insert(spec.name).inserted, "unique name \(spec.name)")
            #expect(!spec.note.isEmpty && !spec.steps.isEmpty && spec.expect.fingerprint.count == 64, "\(spec.name)")
            #expect(spec.viewport == (spec.kind == "ring" ? [1_024, 768] : nil), "\(spec.name): viewport")
            counts[spec.kind, default: 0] += 1
            var now: Double = 0
            for step in spec.steps {
                guard let t = step.t else { continue }
                #expect(t > now, "\(spec.name): times grow")
                now = t + (step.op == "pointer" ? 0 : 0.5)
            }
        }
        let wanted: [String: Int] = [
            "touch": 16, "ring": 2, "opposite": 1, "interrupted": 3, "camera": 6, "refusal": 12, "blocked": 1,
        ]
        #expect(names.count == 41 && counts == wanted, "\(counts)")
    }

    /// One row of the level facts of tasks.md §Fixtures.
    struct FactRow {
        let id: String
        let size: [Int]
        /// "(x, y, z) phase roles" of every source; roles: "m" moves, "t" turns, "-" neither.
        let sources: [String]
        let budget: Int
        let rocks: [[Int]]
        /// The numbers of targets and forbidden cells.
        let marks: [Int]
    }

    static let factRows: [FactRow] = [
        FactRow(id: "ww-001", size: [3, 3, 1], sources: ["(0, 0, 0) 11 t"], budget: 5, rocks: [], marks: [2, 0]),
        FactRow(id: "ww-021", size: [4, 3, 1], sources: ["(3, 2, 0) 11 m"], budget: 7, rocks: [[0, 2, 0]],
                marks: [2, 0]),
        FactRow(id: "ww-026", size: [4, 4, 1], sources: ["(3, 3, 0) 9 mt"], budget: 6, rocks: [[1, 3, 0]],
                marks: [4, 0]),
        FactRow(id: "ww-058", size: [4, 4, 1], sources: ["(1, 1, 0) 10 m"], budget: 7, rocks: [], marks: [3, 2]),
        FactRow(id: "ww-061", size: [4, 3, 2], sources: ["(3, 1, 1) 8 m"], budget: 8, rocks: [[1, 1, 1], [1, 0, 1]],
                marks: [3, 1]),
        FactRow(id: "ww-062", size: [4, 4, 2], sources: ["(3, 0, 1) 8 -", "(3, 3, 1) 10 m"], budget: 8, rocks: [],
                marks: [4, 2]),
        FactRow(id: "ww-081", size: [4, 4, 2], sources: ["(3, 3, 1) 3 t", "(3, 1, 0) 8 m", "(3, 1, 1) 10 t"],
                budget: 9, rocks: [[2, 1, 0], [0, 0, 0], [2, 3, 1]], marks: [2, 3]),
        FactRow(id: "r03-g18-cx-parity", size: [3, 1, 1], sources: ["(0, 0, 0) 0 mt"], budget: 10, rocks: [],
                marks: [2, 0]),
    ]

    @Test func levelFactsMatchTheFixture() throws {
        var used: Set<String> = []
        for spec in try Self.fixture.get().transcripts { used.insert(spec.level) }
        for row in Self.factRows {
            used.remove(row.id)
            let level: Level = try Self.level(row.id)
            let f: Facts = Facts(level, level.startState)
            var sources: [String] = []
            for k in level.sourceCells.indices {
                let roles: String = (Self.moves(level, k) ? "m" : "") + (Self.turns(level, k) ? "t" : "")
                let place: String = String(Words.place(f.cells[k]).dropFirst(3))
                sources.append("\(place) \(f.phases[k]) \(roles.isEmpty ? "-" : roles)")
            }
            #expect(sources == row.sources && level.size == row.size, "\(row.id): \(sources) \(level.size)")
            #expect(level.budget == row.budget && level.rockCells == row.rocks, "\(row.id): budget and rocks")
            #expect([level.targetCells.count, level.forbiddenCells.count] == row.marks, "\(row.id): marks")
            // The rules agree with the oracle, and no start weaves.
            let judged: WeaveJudgement = WavefrontWeaverField.physicalJudge(level, level.startState)
            #expect(judged == .unwoven(missing: f.dark, burning: f.burning), "\(row.id): judgement")
        }
        #expect(used.isEmpty, "a transcript uses a level without facts: \(used)")
        let parity: Level = try Self.parityLevel()
        #expect(WavefrontWeaverField.judge(parity, parity.startState) == .impossible)
        var both: [String] = []
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            for k in level.sourceCells.indices where Self.moves(level, k) && Self.turns(level, k) {
                both.append(level.id)
            }
        }
        #expect(both == Self.twoControlLevels, "\(both)")
    }

    /// The refusal of settings, nil when they are accepted.
    static func refusal(_ v: [Double]) -> WeaveInputError? {
        do {
            _ = try WeaveInputSettings(moveFraction: v[0], stepTravel: v[1], touchRadius: v[2], highlightGain: v[3])
            return nil
        } catch {
            return error as WeaveInputError
        }
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let s: WeaveInputSettings = WeaveInputSettings.standard
        let standard: [Double] = [0.5, 24, 22, 0.5]
        #expect([s.moveFraction, s.stepTravel, s.touchRadius, s.highlightGain] == standard && !s.increasedContrast)
        #expect(try WeaveInputSettings() == s && WeaveInputSettings.moveFractionRange == 0.25...1)
        let names: [String] = ["moveFraction", "stepTravel", "touchRadius", "highlightGain"]
        let low: [Double] = [0.25, 8, 22, 0]
        let high: [Double] = [1, 64, 44, 1]
        #expect(Self.refusal(low) == nil && Self.refusal(high) == nil, "the ends are in range")
        for field in 0..<4 {
            for value in [low[field] - 0.01, high[field] + 0.01, Double.nan, Double.infinity, -Double.infinity] {
                for others in [false, true] {
                    var values: [Double] = standard
                    values[field] = value
                    // With every later field bad too, the first one is named.
                    if others { for later in 0..<4 where later > field { values[later] = -1 } }
                    let refusal: WeaveInputError? = Self.refusal(values)
                    guard case .setting(let name, let found)? = refusal else {
                        Issue.record("\(names[field]) \(value) was accepted")
                        continue
                    }
                    #expect(name == names[field] && (found == value || (found.isNaN && value.isNaN)), "\(name)")
                    #expect(refusal?.reasonCode == "r3-g18.input")
                }
            }
        }
        try Self.checkSetSettings()
    }

    /// New settings act from the next event on, in a running touch too.
    static func checkSetSettings() throws {
        var rig: Rig = try Rig(try level("ww-021"))
        let from: Vec2 = try rig.ball(0)
        let step: Vec2 = try #require(try drawnSteps(rig, 0)[3])
        try rig.drag(from, [from + step * 0.6], release: false)
        #expect(rig.pending == "s0 -x")
        rig.interaction.setSettings(try WeaveInputSettings(moveFraction: 0.9))
        #expect(rig.pending == "s0 -x" && rig.interaction.settings.moveFraction == 0.9, "until the next event")
        try rig.touch(.moved, from + step * 0.61)
        #expect(rig.pending == "none", "0.61 of a step is under 0.9")
        try rig.touch(.moved, from + step * 0.95)
        #expect(rig.pending == "s0 -x")

        rig = try Rig(try level("ww-001"))
        let dial: Vec2 = try rig.ring(0)
        try rig.drag(dial, [dial + Vec2(14, 0)], release: false)
        #expect(rig.pending == "s0 +1", "14 of 24 points round to one step")
        rig.interaction.setSettings(try WeaveInputSettings(stepTravel: 48))
        try rig.touch(.moved, dial + Vec2(20, 0))
        #expect(rig.pending == "none", "20 of 48 points round to none")
        try rig.touch(.moved, dial + Vec2(26, 0))
        #expect(rig.pending == "s0 +1")

        // A larger touch radius reaches a source the standard one misses.
        let fresh: Rig = try Rig(try level("ww-001"))
        let body: Piece = try #require(fresh.oracle.piece(100))
        let ring: Piece = try #require(fresh.oracle.piece(200))
        let far: Vec2 = try gridPoint(fresh, "a point 24 to 42 from the source") { (p: Vec2, view: View) -> Bool in
            let distance: Double = min(body.screenDistance(p, view), ring.screenDistance(p, view))
            return distance > 24 && distance < 42 && fresh.oracle.name(p, view) == "none"
        }
        rig = fresh
        try rig.tap(far)
        #expect(rig.selection == "none", "beyond 22 points")
        rig.interaction.setSettings(try WeaveInputSettings(touchRadius: 44))
        try rig.tap(far)
        #expect(rig.selection == "source 0", "within 44 points")
    }

    @Test func increasedContrastDrawsAtFullGain() throws {
        for gain in [0, 0.3, 0.5, 1] {
            let plain: WeaveInputSettings = try WeaveInputSettings(highlightGain: gain)
            let strong: WeaveInputSettings = try WeaveInputSettings(highlightGain: gain, increasedContrast: true)
            #expect(plain.drawnGain == gain && strong.drawnGain == 1, "gain \(gain)")
            #expect(strong.highlightGain == gain && strong.increasedContrast && !plain.increasedContrast)
        }
        #expect(WeaveInputSettings.standard.drawnGain == 0.5)
    }

    // MARK: T-R03G1806-023 — moves (US1, SC-R03G1806-001)

    @Test func touchTranscripts() throws {
        let rigs: [String: Rig] = try Self.play("touch", count: 16)
        for id in ["ww-001", "ww-021", "ww-026", "ww-081"] {
            let one: Rig = try #require(rigs[id + "-one"])
            let long: Rig = try #require(rigs[id + "-long"])
            let back: Rig = try #require(rigs[id + "-returned"])
            let other: Rig = try #require(rigs[id + "-different"])
            #expect(one.record == long.record && one.play.moves == 1, "\(id): three steps' length is one step")
            #expect(back.play == Play(level: back.level) && back.feedback.isEmpty, "\(id): returned")
            #expect(other.play.moves == 1 && other.play.state != one.play.state, "\(id): the other step")
        }
        let slid: Rig = try #require(rigs["ww-021-one"])
        #expect(slid.facts.cells == [[2, 2, 0]], "US1-1")
        let turned: Rig = try #require(rigs["ww-001-one"])
        #expect(turned.facts.phases == [10], "US2-1")
    }

    @Test func oppositeViewTranscript() throws {
        let authored: Rig = try Rig(try Self.level("ww-021"))
        let first: Vec2 = try #require(try Self.drawnSteps(authored, 0)[3])
        let rig: Rig = try #require(try Self.play("opposite", count: 1)["opposite"])
        #expect(abs(rig.interaction.orbit.yaw - 0.6 - Double.pi) < 1e-9, "an orbit by pi")
        let turned: Vec2 = try #require(try Self.drawnSteps(rig, 0)[3])
        #expect(first.x * turned.x < 0, "-x is drawn the other way: \(first) \(turned)")
    }

    @Test func interruptedTranscripts() throws {
        try Self.play("interrupted", count: 3)
        // The second finger takes the camera, whichever lifts first; the system's cancelled phase sends nothing.
        let base: Rig = try Rig(try Self.level("ww-021"))
        let from: Vec2 = try base.ball(0)
        let path: [Vec2] = try Self.axisPath(base, 0, from: from, "-x")
        var carried: Rig = base
        try carried.drag(from, path, release: false)
        #expect(carried.pending == "s0 -x" && carried.preview != nil)
        let ends: [Vec2] = [path[4], path[4] + Vec2(0, 150)]
        for first in [1, 2] {
            var rig: Rig = carried
            try rig.touch(.began, path[4] + Vec2(0, 100), id: 2)
            #expect(rig.pending == "none" && rig.preview == nil)
            try rig.touch(.moved, ends[1], id: 2)
            #expect(rig.cameraMoved, "the pinch takes over")
            try rig.touch(.ended, ends[first - 1], id: first)
            try rig.touch(.ended, ends[2 - first], id: 3 - first)
            #expect(rig.sent.isEmpty && rig.selection == "source 0" && rig.feedback.isEmpty && rig.problems.isEmpty)
        }
        for system in [true, false] {
            var rig: Rig = carried
            if system { try rig.settle(rig.interaction.cancel()) } else { try rig.touch(.cancelled, path[4]) }
            #expect(rig.pending == "none" && rig.preview == nil && rig.sent.isEmpty)
            try rig.touch(.moved, from)
            try rig.touch(.ended, from)
            #expect(rig.sent.isEmpty && rig.feedback.isEmpty && !rig.cameraMoved, "the lift after a cancel")
            // The next touch moves again.
            try rig.drag(from, path)
            #expect(rig.sent == ["s0 -x 1"] && rig.problems.isEmpty, "\(rig.sent)")
        }
    }

    @Test func previewIsOneAppliedStep() throws {
        var previews: Int = 0
        for spec in try Self.transcripts("touch") {
            _ = try Self.run(spec) { (rig: Rig) throws -> Void in
                let words: [Substring] = rig.pending.split(separator: " ")
                guard words.count == 2 else {
                    #expect(rig.preview == nil && rig.interaction.drawnState(rig.play).state == rig.play.state)
                    return
                }
                let k: Int = try #require(Int(words[0].dropFirst()))
                let wanted: WeaveState? = Self.applied(rig.level, rig.level.startState, k, String(words[1]))
                #expect(wanted != nil && rig.preview == wanted, "\(spec.name): one step from the play's state")
                #expect(rig.interaction.drawnState(rig.play).state == wanted, "\(spec.name): drawn")
                #expect(rig.play == Play(level: rig.level), "\(spec.name): a preview changes no play")
                previews += 1
            }
        }
        #expect(previews >= 16)
        // A step the rules refuse has a direction and no preview: the rock, the edge, a spent budget.
        let spent: [String] = ["s0 -y 1", "s0 +y 2", "s0 -y 3", "s0 +y 4", "s0 -y 5", "s0 +y 6"]
        let refused: [(id: String, setup: [String], step: String)] = [
            ("ww-021", ["s0 -x 1", "s0 -x 2"], "-x"), ("ww-021", [], "+y"), ("ww-026", spent, "-y"),
        ]
        for (id, setup, step) in refused {
            var rig: Rig = try Rig(try Self.level(id), setup: setup)
            let from: Vec2 = try rig.ball(0)
            try rig.drag(from, try Self.axisPath(rig, 0, from: from, step), release: false)
            #expect(rig.pending == "s0 " + step && rig.preview == nil, "\(id) \(step): \(rig.pending)")
            #expect(rig.interaction.drawnState(rig.play).state == rig.play.state, "\(id) \(step): the play is drawn")
        }
        // A preview that solves changes no outcome, and is nil for any other play and after the release.
        var rig: Rig = try Rig(try Self.level("ww-001"))
        let from: Vec2 = try rig.ring(0)
        try rig.drag(from, Self.linePath(from, Vec2(-24, 0)), release: false)
        let shown: WeaveState = try #require(rig.preview)
        #expect(Facts(rig.level, shown).dark.isEmpty && rig.play.outcome == .open, "bright, not solved")
        let others: [(String, Play)] = [
            ("moved", try Self.played(rig.level, ["s0 +1 1"])), ("checked", try Self.played(rig.level, ["commit 1"])),
            ("ended", try Self.played(rig.level, ["s0 -1 1", "commit 2"])),
            ("another level", Play(level: try Self.level("ww-002"))),
        ]
        for (name, play) in others { #expect(rig.interaction.previewState(play) == nil, "\(name)") }
        #expect(rig.preview == shown)
        try rig.touch(.ended, from + Vec2(-24, 0))
        #expect(rig.preview == nil && rig.pending == "none" && rig.play.state == shown && rig.play.outcome == .open)
    }

    /// Drags in 24 directions and three lengths from source `k` against the own angle rule. Returns the axes met.
    static func checkDirections(_ base: Rig, _ k: Int) throws -> Set<String> {
        let from: Vec2 = try base.ball(k)
        let steps: [Int: Vec2] = try drawnSteps(base, k)
        var met: Set<String> = []
        for n in 0..<24 {
            let angle: Double = (Double(n) + 0.37) * Double.pi / 12
            for length in [12.0, 25, 90] {
                let d: Vec2 = Vec2(cos(angle), sin(angle)) * length
                var rig: Rig = base
                try rig.drag(from, [from + d], release: false)
                var wanted: String = "none"
                if let axis = wantedAxis(d, steps) {
                    wanted = "s\(k) " + axisNames[axis]
                    met.insert(axisNames[axis])
                }
                #expect(rig.pending == wanted, "\(base.level.id) \(angle) \(length): \(rig.pending), not \(wanted)")
                #expect(!rig.cameraMoved && rig.selection == "source \(k)")
            }
        }
        return met
    }

    @Test func layerDragNeedsLayers() throws {
        var rig: Rig = try Rig(try Self.level("ww-061"))
        let from: Vec2 = try rig.ball(0)
        try rig.drag(from, try Self.axisPath(rig, 0, from: from, "-z"))
        #expect(rig.sent == ["s0 -z 1"] && rig.facts.cells == [[3, 1, 0]] && rig.refusals.isEmpty, "\(rig.sent)")
        var flat: Int = 0
        for entry in try Self.entries.get() where entry.level.size[2] == 1 {
            flat += 1
            let level: Level = entry.level
            let one: Rig = try Rig(level)
            for k in level.sourceCells.indices {
                let found: [WeaveDrawnStep] = WeaveStepChooser.candidates(
                    source: k, state: one.snapshot.state, level: level, viewport: one.viewport,
                    camera: one.interaction.camera)
                let steps: [Int: Vec2] = try Self.drawnSteps(one, k)
                #expect(found.map(\.axis.rawValue) == steps.keys.sorted(), "\(level.id) \(k): candidates")
                for step in found {
                    #expect(step.axis != .plusZ && step.axis != .minusZ, "\(level.id): no layer to change")
                    let own: Vec2 = try #require(steps[step.axis.rawValue])
                    #expect((step.step - own).length < 1e-6, "\(level.id) \(k) \(step.axis): drawn step")
                }
            }
        }
        #expect(flat == 60)
        // Every direction of the finger means the axis of the own angle rule.
        #expect(try Self.checkDirections(try Rig(try Self.level("ww-021")), 0) == ["+x", "-x", "+y", "-y"])
        let two: Rig = try Rig(try Self.level("ww-061"))
        #expect(try Self.checkDirections(two, 0) == Set(Self.axisNames))
        try Self.checkShortStep(two)
    }

    /// Turned until an axis points at the eye, its step is left out of the drag and the key still sends it.
    static func checkShortStep(_ base: Rig) throws {
        // Looking along a row of ww-061 from about the source's own height.
        for turn in 0..<4 {
            for pitch in stride(from: -0.3, through: 0.3, by: 0.05) {
                var rig: Rig = base
                let yaw: Double = Double(turn - 1) * Double.pi / 2
                let by: Vec2 = Vec2((yaw - rig.interaction.orbit.yaw) / perPoint,
                                    (rig.interaction.orbit.pitch - pitch) / perPoint)
                try rig.orbit(from: try emptyPoint(rig), by: by)
                rig.cameraMoved = false
                let steps: [Int: Vec2] = try drawnSteps(rig, 0)
                guard steps.count < 6, rig.seen(100) != nil else { continue }
                let missing: Int = try #require((0..<6).first { (a: Int) -> Bool in steps[a] == nil })
                #expect(try !checkDirections(rig, 0).contains(axisNames[missing]))
                // Seen along x from the source's height, -x is drawn exactly along +z: the tie goes to the lower axis.
                let up: Vec2 = try #require(steps[2])
                #expect(abs(try #require(steps[3]).cross(up)) < 1e-9 && up.y < 0, "-x and +z on one line")
                var tied: Rig = rig
                try tied.drag(try rig.ball(0), [try rig.ball(0) + Vec2(0, -40)], release: false)
                #expect(tied.pending == "s0 +z", "a tie: \(tied.pending)")
                try rig.select(0)
                try rig.key(try stepCommand(axisNames[missing]))
                #expect(rig.sent == ["s0 " + axisNames[missing] + " 1"], "the key offers it: \(rig.sent)")
                return
            }
        }
        throw FixtureError.missing("a view along an axis")
    }

    /// One input that comes while a finger is down.
    enum Input {
        case key(WeaveKeyCommand)
        case element(ControlAction, Int)
    }

    static let inputs: [Input] = [
        .key(.nextSource), .key(.previousSource), .key(.nextMark), .key(.previousMark), .key(.move(.minusX)),
        .key(.move(.plusZ)), .key(.turn(direction: 1)), .key(.clearSelection), .key(.undo), .key(.redo),
        .key(.restart), .key(.check), .key(.resetView), .element(.activate, 400), .element(.activate, 100),
        .element(.increment, 100), .element(.named("Move left"), 100), .element(.named("Undo"), 400),
        .element(.named("Check"), 100), .element(.resetView, -1),
    ]

    static func give(_ input: Input, to rig: inout Rig) throws {
        switch input {
        case .key(let command): try rig.key(command)
        case .element(let action, let id): try rig.adjust(action, id)
        }
    }

    /// The two-control level after a step, an undone step and an orbit: every command has something to do.
    static func busyRig() throws -> Rig {
        var rig: Rig = try Rig(try level("ww-026"), setup: ["s0 -y 1", "s0 +1 2", "undo 3"])
        try rig.orbit(from: try emptyPoint(rig), by: Vec2(60, 0))
        #expect(rig.play.canUndo && rig.play.canRedo && rig.interaction.orbit.isMoved)
        rig.cameraMoved = false
        return rig
    }

    @Test func commandDuringAPressSilencesTheTouch() throws {
        let base: Rig = try Self.busyRig()
        let ball: Vec2 = try base.ball(0)
        let mark: Vec2 = try Self.gridPoint(base, "a mark") { (p: Vec2, view: View) -> Bool in
            base.oracle.name(p, view).hasPrefix("target")
        }
        let carry: [Vec2] = try Self.axisPath(base, 0, from: ball, "-y")
        for (index, input) in Self.inputs.enumerated() {
            for (name, from) in [("carry", ball), ("press", ball), ("mark", mark)] {
                let tag: String = "\(name) \(index) \(input)"
                // The same command with the same selection and no finger down is all that may happen.
                var plain: Rig = base
                var rig: Rig = base
                try rig.touch(.began, from, gap: 1)
                if name == "carry" {
                    plain.interaction.selection = .source(0)
                    for p in carry { try rig.touch(.moved, p) }
                    #expect(rig.pending == "s0 -y" && rig.preview != nil, "\(tag): a step is pending")
                }
                try Self.give(input, to: &plain)
                try Self.give(input, to: &rig)
                #expect(rig.record == plain.record, "\(tag): the command")
                #expect(rig.pending == "none" && rig.preview == nil, "\(tag): the step is discarded")
                for (lift, end) in [("lift", from), ("drag", from + Vec2(60, 40))] {
                    var rest: Rig = rig
                    if lift == "drag" { for p in Self.linePath(from, Vec2(60, 40)) { try rest.touch(.moved, p) } }
                    #expect(rest.pending == "none", "\(tag) \(lift)")
                    try rest.touch(.ended, end)
                    #expect(rest.record == plain.record, "\(tag) \(lift): \(rest.sent) \(rest.selection)")
                    #expect(rest.problems.isEmpty && rest.interaction.highlight == plain.interaction.highlight)
                }
            }
        }
        try Self.checkCameraGoesOn(base)
    }

    /// A finger that moves the camera or rests on a rock or on nothing goes on moving the camera after a command.
    static func checkCameraGoesOn(_ base: Rig) throws {
        let empty: Vec2 = try emptyPoint(base)
        let rock: Vec2 = try #require(base.oracle.touchPoint(900, from: empty, base.view()), "a visible rock")
        for from in [empty, rock] {
            for input in inputs {
                for moving in [true, false] {
                    var rig: Rig = base
                    try rig.touch(.began, from, gap: 1)
                    if moving { try rig.touch(.moved, from + Vec2(20, 0)) }
                    try give(input, to: &rig)
                    let sent: [String] = rig.sent
                    let selected: String = rig.selection
                    let before: Double = rig.interaction.orbit.yaw
                    try rig.touch(.moved, from + Vec2(50, 0))
                    let turned: Double = rig.interaction.orbit.yaw - before
                    #expect(abs(turned - (moving ? 30 : 50) * perPoint) < 1e-9, "\(input): turned \(turned)")
                    try rig.touch(.ended, from + Vec2(50, 0))
                    #expect(rig.sent == sent && rig.selection == selected && rig.problems.isEmpty, "\(input)")
                }
            }
        }
    }

    @Test func changedPlayEndsTheCarry() throws {
        let level: Level = try Self.level("ww-021")
        let base: Rig = try Rig(level)
        let from: Vec2 = try base.ball(0)
        let path: [Vec2] = try Self.axisPath(base, 0, from: from, "-x")
        let changes: [(name: String, play: [String], ends: Bool)] = [
            ("state and steps", ["s0 -y 1"], true), ("steps", ["s0 -y 1", "s0 +y 2"], true),
            ("outcome", ["commit 1"], true), ("a tick only", ["s0 -y 1", "undo 2"], false),
        ]
        for (name, actions, ends) in changes {
            let changed: Play = try Self.played(level, actions)
            for carrying in [true, false] {
                let tag: String = "\(name), \(carrying ? "carry" : "press")"
                var rig: Rig = base
                try rig.touch(.began, from, gap: 1)
                if carrying { for p in path { try rig.touch(.moved, p) } }
                rig.play = changed
                rig.tick = 9
                #expect((rig.preview == nil) == (ends || !carrying), "\(tag): preview")
                var next: Rig = rig
                if carrying { try next.touch(.moved, path[4] + Vec2(1, 0)) }
                #expect(next.pending == (carrying && !ends ? "s0 -x" : "none"), "\(tag): the next event ends it")
                for start in [rig, next] {
                    var last: Rig = start
                    try last.touch(.ended, carrying ? path[4] : from)
                    #expect(last.sent == (carrying && !ends ? ["s0 -x 9"] : []), "\(tag): \(last.sent)")
                    if ends {
                        #expect(last.selection == (carrying ? "source 0" : "none") && last.feedback.isEmpty, "\(tag)")
                        #expect(last.play == changed && last.pending == "none", "\(tag)")
                    } else if !carrying {
                        #expect(last.selection == "source 0" && last.spoken.count == 1, "\(tag): still a tap")
                    }
                    #expect(!last.cameraMoved && last.problems.isEmpty, "\(tag)")
                }
            }
            // A camera drag goes on.
            var camera: Rig = base
            let empty: Vec2 = try Self.emptyPoint(base)
            try camera.touch(.began, empty, gap: 1)
            try camera.touch(.moved, empty + Vec2(20, 0))
            camera.play = changed
            try camera.touch(.moved, empty + Vec2(50, 0))
            let turned: Double = camera.interaction.orbit.yaw - 0.6
            #expect(abs(turned - 50 * Self.perPoint) < 1e-9, "\(name): the drag goes on")
        }
    }

    @Test func changedViewSizeEndsTheCarry() throws {
        let level: Level = try Self.level("ww-021")
        let base: Rig = try Rig(level)
        let from: Vec2 = try base.ball(0)
        let path: [Vec2] = try Self.axisPath(base, 0, from: from, "-x")
        for carrying in [true, false] {
            var rig: Rig = base
            try rig.touch(.began, from, gap: 1)
            if carrying { for p in path { try rig.touch(.moved, p) } }
            rig.viewport = Self.wide
            let distance: Double = rig.interaction.orbit.distance
            var end: Vec2 = from
            if carrying {
                end = path[4] + Vec2(3, 0)
                try rig.touch(.moved, end)
                #expect(rig.pending == "none" && rig.preview == nil)
            }
            #expect(rig.interaction.orbit.distance == distance, "not framed with a finger down")
            try rig.touch(.ended, end)
            #expect(rig.sent.isEmpty && rig.feedback.isEmpty && rig.refusals.isEmpty && !rig.cameraMoved)
            #expect(rig.selection == (carrying ? "source 0" : "none"), "the selection stays")
            // The next touch-down, or `reframe`, frames the new size: the first view of a wide screen.
            let fresh: Rig = try Rig(level, viewport: Self.wide)
            var framed: Rig = rig
            framed.interaction.reframe(viewport: Self.wide)
            #expect(framed.interaction.camera == fresh.interaction.camera, "reframe")
            let there: Vec2 = try fresh.ball(0)
            try rig.drag(there, try Self.axisPath(fresh, 0, from: there, "-x"))
            #expect(rig.interaction.camera == fresh.interaction.camera && rig.sent == ["s0 -x 1"], "\(rig.sent)")
        }
        // A camera drag survives the change.
        var camera: Rig = base
        let empty: Vec2 = try Self.emptyPoint(base)
        try camera.touch(.began, empty, gap: 1)
        try camera.touch(.moved, empty + Vec2(20, 0))
        camera.viewport = Self.wide
        try camera.touch(.moved, empty + Vec2(50, 0))
        #expect(abs(camera.interaction.orbit.yaw - 0.6 - 50 * Self.perPoint) < 1e-9)
    }

    @Test func resetViewDuringACarryEndsIt() throws {
        for (id, step) in [("ww-021", "-x"), ("ww-001", "-1")] {
            var rig: Rig = try Rig(try Self.level(id))
            let authored: OrbitCamera = rig.interaction.camera
            try rig.orbit(from: try Self.emptyPoint(rig), by: Vec2(60, 30))
            #expect(rig.interaction.camera != authored)
            let slides: Bool = id == "ww-021"
            for element in [false, true] {
                var one: Rig = rig
                let from: Vec2 = slides ? try one.ball(0) : try one.ring(0)
                var path: [Vec2] = Self.linePath(from, Vec2(-24, 0))
                if slides { path = try Self.axisPath(one, 0, from: from, step) }
                try one.drag(from, path, release: false)
                #expect(one.pending == "s0 " + step)
                let output: Output = element ? try one.adjust(.resetView, -1) : try one.key(.resetView)
                #expect(output.cameraChanged && output.actions.isEmpty && one.interaction.camera == authored)
                #expect(one.pending == "none" && one.preview == nil && one.selection == "source 0")
                try one.touch(.moved, from + Vec2(5, 5))
                try one.touch(.ended, from + Vec2(5, 5))
                #expect(one.sent.isEmpty && one.feedback.isEmpty && one.interaction.camera == authored, "\(id)")
            }
        }
    }

    @Test func touchUsesTheDrawnSnapshot() throws {
        // The play is a step ahead of the picture: s0 is drawn at (3, 2, 0) and stands at (2, 2, 0).
        let old: Rig = try Rig(try Self.level("ww-021"))
        let new: Rig = try Rig(old.level, setup: ["s0 -x 1"])
        let from: Vec2 = try old.ball(0)
        #expect(new.oracle.name(from, new.view()) != "source 0", "only the drawn source is there")
        var rig: Rig = old
        rig.play = new.play
        rig.tick = 2
        var tapped: Rig = rig
        try tapped.tap(from)
        #expect(tapped.selection == "source 0" && tapped.spoken == [Words.reading(new.facts, "source 0")])
        #expect(tapped.spoken.first?.contains("(2, 2, 0)") == true, "read from the play: \(tapped.spoken)")
        // Along the drawn step of the drawn cell; the preview and the texts start from the play.
        let path: [Vec2] = try Self.axisPath(old, 0, from: from, "-x")
        try rig.drag(from, path, release: false)
        #expect(rig.pending == "s0 -x" && rig.preview == Self.applied(rig.level, new.play.state, 0, "-x"))
        try rig.touch(.ended, path[4])
        #expect(rig.sent == ["s0 -x 2"] && rig.facts.cells == [[1, 2, 0]])
        #expect(rig.spoken == [Words.reading(rig.facts, "source 0"), Words.board(rig.facts)])
        // The other way round: the picture is ahead.
        rig = new
        rig.play = old.play
        try rig.tap(from)
        #expect(rig.selection != "source 0", "the drawn picture has no source there")

        // The steps are those of the drawn cell: directions that mean another axis at the play's cell.
        let far: Rig = try Rig(old.level, setup: ["s0 -y 1", "s0 -y 2"])
        let ways: [Int: Vec2] = try Self.drawnSteps(old, 0)
        let others: [Int: Vec2] = try Self.drawnSteps(far, 0)
        var told: Int = 0
        for n in 0..<720 {
            let angle: Double = Double(n) * Double.pi / 360
            let d: Vec2 = Vec2(cos(angle), sin(angle)) * 60
            guard let wanted = Self.wantedAxis(d, ways), wanted != Self.wantedAxis(d, others) else { continue }
            var one: Rig = old
            one.play = far.play
            try one.drag(from, [from + d], release: false)
            #expect(one.pending == "s0 " + Self.axisNames[wanted], "\(angle): \(one.pending)")
            told += 1
        }
        #expect(told > 0, "a direction tells the two cells apart")

        // The ring is the one of the drawn cell.
        let ring: Rig = try Rig(try Self.level("ww-026"), viewport: Self.tablet)
        let place: Vec2 = try ring.ring(0)
        #expect((place - (try ring.centre(0))).length >= Self.touchRadius, "a ring in reach")
        for amount in [24.0, -24] {
            var turned: Rig = ring
            turned.play = try Self.played(ring.level, ["s0 -y 1", "s0 -y 2"])
            turned.tick = 3
            try turned.drag(place, try Self.ringPath(ring, 0, from: place, amount))
            #expect(turned.sent == ["s0 \(amount > 0 ? "+1" : "-1") 3"], "\(turned.sent)")
        }
    }

    @Test func nonFiniteEventsChangeNothing() throws {
        let base: Rig = try Rig(try Self.level("ww-021"))
        let from: Vec2 = try base.ball(0)
        let path: [Vec2] = try Self.axisPath(base, 0, from: from, "-x")
        var press: Rig = base
        try press.touch(.began, from, gap: 1)
        var carry: Rig = press
        for p in path { try carry.touch(.moved, p) }
        let bad: [(Vec2, Double)] = [
            (Vec2(Double.nan, 10), 0), (Vec2(10, Double.infinity), 0), (from, Double.nan), (from, Double.infinity),
        ]
        for (name, rig) in [("idle", base), ("press", press), ("carry", carry)] {
            for phase in [PointerPhase.began, .moved, .ended, .cancelled] {
                for (location, time) in bad {
                    var one: Rig = rig
                    let event: PointerEvent = PointerEvent(id: 1, phase: phase, location: location,
                                                           timestamp: time.isFinite ? one.clock + 0.01 : time)
                    let output: Output = one.interaction.handle(event, viewport: one.viewport, snapshot: one.snapshot,
                                                                play: one.play, tick: one.tick)
                    let still: Output = Output(selection: rig.interaction.selection, pending: rig.interaction.pending)
                    #expect(output == still && one.record == rig.record, "\(name) \(phase)")
                    // The touch goes on as if the event had not come.
                    if name == "carry" {
                        try one.touch(.ended, path[4])
                        #expect(one.sent == ["s0 -x 1"], "\(phase)")
                    }
                    if name == "press" {
                        try one.touch(.ended, from)
                        #expect(one.selection == "source 0", "\(phase)")
                    }
                }
            }
            var ticking: WavefrontWeaverInteraction = rig.interaction
            #expect(ticking.time(now: Double.nan).actions.isEmpty && ticking.pending == rig.interaction.pending)
        }
    }

    @Test func anotherLevelMakesTheTouchInert() throws {
        let base: Rig = try Rig(try Self.level("ww-021"))
        let next: Rig = try Rig(try Self.level("ww-026"))
        let from: Vec2 = try base.ball(0)
        let path: [Vec2] = try Self.axisPath(base, 0, from: from, "-x")
        for other in ["both", "snapshot", "play"] {
            for start in ["idle", "press", "carry"] {
                let tag: String = "\(other) \(start)"
                var rig: Rig = base
                try rig.select(0)
                if start != "idle" { try rig.touch(.began, from, gap: 1) }
                if start == "carry" { for p in path { try rig.touch(.moved, p) } }
                let foreign: WeaveDrawnState = rig.interaction.drawnState(next.play)
                #expect(foreign == WeaveDrawnState(levelFingerprint: next.level.fingerprint, state: next.play.state),
                        "\(tag): another level is drawn without a highlight")
                let snapshot: Snapshot = other == "play" ? base.snapshot : next.snapshot
                let play: Play = other == "snapshot" ? base.play : next.play
                var events: [(PointerPhase, Vec2)] = start == "idle" ? [(.began, from)] : []
                if start != "press" { for p in path { events.append((.moved, p)) } }
                events.append((.ended, start == "press" ? from : path[4]))
                for (phase, p) in events {
                    rig.clock += Self.moveGap
                    let event: PointerEvent = PointerEvent(id: 1, phase: phase, location: p, timestamp: rig.clock)
                    let output: Output = rig.interaction.handle(event, viewport: rig.viewport, snapshot: snapshot,
                                                                play: play, tick: 1)
                    #expect(output.actions.isEmpty && output.feedback.isEmpty, "\(tag): \(phase)")
                    #expect(output.selection == nil && output.pending == nil, "\(tag): cleared")
                    #expect(rig.interaction.previewState(play) == nil && rig.interaction.highlight == nil, "\(tag)")
                }
                // The own level is played again after that.
                try rig.key(.resetView)
                try rig.drag(from, path)
                #expect(rig.sent == ["s0 -x 1"] && rig.problems.isEmpty, "\(tag): \(rig.sent)")
            }
        }
    }

    // MARK: T-R03G1806-027 — turns (US2, SC-R03G1806-001)

    @Test func ringTranscripts() throws {
        let rigs: [String: Rig] = try Self.play("ring", count: 2)
        #expect(rigs["ring-plus"]?.facts.phases == [0] && rigs["ring-minus"]?.facts.phases == [10])
        // From places all round the ring, clockwise from above is +1, although screen x goes both ways.
        let base: Rig = try Rig(try Self.level("ww-001"), viewport: Self.tablet)
        let view: View = base.view()
        let centre: Vec2 = try base.centre(0)
        let middle: Vec3 = Self.centre(base.level, [0, 0, 0])
        var against: Int = 0
        var swept: Int = 0
        for n in 0..<24 {
            let angle: Double = Double(n) * Double.pi / 12
            let from: Vec2 = try #require(view.screen(middle + Vec3(cos(angle), 0, sin(angle)) * 0.31))
            guard (from - centre).length >= Self.touchRadius + 1, base.oracle.name(from, view) == "source 0" else {
                continue
            }
            for amount in [24.0, -24] {
                let path: [Vec2] = try Self.ringPath(base, 0, from: from, amount)
                let outside: Bool = path.allSatisfy { (p: Vec2) -> Bool in (p - centre).length >= Self.touchRadius }
                guard outside else { continue }
                var rig: Rig = base
                try rig.drag(from, path)
                #expect(rig.sent == ["s0 \(amount > 0 ? "+1" : "-1") 1"], "\(n) \(amount): \(rig.sent)")
                #expect(!rig.cameraMoved && rig.problems.isEmpty)
                swept += 1
                if (path[path.count - 1].x - from.x) * amount < -12 * 24 { against += 1 }
            }
        }
        print("PROBE ring sweeps \(swept), against screen x \(against)")
        #expect(swept >= 8 && against >= 2)
    }

    @Test func turnWrapsBetweenElevenAndZero() throws {
        let cases: [(setup: [String], amount: Double, step: String, phase: Int)] = [
            ([], 24, "+1", 0), (["s0 +1 1"], -24, "-1", 11),
        ]
        for (setup, amount, step, wanted) in cases {
            var rig: Rig = try Rig(try Self.level("ww-001"), setup: setup)
            let from: Vec2 = try rig.ring(0)
            try rig.drag(from, Self.linePath(from, Vec2(amount, 0)), release: false)
            #expect(rig.pending == "s0 " + step && rig.preview?.phases == [wanted], "the preview shows \(wanted)")
            try rig.touch(.ended, from + Vec2(amount, 0))
            #expect(rig.facts.phases == [wanted] && rig.play.moves == setup.count + 1, "the play shows \(wanted)")
        }
    }

    @Test func ballAndRingOfTheTwoControlSources() throws {
        for id in Self.twoControlLevels {
            let base: Rig = try Rig(try Self.level(id))
            for k in base.level.sourceCells.indices {
                guard Self.moves(base.level, k) && Self.turns(base.level, k) else { continue }
                let ball: Vec2 = try base.ball(k)
                for axis in ["+x", "-x", "+y", "-y"] {
                    var rig: Rig = base
                    try rig.drag(ball, try Self.axisPath(base, k, from: ball, axis))
                    #expect(rig.sent == ["s\(k) \(axis) 1"], "\(id) ball \(k): \(rig.sent)")
                }
                // The ring or the hand turns, at every fourth visible triangle.
                let view: View = base.view()
                let dial: Piece = try #require(base.oracle.piece(200 + k))
                var touched: Int = 0
                for t in stride(from: 0, to: dial.corners.count, by: 12) where touched < 12 {
                    let place: Vec3 = (dial.corners[t] + dial.corners[t + 1] + dial.corners[t + 2]) / 3
                    guard let p = view.screen(place), let hit = base.oracle.surface(p, view),
                          hit.piece.id == 200 + k else { continue }
                    var rig: Rig = base
                    let right: Bool = touched % 2 == 0
                    try rig.drag(p, Self.linePath(p, Vec2(right ? 24 : -24, 0), count: 2))
                    #expect(rig.sent == ["s\(k) \(right ? "+1" : "-1") 1"], "\(id) ring \(k): \(rig.sent)")
                    touched += 1
                }
                #expect(touched >= 6, "\(id): \(touched) places on the ring")
            }
        }
    }

    @Test func oneFreeControlAnswersEveryDrag() throws {
        var moved: Int = 0
        var turned: Int = 0
        for id in ["ww-001", "ww-021", "ww-061", "ww-062", "ww-081"] {
            let base: Rig = try Rig(try Self.level(id))
            for k in base.level.sourceCells.indices where Self.moves(base.level, k) != Self.turns(base.level, k) {
                for piece in [100 + k, 200 + k] {
                    guard let p = base.seen(piece) else { continue }
                    var rig: Rig = base
                    if Self.moves(base.level, k) {
                        try rig.drag(p, try Self.axisPath(base, k, from: p, "+y"))
                        #expect(rig.sent == ["s\(k) +y 1"], "\(id) \(piece): \(rig.sent)")
                        moved += 1
                    } else {
                        try rig.drag(p, Self.linePath(p, Vec2(24, 0)))
                        #expect(rig.sent == ["s\(k) +1 1"], "\(id) \(piece): \(rig.sent)")
                        turned += 1
                    }
                    #expect(!rig.cameraMoved && rig.problems.isEmpty, "\(id) \(piece)")
                }
            }
        }
        print("PROBE one-control parts moved \(moved) turned \(turned)")
        #expect(moved >= 6 && turned >= 4, "both parts of the sources answer")
    }

    @Test func ringOrScreenIsDecidedOnce() throws {
        let base: Rig = try Rig(try Self.level("ww-001"), viewport: Self.tablet)
        let centre: Vec2 = try base.centre(0)
        let view: View = base.view()
        let middle: Vec3 = Self.centre(base.level, [0, 0, 0])
        // The front of the ring: clockwise from above runs to the left there, so right is -1 on the ring.
        let toEye: Vec3 = view.camera.eye - middle
        let flat: Vec3 = Vec3(toEye.x, 0, toEye.z).normalized
        // Down within the touch radius: screen x for the whole gesture, also when the finger leaves the radius.
        let down: Vec2 = try #require(view.screen(middle + flat * 0.30))
        #expect(down.y > centre.y && (down - centre).length < Self.touchRadius, "\(down) \(centre)")
        #expect(base.oracle.name(down, view) == "source 0")
        var rig: Rig = base
        try rig.drag(down, [down + Vec2(0, 14), down + Vec2(12, 24), down + Vec2(24, 24)], release: false)
        #expect(rig.pending == "s0 +1", "inside it: screen x")
        try rig.touch(.moved, down + Vec2(-24, 24))
        #expect(rig.pending == "s0 -1", "screen x counts from the touch-down")
        // Down at the side of the ring, outside the radius: round the front the way the ring goes.
        let side: Vec2 = try #require(view.screen(middle + Vec3(flat.z, 0, -flat.x) * 0.31))
        #expect((side - centre).length > Self.touchRadius + 2 && base.oracle.name(side, view) == "source 0")
        let right: Bool = side.x > centre.x
        let front: Vec2 = centre + Vec2(0, 30)
        rig = base
        // Below the centre a move to the left is clockwise: +1, although x falls.
        try rig.drag(side, [front + Vec2(10, 0), front - Vec2(10, 0), front - Vec2(24, 0)], release: false)
        #expect(right && rig.pending == "s0 +1", "outside it: the ring")
        // Through the middle: a move that ends within the touch radius adds nothing.
        rig = base
        let inner: [Vec2] = [centre + Vec2(-9, 10), centre + Vec2(9, 10), centre + Vec2(-9, -10),
                             centre + Vec2(15, 10), centre + Vec2(-15, 10)]
        try rig.drag(side, inner, release: false)
        #expect(rig.pending == "none", "inside the radius nothing counts")
        try rig.touch(.ended, inner[4])
        #expect(rig.sent.isEmpty && rig.selection == "source 0" && !rig.cameraMoved)
        // On the phone no ring reaches 22 points: right is +1 on the front too.
        rig = try Rig(try Self.level("ww-001"))
        let near: Vec2 = try #require(rig.view().screen(middle + flat * 0.3))
        try rig.drag(near, Self.linePath(near, Vec2(24, 0)))
        #expect(rig.sent == ["s0 +1 1"], "\(rig.sent)")
    }

    @Test func returnedSweepSendsNothing() throws {
        for size in [Self.phone, Self.tablet] {
            let base: Rig = try Rig(try Self.level("ww-001"), viewport: size)
            let from: Vec2 = try base.ring(0)
            let ring: Bool = size == Self.tablet
            for amount in [30.0, -30] {
                var out: [Vec2] = Self.linePath(from, Vec2(amount, 0))
                // On past the start the other turn is meant.
                var other: [Vec2] = Self.linePath(from, Vec2(-amount, 0))
                if ring {
                    out = try Self.ringPath(base, 0, from: from, amount)
                    other = try Self.ringPath(base, 0, from: from, -amount)
                }
                let back: [Vec2] = Array(out.dropLast().reversed()) + [from]
                var rig: Rig = base
                try rig.drag(from, out, release: false)
                #expect(rig.pending == "s0 \(amount > 0 ? "+1" : "-1")")
                for p in back { try rig.touch(.moved, p) }
                #expect(rig.pending == "none" && rig.preview == nil, "back at the start")
                var past: Rig = rig
                try rig.touch(.ended, from)
                #expect(rig.sent.isEmpty && rig.feedback.isEmpty && rig.play == base.play)
                #expect(rig.selection == "source 0")
                for p in other { try past.touch(.moved, p) }
                try past.touch(.ended, from)
                #expect(past.sent == ["s0 \(amount > 0 ? "-1" : "+1") 1"], "\(past.sent)")
            }
        }
    }

    @Test func fixedSourceGivesItsCueOnce() throws {
        try Self.play("blocked", count: 1)
        var fixed: Int = 0
        var hidden: [String] = []
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            for k in level.sourceCells.indices where !Self.moves(level, k) && !Self.turns(level, k) {
                fixed += 1
                let base: Rig = try Rig(level)
                guard let p = base.seen(100 + k) ?? base.seen(200 + k) else {
                    hidden.append("\(level.id) \(k)")
                    continue
                }
                var rig: Rig = base
                for gesture in 1...2 {
                    try rig.drag(p, [p + Vec2(20, 0), p + Vec2(60, 40), p, p + Vec2(-60, 0), p + Vec2(0, 80)])
                    #expect(rig.cues == Array(repeating: "lockSource", count: gesture), "\(level.id) \(k): once")
                    #expect(rig.spoken == Array(repeating: Words.fixed(k), count: gesture), "\(level.id) \(k)")
                }
                #expect(rig.feedback.first == .cue(.lockSource), "the cue comes first")
                #expect(rig.sent.isEmpty && !rig.cameraMoved && rig.selection == "source \(k)", "\(level.id) \(k)")
                #expect(rig.problems.isEmpty && rig.play == base.play && Map.fixedText(k) == Words.fixed(k))
                // A tap reads it and gives no cue.
                var tapped: Rig = base
                try tapped.tap(p)
                #expect(tapped.spoken == [Words.reading(base.facts, "source \(k)")] && tapped.cues.isEmpty)
            }
        }
        print("PROBE fixed sources \(fixed) hidden \(hidden)")
        #expect(fixed == 18 && hidden.count <= 2, "\(fixed) \(hidden)")
    }

    // MARK: T-R03G1806-030 — the camera, the selection and the readings (US3, SC-R03G1806-002)

    @Test func cameraTranscripts() throws {
        for (name, rig) in try Self.play("camera", count: 6) {
            // The limits hold at every event and the rates are π ÷ 600 rad per point and 1 ÷ scale: `Rig.problems`.
            #expect(rig.play == Play(level: rig.level) && rig.feedback.isEmpty, "\(name)")
            if name.hasSuffix("orbit") {
                let ends: Set<String> = ["pitch low", "pitch high", "yaw low", "yaw high"]
                #expect(ends.isSubset(of: rig.reached), "\(name): \(rig.reached)")
            } else if name.hasSuffix("pinch") {
                #expect(rig.reached == ["distance low", "distance high"], "\(name): \(rig.reached)")
            } else {
                let authored: OrbitCamera = try Rig(rig.level).interaction.camera
                #expect(rig.interaction.camera == authored && !rig.interaction.orbit.isMoved, "\(name): exact")
            }
        }
        // The first view is the compiler's still camera where nothing is adapted; "Reset view" returns it exactly.
        var rig: Rig = try Rig(try Self.level("ww-081"), viewport: Self.wide)
        let still: OrbitCamera = WavefrontWeaverSceneCompiler.camera(rig.snapshot)
        let first: OrbitCamera = rig.interaction.camera
        #expect(first.target == still.target && first.distance == still.distance && first.fovY == still.fovY)
        #expect(first.yaw == still.yaw && first.pitch == still.pitch && first.yaw == 0.6 && first.pitch == 0.35)
        try rig.orbit(from: try Self.emptyPoint(rig), by: Vec2(90, 40))
        #expect(rig.interaction.camera != first)
        #expect(try rig.key(.resetView).cameraChanged && rig.interaction.camera == first)
        #expect(try !rig.key(.resetView).cameraChanged, "nothing to return from")
    }

    @Test func dragFromRockShellMarkOrNothingOrbits() throws {
        // ww-081 with a selection that a drag must keep.
        var base: Rig = try Rig(try Self.level("ww-081"))
        try base.select(1)
        let view: View = base.view()
        let oracle: Oracle = base.oracle
        let rock: Vec2 = try #require(oracle.touchPoint(900, from: Vec2(195, 422), view), "a rock")
        let shell: Vec2 = try Self.gridPoint(base, "a shell alone") { (p: Vec2, view: View) -> Bool in
            oracle.name(p, view) == "none" && oracle.before(p, 1e6, view).contains("shell")
        }
        let bed: Vec2 = try Self.gridPoint(base, "the bed alone") { (p: Vec2, view: View) -> Bool in
            oracle.name(p, view) == "none" && oracle.before(p, 1e6, view) == ["bed"]
        }
        let outside: Vec2 = try Self.gridPoint(base, "nothing at all") { (p: Vec2, view: View) -> Bool in
            oracle.name(p, view) == "none" && oracle.before(p, 1e6, view).isEmpty
        }
        let target: Vec2 = try #require(base.seen(400) ?? base.seen(401), "a target ring")
        let frame: Vec2 = try #require(base.seen(500) ?? base.seen(501) ?? base.seen(502), "a forbidden frame")
        let starts: [(String, Vec2)] = [
            ("rock", rock), ("shell", shell), ("bed", bed), ("nothing", outside), ("target", target), ("frame", frame),
        ]
        for (name, from) in starts {
            var rig: Rig = base
            try rig.orbit(from: from, by: Vec2(60, 30))
            #expect(rig.cameraMoved && rig.problems.isEmpty, "\(name): \(rig.problems)")
            #expect(rig.sent.isEmpty && rig.feedback.isEmpty && rig.selection == "source 1", "\(name)")
            #expect(rig.play == base.play && rig.pending == "none", "\(name)")
        }
        // A tap on a rock does nothing and keeps the selection; the bed and a shell are empty space.
        for (name, p) in starts.prefix(4) {
            var rig: Rig = base
            try rig.tap(p)
            #expect(rig.selection == (name == "rock" ? "source 1" : "none"), "a tap on \(name): \(rig.selection)")
            #expect(rig.sent.isEmpty && rig.feedback.isEmpty && !rig.cameraMoved, "a tap on \(name)")
        }
        try Self.checkBeads()
    }

    /// A bead reads as the mark in its cell; in a cell without a mark it blocks as a rock does.
    static func checkBeads() throws {
        var marked: Int = 0
        var plain: Int = 0
        let states: [(String, [String])] = [
            ("ww-001", ["s0 -1 1"]), ("ww-001", ["s0 +1 1"]), ("ww-021", ["s0 -x 1"]), ("ww-058", ["s0 +x 1"]),
        ]
        for (id, setup) in states {
            let base: Rig = try Rig(try level(id), setup: setup)
            let view: View = base.view()
            for piece in base.oracle.pieces where piece.id == 901 {
                var found: Vec2? = nil
                for t in stride(from: 0, to: piece.corners.count, by: 3) where found == nil {
                    let middle: Vec3 = (piece.corners[t] + piece.corners[t + 1] + piece.corners[t + 2]) / 3
                    guard let p = view.screen(middle), let hit = base.oracle.surface(p, view),
                          hit.piece.id == 901, hit.piece.corners[0] == piece.corners[0] else { continue }
                    found = p
                }
                guard let p = found else { continue }
                var rig: Rig = base
                try rig.select(0)
                try rig.tap(p)
                let blocks: Bool = piece.name == "blocker"
                #expect(rig.selection == (blocks ? "source 0" : piece.name), "\(id): \(piece.name) \(rig.selection)")
                #expect(rig.spoken == (blocks ? [] : [Words.reading(base.facts, piece.name)]), "\(id): \(rig.spoken)")
                rig = base
                try rig.orbit(from: p, by: Vec2(60, 0))
                #expect(rig.cameraMoved && rig.sent.isEmpty && rig.problems.isEmpty, "\(id): a drag on a bead")
                if blocks { plain += 1 } else { marked += 1 }
            }
        }
        print("PROBE beads marked \(marked) plain \(plain)")
        #expect(marked > 0 && plain > 0)
    }

    @Test func readingSendsNothing() throws {
        for id in ["ww-001", "ww-061", "ww-081"] {
            let base: Rig = try Rig(try Self.level(id))
            let view: View = base.view()
            var all: [Vec3] = []
            for piece in base.oracle.pieces { all += piece.corners }
            let box: Box = view.rectangle(all)
            let size: Vec2 = box.high - box.low
            var names: [String: Int] = [:]
            for i in 0..<64 {
                let u: Double = (Double(i % 8) + 0.5) / 8
                let v: Double = (Double(i / 8) + 0.5) / 8
                let p: Vec2 = Vec2(box.low.x + size.x * u, box.low.y + size.y * v)
                let wanted: String = base.oracle.name(p, view)
                let part: Bool = wanted != "none" && wanted != "blocker"
                names[wanted, default: 0] += 1
                var rig: Rig = base
                try rig.tap(p)
                #expect(rig.sent.isEmpty && rig.pending == "none", "\(id): a tap on \(wanted) never acts")
                #expect(rig.selection == (part ? wanted : "none"), "\(id) (\(p.x), \(p.y)): \(rig.selection)")
                #expect(rig.spoken == (part ? [Words.reading(base.facts, wanted)] : []), "\(id): \(rig.spoken)")
                guard !wanted.hasPrefix("source") else { continue }
                try rig.orbit(from: p, by: Vec2(60, 0))
                #expect(rig.sent.isEmpty && rig.cameraMoved && rig.problems.isEmpty, "\(id): a drag on \(wanted)")
            }
            print("PROBE taps \(id) \(names)")
            #expect(names.count >= 3, "\(id): \(names)")
        }
    }

    @Test func tapsSelectAndRead() throws {
        var behindShell: Int = 0
        var hidden: [String] = []
        for row in Self.factRows {
            let base: Rig = try Rig(try Self.level(row.id))
            let view: View = base.view()
            for piece in base.oracle.pieces where piece.id < 600 {
                guard let p = base.seen(piece.id) else {
                    hidden.append("\(row.id) \(piece.id)")
                    continue
                }
                var rig: Rig = base
                try rig.tap(p)
                #expect(rig.selection == piece.name, "\(row.id) \(piece.id): \(rig.selection)")
                #expect(rig.spoken == [Words.reading(rig.facts, piece.name)], "\(row.id): \(rig.spoken)")
                #expect(rig.sent.isEmpty && rig.cues.isEmpty && !rig.cameraMoved && rig.problems.isEmpty, "\(row.id)")
                #expect(rig.play == base.play && rig.pending == "none", "\(row.id)")
                let hit: (piece: Piece, depth: Double) = try #require(base.oracle.surface(p, view))
                if piece.id < 300, base.oracle.before(p, hit.depth, view).contains("shell") { behindShell += 1 }
            }
        }
        print("PROBE taps behind a shell \(behindShell) hidden \(hidden)")
        #expect(behindShell >= 2, "US3-1: a source seen through a shell")
        // A target ring, a forbidden frame and both stacked sources of ww-081 are among them.
        for id in ["ww-081 101", "ww-081 102", "ww-081 400", "ww-081 500", "ww-001 400"] {
            #expect(!hidden.contains(id), "\(id) is hidden")
        }
        var rig: Rig = try Rig(try Self.level("ww-001"))
        try rig.tap(try rig.ball(0))
        #expect(rig.spoken == ["Source 0 at (0, 0, 0), phase 11 of 12, anchored, turns"])
    }

    /// Every part name of a level: sources, targets, then forbidden cells.
    static func names(_ level: Level) -> [String] {
        var out: [String] = []
        for k in level.sourceCells.indices { out.append("source \(k)") }
        for i in level.targetCells.indices { out.append("target \(i)") }
        for i in level.forbiddenCells.indices { out.append("forbidden \(i)") }
        return out
    }

    /// The element id of a part name.
    static func elementID(_ name: String) -> Int {
        let (kind, i): (String, Int) = Words.split(name)
        return (kind == "source" ? 100 : (kind == "target" ? 400 : 500)) + i
    }

    @Test func readingsAgreeWithTheField() throws {
        var all: String = ""
        var states: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            for state in [level.startState, entry.target] {
                states += 1
                let f: Facts = Facts(level, state)
                for cell in level.targetCells + level.forbiddenCells {
                    let place: GridPoint = GridPoint(x: cell[0], y: cell[1], z: cell[2])
                    let core: WeaveCellReadout = WavefrontWeaverField.cell(level, state, at: place)
                    #expect(core.arrivals == f.arrivals(cell) && core.isNode == f.isNode(cell), "\(level.id) \(cell)")
                }
                for name in Self.names(level) {
                    let part: WeaveSelection = Self.part(name)
                    let value: String = Map.value(part, level: level, state: state)
                    #expect(value == Words.value(f, name), "\(level.id) \(name): \(value)")
                    #expect(Map.label(part) == Words.label(name), "\(name)")
                    all += value + " "
                }
                #expect(Map.boardText(level: level, state: state) == Words.board(f), "\(level.id)")
                all += Words.board(f) + " "
            }
        }
        #expect(states == 200)
        for word in ["bright node", "dark", "quiet", "anchored", "movable", "locked", "turns"] {
            #expect(all.contains(word), "\(word) occurs")
        }
        try Self.checkBurningTexts()
        // Names are numbers and cells, never colours.
        var words: Set<String> = []
        for word in all.lowercased().split(whereSeparator: { (c: Character) -> Bool in !c.isLetter }) {
            words.insert(String(word))
        }
        let colours: Set<String> = ["red", "orange", "yellow", "green", "blue", "violet", "purple", "cyan", "magenta",
                                    "pink", "teal", "lime", "amber", "indigo", "gold", "white", "black"]
        #expect(words.isDisjoint(with: colours))
    }

    /// A line of wavelength 2 whose source reads `phase`; every second cell from it shows the same arrival.
    static func built(phase: Int, targets: [[Int]], forbidden: [[Int]]) throws -> Level {
        try Level(id: "r03-g18-burning", size: [4, 2, 1], wavelength: 2, sourceCells: [[0, 0, 0]],
                  sourcePhases: [phase], targetCells: targets, forbiddenCells: forbidden, budget: 5)
    }

    /// One and two burning cells, and parts outside the level.
    static func checkBurningTexts() throws {
        let pair: Level = try built(phase: 0, targets: [[1, 0, 0]], forbidden: [[2, 0, 0], [3, 1, 0], [0, 1, 0]])
        let state: WeaveState = pair.startState
        #expect(Map.boardText(level: pair, state: state) == "0 of 1 targets bright, 2 forbidden cells burning")
        #expect(Map.value(.mark(.forbidden(0)), level: pair, state: state)
                == "at (2, 0, 0), burning, source 0 arrives at 0 of 12")
        #expect(Map.value(.mark(.target(0)), level: pair, state: state)
                == "at (1, 0, 0), dark, source 0 arrives at 6 of 12")
        let one: Level = try built(phase: 0, targets: [[1, 0, 0]], forbidden: [[2, 0, 0]])
        #expect(Map.boardText(level: one, state: state) == "0 of 1 targets bright, 1 forbidden cell burning")
        for part in [WeaveSelection.source(1), .source(-1), .mark(.target(1)), .mark(.forbidden(3))] {
            #expect(Map.value(part, level: pair, state: state) == "", "\(part)")
        }
    }

    @Test func emptyTapClears() throws {
        for id in ["ww-001", "ww-081"] {
            var rig: Rig = try Rig(try Self.level(id))
            let empty: Vec2 = try Self.emptyPoint(rig)
            for command in [WeaveKeyCommand.nextSource, .nextMark, .previousMark] {
                try rig.key(command)
                #expect(rig.selection != "none")
                rig.feedback = []
                try rig.tap(empty)
                #expect(rig.selection == "none" && rig.feedback.isEmpty && rig.pending == "none", "\(id)")
                #expect(rig.interaction.highlight == nil, "\(id)")
            }
            #expect(rig.sent.isEmpty && !rig.cameraMoved && rig.problems.isEmpty, "\(id)")
        }
    }

    /// The visible points of a source, a mark and nothing of ww-081.
    static func threePlaces(_ rig: Rig) throws -> [(String, Vec2)] {
        [("source 1", try rig.ball(1)), ("target 0", try #require(rig.seen(400), "target 0")),
         ("none", try emptyPoint(rig))]
    }

    @Test func longPressDoesNothing() throws {
        var base: Rig = try Rig(try Self.level("ww-081"))
        try base.select(0)
        for (name, p) in try Self.threePlaces(base) {
            var rig: Rig = base
            try rig.touch(.began, p, gap: 1)
            for step in 1...12 { try rig.settle(rig.interaction.time(now: rig.clock + 0.1 * Double(step))) }
            try rig.touch(.ended, p, gap: 1.3)
            try rig.settle(rig.interaction.time(now: rig.clock + 1))
            #expect(rig.record == base.record && !rig.cameraMoved, "\(name): \(rig.selection) \(rig.spoken)")
            #expect(rig.interaction.camera == base.interaction.camera && rig.problems.isEmpty, "\(name)")
        }
    }

    @Test func tapHasLimits() throws {
        var base: Rig = try Rig(try Self.level("ww-081"))
        try base.select(0)
        for (name, p) in try Self.threePlaces(base) {
            // Held 0.28 s, and moved 9 points: a tap.
            for (gap, off) in [(0.28, 0.0), (0.05, 9)] {
                var rig: Rig = base
                try rig.touch(.began, p, gap: 1)
                if off > 0 { try rig.touch(.moved, p + Vec2(off, 0)) }
                try rig.touch(.ended, p + Vec2(off, 0), gap: gap)
                #expect(rig.selection == name && rig.sent.isEmpty && !rig.cameraMoved, "\(name) \(gap) \(off)")
                #expect(rig.spoken.count == (name == "none" ? 0 : 1), "\(name) \(gap) \(off)")
            }
            // 0.32 s is no tap.
            var held: Rig = base
            try held.touch(.began, p, gap: 1)
            try held.touch(.ended, p, gap: 0.32)
            #expect(held.record == base.record, "\(name): held too long")
            // 11 points are a drag: it carries the source, and turns the view elsewhere.
            var moved: Rig = base
            try moved.touch(.began, p, gap: 1)
            try moved.touch(.moved, p + Vec2(0, 11))
            try moved.touch(.ended, p + Vec2(0, 11))
            #expect(moved.spoken.isEmpty && moved.sent.isEmpty, "\(name): a drag reads nothing")
            #expect(moved.selection == (name == "source 1" ? name : "source 0"), "\(name): \(moved.selection)")
            #expect(moved.cameraMoved == (name != "source 1"), "\(name): the view")
        }
    }

    @Test func highlightFollowsTheSelection() throws {
        let one: Rig = try Rig(try Self.level("ww-026"))
        #expect(one.interaction.highlight == nil, "nothing selected")
        // At rest the whole part, whatever it is.
        var rig: Rig = try Rig(try Self.level("ww-081"))
        for name in Self.names(rig.level) {
            try rig.adjust(.activate, Self.elementID(name))
            #expect(rig.interaction.highlight == WeaveHighlight(Self.part(name), piece: .all), "\(name)")
        }
        // While a two-control source is carried only the part in use; also with no step pending.
        for (from, piece) in [(try one.ball(0), WeavePiece.ball), (try one.ring(0), .dial)] {
            rig = one
            try rig.touch(.began, from, gap: 1)
            #expect(rig.interaction.highlight == nil, "a press selects nothing yet")
            try rig.touch(.moved, from + Vec2(-10.5, 0))
            #expect(rig.interaction.highlight == WeaveHighlight(.source(0), piece: piece), "\(piece): no step yet")
            try rig.touch(.moved, from + Vec2(-55, 4))
            #expect(rig.interaction.highlight == WeaveHighlight(.source(0), piece: piece) && rig.pending != "none")
            #expect(rig.interaction.drawnState(rig.play).highlight?.piece == piece)
            var ended: Rig = rig
            try ended.touch(.ended, from + Vec2(-55, 4))
            try rig.settle(rig.interaction.cancel())
            for last in [ended, rig] { #expect(last.interaction.highlight == WeaveHighlight(.source(0)), "\(piece)") }
        }
        // A source with one control or none stays whole.
        for id in ["ww-001", "ww-021", "ww-062"] {
            rig = try Rig(try Self.level(id))
            let from: Vec2 = try #require(rig.seen(100) ?? rig.seen(200))
            try rig.drag(from, [from + Vec2(-40, 0)], release: false)
            #expect(rig.interaction.highlight == WeaveHighlight(.source(0)), "\(id)")
        }
    }

    @Test func drawnStateHoldsPreviewAndHighlight() throws {
        var rig: Rig = try Rig(try Self.level("ww-026"))
        let start: WeaveState = rig.play.state
        let print: String = rig.level.fingerprint
        #expect(rig.interaction.drawnState(rig.play) == WeaveDrawnState(levelFingerprint: print, state: start))
        let from: Vec2 = try rig.ball(0)
        try rig.drag(from, try Self.axisPath(rig, 0, from: from, "-y"), release: false)
        let stepped: WeaveState = try #require(Self.applied(rig.level, start, 0, "-y"))
        let lit: WeaveHighlight = WeaveHighlight(.source(0), piece: .ball)
        let wanted: WeaveDrawnState = WeaveDrawnState(levelFingerprint: print, state: stepped, highlight: lit)
        #expect(rig.interaction.drawnState(rig.play) == wanted)
        try rig.touch(.ended, from)
        let whole: WeaveHighlight = WeaveHighlight(.source(0))
        let after: WeaveDrawnState = WeaveDrawnState(levelFingerprint: print, state: stepped, highlight: whole)
        #expect(rig.interaction.drawnState(rig.play) == after, "the play has caught up")
        // The level is a part of the value: equal states of two levels are two pictures.
        #expect(after != WeaveDrawnState(levelFingerprint: "", state: stepped, highlight: whole))
        #expect(after != WeaveDrawnState(levelFingerprint: print, state: stepped) && after != wanted)
    }

    // MARK: T-R03G1806-038 — keyboard and accessibility (US4, SC-R03G1806-003)

    @Test func keysPlayEveryStoredSolution() throws {
        var solved: Int = 0
        var steps: Int = 0
        var checks: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let snapshot: Snapshot = try WavefrontWeaverSceneCompiler.compile(level, state: level.startState, tier: 0)
            var interaction: WavefrontWeaverInteraction = WavefrontWeaverInteraction(level: level, snapshot: snapshot)
            var play: Play = Play(level: level)
            for (n, wanted) in (try Self.solution(level.id)).enumerated() {
                var command: WeaveKeyCommand = .check
                let words: [Substring] = wanted.split(separator: " ")
                if words[0] == "commit" {
                    checks += 1
                } else {
                    let name: String = "source " + words[0].dropFirst()
                    for _ in level.sourceCells where Self.text(interaction.selection) != name {
                        _ = interaction.command(.nextSource, play: play, tick: n + 1)
                    }
                    command = try Self.stepCommand(String(words[1]))
                    steps += 1
                }
                let output: Output = interaction.command(command, play: play, tick: n + 1)
                #expect(output.actions.count == 1, "\(level.id) \(n)")
                for action in output.actions {
                    #expect(Self.text(action) == wanted, "\(level.id) \(n)")
                    if case .failure(let refusal) = play.apply(action) { Issue.record("\(level.id): \(refusal)") }
                }
            }
            #expect(play.outcome == .solved && play.moves == entry.moves.count, "\(level.id)")
            if play.outcome == .solved { solved += 1 }
        }
        print("PROBE keys solved \(solved) steps \(steps) checks \(checks)")
        #expect(solved == 100 && steps == 415 && checks == 100)
    }

    @Test func eightIntentsThreeWays() throws {
        var intents: Int = 0
        for spec in try Self.transcripts("touch") {
            guard spec.name.hasSuffix("-one") || spec.name.hasSuffix("-different") else { continue }
            intents += 1
            let touched: Rig = try Self.run(spec).rig
            let words: [Substring] = spec.expect.actions[0].split(separator: " ")
            let k: Int = try #require(Int(words[0].dropFirst()))
            let step: String = String(words[1])
            var keyed: Rig = try Rig(touched.level)
            try keyed.select(k)
            try keyed.key(try Self.stepCommand(step))
            var spoken: Rig = try Rig(touched.level)
            var action: ControlAction = step == "+1" ? .increment : .decrement
            if let name = Words.moveNames[step] { action = .named(name) }
            try spoken.adjust(action, 100 + k)
            for (way, rig) in [("key", keyed), ("accessibility", spoken)] {
                #expect(rig.sent == touched.sent && rig.play == touched.play, "\(spec.name) by \(way): \(rig.sent)")
                #expect(rig.record == touched.record && rig.problems.isEmpty, "\(spec.name) by \(way)")
            }
            #expect(touched.play.moves == 1 && touched.sent == spec.expect.actions, "\(spec.name)")
        }
        #expect(intents == 8)
    }

    @Test func keyTable() throws {
        typealias Row = (input: String, modifiers: SceneKeyModifiers, command: WeaveKeyCommand)
        var rows: [Row] = []
        rows.append(("\t", [], .nextSource))
        rows.append(("\t", [.shift], .previousSource))
        rows.append(("c", [], .nextMark))
        rows.append(("c", [.shift], .previousMark))
        rows.append((SceneKeyInput.rightArrow, [], .move(.plusX)))
        rows.append((SceneKeyInput.leftArrow, [], .move(.minusX)))
        rows.append((SceneKeyInput.upArrow, [], .move(.plusY)))
        rows.append((SceneKeyInput.downArrow, [], .move(.minusY)))
        rows.append(("]", [], .move(.plusZ)))
        rows.append(("[", [], .move(.minusZ)))
        rows.append((".", [], .turn(direction: 1)))
        rows.append((",", [], .turn(direction: -1)))
        rows.append((SceneKeyInput.escape, [], .clearSelection))
        rows.append(("z", [.command], .undo))
        rows.append(("z", [.shift, .command], .redo))
        rows.append(("r", [.command], .restart))
        rows.append((" ", [], .check))
        rows.append(("0", [], .resetView))
        #expect(rows.count == 18 && Map.bindings.count == 18, "eighteen rows, no other binding")
        for (index, row) in rows.enumerated() {
            #expect(Map.command(input: row.input, modifiers: row.modifiers) == row.command, "\(row.command)")
            var found: Int = 0
            for binding in Map.bindings where binding.input == row.input && binding.modifiers == row.modifiers {
                if binding.command == row.command { found += 1 }
            }
            #expect(found == 1, "row \(index)")
        }
        let last: [WeaveKeyCommand] = Map.bindings.suffix(5).map(\.command)
        #expect(last == [.undo, .redo, .restart, .check, .resetView], "the shared rows come last")
        #expect(Map.command(input: "z", modifiers: []) == nil && Map.command(input: "x", modifiers: []) == nil)
        #expect(Map.command(input: "c", modifiers: [.command]) == nil)
        #expect(Map.command(input: "]", modifiers: [.shift]) == nil)
        // The history rows send one action at the caller's tick, with a selection or without one.
        let rig: Rig = try Rig(try Self.level("ww-021"))
        let sends: [(WeaveKeyCommand, Action)] = [
            (.undo, .undo(tick: 7)), (.redo, .redo(tick: 7)), (.restart, .restart(tick: 7)), (.check, .commit(tick: 7)),
        ]
        for (command, wanted) in sends {
            for selection in [nil, WeaveSelection.source(0), .mark(.target(0))] {
                var one: WavefrontWeaverInteraction = rig.interaction
                one.selection = selection
                let output: Output = one.command(command, play: rig.play, tick: 7)
                #expect(output == Output(actions: [wanted], selection: selection), "\(command)")
            }
        }
    }

    @Test func cyclesStartAndWrap() throws {
        for id in ["ww-001", "ww-058", "ww-062", "ww-081"] {
            let level: Level = try Self.level(id)
            let count: Int = level.sourceCells.count
            let sources: [String] = Array(Self.names(level).prefix(count))
            let marks: [String] = Array(Self.names(level).dropFirst(count))
            let cycles: [(WeaveKeyCommand, [String], other: WeaveKeyCommand)] = [
                (.nextSource, sources, .nextMark), (.previousSource, sources.reversed(), .nextMark),
                (.nextMark, marks, .nextSource), (.previousMark, marks.reversed(), .nextSource),
            ]
            for (command, order, other) in cycles {
                for start in ["nothing", "the other kind"] {
                    var rig: Rig = try Rig(level)
                    if start != "nothing" { try rig.key(other) }
                    for name in order + [order[0]] {
                        rig.feedback = []
                        try rig.key(command)
                        #expect(rig.selection == name, "\(id) \(command) from \(start): \(rig.selection)")
                        #expect(rig.spoken == [Words.reading(rig.facts, name)], "\(id) \(name): \(rig.spoken)")
                    }
                    #expect(rig.sent.isEmpty && rig.cues.isEmpty && !rig.cameraMoved && rig.problems.isEmpty, "\(id)")
                    rig.feedback = []
                    for _ in 0..<2 {
                        try rig.key(.clearSelection)
                        #expect(rig.selection == "none" && rig.feedback.isEmpty && rig.sent.isEmpty, "Escape is silent")
                    }
                }
            }
        }
        // The reading is the play's, not the start's.
        var rig: Rig = try Rig(try Self.level("ww-021"), setup: ["s0 -x 1"])
        try rig.key(.nextSource)
        #expect(rig.spoken == ["Source 0 at (2, 2, 0), phase 11 of 12, movable, locked"])
    }

    /// Gives `command` to a copy of `rig` and returns what it sent, cued and said, in this order.
    static func answer(_ rig: Rig, _ command: WeaveKeyCommand) throws -> [String] {
        var one: Rig = rig
        let output: Output = try one.key(command)
        #expect(one.selection == rig.selection && one.problems.isEmpty && !one.cameraMoved)
        var out: [String] = []
        for action in output.actions { out.append("sends " + text(action)) }
        return out + cues(output.feedback) + spoken(output.feedback)
    }

    @Test func keysAnswerInOrder() throws {
        let steps: [WeaveKeyCommand] = [
            .move(.plusX), .move(.minusX), .move(.plusY), .move(.minusY), .move(.plusZ), .move(.minusZ),
            .turn(direction: 1), .turn(direction: -1),
        ]
        for setup in [[], try Self.solution("ww-001")] {
            // 1: nothing or a mark is selected; also in a flat level and on an ended play.
            var rig: Rig = try Rig(try Self.level("ww-001"), setup: setup)
            for mark in [false, true] {
                if mark { try rig.key(.nextMark) }
                for step in steps { #expect(try Self.answer(rig, step) == [Words.selectSource], "\(step) \(mark)") }
            }
            // 2: a layer key in a flat level, before an ended play and an anchored source.
            try rig.select(0)
            for step in steps[4...5] { #expect(try Self.answer(rig, step) == [Words.oneLayer], "\(step)") }
            // 3: an ended play, before the anchor. 4: the anchor.
            let ended: Bool = !setup.isEmpty
            #expect(rig.play.outcome.hasEnded == ended)
            let anchored: [String] = ended ? [SceneAnnouncements.finished] : ["lockSource", "Source 0 is anchored"]
            for step in steps.prefix(4) { #expect(try Self.answer(rig, step) == anchored, "\(step)") }
            let turn: [String] = try Self.answer(rig, .turn(direction: 1))
            #expect(turn == (ended ? anchored : ["sends s0 +1 1"]), "\(turn)")
            // No turn but ±1 is ever sent (lead's ruling of 2026-12-27).
            for direction in [0, 2, -2, 12] {
                var odd: Rig = rig
                try odd.key(.turn(direction: direction))
                #expect(odd.sent.isEmpty && odd.play == rig.play, "a turn by \(direction)")
            }
        }
        // 4: a locked dial and a source that is both; 5: else the action, legal or not.
        var slider: Rig = try Rig(try Self.level("ww-021"))
        try slider.select(0)
        let locked: [String] = ["lockSource", "The dial of source 0 is locked"]
        for step in steps.suffix(2) { #expect(try Self.answer(slider, step) == locked, "\(step)") }
        for (step, name) in zip(steps, ["+x", "-x", "+y", "-y"]) {
            #expect(try Self.answer(slider, step) == ["sends s0 \(name) 1"], "\(name)")
        }
        var fixed: Rig = try Rig(try Self.level("ww-062"))
        try fixed.select(0)
        for step in steps.prefix(6) {
            #expect(try Self.answer(fixed, step) == ["lockSource", "Source 0 is anchored"], "\(step)")
        }
        #expect(try Self.answer(fixed, .turn(direction: 1)) == locked)
        var layered: Rig = try Rig(try Self.level("ww-061"))
        try layered.select(0)
        #expect(try Self.answer(layered, .move(.minusZ)) == ["sends s0 -z 1"])
        #expect(try Self.answer(layered, .move(.plusZ)) == ["sends s0 +z 1"], "off the lattice: the rules judge")
        // On an impossible ended play its own text.
        var over: Rig = try Rig(try Self.parityLevel(), setup: ["commit 1"])
        try over.select(0)
        #expect(try Self.answer(over, .move(.plusX)) == [Words.impossible])
    }

    @Test func keysIgnoreTheCamera() throws {
        for by in [Vec2(300, 0), Vec2(-300, 100)] {
            var rig: Rig = try Rig(try Self.level("ww-058"))
            let before: Vec2 = try #require(try Self.drawnSteps(rig, 0)[0])
            for _ in 0..<2 { try rig.orbit(from: try Self.emptyPoint(rig), by: by) }
            let after: Vec2 = try #require(try Self.drawnSteps(rig, 0)[0])
            #expect(before.x * after.x < 0, "+x is drawn the other way")
            try rig.select(0)
            for (step, cell) in [("+x", [2, 1, 0]), ("-x", [1, 1, 0]), ("+y", [1, 2, 0]), ("-y", [1, 1, 0])] {
                try rig.key(try Self.stepCommand(step))
                #expect(rig.facts.cells == [cell], "\(step): \(rig.facts.cells)")
            }
            #expect(rig.sent == ["s0 +x 1", "s0 -x 2", "s0 +y 3", "s0 -y 4"] && rig.problems.isEmpty)
        }
    }

    /// The rectangle of `box` cut at the viewport, nil when it lies outside.
    static func cut(_ box: Box, _ viewport: Vec2) -> Box? {
        let low: Vec2 = Vec2(max(box.low.x, 0), max(box.low.y, 0))
        let high: Vec2 = Vec2(min(box.high.x, viewport.x), min(box.high.y, viewport.y))
        return low.x <= high.x && low.y <= high.y ? (low, high) : nil
    }

    /// The elements of `rig` as the view builds them, against the projected boxes of the objects' own vertices.
    static func checkFrames(_ rig: Rig, _ controls: [ObjectControl]) throws {
        let tag: String = rig.level.id
        let shapes: [Pickable] = Picking.elementPickables(rig.snapshot, level: rig.level)
        #expect(shapes.map(\.id).sorted() == controls.map(\.id).sorted(), "\(tag): one shape per element")
        let view: View = rig.view()
        let model: SceneControls = try SceneControls(controls)
        for element in model.elements(pickables: shapes, viewProjection: view.matrix, viewport: rig.viewport) {
            var own: [Vec3] = try #require(rig.oracle.piece(element.id), "\(tag) \(element.id)").corners
            if element.id < 200 { own += try #require(rig.oracle.piece(element.id + 100)).corners }
            let world: (low: Vec3, high: Vec3) = bounds(own)
            let box: Box = try #require(cut(view.rectangle(corners(world.low, world.high)), rig.viewport), "\(tag)")
            let plain: SceneFrame = element.frame
            let low: Double = (Vec2(plain.x, plain.y) - box.low).length
            let high: Double = (Vec2(plain.x + plain.width, plain.y + plain.height) - box.high).length
            #expect(!element.isHidden && low < 1e-6 && high < 1e-6, "\(tag) \(element.id): frame")
            let grown: SceneFrame = element.grown(minimum: 44, viewport: rig.viewport).frame
            #expect(grown.width >= 44 && grown.height >= 44, "\(tag) \(element.id): at least 44 × 44")
        }
    }

    @Test func elementsOfEveryStart() throws {
        var most: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let rig: Rig = try Rig(level)
            let controls: [ObjectControl] = Map.controls(level: level, play: rig.play)
            let names: [String] = Self.names(level)
            #expect(controls.count == names.count, "\(level.id): \(controls.count) elements")
            most = max(most, controls.count)
            var moves: [String] = []
            for axis in ["+x", "-x", "+y", "-y", "+z", "-z"] {
                let raw: Int = try #require(Self.axisNames.firstIndex(of: axis))
                if level.size[raw % 3] > 1 { moves.append(try #require(Words.moveNames[axis])) }
            }
            for (name, control) in zip(names, controls) {
                let (kind, i): (String, Int) = Words.split(name)
                let source: Bool = kind == "source"
                #expect(control.id == Self.elementID(name) && control.label == Words.label(name), "\(level.id) \(name)")
                #expect(control.value == Words.value(rig.facts, name), "\(level.id) \(name): \(control.value)")
                var wanted: ControlKind = .staticElement
                if source { wanted = Self.turns(level, i) ? .adjustable : .button }
                #expect(control.kind == wanted, "\(level.id) \(name): \(control.kind)")
                let own: [String] = source && Self.moves(level, i) ? moves : []
                #expect(control.actions == own + Self.commonActions, "\(level.id) \(name): \(control.actions)")
            }
            try Self.checkFrames(rig, controls)
        }
        print("PROBE most elements \(most)")
        #expect(most == 11)
        // The values follow the play.
        let moved: Rig = try Rig(try Self.level("ww-021"), setup: ["s0 -x 1"])
        let value: String? = Map.controls(level: moved.level, play: moved.play).first?.value
        #expect(value?.hasPrefix("at (2, 2, 0)") == true)
        for axis in LatticeAxis.allCases {
            #expect(Map.moveName(axis) == Words.moveNames[Self.axisNames[axis.rawValue]], "\(axis)")
        }
    }

    @Test func elementActionsSelectFirst() throws {
        let start: Rig = try Rig(try Self.level("ww-081"))
        // Activate selects and reads every element.
        for name in Self.names(start.level) {
            var rig: Rig = start
            try rig.adjust(.activate, Self.elementID(name))
            #expect(rig.selection == name && rig.sent.isEmpty, "\(name)")
            #expect(rig.spoken == [Words.reading(start.facts, name)], "\(rig.spoken)")
        }
        // An adjustment or a named move selects its source first and answers as the key does.
        let rows: [(ControlAction, Int, key: String)] = [
            (.increment, 100, "+1"), (.decrement, 102, "-1"), (.increment, 101, "+1"),
            (.named("Move right"), 101, "+x"), (.named("Move left"), 101, "-x"), (.named("Move back"), 101, "+y"),
            (.named("Move forward"), 101, "-y"),
            (.named("Move up"), 101, "+z"), (.named("Move down"), 101, "-z"), (.named("Move up"), 100, "+z"),
        ]
        for (action, id, step) in rows {
            for before in [WeaveKeyCommand.clearSelection, .nextMark, .previousSource] {
                var rig: Rig = start
                try rig.key(before)
                rig.feedback = []
                try rig.adjust(action, id)
                var keyed: Rig = start
                try keyed.select(id - 100)
                try keyed.key(try Self.stepCommand(step))
                #expect(rig.record == keyed.record && rig.selection == "source \(id - 100)", "\(action) \(id)")
            }
        }
        // A mark has no adjustment and no move; an unknown element does nothing.
        let nothing: [(ControlAction, Int)] = [
            (.increment, 400), (.decrement, 500), (.named("Move left"), 400), (.activate, 199), (.increment, 107),
        ]
        for (action, id) in nothing {
            var rig: Rig = start
            try rig.select(1)
            try rig.adjust(action, id)
            #expect(rig.sent.isEmpty, "\(action) \(id): \(rig.sent)")
        }
        // The history actions work from every element.
        for id in [100, 101, 400, 500] {
            for (name, wanted) in zip(Self.commonActions, ["undo 1", "redo 1", "restart 1", "commit 1"]) {
                var rig: Rig = start
                try rig.adjust(.named(name), id)
                #expect(rig.sent == [wanted] && rig.selection == "none", "\(name) on \(id): \(rig.sent)")
            }
        }
        // Reset view, the container's action, returns the authored view exactly and keeps the selection.
        var turned: Rig = start
        try turned.select(1)
        try turned.orbit(from: try Self.emptyPoint(turned), by: Vec2(80, 40))
        let authored: OrbitCamera = start.interaction.camera
        #expect(turned.interaction.camera != authored)
        #expect(try turned.adjust(.resetView, -1).cameraChanged && turned.interaction.camera == authored)
        #expect(turned.selection == "source 1" && turned.sent.isEmpty && turned.feedback.isEmpty)
    }

    // MARK: T-R03G1806-042 — refusals, texts and replay (US5, SC-R03G1806-001, 005)

    @Test func refusalTranscripts() throws {
        let rigs: [String: Rig] = try Self.play("refusal", count: 12)
        var reasons: [String: Int] = [:]
        for spec in try Self.transcripts("refusal") {
            let rig: Rig = try #require(rigs[spec.name])
            #expect(rig.sent.count == 1 && rig.refusals.count == 1, "\(spec.name): sent once, never retried")
            #expect(rig.play == (try Self.played(rig.level, spec.setup ?? [])), "\(spec.name): the play is unchanged")
            guard case .cue(let cue)? = rig.feedback.first else {
                Issue.record("\(spec.name): the cue comes first: \(rig.feedback)")
                continue
            }
            let reason: ActionRejected.Reason = try #require(ActionRejected.Reason(rawValue: rig.refusals[0]))
            #expect(cue == ActionRejected.Cue(reason: reason), "\(spec.name): also `none`")
            #expect(rig.feedback.count == (reason == .staleTick ? 1 : 2), "\(spec.name): one text at most")
            reasons[reason.rawValue, default: 0] += 1
        }
        var wanted: [String: Int] = [:]
        for reason in ActionRejected.Reason.allCases { wanted[reason.rawValue] = 1 }
        wanted["levelEnded"] = 2
        wanted["blockedCell"] = 2
        #expect(reasons == wanted, "every reason: \(reasons)")
        // Another source in the way is taken too: ww-081's source 2 stands above source 1.
        var rig: Rig = try Rig(try Self.level("ww-081"))
        try rig.select(1)
        try rig.key(.move(.plusZ))
        #expect(rig.refusals == ["blockedCell"] && rig.spoken == ["That cell is taken"] && rig.cues == ["bumpCell"])
        // The source is named by its number.
        try rig.send(.move(source: "s2", axis: 0, tick: rig.tick))
        try rig.send(.turn(source: "s1", direction: 1, tick: rig.tick))
        #expect(rig.spoken.suffix(2) == ["Source 2 is anchored", "The dial of source 1 is locked"], "\(rig.spoken)")
    }

    @Test func endedPlayExplainsOnce() throws {
        let cases: [(id: String, setup: [String], text: String)] = [
            ("ww-001", try Self.solution("ww-001"), SceneAnnouncements.finished),
            ("ww-062", try Self.solution("ww-062"), SceneAnnouncements.finished),
            (Self.parityID, ["commit 1"], Words.impossible),
        ]
        var fixed: Int = 0
        for (id, setup, wanted) in cases {
            let base: Rig = try Rig(try Self.level(id), setup: setup)
            #expect(base.play.outcome.hasEnded && Map.endedText(base.play.outcome) == wanted, "\(id)")
            for k in base.level.sourceCells.indices {
                guard let p = base.seen(100 + k) ?? base.seen(200 + k) else { continue }
                if !Self.moves(base.level, k) && !Self.turns(base.level, k) { fixed += 1 }
                var rig: Rig = base
                for gesture in 1...2 {
                    try rig.touch(.began, p, gap: 1)
                    for q in Self.linePath(p, Vec2(-70, 20)) + [p] {
                        try rig.touch(.moved, q)
                        #expect(rig.pending == "none" && rig.preview == nil, "\(id) \(k): nothing previewed")
                    }
                    try rig.touch(.ended, p)
                    #expect(rig.spoken == Array(repeating: wanted, count: gesture), "\(id) \(k): once per gesture")
                }
                #expect(rig.sent.isEmpty && rig.cues.isEmpty && !rig.cameraMoved, "\(id) \(k): no lock cue, no orbit")
                #expect(rig.play == base.play && rig.problems.isEmpty, "\(id) \(k)")
                // A tap still reads.
                rig.feedback = []
                try rig.tap(p)
                #expect(rig.spoken == [Words.reading(base.facts, "source \(k)")], "\(id) \(k): \(rig.spoken)")
            }
        }
        #expect(fixed == 1, "source 0 of ww-062 is fixed")
    }

    @Test func acceptedTexts() throws {
        var rig: Rig = try Rig(try Self.level("ww-058"))
        // The part selected, and whether the texts are a step's (reading and board) or a history command's.
        var steps: [(key: WeaveKeyCommand, part: String, board: Bool, moves: Int)] = [
            (.nextSource, "source 0", false, 0), (.move(.plusX), "source 0", true, 1),
            (.move(.plusY), "source 0", true, 2), (.undo, "source 0", false, 1), (.nextMark, "target 0", false, 1),
        ]
        steps += [(.redo, "target 0", false, 2), (.previousMark, "forbidden 1", false, 2)]
        // An undone restart brings the one step back; its redo is the restart.
        steps += [(.undo, "forbidden 1", false, 1), (.restart, "forbidden 1", false, 0)]
        steps += [(.clearSelection, "none", false, 0), (.undo, "none", false, 1), (.redo, "none", false, 0)]
        steps += [(.restart, "none", false, 0)]
        for (index, step) in steps.enumerated() {
            rig.feedback = []
            try rig.key(step.key)
            var said: [String] = []
            if step.part != "none" { said.append(Words.reading(rig.facts, step.part)) }
            if step.board { said.append(Words.board(rig.facts)) }
            #expect(rig.spoken == said && rig.cues.isEmpty, "step \(index): \(rig.spoken)")
            #expect(rig.play.moves == step.moves && rig.selection == step.part, "step \(index)")
        }
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "\(rig.refusals)")
        // A step reads the source it moved, whatever is selected.
        rig = try Rig(try Self.level("ww-081"))
        try rig.key(.nextMark)
        rig.feedback = []
        try rig.send(.move(source: "s1", axis: 1, tick: rig.tick))
        try rig.send(.turn(source: "s2", direction: -1, tick: rig.tick))
        let first: Facts = Facts(rig.level, try #require(Self.applied(rig.level, rig.level.startState, 1, "+y")))
        let wanted: [String] = [Words.reading(first, "source 1"), Words.board(first),
                                Words.reading(rig.facts, "source 2"), Words.board(rig.facts)]
        #expect(rig.spoken == wanted && rig.selection == "target 0", "\(rig.spoken)")
    }

    /// The announcements of a check on `level` after `setup`, with source 0 selected.
    static func checked(_ level: Level, _ setup: [String]) throws -> [String] {
        var rig: Rig = try Rig(level, setup: setup)
        let before: WeaveState = rig.play.state
        try rig.select(0)
        try rig.key(.check)
        #expect(rig.refusals.isEmpty && rig.cues.isEmpty && rig.play.state == before, "\(level.id)")
        return rig.spoken
    }

    @Test func commitTexts() throws {
        let one: Level = try Self.level("ww-001")
        #expect(try Self.checked(one, ["s0 -1 1"]) == [SceneAnnouncements.finished])
        #expect(try Self.checked(try Self.parityLevel(), []) == ["No arrangement draws this contour"])
        // Every start of the catalog against the own judgement.
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            var play: Play = Play(level: level)
            _ = play.apply(.commit(tick: 1))
            let text: String? = Map.commitText(play.outcome, level: level, state: play.state)
            #expect(text == Words.check(Facts(level, level.startState)), "\(level.id): \(text ?? "nil")")
        }
        // By hand: phase 6 lights the cells at odd distances. The first dark target, then the first burning cell.
        let cells: [[Int]] = [[2, 0, 0], [0, 1, 0], [2, 1, 0]]
        let burning: Level = try Self.built(phase: 6, targets: [[1, 0, 0]], forbidden: cells)
        #expect(try Self.checked(burning, []) == ["Not solved yet \u{2014} forbidden cell 1 at (0, 1, 0) is burning"])
        let dark: Level = try Self.built(phase: 6, targets: [[1, 0, 0], [3, 1, 0]], forbidden: cells)
        #expect(try Self.checked(dark, []) == ["Not solved yet \u{2014} target 1 at (3, 1, 0) is dark"])
        #expect(Map.commitText(.open, level: one, state: one.startState) == nil)
    }

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        var lines: String = ""
        let specs: [Spec] = try Self.fixture.get().transcripts
        #expect(specs.count == 41)
        for spec in specs {
            let first: (rig: Rig, trace: [Output]) = try Self.run(spec)
            let second: (rig: Rig, trace: [Output]) = try Self.run(spec)
            #expect(first.trace == second.trace && first.rig.record == second.rig.record, "\(spec.name): outputs")
            #expect(first.rig.feedback == second.rig.feedback && first.rig.play == second.rig.play, "\(spec.name)")
            #expect(first.rig.interaction.camera == second.rig.interaction.camera, "\(spec.name): camera")
            #expect(first.rig.play.fingerprint == spec.expect.fingerprint, "\(spec.name): fingerprint")
            // The Core alone replays the list; a refused action changes nothing.
            let setup: [String] = spec.setup ?? []
            let applied: [String] = setup + first.rig.sent
            #expect(try Self.played(first.rig.level, applied) == first.rig.play, "\(spec.name): the Core alone")
            let sent: String = WavefrontWeaverReplay.digest(first.rig.level, actions: try Self.actions(applied))
            let stored: [Action] = try Self.actions(setup + spec.expect.actions)
            #expect(sent == WavefrontWeaverReplay.digest(first.rig.level, actions: stored), "\(spec.name): digest")
            lines += "\(spec.name) \(first.rig.play.fingerprint) \(sent)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE ww transcripts \(specs.count)")
        print("PROBE ww-interaction-digest \(hex)")
        guard Self.pinnedInteractionDigest != "RECORD" else { return }
        #expect(hex == Self.pinnedInteractionDigest, "computed \(hex)")
    }

    /// A long mixed input: touches, keys, elements, timeouts and a cancel, with a record after every part.
    static func mixed() throws -> (rig: Rig, records: [String]) {
        var rig: Rig = try Rig(try level("ww-026"))
        var records: [String] = []
        let keys: [WeaveKeyCommand] = [.nextMark, .undo, .previousSource]
        for round in 0..<3 {
            let ball: Vec2 = try rig.ball(0)
            try rig.drag(ball, try axisPath(rig, 0, from: ball, round == 1 ? "+y" : "-y"))
            records.append(rig.record)
            let empty: Vec2 = try emptyPoint(rig)
            try rig.orbit(from: empty, by: Vec2(37, -11))
            try rig.pinch(empty, factor: 1.1)
            try rig.settle(rig.interaction.time(now: rig.clock + 0.4))
            records.append(rig.record)
            try rig.key(keys[round])
            try rig.adjust(.decrement, 100)
            let ring: Vec2 = try rig.ring(0)
            try rig.drag(ring, linePath(ring, Vec2(30, 0)), release: round != 2)
            records.append("\(rig.record) \(rig.interaction.drawnState(rig.play))")
        }
        try rig.settle(rig.interaction.cancel())
        records.append(rig.record)
        records.append(WavefrontWeaverReplay.digest(rig.level, actions: try actions(rig.sent)))
        return (rig, records)
    }

    @Test func interactionIsDeterministic() throws {
        let first: (rig: Rig, records: [String]) = try Self.mixed()
        let second: (rig: Rig, records: [String]) = try Self.mixed()
        #expect(first.records == second.records && first.records.count == 11)
        #expect(first.rig.play == second.rig.play && first.rig.feedback == second.rig.feedback)
        #expect(first.rig.interaction.camera == second.rig.interaction.camera && first.rig.problems.isEmpty)
        #expect(first.rig.sent.count == 9 && first.rig.play.moves > 0, "\(first.rig.sent)")
    }
}
