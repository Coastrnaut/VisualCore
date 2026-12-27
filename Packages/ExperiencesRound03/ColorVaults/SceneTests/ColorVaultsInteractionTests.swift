// ColorVaultsInteractionTests — feature R03-G16-06 T-R03G1606-015, 016, 018, 020, 023, 025 (agent D)
// (FR-R03G1606-001 … 011; SC-R03G1606-001 … 006; spec US1 … US5, Edge Cases, Counterexamples 1 … 3; research D0 … D5,
// D7, D9, D10; data-model.md; contracts/interaction.md §ColorVaultsScene). Host tests of the pure input controller.
//
// The tests are independent evidence. Expectations come from four oracles written here, none of which calls the
// picker, the controller or its texts:
//   - `Facts`: hues, light, clashes and verdicts recomputed from the level's integers;
//   - `Words`: the readings and texts of the spec written out again;
//   - `Oracle`: a two-sided ray test over the coded triangles (`SceneTestGeometry`), nearest in depth, else the piece
//     whose projected triangles come nearest within 22 points, else nothing;
//   - ring sweeps follow a circle in the room's floor plane, clockwise seen from above (north to east), projected
//     point by point, so no test takes its direction from `RingTwist`.
//
// Fixture: Fixtures/interaction-transcripts.json (schema 1, sorted keys, viewport 390 × 844, synthetic times): the 16
// touch intents of SC-001 (plus, long, returned, minus), one drag per pinned gate (12) and nine refusals (the tenth
// case of SC-005 is `cv-021-pinned-2`). Per transcript: name, kind, level, optional setup actions, the parity intent, a
// note, the steps and the expected actions, moves, fingerprint, refusals, announcements ("@" names a shared text), cues
// and camera change. The stored fingerprints were computed by a separate model of the rules, not by this package; the
// tests compare them with a fresh `ColorVaultsPlay` and with the played transcript. Steps:
//   - `pointer` {id, phase, at, t}: `at` is "gate k" (its touch-down point, research D9) or "here" (the last point);
//   - `sweep` {gate, direction, path, points, t}: moves `moveGap` apart from the last point; path "ring" follows the
//     projected ring, "right" and "left" screen x, "back" returns along the moves of the sweep before it;
//   - `key` {command}, `forge` {action} (an action no input produced), `tick` {n} (the caller's tick);
// with optional checks after it: `selection` and `pending` ("g1 +1" or "none").
//
// Actions are text: "g1 +1 5" is a turn of g1 by +1 at tick 5; "undo 1", "redo 1", "restart 1", "commit 1".
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
@testable import ColorVaultsScene

@Suite("ColorVaultsInteraction")
struct ColorVaultsInteractionTests {
    typealias Level = ColorVaultsLevel
    typealias Snapshot = VaultSceneSnapshot
    typealias Action = ColorVaultsAction
    typealias Play = ColorVaultsPlay
    typealias Output = VaultInteractionOutput
    typealias Box = (low: Vec2, high: Vec2)

    // MARK: Constants

