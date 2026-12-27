// PhotonOrchardInteractionTests — feature R03-G17-06 T-R03G1706-021, 024, 026, 027, 029, 030, 031, 041, 046 (agent D)
// (FR-R03G1706-001 … 010, 012; SC-R03G1706-001 … 006; spec US1 … US5, Edge Cases, Counterexamples; research D1, D2,
// D3, D8, D9; contract specs/r03-g17-06-touch-and-spatial-interaction/contracts/interaction.md). Host tests of the pure
// input controller of Photon Orchard.
//
// The tests are independent evidence. Expectations come from four oracles written here, none of which calls the
// picker, the controller or its texts:
//   - `Facts`: beams, arrivals, fruit states and lost beams traced again from the level's integers;
//   - `Words`: the readings and texts of the spec written out again;
//   - `Oracle`: a two-sided ray test over the snapshot's triangles (`SceneTestGeometry`), nearest in depth, else the
//     prism, fruit or lantern whose projected triangles come nearest within 22 points, else nothing. A triangle of a
//     merged part belongs to the object whose cell centre is nearest; part codes and slices are not used;
//   - ring sweeps turn the point under the finger about the world axis (1, 1, 1) through the prism's cell centre,
//     right-handed for +1, and project it point by point, so no test takes its direction from `RingTwist`.
//
// Fixture: Fixtures/interaction-transcripts.json (schema 1, sorted keys, viewport 390 × 844, synthetic times, no
// coordinates; research D8): 38 transcripts. Their actions, moves, fingerprints, cues and texts were computed by a
// separate Python reading of the rules that reproduces ten-level pins of the Core's tests, not by this package. The
// tests compare them with a fresh `PhotonOrchardPlay` and with the played transcript. Steps:
//   - `pointer` {id, phase, at, t}: `at` is "prism k" (a visible point of prism k at least 9 points from the ring's
//     centre), "prism k centre" (within 8 points of it) or "here" (the last point);
//   - `sweep` {prism, direction, path, points, t}: moves `moveGap` apart from the last point; "ring" follows the
//     projected ring, "right" and "left" screen x, "back" returns along the moves of the sweep before it;
//   - `drag` {by, t}, `pinch` {factor, t} and `doubleTap` {t} on empty space; `cancel`; `command` {name};
//   - `tick` {n} (the caller's tick); `forge` {action} (an action no input produced);
// with optional checks after a step: `selection` ("prism 0" or "none") and `pending` ("p0 +1" or "none").
//
// Actions are text: "p0 +1 5" is a turn of p0 by +1 at tick 5; "undo 1", "redo 1", "restart 1", "commit 1".
import Foundation
import PhotonOrchardCore
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import PhotonOrchardScene

@Suite("PhotonOrchardInteraction")
struct PhotonOrchardInteractionTests {
    typealias Level = PhotonOrchardLevel
    typealias Snapshot = PhotonSceneSnapshot
    typealias Action = PhotonOrchardAction
    typealias Play = PhotonOrchardPlay
    typealias Output = OrchardInteractionOutput
    typealias Picking = PhotonOrchardPicking
    typealias Map = PhotonOrchardInputMap
    typealias Box = (low: Vec2, high: Vec2)

    // MARK: Constants

    /// The interaction digest. "RECORD" prints the value as `PROBE po-interaction-digest <hex>` and passes; the lead
    /// writes the value here after two agreeing host runs, and the test then asserts it.
    static let pinnedInteractionDigest: String =
        "242a4c44d55fe63a83c91bc55ff01e5afd07349ce5398a33357a3ef54e7409ae"
    static let phone: Vec2 = Vec2(390, 844)
    static let wide: Vec2 = Vec2(844, 390)
    static let tablet: Vec2 = Vec2(1024, 768)
    static let touchRadius: Double = 22
    /// The dead zone round a ring's projected centre, points.
    static let deadZone: Double = 8
    static let moveGap: Double = 0.02
    static let perPoint: Double = Double.pi / 600
    /// The five levels of SC-R03G1706-004.
    static let fixtureLevels: [String] = ["po-001", "po-021", "po-041", "po-061", "po-081"]
    static let parityKinds: [String] = ["plus", "long", "returned", "minus"]
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    static let twinID: String = "r03-g17-cx-twin"
    static let loopID: String = "r03-g17-cx-loop"
    /// The unit ring axis, world (1, 1, 1).
    static let axis: Vec3 = Vec3(1, 1, 1) / 3.0.squareRoot()
    /// The world directions of +x, +y, +z, −x, −y, −z.
    static let worldAxes: [Vec3] = [
        Vec3(1, 0, 0), Vec3(0, 0, -1), Vec3(0, 1, 0), Vec3(-1, 0, 0), Vec3(0, 0, 1), Vec3(0, -1, 0),
    ]

    enum FixtureError: Error { case missing(String) }

    // MARK: Levels

    static let entries: Result<[PhotonCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[PhotonCurriculumEntry], any Error> {
        do { return .success(try PhotonOrchardCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> PhotonCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw FixtureError.missing(id)
    }

    /// Counterexample 1 of R03-G17-01 (rebuilt here: a test target cannot import another): no setting solves it.
    static func twinLevel() throws -> Level {
        try Level(id: twinID, size: [3, 2, 1], emitterCells: [[0, 0, 0], [2, 1, 0]], emitterDirections: [0, 4],
                  emitterHues: [0, 3], prismCells: [[1, 0, 0]], prismShifts: [0], prismDirections: [0],
                  fruitCells: [[2, 0, 0]], fruitHues: [3], budget: 6, certifiedImpossible: true)
    }

    /// Counterexample 3 of R03-G17-01, rebuilt: at its start beam 0 leaves the lattice and the one fruit is ripe.
    static func loopLevel() throws -> Level {
        try Level(id: loopID, size: [4, 2, 1], emitterCells: [[0, 0, 0], [3, 0, 0]], emitterDirections: [0, 3],
                  emitterHues: [0, 1], prismCells: [[1, 0, 0], [1, 1, 0]], prismShifts: [1, 2],
                  prismDirections: [4, 4], pinned: [1], fruitCells: [[2, 0, 0]], fruitHues: [1], budget: 6)
    }

    static func level(_ id: String) throws -> Level {
        if id == twinID { return try twinLevel() }
        if id == loopID { return try loopLevel() }
        return try entry(id).level
    }

    /// The stored solution of `id` as actions, then a check.
    static func solution(_ id: String) throws -> [String] {
        var out: [String] = []
        for turn in try entry(id).turns {
            out.append("p\(turn.control) " + signed(turn.direction) + " \(out.count + 1)")
        }
        out.append("commit \(out.count + 1)")
        return out
    }

    // MARK: Oracle 1 — the facts of a setting, from the level's integers

    struct Beam {
        var path: [[Int]] = []
        var hue: Int = 0
        /// "fruit", "out", "leaf", "emitter" or "loop".
        var end: String = "out"
        /// The fruit's index when `end` is "fruit".
        var fruit: Int = -1
    }

    struct Facts {
        let level: Level
        let directions: [Int]
        var beams: [Beam] = []
        /// The arriving hues of every fruit, in lantern order.
        var arrivals: [[Int]] = []
        /// "ripe", "dark" or "bruised" for every fruit.
        var states: [String] = []
        /// The lanterns whose beam reaches no fruit.
        var lost: [Int] = []

        init(_ level: Level, _ setting: PhotonSetting) {
            self.level = level
            directions = setting.directions
            arrivals = Array(repeating: [], count: level.fruitCells.count)
            for e in 0..<level.emitterCells.count {
                let beam: Beam = Self.trace(level, setting.directions, e)
                beams.append(beam)
                if beam.end == "fruit" { arrivals[beam.fruit].append(beam.hue) } else { lost.append(e) }
            }
            for (i, hues) in arrivals.enumerated() {
                var state: String = hues.isEmpty ? "dark" : "ripe"
                for hue in hues where hue != level.fruitHues[i] { state = "bruised" }
                states.append(state)
            }
        }

        static func trace(_ level: Level, _ directions: [Int], _ e: Int) -> Beam {
            let steps: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]
            var beam: Beam = Beam()
            var cell: [Int] = level.emitterCells[e]
            var axis: Int = level.emitterDirections[e]
            var seen: Set<[Int]> = []
            beam.hue = level.emitterHues[e]
            while true {
                for i in 0..<3 {
                    cell[i] += steps[axis][i]
                    if cell[i] < 0 || cell[i] >= level.size[i] { return beam }
                }
                beam.path.append(cell)
                if let fruit = level.fruitCells.firstIndex(of: cell) {
                    beam.end = "fruit"
                    beam.fruit = fruit
                    return beam
                }
                if level.leafCells.contains(cell) {
                    beam.end = "leaf"
                    return beam
                }
                if level.emitterCells.contains(cell) {
                    beam.end = "emitter"
                    return beam
                }
                guard let prism = level.prismCells.firstIndex(of: cell) else { continue }
                beam.hue = (beam.hue + level.prismShifts[prism]) % 12
                axis = directions[prism]
                if !seen.insert([prism, beam.hue]).inserted {
                    beam.end = "loop"
                    return beam
                }
            }
        }

        func indices(_ state: String) -> [Int] {
            var out: [Int] = []
            for i in 0..<states.count where states[i] == state { out.append(i) }
            return out
        }

        var solved: Bool { indices("ripe").count == states.count && lost.isEmpty }

        func isLit(_ prism: Int) -> Bool {
            for beam in beams where beam.path.contains(level.prismCells[prism]) { return true }
            return false
        }
    }

    // MARK: Oracle 2 — the spec's words

    enum Words {
        static let selectPrism: String = "Select a prism first"
        static let impossible: String = "No setting ripens this orchard"
        static let notSolved: String = "Not solved yet \u{2014} "
        static let directions: [String] = ["+x", "+y", "+z", "-x", "-y", "-z"]

        /// "hue h (shape, marks)": four shapes of three hues each, one to three marks.
        static func hue(_ h: Int) -> String {
            let shapes: [String] = ["circle", "triangle", "square", "diamond"]
            let marks: [String] = ["one mark", "two marks", "three marks"]
            return "hue \(h) (\(shapes[h / 3]), \(marks[h % 3]))"
        }

        static func place(_ cell: [Int]) -> String { "at (\(cell[0]), \(cell[1]), \(cell[2]))" }

        static func prism(_ f: Facts, _ k: Int) -> String {
            var parts: [String] = [place(f.level.prismCells[k])]
            parts.append("pointing " + directions[f.directions[k]])
            parts.append("shift \(f.level.prismShifts[k])")
            parts.append(f.isLit(k) ? "light enters" : "no light enters")
            parts.append(f.level.pinned.contains(k) ? "pinned" : "turnable")
            return parts.joined(separator: ", ")
        }

        static func fruit(_ f: Facts, _ i: Int) -> String {
            var parts: [String] = [place(f.level.fruitCells[i])]
            parts.append("target " + hue(f.level.fruitHues[i]))
            parts.append(f.states[i])
            var names: [String] = []
            for h in f.arrivals[i] { names.append(hue(h)) }
            parts.append(names.isEmpty ? "no light arrives" : "arriving " + names.joined(separator: " and "))
            return parts.joined(separator: ", ")
        }

        static func lantern(_ f: Facts, _ e: Int) -> String {
            let beam: Beam = f.beams[e]
            let ends: [String: String] = [
                "fruit": "arrives at fruit \(beam.fruit)", "out": "lost out of the orchard", "leaf": "lost at a leaf",
                "emitter": "lost at an emitter", "loop": "lost in a loop",
            ]
            var parts: [String] = [place(f.level.emitterCells[e])]
            parts.append("sends " + hue(f.level.emitterHues[e]) + " toward "
                         + directions[f.level.emitterDirections[e]])
            parts.append(ends[beam.end] ?? "")
            parts.append("final " + hue(beam.hue))
            return parts.joined(separator: ", ")
        }

        /// The reading without its label of a part name ("prism k", "fruit i" or "lantern e").
        static func value(_ f: Facts, _ name: String) -> String {
            let (kind, i): (String, Int) = split(name)
            switch kind {
            case "prism": return prism(f, i)
            case "fruit": return fruit(f, i)
            case "lantern": return lantern(f, i)
            default: return ""
            }
        }

        /// "Prism k", "Fruit i" or "Lantern e".
        static func label(_ name: String) -> String { String(name.prefix(1)).uppercased() + String(name.dropFirst()) }

        /// The full reading of a part name, "leaf l" included.
        static func reading(_ f: Facts, _ name: String) -> String {
            let (kind, i): (String, Int) = split(name)
            if kind == "leaf" { return "Leaf " + place(f.level.leafCells[i]) + ", blocks light" }
            return label(name) + " " + value(f, name)
        }

        static func split(_ name: String) -> (String, Int) {
            let words: [Substring] = name.split(separator: " ")
            guard words.count == 2, let i = Int(words[1]) else { return ("", 0) }
            return (String(words[0]), i)
        }

        /// The text after a check that did not solve: the first list of the judgement that is not empty.
        static func unripe(_ f: Facts) -> String {
            if let i = f.indices("dark").first { return notSolved + "fruit \(i) is dark" }
            if let i = f.indices("bruised").first { return notSolved + "fruit \(i) is bruised" }
            guard let e = f.lost.first else { return SceneAnnouncements.solved }
            return notSolved + "the beam of lantern \(e) is lost"
        }

        /// Shared texts named by "@<name>"; any other text is itself.
        static func resolve(_ texts: [String]) -> [String] {
            let shared: [String: String] = [
                "@levelEndedSolved": SceneAnnouncements.levelEnded(failed: false),
                "@notPossible": SceneAnnouncements.notPossible,
                "@noMovesLeft": SceneAnnouncements.noMovesLeft,
                "@nothingToUndo": SceneAnnouncements.nothingToUndo,
                "@nothingToRedo": SceneAnnouncements.nothingToRedo,
            ]
            var out: [String] = []
            for text in texts { out.append(shared[text] ?? text) }
            return out
        }
    }

    // MARK: Oracle 3 — the cells and the ray test

    /// The world centre of a cell from the layout rule of R03-G17-04, written again: pitch 1, layers 0.70 up.
    static func centre(_ level: Level, _ cell: [Int]) -> Vec3 {
        let x: Double = Double(cell[0]) - Double(level.size[0] - 1) / 2
        let z: Double = Double(level.size[1] - 1) / 2 - Double(cell[1])
        return Vec3(x, 0.70 + Double(cell[2]), z)
    }

    /// The cell of an object by its pick id.
    static func cell(_ level: Level, _ id: Int) -> [Int] {
        switch id / 100 {
        case 1: return level.prismCells[id - 100]
        case 2: return level.fruitCells[id - 200]
        case 3: return level.emitterCells[id - 300]
        default: return level.leafCells[id - 400]
        }
    }

    /// "prism k", "fruit i", "lantern e" or "leaf l" of a pick id.
    static func name(_ id: Int) -> String {
        let kinds: [String] = ["", "prism", "fruit", "lantern", "leaf"]
        return kinds[min(id / 100, 4)] + " \(id % 100)"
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
                let box: (low: Vec3, high: Vec3) = PhotonOrchardInteractionTests.bounds(Array(corners[k..<end]))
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
        typealias Tests = PhotonOrchardInteractionTests

        /// Prisms, fruits, lanterns and leaves.
        var pieces: [Piece] = []
        /// The ground slab: it stops a ray only for an eye below its top.
        var ground: Piece = Piece(id: 901, name: "none", corners: [])
        /// The beams, for the depth tests only: a touch passes through them.
        var beams: [Piece] = []

        init(_ snapshot: Snapshot, _ level: Level) {
            for part in snapshot.parts {
                let mesh: Mesh = part.mesh
                switch part.kind {
                case .prism: add(mesh, [100 + part.index], level)
                case .fruits: add(mesh, Array(200..<(200 + level.fruitCells.count)), level)
                case .emitters: add(mesh, Array(300..<(300 + level.emitterCells.count)), level)
                case .foliage: add(mesh, Array(400..<(400 + level.leafCells.count)), level)
                case .ground: ground = Piece(id: 901, name: "none", corners: Self.corners(mesh))
                case .beam: beams.append(Piece(id: 800 + part.index, name: "beam", corners: Self.corners(mesh)))
                case .flares: break
                }
            }
        }

        static func corners(_ mesh: Mesh) -> [Vec3] {
            var out: [Vec3] = []
            for index in mesh.indices { out.append(mesh.positions[Int(index)]) }
            return out
        }

        /// Every triangle of `mesh` goes to the object of `ids` whose cell centre is nearest to its centroid.
        private mutating func add(_ mesh: Mesh, _ ids: [Int], _ level: Level) {
            let all: [Vec3] = Self.corners(mesh)
            var centres: [Vec3] = []
            for id in ids { centres.append(Tests.centre(level, Tests.cell(level, id))) }
            var own: [[Vec3]] = Array(repeating: [], count: ids.count)
            for k in stride(from: 0, to: all.count, by: 3) {
                let middle: Vec3 = (all[k] + all[k + 1] + all[k + 2]) / 3
                var best: Int = 0
                for i in 1..<max(ids.count, 1) where (centres[i] - middle).length < (centres[best] - middle).length {
                    best = i
                }
                own[best] += [all[k], all[k + 1], all[k + 2]]
            }
            for (i, id) in ids.enumerated() { pieces.append(Piece(id: id, name: Tests.name(id), corners: own[i])) }
        }

        func piece(_ id: Int) -> Piece? {
            for piece in pieces where piece.id == id { return piece }
            return nil
        }

        /// The piece whose surface is nearest in depth at `p`; the ground counts only for an eye below y 0.10.
        func surface(_ p: Vec2, _ view: View) -> Piece? {
            guard let ray = view.ray(p) else { return nil }
            var best: Piece? = nil
            var nearest: Double = Double.infinity
            for piece in view.camera.eye.y < 0.10 ? pieces + [ground] : pieces {
                guard let t = piece.entry(ray.o, ray.d), t < nearest else { continue }
                best = piece
                nearest = t
            }
            return best
        }

        /// What a touch at `p` must name: the surface, else the nearest prism, fruit or lantern within 22 points,
        /// else "none".
        func name(_ p: Vec2, _ view: View) -> String {
            if let hit = surface(p, view) { return hit.name }
            var best: String = "none"
            var nearest: Double = Tests.touchRadius
            for piece in pieces where piece.id < 400 {
                let distance: Double = piece.screenDistance(p, view)
                if distance < nearest {
                    best = piece.name
                    nearest = distance
                }
            }
            return best
        }

        /// Whether the ray through `p` meets the slab.
        func overGround(_ p: Vec2, _ view: View) -> Bool {
            guard let ray = view.ray(p) else { return false }
            return ground.entry(ray.o, ray.d) != nil
        }

        /// A projected triangle centroid of piece `id` that the ray test names as that piece and that lies within
        /// `range` points of `from`: the nearest one, or the farthest.
        func touchPoint(_ id: Int, from: Vec2, range: ClosedRange<Double>, farthest: Bool, _ view: View) -> Vec2? {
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
                if surface(item.point, view)?.id == id { return item.point }
            }
            return nil
        }
    }

    /// The own far-to-near order of the prism bodies: squared distance from `eye`, equal distances in index order.
    static func farToNear(_ level: Level, eye: Vec3) -> [Int] {
        var order: [Int] = []
        for k in 0..<level.prismCells.count {
            let away: Vec3 = centre(level, level.prismCells[k]) - eye
            var place: Int = order.count
            while place > 0 {
                let before: Vec3 = centre(level, level.prismCells[order[place - 1]]) - eye
                if before.dot(before) >= away.dot(away) { break }
                place -= 1
            }
            order.insert(k, at: place)
        }
        return order
    }

    /// A grid point the oracle names empty, the first from the top left.
    static func emptyPoint(_ rig: Rig, _ viewport: Vec2) throws -> Vec2 {
        let view: View = rig.view(viewport)
        for i in 0..<289 {
            let u: Double = Double(i % 17) / 16
            let v: Double = Double(i / 17) / 16
            let p: Vec2 = Vec2(30 + (viewport.x - 60) * u, 30 + (viewport.y - 60) * v)
            if rig.oracle.name(p, view) == "none" { return p }
        }
        throw FixtureError.missing("an empty point")
    }

    // MARK: Rig — the presenter's side

    struct Rig {
        typealias Tests = PhotonOrchardInteractionTests

        let level: Level
        let cache: PhotonSceneCache
        var play: Play
        var snapshot: Snapshot
        var oracle: Oracle
        var interaction: PhotonOrchardInteraction
        var tick: Int
        var clock: Double = 0
        var sent: [String] = []
        var refusals: [String] = []
        var feedback: [OrchardFeedback] = []
        var cameraMoved: Bool = false
        /// The camera limits the player reached: "pitch low", "yaw high", …
        var reached: Set<String> = []
        /// Breaches of the output contract: more than one action, an output that disagrees with the controller, an
        /// orbit outside its limits, a camera drag or pinch off its rate.
        var problems: [String] = []
        /// The least and the largest camera distance: 1.2 r and max(4 r, d · 4 ÷ 2.2) with the first view's d.
        let near: Double
        let far: Double

        init(_ level: Level, setup: [String] = [], viewport: Vec2 = Tests.phone) throws {
            self.level = level
            play = try Tests.played(level, setup)
            cache = PhotonSceneCache(level: level)
            snapshot = try cache.snapshot(setting: play.setting, tier: 0)
            oracle = Oracle(snapshot, level)
            let aspect: Double = viewport.x / viewport.y
            interaction = PhotonOrchardInteraction(level: level, snapshot: snapshot, aspect: aspect)
            tick = (play.tick ?? 0) + 1
            let r: Double = snapshot.boundsRadius
            var first: Double = 2.2 * r
            if aspect < 1 { first = 2.2 * r * 0.5 / sin(atan(tan(Double.pi / 6) * max(aspect, 0.25))) }
            near = 1.2 * r
            far = max(4 * r, first * 4 / 2.2)
        }

        var facts: Facts { Facts(level, play.setting) }
        var selection: String { Tests.text(interaction.selection) }
        var pending: String { Tests.text(interaction.pending) }
        var spoken: [String] { Tests.spoken(feedback) }
        var cues: [String] { Tests.cues(feedback) }
        var preview: PhotonSetting? { interaction.previewSetting(play) }
        func view(_ viewport: Vec2 = Tests.phone) -> View { View(interaction.camera, viewport) }

        /// The projected centre of prism `k`'s ring.
        func ringCentre(_ k: Int, _ viewport: Vec2 = Tests.phone) throws -> Vec2 {
            try #require(view(viewport).screen(Tests.centre(level, level.prismCells[k])), "\(level.id) prism \(k)")
        }

        /// A visible point of prism `k` at least 9 points from its ring's centre, the farthest; nil when hidden.
        func seenPrism(_ k: Int, _ viewport: Vec2 = Tests.phone) throws -> Vec2? {
            oracle.touchPoint(100 + k, from: try ringCentre(k, viewport), range: 9...1e6, farthest: true,
                              view(viewport))
        }

        func prismPoint(_ k: Int, _ viewport: Vec2 = Tests.phone) throws -> Vec2 {
            try #require(try seenPrism(k, viewport), "\(level.id): no visible point of prism \(k)")
        }

        /// The visible point of prism `k` nearest to its ring's centre on a grid of one point, within 7 of it. (Its
        /// triangles are larger than that, so their centroids do not serve.)
        func centrePoint(_ k: Int) throws -> Vec2 {
            let centre: Vec2 = try ringCentre(k)
            let view: View = self.view()
            var best: Vec2? = nil
            for i in 0..<225 {
                let offset: Vec2 = Vec2(Double(i % 15) - 7, Double(i / 15) - 7)
                guard offset.length <= 7, offset.length < best.map({ (p: Vec2) -> Double in (p - centre).length }) ?? 8
                else { continue }
                if oracle.surface(centre + offset, view)?.id == 100 + k { best = centre + offset }
            }
            return try #require(best, "\(level.id): no visible point at the centre of prism \(k)")
        }

        /// The visible point of piece `id` nearest to its projected cell centre; nil when the piece is hidden.
        func seen(_ id: Int) -> Vec2? {
            let view: View = self.view()
            guard let from = view.screen(Tests.centre(level, Tests.cell(level, id))) else { return nil }
            return oracle.touchPoint(id, from: from, range: 0...1e6, farthest: false, view)
        }

        @discardableResult
        mutating func touch(_ phase: PointerPhase, _ p: Vec2, id: Int = 1, gap: Double = Tests.moveGap,
                            viewport: Vec2 = Tests.phone) throws -> Output {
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
        mutating func orbit(from: Vec2, by delta: Vec2, count: Int = 5, viewport: Vec2 = Tests.phone,
                            gap: Double = 1) throws {
            var yaw: Double = interaction.orbit.yaw
            var pitch: Double = interaction.orbit.pitch
            var counted: Vec2 = Vec2(0, 0)
            try touch(.began, from, gap: gap, viewport: viewport)
            for p in Tests.linePath(from, delta, count: count) {
                let total: Vec2 = p - from
                if counted.length > 0 || total.length > 10 {
                    yaw = min(max(yaw + (total.x - counted.x) * Tests.perPoint, 0.6 - Double.pi), 0.6 + Double.pi)
                    pitch = min(max(pitch - (total.y - counted.y) * Tests.perPoint, -1.2), 1.2)
                    counted = total
                }
                try touch(.moved, p, viewport: viewport)
                let off: Double = max(abs(interaction.orbit.yaw - yaw), abs(interaction.orbit.pitch - pitch))
                if off > 1e-9 { problems.append("a drag to \(total) is \(off) rad off") }
            }
            try touch(.ended, from + delta, viewport: viewport)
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

        mutating func doubleTap(_ p: Vec2, viewport: Vec2 = Tests.phone, gap: Double = 1) throws {
            try touch(.began, p, gap: gap, viewport: viewport)
            for phase in [PointerPhase.ended, PointerPhase.began, PointerPhase.ended] {
                try touch(phase, p, gap: 0.05, viewport: viewport)
            }
        }

        @discardableResult
        mutating func key(_ command: OrchardKeyCommand) throws -> Output {
            try settle(interaction.command(command, play: play, tick: tick))
        }

        @discardableResult
        mutating func adjust(_ action: ControlAction, _ id: Int) throws -> Output {
            try settle(interaction.accessibility(action, control: id, play: play, tick: tick))
        }

        /// Next prism until prism `k` is selected (at most one round).
        mutating func select(prism k: Int) throws {
            for _ in 0..<level.prismCells.count where selection != "prism \(k)" { try key(.nextPrism) }
            #expect(selection == "prism \(k)", "next prism reaches prism \(k)")
        }

        @discardableResult
        mutating func settle(_ output: Output) throws -> Output {
            feedback += output.feedback
            cameraMoved = cameraMoved || output.cameraChanged
            if output.actions.count > 1 { problems.append("\(output.actions.count) actions") }
            if output.selection != interaction.selection || output.pending != interaction.pending {
                problems.append("the output's selection or pending turn is not the controller's")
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
                if play.setting != snapshot.setting {
                    snapshot = try cache.snapshot(setting: play.setting, tier: 0)
                    oracle = Oracle(snapshot, level)
                }
                feedback += interaction.accepted(action, play: play)
            case .failure(let rejection):
                refusals.append(rejection.reason.rawValue)
                feedback += interaction.rejected(rejection, action: action, play: play)
            }
        }
    }

    // MARK: Text forms

    static func text(_ selection: OrchardSelection?) -> String {
        switch selection {
        case .prism(let k)?: return "prism \(k)"
        case .fruit(let i)?: return "fruit \(i)"
        case .lantern(let e)?: return "lantern \(e)"
        case nil: return "none"
        }
    }

    static func text(_ pick: OrchardPick) -> String {
        switch pick {
        case .control(.prism(let k)): return "prism \(k)"
        case .control(.fruit(let i)): return "fruit \(i)"
        case .control(.lantern(let e)): return "lantern \(e)"
        case .control(.leaf(let l)): return "leaf \(l)"
        case .blocker: return "blocker"
        case .none: return "none"
        }
    }

    static func text(_ pending: OrchardPendingTurn?) -> String {
        guard let pending else { return "none" }
        return "p\(pending.prism) " + signed(pending.count)
    }

    static func signed(_ value: Int) -> String { value > 0 ? "+\(value)" : "\(value)" }

    static func text(_ action: Action) -> String {
        switch action {
        case .turn(let prism, let direction, let tick): return prism + " " + signed(direction) + " \(tick)"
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
        default: return .turn(prism: words[0], direction: try #require(Int(words[1])), tick: tick)
        }
    }

    static func actions(_ texts: [String]) throws -> [Action] {
        var out: [Action] = []
        for text in texts { out.append(try action(text)) }
        return out
    }

    static func spoken(_ feedback: [OrchardFeedback]) -> [String] {
        var out: [String] = []
        for case .announce(let text) in feedback { out.append(text) }
        return out
    }

    /// The visible cues (a refusal without one carries `none`).
    static func cues(_ feedback: [OrchardFeedback]) -> [String] {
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

    /// `setting` with prism `prism` turned by the rules.
    static func turned(_ level: Level, _ setting: PhotonSetting, _ prism: Int, _ step: Int) throws -> PhotonSetting {
        let turn: DialTurn = try #require(DialTurn(control: prism, direction: step))
        return try #require(PhotonOrchardField.turned(level, setting, turn))
    }

    static func command(_ name: String) throws -> OrchardKeyCommand {
        let table: [String: OrchardKeyCommand] = ["undo": .undo, "redo": .redo]
        return try #require(table[name], "command \(name)")
    }

    // MARK: Sweeps

    /// Moves from `from` round prism `k`'s ring: the point under the finger in the plane through the cell centre
    /// across (1, 1, 1) turns about that axis, right-handed for +1, until the image has moved `points` points (about 6
    /// a move).
    static func ringPath(_ rig: Rig, _ k: Int, from: Vec2, direction: Int, points: Double = 30) throws -> [Vec2] {
        let view: View = rig.view()
        let centre: Vec3 = Self.centre(rig.level, rig.level.prismCells[k])
        let ray: (o: Vec3, d: Vec3) = try #require(view.ray(from))
        let along: Double = axis.dot(centre - ray.o) / axis.dot(ray.d)
        let arm: Vec3 = ray.o + ray.d * along - centre
        let across: Vec3 = axis.cross(arm)
        var angle: Double = 0
        var out: [Vec2] = []
        var last: Vec2 = from
        var total: Double = 0
        var since: Double = 0
        while total < points {
            angle += Double(direction) * Double.pi / 720
            let p: Vec3 = centre + arm * cos(angle) + across * sin(angle)
            let image: Vec2 = try #require(view.screen(p))
            let step: Double = (image - last).length
            total += step
            since += step
            last = image
            if since >= 6 || total >= points {
                out.append(image)
                since = 0
            }
        }
        return out
    }

    /// The oracle's own ring travel of a finger from `from` along `path`: the tangential part of every move about the
    /// image of the cell centre, positive counter-clockwise about (1, 1, 1); a move that ends within 8 points of that
    /// image counts 0.
    static func ringTravel(_ rig: Rig, _ k: Int, from: Vec2, _ path: [Vec2]) throws -> Double {
        let middle: Vec3 = Self.centre(rig.level, rig.level.prismCells[k])
        let centre: Vec2 = try rig.ringCentre(k)
        // Seen from the tip of the axis, counter-clockwise is counter-clockwise on screen; the cross product of the
        // y-down screen is negative there.
        let sense: Double = axis.dot(rig.interaction.camera.eye - middle) > 0 ? -1 : 1
        var travel: Double = 0
        var last: Vec2 = from
        for p in path {
            let arm: Vec2 = p - centre
            if arm.length >= deadZone { travel += sense * arm.cross(p - last) / arm.length }
            last = p
        }
        return travel
    }

    /// `count` moves from `from` to `from` + `delta` in a straight line.
    static func linePath(_ from: Vec2, _ delta: Vec2, count: Int = 5) -> [Vec2] {
        var out: [Vec2] = []
        for i in 1...count { out.append(from + delta * (Double(i) / Double(count))) }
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
        let setup: [String]?
        let intent: Intent?
        let note: String
        let steps: [Step]
        let expect: Expect
    }

    struct Intent: Decodable, Sendable {
        let prism: Int
        let direction: Int
    }

    struct Step: Decodable, Sendable {
        let op: String
        let id: Int?
        let phase: String?
        let at: String?
        let t: Double?
        let prism: Int?
        let direction: Int?
        let path: String?
        let points: Double?
        let by: [Double]?
        let factor: Double?
        let name: String?
        let action: String?
        let n: Int?
        let selection: String?
        let pending: String?
    }

    struct Expect: Decodable, Sendable {
        let actions: [String]
        let moves: Int
        let fingerprint: String
        let cues: [String]
        let texts: [String]
        let cameraMoved: Bool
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

    static func transcripts(_ kinds: [String]) throws -> [Spec] {
        var out: [Spec] = []
        for spec in try fixture.get().transcripts where kinds.contains(spec.kind) { out.append(spec) }
        return out
    }

    /// The path of a sweep step from `last`; `moves` are the points of the touch so far.
    static func path(_ step: Step, _ rig: Rig, last: Vec2, moves: [Vec2], tag: String) throws -> [Vec2] {
        let prism: Int = try #require(step.prism)
        let direction: Int = try #require(step.direction)
        let points: Double = try #require(step.points)
        let arm: Double = (last - (try rig.ringCentre(prism))).length
        switch step.path {
        case "ring":
            let path: [Vec2] = try ringPath(rig, prism, from: last, direction: direction, points: points)
            let travel: Double = try ringTravel(rig, prism, from: last, path)
            #expect(arm >= deadZone, "\(tag): \(arm) points from the centre")
            #expect(travel * Double(direction) > 14, "\(tag): over half a step of travel (\(travel))")
            return path
        case "right", "left":
            #expect(arm < deadZone, "\(tag): \(arm) points from the centre")
            #expect((step.path == "right") == (direction == 1), "\(tag): right is +1")
            return linePath(last, Vec2(Double(direction) * points, 0))
        case "back":
            return Array(moves.dropLast().reversed())
        default:
            throw FixtureError.missing("path of \(tag)")
        }
    }

    /// Plays `spec` on a fresh rig. `trace` holds every output, for the replay comparison.
    static func run(_ spec: Spec) throws -> (rig: Rig, trace: [Output]) {
        var rig: Rig = try Rig(try level(spec.level), setup: spec.setup ?? [])
        var trace: [Output] = []
        var last: Vec2 = Vec2(0, 0)
        var moves: [Vec2] = []
        for (index, step) in spec.steps.enumerated() {
            let tag: String = "\(spec.name) step \(index)"
            if let t = step.t { rig.clock = t - moveGap }
            switch step.op {
            case "pointer":
                let words: [Substring] = (step.at ?? "").split(separator: " ")
                if words.first == "prism" {
                    let k: Int = try #require(Int(words[1]))
                    last = words.count == 3 ? try rig.centrePoint(k) : try rig.prismPoint(k)
                } else if step.at != "here" {
                    throw FixtureError.missing("point of \(tag)")
                }
                let phase: PointerPhase = step.phase == "began" ? .began : .ended
                if phase == .began { moves = [last] }
                trace.append(try rig.touch(phase, last, id: step.id ?? 1))
            case "sweep":
                let path: [Vec2] = try Self.path(step, rig, last: last, moves: moves, tag: tag)
                moves += path
                for p in path {
                    let output: Output = try rig.touch(.moved, p)
                    #expect(output.actions.isEmpty, "\(tag): no action before the release")
                    trace.append(output)
                }
                last = try #require(path.last)
            case "drag":
                let by: [Double] = try #require(step.by)
                let start: Vec2 = try emptyPoint(rig, phone)
                try rig.orbit(from: start, by: Vec2(by[0], by[1]), count: 20, gap: moveGap)
            case "pinch":
                try rig.pinch(try emptyPoint(rig, phone), factor: try #require(step.factor), gap: moveGap)
            case "doubleTap":
                try rig.doubleTap(try emptyPoint(rig, phone), gap: moveGap)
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
        }
        return (rig, trace)
    }

    /// The checks every transcript shares; the stored fingerprint, a fresh Core play and the played transcript agree.
    static func check(_ spec: Spec, _ rig: Rig) throws {
        let expect: Expect = spec.expect
        let fresh: Play = try played(rig.level, (spec.setup ?? []) + expect.actions)
        #expect(rig.sent == expect.actions, "\(spec.name): sent")
        #expect(rig.play.moves == expect.moves && fresh.moves == expect.moves, "\(spec.name): moves")
        #expect(rig.play.fingerprint == expect.fingerprint, "\(spec.name): the stored fingerprint")
        #expect(fresh.fingerprint == expect.fingerprint, "\(spec.name): the Core's fingerprint")
        #expect(rig.cues == expect.cues, "\(spec.name): cues")
        #expect(rig.spoken == Words.resolve(expect.texts), "\(spec.name): texts")
        #expect(rig.cameraMoved == expect.cameraMoved, "\(spec.name): camera")
        #expect(rig.problems.isEmpty, "\(spec.name): \(rig.problems)")
        #expect(rig.interaction.pending == nil && rig.preview == nil, "\(spec.name): nothing pending at the end")
    }

    // MARK: T-R03G1706-021 — the frame, settings, pickables, targets and fail-closed parts

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1 && fixture.viewport == [390, 844] && fixture.stepTravel == 24)
        #expect(OrchardInputSettings.standard.stepTravel == fixture.stepTravel)
        var names: Set<String> = []
        var counts: [String: Int] = [:]
        for spec in fixture.transcripts {
            #expect(names.insert(spec.name).inserted, "unique name \(spec.name)")
            #expect(!spec.note.isEmpty && !spec.steps.isEmpty && spec.expect.fingerprint.count == 64, "\(spec.name)")
            counts[spec.kind, default: 0] += 1
            #expect((spec.intent != nil) == Self.parityKinds.contains(spec.kind), "\(spec.name): intent")
            var now: Double = 0
            for step in spec.steps {
                guard let t = step.t else { continue }
                #expect(t > now, "\(spec.name): times grow")
                // A sweep makes about points ÷ 6 moves and twice that bounds its end; every other step ends in 0.5 s.
                now = t + Self.moveGap * (step.points ?? 0) / 3
                if step.op == "drag" || step.op == "pinch" || step.op == "doubleTap" { now += 0.5 }
            }
        }
        #expect(names.count == 38)
        var wanted: [String: Int] = ["plus": 4, "long": 4, "returned": 4, "minus": 4, "screen": 2, "opposite": 1]
        wanted["interrupted"] = 3
        wanted["pinned"] = 1
        wanted["refusal"] = 9
        wanted["camera"] = 6
        #expect(counts == wanted, "\(counts)")
    }

    /// One row of the level facts of tasks.md §Fixtures.
    struct FactRow {
        let id: String
        /// Prisms, fruits, lanterns, leaves.
        let counts: [Int]
        let pinned: [Int]
        let start: [Int]
        let budget: Int
        let states: [String]
        /// "lantern:end" of every lost beam.
        let lost: [String]
    }

    static let factRows: [FactRow] = [
        FactRow(id: "po-001", counts: [1, 1, 1, 0], pinned: [], start: [2], budget: 5, states: ["dark"],
                lost: ["0:out"]),
        FactRow(id: "po-021", counts: [4, 1, 1, 0], pinned: [1, 2, 3], start: [1, 0, 0, 5], budget: 7,
                states: ["dark"], lost: ["0:out"]),
        FactRow(id: "po-041", counts: [3, 1, 1, 0], pinned: [2], start: [2, 0, 2], budget: 8, states: ["dark"],
                lost: ["0:out"]),
        FactRow(id: "po-061", counts: [4, 2, 2, 3], pinned: [2, 3], start: [5, 4, 0, 1], budget: 8,
                states: ["dark", "ripe"], lost: ["0:emitter"]),
        FactRow(id: "po-067", counts: [5, 2, 2, 1], pinned: [0, 3, 4], start: [5, 3, 4, 4, 5], budget: 7,
                states: ["dark", "bruised"], lost: ["1:out"]),
        FactRow(id: "po-081", counts: [4, 2, 2, 4], pinned: [0], start: [0, 5, 3, 1], budget: 9,
                states: ["dark", "dark"], lost: ["0:out", "1:out"]),
        FactRow(id: "po-084", counts: [7, 3, 3, 1], pinned: [0, 4, 5, 6], start: [0, 4, 3, 4, 0, 4, 5], budget: 8,
                states: ["dark", "dark", "ripe"], lost: ["0:out", "1:out"]),
        FactRow(id: "r03-g17-cx-twin", counts: [1, 1, 2, 0], pinned: [], start: [0], budget: 6, states: ["bruised"],
                lost: []),
        FactRow(id: "r03-g17-cx-loop", counts: [2, 1, 2, 0], pinned: [1], start: [4, 4], budget: 6, states: ["ripe"],
                lost: ["0:out"]),
    ]

    @Test func levelFactsMatchTheFixture() throws {
        for row in Self.factRows {
            let level: Level = try Self.level(row.id)
            let counts: [Int] = [level.prismCells.count, level.fruitCells.count, level.emitterCells.count,
                                 level.leafCells.count]
            #expect(counts == row.counts && level.pinned == row.pinned, "\(row.id): objects")
            #expect(level.prismDirections == row.start && level.budget == row.budget, "\(row.id): start and budget")
            let f: Facts = Facts(level, level.startSetting)
            var lost: [String] = []
            for e in f.lost { lost.append("\(e):" + f.beams[e].end) }
            #expect(f.states == row.states && lost == row.lost, "\(row.id): \(f.states) \(lost)")
            #expect(!f.solved, "\(row.id): no start solves")
            // The rules agree with the table, not only the oracle.
            let judged: PhotonJudgement = PhotonOrchardField.physicalJudge(level, level.startSetting)
            let own: PhotonJudgement = .unripe(dark: f.indices("dark"), bruised: f.indices("bruised"), lost: f.lost)
            #expect(judged == own, "\(row.id): judgement")
        }
        let twin: Level = try Self.twinLevel()
        #expect(PhotonOrchardField.judge(twin, twin.startSetting) == .impossible)
        let five: Level = try Self.level("po-005")
        let six: Level = try Self.level("po-006")
        #expect(five.prismDirections == six.prismDirections && five.fingerprint != six.fingerprint)
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: OrchardInputSettings = OrchardInputSettings.standard
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5)
        _ = try OrchardInputSettings(stepTravel: 8, touchRadius: 22, highlightGain: 0)
        _ = try OrchardInputSettings(stepTravel: 64, touchRadius: 44, highlightGain: 1)
        let names: [String] = ["stepTravel", "touchRadius", "highlightGain"]
        let bad: [[Double]] = [[7.9, 64.1], [21.9, 44.1], [-0.1, 1.1]]
        for field in 0..<3 {
            for value in bad[field] + [Double.nan, Double.infinity, -Double.infinity] {
                var values: [Double] = [24, 22, 0.5]
                values[field] = value
                var refusal: OrchardInputError? = nil
                do {
                    _ = try OrchardInputSettings(stepTravel: values[0], touchRadius: values[1],
                                                 highlightGain: values[2])
                } catch {
                    refusal = error as OrchardInputError
                }
                guard case .setting(let name, let found)? = refusal else {
                    Issue.record("\(names[field]) \(value) was accepted")
                    continue
                }
                #expect(name == names[field] && (found == value || (found.isNaN && value.isNaN)))
                #expect(refusal?.reasonCode == "r3-g17.input")
            }
        }
    }

    static func ids(_ snapshot: Snapshot, _ level: Level) -> [Int] {
        Picking.pickables(snapshot, level: level).map(\.id).sorted()
    }

    /// The ids of a level's objects by kind, prisms first.
    static func blocks(_ level: Level) -> [[Int]] {
        [Array(100..<(100 + level.prismCells.count)), Array(200..<(200 + level.fruitCells.count)),
         Array(300..<(300 + level.emitterCells.count)), Array(400..<(400 + level.leafCells.count))]
    }

    /// `s` with the meshes of `doubled` kinds merged with themselves (their coding then fails, the surface stays) and
    /// one triangle less in the foliage when `cut` (it then no longer divides into equal leaves).
    static func forged(_ s: Snapshot, _ doubled: [PhotonPartKind], cut: Bool = false) throws -> Snapshot {
        var parts: [PhotonScenePart] = []
        for part in s.parts {
            var mesh: Mesh = part.mesh
            if doubled.contains(part.kind) { mesh = try Mesh.merged([part.mesh, part.mesh]) }
            if cut && part.kind == .foliage {
                mesh = part.mesh.subMesh(triangles: Array(1..<(part.mesh.indices.count / 3)))
            }
            parts.append(PhotonScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh,
                                         records: part.records))
        }
        return Snapshot(levelFingerprint: s.levelFingerprint, setting: s.setting, tier: s.tier,
                        detailTier: s.detailTier, parts: parts, beams: s.beams, prisms: s.prisms, fruits: s.fruits,
                        judgement: s.judgement, vertexCount: s.vertexCount, drawCalls: s.drawCalls,
                        boundsCentre: s.boundsCentre, boundsRadius: s.boundsRadius)
    }

    /// The index count of the pickable `id`, nil when it is missing or no mesh.
    static func indexCount(_ list: [Pickable], _ id: Int) -> Int? {
        for item in list where item.id == id {
            if case .mesh(let mesh) = item.shape { return mesh.indices.count }
        }
        return nil
    }

    @Test func pickablesCoverEveryPiece() throws {
        #expect(Picking.prismBase == 100 && Picking.fruitBase == 200 && Picking.lanternBase == 300)
        #expect(Picking.leafBase == 400 && Picking.blockerID == 900 && Picking.groundID == 901)
        let pieces: [(id: String, count: Int)] = [
            ("po-001", 3), ("po-021", 6), ("po-041", 5), ("po-061", 11), ("po-067", 10), ("po-081", 12), ("po-084", 14),
        ]
        for (id, count) in pieces {
            let level: Level = try Self.level(id)
            let snapshot: Snapshot = try PhotonOrchardSceneCompiler.compile(level, setting: level.startSetting, tier: 0)
            let list: [Pickable] = Picking.pickables(snapshot, level: level)
            let blocks: [[Int]] = Self.blocks(level)
            #expect(Self.ids(snapshot, level) == Array(blocks.joined()) && list.count == count, "\(id): one per object")
            let elements: [Int] = Picking.elementPickables(snapshot, level: level).map(\.id).sorted()
            #expect(elements == blocks[0] + blocks[1] + blocks[2], "\(id): leaves have no element")
            // Every piece holds the triangles of its own object and no other: the same count and the same box as the
            // triangles nearest to that object's cell.
            let oracle: Oracle = Oracle(snapshot, level)
            for item in list {
                guard case .mesh(let mesh) = item.shape, let own = oracle.piece(item.id) else {
                    Issue.record("\(id): piece \(item.id) is no mesh of the level")
                    continue
                }
                let found: (low: Vec3, high: Vec3) = Self.bounds(Oracle.corners(mesh))
                let wanted: (low: Vec3, high: Vec3) = Self.bounds(own.corners)
                #expect(mesh.indices.count == own.corners.count, "\(id) \(item.id): triangles")
                #expect(found.low == wanted.low && found.high == wanted.high, "\(id) \(item.id): box")
            }
            // The control ids, and nothing outside the level.
            for k in 0..<level.prismCells.count { #expect(Picking.id(.prism(k), level: level) == 100 + k) }
            for i in 0..<level.fruitCells.count { #expect(Picking.id(.fruit(i), level: level) == 200 + i) }
            for e in 0..<level.emitterCells.count { #expect(Picking.id(.lantern(e), level: level) == 300 + e) }
            for l in 0..<level.leafCells.count { #expect(Picking.id(.leaf(l), level: level) == 400 + l) }
            let outside: [OrchardControl] = [
                .prism(-1), .prism(level.prismCells.count), .fruit(level.fruitCells.count),
                .lantern(level.emitterCells.count), .leaf(level.leafCells.count),
            ]
            for control in outside { #expect(Picking.id(control, level: level) == nil, "\(id) \(control)") }
        }
        #expect(Level.maxPrisms + Level.maxFruits + Level.maxEmitters + Level.maxLeaves == 34)
        var most: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let snapshot: Snapshot = try PhotonOrchardSceneCompiler.compile(level, setting: level.startSetting, tier: 3)
            let found: [Int] = Self.ids(snapshot, level)
            #expect(found == Array(Self.blocks(level).joined()), "\(level.id)")
            most = max(most, found.count)
        }
        print("PROBE most pickables \(most)")
        #expect(most <= 34)
    }

    @Test func targetsOfEveryPick() throws {
        for row in Self.factRows {
            let level: Level = try Self.level(row.id)
            func target(_ pick: OrchardPick) -> TwistTarget<OrchardControl> { Picking.target(pick, level: level) }
            for k in 0..<row.counts[0] {
                let limit: Int = row.pinned.contains(k) ? 0 : 1
                #expect(target(.control(.prism(k))) == .control(.prism(k), twist: nil, limit: limit), "\(row.id) \(k)")
            }
            for i in 0..<row.counts[1] { #expect(target(.control(.fruit(i))) == .selectable(.fruit(i))) }
            for e in 0..<row.counts[2] { #expect(target(.control(.lantern(e))) == .selectable(.lantern(e))) }
            for l in 0..<row.counts[3] { #expect(target(.control(.leaf(l))) == .selectable(.leaf(l))) }
            #expect(target(.blocker) == .blocker)
            #expect(target(OrchardPick.none) == .empty)
        }
    }

    /// The controller's pick at `p` among `list`, as text.
    static func picked(_ rig: Rig, _ p: Vec2, _ list: [Pickable]) -> String {
        text(Picking.pick(at: p, viewport: phone, camera: rig.interaction.camera, pickables: list, level: rig.level,
                          snapshot: rig.snapshot, touchRadius: touchRadius))
    }

    /// The table of plan §Fail-closed paths.
    @Test func uncodedAndUncutPartsFailClosed() throws {
        // One fruit and one lantern: the uncoded part still names it.
        let one: Rig = try Rig(try Self.level("po-001"))
        let bare: Snapshot = try Self.forged(one.snapshot, [.emitters, .fruits, .prism])
        #expect(Self.ids(bare, one.level) == [100, 200, 300], "single objects keep their names")
        // Several: each uncoded part only blocks; the parts that fail share one id 900.
        var rig: Rig = try Rig(try Self.level("po-081"))
        let blocks: [[Int]] = Self.blocks(rig.level)
        let full: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level)
        let size: (Int) -> Int = { (block: Int) -> Int in
            var sum: Int = 0
            for id in blocks[block] { sum += Self.indexCount(full, id) ?? 0 }
            return sum
        }
        let cases: [(doubled: [PhotonPartKind], cut: Bool, ids: [Int], blocked: Int)] = [
            ([.emitters], false, blocks[0] + blocks[1] + blocks[3] + [900], 2 * size(2)),
            ([.fruits], false, blocks[0] + blocks[2] + blocks[3] + [900], 2 * size(1)),
            ([.emitters, .fruits], false, blocks[0] + blocks[3] + [900], 2 * size(1) + 2 * size(2)),
            ([], true, blocks[0] + blocks[1] + blocks[2] + [900], size(3) - 3),
            ([.emitters, .fruits], true, blocks[0] + [900], 2 * size(1) + 2 * size(2) + size(3) - 3),
            ([.prism], false, Array(blocks.joined()), 0),
        ]
        for (index, item) in cases.enumerated() {
            let snapshot: Snapshot = try Self.forged(rig.snapshot, item.doubled, cut: item.cut)
            let list: [Pickable] = Picking.pickables(snapshot, level: rig.level)
            #expect(list.map(\.id).sorted() == item.ids, "case \(index): \(list.map(\.id))")
            #expect((Self.indexCount(list, 900) ?? 0) == item.blocked, "case \(index): the blocker holds them all")
            if item.doubled == [.prism] {
                for k in 0..<4 { #expect(Self.picked(rig, try rig.prismPoint(k), list) == "prism \(k)") }
            }
        }
        // A touch on the blocker: silent, a drag orbits, no reach of 22 points; keys still name every lantern.
        let p: Vec2 = try #require(rig.seen(300))
        rig.snapshot = try Self.forged(rig.snapshot, [.emitters])
        let list: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level)
        #expect(Self.picked(rig, p, list) == "blocker")
        var alone: [Pickable] = []
        var named: [Pickable] = []
        for item in list where item.id == 900 {
            alone.append(item)
            named.append(Pickable(id: 300, shape: item.shape))
        }
        var near: Vec2 = p
        while Self.picked(rig, near, alone) == "blocker" && near.x < 389 { near = Vec2(near.x + 1, near.y) }
        #expect(Self.picked(rig, near, alone) == "none", "a near miss of the blocker is nothing")
        #expect(Self.picked(rig, near, named) == "lantern 0", "the same near miss of a lantern")
        try rig.tap(p)
        #expect(rig.feedback.isEmpty && rig.selection == "none", "a tap is silent")
        try rig.orbit(from: p, by: Vec2(60, 0))
        #expect(rig.cameraMoved && rig.sent.isEmpty && rig.feedback.isEmpty && rig.problems.isEmpty, "a drag orbits")
        for e in 0..<2 {
            try rig.key(.nextLantern)
            #expect(rig.selection == "lantern \(e)")
        }
    }

    // MARK: T-R03G1706-024 — sweeps (US1, SC-R03G1706-001)

    @Test func touchTranscripts() throws {
        // The table of T-R03G1706-024: the swept prism, its direction before and after.
        let table: [String: [Int]] = [
            "po-001-plus": [0, 2, 3], "po-001-long": [0, 2, 3], "po-001-returned": [0, 2, 2], "po-001-minus": [0, 2, 1],
            "po-021-plus": [0, 1, 2], "po-021-long": [0, 1, 2], "po-021-returned": [0, 1, 1], "po-021-minus": [0, 1, 0],
            "po-041-plus": [0, 2, 3], "po-041-long": [0, 2, 3], "po-041-returned": [0, 2, 2], "po-041-minus": [1, 0, 5],
            "po-081-plus": [1, 5, 0], "po-081-long": [1, 5, 0], "po-081-returned": [1, 5, 5], "po-081-minus": [3, 1, 0],
        ]
        let specs: [Spec] = try Self.transcripts(Self.parityKinds)
        for spec in specs {
            let row: [Int] = try #require(table[spec.name])
            let intent: Intent = try #require(spec.intent)
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            #expect(intent.prism == row[0] && rig.level.prismDirections[row[0]] == row[1], "\(spec.name): before")
            #expect(rig.play.setting.directions[row[0]] == row[2], "\(spec.name): after")
            // Only the accepted turn speaks: the turned prism's reading. A sweep selects without reading.
            var wanted: [String] = []
            var said: [String] = []
            if intent.direction != 0 {
                wanted.append("p\(intent.prism) " + Self.signed(intent.direction) + " 1")
                said.append(Words.reading(rig.facts, "prism \(intent.prism)"))
            }
            #expect(spec.expect.actions == wanted, "\(spec.name): the intent's one turn, or nothing")
            #expect(rig.spoken == said, "\(spec.name): spoken")
            #expect(rig.selection == "prism \(intent.prism)", "\(spec.name): the swept prism is selected")
            if spec.name == "po-001-plus" { #expect(rig.facts.states == ["ripe"], "+1 ripens po-001's fruit") }
        }
        #expect(specs.count == 16)
    }

    @Test func screenAndOppositeTranscripts() throws {
        let specs: [Spec] = try Self.transcripts(["screen", "opposite"])
        #expect(specs.count == 3)
        for spec in specs {
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            #expect(rig.sent == [spec.name == "screen-left" ? "p0 -1 1" : "p0 +1 1"], "\(spec.name)")
            guard spec.kind == "opposite" else { continue }
            let orbit: BoundedOrbit = rig.interaction.orbit
            #expect(abs(abs(orbit.yaw - 0.6) - Double.pi) < 1e-9 && orbit.pitch == 0.35, "half a turn, the same pitch")
            let away: Vec3 = rig.interaction.camera.eye - Self.centre(rig.level, rig.level.prismCells[0])
            #expect(Self.axis.dot(away) < 0, "the ring is seen from behind")
        }
    }

    @Test func interruptedSweepsSendNoTurn() throws {
        let specs: [Spec] = try Self.transcripts(["interrupted"])
        #expect(specs.count == 3)
        for spec in specs {
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            for text in rig.sent { #expect(text.hasPrefix("undo "), "\(spec.name): \(text)") }
            #expect(rig.sent.count == (spec.name == "interrupted-undo" ? 1 : 0), "\(spec.name)")
            #expect(rig.play.setting == rig.level.startSetting, "\(spec.name): the start setting")
        }
        // The same by a cancelled pointer, and by a second finger that goes on to pinch.
        for ending in ["cancelled", "pinch"] {
            var rig: Rig = try Rig(try Self.level("po-001"))
            let from: Vec2 = try rig.prismPoint(0)
            let path: [Vec2] = try Self.ringPath(rig, 0, from: from, direction: 1)
            let end: Vec2 = path[path.count - 1]
            try rig.drag(from, path, release: false)
            #expect(rig.pending == "p0 +1", "\(ending)")
            if ending == "pinch" {
                let second: Vec2 = end + Vec2(0, 120)
                try rig.touch(.began, second, id: 2)
                #expect(rig.pending == "none", "a second finger discards the turn")
                for p in Self.linePath(second, Vec2(0, 60)) { try rig.touch(.moved, p, id: 2) }
                #expect(rig.cameraMoved, "the pinch takes the camera")
                try rig.touch(.ended, second + Vec2(0, 60), id: 2)
                try rig.touch(.ended, end)
            } else {
                try rig.touch(.cancelled, end)
            }
            #expect(rig.sent.isEmpty && rig.pending == "none" && rig.play == Play(level: rig.level), "\(ending)")
            #expect(rig.spoken.isEmpty && rig.problems.isEmpty, "\(ending): \(rig.problems)")
        }
    }

    @Test func previewIsTurned() throws {
        // −z turned +1 shows +x; +x turned −1 shows −z.
        let cases: [(id: String, prism: Int, step: Int, before: Int, after: Int)] = [
            ("po-001", 0, 1, 2, 3), ("po-081", 1, 1, 5, 0), ("po-041", 1, -1, 0, 5),
        ]
        for (id, prism, step, before, after) in cases {
            var rig: Rig = try Rig(try Self.level(id))
            let turned: PhotonSetting = try Self.turned(rig.level, rig.play.setting, prism, step)
            #expect(rig.play.setting.directions[prism] == before && turned.directions[prism] == after, "\(id)")
            let play: Play = rig.play
            let from: Vec2 = try rig.prismPoint(prism)
            let path: [Vec2] = try Self.ringPath(rig, prism, from: from, direction: step)
            try rig.touch(.began, from, gap: 1)
            #expect(rig.preview == nil, "\(id): nothing pending at the touch-down")
            for p in path + path.dropLast().reversed() + [from] + path {
                let output: Output = try rig.touch(.moved, p)
                #expect(rig.preview == (output.pending == nil ? nil : turned), "\(id): the preview follows the count")
                if p == from { #expect(output.pending == nil, "\(id): back at the start nothing is pending") }
            }
            #expect(rig.preview == turned && rig.sent.isEmpty && rig.play == play, "\(id): previewed, not played")
            let other: Play = Play(level: try Self.level("po-021"))
            #expect(rig.interaction.previewSetting(other) == nil, "\(id): nil for a play of another level")
            try rig.touch(.ended, path[path.count - 1])
            #expect(rig.preview == nil && rig.play.setting == turned && rig.sent.count == 1, "\(id): released")
        }
    }

    /// All turnable prisms in three windows. A move that ends within 8 points of the ring's centre travels 0 by the
    /// contract; some pointer places of the 844 × 390 window lie there, and then the same move is made 12 points out.
    @Test func ringFollowsTheTurningOrder() throws {
        #expect(Picking.twistAxis == Vec3(1, 1, 1) && Picking.centreReach == 8)
        #expect(abs(Picking.twistRadius - 0.4 * (2.0 / 3.0).squareRoot()) < 1e-15)
        var rings: Int = 0
        var dead: Int = 0
        for entry in try Self.entries.get() {
            let level: Level = entry.level
            let snapshot: Snapshot = try PhotonOrchardSceneCompiler.compile(level, setting: level.startSetting, tier: 0)
            for viewport in [Self.phone, Self.wide, Self.tablet] {
                let camera: OrbitCamera = PhotonOrchardInteraction(level: level, snapshot: snapshot,
                                                                   aspect: viewport.x / viewport.y).camera
                let view: View = View(camera, viewport)
                for k in level.turnablePrisms {
                    let tag: String = "\(level.id) prism \(k) \(viewport.x)"
                    let centre: Vec3 = Self.centre(level, level.prismCells[k])
                    guard let twist = Picking.twist(prism: k, level: level, viewport: viewport, camera: camera),
                          let image = view.screen(centre) else {
                        Issue.record("\(tag): no ring")
                        continue
                    }
                    rings += 1
                    #expect(Self.axis.dot(camera.eye - centre) > 0 && twist.sense == 1, "\(tag): faces the eye")
                    #expect((twist.centre - image).length < 1e-9, "\(tag): centre")
                    for h in 0..<6 {
                        try Self.checkArc(twist, view, centre: centre, place: h, tag)
                        if try Self.checkPlace(twist, view, centre: centre, image: image, place: h, tag) { dead += 1 }
                    }
                }
                #expect(Picking.twist(prism: level.prismCells.count, level: level, viewport: viewport,
                                      camera: camera) == nil, "\(level.id): no such prism")
            }
        }
        print("PROBE rings \(rings) places in the dead centre \(dead)")
        #expect(rings == 540, "180 turnable prisms in three windows")
    }

    /// A right-handed arc of 60° of the ring from place `place` travels forward.
    static func checkArc(_ twist: RingTwist, _ view: View, centre: Vec3, place h: Int, _ tag: String) throws {
        let spoke: Vec3 = worldAxes[h] - axis * axis.dot(worldAxes[h])
        let arm: Vec3 = spoke * (0.4 * (2.0 / 3.0).squareRoot() / spoke.length)
        let across: Vec3 = axis.cross(arm)
        var last: Vec2 = try #require(view.screen(centre + arm))
        var travel: Double = 0
        for i in 1...12 {
            let angle: Double = Double(i) * Double.pi / 36
            let p: Vec2 = try #require(view.screen(centre + arm * cos(angle) + across * sin(angle)))
            travel += twist.travel(at: p, delta: p - last)
            last = p
        }
        #expect(travel > 0, "\(tag): the arc from place \(h) travels \(travel)")
    }

    /// The move from the image of pointer place `place` to the next one travels forward; true when that move ends in
    /// the dead centre, where it travels 0 and the move is repeated with both ends 12 points out or more.
    static func checkPlace(_ twist: RingTwist, _ view: View, centre: Vec3, image: Vec2, place h: Int,
                           _ tag: String) throws -> Bool {
        let from: Vec2 = try #require(view.screen(centre + worldAxes[h] * 0.4))
        let to: Vec2 = try #require(view.screen(centre + worldAxes[(h + 1) % 6] * 0.4))
        let travel: Double = twist.travel(at: to, delta: to - from)
        if (to - image).length >= deadZone {
            #expect(travel > 0, "\(tag): place \(h) to the next travels \(travel)")
            return false
        }
        #expect(travel == 0, "\(tag): the dead centre reads no travel")
        func outward(_ p: Vec2) -> Vec2 { image + (p - image) * max(1, 12 / (p - image).length) }
        let wide: Double = twist.travel(at: outward(to), delta: outward(to) - outward(from))
        #expect(wide > 0, "\(tag): place \(h) to the next, farther out, travels \(wide)")
        return true
    }

    /// A sweep that starts on one prism and ends over another turns the touched prism, by the travel about its ring.
    @Test func driftKeepsTheTouchedPrism() throws {
        let cases: [(id: String, prism: Int)] = [
            ("po-021", 0), ("po-041", 0), ("po-041", 1), ("po-061", 0), ("po-061", 1), ("po-081", 1), ("po-081", 2),
            ("po-081", 3),
        ]
        var turns: Int = 0
        var undecided: [String] = []
        for (id, prism) in cases {
            let base: Rig = try Rig(try Self.level(id))
            let from: Vec2 = try base.prismPoint(prism)
            let start: [Vec2] = try Self.ringPath(base, prism, from: from, direction: 1, points: 40)
            for other in 0..<base.level.prismCells.count where other != prism {
                let end: Vec2 = start[start.count - 1]
                let path: [Vec2] = start + Self.linePath(end, try base.prismPoint(other) - end, count: 8)
                let last: Vec2 = path[path.count - 1]
                #expect(base.oracle.name(last, base.view()) == "prism \(other)", "\(id): ends on prism \(other)")
                let travel: Double = try Self.ringTravel(base, prism, from: from, path)
                // Nearer to half a step (12 points) the count is a rounding question; no case is decided there.
                guard abs(travel) > 14 else {
                    undecided.append("\(id) \(prism) \(other)")
                    continue
                }
                var rig: Rig = base
                try rig.drag(from, path)
                let wanted: String = "p\(prism) " + (travel > 0 ? "+1 1" : "-1 1")
                #expect(rig.sent == [wanted] && rig.selection == "prism \(prism)", "\(id) \(prism) \(other): \(travel)")
                turns += 1
            }
        }
        print("PROBE drift \(turns) undecided \(undecided)")
        #expect(turns >= 11, "at least half of the 22 pairs decide")
    }

    @Test func resizeDuringASweepSendsOneAction() throws {
        var rig: Rig = try Rig(try Self.level("po-021"))
        let from: Vec2 = try rig.prismPoint(0)
        let path: [Vec2] = try Self.ringPath(rig, 0, from: from, direction: 1)
        let camera: OrbitCamera = rig.interaction.camera
        try rig.touch(.began, from, gap: 1)
        for (index, p) in path.enumerated() {
            let viewport: Vec2 = index < 2 ? Self.phone : Self.wide
            rig.interaction.reframe(viewport: viewport)
            try rig.touch(.moved, p, viewport: viewport)
        }
        #expect(rig.interaction.camera == camera && rig.pending == "p0 +1", "no reframe during a gesture")
        try rig.touch(.ended, path[path.count - 1], viewport: Self.wide)
        #expect(rig.sent == ["p0 +1 1"] && rig.problems.isEmpty)
        rig.interaction.reframe(viewport: Self.wide)
        let fresh: Rig = try Rig(rig.level, viewport: Self.wide)
        #expect(rig.interaction.camera == fresh.interaction.camera, "the new shape is framed after it")
    }

    @Test func nonFiniteEventsChangeNothing() throws {
        let base: Rig = try Rig(try Self.level("po-001"))
        let from: Vec2 = try base.prismPoint(0)
        let path: [Vec2] = try Self.ringPath(base, 0, from: from, direction: 1)
        let end: Vec2 = path[path.count - 1]
        let good: Vec2 = Self.phone
        for state in ["idle", "press", "sweep"] {
            var rig: Rig = base
            if state != "idle" { try rig.touch(.began, from, gap: 1) }
            if state == "sweep" { for p in path { try rig.touch(.moved, p) } }
            let now: Double = rig.clock + 0.01
            var bad: [(event: PointerEvent, viewport: Vec2)] = []
            for phase in [PointerPhase.began, .moved, .ended] {
                for value in [Double.nan, Double.infinity] {
                    let id: Int = phase == .began ? 2 : 1
                    bad.append((PointerEvent(id: id, phase: phase, location: Vec2(value, 10), timestamp: now), good))
                    bad.append((PointerEvent(id: id, phase: phase, location: Vec2(10, value), timestamp: now), good))
                    bad.append((PointerEvent(id: id, phase: phase, location: end, timestamp: value), good))
                    bad.append((PointerEvent(id: id, phase: phase, location: end, timestamp: now), Vec2(value, 844)))
                }
            }
            for (index, item) in bad.enumerated() {
                let kept: PhotonOrchardInteraction = rig.interaction
                let output: Output = rig.interaction.handle(item.event, viewport: item.viewport, snapshot: rig.snapshot,
                                                            play: rig.play, tick: rig.tick)
                #expect(output == Output(selection: kept.selection, pending: kept.pending), "\(state) \(index)")
                #expect(rig.interaction.selection == kept.selection && rig.interaction.pending == kept.pending)
                #expect(rig.interaction.orbit == kept.orbit, "\(state) \(index): orbit")
                #expect(rig.interaction.camera == kept.camera, "\(state) \(index): camera")
                #expect(rig.interaction.session.pointers == kept.session.pointers, "\(state) \(index): fingers")
            }
            // The touch goes on as if nothing had come between.
            if state == "sweep" {
                #expect(rig.pending == "p0 +1")
                try rig.touch(.ended, end)
                #expect(rig.sent == ["p0 +1 1"])
            } else {
                if state == "press" { try rig.touch(.ended, from) } else { try rig.tap(from) }
                #expect(rig.selection == "prism 0" && rig.sent.isEmpty, "\(state): the tap reads")
            }
        }
    }

    @Test func commitActionSendsOneTurnOrNothing() throws {
        let level: Level = try Self.level("po-081")
        func made(_ prism: Int, _ count: Int, _ setting: PhotonSetting) -> Action? {
            PhotonOrchardInteraction.commitAction(prism: prism, count: count, level: level, setting: setting, tick: 5)
        }
        let start: PhotonSetting = level.startSetting
        for direction in 0..<6 {
            var setting: PhotonSetting = start
            setting.directions[1] = direction
            for count in [1, -1] { #expect(made(1, count, setting) == .turn(prism: "p1", direction: count, tick: 5)) }
        }
        let nothing: [(prism: Int, count: Int)] = [(1, 0), (1, 2), (1, -2), (0, 1), (0, -1), (4, 1), (-1, 1)]
        for (prism, count) in nothing { #expect(made(prism, count, start) == nil, "prism \(prism) count \(count)") }
    }

    /// One input that comes while a finger is down.
    enum Input {
        case key(OrchardKeyCommand)
        case element(ControlAction, Int)
    }

    /// An input with what it must do on po-081 after p1 +1, p1 +1, undo: the action without its tick, "" for none, and
    /// the selection after it when prism 1, or nothing, was selected before.
    typealias Interruption = (input: Input, action: String, fromOne: String, fromNone: String)

    static let interruptions: [Interruption] = {
        var rows: [Interruption] = []
        rows.append((.key(.nextPrism), "", "prism 2", "prism 0"))
        rows.append((.key(.previousPrism), "", "prism 0", "prism 3"))
        rows.append((.key(.nextFruit), "", "fruit 0", "fruit 0"))
        rows.append((.key(.previousFruit), "", "fruit 1", "fruit 1"))
        rows.append((.key(.nextLantern), "", "lantern 0", "lantern 0"))
        rows.append((.key(.previousLantern), "", "lantern 1", "lantern 1"))
        rows.append((.key(.turn(direction: 1)), "p1 +1", "prism 1", "none"))
        rows.append((.key(.turn(direction: -1)), "p1 -1", "prism 1", "none"))
        rows.append((.key(.clearSelection), "", "none", "none"))
        rows.append((.key(.undo), "undo", "prism 1", "none"))
        rows.append((.key(.redo), "redo", "prism 1", "none"))
        rows.append((.key(.restart), "restart", "prism 1", "none"))
        rows.append((.key(.check), "commit", "prism 1", "none"))
        rows.append((.key(.resetView), "", "prism 1", "none"))
        rows.append((.element(.activate, 200), "", "fruit 0", "fruit 0"))
        rows.append((.element(.increment, 102), "p2 +1", "prism 2", "prism 2"))
        rows.append((.element(.decrement, 102), "p2 -1", "prism 2", "prism 2"))
        rows.append((.element(.named("Undo"), 300), "undo", "prism 1", "none"))
        rows.append((.element(.named("Redo"), 300), "redo", "prism 1", "none"))
        rows.append((.element(.named("Restart"), 300), "restart", "prism 1", "none"))
        rows.append((.element(.named("Check"), 300), "commit", "prism 1", "none"))
        rows.append((.element(.resetView, -1), "", "prism 1", "none"))
        return rows
    }()

    static func give(_ input: Input, to rig: inout Rig) throws {
        switch input {
        case .key(let command): try rig.key(command)
        case .element(let action, let id): try rig.adjust(action, id)
        }
    }

    static func resetsView(_ input: Input) -> Bool {
        switch input {
        case .key(let command): return command == .resetView
        case .element(let action, _): return action == .resetView
        }
    }

    @Test func commandsEndASweep() throws {
        var base: Rig = try Rig(try Self.level("po-081"), setup: ["p1 +1 1", "p1 +1 2", "undo 3"])
        let authored: OrbitCamera = base.interaction.camera
        try base.orbit(from: try Self.emptyPoint(base, Self.phone), by: Vec2(60, 0))
        #expect(base.interaction.camera != authored && base.play.canUndo && base.play.canRedo)
        base.feedback = []
        let from: Vec2 = try base.prismPoint(1)
        let path: [Vec2] = try Self.ringPath(base, 1, from: from, direction: 1)
        let end: Vec2 = path[path.count - 1]
        for (index, row) in Self.interruptions.enumerated() {
            for phase in ["sweep", "press then lift", "press then drag"] {
                let tag: String = "\(phase) \(index) \(row.input)"
                let sweep: Bool = phase == "sweep"
                var rig: Rig = base
                try rig.touch(.began, from, gap: 1)
                if sweep {
                    for p in path { try rig.touch(.moved, p) }
                    #expect(rig.pending == "p1 +1", "\(tag): a turn is pending")
                }
                try Self.give(row.input, to: &rig)
                // The command itself runs.
                var action: String = row.action
                if !sweep, case .key(.turn) = row.input {
                    action = ""
                    #expect(rig.spoken == [Words.selectPrism], "\(tag): nothing is selected")
                }
                #expect(rig.sent == (action.isEmpty ? [] : [action + " 4"]), "\(tag): \(rig.sent)")
                #expect(rig.selection == (sweep ? row.fromOne : row.fromNone), "\(tag): \(rig.selection)")
                #expect(rig.pending == "none" && rig.preview == nil, "\(tag): the turn is discarded")
                let resets: Bool = Self.resetsView(row.input)
                #expect((rig.interaction.camera == authored) == resets, "\(tag): the view")
                // The rest of the touch sends, selects and orbits nothing.
                let after: Rig = rig
                let start: Vec2 = sweep ? end : from
                if phase != "press then lift" {
                    for p in Self.linePath(start, Vec2(50, 30)) { try rig.touch(.moved, p) }
                    #expect(rig.pending == "none" && rig.interaction.orbit == after.interaction.orbit, "\(tag): a drag")
                    try rig.touch(.ended, start + Vec2(50, 30))
                } else {
                    try rig.touch(.ended, start)
                }
                #expect(rig.sent == after.sent && rig.play == after.play, "\(tag): the lift sends nothing")
                #expect(rig.selection == after.selection && rig.pending == "none", "\(tag): the lift selects nothing")
                #expect(rig.interaction.orbit == after.interaction.orbit && rig.feedback == after.feedback, "\(tag)")
                #expect(rig.problems.isEmpty && rig.refusals.isEmpty, "\(tag): \(rig.problems)")
                // The next touch turns again.
                let again: Vec2 = try rig.prismPoint(1)
                try rig.drag(again, try Self.ringPath(rig, 1, from: again, direction: 1))
                #expect(rig.sent.count == after.sent.count + 1 && rig.sent.last?.hasPrefix("p1 +1 ") == true, "\(tag)")
            }
        }
        try Self.checkCameraGoesOn(base)
        // A press on empty space is not ended: its tap still clears the selection.
        for row in Self.interruptions where row.fromNone != "none" {
            var rig: Rig = base
            let empty: Vec2 = try Self.emptyPoint(rig, Self.phone)
            try rig.touch(.began, empty, gap: 1)
            try Self.give(row.input, to: &rig)
            #expect(rig.selection == row.fromNone, "\(row.input)")
            try rig.touch(.ended, empty)
            #expect(rig.selection == "none" && rig.pending == "none", "\(row.input): the tap clears")
        }
    }

    /// A camera drag and a pinch that run when a command comes go on; Reset view restarts them from the authored view.
    static func checkCameraGoesOn(_ base: Rig) throws {
        let empty: Vec2 = try emptyPoint(base, phone)
        for (index, row) in interruptions.enumerated() {
            let tag: String = "camera \(index) \(row.input)"
            var rig: Rig = base
            try rig.touch(.began, empty, gap: 1)
            try rig.touch(.moved, empty + Vec2(20, 0))
            try give(row.input, to: &rig)
            let before: BoundedOrbit = rig.interaction.orbit
            try rig.touch(.moved, empty + Vec2(50, 0))
            let turned: Double = rig.interaction.orbit.yaw - before.yaw
            #expect(abs(turned - 30 * perPoint) < 1e-9, "\(tag): the drag turned \(turned)")
            try rig.touch(.ended, empty + Vec2(50, 0))
            #expect(rig.sent == (row.action.isEmpty || isTurnKey(row.input) ? [] : [row.action + " 4"]), "\(tag)")

            rig = base
            try rig.touch(.began, empty, gap: 1)
            try rig.touch(.began, empty + Vec2(0, 100), id: 2)
            try rig.touch(.moved, empty + Vec2(0, 110), id: 2)
            let first: Double = base.interaction.orbit.distance
            try give(row.input, to: &rig)
            try rig.touch(.moved, empty + Vec2(0, 125), id: 2)
            #expect(abs(rig.interaction.orbit.distance - first / 1.25) < 1e-9 * first, "\(tag): the pinch")
            try rig.touch(.ended, empty + Vec2(0, 125), id: 2)
            try rig.touch(.ended, empty)
            #expect(rig.problems.isEmpty, "\(tag): \(rig.problems)")
        }
    }

    static func isTurnKey(_ input: Input) -> Bool {
        if case .key(.turn) = input { return true }
        return false
    }

    // MARK: T-R03G1706-026, 027 — pinned prisms (US2)

    /// A drag on pinned prism `k` answers once and orbits; a tap reads it. `rig` is not changed.
    static func checkPinned(_ base: Rig, _ k: Int, _ tag: String) throws {
        let from: Vec2 = try base.prismPoint(k)
        var rig: Rig = base
        try rig.drag(from, try ringPath(base, k, from: from, direction: 1, points: 60))
        #expect(rig.cues == ["lockPrism"] && rig.spoken == ["Prism \(k) is pinned"], "\(tag): once")
        #expect(rig.cameraMoved && rig.sent.isEmpty && rig.play == base.play, "\(tag): orbits, no action")
        #expect(rig.selection == "none" && rig.pending == "none" && rig.problems.isEmpty, "\(tag)")
        var tapped: Rig = base
        try tapped.tap(from)
        #expect(tapped.selection == "prism \(k)" && tapped.sent.isEmpty && tapped.cues.isEmpty, "\(tag): tap")
        #expect(tapped.spoken == [Words.reading(tapped.facts, "prism \(k)")], "\(tag): \(tapped.spoken)")
        #expect(tapped.spoken.first?.hasSuffix(", pinned") == true && !tapped.cameraMoved, "\(tag): reads pinned")
    }

    @Test func pinnedPrismsAnswerAndOrbit() throws {
        let specs: [Spec] = try Self.transcripts(["pinned"])
        #expect(specs.count == 1)
        for spec in specs {
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            #expect(rig.spoken == ["Prism 0 is pinned"] && rig.play == Play(level: rig.level), "\(spec.name)")
        }
        var touched: Int = 0
        var hidden: [String] = []
        for id in ["po-021", "po-041", "po-061", "po-081"] {
            let open: Rig = try Rig(try Self.level(id))
            let ended: Rig = try Rig(open.level, setup: try Self.solution(id))
            #expect(ended.play.outcome == .solved, "\(id): the stored solution ends the level")
            for (state, rig) in [("open", open), ("ended", ended)] {
                for k in rig.level.pinned {
                    guard try rig.seenPrism(k) != nil else {
                        hidden.append("\(id) \(k) \(state)")
                        continue
                    }
                    try Self.checkPinned(rig, k, "\(id) prism \(k) \(state)")
                    touched += 1
                }
            }
        }
        print("PROBE pinned prisms touched \(touched)/14 hidden \(hidden)")
        // The model sees all seven at the starts.
        #expect(touched >= 7 && touched + hidden.count == 14)
    }

    @Test func pinnedPrismsByKeyAndAdjustment() throws {
        let level: Level = try Self.level("po-081")
        for setup in [[], try Self.solution("po-081")] {
            var rig: Rig = try Rig(level, setup: setup)
            let before: Play = rig.play
            #expect(before.outcome.hasEnded == !setup.isEmpty)
            try rig.select(prism: 0)
            for way in 0..<4 {
                rig.feedback = []
                switch way {
                case 0: try rig.key(.turn(direction: 1))
                case 1: try rig.key(.turn(direction: -1))
                case 2: try rig.adjust(.increment, 100)
                default: try rig.adjust(.decrement, 100)
                }
                #expect(rig.cues == ["lockPrism"] && rig.spoken == ["Prism 0 is pinned"], "way \(way)")
            }
            #expect(rig.sent.isEmpty && rig.play == before && rig.play.fingerprint == before.fingerprint)
        }
    }

    // MARK: T-R03G1706-029 — the camera and the drawn snapshot (US3, SC-R03G1706-003)

    @Test func cameraTranscripts() throws {
        let specs: [Spec] = try Self.transcripts(["camera"])
        #expect(specs.count == 6)
        for spec in specs {
            // The limits hold at every event and the rates are π ÷ 600 rad per point and 1 ÷ scale: `Rig.problems`.
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            #expect(rig.sent.isEmpty && rig.play == Play(level: rig.level) && rig.feedback.isEmpty, "\(spec.name)")
            let authored: OrbitCamera = try Rig(rig.level).interaction.camera
            if spec.name.hasSuffix("orbit") {
                let ends: Set<String> = ["pitch low", "pitch high", "yaw low", "yaw high"]
                #expect(ends.isSubset(of: rig.reached), "\(spec.name): \(rig.reached)")
            } else if spec.name.hasSuffix("pinch") {
                #expect(rig.reached == ["distance low", "distance high"], "\(spec.name): \(rig.reached)")
            } else {
                #expect(rig.interaction.camera == authored && !rig.interaction.orbit.isMoved, "\(spec.name): exact")
            }
            // The bodies' order from the eye the transcript ends at, against the own sort.
            let eye: Vec3 = rig.interaction.camera.eye
            let order: [Int] = OrchardPartCodes.bodyOrder(snapshot: rig.snapshot, level: rig.level, eye: eye)
            #expect(order == Self.farToNear(rig.level, eye: eye), "\(spec.name): far to near")
        }
        // The first view is the compiler's still camera where nothing is adapted.
        let wide: Rig = try Rig(try Self.level("po-081"), viewport: Self.wide)
        let still: OrbitCamera = PhotonOrchardSceneCompiler.camera(wide.snapshot)
        let first: OrbitCamera = wide.interaction.camera
        #expect(first.target == still.target && first.distance == still.distance && first.fovY == still.fovY)
        #expect(first.yaw == still.yaw && first.pitch == still.pitch)
    }

    @Test func touchUsesTheDrawnSnapshot() throws {
        // po-001 before and after p0 +1: past the old pointer's tip the drawn prism is in reach, the turned one is not.
        let old: Rig = try Rig(try Self.level("po-001"))
        let new: Rig = try Rig(old.level, setup: ["p0 +1 1"])
        let view: View = old.view()
        let centre: Vec2 = try old.ringCentre(0)
        let place: Vec3 = Self.centre(old.level, [1, 0, 0]) + Self.worldAxes[2] * 0.4
        let along: Vec2 = try #require(view.screen(place)) - centre
        var found: Vec2? = nil
        for i in 0..<120 where found == nil {
            let p: Vec2 = centre + along * (Double(i) / along.length)
            if old.oracle.name(p, view) == "prism 0" && new.oracle.name(p, view) == "none" { found = p }
        }
        let p: Vec2 = try #require(found, "a point only the drawn pointer answers")
        var rig: Rig = old
        rig.play = new.play
        try rig.tap(p)
        #expect(rig.selection == "prism 0", "picked in the drawn snapshot")
        #expect(rig.spoken == [Words.reading(new.facts, "prism 0")], "read from the newer play: \(rig.spoken)")
        #expect(rig.spoken.first?.contains("pointing -x") == true && rig.sent.isEmpty)
        rig = old
        rig.snapshot = new.snapshot
        try rig.tap(p)
        #expect(rig.selection == "none" && rig.spoken.isEmpty, "the drawn snapshot has nothing there")
    }

    // MARK: T-R03G1706-030 — picking (US3, SC-R03G1706-002)

    /// The 8 × 8 cell centres over the projected box of the objects.
    static func lattice(_ rig: Rig) -> [Vec2] {
        let view: View = rig.view()
        var all: [Vec3] = []
        for piece in rig.oracle.pieces { all += piece.corners }
        let box: Box = view.rectangle(all)
        let size: Vec2 = box.high - box.low
        var out: [Vec2] = []
        for i in 0..<64 {
            let u: Double = (Double(i % 8) + 0.5) / 8
            let v: Double = (Double(i / 8) + 0.5) / 8
            out.append(Vec2(box.low.x + size.x * u, box.low.y + size.y * v))
        }
        return out
    }

    @Test func pickingAgreesWithTheRayTest() throws {
        for id in ["po-001", "po-061", "po-081"] {
            let base: Rig = try Rig(try Self.level(id))
            let view: View = base.view()
            let list: [Pickable] = Picking.pickables(base.snapshot, level: base.level)
            var agreed: Int = 0
            var surface: Int = 0
            var reach: Int = 0
            for p in Self.lattice(base) {
                let wanted: String = base.oracle.name(p, view)
                let found: String = Self.picked(base, p, list)
                #expect(found == wanted, "\(id) (\(p.x), \(p.y))")
                if found == wanted { agreed += 1 }
                if base.oracle.surface(p, view) != nil { surface += 1 } else if wanted != "none" { reach += 1 }
                var rig: Rig = base
                try rig.tap(p)
                #expect(rig.sent.isEmpty && rig.pending == "none", "\(id): a tap on \(wanted) never acts")
                #expect(rig.selection == (wanted.hasPrefix("leaf") ? "none" : wanted), "\(id): \(rig.selection)")
                if !wanted.hasPrefix("prism") {
                    try rig.orbit(from: p, by: Vec2(60, 0))
                    #expect(rig.sent.isEmpty && rig.cameraMoved && rig.problems.isEmpty, "\(id): a drag on \(wanted)")
                }
            }
            print("PROBE picking \(id) \(agreed)/64 surface \(surface) reach \(reach) nothing \(64 - surface - reach)")
            #expect(agreed == 64)
        }
    }

    /// The middle of the points within 30 of `near` (the model's place) that satisfy `test`.
    static func middlePoint(near: Vec2, _ test: (Vec2) -> Bool) -> Vec2? {
        var found: [Vec2] = []
        var sum: Vec2 = Vec2(0, 0)
        for i in 0..<961 {
            let p: Vec2 = Vec2(near.x - 30 + 2 * Double(i % 31), near.y - 30 + 2 * Double(i / 31))
            guard test(p) else { continue }
            found.append(p)
            sum = sum + p
        }
        guard let first = found.first else { return nil }
        let mean: Vec2 = sum / Double(found.count)
        var best: Vec2 = first
        for p in found where (p - mean).length < (best - mean).length { best = p }
        return best
    }

    @Test func stackedPointsPickTheNearest() throws {
        // front and back are pick ids; back 800 + b is beam b, which a touch passes through.
        let cases: [(id: String, near: Vec2, target: Int, other: Int?, beamInFront: Bool)] = [
            ("po-061", Vec2(171, 369), 101, 301, false),
            ("po-084", Vec2(175, 423), 103, nil, true),
            ("po-067", Vec2(165, 405), 400, 104, false),
        ]
        for (id, near, target, other, beamInFront) in cases {
            let rig: Rig = try Rig(try Self.level(id))
            let view: View = rig.view()
            let front: Piece = try #require(rig.oracle.piece(target))
            var behind: [Piece] = []
            if let other { behind.append(try #require(rig.oracle.piece(other))) }
            let test: (Vec2) -> Bool = { (p: Vec2) -> Bool in
                guard let ray = view.ray(p), let t = front.entry(ray.o, ray.d),
                      rig.oracle.surface(p, view)?.id == target else { return false }
                if beamInFront {
                    for beam in rig.oracle.beams { if let b = beam.entry(ray.o, ray.d), b < t { return true } }
                    return false
                }
                for piece in behind { if let b = piece.entry(ray.o, ray.d), b > t { return true } }
                return false
            }
            let p: Vec2 = try #require(Self.middlePoint(near: near, test), "\(id): no stacked point near \(near)")
            let list: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level)
            #expect(Self.picked(rig, p, list) == front.name, "\(id): the nearest object at (\(p.x), \(p.y))")
            var tapped: Rig = rig
            try tapped.tap(p)
            #expect(tapped.spoken == [Words.reading(rig.facts, front.name)], "\(id): \(tapped.spoken)")
        }
    }

    @Test func groundBlocksOnlyFromBelow() throws {
        var rig: Rig = try Rig(try Self.level("po-001"))
        let list: [Pickable] = Picking.pickables(rig.snapshot, level: rig.level)
        #expect(!list.contains { (item: Pickable) -> Bool in item.id == 901 }, "the slab is no object")
        // From above: over the slab a tap is empty space, and near an object the reach still works.
        let view: View = rig.view()
        #expect(view.camera.eye.y > 0.10)
        var reached: Int = 0
        for p in Self.lattice(rig) where rig.oracle.overGround(p, view) && rig.oracle.surface(p, view) == nil {
            let wanted: String = rig.oracle.name(p, view)
            #expect(Self.picked(rig, p, list) == wanted)
            if wanted != "none" { reached += 1 }
        }
        #expect(reached > 0, "a near miss over the slab still finds its object")
        let bare: Vec2 = try #require(Self.barePoint(rig), "a point over the slab away from every object")
        #expect(Self.picked(rig, bare, list) == "none")
        try rig.key(.nextPrism)
        try rig.tap(bare)
        #expect(rig.selection == "none", "a tap on the slab clears like empty space")
        // From below y 0.10: the slab stops the pick, and there is no reach past it.
        try rig.orbit(from: try Self.emptyPoint(rig, Self.phone), by: Vec2(0, 900))
        let below: View = rig.view()
        #expect(below.camera.eye.y < 0.10 && rig.interaction.orbit.pitch == -1.2)
        var hidden: Int = 0
        var near: Int = 0
        for p in Self.lattice(rig) {
            let wanted: String = rig.oracle.name(p, below)
            let found: String = Self.picked(rig, p, list)
            #expect(found == wanted, "from below (\(p.x), \(p.y))")
            guard rig.oracle.surface(p, below)?.id == 901 else { continue }
            #expect(found == "none", "the slab reads as nothing")
            for piece in rig.oracle.pieces {
                let distance: Double = piece.screenDistance(p, below)
                if distance == 0 { hidden += 1 } else if distance < Self.touchRadius { near += 1 }
            }
            var tapped: Rig = rig
            try tapped.key(.nextPrism)
            tapped.feedback = []
            try tapped.tap(p)
            #expect(tapped.selection == "none" && tapped.feedback.isEmpty && tapped.sent.isEmpty, "from below: a tap")
        }
        print("PROBE ground reached \(reached) hidden \(hidden) near \(near)")
        #expect(hidden > 0 && near > 0, "the slab hides objects and their surroundings")
    }

    /// A point of the phone's view over the slab with no object within 22 points.
    static func barePoint(_ rig: Rig) -> Vec2? {
        let view: View = rig.view()
        let box: Box = view.rectangle(rig.oracle.ground.corners)
        let size: Vec2 = box.high - box.low
        for i in 0..<400 {
            let u: Double = (Double(i % 20) + 0.5) / 20
            let v: Double = (Double(i / 20) + 0.5) / 20
            let p: Vec2 = Vec2(box.low.x + size.x * u, box.low.y + size.y * v)
            guard SceneTestGeometry.inside(p, view.viewport, margin: 2) else { continue }
            guard rig.oracle.overGround(p, view) else { continue }
            if rig.oracle.name(p, view) == "none" { return p }
        }
        return nil
    }

    // MARK: T-R03G1706-031 — readings and the selection (US3)

    @Test func tapsSelectAndRead() throws {
        var taps: [Int: Int] = [:]
        var hidden: [String] = []
        for id in Self.fixtureLevels {
            let base: Rig = try Rig(try Self.level(id))
            for piece in base.oracle.pieces where piece.id < 400 {
                guard let p = base.seen(piece.id) else {
                    hidden.append("\(id) \(piece.name)")
                    continue
                }
                var rig: Rig = base
                try rig.tap(p)
                #expect(rig.selection == piece.name, "\(id) \(piece.name): selection")
                #expect(rig.spoken == [Words.reading(rig.facts, piece.name)], "\(id) \(piece.name): \(rig.spoken)")
                #expect(rig.sent.isEmpty && rig.cues.isEmpty && !rig.cameraMoved && rig.problems.isEmpty, "\(id)")
                taps[piece.id / 100, default: 0] += 1
            }
        }
        print("PROBE taps prisms-fruits-lanterns \(taps) hidden \(hidden)")
        // The model sees all 16 prisms, 7 fruits and 7 lanterns of the five starts.
        #expect(taps == [1: 16, 2: 7, 3: 7] && hidden.isEmpty)
        var rig: Rig = try Rig(try Self.level("po-001"))
        try rig.tap(try rig.prismPoint(0))
        #expect(rig.spoken == ["Prism 0 at (1, 0, 0), pointing +z, shift 0, light enters, turnable"])
    }

    @Test func leafTapReadsAndKeepsTheSelection() throws {
        var leaves: Int = 0
        for id in ["po-061", "po-067", "po-081"] {
            let base: Rig = try Rig(try Self.level(id))
            for l in 0..<base.level.leafCells.count {
                guard let p = base.seen(400 + l) else { continue }
                leaves += 1
                let cell: [Int] = base.level.leafCells[l]
                let wanted: String = "Leaf at (\(cell[0]), \(cell[1]), \(cell[2])), blocks light"
                #expect(Map.leafText(l, level: base.level) == wanted)
                var rig: Rig = base
                for selected in ["none", "prism 0", "prism 1"] {
                    #expect(rig.selection == selected)
                    rig.feedback = []
                    try rig.tap(p)
                    #expect(rig.spoken == [wanted] && rig.cues.isEmpty, "\(id) leaf \(l): \(rig.spoken)")
                    #expect(rig.selection == selected && rig.sent.isEmpty, "\(id): a leaf is read, never selected")
                    try rig.key(.nextPrism)
                }
                rig = base
                try rig.orbit(from: p, by: Vec2(60, 0))
                #expect(rig.sent.isEmpty && rig.cameraMoved && rig.feedback.isEmpty, "\(id) leaf \(l): a drag orbits")
            }
            #expect(Map.leafText(base.level.leafCells.count, level: base.level) == nil)
        }
        #expect(leaves == 8, "the model sees all eight leaves")
    }

    /// The names of every object that can be selected, prisms first.
    static func names(_ level: Level) -> [String] {
        var out: [String] = []
        for id in blocks(level).dropLast().joined() { out.append(name(id)) }
        return out
    }

    static func part(_ name: String) -> OrchardSelection {
        let (kind, i): (String, Int) = Words.split(name)
        return kind == "prism" ? .prism(i) : (kind == "fruit" ? .fruit(i) : .lantern(i))
    }

    /// The readings of one setting equal the spec's words, and their facts equal the rules' readout and judgement.
    static func checkReadings(_ level: Level, _ setting: PhotonSetting) throws -> [String] {
        let tag: String = "\(level.id) \(setting.line)"
        let f: Facts = Facts(level, setting)
        var out: [String] = []
        for name in names(level) {
            let value: String = Map.value(part(name), level: level, setting: setting)
            #expect(value == Words.value(f, name), "\(tag) \(name)")
            #expect(Map.label(part(name)) == Words.label(name), "\(tag) \(name)")
            #expect(Map.reading(part(name), level: level, setting: setting) == Words.reading(f, name), "\(tag) \(name)")
            out.append(value)
        }
        let readout: PhotonReadout = PhotonOrchardField.readout(level, setting)
        let ends: [String: BeamEnd] = ["out": .out, "leaf": .leaf, "emitter": .emitter, "loop": .loop]
        for (e, beam) in f.beams.enumerated() {
            #expect(readout.beams[e].end == ends[beam.end] ?? .fruit(beam.fruit), "\(tag) lantern \(e)")
            #expect(readout.beams[e].finalHue.rawValue == beam.hue, "\(tag) lantern \(e)")
        }
        let states: [String: FruitState] = ["ripe": .ripe, "dark": .dark, "bruised": .bruised]
        for i in 0..<f.states.count {
            #expect(readout.fruits[i].state == states[f.states[i]], "\(tag) fruit \(i)")
            #expect(readout.fruits[i].arrivals.map(\.rawValue) == f.arrivals[i], "\(tag) fruit \(i)")
        }
        for k in 0..<f.directions.count {
            #expect(readout.prisms[k].direction.rawValue == f.directions[k], "\(tag) prism \(k)")
            #expect(readout.prisms[k].isPinned == level.pinned.contains(k), "\(tag) prism \(k)")
        }
        let unripe: PhotonJudgement = .unripe(dark: f.indices("dark"), bruised: f.indices("bruised"), lost: f.lost)
        #expect(PhotonOrchardField.physicalJudge(level, setting) == (f.solved ? .solved : unripe), "\(tag): judgement")
        return out
    }

    @Test func readingsAgreeWithTheJudgement() throws {
        var all: [String] = []
        for id in Self.fixtureLevels {
            let entry: PhotonCurriculumEntry = try Self.entry(id)
            all += try Self.checkReadings(entry.level, entry.level.startSetting)
            all += try Self.checkReadings(entry.level, entry.target)
            #expect(Facts(entry.level, entry.target).solved, "\(id): the target solves")
        }
        // The two ends no start or target of the five levels shows, and a fruit with two hues.
        let looped: Level = try Self.level("po-023")
        let loop: [String] = try Self.checkReadings(looped, try Self.turned(looped, looped.startSetting, 1, 1))
        #expect(loop.joined().contains(", lost in a loop, final "))
        let shaded: PhotonCurriculumEntry = try Self.entry("po-042")
        let leaf: [String] = try Self.checkReadings(shaded.level, try Self.turned(shaded.level, shaded.target, 0, 1))
        #expect(leaf.joined().contains(", lost at a leaf, final "))
        let twin: Level = try Self.twinLevel()
        let two: [String] = try Self.checkReadings(twin, twin.startSetting)
        #expect(two.contains("at (2, 0, 0), target hue 3 (triangle, one mark), bruised, "
                             + "arriving hue 0 (circle, one mark) and hue 3 (triangle, one mark)"), "\(two)")
        all += loop + leaf + two
        let text: String = all.joined(separator: " ").lowercased()
        for word in ["lost out of the orchard", "lost at an emitter", "arrives at fruit", "ripe", "dark", "bruised",
                     "light enters", "no light enters", "no light arrives", "pinned", "turnable"] {
            #expect(text.contains(word), "\(word) occurs")
        }
        var words: Set<String> = []
        for word in text.split(whereSeparator: { (c: Character) -> Bool in !c.isLetter }) { words.insert(String(word)) }
        let colours: Set<String> = ["red", "orange", "yellow", "green", "blue", "violet", "purple", "cyan", "magenta",
                                    "pink", "teal", "lime", "amber", "indigo", "gold", "white", "black"]
        #expect(words.isDisjoint(with: colours), "no text names a colour")
        // Outside the level.
        for part in [OrchardSelection.prism(1), .fruit(1), .lantern(2), .prism(-1)] {
            #expect(Map.reading(part, level: twin, setting: twin.startSetting) == nil, "\(part)")
            #expect(Map.value(part, level: twin, setting: twin.startSetting) == "", "\(part)")
        }
    }

    @Test func emptyTapClears() throws {
        for id in ["po-001", "po-081"] {
            var rig: Rig = try Rig(try Self.level(id))
            let empty: Vec2 = try Self.emptyPoint(rig, Self.phone)
            #expect(!rig.oracle.overGround(empty, rig.view()), "\(id): beside the slab")
            let ground: Vec2 = try #require(Self.barePoint(rig), "\(id): a bare point of the slab")
            for p in [empty, ground] {
                for command in [OrchardKeyCommand.nextPrism, .nextFruit, .nextLantern] {
                    try rig.key(command)
                    #expect(rig.selection != "none")
                    rig.feedback = []
                    try rig.tap(p)
                    #expect(rig.selection == "none" && rig.pending == "none" && rig.feedback.isEmpty, "\(id)")
                }
                // A pending turn goes with it (a sweep cannot leave one behind, so it is set here).
                rig.interaction.selection = .prism(0)
                rig.interaction.pending = OrchardPendingTurn(prism: 0, count: 1)
                #expect(rig.pending == "p0 +1")
                try rig.tap(p)
                #expect(rig.selection == "none" && rig.pending == "none" && rig.preview == nil, "\(id): pending")
            }
            #expect(rig.sent.isEmpty && rig.problems.isEmpty && !rig.cameraMoved, "\(id)")
        }
    }

    /// A snapshot, a play or both of another level clear the selection and the pending turn; that level's parts only
    /// block.
    @Test func levelChangeClearsTheSelection() throws {
        let next: Rig = try Rig(try Self.level("po-041"))
        for other in ["both", "snapshot", "play"] {
            for sweeping in [false, true] {
                var rig: Rig = try Rig(try Self.level("po-021"))
                let from: Vec2 = try rig.prismPoint(0)
                let path: [Vec2] = try Self.ringPath(rig, 0, from: from, direction: 1, points: 60)
                try rig.select(prism: 0)
                if sweeping {
                    try rig.drag(from, path, release: false)
                    #expect(rig.pending == "p0 +1")
                }
                let snapshot: Snapshot = other == "play" ? rig.snapshot : next.snapshot
                let play: Play = other == "snapshot" ? rig.play : next.play
                var time: Double = rig.clock + (sweeping ? 0 : 1)
                var events: [(phase: PointerPhase, at: Vec2)] = sweeping ? [] : [(.began, from)]
                for p in path { events.append((.moved, p)) }
                events.append((.ended, path[path.count - 1]))
                for (index, item) in events.enumerated() {
                    time += Self.moveGap
                    let event: PointerEvent = PointerEvent(id: 1, phase: item.phase, location: item.at, timestamp: time)
                    let output: Output = rig.interaction.handle(event, viewport: Self.phone, snapshot: snapshot,
                                                                play: play, tick: 1)
                    let tag: String = "\(other) sweeping \(sweeping) \(index)"
                    #expect(output.actions.isEmpty && output.selection == nil && output.pending == nil, "\(tag)")
                    #expect(output.feedback.isEmpty && rig.interaction.selection == nil, "\(tag)")
                }
            }
        }
    }

    // MARK: T-R03G1706-041 — keyboard and accessibility (US4, SC-R03G1706-004)

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        var same: [String: Int] = [:]
        for spec in try Self.transcripts(Self.parityKinds) {
            let intent: Intent = try #require(spec.intent)
            let touch: Rig = try Self.run(spec).rig
            for mode in ["keyboard", "accessibility"] {
                var rig: Rig = try Rig(try Self.level(spec.level))
                if mode == "keyboard" {
                    try rig.select(prism: intent.prism)
                    if intent.direction != 0 { try rig.key(.turn(direction: intent.direction)) }
                } else if intent.direction == 0 {
                    try rig.adjust(.activate, 100 + intent.prism)
                } else {
                    try rig.adjust(intent.direction > 0 ? .increment : .decrement, 100 + intent.prism)
                }
                let equal: Bool = rig.sent == touch.sent && rig.play.moves == touch.play.moves
                    && rig.play.fingerprint == touch.play.fingerprint
                #expect(equal && rig.sent == spec.expect.actions, "\(spec.name) \(mode)")
                #expect(rig.play.fingerprint == spec.expect.fingerprint, "\(spec.name) \(mode): stored fingerprint")
                #expect(rig.spoken.last == Words.reading(rig.facts, "prism \(intent.prism)"), "\(spec.name) \(mode)")
                #expect(rig.problems.isEmpty && rig.refusals.isEmpty, "\(spec.name) \(mode)")
                #expect(rig.selection == touch.selection, "\(spec.name) \(mode): selection")
                if equal { same[mode, default: 0] += 1 }
            }
        }
        print("PROBE parity keyboard \(same["keyboard"] ?? 0)/16 accessibility \(same["accessibility"] ?? 0)/16")
        #expect(same == ["keyboard": 16, "accessibility": 16])
    }

    @Test func keyTableAndCommands() throws {
        typealias Row = (input: String, modifiers: SceneKeyModifiers, command: OrchardKeyCommand)
        var rows: [Row] = []
        rows.append(("\t", [], .nextPrism))
        rows.append(("\t", [.shift], .previousPrism))
        rows.append(("f", [], .nextFruit))
        rows.append(("f", [.shift], .previousFruit))
        rows.append(("l", [], .nextLantern))
        rows.append(("l", [.shift], .previousLantern))
        rows.append((SceneKeyInput.rightArrow, [], .turn(direction: 1)))
        rows.append((SceneKeyInput.leftArrow, [], .turn(direction: -1)))
        rows.append((SceneKeyInput.escape, [], .clearSelection))
        rows.append(("z", [.command], .undo))
        rows.append(("z", [.shift, .command], .redo))
        rows.append(("r", [.command], .restart))
        rows.append((" ", [], .check))
        rows.append(("0", [], .resetView))
        #expect(rows.count == 14 && Map.bindings.count == 14, "fourteen rows, no other binding")
        for (index, row) in rows.enumerated() {
            #expect(Map.command(input: row.input, modifiers: row.modifiers) == row.command, "\(row.command)")
            let binding: SceneKeyBinding<OrchardKeyCommand> = Map.bindings[index]
            let same: Bool = binding.input == row.input && binding.modifiers == row.modifiers
            #expect(same && binding.command == row.command, "row \(index)")
        }
        #expect(Map.command(input: "z", modifiers: []) == nil && Map.command(input: "p", modifiers: []) == nil)
        #expect(Map.command(input: "f", modifiers: [.command]) == nil)
        let rig: Rig = try Rig(try Self.level("po-021"))
        let sends: [(command: OrchardKeyCommand, name: String, action: Action)] = [
            (.undo, "Undo", .undo(tick: 7)), (.redo, "Redo", .redo(tick: 7)), (.restart, "Restart", .restart(tick: 7)),
            (.check, "Check", .commit(tick: 7)),
        ]
        for (command, name, wanted) in sends {
            var interaction: PhotonOrchardInteraction = rig.interaction
            #expect(interaction.command(command, play: rig.play, tick: 7).actions == [wanted], "\(name)")
            for id in [100, 200, 300] {
                let output: Output = interaction.accessibility(.named(name), control: id, play: rig.play, tick: 7)
                #expect(output.actions == [wanted], "\(name) on element \(id)")
            }
        }
        // 0 returns the view, reported once.
        var turned: Rig = rig
        let authored: OrbitCamera = rig.interaction.camera
        try turned.orbit(from: try Self.emptyPoint(turned, Self.phone), by: Vec2(60, 40))
        #expect(turned.interaction.camera != authored)
        #expect(try turned.key(.resetView).cameraChanged && turned.interaction.camera == authored)
        #expect(try !turned.key(.resetView).cameraChanged, "nothing to return from")
        // The buttons' path: every command runs without a key and keeps the output contract.
        var buttons: Rig = rig
        for row in rows { try buttons.key(row.command) }
        #expect(buttons.sent.count == 4 && buttons.problems.isEmpty, "undo, redo, restart, check: \(buttons.sent)")
        try buttons.key(.nextPrism)
        try buttons.key(.turn(direction: 1))
        #expect(buttons.sent.last == "p0 +1 5" && buttons.play.moves == 1)
    }

    @Test func selectionCyclesWrapAndRead() throws {
        for id in ["po-021", "po-061", "po-081"] {
            let level: Level = try Self.level(id)
            var groups: [[String]] = []
            for block in Self.blocks(level).dropLast() {
                groups.append(block.map { (id: Int) -> String in Self.name(id) })
            }
            let cycles: [(OrchardKeyCommand, [String])] = [
                (.nextPrism, groups[0]), (.previousPrism, groups[0].reversed()), (.nextFruit, groups[1]),
                (.previousFruit, groups[1].reversed()), (.nextLantern, groups[2]),
                (.previousLantern, groups[2].reversed()),
            ]
            for (command, order) in cycles {
                var rig: Rig = try Rig(level)
                for name in order + [order[0]] {
                    rig.feedback = []
                    try rig.key(command)
                    #expect(rig.selection == name && rig.spoken == [Words.reading(rig.facts, name)], "\(id) \(name)")
                }
                #expect(rig.sent.isEmpty && rig.cues.isEmpty && rig.problems.isEmpty, "\(id) \(command)")
            }
        }
    }

    @Test func noSelectionStarts() throws {
        let level: Level = try Self.level("po-081")
        let starts: [(OrchardKeyCommand, String)] = [
            (.nextPrism, "prism 0"), (.previousPrism, "prism 3"), (.nextFruit, "fruit 0"), (.previousFruit, "fruit 1"),
            (.nextLantern, "lantern 0"), (.previousLantern, "lantern 1"),
        ]
        for (command, wanted) in starts {
            var rig: Rig = try Rig(level)
            for arrow in [1, -1] {
                rig.feedback = []
                try rig.key(.turn(direction: arrow))
                #expect(rig.spoken == [Words.selectPrism] && rig.cues.isEmpty && rig.sent.isEmpty, "nothing selected")
            }
            try rig.key(command)
            #expect(rig.selection == wanted)
            guard !wanted.hasPrefix("prism") else { continue }
            rig.feedback = []
            try rig.key(.turn(direction: 1))
            #expect(rig.spoken == [Words.selectPrism] && rig.sent.isEmpty, "\(wanted) is selected, no prism")
            try rig.key(.clearSelection)
            #expect(rig.selection == "none")
        }
        var rig: Rig = try Rig(try Self.level("po-001"))
        try rig.key(.nextPrism)
        try rig.key(.turn(direction: 1))
        #expect(rig.sent == ["p0 +1 1"] && rig.play.setting.directions == [3])
    }

    /// The rectangle of `box` cut at the viewport, nil when it lies outside.
    static func cut(_ box: Box, _ viewport: Vec2) -> Box? {
        let low: Vec2 = Vec2(max(box.low.x, 0), max(box.low.y, 0))
        let high: Vec2 = Vec2(min(box.high.x, viewport.x), min(box.high.y, viewport.y))
        return low.x <= high.x && low.y <= high.y ? (low, high) : nil
    }

    /// The elements of `rig` as the view builds them, against the projected boxes of the objects' own vertices.
    /// Returns the names without an element.
    static func checkElements(_ rig: Rig, _ controls: [ObjectControl], _ tag: String) throws -> [String] {
        let shapes: [Pickable] = Picking.elementPickables(rig.snapshot, level: rig.level)
        #expect(shapes.map(\.id).sorted() == controls.map(\.id).sorted(), "\(tag): one shape per element")
        let view: View = rig.view()
        let model: SceneControls = try SceneControls(controls)
        let elements: [SceneElement] = model.elements(pickables: shapes, viewProjection: view.matrix, viewport: phone)
        var hidden: [String] = []
        for (index, element) in elements.enumerated() {
            #expect(element.id == controls[index].id, "\(tag): order")
            let piece: Piece = try #require(rig.oracle.piece(element.id))
            let world: (low: Vec3, high: Vec3) = bounds(piece.corners)
            guard let box = cut(view.rectangle(corners(world.low, world.high)), phone) else {
                #expect(element.isHidden, "\(tag) \(piece.name): outside the view")
                hidden.append(piece.name)
                continue
            }
            let plain: SceneFrame = element.frame
            let low: Double = (Vec2(plain.x, plain.y) - box.low).length
            let high: Double = (Vec2(plain.x + plain.width, plain.y + plain.height) - box.high).length
            #expect(!element.isHidden && low < 1e-6 && high < 1e-6, "\(tag) \(piece.name): frame")
            let grown: SceneFrame = element.grown(minimum: 44, viewport: phone).frame
            #expect(grown.width >= 44 && grown.height >= 44, "\(tag) \(piece.name): at least 44 × 44")
            let covers: Bool = grown.x <= box.low.x + 1e-6 && grown.y <= box.low.y + 1e-6
                && grown.x + grown.width >= box.high.x - 1e-6 && grown.y + grown.height >= box.high.y - 1e-6
            #expect(covers, "\(tag) \(piece.name): the grown frame covers the object")
        }
        return hidden
    }

    @Test func accessibilityControls() throws {
        let counts: [Int] = [3, 6, 5, 8, 8]
        for (index, id) in Self.fixtureLevels.enumerated() {
            let rig: Rig = try Rig(try Self.level(id))
            let controls: [ObjectControl] = Map.controls(level: rig.level, play: rig.play)
            #expect(controls.map(\.id) == Array(Self.blocks(rig.level).dropLast().joined()), "\(id): order and ids")
            #expect(controls.count == counts[index], "\(id): \(controls.count) elements")
            for control in controls {
                let name: String = Self.name(control.id)
                let prism: Bool = control.id < 200
                #expect(control.label == Words.label(name), "\(id) \(name): label")
                #expect(control.value == Words.value(rig.facts, name), "\(id) \(name): value")
                #expect(control.kind == (prism ? ControlKind.adjustable : ControlKind.staticElement), "\(id) \(name)")
                #expect(control.actions == Self.commonActions, "\(id) \(name): actions")
                var reader: Rig = rig
                try reader.adjust(.activate, control.id)
                #expect(reader.selection == name && reader.spoken == [Words.reading(rig.facts, name)], "\(id) \(name)")
                // An adjustment selects its prism first and turns it once; a fruit or lantern does not adjust.
                for (action, step) in [(ControlAction.increment, "+1"), (ControlAction.decrement, "-1")] {
                    var turner: Rig = rig
                    try turner.key(prism ? .nextFruit : .nextPrism)
                    let before: String = turner.selection
                    try turner.adjust(action, control.id)
                    let k: Int = control.id - 100
                    let turns: Bool = prism && !rig.level.pinned.contains(k)
                    #expect(turner.sent == (turns ? ["p\(k) \(step) 1"] : []), "\(id) \(name) \(step)")
                    #expect(turner.selection == (prism ? name : before), "\(id) \(name) \(step): selection")
                }
            }
            let hidden: [String] = try Self.checkElements(rig, controls, id)
            #expect(hidden.isEmpty, "\(id): the first view shows every object")
        }
        // Close up some objects leave the view and lose their element; "Reset view" brings them back.
        var rig: Rig = try Rig(try Self.level("po-081"))
        let authored: OrbitCamera = rig.interaction.camera
        let controls: [ObjectControl] = Map.controls(level: rig.level, play: rig.play)
        try rig.pinch(try Self.emptyPoint(rig, Self.phone), factor: 6)
        #expect(rig.interaction.orbit.isMoved)
        let hidden: [String] = try Self.checkElements(rig, controls, "po-081 close up")
        print("PROBE elements outside the close view \(hidden)")
        #expect(!hidden.isEmpty && hidden.count < 8)
        #expect(try rig.adjust(.resetView, -1).cameraChanged && rig.interaction.camera == authored)
        #expect(try Self.checkElements(rig, controls, "po-081 reset").isEmpty && rig.sent.isEmpty)
    }

    // MARK: T-R03G1706-046 — refusals, texts, drawn state and replay (US5, SC-R03G1706-005, 006)

    @Test func refusalsAnnounceAndKeepTheState() throws {
        // The table of T-R03G1706-046: transcript, reason, cue, text ("" for none).
        let table: [(name: String, reason: String, cue: String, text: String)] = [
            ("refusal-1-ended-solved", "levelEnded", "", SceneAnnouncements.levelEnded(failed: false)),
            ("refusal-2-ended-impossible", "levelEnded", "", Words.impossible),
            ("refusal-3-stale-tick", "staleTick", "", ""),
            ("refusal-4-unknown-prism", "unknownPrism", "shakePrism", SceneAnnouncements.notPossible),
            ("refusal-5-bad-direction", "badDirection", "shakePrism", SceneAnnouncements.notPossible),
            ("refusal-6-pinned-prism", "pinnedPrism", "lockPrism", "Prism 0 is pinned"),
            ("refusal-7-budget", "budgetExhausted", "flashBudget", SceneAnnouncements.noMovesLeft),
            ("refusal-8-nothing-to-undo", "nothingToUndo", "", SceneAnnouncements.nothingToUndo),
            ("refusal-9-nothing-to-redo", "nothingToRedo", "", SceneAnnouncements.nothingToRedo),
            ("po-081-pinned-0", "", "lockPrism", "Prism 0 is pinned"),
        ]
        let specs: [Spec] = try Self.transcripts(["refusal", "pinned"])
        #expect(specs.count == 10)
        var reasons: Set<String> = []
        var right: Int = 0
        for row in table {
            let spec: Spec = try #require(specs.first { (spec: Spec) -> Bool in spec.name == row.name })
            let before: Play = try Self.played(try Self.level(spec.level), spec.setup ?? [])
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            let answered: Bool = rig.cues == (row.cue.isEmpty ? [] : [row.cue])
                && rig.spoken == (row.text.isEmpty ? [] : [row.text])
            #expect(answered, "\(spec.name): \(rig.cues) \(rig.spoken)")
            #expect(rig.refusals == (row.reason.isEmpty ? [] : [row.reason]), "\(spec.name): \(rig.refusals)")
            #expect(rig.play == before && rig.play.fingerprint == before.fingerprint, "\(spec.name): unchanged")
            #expect(rig.sent.count == (spec.kind == "refusal" ? 1 : 0), "\(spec.name): never sent twice")
            for refusal in rig.refusals { reasons.insert(refusal) }
            if answered && rig.play == before { right += 1 }
        }
        print("PROBE refusals \(right)/10")
        #expect(right == 10)
        #expect(reasons == Set(ActionRejected.Reason.allCases.map(\.rawValue)), "every reason: \(reasons)")
        // Case 7 by key: the sixth turn is sent once, refused and explained.
        var rig: Rig = try Rig(try Self.level("po-001"), setup: (1...5).map { (n: Int) -> String in "p0 +1 \(n)" })
        let before: Play = rig.play
        try rig.key(.nextPrism)
        rig.feedback = []
        try rig.key(.turn(direction: 1))
        #expect(before.moves == 5 && rig.sent == ["p0 +1 6"] && rig.refusals == ["budgetExhausted"])
        #expect(rig.play == before && rig.cues == ["flashBudget"] && rig.spoken == [SceneAnnouncements.noMovesLeft])
    }

    @Test func sweepOnAnEndedLevelExplainsOnce() throws {
        let cases: [(id: String, setup: [String], text: String)] = [
            ("po-001", ["p0 +1 1", "commit 2"], SceneAnnouncements.levelEnded(failed: false)),
            (Self.twinID, ["commit 1"], Words.impossible),
        ]
        for (id, setup, wanted) in cases {
            var rig: Rig = try Rig(try Self.level(id), setup: setup)
            let before: Play = rig.play
            #expect(before.outcome == (id == "po-001" ? .solved : .impossible))
            #expect(Map.endedText(before.outcome) == wanted)
            let from: Vec2 = try rig.prismPoint(0)
            let path: [Vec2] = try Self.ringPath(rig, 0, from: from, direction: 1, points: 60)
            for gesture in 1...2 {
                try rig.touch(.began, from, gap: 1)
                for p in path {
                    let output: Output = try rig.touch(.moved, p)
                    #expect(output.pending == nil, "\(id): nothing pending")
                }
                try rig.touch(.ended, path[path.count - 1])
                #expect(rig.spoken == Array(repeating: wanted, count: gesture), "\(id): once per gesture")
            }
            #expect(rig.sent.isEmpty && rig.play == before && !rig.cameraMoved && rig.cues.isEmpty, "\(id)")
            // A key and an adjustment explain too and send nothing.
            try rig.key(.nextPrism)
            rig.feedback = []
            try rig.key(.turn(direction: 1))
            try rig.adjust(.decrement, 100)
            #expect(rig.spoken == [wanted, wanted] && rig.sent.isEmpty && rig.play == before, "\(id): by key")
        }
    }

    @Test func acceptedTexts() throws {
        var rig: Rig = try Rig(try Self.level("po-041"))
        // Prism 0 selected: a turn and its undo read the prism; fruit 0 selected: redo and restart read the fruit.
        let steps: [(key: OrchardKeyCommand, part: String, direction: Int)] = [
            (.nextPrism, "prism 0", 2), (.turn(direction: 1), "prism 0", 3), (.undo, "prism 0", 2),
            (.previousFruit, "fruit 0", 2), (.redo, "fruit 0", 3), (.restart, "fruit 0", 2),
            (.clearSelection, "none", 2), (.undo, "none", 3), (.redo, "none", 2), (.restart, "none", 2),
        ]
        for (index, step) in steps.enumerated() {
            rig.feedback = []
            try rig.key(step.key)
            var said: [String] = []
            if step.part != "none" { said.append(Words.reading(rig.facts, step.part)) }
            #expect(rig.play.setting.directions[0] == step.direction, "step \(index)")
            #expect(rig.spoken == said && rig.cues.isEmpty, "step \(index): \(rig.spoken)")
        }
        #expect(rig.sent.count == 7 && rig.refusals.isEmpty && rig.problems.isEmpty)
        // A turn reads the turned prism, whatever is selected.
        try rig.key(.nextLantern)
        rig.feedback = []
        try rig.send(.turn(prism: "p1", direction: 1, tick: rig.tick))
        #expect(rig.spoken == [Words.reading(rig.facts, "prism 1")] && rig.selection == "lantern 0")
    }

    /// The announcements of a check on `level` after `setup`.
    static func checked(_ level: Level, _ setup: [String]) throws -> [String] {
        var rig: Rig = try Rig(level, setup: setup)
        let before: PhotonSetting = rig.play.setting
        try rig.key(.check)
        #expect(rig.refusals.isEmpty && rig.play.setting == before, "\(level.id): a check moves nothing")
        return rig.spoken
    }

    @Test func commitTexts() throws {
        let one: Level = try Self.level("po-001")
        #expect(try Self.checked(one, ["p0 +1 1"]) == [SceneAnnouncements.solved])
        #expect(try Self.checked(one, []) == ["Not solved yet \u{2014} fruit 0 is dark"])
        #expect(try Self.checked(try Self.level("po-074"), ["p2 +1 1"])
                == ["Not solved yet \u{2014} fruit 0 is bruised"])
        #expect(try Self.checked(try Self.loopLevel(), []) == ["Not solved yet \u{2014} the beam of lantern 0 is lost"])
        #expect(try Self.checked(try Self.twinLevel(), []) == ["No setting ripens this orchard"])
        #expect(Map.commitText(.open) == nil)
        // Every start of the catalog, against the own judgement.
        for entry in try Self.entries.get() {
            var play: Play = Play(level: entry.level)
            _ = play.apply(.commit(tick: 1))
            let wanted: String = Words.unripe(Facts(entry.level, entry.level.startSetting))
            #expect(Map.commitText(play.outcome) == wanted, "\(entry.level.id)")
        }
    }

    /// Edge case "A failed commit": after a check that does not solve, the play stays open and a turn and a second
    /// check are accepted through the same controller.
    @Test func failedCheckLeavesThePlayOpen() throws {
        var rig: Rig = try Rig(try Self.level("po-001"))
        try rig.select(prism: 0)
        let start: PhotonSetting = rig.play.setting
        rig.feedback = []
        try rig.key(.check)
        #expect(rig.spoken == [Words.unripe(rig.facts)] && rig.cues.isEmpty, "\(rig.spoken)")
        #expect(!rig.play.outcome.hasEnded && rig.play.setting == start && rig.play.moves == 0)
        #expect(rig.selection == "prism 0", "a check keeps the selection")
        let from: Vec2 = try rig.prismPoint(0)
        try rig.drag(from, try Self.ringPath(rig, 0, from: from, direction: 1))
        #expect(rig.play.setting.directions == [3] && rig.play.moves == 1 && rig.play.outcome == .open)
        try rig.key(.check)
        #expect(rig.play.outcome == .solved && rig.sent == ["commit 1", "p0 +1 2", "commit 3"], "\(rig.sent)")
        #expect(rig.spoken.last == SceneAnnouncements.solved && rig.refusals.isEmpty && rig.problems.isEmpty)
    }

    @Test func drawnStateNamesLevelSettingAndSelection() throws {
        var rig: Rig = try Rig(try Self.level("po-001"))
        let print: String = rig.level.fingerprint
        let start: PhotonSetting = rig.level.startSetting
        #expect(rig.interaction.drawnState(rig.play) == OrchardDrawnState(levelFingerprint: print, setting: start))
        try rig.key(.nextFruit)
        #expect(rig.interaction.drawnState(rig.play)
                == OrchardDrawnState(levelFingerprint: print, setting: start, selection: .fruit(0)))
        let from: Vec2 = try rig.prismPoint(0)
        let path: [Vec2] = try Self.ringPath(rig, 0, from: from, direction: 1)
        try rig.drag(from, path, release: false)
        let previewed: OrchardDrawnState = rig.interaction.drawnState(rig.play)
        let turned: PhotonSetting = PhotonSetting(directions: [3])
        #expect(previewed == OrchardDrawnState(levelFingerprint: print, setting: turned, selection: .prism(0)))
        #expect(rig.play.setting == start, "the preview is drawn, not played")
        try rig.touch(.ended, path[path.count - 1])
        #expect(rig.interaction.drawnState(rig.play) == previewed, "the turn changes nothing more on screen")
        // Two levels with equal directions and no selection are two drawn states.
        let five: Rig = try Rig(try Self.level("po-005"))
        let six: Rig = try Rig(try Self.level("po-006"))
        let a: OrchardDrawnState = five.interaction.drawnState(five.play)
        let b: OrchardDrawnState = six.interaction.drawnState(six.play)
        #expect(a.setting == b.setting && a.selection == nil && b.selection == nil && a != b)
    }

    @Test func highlightGainFollowsIncreaseContrast() throws {
        for gain in [0, 0.3, 0.5, 1] {
            let settings: OrchardInputSettings = try OrchardInputSettings(stepTravel: 24, touchRadius: 22,
                                                                          highlightGain: gain)
            #expect(Map.highlightGain(settings, increaseContrast: false) == gain)
            #expect(Map.highlightGain(settings, increaseContrast: true) == 1.0)
        }
        #expect(Map.highlightGain(.standard, increaseContrast: false) == 0.5)
    }

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        var lines: String = ""
        let specs: [Spec] = try Self.fixture.get().transcripts
        #expect(specs.count == 38)
        for spec in specs {
            let first: (rig: Rig, trace: [Output]) = try Self.run(spec)
            let second: (rig: Rig, trace: [Output]) = try Self.run(spec)
            #expect(first.trace == second.trace && first.rig.sent == second.rig.sent, "\(spec.name): outputs")
            #expect(first.rig.feedback == second.rig.feedback && first.rig.play == second.rig.play, "\(spec.name)")
            #expect(first.rig.interaction.camera == second.rig.interaction.camera, "\(spec.name): camera")
            #expect(first.rig.play.fingerprint == spec.expect.fingerprint, "\(spec.name): fingerprint")
            // The Core alone replays the list; a refused action changes nothing.
            let setup: [String] = spec.setup ?? []
            let applied: [String] = setup + first.rig.sent
            #expect(try Self.played(first.rig.level, applied) == first.rig.play, "\(spec.name): the Core alone")
            let sent: String = PhotonOrchardReplay.digest(first.rig.level, actions: try Self.actions(applied))
            let stored: [Action] = try Self.actions(setup + spec.expect.actions)
            #expect(sent == PhotonOrchardReplay.digest(first.rig.level, actions: stored), "\(spec.name): digest")
            lines += "\(spec.name) \(first.rig.play.fingerprint) \(sent)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE po-interaction-digest \(hex)")
        guard Self.pinnedInteractionDigest != "RECORD" else { return }
        #expect(hex == Self.pinnedInteractionDigest, "computed \(hex)")
    }
}