    /// The interaction digest. "RECORD" prints the value as `PROBE cv-interaction-digest <hex>` and passes; the lead
    /// writes the value here after two agreeing host runs (T-R03G1606-029), and the test then asserts it.
    static let pinnedInteractionDigest: String = "90414106f09aaaa67ce599ee1e279fa8e11045638ab6f1d949020878f70c7a29"
    static let phone: Vec2 = Vec2(390, 844)
    static let wide: Vec2 = Vec2(844, 390)
    static let touchRadius: Double = 22
    /// The dead zone round a ring's projected centre, points (research D3, amended 2026-12-26).
    static let deadZone: Double = 8
    static let moveGap: Double = 0.02
    static let fixtureLevels: [String] = ["cv-001", "cv-021", "cv-041", "cv-061", "cv-081"]
    static let parityKinds: [String] = ["plus", "long", "returned", "minus"]
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]

    enum FixtureError: Error { case missing(String) }

    // MARK: Levels

    static let entries: Result<[VaultCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[VaultCurriculumEntry], any Error> {
        do { return .success(try ColorVaultsCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> VaultCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw FixtureError.missing(id)
    }

    /// Counterexample 1 of R03-G16-01 (rebuilt here: a test target cannot import another): no setting solves it.
    static func clashLevel(certified: Bool) throws -> Level {
        try Level(id: "r03-g16-cx-clash", parents: [-1, 0, 0, 0, 3], source: 4, shifts: [0, 11, 6, 1, 7],
                  filterStarts: [0, 4, 7, 8, 3], filterWidths: [0, 3, 0, 2, 0], pinned: [1, 2, 4],
                  targets: [-1, -1, 10, 4, -1], budget: 6, certifiedImpossible: certified)
    }

    static func level(_ id: String) throws -> Level {
        id == "r03-g16-cx-clash" ? try clashLevel(certified: true) : try entry(id).level
    }

    // MARK: Oracle 1 — the facts of a setting, from the level's integers

    struct Facts {
        let level: Level
        let shifts: [Int]
        var hues: [Int] = []
        var lit: [Bool] = []
        var clashes: [[Int]] = []
        var astray: [Int] = []
        var leaks: [Int] = []
        /// The lit inner rooms (one tube each) and the targeted inner rooms (one beacon each).
        var tubes: [Int] = []
        var beacons: [Int] = []

        init(_ level: Level, _ setting: VaultSetting) {
            self.level = level
            self.shifts = setting.shifts
            let n: Int = level.parents.count
            for c in 0..<n {
                if c == 0 {
                    hues.append(level.source)
                    lit.append(true)
                    continue
                }
                let hue: Int = (hues[level.parents[c]] + setting.shifts[c]) % 12
                hues.append(hue)
                lit.append(lit[level.parents[c]] && !absorbs(c, hue: hue))
                if lit[c] { tubes.append(c) }
                if level.targets[c] >= 0 { beacons.append(c) }
            }
            for a in 0..<n {
                for b in (a + 1)..<max(n, a + 1) {
                    let wall: Bool = level.parents[b] == a || (a > 0 && level.parents[a] == level.parents[b])
                    if wall && lit[a] && lit[b] && hues[a] == hues[b] { clashes.append([a, b]) }
                }
                let target: Int = level.targets[a]
                if target == 12 && lit[a] { leaks.append(a) }
                if target >= 0 && target < 12 && !(lit[a] && hues[a] == target) { astray.append(a) }
            }
        }

        func absorbs(_ chamber: Int, hue: Int) -> Bool {
            (hue - level.filterStarts[chamber] + 12) % 12 < level.filterWidths[chamber]
        }
    }

    // MARK: Oracle 2 — the spec's words

    enum Words {
        static let selectGate: String = "Select a gate first"
        static let impossible: String = "No setting lights this vault"
        static let notSolved: String = "Not solved yet \u{2014} "

        /// "hue h (shape, marks)": four shapes of three hues each, one to three marks.
        static func hue(_ h: Int) -> String {
            let shapes: [String] = ["circle", "triangle", "square", "diamond"]
            let marks: [String] = ["one mark", "two marks", "three marks"]
            return "hue \(h) (\(shapes[h / 3]), \(marks[h % 3]))"
        }

        /// "clear glass", or the filter arc; one hue is singular (lead ruling, 2026-12-26).
        static func filter(_ level: Level, _ k: Int) -> String {
            let width: Int = level.filterWidths[k]
            if width == 0 { return "clear glass" }
            return "filter of \(width) " + (width == 1 ? "hue" : "hues") + " from hue \(level.filterStarts[k])"
        }

        static func gateState(_ f: Facts, _ k: Int) -> String {
            if !f.lit[f.level.parents[k]] { return "no light reaches it" }
            return f.lit[k] ? "passes light" : "absorbs this hue, chamber \(k) is dark"
        }

        static func gateValue(_ f: Facts, _ k: Int) -> String {
            let head: String = "into chamber \(k): shift \(f.shifts[k]), pointer on \(hue(f.hues[k])), "
            let tail: String = f.level.pinned.contains(k) ? "pinned" : "turnable"
            return head + filter(f.level, k) + ", " + gateState(f, k) + ", " + tail
        }

        static func roomLabel(_ c: Int) -> String { c == 0 ? "Outer vault" : "Chamber \(c)" }

        static func roomValue(_ f: Facts, _ c: Int) -> String {
            var parts: [String] = []
            if c > 0 { parts.append("inside chamber \(f.level.parents[c])") }
            parts.append(hue(f.hues[c]))
            parts.append(f.lit[c] ? "lit" : "dark")
            let target: Int = f.level.targets[c]
            if target < 0 {
                parts.append("no target")
            } else if target == 12 {
                parts.append("target dark")
                parts.append(f.lit[c] ? "leaks" : "holds")
            } else {
                parts.append("target " + hue(target))
                parts.append(f.astray.contains(c) ? "astray" : "holds")
            }
            for wall in f.clashes where wall.contains(c) {
                parts.append("clashes with chamber \(wall[0] == c ? wall[1] : wall[0])")
            }
            return parts.joined(separator: ", ")
        }

        static func clash(_ f: Facts, _ wall: [Int]) -> String {
            "Clash: chambers \(wall[0]) and \(wall[1]) are both lit " + hue(f.hues[wall[0]])
        }

        /// The full reading of a part name ("gate k", "room c" or "clash b").
        static func reading(_ f: Facts, _ name: String) -> String {
            let words: [Substring] = name.split(separator: " ")
            guard words.count == 2, let i = Int(words[1]) else { return "" }
            switch words[0] {
            case "gate": return "Gate \(i) " + gateValue(f, i)
            case "room": return roomLabel(i) + ", " + roomValue(f, i)
            default: return clash(f, f.clashes[i])
            }
        }

        /// The text after a check that did not solve: the first failing list of the judgement.
        static func unmatched(_ f: Facts) -> String {
            if let a = f.astray.first {
                let shown: String = f.lit[a] ? "shows " + hue(f.hues[a]) : "is dark"
                return notSolved + "chamber \(a) " + shown + ", wants " + hue(f.level.targets[a])
            }
            if let a = f.leaks.first { return notSolved + "chamber \(a) is lit, wants dark" }
            guard let wall = f.clashes.first else { return SceneAnnouncements.solved }
            return notSolved + "chambers \(wall[0]) and \(wall[1]) are both lit " + hue(f.hues[wall[0]])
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

    // MARK: Oracle 3 — the rooms and the ray test

    /// One room from the layout rules of R03-G16-04, written again.
    struct Room {
        var x: Double = 0
        var z: Double = 0
        var r: Double = 4
        var bottom: Double = 0
        var centre: Vec3 { Vec3(x, bottom, z) }
    }

    static func rooms(_ level: Level) -> [Room] {
        var out: [Room] = [Room()]
        for c in 1..<level.parents.count {
            let parent: Int = level.parents[c]
            var siblings: [Int] = []
            for i in 1..<level.parents.count where level.parents[i] == parent { siblings.append(i) }
            let turn: Double = 2 * Double.pi * Double(siblings.firstIndex(of: c) ?? 0) / Double(siblings.count)
            let p: Room = out[parent]
            // Child j lies half a circumradius out, j ÷ c of a turn counter-clockwise from north (north is −z).
            out.append(Room(x: p.x - 0.5 * p.r * sin(turn), z: p.z - 0.5 * p.r * cos(turn), r: 0.38 * p.r,
                            bottom: p.bottom + 0.14))
        }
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

    /// One piece of the ray test: its pick id, the part it names and its corners, boxed 32 triangles at a time.
    struct Piece {
        let id: Int
        let name: String
        let corners: [Vec3]
        var boxes: [(low: Vec3, high: Vec3, begin: Int, end: Int)] = []

        init(id: Int, name: String, mesh: Mesh, triangles: [Int]) {
            self.id = id
            self.name = name
            var list: [Vec3] = []
            for t in triangles {
                for k in 0..<3 { list.append(mesh.positions[Int(mesh.indices[3 * t + k])]) }
            }
            corners = list
            let pad: Vec3 = Vec3(1e-6, 1e-6, 1e-6)
            for k in stride(from: 0, to: list.count, by: 96) {
                let end: Int = min(k + 96, list.count)
                let box: (low: Vec3, high: Vec3) = ColorVaultsInteractionTests.bounds(Array(list[k..<end]))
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

        /// The screen rectangle of a world box's corners, inside the viewport.
        func rectangle(_ low: Vec3, _ high: Vec3) -> Box {
            var a: Vec2 = viewport
            var b: Vec2 = Vec2(0, 0)
            for i in 0..<8 {
                let x: Double = i & 1 == 0 ? low.x : high.x
                let y: Double = i & 2 == 0 ? low.y : high.y
                let z: Double = i & 4 == 0 ? low.z : high.z
                guard let p = screen(Vec3(x, y, z)) else { continue }
                a = Vec2(min(a.x, p.x), min(a.y, p.y))
                b = Vec2(max(b.x, p.x), max(b.y, p.y))
            }
            return (Vec2(max(a.x, 0), max(a.y, 0)), Vec2(min(b.x, viewport.x), min(b.y, viewport.y)))
        }
    }

    struct Oracle {
        var pieces: [Piece] = []

        init(_ snapshot: Snapshot, _ level: Level) throws {
            let f: Facts = Facts(level, snapshot.setting)
            for part in snapshot.parts {
                let all: Int = part.mesh.indices.count / 3
                switch part.kind {
                case .gate:
                    pieces.append(Piece(id: 200 + part.index, name: "gate \(part.index)", mesh: part.mesh,
                                        triangles: Array(0..<all)))
                case .clashes:
                    let share: Int = all / f.clashes.count
                    for b in 0..<f.clashes.count {
                        pieces.append(Piece(id: 500 + b, name: "clash \(b)", mesh: part.mesh,
                                            triangles: Array((b * share)..<((b + 1) * share))))
                    }
                case .vault:
                    try add(part, 100, Array(0..<f.hues.count), snapshot, level)
                case .lights:
                    try add(part, 300, f.tubes, snapshot, level)
                case .targets:
                    try add(part, 400, f.beacons, snapshot, level)
                }
            }
        }

        private mutating func add(_ part: VaultScenePart, _ base: Int, _ owners: [Int], _ snapshot: Snapshot,
                                  _ level: Level) throws {
            let mesh: Mesh = try #require(try VaultPartCodes.coded(part, snapshot: snapshot, level: level))
            for (code, chamber) in owners.enumerated() {
                let triangles: [Int] = VertexCode.triangles(of: mesh, codes: code...code, scale: 16)
                pieces.append(Piece(id: base + code, name: "room \(chamber)", mesh: mesh, triangles: triangles))
            }
        }

        func piece(_ id: Int) -> Piece? {
            for piece in pieces where piece.id == id { return piece }
            return nil
        }

        /// The piece whose surface is nearest in depth at `p`.
        func surface(_ p: Vec2, _ view: View) -> Piece? {
            guard let ray = view.ray(p) else { return nil }
            var best: Piece? = nil
            var nearest: Double = Double.infinity
            for piece in pieces {
                guard let t = piece.entry(ray.o, ray.d), t < nearest else { continue }
                best = piece
                nearest = t
            }
            return best
        }

        /// What a touch at `p` must name: the surface, else the nearest piece within 22 points, else "none".
        func name(_ p: Vec2, _ view: View) -> String {
            if let hit = surface(p, view) { return hit.name }
            var best: String = "none"
            var nearest: Double = ColorVaultsInteractionTests.touchRadius
            for piece in pieces {
                let distance: Double = piece.screenDistance(p, view)
                if distance < nearest {
                    best = piece.name
                    nearest = distance
                }
            }
            return best
        }

        /// Research D9: the projected centroid of the triangle nearest `anchor` that the ray test names as piece `id`.
        func touchPoint(_ id: Int, anchor: Vec3, _ view: View) -> Vec2? {
            typealias Candidate = (distance: Double, index: Int, point: Vec3)
            guard let piece = piece(id) else { return nil }
            var list: [Candidate] = []
            for k in stride(from: 0, to: piece.corners.count, by: 3) {
                let c: Vec3 = (piece.corners[k] + piece.corners[k + 1] + piece.corners[k + 2]) / 3
                list.append(((c - anchor).length, k, c))
            }
            list.sort { (a: Candidate, b: Candidate) -> Bool in
                a.distance != b.distance ? a.distance < b.distance : a.index < b.index
            }
            for item in list {
                guard let p = view.screen(item.point), SceneTestGeometry.inside(p, view.viewport, margin: 2),
                      surface(p, view)?.id == id else { continue }
                return p
            }
            return nil
        }

        /// The touch point of piece `id` nearest its first corner.
        func anyPoint(_ id: Int, _ view: View) -> Vec2? {
            guard let piece = piece(id), let first = piece.corners.first else { return nil }
            return touchPoint(id, anchor: first, view)
        }
    }

    /// Gate `k`'s pointer: radius 1.08 r at the hue's angle (clockwise from north), 0.07 r over its tile.
    static func pointer(_ f: Facts, _ k: Int) -> Vec3 {
        let room: Room = rooms(f.level)[k]
        let angle: Double = 2 * Double.pi * Double(f.hues[k]) / 12
        let rise: Double = (f.absorbs(k, hue: f.hues[k]) ? 0.18 : 0.06) + 0.07
        return Vec3(room.x + 1.08 * room.r * sin(angle), room.bottom + rise * room.r,
                    room.z - 1.08 * room.r * cos(angle))
    }

    /// The first grid point the oracle names empty.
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
        typealias Tests = ColorVaultsInteractionTests

        let level: Level
        var play: Play
        var cache: VaultSceneCache
        var snapshot: Snapshot
        var oracle: Oracle
        var interaction: ColorVaultsInteraction
        var tick: Int
        var clock: Double = 0
        var sent: [String] = []
        var refusals: [String] = []
        var feedback: [VaultFeedback] = []
        var cameraMoved: Bool = false
        /// Breaches of the output contract: more than one action, an output that disagrees with the controller, an
        /// orbit outside its limits.
        var problems: [String] = []

        init(_ level: Level, setup: [String] = [], viewport: Vec2 = Tests.phone) throws {
            self.level = level
            play = try Tests.played(level, setup)
            cache = VaultSceneCache(level: level)
            snapshot = try cache.snapshot(setting: play.setting, tier: 0)
            oracle = try Oracle(snapshot, level)
            interaction = ColorVaultsInteraction(level: level, snapshot: snapshot, aspect: viewport.x / viewport.y)
            tick = (play.tick ?? 0) + 1
        }

        var facts: Facts { Facts(level, play.setting) }
        var selection: String { Tests.text(interaction.selection) }
        var spoken: [String] { Tests.spoken(feedback) }
        var cues: [String] { Tests.cues(feedback) }
        var preview: VaultSetting? { interaction.previewSetting(play) }
        func view(_ viewport: Vec2 = Tests.phone) -> View { View(interaction.camera, viewport) }

        /// The touch-down point of gate `k`.
        func gatePoint(_ k: Int) throws -> Vec2 {
            let anchor: Vec3 = Tests.pointer(facts, k)
            return try #require(oracle.touchPoint(200 + k, anchor: anchor, view()), "\(level.id) gate \(k)")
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
        mutating func drag(_ from: Vec2, _ points: [Vec2], release: Bool = true, viewport: Vec2 = Tests.phone) throws {
            try touch(.began, from, gap: 1, viewport: viewport)
            for p in points { try touch(.moved, p, viewport: viewport) }
            if release { try touch(.ended, points.last ?? from, viewport: viewport) }
        }

        mutating func key(_ command: VaultKeyCommand) throws {
            try settle(interaction.command(command, play: play, tick: tick))
        }

        mutating func adjust(_ action: ControlAction, _ id: Int) throws {
            try settle(interaction.accessibility(action, control: id, play: play, tick: tick))
        }

        /// Tab until gate `k` is selected (at most one round).
        mutating func select(gate k: Int) throws {
            for _ in 1..<level.chamberCount where selection != "gate \(k)" { try key(.nextGate) }
            #expect(selection == "gate \(k)", "Tab reaches gate \(k)")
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
            let yaw: Bool = orbit.limits.yaw.contains(orbit.yaw)
            let pitch: Bool = orbit.limits.pitch.contains(orbit.pitch)
            if !yaw || !pitch || !orbit.limits.distance.contains(orbit.distance) { problems.append("orbit limits") }
            for action in output.actions { try send(action) }
            return output
        }

        /// Applies `action` once and reports the outcome to the controller.
        mutating func send(_ action: Action) throws {
            sent.append(Tests.text(action))
            tick += 1
            switch play.apply(action) {
            case .success:
                if play.setting != snapshot.setting {
                    snapshot = try cache.snapshot(setting: play.setting, tier: 0)
                    oracle = try Oracle(snapshot, level)
                }
                feedback += interaction.accepted(action, play: play)
            case .failure(let rejection):
                refusals.append(rejection.reason.rawValue + " " + rejection.cue.rawValue)
                feedback += interaction.rejected(rejection, action: action, play: play)
            }
        }
    }

    // MARK: Text forms

    static func text(_ selection: VaultSelection?) -> String {
        switch selection {
        case .gate(let k)?: return "gate \(k)"
        case .room(let c)?: return "room \(c)"
        case nil: return "none"
        }
    }

    static func text(_ pick: VaultPick) -> String {
        switch pick {
        case .control(.gate(let k)): return "gate \(k)"
        case .control(.room(let c)): return "room \(c)"
        case .control(.clash(let b)): return "clash \(b)"
        case .blocker: return "blocker"
        case .none: return "none"
        }
    }

    static func text(_ pending: VaultPendingTurn?) -> String {
        guard let pending else { return "none" }
        return "g\(pending.gate) " + signed(pending.count)
    }

    static func signed(_ value: Int) -> String { value > 0 ? "+\(value)" : "\(value)" }

    static func text(_ action: Action) -> String {
        switch action {
        case .turn(let gate, let direction, let tick): return gate + " " + signed(direction) + " \(tick)"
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
        default: return .turn(gate: words[0], direction: try #require(Int(words[1])), tick: tick)
        }
    }

    static func actions(_ texts: [String]) throws -> [Action] {
        var out: [Action] = []
        for text in texts { out.append(try action(text)) }
        return out
    }

    static func spoken(_ feedback: [VaultFeedback]) -> [String] {
        var out: [String] = []
        for case .announce(let text) in feedback { out.append(text) }
        return out
    }

    /// The visible cues (a refusal without one carries `none`).
    static func cues(_ feedback: [VaultFeedback]) -> [String] {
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

    /// The start setting of `level` with gate `gate` turned by the rules.
    static func turned(_ level: Level, _ gate: Int, _ direction: Int) throws -> VaultSetting {
        let turn: DialTurn = try #require(DialTurn(control: gate, direction: direction))
        return try #require(ColorVaultsField.turned(level, level.startSetting, turn))
    }

    // MARK: Sweeps

    /// Moves from `from` round gate `gate`'s room: the point of the floor plane under the finger turns about the room's
    /// centre, clockwise seen from above for +1, until the image has moved `points` points (about 6 a move).
    static func ringPath(_ rig: Rig, _ gate: Int, from: Vec2, direction: Int, points: Double) throws -> [Vec2] {
        let view: View = rig.view()
        let room: Room = rooms(rig.level)[gate]
        let ray: (o: Vec3, d: Vec3) = try #require(view.ray(from))
        let world: Vec3 = ray.o + ray.d * ((room.bottom - ray.o.y) / ray.d.y)
        let radius: Double = Vec2(world.x - room.x, world.z - room.z).length
        var angle: Double = atan2(world.x - room.x, room.z - world.z)
        var out: [Vec2] = []
        var last: Vec2 = from
        var total: Double = 0
        var since: Double = 0
        while total < points {
            angle += Double(direction) * Double.pi / 720
            let p: Vec3 = Vec3(room.x + radius * sin(angle), room.bottom, room.z - radius * cos(angle))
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

    /// Whether a touch at `from` twists gate `gate` by its ring: the ring's extent (the farthest image of its four rim
    /// points along world x and z, the documented measure of `RingTwist`) reaches 22 points and the finger is at least
    /// 8 points from the image of the centre.
    static func ringIsUsable(_ rig: Rig, _ gate: Int, from: Vec2) throws -> Bool {
        let view: View = rig.view()
        let room: Room = rooms(rig.level)[gate]
        let centre: Vec2 = try #require(view.screen(room.centre))
        let radius: Double = 1.08 * room.r
        var extent: Double = 0
        for side in [Vec3(radius, 0, 0), Vec3(-radius, 0, 0), Vec3(0, 0, radius), Vec3(0, 0, -radius)] {
            let image: Vec2 = try #require(view.screen(room.centre + side))
            extent = max(extent, (image - centre).length)
        }
        return extent >= touchRadius && (from - centre).length >= deadZone
    }

    /// The oracle's own ring travel of a finger from `from` along `path`: the tangential part of every move about the
    /// image of the room's centre, clockwise positive; a move that ends within 8 points of that centre counts 0.
    static func ringTravel(_ rig: Rig, _ gate: Int, from: Vec2, _ path: [Vec2]) throws -> Double {
        let centre: Vec2 = try #require(rig.view().screen(rooms(rig.level)[gate].centre))
        var travel: Double = 0
        var last: Vec2 = from
        for p in path {
            let arm: Vec2 = p - centre
            if arm.length >= deadZone { travel += arm.cross(p - last) / arm.length }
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
        let note: [String]
        let steps: [Step]
        let expect: Expect
    }

    struct Intent: Decodable, Sendable {
        let gate: Int
        let direction: Int
    }

    struct Step: Decodable, Sendable {
        let op: String
        let id: Int?
        let phase: String?
        let at: String?
        let t: Double?
        let gate: Int?
        let direction: Int?
        let path: String?
        let points: Double?
        let command: String?
        let action: String?
        let n: Int?
        let selection: String?
        let pending: String?
    }

    struct Expect: Decodable, Sendable {
        let actions: [String]
        let moves: Int
        let fingerprint: String
        let refusals: [String]
        let spoken: [String]?
        let cues: [String]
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
                let phase: PointerPhase = step.phase == "began" ? .began : .ended
                if let at = step.at, at.hasPrefix("gate "), let k = Int(at.dropFirst(5)) { last = try rig.gatePoint(k) }
                if phase == .began { moves = [last] }
                trace.append(try rig.touch(phase, last, id: step.id ?? 1))
            case "sweep":
                let gate: Int = try #require(step.gate)
                let direction: Int = try #require(step.direction)
                let points: Double = try #require(step.points)
                let path: [Vec2]
                switch step.path {
                case "ring": path = try ringPath(rig, gate, from: last, direction: direction, points: points)
                case "back": path = Array(moves.dropLast().reversed())
                default: path = linePath(last, Vec2(Double(direction) * points, 0))
                }
                if step.path != "back" && !rig.level.pinned.contains(gate) {
                    let ring: Bool = try ringIsUsable(rig, gate, from: last)
                    #expect(ring == (step.path == "ring"), "\(tag): usable ring \(ring)")
                    var travel: Double = path[path.count - 1].x - last.x
                    if ring { travel = try ringTravel(rig, gate, from: last, path) }
                    #expect(travel * Double(direction) > 14, "\(tag): over half a step of travel (\(travel))")
                }
                moves += path
                for p in path {
                    let output: Output = try rig.touch(.moved, p)
                    #expect(output.actions.isEmpty, "\(tag): no action before the release")
                    trace.append(output)
                }
                last = path.last ?? last
            case "key":
                try rig.key(step.command == "undo" ? .undo : .redo)
            case "forge":
                try rig.send(try action(step.action ?? ""))
            case "tick":
                rig.tick = step.n ?? 0
            default:
                throw FixtureError.missing("step \(step.op)")
            }
            if let wanted = step.selection { #expect(rig.selection == wanted, "\(tag): selection") }
            if let wanted = step.pending { #expect(text(rig.interaction.pending) == wanted, "\(tag): pending") }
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
        #expect(rig.refusals == expect.refusals, "\(spec.name): refusals")
        #expect(rig.cues == expect.cues, "\(spec.name): cues")
        if let spoken = expect.spoken { #expect(rig.spoken == Words.resolve(spoken), "\(spec.name): spoken") }
        #expect(rig.cameraMoved == expect.cameraMoved, "\(spec.name): camera")
        #expect(rig.problems.isEmpty, "\(spec.name): \(rig.problems)")
        #expect(rig.interaction.pending == nil && rig.preview == nil, "\(spec.name): nothing pending at the end")
    }

    // MARK: T-R03G1606-015 — the frame, settings, pickables, targets and ring

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1 && fixture.viewport == [390, 844] && fixture.stepTravel == 24)
        var names: Set<String> = []
        var counts: [String: Int] = [:]
        for spec in fixture.transcripts {
            #expect(names.insert(spec.name).inserted, "unique name \(spec.name)")
            #expect(!spec.note.isEmpty && spec.expect.fingerprint.count == 64, "\(spec.name)")
            counts[spec.kind, default: 0] += 1
            #expect((spec.intent != nil) == Self.parityKinds.contains(spec.kind), "\(spec.name): intent")
            var now: Double = 0
            for step in spec.steps {
                guard let t = step.t else { continue }
                #expect(t > now, "\(spec.name): times grow")
                // A sweep makes about points ÷ 6 moves; twice that bounds its end.
                now = t + Self.moveGap * (step.points ?? 0) / 3
            }
        }
        #expect(counts == ["plus": 4, "long": 4, "returned": 4, "minus": 4, "pinned": 12, "refusal": 9])
    }

    @Test func levelFactsMatchTheFixture() throws {
        let rows: [(id: String, turns: [Int], pinned: [Int], hues: [Int], dark: [Int], clashes: [[Int]])] = [
            ("cv-001", [1], [], [3, 3], [], [[0, 1]]),
            ("cv-021", [1], [2, 3, 4], [5, 2, 8, 9, 11], [], []),
            ("cv-041", [1, 3], [2, 4], [8, 11, 9, 0, 10], [4], []),
            ("cv-061", [1, 4], [2, 3], [7, 11, 6, 3, 9], [], []),
            ("cv-081", [1, 6, 7], [2, 3, 4, 5, 8], [3, 1, 10, 7, 0, 11, 3, 8, 8], [6], []),
        ]
        for row in rows {
            let level: Level = try Self.level(row.id)
            let f: Facts = Facts(level, level.startSetting)
            var dark: [Int] = []
            for c in 0..<f.lit.count where !f.lit[c] { dark.append(c) }
            #expect(level.turnableGates == row.turns && level.pinned == row.pinned, "\(row.id): gates")
            #expect(f.hues == row.hues && f.clashes == row.clashes && dark == row.dark, "\(row.id): start setting")
        }
        let impossible: Level = try Self.clashLevel(certified: true)
        #expect(ColorVaultsField.judge(impossible, impossible.startSetting) == .impossible)
    }

    /// Every one of the 21 gates of the five levels has a touch-down point; a room hides the pointer of cv-041's gates
    /// 1 and 3 (research D0), so the rule is needed.
    @Test func everyGateHasATouchDownPoint() throws {
        var gates: Int = 0
        var hidden: [String] = []
        for id in Self.fixtureLevels {
            let rig: Rig = try Rig(try Self.level(id))
            let view: View = rig.view()
            for k in 1..<rig.level.chamberCount {
                let p: Vec2 = try rig.gatePoint(k)
                #expect(rig.oracle.name(p, view) == "gate \(k)", "\(id) gate \(k)")
                gates += 1
                let tip: Vec2 = try #require(view.screen(Self.pointer(rig.facts, k)))
                if rig.oracle.surface(tip, view)?.id != 200 + k { hidden.append("\(id) gate \(k)") }
            }
        }
        print("PROBE touch-down gates \(gates) hidden pointers \(hidden.count) \(hidden)")
        #expect(gates == 21)
        #expect(hidden.contains("cv-041 gate 1") && hidden.contains("cv-041 gate 3"))
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: VaultInputSettings = VaultInputSettings.standard
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5)
        _ = try VaultInputSettings(stepTravel: 8, touchRadius: 22, highlightGain: 0)
        _ = try VaultInputSettings(stepTravel: 64, touchRadius: 44, highlightGain: 1)
        let names: [String] = ["stepTravel", "touchRadius", "highlightGain"]
        let bad: [[Double]] = [[7.9, 64.1], [21.9, 44.1], [-0.1, 1.1]]
        for field in 0..<3 {
            for value in bad[field] + [Double.nan, Double.infinity] {
                var values: [Double] = [24, 22, 0.5]
                values[field] = value
                var refusal: VaultInputError? = nil
                do {
                    _ = try VaultInputSettings(stepTravel: values[0], touchRadius: values[1], highlightGain: values[2])
                } catch {
                    refusal = error as VaultInputError
                }
                guard case .setting(let name, let found)? = refusal else {
                    Issue.record("\(names[field]) \(value) was accepted")
                    continue
                }
                #expect(name == names[field] && (found == value || (found.isNaN && value.isNaN)))
                #expect(refusal?.reasonCode == "r3-g16.input")
            }
        }
    }

    static func ids(_ snapshot: Snapshot, _ level: Level) -> [Int] {
        ColorVaultsPicking.pickables(snapshot, level: level).map(\.id).sorted()
    }

    /// `s` with the meshes of `kinds` doubled (their coding then fails, the surface stays) and other clash records.
    static func forged(_ s: Snapshot, _ kinds: [VaultPartKind], clashes: [[Int]]? = nil) throws -> Snapshot {
        var parts: [VaultScenePart] = []
        for part in s.parts {
            let mesh: Mesh = kinds.contains(part.kind) ? try Mesh.merged([part.mesh, part.mesh]) : part.mesh
            parts.append(VaultScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh,
                                        records: part.records))
        }
        return Snapshot(levelFingerprint: s.levelFingerprint, setting: s.setting, tier: s.tier,
                        detailTier: s.detailTier, parts: parts, chambers: s.chambers, gates: s.gates,
                        lights: s.lights, targets: s.targets, clashes: clashes ?? s.clashes,
                        judgement: s.judgement, vertexCount: s.vertexCount, drawCalls: s.drawCalls,
                        boundsCentre: s.boundsCentre, boundsRadius: s.boundsRadius)
    }

    @Test func pickablesCoverEveryPiece() throws {
        for id in Self.fixtureLevels {
            let level: Level = try Self.level(id)
            let snapshot: Snapshot = try ColorVaultsSceneCompiler.compile(level, setting: level.startSetting, tier: 0)
            let f: Facts = Facts(level, level.startSetting)
            let floors: [Int] = Array(100..<(100 + level.chamberCount))
            let gates: [Int] = Array(201..<(200 + level.chamberCount))
            let tubes: [Int] = Array(300..<(300 + f.tubes.count))
            let beacons: [Int] = Array(400..<(400 + f.beacons.count))
            let bars: [Int] = Array(500..<(500 + f.clashes.count))
            #expect(Self.ids(snapshot, level) == floors + gates + tubes + beacons + bars, "\(id): one per piece")
            let noVault: Snapshot = try Self.forged(snapshot, [.vault])
            #expect(Self.ids(noVault, level) == [100] + gates + tubes + beacons + bars, "\(id): the vault failed")
            // One tube or one beacon still names its room; several share the blocker 900.
            let bare: Snapshot = try Self.forged(snapshot, [.vault, .lights, .targets])
            var closed: [Int] = [100] + gates
            if f.tubes.count == 1 { closed.append(300) }
            if f.beacons.count == 1 { closed.append(400) }
            closed += bars
            if f.tubes.count > 1 || f.beacons.count > 1 { closed.append(900) }
            #expect(Self.ids(bare, level) == closed, "\(id): every coded part failed")
        }
        let level: Level = try Self.level("cv-001")
        let snapshot: Snapshot = try ColorVaultsSceneCompiler.compile(level, setting: level.startSetting, tier: 0)
        var triangles: Int = 0
        for part in snapshot.parts where part.kind == .clashes { triangles = part.mesh.indices.count / 3 }
        #expect(triangles > 0)
        var count: Int = 2
        while triangles % count == 0 { count += 1 }
        let odd: Snapshot = try Self.forged(snapshot, [], clashes: Array(repeating: [0, 1], count: count))
        #expect(Self.ids(odd, level) == [100, 101, 201, 300, 400], "a count that does not divide gives no bar")
    }

    /// The controller's pick at `p` among `list`, as text.
    static func picked(_ rig: Rig, _ p: Vec2, _ list: [Pickable]) -> String {
        text(ColorVaultsPicking.pick(at: p, viewport: phone, camera: rig.interaction.camera, pickables: list,
                                     level: rig.level, snapshot: rig.snapshot, touchRadius: touchRadius))
    }

    /// A part that only blocks: a tap on it is silent, a drag orbits, and it never wins the 22-point fallback.
    @Test func blockerStopsAHitAndNeverTheFallback() throws {
        var rig: Rig = try Rig(try Self.level("cv-021"))
        let p: Vec2 = try #require(rig.oracle.anyPoint(400, rig.view()))
        rig.snapshot = try Self.forged(rig.snapshot, [.targets])
        let list: [Pickable] = ColorVaultsPicking.pickables(rig.snapshot, level: rig.level)
        #expect(Self.picked(rig, p, list) == "blocker")
        var alone: [Pickable] = []
        var named: [Pickable] = []
        for item in list where item.id == 900 {
            alone.append(item)
            named.append(Pickable(id: 400, shape: item.shape))
        }
        var near: Vec2 = p
        while Self.picked(rig, near, alone) == "blocker" && near.x < 390 { near = Vec2(near.x + 1, near.y) }
        #expect(Self.picked(rig, near, alone) == "none", "a near miss of the blocker is nothing")
        #expect(Self.picked(rig, near, named) == "room \(rig.facts.beacons[0])", "the same near miss of a beacon")
        try rig.tap(p)
        #expect(rig.feedback.isEmpty && rig.selection == "none", "a tap is silent")
        try rig.drag(p, Self.linePath(p, Vec2(40, 0)))
        #expect(rig.cameraMoved && rig.sent.isEmpty && rig.feedback.isEmpty, "a drag orbits")
    }

    @Test func targetsOfEveryPick() throws {
        for id in Self.fixtureLevels {
            let level: Level = try Self.level(id)
            let play: Play = Play(level: level)
            func target(_ pick: VaultPick) -> TwistTarget<VaultControl> {
                ColorVaultsPicking.target(pick, level: level, play: play)
            }
            for k in 1..<level.chamberCount {
                let limit: Int = level.pinned.contains(k) ? 0 : 1
                #expect(target(.control(.gate(k))) == .control(.gate(k), twist: nil, limit: limit), "\(id) gate \(k)")
            }
            for c in 0..<level.chamberCount { #expect(target(.control(.room(c))) == .selectable(.room(c))) }
            #expect(target(.control(.clash(0))) == .selectable(.clash(0)))
            #expect(target(.blocker) == .blocker)
            #expect(target(VaultPick.none) == .empty)
        }
    }

    @Test func twistRingMatchesIndependentRing() throws {
        var small: Int = 0
        for id in Self.fixtureLevels {
            let level: Level = try Self.level(id)
            let own: [Room] = Self.rooms(level)
            let layout: [VaultRoom] = ColorVaultsSceneCompiler.layout(level)
            for viewport in [Self.phone, Self.wide] {
                let camera: OrbitCamera = try Rig(level, viewport: viewport).interaction.camera
                let view: View = View(camera, viewport)
                for k in 1..<level.chamberCount {
                    let room: Vec3 = Vec3(layout[k].x, layout[k].bottom, layout[k].z)
                    #expect((own[k].centre - room).length < 1e-12 && abs(own[k].r - layout[k].radius) < 1e-12)
                    let ring: RingTwist? = RingTwist(centre: own[k].centre, axis: Vec3(0, -1, 0),
                                                     radius: 1.08 * own[k].r, viewport: viewport,
                                                     viewProjection: view.matrix, eye: camera.eye,
                                                     minimumExtent: Self.deadZone)
                    let found: RingTwist? = ColorVaultsPicking.twist(gate: k, level: level, viewport: viewport,
                                                                     camera: camera, minimumExtent: Self.touchRadius)
                    // The size test keeps the touch radius; the ring's own dead zone is 8 points.
                    let readable: Bool = (ring?.extent ?? 0) >= Self.touchRadius
                    #expect(readable == (found != nil), "\(id) gate \(k)")
                    guard let ring, let found else {
                        small += 1
                        continue
                    }
                    #expect((ring.centre - found.centre).length < 1e-9 && abs(ring.extent - found.extent) < 1e-9)
                    #expect(ring.sense == found.sense && found.minimumExtent == Self.deadZone, "\(id) gate \(k)")
                }
                #expect(ColorVaultsPicking.twist(gate: 0, level: level, viewport: viewport, camera: camera,
                                                 minimumExtent: Self.touchRadius) == nil, "the outer vault has no gate")
            }
        }
        #expect(small > 0, "some deep rings are below the touch radius")
    }

    // MARK: T-R03G1606-016 — sweeps (US1, SC-R03G1606-001)

    @Test func touchTranscripts() throws {
        let specs: [Spec] = try Self.transcripts(Self.parityKinds)
        for spec in specs {
            let intent: Intent = try #require(spec.intent)
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            // Only the accepted turn speaks: the turned gate's reading. A twist selects without reading.
            var wanted: [String] = []
            var said: [String] = []
            if intent.direction != 0 {
                wanted.append("g\(intent.gate) " + Self.signed(intent.direction) + " 1")
                said.append(Words.reading(rig.facts, "gate \(intent.gate)"))
            }
            #expect(spec.expect.actions == wanted, "\(spec.name): the intent's one turn, or nothing")
            #expect(rig.spoken == said, "\(spec.name): spoken")
            #expect(rig.selection == "gate \(intent.gate)", "\(spec.name): the swept gate is selected")
        }
        #expect(specs.count == 16)
        let clash: Level = try Self.level("cv-041")
        #expect(Facts(clash, try Self.turned(clash, 3, -1)).clashes == [[1, 3]], "rooms 1 and 3 then clash")
        let dark: Level = try Self.level("cv-081")
        #expect(!Facts(dark, try Self.turned(dark, 6, -1)).lit[6], "room 6 stays dark")
    }

    @Test func previewIsTurned() throws {
        let cases: [(id: String, gate: Int, direction: Int)] = [("cv-021", 1, 1), ("cv-041", 3, -1)]
        for (id, gate, direction) in cases {
            var rig: Rig = try Rig(try Self.level(id))
            let turned: VaultSetting = try Self.turned(rig.level, gate, direction)
            let from: Vec2 = try rig.gatePoint(gate)
            let before: Play = rig.play
            var path: [Vec2] = Self.linePath(from, Vec2(-30, 0))
            if gate == 1 { path = try Self.ringPath(rig, gate, from: from, direction: 1, points: 30) }
            try rig.touch(.began, from, gap: 1)
            #expect(rig.preview == nil, "\(id): nothing pending at the touch-down")
            for p in path {
                let output: Output = try rig.touch(.moved, p)
                #expect(rig.preview == (output.pending == nil ? nil : turned), "\(id): the preview follows the count")
            }
            #expect(rig.preview == turned && rig.sent.isEmpty && rig.play == before, "\(id): previewed, not played")
            let other: Play = Play(level: try Self.level("cv-001"))
            #expect(rig.interaction.previewSetting(other) == nil, "\(id): nil for a play of another level")
            let old: Facts = rig.facts
            let new: Facts = Facts(rig.level, turned)
            if gate == 1 {
                for c in 1...4 { #expect(new.hues[c] == (old.hues[c] + 1) % 12, "room \(c) moves with room 1") }
            } else {
                let shown: Snapshot = try rig.cache.snapshot(setting: turned, tier: 0)
                #expect(shown.clashes == [[1, 3]], "the preview's one clash")
            }
            try rig.touch(.ended, path[path.count - 1])
            #expect(rig.preview == nil && rig.play.setting == turned, "\(id): released")
        }
    }

    @Test func clockwiseFromAboveIsPlusOne() throws {
        for direction in [1, -1] {
            var rig: Rig = try Rig(try Self.level("cv-001"))
            let from: Vec2 = try rig.gatePoint(1)
            #expect(try Self.ringIsUsable(rig, 1, from: from))
            let path: [Vec2] = try Self.ringPath(rig, 1, from: from, direction: direction, points: 30)
            // The camera looks down, so clockwise from above is clockwise on the y-down screen too.
            let centre: Vec2 = try #require(rig.view().screen(Self.rooms(rig.level)[1].centre))
            let swept: Double = (from - centre).cross(path[path.count - 1] - centre)
            #expect(swept * Double(direction) > 0)
            try rig.drag(from, path)
            #expect(rig.sent == ["g1 " + Self.signed(direction) + " 1"])
            #expect(rig.facts.hues[1] == 3 + direction, "the pointer moved one tile the way of the finger")
        }
    }

    /// Research D3, amended 2026-12-26: cv-001's pointer passes close to the projected centre of its oblique ring, and
    /// a 30-point sweep along the tangent still turns the way of the finger. Within 8 points of the centre no direction
    /// is read and travel is screen x (a lower camera brings the ring's south side that close).
    @Test func clockwiseNearTheCentreIsPlusOne() throws {
        let cases: [(setup: [String], arm: Double)] = [
            ([], 54.0), (["g1 +1 1"], 32.4), (["g1 +1 1", "g1 +1 2"], 15.8),
        ]
        for (setup, distance) in cases {
            let base: Rig = try Rig(try Self.level("cv-001"), setup: setup)
            let from: Vec2 = try base.gatePoint(1)
            let arm: Vec2 = from - (try #require(base.view().screen(Self.rooms(base.level)[1].centre)))
            #expect(abs(arm.length - distance) < 0.05, "after \(setup.count) turns: \(arm.length) points out")
            for direction in [1, -1] {
                // Clockwise on the y-down screen: the arm turned a quarter from +x towards +y.
                let tangent: Vec2 = Vec2(-arm.y, arm.x) * (30 * Double(direction) / arm.length)
                let ring: [Vec2] = try Self.ringPath(base, 1, from: from, direction: direction, points: 30)
                for path in [Self.linePath(from, tangent), ring] {
                    var rig: Rig = base
                    try rig.drag(from, path)
                    let wanted: String = "g1 " + Self.signed(direction) + " \(setup.count + 1)"
                    #expect(rig.sent == [wanted], "after \(setup.count) turns, direction \(direction)")
                }
            }
        }
        var low: Rig = try Rig(try Self.level("cv-001"))
        let empty: Vec2 = try Self.emptyPoint(low, Self.phone)
        try low.drag(empty, Self.linePath(empty, Vec2(0, 48)))
        let view: View = low.view()
        let centre: Vec2 = try #require(view.screen(Self.rooms(low.level)[1].centre))
        let gate: Piece = try #require(low.oracle.piece(201))
        var near: Vec2? = nil
        for k in stride(from: 0, to: gate.corners.count, by: 3) where near == nil {
            let middle: Vec3 = (gate.corners[k] + gate.corners[k + 1] + gate.corners[k + 2]) / 3
            guard let p = view.screen(middle), p.y > centre.y, (p - centre).length < Self.deadZone - 0.5,
                  low.oracle.surface(p, view)?.id == 201 else { continue }
            near = p
        }
        let from: Vec2 = try #require(near, "no visible point of gate 1 within 8 points of its ring's centre")
        #expect(try Self.ringIsUsable(low, 1, from: centre + Vec2(Self.deadZone, 0)), "the ring itself is readable")
        for direction in [1, -1] {
            var rig: Rig = low
            // South of the centre a right sweep is counter-clockwise, so only screen x makes it +1.
            try rig.drag(from, Self.linePath(from, Vec2(30 * Double(direction), 0)))
            #expect(rig.sent == ["g1 " + Self.signed(direction) + " 1"], "\((from - centre).length) points out")
        }
        print("PROBE near-centre \((from - centre).length) pitch \(low.interaction.orbit.pitch)")
    }

    /// Research D3: right is +1 where the ring's extent is below the touch radius (cv-081's gate 6, cv-041's gate 3).
    @Test func rightSweepIsPlusOneOnASmallRing() throws {
        let cases: [(id: String, gate: Int)] = [("cv-081", 6), ("cv-041", 3)]
        for (id, gate) in cases {
            for direction in [1, -1] {
                var rig: Rig = try Rig(try Self.level(id))
                let from: Vec2 = try rig.gatePoint(gate)
                #expect(try !Self.ringIsUsable(rig, gate, from: from))
                try rig.drag(from, Self.linePath(from, Vec2(30 * Double(direction), 0)))
                #expect(rig.sent == ["g\(gate) " + Self.signed(direction) + " 1"], "\(id)")
            }
        }
    }

    /// A sweep from one gate that ends over another gate's ring turns the touched gate, by the travel it made: about
    /// the touched gate's ring, or along screen x where that ring is not usable (cv-081's gate 6).
    @Test func driftKeepsTheTouchedGate() throws {
        let cases: [(id: String, gate: Int)] = [
            ("cv-021", 1), ("cv-041", 1), ("cv-081", 1), ("cv-081", 6), ("cv-081", 7),
        ]
        var turns: Int = 0
        for (id, gate) in cases {
            let base: Rig = try Rig(try Self.level(id))
            let from: Vec2 = try base.gatePoint(gate)
            let ring: Bool = try Self.ringIsUsable(base, gate, from: from)
            for other in 1..<base.level.chamberCount where other != gate {
                var path: [Vec2] = try Self.ringPath(base, gate, from: from, direction: 1, points: 40)
                let end: Vec2 = path[path.count - 1]
                path += Self.linePath(end, try base.gatePoint(other) - end, count: 8)
                let last: Vec2 = path[path.count - 1]
                #expect(base.oracle.name(last, base.view()) == "gate \(other)", "\(id): ends on gate \(other)")
                let travel: Double = ring ? try Self.ringTravel(base, gate, from: from, path) : last.x - from.x
                // Nearer to half a step (12 points) the count is a rounding question; no case is decided there.
                guard abs(travel) > 14 else { continue }
                var rig: Rig = base
                try rig.drag(from, path)
                let wanted: String = "g\(gate) " + (travel > 0 ? "+1 1" : "-1 1")
                #expect(rig.sent == [wanted] && rig.selection == "gate \(gate)", "\(id) \(gate) to \(other): \(travel)")
                turns += 1
            }
        }
        print("PROBE drift \(turns)")
        #expect(turns >= 10)
    }

    @Test func secondFingerAndCancelSendNothing() throws {
        for ending in ["pinch", "cancel", "cancelled", "not finite"] {
            var rig: Rig = try Rig(try Self.level("cv-021"))
            let before: Play = rig.play
            let from: Vec2 = try rig.gatePoint(1)
            let path: [Vec2] = try Self.ringPath(rig, 1, from: from, direction: 1, points: 30)
            let end: Vec2 = path[path.count - 1]
            try rig.drag(from, path, release: false)
            #expect(Self.text(rig.interaction.pending) == "g1 +1", "\(ending)")
            switch ending {
            case "pinch":
                let second: Vec2 = end + Vec2(0, 120)
                try rig.touch(.began, second, id: 2)
                #expect(rig.interaction.pending == nil, "a second finger discards the turn")
                for p in Self.linePath(second, Vec2(0, 80)) { try rig.touch(.moved, p, id: 2) }
                #expect(rig.cameraMoved, "the pinch takes the camera")
                try rig.touch(.ended, second + Vec2(0, 80), id: 2)
                try rig.touch(.ended, end)
            case "cancel":
                try rig.settle(rig.interaction.cancel())
                #expect(rig.interaction.pending == nil && rig.selection == "gate 1")
            case "cancelled":
                try rig.touch(.cancelled, end)
            default:
                let kept: ColorVaultsInteraction = rig.interaction
                try rig.touch(.moved, Vec2(Double.nan, 10))
                #expect(rig.interaction.pending == kept.pending && rig.interaction.orbit == kept.orbit, "ignored")
                try rig.touch(.cancelled, end)
            }
            #expect(rig.sent.isEmpty && rig.play == before && rig.interaction.pending == nil, "\(ending)")
            #expect(rig.spoken.isEmpty && rig.problems.isEmpty, "\(ending): \(rig.spoken) \(rig.problems)")
        }
    }

    @Test func resizeDuringASweepSendsOneAction() throws {
        var rig: Rig = try Rig(try Self.level("cv-021"))
        let from: Vec2 = try rig.gatePoint(1)
        let path: [Vec2] = try Self.ringPath(rig, 1, from: from, direction: 1, points: 30)
        let camera: OrbitCamera = rig.interaction.camera
        try rig.touch(.began, from, gap: 1)
        for (index, p) in path.enumerated() {
            let viewport: Vec2 = index < 2 ? Self.phone : Self.wide
            rig.interaction.reframe(viewport: viewport)
            try rig.touch(.moved, p, viewport: viewport)
        }
        #expect(rig.interaction.camera == camera, "no reframe during a gesture")
        try rig.touch(.ended, path[path.count - 1], viewport: Self.wide)
        #expect(rig.sent == ["g1 +1 1"])
        rig.interaction.reframe(viewport: Self.wide)
        #expect(rig.interaction.camera != camera, "the new shape is framed after it")
    }

    @Test func commitActionSendsOneTurnOrNothing() throws {
        let level: Level = try Self.level("cv-021")
        func made(_ gate: Int, _ count: Int, _ setting: VaultSetting) -> Action? {
            ColorVaultsInteraction.commitAction(gate: gate, count: count, level: level, setting: setting, tick: 5)
        }
        let start: VaultSetting = level.startSetting
        for shift in [0, start.shifts[1], 11] {
            var setting: VaultSetting = start
            setting.shifts[1] = shift
            for count in [1, -1] { #expect(made(1, count, setting) == .turn(gate: "g1", direction: count, tick: 5)) }
        }
        let nothing: [(gate: Int, count: Int)] = [(1, 0), (1, 2), (1, -2), (2, 1), (3, -1), (0, 1), (5, 1), (-1, 1)]
        for (gate, count) in nothing { #expect(made(gate, count, start) == nil, "gate \(gate) count \(count)") }
        #expect(made(1, 1, VaultSetting(shifts: [0])) == nil, "a setting of another shape")
    }

    // MARK: T-R03G1606-018 — pinned gates (US2)

    @Test func pinnedGatesAnswerAndOrbit() throws {
        var seen: [String] = []
        for spec in try Self.transcripts(["pinned"]) {
            let gate: Int = try #require(spec.steps[1].gate)
            seen.append("\(spec.level) \(gate)")
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            #expect(rig.play == Play(level: rig.level) && rig.selection == "none", "\(spec.name): nothing changed")
            #expect(rig.spoken == ["Gate \(gate) is pinned"] && rig.cues == ["lockGate"], "\(spec.name): once")
            var tapped: Rig = try Rig(rig.level)
            try tapped.tap(try tapped.gatePoint(gate))
            #expect(tapped.selection == "gate \(gate)" && tapped.sent.isEmpty && tapped.cues.isEmpty, "\(spec.name)")
            #expect(tapped.spoken == [Words.reading(tapped.facts, "gate \(gate)")], "\(spec.name): tap")
        }
        var wanted: [String] = []
        for id in Self.fixtureLevels {
            for k in try Self.level(id).pinned { wanted.append("\(id) \(k)") }
        }
        #expect(seen == wanted && wanted.count == 12, "one drag per pinned gate")
    }

    /// Counterexample 2: gate 1's turn moves gate 2's pointer; a drag on it still answers for gate 2.
    @Test func movedPinnedPointerStaysPinned() throws {
        let level: Level = try Self.level("cv-021")
        let start: Facts = Facts(level, level.startSetting)
        var rig: Rig = try Rig(level, setup: ["g1 +1 1"])
        let from: Vec2 = try rig.gatePoint(2)
        let before: Play = rig.play
        #expect((Self.pointer(rig.facts, 2) - Self.pointer(start, 2)).length > 0.1, "the pinned pointer moved")
        try rig.drag(from, Self.linePath(from, Vec2(40, 0)))
        #expect(rig.cues == ["lockGate"] && rig.spoken == ["Gate 2 is pinned"] && rig.cameraMoved)
        #expect(rig.sent.isEmpty && rig.play == before, "neither gate 1 nor gate 2 turns")
    }

    @Test func pinnedGatesByKeyAndAdjustment() throws {
        for id in Self.fixtureLevels {
            for k in try Self.level(id).pinned {
                var rig: Rig = try Rig(try Self.level(id))
                try rig.select(gate: k)
                for way in 0..<4 {
                    rig.feedback = []
                    switch way {
                    case 0: try rig.key(.turn(direction: 1))
                    case 1: try rig.key(.turn(direction: -1))
                    case 2: try rig.adjust(.increment, 200 + k)
                    default: try rig.adjust(.decrement, 200 + k)
                    }
                    #expect(rig.cues == ["lockGate"] && rig.spoken == ["Gate \(k) is pinned"], "\(id) \(k) way \(way)")
                }
                #expect(rig.sent.isEmpty && rig.play.moves == 0, "\(id) gate \(k)")
            }
        }
    }

    // MARK: T-R03G1606-020 — picking, reading and the camera (US3, SC-R03G1606-002, 003, 004)

    @Test func pickingAgreesWithTheRayTest() throws {
        for id in ["cv-001", "cv-041", "cv-081"] {
            let base: Rig = try Rig(try Self.level(id))
            let view: View = base.view()
            let list: [Pickable] = ColorVaultsPicking.pickables(base.snapshot, level: base.level)
            var points: [Vec2] = Self.lattice(base.snapshot, view)
            if id == "cv-001" {
                let p: Vec2 = try #require(base.oracle.anyPoint(500, view))
                #expect(Self.picked(base, p, list) == "clash 0", "the point on the clash bar picks the bar")
                points.append(p)
            }
            var agreed: Int = 0
            var kinds: [String: Int] = [:]
            for (index, p) in points.enumerated() {
                let wanted: String = base.oracle.name(p, view)
                let found: String = Self.picked(base, p, list)
                #expect(found == wanted, "\(id) (\(p.x), \(p.y))")
                if index < 64 && found == wanted { agreed += 1 }
                let reach: String = base.oracle.surface(p, view) == nil ? " by reach" : ""
                kinds[String(wanted.prefix(4)) + reach, default: 0] += 1
                guard !wanted.hasPrefix("gate") else { continue }
                var rig: Rig = base
                try rig.drag(p, Self.linePath(p, Vec2(40, 0)))
                try rig.tap(p)
                #expect(rig.sent.isEmpty && rig.interaction.pending == nil, "\(id): \(wanted) never acts")
            }
            print("PROBE picking \(id) \(agreed)/64 \(kinds)")
            #expect(agreed == 64)
        }
    }

    /// The 8 × 8 cell centres over the screen rectangle of the scene box.
    static func lattice(_ snapshot: Snapshot, _ view: View) -> [Vec2] {
        var all: [Vec3] = []
        for part in snapshot.parts { all += part.mesh.positions }
        let world: (low: Vec3, high: Vec3) = bounds(all)
        let box: Box = view.rectangle(world.low, world.high)
        let size: Vec2 = box.high - box.low
        var out: [Vec2] = []
        for i in 0..<64 {
            let u: Double = (Double(i % 8) + 0.5) / 8
            let v: Double = (Double(i / 8) + 0.5) / 8
            out.append(Vec2(box.low.x + size.x * u, box.low.y + size.y * v))
        }
        return out
    }

    /// Counterexample 1: on the south part of room 3's floor room 2's centre is the nearer one; room 3 is read.
    @Test func nestedRoomIsReadFirst() throws {
        var rig: Rig = try Rig(try Self.level("cv-081"))
        let rooms: [Room] = Self.rooms(rig.level)
        var tried: Int = 0
        for i in -3...3 {
            let world: Vec3 = Vec3(rooms[3].x + 0.02 * Double(i), rooms[3].bottom + 0.1, rooms[3].z + 0.165)
            let two: Double = Vec2(world.x - rooms[2].x, world.z - rooms[2].z).length
            let three: Double = Vec2(world.x - rooms[3].x, world.z - rooms[3].z).length
            let p: Vec2 = try #require(rig.view().screen(world))
            guard two < three, rig.oracle.surface(p, rig.view())?.id == 103 else { continue }
            tried += 1
            rig.feedback = []
            try rig.tap(p)
            #expect(rig.spoken == ["Chamber 3, inside chamber 2, hue 7 (square, two marks), lit, target dark, leaks"])
            #expect(rig.selection == "room 3" && rig.sent.isEmpty)
        }
        #expect(tried > 0, "a visible point of the counterexample")
    }

    @Test func tapsSelectAndRead() throws {
        var taps: [Int: Int] = [:]
        var hidden: [String] = []
        for id in Self.fixtureLevels {
            let base: Rig = try Rig(try Self.level(id))
            for piece in base.oracle.pieces where piece.id < 500 {
                let gate: Bool = piece.id / 100 == 2
                let anchor: Vec3 = gate ? Self.pointer(base.facts, piece.id - 200) : piece.corners[0]
                guard let p = base.oracle.touchPoint(piece.id, anchor: anchor, base.view()) else {
                    hidden.append("\(id) \(piece.id)")
                    continue
                }
                var rig: Rig = base
                try rig.tap(p)
                #expect(rig.selection == piece.name, "\(id) \(piece.id): selection")
                #expect(rig.spoken == [Words.reading(rig.facts, piece.name)], "\(id) \(piece.id): reading")
                #expect(rig.sent.isEmpty && rig.cues.isEmpty && !rig.cameraMoved, "\(id) \(piece.id)")
                taps[piece.id / 100, default: 0] += 1
            }
        }
        print("PROBE taps floors-gates-tubes-beacons \(taps) hidden \(hidden)")
        #expect(taps[2] == 21, "every gate is reachable")
        for kind in [1, 3, 4] { #expect((taps[kind] ?? 0) > 0, "pieces \(kind)00") }
    }

    @Test func clashTapReadsAndKeepsTheSelection() throws {
        var rig: Rig = try Rig(try Self.level("cv-001"))
        let p: Vec2 = try #require(rig.oracle.anyPoint(500, rig.view()))
        for selected in ["none", "gate 1"] {
            #expect(rig.selection == selected)
            rig.feedback = []
            try rig.tap(p)
            #expect(rig.spoken == ["Clash: chambers 0 and 1 are both lit hue 3 (triangle, one mark)"])
            #expect(rig.selection == selected && rig.sent.isEmpty, "a clash bar is read, never selected")
            try rig.key(.nextGate)
        }
    }

    @Test func readingsAgreeWithTheJudgement() throws {
        var states: Set<String> = []
        for id in Self.fixtureLevels {
            let entry: VaultCurriculumEntry = try Self.entry(id)
            for setting in [entry.level.startSetting, entry.target] {
                try Self.checkReadings(entry, setting, &states)
            }
        }
        #expect(states == ["passes l", "absorbs ", "no light"], "all three gate states occur: \(states)")
        // The ruled singular form, spelled out: cv-081's gate 4 filters one hue.
        let level: Level = try Self.level("cv-081")
        let one: String = ColorVaultsInputMap.gateValue(4, level: level, setting: level.startSetting)
        #expect(one.contains(", filter of 1 hue from hue 11, "), "\(one)")
    }

    /// The readings of one setting equal the spec's words, and their facts equal the rules' readout, the judgement, the
    /// snapshot's records and the drawn uniforms.
    static func checkReadings(_ entry: VaultCurriculumEntry, _ setting: VaultSetting,
                              _ states: inout Set<String>) throws {
        let level: Level = entry.level
        let tag: String = "\(level.id) \(setting.line)"
        let f: Facts = Facts(level, setting)
        let snapshot: Snapshot = try ColorVaultsSceneCompiler.compile(level, setting: setting, tier: 0)
        let variety: VaultVariety = try VaultVariety(glassSheen: 1, poolGlow: 1, tubePulse: 1)
        let drawn: VaultStateUniforms = VaultStateUniforms(snapshot: snapshot, level: level, palette: .prism,
                                                           variety: variety)
        let readout: VaultReadout = ColorVaultsField.readout(level, setting)
        let solved: Bool = f.astray.isEmpty && f.leaks.isEmpty && f.clashes.isEmpty
        let verdict: VaultJudgement = solved ? .solved
            : .unmatched(astray: f.astray, leaks: f.leaks, clashes: f.clashes)
        #expect(ColorVaultsField.judge(level, setting) == verdict, "\(tag): judgement")
        #expect(solved == (setting == entry.target), "\(tag): the target solves, the start does not")
        #expect(readout.clashes == f.clashes && snapshot.clashes == f.clashes, "\(tag): clashes")
        for k in 1..<level.chamberCount {
            let value: String = ColorVaultsInputMap.gateValue(k, level: level, setting: setting)
            #expect(value == Words.gateValue(f, k), "\(tag) gate \(k)")
            #expect(ColorVaultsInputMap.gateLabel(k) == "Gate \(k)")
            let state: String = Words.gateState(f, k)
            states.insert(String(state.prefix(8)))
            #expect((state == "passes light") == (drawn.pointers[k].x == 1), "\(tag) gate \(k): the drawn pointer")
            #expect(state.hasPrefix("absorbs") == snapshot.gates[k - 1].blocked, "\(tag) gate \(k): the record")
            #expect(readout.gates[k - 1].shift == f.shifts[k] && Int(drawn.pointers[k].y) == f.hues[k], "\(tag)")
            var tiles: Float = 0
            for tile in drawn.tiles[k] { tiles += tile }
            #expect(Int(tiles) == level.filterWidths[k], "\(tag) gate \(k): filter tiles")
        }
        for c in 0..<level.chamberCount {
            let value: String = ColorVaultsInputMap.roomValue(c, level: level, setting: setting)
            #expect(value == Words.roomValue(f, c), "\(tag) room \(c)")
            #expect(ColorVaultsInputMap.roomLabel(c) == Words.roomLabel(c))
            #expect(readout.chambers[c].isLit == f.lit[c] && snapshot.chambers[c].lit == f.lit[c], "\(tag) room \(c)")
            #expect((drawn.roomLit[c] == 1) == f.lit[c], "\(tag) room \(c): drawn light")
            #expect(readout.chambers[c].hue.rawValue == f.hues[c] && snapshot.chambers[c].hue == f.hues[c], "\(tag)")
            #expect(Int(drawn.rooms[c].w) == f.hues[c], "\(tag) room \(c): drawn hue")
        }
        for (t, c) in f.beacons.enumerated() {
            let holds: Bool = !f.astray.contains(c) && !f.leaks.contains(c)
            #expect(snapshot.targets[t].holds == holds && (drawn.targets[t].y == 1) == holds, "\(tag) beacon \(t)")
        }
        for wall in f.clashes {
            #expect(ColorVaultsInputMap.clashText(wall, level: level, setting: setting) == Words.clash(f, wall))
        }
    }

    @Test func emptyTapClears() throws {
        for id in ["cv-001", "cv-081"] {
            var rig: Rig = try Rig(try Self.level(id))
            let empty: Vec2 = try Self.emptyPoint(rig, Self.phone)
            for command in [VaultKeyCommand.nextGate, VaultKeyCommand.nextRoom] {
                try rig.key(command)
                #expect(rig.selection != "none")
                rig.feedback = []
                try rig.tap(empty)
                #expect(rig.selection == "none" && rig.interaction.pending == nil && rig.feedback.isEmpty, "\(id)")
            }
            #expect(rig.sent.isEmpty)
        }
    }

    /// A snapshot, a play or both of another level clear the selection; that level's parts only block.
    @Test func levelChangeClearsTheSelection() throws {
        let next: Rig = try Rig(try Self.level("cv-041"))
        for other in ["both", "snapshot", "play"] {
            var rig: Rig = try Rig(try Self.level("cv-021"))
            let from: Vec2 = try rig.gatePoint(1)
            try rig.select(gate: 1)
            let snapshot: Snapshot = other == "play" ? rig.snapshot : next.snapshot
            let play: Play = other == "snapshot" ? rig.play : next.play
            var time: Double = 2
            for (index, p) in ([from] + Self.linePath(from, Vec2(60, 0))).enumerated() {
                let phase: PointerPhase = index == 0 ? .began : (index == 5 ? .ended : .moved)
                time += Self.moveGap
                let event: PointerEvent = PointerEvent(id: 1, phase: phase, location: p, timestamp: time)
                let output: Output = rig.interaction.handle(event, viewport: Self.phone, snapshot: snapshot, play: play,
                                                            tick: 1)
                #expect(output.actions.isEmpty && output.selection == nil && output.pending == nil, "\(other) \(index)")
            }
        }
    }

    @Test func cameraStaysWithinLimits() throws {
        for id in ["cv-001", "cv-081"] {
            var rig: Rig = try Rig(try Self.level(id))
            let before: Play = rig.play
            // From empty space, a room and a clash bar: π ÷ 600 rad per point.
            var starts: [Vec2] = [try Self.emptyPoint(rig, Self.phone)]
            starts.append(try #require(rig.oracle.anyPoint(100, rig.view())))
            if id == "cv-001" { starts.append(try #require(rig.oracle.anyPoint(500, rig.view()))) }
            let fresh: ColorVaultsInteraction = rig.interaction
            for start in starts {
                rig.interaction = fresh
                try rig.drag(start, [start + Vec2(12, 0)], release: false)
                let a: BoundedOrbit = rig.interaction.orbit
                try rig.touch(.moved, start + Vec2(32, 6))
                let b: BoundedOrbit = rig.interaction.orbit
                #expect(abs(abs(b.yaw - a.yaw) - 20 * Double.pi / 600) < 1e-12, "\(id): yaw per point")
                #expect(abs(abs(b.pitch - a.pitch) - 6 * Double.pi / 600) < 1e-12, "\(id): pitch per point")
                try rig.touch(.ended, start + Vec2(32, 6))
            }
            var ends: Set<String> = []
            for delta in [Vec2(3000, 0), Vec2(-6000, 0), Vec2(0, 3000), Vec2(0, -6000)] {
                let start: Vec2 = try Self.emptyPoint(rig, Self.phone)
                try rig.drag(start, Self.linePath(start, delta, count: 20))
                let o: BoundedOrbit = rig.interaction.orbit
                if o.yaw == o.limits.yaw.lowerBound { ends.insert("yaw low") }
                if o.yaw == o.limits.yaw.upperBound { ends.insert("yaw high") }
                if o.pitch == o.limits.pitch.lowerBound { ends.insert("pitch low") }
                if o.pitch == o.limits.pitch.upperBound { ends.insert("pitch high") }
            }
            #expect(ends.count == 4, "\(id): every limit is reached and held \(ends)")
            let hand: Vec2 = Vec2(195, 200)
            for (from, to) in [(40.0, 400.0), (400.0, 20.0), (400.0, 20.0)] {
                let old: Double = rig.interaction.orbit.distance
                try rig.touch(.began, hand, gap: 1)
                try rig.touch(.began, hand + Vec2(0, from), id: 2)
                for p in Self.linePath(hand + Vec2(0, from), Vec2(0, to - from)) { try rig.touch(.moved, p, id: 2) }
                try rig.touch(.ended, hand + Vec2(0, to), id: 2)
                try rig.touch(.ended, hand)
                let o: BoundedOrbit = rig.interaction.orbit
                if to > from {
                    #expect(o.distance < old, "\(id): a spread comes closer")
                } else {
                    #expect(o.distance > old || o.distance == o.limits.distance.upperBound, "\(id): a pinch goes away")
                }
            }
            #expect(rig.problems.isEmpty, "\(id): \(rig.problems.prefix(3))")
            #expect(rig.sent.isEmpty && rig.play == before && rig.feedback.isEmpty, "\(id): the camera only")
        }
    }

    @Test func resetReturnsTheAuthoredView() throws {
        for viewport in [Self.phone, Self.wide] {
            var rig: Rig = try Rig(try Self.level("cv-081"), viewport: viewport)
            let authored: OrbitCamera = rig.interaction.camera
            if viewport == Self.wide {
                let still: OrbitCamera = ColorVaultsSceneCompiler.camera(rig.snapshot)
                #expect(authored.target == still.target && authored.distance == still.distance, "the still's camera")
                #expect(authored.yaw == still.yaw && authored.pitch == still.pitch && authored.fovY == still.fovY)
            }
            let before: Play = rig.play
            for way in ["double tap", "key", "element"] {
                let start: Vec2 = try Self.emptyPoint(rig, viewport)
                try rig.drag(start, Self.linePath(start, Vec2(90, 0)), viewport: viewport)
                #expect(rig.interaction.orbit.isMoved && rig.interaction.camera != authored, "moved")
                rig.cameraMoved = false
                switch way {
                case "double tap":
                    let p: Vec2 = try Self.emptyPoint(rig, viewport)
                    try rig.touch(.began, p, gap: 1, viewport: viewport)
                    try rig.touch(.ended, p, gap: 0.05, viewport: viewport)
                    try rig.touch(.began, p, gap: 0.05, viewport: viewport)
                    try rig.touch(.ended, p, gap: 0.05, viewport: viewport)
                case "key": try rig.key(.resetView)
                default: try rig.adjust(.resetView, -1)
                }
                #expect(rig.interaction.camera == authored && !rig.interaction.orbit.isMoved, "\(way): exact")
                #expect(rig.cameraMoved, "\(way): reported")
            }
            #expect(rig.sent.isEmpty && rig.play == before)
        }
    }

    // MARK: T-R03G1606-023 — keyboard and accessibility (US4, SC-R03G1606-004)

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        var same: [String: Int] = [:]
        for spec in try Self.transcripts(Self.parityKinds) {
            let intent: Intent = try #require(spec.intent)
            let touch: Rig = try Self.run(spec).rig
            for mode in ["keyboard", "accessibility"] {
                var rig: Rig = try Rig(try Self.level(spec.level))
                if mode == "keyboard" {
                    try rig.select(gate: intent.gate)
                    if intent.direction != 0 { try rig.key(.turn(direction: intent.direction)) }
                } else if intent.direction == 0 {
                    try rig.adjust(.activate, 200 + intent.gate)
                } else {
                    try rig.adjust(intent.direction > 0 ? .increment : .decrement, 200 + intent.gate)
                }
                let equal: Bool = rig.sent == touch.sent && rig.play.moves == touch.play.moves
                    && rig.play.fingerprint == touch.play.fingerprint
                #expect(equal && rig.sent == spec.expect.actions, "\(spec.name) \(mode)")
                #expect(rig.spoken.last == Words.reading(rig.facts, "gate \(intent.gate)"), "\(spec.name) \(mode)")
                #expect(rig.problems.isEmpty && rig.refusals.isEmpty, "\(spec.name) \(mode)")
                #expect(rig.selection == touch.selection, "\(spec.name) \(mode): selection")
                if equal { same[mode, default: 0] += 1 }
            }
        }
        print("PROBE parity keyboard \(same["keyboard"] ?? 0)/16 accessibility \(same["accessibility"] ?? 0)/16")
        #expect(same == ["keyboard": 16, "accessibility": 16])
    }

    @Test func keyTableAndCommands() throws {
        let rows: [(String, SceneKeyModifiers, VaultKeyCommand)] = [
            ("\t", [], .nextGate), ("\t", [.shift], .previousGate), ("c", [], .nextRoom),
            ("c", [.shift], .previousRoom),
            (SceneKeyInput.rightArrow, [], .turn(direction: 1)), (SceneKeyInput.leftArrow, [], .turn(direction: -1)),
            (SceneKeyInput.escape, [], .clearSelection), ("z", [.command], .undo), ("z", [.shift, .command], .redo),
            ("r", [.command], .restart), (" ", [], .check), ("0", [], .resetView),
        ]
        #expect(ColorVaultsInputMap.bindings.count == rows.count, "no other binding")
        for (input, modifiers, command) in rows {
            #expect(ColorVaultsInputMap.command(input: input, modifiers: modifiers) == command, "\(input)")
        }
        #expect(ColorVaultsInputMap.command(input: "z", modifiers: []) == nil)
        #expect(ColorVaultsInputMap.command(input: "g", modifiers: []) == nil)
        let rig: Rig = try Rig(try Self.level("cv-021"))
        let sends: [(VaultKeyCommand, String, Action)] = [
            (.undo, "Undo", .undo(tick: 7)), (.redo, "Redo", .redo(tick: 7)), (.restart, "Restart", .restart(tick: 7)),
            (.check, "Check", .commit(tick: 7)),
        ]
        for (command, name, wanted) in sends {
            var interaction: ColorVaultsInteraction = rig.interaction
            #expect(interaction.command(command, play: rig.play, tick: 7).actions == [wanted], "\(name)")
            for id in [100, 201, 202] {
                let output: Output = interaction.accessibility(.named(name), control: id, play: rig.play, tick: 7)
                #expect(output.actions == [wanted], "\(name) on element \(id)")
            }
        }
    }

    @Test func selectionCyclesWrap() throws {
        for id in ["cv-021", "cv-081"] {
            let level: Level = try Self.level(id)
            var gates: [String] = []
            var rooms: [String] = ["room 0"]
            for k in 1..<level.chamberCount {
                gates.append("gate \(k)")
                rooms.append("room \(k)")
            }
            let cycles: [(VaultKeyCommand, [String])] = [
                (.nextGate, gates), (.previousGate, gates.reversed()), (.nextRoom, rooms),
                (.previousRoom, rooms.reversed()),
            ]
            for (command, order) in cycles {
                var rig: Rig = try Rig(level)
                for name in order + [order[0]] {
                    rig.feedback = []
                    try rig.key(command)
                    #expect(rig.selection == name && rig.spoken == [Words.reading(rig.facts, name)], "\(id) \(name)")
                }
                #expect(rig.sent.isEmpty)
            }
        }
    }

    @Test func noSelectionStarts() throws {
        let level: Level = try Self.level("cv-081")
        let starts: [(VaultKeyCommand, String)] = [
            (.nextGate, "gate 1"), (.previousGate, "gate 8"), (.nextRoom, "room 0"), (.previousRoom, "room 8"),
        ]
        for (command, wanted) in starts {
            var rig: Rig = try Rig(level)
            for arrow in [1, -1] {
                rig.feedback = []
                try rig.key(.turn(direction: arrow))
                #expect(rig.spoken == [Words.selectGate] && rig.cues.isEmpty && rig.sent.isEmpty, "nothing selected")
            }
            try rig.key(command)
            #expect(rig.selection == wanted)
            try rig.key(.nextRoom)
            rig.feedback = []
            try rig.key(.turn(direction: 1))
            #expect(rig.spoken == [Words.selectGate] && rig.sent.isEmpty, "a room is selected, no gate")
            try rig.key(.clearSelection)
            #expect(rig.selection == "none")
        }
    }

    @Test func accessibilityControls() throws {
        for id in Self.fixtureLevels {
            let rig: Rig = try Rig(try Self.level(id))
            let n: Int = rig.level.chamberCount
            let controls: [ObjectControl] = ColorVaultsInputMap.controls(level: rig.level, play: rig.play)
            let ids: [Int] = controls.map(\.id).sorted()
            #expect(ids == Array(100..<(100 + n)) + Array(201..<(200 + n)), "\(id): one element per gate and room")
            for control in controls {
                let gate: Bool = control.id >= 200
                let i: Int = control.id % 100
                let name: String = (gate ? "gate " : "room ") + "\(i)"
                let value: String = gate ? Words.gateValue(rig.facts, i) : Words.roomValue(rig.facts, i)
                #expect(control.label == (gate ? "Gate \(i)" : Words.roomLabel(i)), "\(id) \(name): label")
                #expect(control.value == value, "\(id) \(name): value")
                #expect(control.kind == (gate ? ControlKind.adjustable : ControlKind.staticElement), "\(id) \(name)")
                #expect(control.actions == Self.commonActions, "\(id) \(name): actions")
                var reader: Rig = rig
                try reader.adjust(.activate, control.id)
                #expect(reader.selection == name && reader.spoken == [Words.reading(rig.facts, name)], "\(id) \(name)")
                if !gate { try reader.adjust(.increment, control.id) }
                #expect(reader.sent.isEmpty, "\(id) \(name): a room does not adjust")
            }
            // Each frame is the screen rectangle of the part's own bounds.
            let shapes: [Pickable] = ColorVaultsPicking.elementPickables(rig.snapshot, level: rig.level)
            #expect(shapes.map(\.id).sorted() == ids, "\(id): one shape per element")
            let elements: [SceneElement] = try SceneControls(controls).elements(
                pickables: shapes, viewProjection: rig.view().matrix, viewport: Self.phone)
            for element in elements {
                let piece: Piece = try #require(rig.oracle.piece(element.id))
                let world: (low: Vec3, high: Vec3) = Self.bounds(piece.corners)
                let box: Box = rig.view().rectangle(world.low, world.high)
                let frame: SceneFrame = element.frame
                let low: Double = (Vec2(frame.x, frame.y) - box.low).length
                let high: Double = (Vec2(frame.x + frame.width, frame.y + frame.height) - box.high).length
                #expect(!element.isHidden && low < 1e-6 && high < 1e-6, "\(id) \(element.id): frame")
            }
        }
    }

    // MARK: T-R03G1606-025 — refusals and texts (US5, SC-R03G1606-005)

    @Test func refusalsAnnounceAndKeepTheState() throws {
        var specs: [Spec] = try Self.transcripts(["refusal"])
        for spec in try Self.transcripts(["pinned"]) where spec.name == "cv-021-pinned-2" { specs.append(spec) }
        #expect(specs.count == 10)
        var reasons: Set<String> = []
        for spec in specs {
            let before: Play = try Self.played(try Self.level(spec.level), spec.setup ?? [])
            let rig: Rig = try Self.run(spec).rig
            try Self.check(spec, rig)
            #expect(spec.expect.spoken != nil, "\(spec.name): its announcements are stored")
            #expect(rig.play == before, "\(spec.name): the play is unchanged")
            #expect(rig.sent.count == (spec.kind == "refusal" ? 1 : 0), "\(spec.name): never sent twice")
            for refusal in rig.refusals { reasons.insert(String(refusal.split(separator: " ")[0])) }
        }
        #expect(reasons == Set(ActionRejected.Reason.allCases.map(\.rawValue)), "every reason: \(reasons)")
        // Case 7 by key: the eighth turn is sent once, refused and explained.
        var rig: Rig = try Rig(try Self.level("cv-001"), setup: specs[6].setup ?? [])
        let before: Play = rig.play
        #expect(before.moves == 7)
        try rig.key(.nextGate)
        rig.feedback = []
        try rig.key(.turn(direction: 1))
        #expect(rig.sent == ["g1 +1 8"] && rig.refusals == ["budgetExhausted flashBudget"] && rig.play == before)
        #expect(rig.cues == ["flashBudget"] && rig.spoken == [SceneAnnouncements.noMovesLeft])
    }

    @Test func sweepOnAnEndedLevelExplainsOnce() throws {
        let cases: [(id: String, gate: Int, setup: [String], text: String)] = [
            ("cv-001", 1, ["g1 +1 1", "g1 +1 2", "g1 +1 3", "commit 4"], SceneAnnouncements.levelEnded(failed: false)),
            ("r03-g16-cx-clash", 3, ["commit 1"], Words.impossible),
        ]
        for (id, gate, setup, wanted) in cases {
            var rig: Rig = try Rig(try Self.level(id), setup: setup)
            #expect(rig.play.outcome.hasEnded)
            let before: Play = rig.play
            let from: Vec2 = try rig.gatePoint(gate)
            let path: [Vec2] = try Self.ringPath(rig, gate, from: from, direction: 1, points: 60)
            for gesture in 1...2 {
                try rig.touch(.began, from, gap: 1)
                for p in path {
                    let output: Output = try rig.touch(.moved, p)
                    #expect(output.pending == nil, "\(id): nothing pending")
                }
                try rig.touch(.ended, path[path.count - 1])
                #expect(rig.spoken == Array(repeating: wanted, count: gesture), "\(id): once per gesture")
            }
            #expect(rig.sent.isEmpty && rig.play == before && !rig.cameraMoved, "\(id)")
        }
    }

    @Test func acceptedTexts() throws {
        var rig: Rig = try Rig(try Self.level("cv-041"))
        // Gate 1 selected: a turn and its undo read the gate; room 4 selected: redo and restart read the room.
        let steps: [(key: VaultKeyCommand, part: String, shift: Int)] = [
            (.nextGate, "gate 1", 3), (.turn(direction: 1), "gate 1", 4), (.undo, "gate 1", 3),
            (.previousRoom, "room 4", 3), (.redo, "room 4", 4), (.restart, "room 4", 3),
            (.clearSelection, "none", 3), (.undo, "none", 4), (.redo, "none", 3), (.restart, "none", 3),
        ]
        for (index, step) in steps.enumerated() {
            rig.feedback = []
            try rig.key(step.key)
            var said: [String] = []
            if step.part != "none" { said.append(Words.reading(rig.facts, step.part)) }
            #expect(rig.facts.shifts[1] == step.shift && rig.spoken == said, "step \(index): \(rig.spoken)")
        }
        #expect(rig.sent.count == 7 && rig.refusals.isEmpty && rig.problems.isEmpty)
    }

    /// The announcements of a check on `level` after `setup`.
    static func checked(_ level: Level, _ setup: [String]) throws -> [String] {
        var rig: Rig = try Rig(level, setup: setup)
        let before: VaultSetting = rig.play.setting
        try rig.key(.check)
        #expect(rig.refusals.isEmpty && rig.play.setting == before, "\(level.id): a check moves nothing")
        return rig.spoken
    }

    @Test func commitTexts() throws {
        let one: Level = try Self.level("cv-001")
        #expect(try Self.checked(one, ["g1 +1 1", "g1 +1 2", "g1 +1 3"]) == [SceneAnnouncements.solved])
        let shows: String = "chamber 1 shows hue 3 (triangle, one mark), wants hue 6 (square, one mark)"
        #expect(try Self.checked(one, []) == ["Not solved yet \u{2014} " + shows])
        // Astray and dark: the first start setting in catalog order whose first astray room is dark.
        var dark: Facts? = nil
        for entry in try Self.entries.get() where dark == nil {
            let f: Facts = Facts(entry.level, entry.level.startSetting)
            if let first = f.astray.first, !f.lit[first] { dark = f }
        }
        let shaded: Facts = try #require(dark, "no start setting has a dark astray room first")
        let wanted: String = Words.unmatched(shaded)
        #expect(wanted.contains(" is dark, wants hue "))
        #expect(try Self.checked(shaded.level, []) == [wanted])
        print("PROBE commit-text dark \(shaded.level.id): \(wanted)")
        // Leaks: cv-042 at its target, then gate 3 one more.
        let entry: VaultCurriculumEntry = try Self.entry("cv-042")
        var actions: [String] = []
        for turn in entry.turns { actions.append("g\(turn.control) \(turn.direction) \(actions.count + 1)") }
        actions.append("g3 1 \(actions.count + 1)")
        #expect(try Self.checked(entry.level, actions) == ["Not solved yet \u{2014} chamber 3 is lit, wants dark"])
        #expect(try Self.checked(try Self.clashLevel(certified: false), ["g3 -1 1"])
                == ["Not solved yet \u{2014} chambers 0 and 3 are both lit hue 4 (triangle, two marks)"])
        #expect(try Self.checked(try Self.clashLevel(certified: true), []) == [Words.impossible])
        #expect(ColorVaultsInputMap.commitText(.open, level: one, setting: one.startSetting) == nil)
    }

    /// Edge case "A failed commit" (T-R03G1606-046): after a check that does not solve the play stays open, and a turn
    /// and a second check are accepted through the same controller.
    @Test func failedCheckLeavesThePlayOpen() throws {
        var rig: Rig = try Rig(try Self.level("cv-001"))
        try rig.select(gate: 1)
        let start: VaultSetting = rig.play.setting
        rig.feedback = []
        try rig.key(.check)
        #expect(rig.spoken == [Words.unmatched(rig.facts)], "\(rig.spoken)")
        #expect(!rig.play.outcome.hasEnded && rig.play.setting == start && rig.play.moves == 0)
        #expect(rig.selection == "gate 1", "a check keeps the selection")
        try rig.key(.turn(direction: 1))
        #expect(rig.play.setting != start && rig.play.moves == 1 && rig.play.outcome == .open)
        try rig.key(.check)
        #expect(!rig.play.outcome.hasEnded && rig.sent.count == 3, "\(rig.sent)")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty)
    }

    // MARK: T-R03G1606-028, 029 — replay and the pinned digest (SC-R03G1606-006)

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        var lines: String = ""
        for spec in try Self.fixture.get().transcripts {
            let first: (rig: Rig, trace: [Output]) = try Self.run(spec)
            let second: (rig: Rig, trace: [Output]) = try Self.run(spec)
            #expect(first.trace == second.trace && first.rig.sent == second.rig.sent, "\(spec.name): outputs")
            #expect(first.rig.feedback == second.rig.feedback && first.rig.play == second.rig.play, "\(spec.name)")
            let setup: [String] = spec.setup ?? []
            let applied: [Action] = try Self.actions(setup + first.rig.sent)
            let sent: String = ColorVaultsReplay.digest(first.rig.level, actions: applied)
            let stored: [Action] = try Self.actions(setup + spec.expect.actions)
            #expect(sent == ColorVaultsReplay.digest(first.rig.level, actions: stored), "\(spec.name): replay digest")
            lines += "\(spec.name) \(first.rig.play.fingerprint) \(sent)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE cv-interaction-digest \(hex)")
        guard Self.pinnedInteractionDigest != "RECORD" else { return }
        #expect(hex == Self.pinnedInteractionDigest, "computed \(hex)")
    }

    // MARK: A command during a sweep (R03-G17-06)

    @Test func undoDuringASweepSendsNoTurnOnRelease() throws {
        var rig: Rig = try Rig(try Self.level("cv-001"), setup: ["g1 +1 1"])
        let from: Vec2 = try rig.gatePoint(1)
        let path: [Vec2] = try Self.ringPath(rig, 1, from: from, direction: 1, points: 30)
        try rig.drag(from, path, release: false)
        #expect(Self.text(rig.interaction.pending) == "g1 +1", "the sweep is pending")
        try rig.key(.undo)
        #expect(rig.interaction.pending == nil, "undo ends the sweep")
        try rig.touch(.ended, path[path.count - 1])
        #expect(rig.sent.count == 1 && rig.sent.first?.hasPrefix("undo") == true, "only the undo: \(rig.sent)")
        #expect(rig.interaction.pending == nil && rig.problems.isEmpty, "\(rig.problems)")
        let again: Vec2 = try rig.gatePoint(1)
        try rig.drag(again, try Self.ringPath(rig, 1, from: again, direction: 1, points: 30))
        #expect(rig.sent.count == 2 && rig.sent.last?.hasPrefix("g1 +1") == true, "the next sweep turns: \(rig.sent)")
    }
}
