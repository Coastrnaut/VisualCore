// HarmonicHelixInteractionTests — feature R03-G01-06 T-R03G0106-006, 008, 010, 012, 014 and 016 (agent B)
// (FR-R03G0106-001 … 010; SC-R03G0106-001 … 006; spec US1 … US5 and Edge Cases; research D1 … D10; data-model.md;
// contracts/interaction.md). Host tests of the pure Harmonic Helix input controller. The transcripts are defined in
// Fixtures/interaction-transcripts.json (schema 1, sorted keys): level, viewport, gesture kind, the spiral sample a
// drag starts from, travel in points, sub-steps, tick and the expected actions, pending turn and moves. Pointer
// locations are computed, never stored: spiral world samples (`HarmonicHelixSceneCompiler.worldSamples`), ring points
// and volume axis points are projected with the interaction's authored camera into the fixed viewport, and the first
// candidate that an independent brute-force ray test names as the wanted part is used, so nothing is random. The
// harness plays the presenter: it applies every returned action to `HarmonicHelixPlay` and reports refusals with
// `rejected(_:action:)`; expected fingerprints come from applying the expected actions to a fresh play.
// Checked: 12 touch transcripts (4 levels × turn forward +2, turn back −1, cancelled drag) give exactly their actions,
// one per gesture and only on release, with the pending turn and preview before it; a 0-step drag, a system cancel, a
// 5,000-point drag (clamped to ±(steps − 1)), a second finger (cancels and pinches), a viewport change mid-drag and a
// snapshot of another level; drags from a ring, a volume or empty space never turn a dial; picking of hh-021, hh-061
// and hh-081 at the witness setting agrees on an 8 × 8 lattice with a brute-force test (a capsule of radius 0.12 per
// tube segment, Möller–Trumbore on ring and volume triangles, nearest in depth, then the shared 22-point centre-line
// fallback) (`PROBE picking <level> <agree>/64`); a point 15 points off a tube's centre line selects it; camera
// transcripts (±2,000-point drags, pinches 0.2 and 5.0, double-tap reset) stay within `orbitLimits` at every event;
// keyboard and accessibility parity for the 12 intents; the command set and `controls(state:)`; 8 refusals with their
// cue and announcement and an unchanged fingerprint; every transcript replayed twice, fed to the R03-G01-02 replay
// digest and hashed into `PROBE interaction-digest <hex>` (fails while the pin is "RECORD").
// Explicit types, plain loops, synthetic timestamps, no wall clock.
// R03-G08-06 T-R03G0806-007 (research D8, lift M6): projection and the on-screen test are the shared
// `SceneTestGeometry` oracles (byte-equal bodies); the local copies are gone. `triangleHit` stays the game's own: its
// barycentric bounds have no 1e-12 slack and it has no zero-scale guard, unlike `SceneTestGeometry.triangleEntry`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import HarmonicHelixCore
@testable import HarmonicHelixScene

@Suite struct HarmonicHelixInteractionTests {
    typealias Compiler = HarmonicHelixSceneCompiler
    typealias Level = HarmonicHelixLevel
    typealias Snapshot = HelixSceneSnapshot
    typealias Action = HarmonicHelixAction

    /// The pinned interaction digest (T-R03G0106-016: the lead pins it after two agreeing host runs).
    static let pinnedInteractionDigest: String = "8e33f2c0aaf2daf8562a6a4abcee0b88360a4e110e376d466863e6d7181d7ead"
    /// The shared picker's minimum touch radius, points.
    static let touchRadius: Double = 22
    /// The spiral tube radius, world units.
    static let tubeRadius: Double = 0.12
    /// The levels of the picking lattice.
    static let pickingLevels: [String] = ["hh-021", "hh-061", "hh-081"]
    /// The levels of the camera and control checks.
    static let transcriptLevels: [String] = ["hh-001", "hh-021", "hh-061", "hh-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a drag's start keeps from the viewport edge, points.
    static let edgeMargin: Double = 30
    /// The named actions of every dial control.
    static let controlActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The announcement table of data-model.md; `staleTick` has none and `levelEnded` depends on the status.
    static let announcements: [RejectReason: String] = [
        .budgetExhausted: "No moves left — undo or restart",
        .nothingToUndo: "Nothing to undo",
        .nothingToRedo: "Nothing to redo",
        .unknownDial: "That move is not possible",
        .stepOutOfRange: "That move is not possible",
        .invalidAmount: "That move is not possible",
    ]
    /// The `levelEnded` text of a solved level.
    static let solvedText: String = "Solved — undo or restart to keep playing"
    /// The `levelEnded` text of a failed level.
    static let failedText: String = "Out of moves — undo or restart to keep playing"
    /// The fixture's transcript kinds of the touch and the camera tests.
    static let touchKinds: Set<String> = ["dialDrag", "secondFinger", "viewportChange", "otherLevel", "surfaceDrag"]
    static let cameraKinds: Set<String> = ["cameraDrag", "pinch", "doubleTapReset"]

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Fixture

    /// The transcript fixture (schema 1).
    struct Fixture: Decodable, Sendable {
        let schema: Int
        let stepTravel: Double
        let viewport: [Double]
        let transcripts: [Spec]
    }

    /// One transcript definition; the fields used depend on `kind`.
    struct Spec: Decodable, Sendable {
        let name: String
        let kind: String
        let level: String
        let tick: Int
        let expect: Expect
        let spiral: Int?
        let dial: Int?
        let sample: Int?
        let alongPoints: Double?
        let acrossPoints: Double?
        let substeps: Int?
        let finish: String?
        let parity: Bool?
        let secondOffset: [Double]?
        let pinchScale: Double?
        let startSpan: Double?
        let viewport2: [Double]?
        let otherLevel: String?
        let surface: String?
        let surfaceIndex: Int?
        let deltaPoints: [Double]?
    }

    /// What a transcript must give.
    struct Expect: Decodable, Sendable {
        /// "turn <dial> <by> <tick>", "set <dial> <step> <tick>", "undo|redo|restart|commit <tick>".
        let actions: [String]
        let moves: Int
        /// The pending steps just before the finishing event (0: none).
        let pending: Int?
        let cameraMoved: Bool?
        /// "yawMax", "yawMin", "pitchMax", "pitchMin", "distanceMax", "distanceMin" or "authored".
        let orbitEnd: String?
    }

    /// The fixture, loaded once per process.
    static let fixture: Result<Fixture, FixtureError> = loadFixture()

    /// Loads Fixtures/interaction-transcripts.json from the test bundle.
    static func loadFixture() -> Result<Fixture, FixtureError> {
        guard let url = Bundle.module.url(forResource: "interaction-transcripts", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(.missing("Fixtures/interaction-transcripts.json"))
        }
        do {
            let data: Data = try Data(contentsOf: url)
            return .success(try JSONDecoder().decode(Fixture.self, from: data))
        } catch {
            return .failure(.missing("unreadable fixture: \(error)"))
        }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<HelixCurriculum, HelixCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<HelixCurriculum, HelixCurriculumError> {
        do {
            return .success(try HelixCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> HelixCurriculumEntry {
        let curriculum: HelixCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The witness of a curriculum entry.
    static func witness(_ entry: HelixCurriculumEntry) -> HelixWitness {
        HelixWitness(target: entry.target, turns: entry.turns, moves: entry.moves,
                     solvingSettings: entry.solvingSettings, work: 0, contrast: entry.contrast,
                     noContrast: entry.contrast == nil)
    }

    /// `set` actions at tick 0 that put every dial on the entry's witness setting.
    static func witnessSettings(_ entry: HelixCurriculumEntry) -> [Action] {
        var actions: [Action] = []
        for dial in 0..<entry.target.count { actions.append(.set(dial: dial, step: entry.target[dial], tick: 0)) }
        return actions
    }

    // MARK: Actions as text

    /// The action of a fixture text, or nil.
    static func parseAction(_ text: String) -> Action? {
        let words: [Substring] = text.split(separator: " ")
        guard let head = words.first else { return nil }
        var numbers: [Int] = []
        for word in words.dropFirst() {
            guard let number = Int(word) else { return nil }
            numbers.append(number)
        }
        switch (String(head), numbers.count) {
        case ("turn", 3): return .turn(dial: numbers[0], by: numbers[1], tick: numbers[2])
        case ("set", 3): return .set(dial: numbers[0], step: numbers[1], tick: numbers[2])
        case ("undo", 1): return .undo(tick: numbers[0])
        case ("redo", 1): return .redo(tick: numbers[0])
        case ("restart", 1): return .restart(tick: numbers[0])
        case ("commit", 1): return .commit(tick: numbers[0])
        default: return nil
        }
    }

    /// The fixture text of an action.
    static func describe(_ action: Action) -> String {
        switch action {
        case .turn(let dial, let by, let tick): return "turn \(dial) \(by) \(tick)"
        case .set(let dial, let step, let tick): return "set \(dial) \(step) \(tick)"
        case .undo(let tick): return "undo \(tick)"
        case .redo(let tick): return "redo \(tick)"
        case .restart(let tick): return "restart \(tick)"
        case .commit(let tick): return "commit \(tick)"
        }
    }

    /// The fixture texts of actions.
    static func describe(_ actions: [Action]) -> [String] {
        var texts: [String] = []
        for action in actions { texts.append(describe(action)) }
        return texts
    }

    /// The fingerprint and moves after applying `actions` to a fresh play (independent of the controller).
    static func expectedEnd(_ level: Level, _ actions: [Action]) -> (fingerprint: String, moves: Int) {
        var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return (play.state.fingerprint, play.state.movesSpent)
    }

    // MARK: Small helpers

    /// A 2-vector from a fixture pair.
    static func vec(_ values: [Double]) -> Vec2 {
        values.count >= 2 ? Vec2(values[0], values[1]) : Vec2(0, 0)
    }

    /// "(x, y)" with one decimal.
    static func text(_ point: Vec2) -> String {
        String(format: "(%.1f, %.1f)", point.x, point.y)
    }

    /// The cues of an output's feedback.
    static func cues(_ output: HelixInteractionOutput) -> [RejectCue] {
        var result: [RejectCue] = []
        for item in output.feedback {
            if case .cue(let cue, _) = item { result.append(cue) }
        }
        return result
    }

    /// The announcements of an output's feedback.
    static func spoken(_ output: HelixInteractionOutput) -> [String] {
        var result: [String] = []
        for item in output.feedback {
            if case .announce(let text) = item { result.append(text) }
        }
        return result
    }

    /// Whether `pending` matches `steps` on `dial` (0 or nil: nothing pending, or a pending turn of 0).
    static func pendingMatches(_ pending: HelixPendingTurn?, dial: Int?, steps: Int?) -> Bool {
        let wanted: Int = steps ?? 0
        guard let pending else { return wanted == 0 }
        if wanted == 0 { return pending.steps == 0 }
        return pending.dial == dial && pending.steps == wanted
    }

    // MARK: Brute-force depth picking (independent of ScenePicker)

    /// A world triangle.
    struct Triangle {
        let a: Vec3
        let b: Vec3
        let c: Vec3
    }

    /// The pickable geometry of a snapshot: spiral centre lines and ring and volume triangles (markers excluded).
    struct Geometry {
        /// The world samples per spiral.
        let spirals: [[Vec3]]
        /// The pick ids of `meshes` (ring 100 + r, volume 200 + v).
        let meshIDs: [Int]
        /// The triangles of each ring and volume part.
        let meshes: [[Triangle]]

        init(level: Level, snapshot: Snapshot) {
            var spirals: [[Vec3]] = []
            for spiral in 0..<level.spirals.count {
                spirals.append(Compiler.worldSamples(level, spiral: spiral, steps: snapshot.steps,
                                                     spinTick: snapshot.spinTick))
            }
            var ids: [Int] = []
            var meshes: [[Triangle]] = []
            for part in snapshot.parts {
                let base: Int
                switch part.kind {
                case .ring: base = 100
                case .volume: base = 200
                case .spiral, .marker: continue
                }
                let positions: [Vec3] = part.mesh.positions
                let indices: [UInt32] = part.mesh.indices
                var triangles: [Triangle] = []
                var i: Int = 0
                while i + 2 < indices.count {
                    triangles.append(Triangle(a: positions[Int(indices[i])], b: positions[Int(indices[i + 1])],
                                              c: positions[Int(indices[i + 2])]))
                    i += 3
                }
                ids.append(base + part.index)
                meshes.append(triangles)
            }
            self.spirals = spirals
            self.meshIDs = ids
            self.meshes = meshes
        }
    }

    /// The brute-force answer: the target and whether it was a surface hit.
    struct BruteHit: Equatable {
        let target: HelixPickTarget
        let geometric: Bool
    }

    /// The entry distance of a ray (unit `d`) into a sphere, or nil.
    static func sphereEntry(_ o: Vec3, _ d: Vec3, _ centre: Vec3, _ r: Double) -> Double? {
        let oc: Vec3 = o - centre
        let b: Double = d.dot(oc)
        let c: Double = oc.dot(oc) - r * r
        let h: Double = b * b - c
        guard h >= 0 else { return nil }
        let t: Double = -b - h.squareRoot()
        return t >= 0 ? t : nil
    }

    /// The entry distance of a ray (unit `d`) into the capsule a–b of radius r: the finite cylinder or an end sphere.
    static func capsuleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ r: Double) -> Double? {
        var best: Double? = sphereEntry(o, d, a, r)
        if let t = sphereEntry(o, d, b, r), best == nil || t < best! { best = t }
        let ba: Vec3 = b - a
        let oa: Vec3 = o - a
        let baba: Double = ba.dot(ba)
        let bard: Double = ba.dot(d)
        let baoa: Double = ba.dot(oa)
        let k2: Double = baba - bard * bard
        guard baba > 0, k2 > 1e-12 * baba else { return best }
        let k1: Double = baba * d.dot(oa) - baoa * bard
        let k0: Double = baba * oa.dot(oa) - baoa * baoa - r * r * baba
        let h: Double = k1 * k1 - k2 * k0
        guard h >= 0 else { return best }
        let t: Double = (-k1 - h.squareRoot()) / k2
        let y: Double = baoa + t * bard
        if t >= 0, y > 0, y < baba, best == nil || t < best! { best = t }
        return best
    }

    /// Möller–Trumbore, two-sided: the hit distance of a ray (unit `d`) on a triangle, or nil.
    static func triangleHit(_ o: Vec3, _ d: Vec3, _ tri: Triangle) -> Double? {
        let e1: Vec3 = tri.b - tri.a
        let e2: Vec3 = tri.c - tri.a
        let p: Vec3 = d.cross(e2)
        let det: Double = e1.dot(p)
        guard abs(det) > 1e-12 * e1.length * e2.length else { return nil }
        let inv: Double = 1 / det
        let s: Vec3 = o - tri.a
        let u: Double = s.dot(p) * inv
        guard u >= 0, u <= 1 else { return nil }
        let q: Vec3 = s.cross(e1)
        let v: Double = d.dot(q) * inv
        guard v >= 0, u + v <= 1 else { return nil }
        let t: Double = e2.dot(q) * inv
        return t >= 0 ? t : nil
    }

    /// The pick target of a pick id.
    static func target(of id: Int) -> HelixPickTarget {
        if id < 100 { return .spiral(id) }
        if id < 200 { return .ring(id - 100) }
        return .volume(id - 200)
    }

    /// The nearer of `best` and (id, t); equal within 1e-9 · max(1, d) keeps `best` (ids come in ascending order).
    static func nearer(_ best: (id: Int, t: Double)?, _ id: Int, _ t: Double) -> (id: Int, t: Double) {
        guard let current = best else { return (id, t) }
        let tolerance: Double = 1e-9 * max(1, max(t, current.t))
        return t < current.t - tolerance ? (id, t) : current
    }

    /// The brute-force pick at `touch`: the nearest surface along the ray among capsules per tube segment and the
    /// ring and volume triangles; without a surface hit, the spiral whose projected centre line passes nearest the
    /// touch within 22 points (segments with an endpoint behind the camera skipped; ties: the lower id); else empty.
    static func bruteForce(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry) -> BruteHit {
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        guard let inverse = vp.inverse,
              let ray = ScreenProjection.ray(through: touch, viewport: viewport, inverseViewProjection: inverse) else {
            return BruteHit(target: .empty, geometric: false)
        }
        let o: Vec3 = ray.origin
        let d: Vec3 = ray.direction.normalized
        var best: (id: Int, t: Double)? = nil
        for spiral in 0..<geometry.spirals.count {
            let samples: [Vec3] = geometry.spirals[spiral]
            var own: Double? = nil
            if samples.count == 1 { own = sphereEntry(o, d, samples[0], tubeRadius) }
            if samples.count >= 2 {
                for i in 0..<(samples.count - 1) {
                    if let t = capsuleEntry(o, d, samples[i], samples[i + 1], tubeRadius), own == nil || t < own! {
                        own = t
                    }
                }
            }
            if let t = own { best = nearer(best, spiral, t) }
        }
        for m in 0..<geometry.meshes.count {
            var own: Double? = nil
            for tri in geometry.meshes[m] {
                if let t = triangleHit(o, d, tri), own == nil || t < own! { own = t }
            }
            if let t = own { best = nearer(best, geometry.meshIDs[m], t) }
        }
        if let hit = best { return BruteHit(target: target(of: hit.id), geometric: true) }
        var fallback: (id: Int, screen: Double)? = nil
        for spiral in 0..<geometry.spirals.count {
            let samples: [Vec3] = geometry.spirals[spiral]
            guard samples.count >= 2 else { continue }
            var own: Double? = nil
            for i in 0..<(samples.count - 1) {
                guard let pa = ScreenProjection.project(samples[i], viewProjection: vp, viewport: viewport)?.point,
                      let pb = ScreenProjection.project(samples[i + 1], viewProjection: vp, viewport: viewport)?.point
                else { continue }
                let span: Vec2 = pb - pa
                let length2: Double = span.dot(span)
                let u: Double = length2 > 0 ? min(1, max(0, (touch - pa).dot(span) / length2)) : 0
                let distance: Double = (touch - (pa + span * u)).length
                guard distance.isFinite, distance <= touchRadius else { continue }
                if own == nil || distance < own! { own = distance }
            }
            guard let distance = own else { continue }
            if let current = fallback {
                let tolerance: Double = 1e-9 * max(1, max(distance, current.screen))
                if distance < current.screen - tolerance { fallback = (spiral, distance) }
            } else {
                fallback = (spiral, distance)
            }
        }
        if let winner = fallback { return BruteHit(target: .spiral(winner.id), geometric: false) }
        return BruteHit(target: .empty, geometric: false)
    }

    /// Research D3, written independently: the unit screen direction of world +z at `point`, or (1, 0) when it is
    /// shorter than 0.25 of the projected world x unit (or a projection lies behind the camera).
    static func expectedDirection(at point: Vec3, camera: OrbitCamera, viewport: Vec2) -> Vec2 {
        guard let p = SceneTestGeometry.screen(point, camera, viewport),
              let pz = SceneTestGeometry.screen(point + Vec3(0, 0, 1), camera, viewport),
              let px = SceneTestGeometry.screen(point + Vec3(1, 0, 0), camera, viewport) else { return Vec2(1, 0) }
        let dz: Vec2 = pz - p
        let dx: Vec2 = px - p
        if dz.length == 0 || dz.length < 0.25 * dx.length { return Vec2(1, 0) }
        return dz.normalized
    }

    /// The 8 × 8 lattice of cell centres over the screen rectangle of the projected scene box (inside the viewport).
    static func lattice(_ snapshot: Snapshot, camera: OrbitCamera, viewport: Vec2) -> [Vec2] {
        var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for part in snapshot.parts {
            for p in part.mesh.positions {
                low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
            }
        }
        var minX: Double = viewport.x
        var minY: Double = viewport.y
        var maxX: Double = 0
        var maxY: Double = 0
        for corner in 0..<8 {
            let c: Vec3 = Vec3(corner & 1 == 0 ? low.x : high.x, corner & 2 == 0 ? low.y : high.y,
                               corner & 4 == 0 ? low.z : high.z)
            guard let s = SceneTestGeometry.screen(c, camera, viewport) else { continue }
            minX = min(minX, s.x)
            minY = min(minY, s.y)
            maxX = max(maxX, s.x)
            maxY = max(maxY, s.y)
        }
        minX = max(minX, 1)
        minY = max(minY, 1)
        maxX = min(maxX, viewport.x - 1)
        maxY = min(maxY, viewport.y - 1)
        var points: [Vec2] = []
        let n: Double = Double(latticeSize)
        for row in 0..<latticeSize {
            for column in 0..<latticeSize {
                let x: Double = minX + (Double(column) + 0.5) / n * (maxX - minX)
                let y: Double = minY + (Double(row) + 0.5) / n * (maxY - minY)
                points.append(Vec2(x, y))
            }
        }
        return points
    }

    // MARK: Harness

    /// The presenter's side: the play, the scene and the controller; every returned action is applied and every
    /// refusal reported back with `rejected(_:action:)`.
    struct Rig {
        let level: Level
        var play: HarmonicHelixPlay
        var cache: HelixSceneCache
        var snapshot: Snapshot
        var interaction: HarmonicHelixInteraction
        /// Every output in order, refusal feedback included.
        var outputs: [HelixInteractionOutput] = []
        /// Every action sent to the play (accepted or refused).
        var sent: [Action] = []
        /// The refusals and their feedback.
        var refusals: [(rejection: ActionRejected, feedback: HelixInteractionOutput)] = []
        /// Contract breaches seen (more than one action per call, a retried refusal).
        var problems: [String] = []
        /// The snapshot and state of another level, for `Step.foreign`.
        var foreign: (snapshot: Snapshot, state: HarmonicHelixState)? = nil

        /// A rig at the level's start after `setup` (applied to the play only), with the controller built on the
        /// resulting snapshot.
        init(level: Level, setup: [Action] = []) throws {
            self.level = level
            var play: HarmonicHelixPlay = HarmonicHelixPlay(level: level)
            for action in setup {
                if case .failure(let rejection) = play.apply(action) {
                    throw FixtureError.missing("setup \(action) refused: \(rejection.reason)")
                }
            }
            var cache: HelixSceneCache = HelixSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(steps: play.state.steps, spinTick: 0, tier: 0)
            self.play = play
            self.cache = cache
            self.snapshot = snapshot
            self.interaction = HarmonicHelixInteraction(level: level, snapshot: snapshot)
        }

        mutating func pointer(_ event: PointerEvent, viewport: Vec2, tick: Int) throws -> HelixInteractionOutput {
            let output: HelixInteractionOutput = interaction.handle(event, viewport: viewport, snapshot: snapshot,
                                                                    state: play.state, tick: tick)
            try settle(output)
            return output
        }

        mutating func key(_ command: HelixKeyCommand, tick: Int) throws -> HelixInteractionOutput {
            let output: HelixInteractionOutput = interaction.handle(command, state: play.state, tick: tick)
            try settle(output)
            return output
        }

        mutating func focus(_ dial: Int?) throws -> HelixInteractionOutput {
            let output: HelixInteractionOutput = interaction.select(dial: dial, state: play.state)
            try settle(output)
            return output
        }

        mutating func perform(_ step: Step, tick: Int) throws -> HelixInteractionOutput {
            switch step {
            case .pointer(let event, let viewport):
                return try pointer(event, viewport: viewport, tick: tick)
            case .foreign(let event, let viewport):
                guard let foreign else { throw FixtureError.missing("no foreign snapshot") }
                let output: HelixInteractionOutput = interaction.handle(event, viewport: viewport,
                                                                        snapshot: foreign.snapshot,
                                                                        state: foreign.state, tick: tick)
                try settle(output)
                return output
            case .systemCancel:
                let output: HelixInteractionOutput = interaction.cancel()
                try settle(output)
                return output
            case .focus(let dial):
                return try focus(dial)
            case .key(let command):
                return try key(command, tick: tick)
            }
        }

        /// Sends an action no input produced (a forged or late action) as the presenter would; returns the refusal
        /// feedback, or nil when the play accepted it.
        mutating func forge(_ action: Action) throws -> HelixInteractionOutput? {
            sent.append(action)
            return try apply(action)
        }

        /// Records `output` and applies its actions.
        mutating func settle(_ output: HelixInteractionOutput) throws {
            outputs.append(output)
            if output.actions.count > 1 { problems.append("\(output.actions.count) actions in one output") }
            for action in output.actions {
                sent.append(action)
                _ = try apply(action)
            }
        }

        /// Applies `action`; a turned dial recompiles the snapshot, a refusal is reported back.
        private mutating func apply(_ action: Action) throws -> HelixInteractionOutput? {
            switch play.apply(action) {
            case .success(let state):
                if state.steps != snapshot.steps {
                    snapshot = try cache.snapshot(steps: state.steps, spinTick: 0, tier: 0)
                }
                return nil
            case .failure(let rejection):
                let feedback: HelixInteractionOutput = interaction.rejected(rejection, action: action, state: play.state)
                refusals.append((rejection: rejection, feedback: feedback))
                outputs.append(feedback)
                if !feedback.actions.isEmpty { problems.append("refusal of \(action) retried \(feedback.actions)") }
                return feedback
            }
        }
    }

    /// One input of a transcript.
    enum Step {
        case pointer(PointerEvent, Vec2)
        case foreign(PointerEvent, Vec2)
        case systemCancel
        case focus(Int?)
        case key(HelixKeyCommand)
    }

    /// A transcript's inputs, its marked step indices and the part its first touch must pick.
    struct Plan {
        var steps: [Step] = []
        var marks: [String: Int] = [:]
        var start: Vec2? = nil
        var startTarget: HelixPickTarget? = nil
        var foreign: (snapshot: Snapshot, state: HarmonicHelixState)? = nil
    }

    /// Synthetic event timestamps.
    struct Clock {
        var now: Double = 1
        mutating func next(_ gap: Double) -> Double {
            now += gap
            return now
        }
    }

    /// A pointer event at the next synthetic time.
    static func event(_ id: Int, _ phase: PointerPhase, _ at: Vec2, _ clock: inout Clock,
                      gap: Double = 0.02) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: at, timestamp: clock.next(gap))
    }

    /// The first visible sample of `spiral`, searched outward from `sample`, whose screen point the brute force picks
    /// as that spiral and from which the travel stays in the viewport; with the D3 direction there.
    static func spiralStart(_ rig: Rig, spiral: Int, sample: Int, along: Double, across: Double,
                            viewport: Vec2) -> (point: Vec2, direction: Vec2)? {
        let camera: OrbitCamera = rig.interaction.camera
        let geometry: Geometry = Geometry(level: rig.level, snapshot: rig.snapshot)
        guard spiral >= 0, spiral < geometry.spirals.count else { return nil }
        let samples: [Vec3] = geometry.spirals[spiral]
        var order: [Int] = [sample]
        for offset in 1..<max(2, samples.count) {
            order.append(sample + offset)
            order.append(sample - offset)
        }
        let reach: Double = max(-200, min(200, along))
        for index in order where index >= 1 && index < samples.count - 1 {
            guard let p = SceneTestGeometry.screen(samples[index], camera, viewport),
                  SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else {
                continue
            }
            let u: Vec2 = expectedDirection(at: samples[index], camera: camera, viewport: viewport)
            let normal: Vec2 = Vec2(-u.y, u.x)
            guard SceneTestGeometry.inside(p + u * reach + normal * across, viewport, margin: 2) else { continue }
            let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry)
            if hit.target == .spiral(spiral) && hit.geometric { return (p, u) }
        }
        return nil
    }

    /// The first point of a coarse scan of the upper viewport that the brute force names empty.
    static func emptyPoint(_ geometry: Geometry, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        for row in 0..<12 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + 25 * Double(column), 40 + 20 * Double(row))
                guard SceneTestGeometry.inside(p, viewport, margin: 20) else { continue }
                if bruteForce(p, viewport: viewport, camera: camera, geometry: geometry).target == .empty { return p }
            }
        }
        return nil
    }

    /// A screen point the brute force names as ring or volume `index` (a point of the ring's centre circle, or of
    /// the volume's axis), or an empty point.
    static func surfacePoint(_ surface: String, index: Int, rig: Rig, viewport: Vec2) -> (Vec2, HelixPickTarget)? {
        let camera: OrbitCamera = rig.interaction.camera
        let geometry: Geometry = Geometry(level: rig.level, snapshot: rig.snapshot)
        var candidates: [Vec3] = []
        let wanted: HelixPickTarget
        switch surface {
        case "ring":
            guard index < rig.level.rings.count else { return nil }
            let ring: HelixRing = rig.level.rings[index]
            let centre: Vec3 = Compiler.world(ring.centre)
            let radius: Double = Double(ring.radius) / Compiler.gridPerWorld
            for j in 0..<16 {
                let angle: Double = 2 * Double.pi * Double(j) / 16
                candidates.append(centre + Vec3(radius * cos(angle), radius * sin(angle), 0))
            }
            wanted = .ring(index)
        case "volume":
            guard index < rig.level.volumes.count else { return nil }
            let volume: HelixVolume = rig.level.volumes[index]
            let a: Vec3 = Compiler.world(volume.a)
            let b: Vec3 = Compiler.world(volume.b)
            for f in [0.5, 0.25, 0.75, 0.1, 0.9] { candidates.append(a + (b - a) * f) }
            wanted = .volume(index)
        default:
            guard let p = emptyPoint(geometry, camera: camera, viewport: viewport) else { return nil }
            return (p, .empty)
        }
        for world in candidates {
            guard let p = SceneTestGeometry.screen(world, camera, viewport),
                  SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else { continue }
            if bruteForce(p, viewport: viewport, camera: camera, geometry: geometry).target == wanted {
                return (p, wanted)
            }
        }
        return nil
    }

    /// The inputs of a fixture transcript on `rig`.
    static func makePlan(_ spec: Spec, rig: Rig, fixture: Fixture) throws -> Plan {
        let viewport: Vec2 = vec(fixture.viewport)
        let substeps: Int = max(1, spec.substeps ?? 4)
        var clock: Clock = Clock()
        var plan: Plan = Plan()
        switch spec.kind {
        case "dialDrag", "viewportChange", "secondFinger":
            let along: Double = spec.alongPoints ?? 0
            let across: Double = spec.acrossPoints ?? 0
            guard let spiral = spec.spiral,
                  let start = spiralStart(rig, spiral: spiral, sample: spec.sample ?? 1, along: along, across: across,
                                          viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no visible, unoccluded sample of the spiral")
            }
            plan.start = start.point
            plan.startTarget = .spiral(spiral)
            let normal: Vec2 = Vec2(-start.direction.y, start.direction.x)
            let late: Vec2 = spec.kind == "viewportChange" ? vec(spec.viewport2 ?? fixture.viewport) : viewport
            plan.steps.append(.pointer(event(1, .began, start.point, &clock), viewport))
            var last: Vec2 = start.point
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                last = start.point + start.direction * (along * f) + normal * (across * f)
                let size: Vec2 = 2 * i > substeps ? late : viewport
                plan.steps.append(.pointer(event(1, .moved, last, &clock), size))
            }
            if spec.kind == "secondFinger" {
                let offset: Vec2 = vec(spec.secondOffset ?? [0, 120])
                let scale: Double = spec.pinchScale ?? 0.5
                plan.marks["second"] = plan.steps.count
                plan.steps.append(.pointer(event(2, .began, last + offset, &clock), viewport))
                for i in 1...substeps {
                    let f: Double = Double(i) / Double(substeps)
                    let at: Vec2 = last + offset * (1 + (scale - 1) * f)
                    plan.steps.append(.pointer(event(2, .moved, at, &clock), viewport))
                }
                plan.steps.append(.pointer(event(2, .ended, last + offset * scale, &clock), viewport))
                plan.marks["finish"] = plan.steps.count
                plan.steps.append(.pointer(event(1, .ended, last, &clock), viewport))
            } else {
                plan.marks["finish"] = plan.steps.count
                switch spec.finish ?? "ended" {
                case "cancelled":
                    plan.steps.append(.pointer(event(1, .cancelled, last, &clock), late))
                case "systemCancel":
                    plan.steps.append(.systemCancel)
                    plan.steps.append(.pointer(event(1, .ended, last, &clock), late))
                default:
                    plan.steps.append(.pointer(event(1, .ended, last, &clock), late))
                }
            }
        case "surfaceDrag", "cameraDrag":
            guard let found = surfacePoint(spec.surface ?? "empty", index: spec.surfaceIndex ?? 0, rig: rig,
                                           viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no screen point on the \(spec.surface ?? "empty") part")
            }
            plan.start = found.0
            plan.startTarget = found.1
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, found.0 + delta * f, &clock), viewport))
            }
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0 + delta, &clock), viewport))
        case "pinch":
            guard let found = surfacePoint("empty", index: 0, rig: rig, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = found.0
            plan.startTarget = .empty
            let span: Double = spec.startSpan ?? 100
            let scale: Double = spec.pinchScale ?? 1
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            plan.steps.append(.pointer(event(2, .began, found.0 + Vec2(0, span), &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                let at: Vec2 = found.0 + Vec2(0, span * (1 + (scale - 1) * f))
                plan.steps.append(.pointer(event(2, .moved, at, &clock), viewport))
            }
            plan.steps.append(.pointer(event(2, .ended, found.0 + Vec2(0, span * scale), &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0, &clock), viewport))
        case "doubleTapReset":
            guard let found = surfacePoint("empty", index: 0, rig: rig, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = found.0
            plan.startTarget = .empty
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, found.0 + delta * f, &clock), viewport))
            }
            plan.steps.append(.pointer(event(1, .ended, found.0 + delta, &clock), viewport))
            plan.marks["moved"] = plan.steps.count - 1
            plan.steps.append(.pointer(event(1, .began, found.0, &clock, gap: 1.0), viewport))
            plan.steps.append(.pointer(event(1, .ended, found.0, &clock, gap: 0.05), viewport))
            plan.steps.append(.pointer(event(1, .began, found.0, &clock, gap: 0.08), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0, &clock, gap: 0.05), viewport))
        case "otherLevel":
            guard let otherID = spec.otherLevel else { throw FixtureError.missing("\(spec.name): otherLevel") }
            let other: Rig = try Rig(level: try entry(otherID).level)
            guard let found = surfacePoint("empty", index: 0, rig: other, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point in \(otherID)")
            }
            plan.foreign = (snapshot: other.snapshot, state: other.play.state)
            plan.steps.append(.focus(spec.dial ?? 0))
            plan.steps.append(.key(.pendingUp))
            plan.marks["foreign"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .began, found.0, &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .ended, found.0, &clock), viewport))
        default:
            throw FixtureError.missing("\(spec.name): unknown kind \(spec.kind)")
        }
        return plan
    }

    /// What a transcript run gave, per step and at its end. Equal inputs must give equal results.
    struct RunResult: Equatable {
        var outputs: [HelixInteractionOutput] = []
        var actionCounts: [Int] = []
        var pendings: [HelixPendingTurn?] = []
        var selections: [Int?] = []
        var orbits: [BoundedOrbit] = []
        var changed: [Bool] = []
        var previews: [[Int]] = []
        var states: [[Int]] = []
        var sent: [Action] = []
        var fingerprint: String = ""
        var moves: Int = 0
        var problems: [String] = []
    }

    /// A run with its plan, level and the limits of its first snapshot.
    struct Run {
        let level: Level
        let plan: Plan
        let limits: OrbitLimits
        let initialFingerprint: String
        let result: RunResult
    }

    /// Plays a fixture transcript on a fresh rig.
    static func run(_ spec: Spec, fixture: Fixture) throws -> Run {
        let level: Level = try entry(spec.level).level
        var rig: Rig = try Rig(level: level)
        let limits: OrbitLimits = HelixSceneFraming.orbitLimits(rig.snapshot)
        let initial: String = rig.play.state.fingerprint
        let plan: Plan = try makePlan(spec, rig: rig, fixture: fixture)
        rig.foreign = plan.foreign
        var result: RunResult = RunResult()
        for step in plan.steps {
            let output: HelixInteractionOutput = try rig.perform(step, tick: spec.tick)
            result.actionCounts.append(output.actions.count)
            result.pendings.append(rig.interaction.pending)
            result.selections.append(rig.interaction.selection)
            result.orbits.append(rig.interaction.orbit)
            result.changed.append(output.cameraChanged)
            result.previews.append(rig.interaction.previewSteps(rig.play.state))
            result.states.append(rig.play.state.steps)
        }
        result.outputs = rig.outputs
        result.sent = rig.sent
        result.fingerprint = rig.play.state.fingerprint
        result.moves = rig.play.state.movesSpent
        result.problems = rig.problems
        return Run(level: level, plan: plan, limits: limits, initialFingerprint: initial, result: result)
    }

    /// The checks every transcript shares: actions, fingerprint, moves, one action per call and only on the finishing
    /// step, nothing pending at the end, the orbit inside its limits at every step, and the camera expectations.
    static func checkCommon(_ spec: Spec, _ run: Run) {
        let label: String = spec.name
        let result: RunResult = run.result
        var expected: [Action] = []
        for text in spec.expect.actions {
            if let action = parseAction(text) { expected.append(action) } else { Issue.record("\(label): \(text)") }
        }
        #expect(describe(result.sent) == spec.expect.actions, "\(label): the actions sent")
        let end: (fingerprint: String, moves: Int) = expectedEnd(run.level, expected)
        #expect(result.fingerprint == end.fingerprint, "\(label): the final fingerprint")
        #expect(result.moves == spec.expect.moves && end.moves == spec.expect.moves, "\(label): the moves spent")
        #expect(result.problems.isEmpty, "\(label): \(result.problems)")
        let finish: Int = run.plan.marks["finish"] ?? -1
        for i in 0..<result.actionCounts.count where i != finish {
            #expect(result.actionCounts[i] == 0, "\(label): no action at step \(i), only on release")
        }
        #expect((result.pendings.last ?? nil) == nil, "\(label): nothing pending at the end")
        // A snapshot of another level may rebuild the orbit for that level, so its limits are not compared there.
        let ownLevel: Bool = spec.kind != "otherLevel"
        for i in 0..<result.orbits.count where ownLevel {
            let orbit: BoundedOrbit = result.orbits[i]
            let within: Bool = run.limits.yaw.contains(orbit.yaw) && run.limits.pitch.contains(orbit.pitch)
                && run.limits.distance.contains(orbit.distance)
            #expect(within, "\(label): step \(i) orbit within the limits")
            #expect(orbit.limits == run.limits, "\(label): step \(i) the orbit limits are the snapshot's")
        }
        guard let last = result.orbits.last else { return }
        if let moved = spec.expect.cameraMoved {
            #expect(last.isMoved == moved, "\(label): camera moved \(moved)")
            if moved { #expect(result.changed.contains(true), "\(label): cameraChanged reported") }
        }
        if let orbitEnd = spec.expect.orbitEnd {
            let limits: OrbitLimits = run.limits
            switch orbitEnd {
            case "yawMax": #expect(last.yaw == limits.yaw.upperBound, "\(label): yaw clamps at its maximum")
            case "yawMin": #expect(last.yaw == limits.yaw.lowerBound, "\(label): yaw clamps at its minimum")
            case "pitchMax": #expect(last.pitch == limits.pitch.upperBound, "\(label): pitch clamps at its maximum")
            case "pitchMin": #expect(last.pitch == limits.pitch.lowerBound, "\(label): pitch clamps at its minimum")
            case "distanceMax":
                #expect(last.distance == limits.distance.upperBound, "\(label): distance clamps at its maximum")
            case "distanceMin":
                #expect(last.distance == limits.distance.lowerBound, "\(label): distance clamps at its minimum")
            default:
                let authored: Bool = last.yaw == limits.authoredYaw && last.pitch == limits.authoredPitch
                    && last.distance == limits.authoredDistance
                #expect(authored && !last.isMoved, "\(label): the authored view exactly")
            }
        }
    }

    /// The controller's own pick at the transcript's first touch names the expected part, and its drag direction
    /// equals the independent D3 direction at the returned point.
    static func checkStartPick(_ spec: Spec, _ run: Run, fixture: Fixture) throws {
        guard let start = run.plan.start, let wanted = run.plan.startTarget else { return }
        let rig: Rig = try Rig(level: run.level)
        let viewport: Vec2 = vec(fixture.viewport)
        let camera: OrbitCamera = rig.interaction.camera
        let pickables: [Pickable] = HarmonicHelixPicking.pickables(level: rig.level, snapshot: rig.snapshot)
        let picked: (target: HelixPickTarget, point: Vec3?) = HarmonicHelixPicking.target(
            at: start, viewport: viewport, camera: camera, pickables: pickables, touchRadius: touchRadius)
        #expect(picked.target == wanted, "\(spec.name): the touch at \(text(start)) picks \(wanted)")
        guard case .spiral = wanted, let point = picked.point else { return }
        let actual: Vec2 = HarmonicHelixPicking.dragDirection(at: point, viewport: viewport, camera: camera)
        let mine: Vec2 = expectedDirection(at: point, camera: camera, viewport: viewport)
        #expect((actual - mine).length <= 1e-9, "\(spec.name): drag direction \(actual) equals D3's \(mine)")
    }

    // MARK: Fixture shape

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.stepTravel == HelixInputSettings.standard.stepTravel, "the fixture's step travel is standard")
        #expect(fixture.viewport == [390, 844])
        var names: Set<String> = []
        var parity: Int = 0
        for spec in fixture.transcripts {
            #expect(!names.contains(spec.name), "\(spec.name): unique")
            names.insert(spec.name)
            if spec.parity == true { parity += 1 }
            #expect(Self.touchKinds.contains(spec.kind) || Self.cameraKinds.contains(spec.kind), "\(spec.name)")
            for text in spec.expect.actions { #expect(Self.parseAction(text) != nil, "\(spec.name): \(text)") }
        }
        #expect(fixture.transcripts.count == 29)
        #expect(parity == 12, "4 levels × turn forward, turn back and cancelled drag")
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: HelixInputSettings = HelixInputSettings.standard
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightRim == 1.3)
        _ = try HelixInputSettings(stepTravel: 8, touchRadius: 44, highlightRim: 1.0)
        _ = try HelixInputSettings(stepTravel: 64, touchRadius: 22, highlightRim: 1.5)
        let cases: [(name: String, values: [Double], bad: Double)] = [
            ("stepTravel", [7.9, 22, 1.3], 7.9), ("stepTravel", [64.5, 22, 1.3], 64.5),
            ("touchRadius", [24, 21.9, 1.3], 21.9), ("touchRadius", [24, 44.5, 1.3], 44.5),
            ("highlightRim", [24, 22, 0.9], 0.9), ("highlightRim", [24, 22, 1.6], 1.6),
            ("stepTravel", [Double.infinity, 22, 1.3], Double.infinity),
        ]
        for item in cases {
            do {
                _ = try HelixInputSettings(stepTravel: item.values[0], touchRadius: item.values[1],
                                           highlightRim: item.values[2])
                Issue.record("\(item.name) \(item.bad) was accepted")
            } catch {
                // Typed throws: `error` is a HarmonicHelixInputError (an `as` pattern crashed the CI compiler).
                #expect(error == .setting(name: item.name, value: item.bad), "\(item.name) \(item.bad)")
                #expect(error.reasonCode == "r3-g01.input")
            }
        }
    }

    // MARK: T-R03G0106-006 — turn a spiral by dragging it (US1, edge cases)

    @Test func touchTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where Self.touchKinds.contains(spec.kind) {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            let result: RunResult = run.result
            let finish: Int = run.plan.marks["finish"] ?? 0
            switch spec.kind {
            case "dialDrag", "viewportChange":
                let before: HelixPendingTurn? = result.pendings[finish - 1]
                #expect(Self.pendingMatches(before, dial: spec.dial, steps: spec.expect.pending),
                        "\(spec.name): pending \(String(describing: before)) before release")
                var preview: [Int] = result.states[finish - 1]
                if let dial = spec.dial, let k = spec.expect.pending, k != 0 {
                    let steps: Int = run.level.dials[dial].steps
                    preview[dial] = ((preview[dial] + k) % steps + steps) % steps
                }
                #expect(result.previews[finish - 1] == preview, "\(spec.name): the preview shows the pending turn")
                if !spec.expect.actions.isEmpty {
                    #expect((result.selections.last ?? nil) == spec.dial,
                            "\(spec.name): the touched spiral's dial is selected")
                }
            case "secondFinger":
                let second: Int = run.plan.marks["second"] ?? 1
                #expect(Self.pendingMatches(result.pendings[second - 1], dial: spec.dial, steps: spec.expect.pending),
                        "\(spec.name): pending before the second finger")
                #expect(result.pendings[second] == nil, "\(spec.name): the second finger cancels the dial drag")
            case "otherLevel":
                let foreign: Int = run.plan.marks["foreign"] ?? 2
                #expect(Self.pendingMatches(result.pendings[foreign - 1], dial: spec.dial, steps: 1),
                        "\(spec.name): a turn was pending before the other level's snapshot")
                #expect(result.selections[foreign] == nil, "\(spec.name): the selection clears")
                #expect(result.pendings[foreign] == nil, "\(spec.name): the pending turn clears")
            default:
                break
            }
            print("PROBE interaction-transcript \(spec.name) \(result.fingerprint)")
            count += 1
        }
        #expect(count == 22)
    }

    // MARK: T-R03G0106-008 — pick the right spiral in depth (US2)

    @Test func pickingAgreesWithBruteForce() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in Self.pickingLevels {
            let entry: HelixCurriculumEntry = try Self.entry(id)
            let rig: Rig = try Rig(level: entry.level, setup: Self.witnessSettings(entry))
            #expect(rig.snapshot.steps == entry.target, "\(id): the witness setting")
            let camera: OrbitCamera = HelixSceneFraming.camera(rig.snapshot)
            let geometry: Geometry = Geometry(level: entry.level, snapshot: rig.snapshot)
            let pickables: [Pickable] = HarmonicHelixPicking.pickables(level: entry.level, snapshot: rig.snapshot)
            var agree: Int = 0
            var mismatches: [String] = []
            var turned: [String] = []
            let points: [Vec2] = Self.lattice(rig.snapshot, camera: camera, viewport: viewport)
            for index in 0..<points.count {
                let point: Vec2 = points[index]
                let expected: HelixPickTarget = Self.bruteForce(point, viewport: viewport, camera: camera,
                                                                geometry: geometry).target
                let actual: HelixPickTarget = HarmonicHelixPicking.target(
                    at: point, viewport: viewport, camera: camera, pickables: pickables,
                    touchRadius: Self.touchRadius).target
                if actual == expected {
                    agree += 1
                } else {
                    mismatches.append("\(index) \(Self.text(point)): brute force \(expected), picked \(actual)")
                }
                if case .spiral = expected { continue }
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try probe.pointer(Self.event(1, .began, point, &clock), viewport: viewport, tick: 1)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(36, 0), &clock), viewport: viewport, tick: 1)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(72, 0), &clock), viewport: viewport, tick: 1)
                _ = try probe.pointer(Self.event(1, .ended, point + Vec2(72, 0), &clock), viewport: viewport, tick: 1)
                if !probe.sent.isEmpty { turned.append("\(index) \(expected): \(Self.describe(probe.sent))") }
            }
            print("PROBE picking \(id) \(agree)/\(points.count)")
            #expect(points.count == 64)
            #expect(agree == points.count, "\(id): \(mismatches.prefix(5))")
            #expect(turned.isEmpty, "\(id): drags from a ring, a volume or empty space turned \(turned.prefix(5))")
        }
    }

    @Test func touchFifteenPointsOffTubeSelectsIt() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("hh-001").level)
        let camera: OrbitCamera = rig.interaction.camera
        let geometry: Geometry = Geometry(level: rig.level, snapshot: rig.snapshot)
        let samples: [Vec3] = geometry.spirals[0]
        var found: Vec2? = nil
        for i in 4..<max(4, samples.count - 5) where found == nil {
            guard let pa = SceneTestGeometry.screen(samples[i], camera, viewport),
                  let pb = SceneTestGeometry.screen(samples[i + 1], camera, viewport) else { continue }
            let span: Vec2 = pb - pa
            guard span.length > 1 else { continue }
            let normal: Vec2 = Vec2(-span.y, span.x).normalized
            for side in [1.0, -1.0] where found == nil {
                let q: Vec2 = (pa + pb) * 0.5 + normal * (15 * side)
                guard SceneTestGeometry.inside(q, viewport, margin: Self.edgeMargin) else { continue }
                let hit: BruteHit = Self.bruteForce(q, viewport: viewport, camera: camera, geometry: geometry)
                if hit.target == .spiral(0) && !hit.geometric { found = q }
            }
        }
        guard let q = found else {
            Issue.record("hh-001: no point 15 points off the centre line outside every surface")
            return
        }
        let pickables: [Pickable] = HarmonicHelixPicking.pickables(level: rig.level, snapshot: rig.snapshot)
        let picked: (target: HelixPickTarget, point: Vec3?) = HarmonicHelixPicking.target(
            at: q, viewport: viewport, camera: camera, pickables: pickables, touchRadius: Self.touchRadius)
        #expect(picked.target == .spiral(0), "the 22-point fallback picks the spiral at \(Self.text(q))")
        #expect(picked.point != nil, "the fallback gives the centre-line point")
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, q, &clock), viewport: viewport, tick: 1)
        _ = try rig.pointer(Self.event(1, .ended, q, &clock, gap: 0.05), viewport: viewport, tick: 1)
        #expect(rig.interaction.selection == 0, "a tap 15 points off the tube selects its dial")
        #expect(rig.sent.isEmpty, "a tap sends no action")
        print("PROBE picking-fallback hh-001 \(Self.text(q)) \(picked.target)")
    }

    // MARK: T-R03G0106-010 — look around the braid (US3)

    @Test func cameraTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where Self.cameraKinds.contains(spec.kind) {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            #expect(run.result.sent.isEmpty, "\(spec.name): the camera sends no action")
            #expect(run.result.fingerprint == run.initialFingerprint, "\(spec.name): the play state is unchanged")
            if spec.kind == "doubleTapReset" {
                let moved: Int = run.plan.marks["moved"] ?? 0
                #expect(run.result.orbits[moved].isMoved, "\(spec.name): the drag moved the camera first")
                #expect(run.result.changed.last == true, "\(spec.name): the reset reports a camera change")
            }
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 7)
    }

    @Test func authoredOrbitCameraEqualsStillCamera() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let still: OrbitCamera = HelixSceneFraming.camera(rig.snapshot)
            let limits: OrbitLimits = HelixSceneFraming.orbitLimits(rig.snapshot)
            let orbit: BoundedOrbit = BoundedOrbit(limits: limits)
            let drawn: OrbitCamera = HelixSceneFraming.camera(rig.snapshot, orbit: orbit)
            #expect(drawn.target == still.target && drawn.yaw == still.yaw, "\(id): target and yaw")
            #expect(drawn.pitch == still.pitch && drawn.distance == still.distance, "\(id): pitch and distance")
            #expect(drawn.fovY == still.fovY, "\(id): field of view")
            #expect(rig.interaction.orbit == orbit && !rig.interaction.orbit.isMoved,
                    "\(id): starts at the authored view")
            let own: OrbitCamera = rig.interaction.camera
            #expect(own.target == still.target && own.yaw == still.yaw && own.pitch == still.pitch
                    && own.distance == still.distance, "\(id): the controller's camera is the authored one")
        }
    }

    // MARK: T-R03G0106-012 — play without touch (US4)

    /// Drives a keyboard (`viaFocus` false: Tab until the dial is selected) or accessibility (`select(dial:)`)
    /// transcript of the intent: k pending steps, then Return / activate, or Escape for a cancelled drag.
    static func nonTouch(_ spec: Spec, level: Level, viaFocus: Bool, stepTravel: Double) throws -> Rig {
        var rig: Rig = try Rig(level: level)
        let dial: Int = spec.dial ?? 0
        if viaFocus {
            _ = try rig.focus(dial)
        } else {
            var presses: Int = 0
            while rig.interaction.selection != dial && presses <= level.dials.count {
                _ = try rig.key(.nextDial, tick: spec.tick)
                presses += 1
            }
        }
        #expect(rig.interaction.selection == dial, "\(spec.name): the dial is selected")
        let k: Int = Int(((spec.alongPoints ?? 0) / stepTravel).rounded())
        for _ in 0..<abs(k) { _ = try rig.key(k > 0 ? .pendingUp : .pendingDown, tick: spec.tick) }
        #expect(Self.pendingMatches(rig.interaction.pending, dial: dial, steps: k), "\(spec.name): pending \(k)")
        let controls: SceneControls = rig.interaction.controls(state: rig.play.state)
        for control in controls.controls where control.id == dial {
            #expect(control.value.contains("pending"), "\(spec.name): the value reads the pending turn")
        }
        _ = try rig.key(spec.finish == "ended" ? .apply : .clearPending, tick: spec.tick)
        #expect(rig.interaction.pending == nil, "\(spec.name): nothing pending afterwards")
        return rig
    }

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where spec.parity == true {
            let touch: Run = try Self.run(spec, fixture: fixture)
            let keyboard: Rig = try Self.nonTouch(spec, level: touch.level, viaFocus: false,
                                                  stepTravel: fixture.stepTravel)
            let access: Rig = try Self.nonTouch(spec, level: touch.level, viaFocus: true,
                                                stepTravel: fixture.stepTravel)
            let touchActions: [String] = Self.describe(touch.result.sent)
            #expect(Self.describe(keyboard.sent) == touchActions, "\(spec.name): keyboard actions equal touch")
            #expect(Self.describe(access.sent) == touchActions, "\(spec.name): accessibility actions equal touch")
            #expect(keyboard.play.state.movesSpent == touch.result.moves, "\(spec.name): keyboard moves")
            #expect(access.play.state.movesSpent == touch.result.moves, "\(spec.name): accessibility moves")
            #expect(keyboard.play.state.fingerprint == touch.result.fingerprint, "\(spec.name): keyboard fingerprint")
            #expect(access.play.state.fingerprint == touch.result.fingerprint,
                    "\(spec.name): accessibility fingerprint")
            #expect(keyboard.problems.isEmpty && access.problems.isEmpty, "\(spec.name): one action per call")
            count += 1
        }
        #expect(count == 12)
    }

    @Test func commandsAndControls() throws {
        #expect(HelixKeyCommand.allCases.count == 11)
        let names: [String] = ["nextDial", "previousDial", "pendingUp", "pendingDown", "apply", "clearPending",
                               "undo", "redo", "restart", "check", "resetView"]
        for name in names { #expect(HelixKeyCommand(rawValue: name) != nil, "command \(name)") }
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let controls: [ObjectControl] = rig.interaction.controls(state: rig.play.state).controls
            #expect(controls.count == rig.level.dials.count, "\(id): one control per dial")
            for index in 0..<controls.count {
                let control: ObjectControl = controls[index]
                let steps: Int = rig.level.dials[index].steps
                #expect(control.id == index, "\(id) control \(index): id")
                #expect(control.kind == .adjustable, "\(id) control \(index): adjustable")
                #expect(control.label.contains("spiral"), "\(id) control \(index): label \(control.label)")
                #expect(control.value.hasPrefix("step ") && control.value.contains(" of \(steps)"),
                        "\(id) control \(index): value \(control.value)")
                #expect(!control.value.contains("pending"), "\(id) control \(index): nothing pending")
                #expect(control.actions == Self.controlActions, "\(id) control \(index): actions")
            }
        }
        // ⌘Z, ⇧⌘Z, ⌘R, Space and 0 on hh-001 after one keyboard turn.
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("hh-001").level)
        _ = try rig.focus(0)
        _ = try rig.key(.pendingUp, tick: 1)
        _ = try rig.key(.pendingUp, tick: 1)
        _ = try rig.key(.apply, tick: 1)
        let undo: HelixInteractionOutput = try rig.key(.undo, tick: 2)
        #expect(Self.describe(undo.actions) == ["undo 2"])
        let redo: HelixInteractionOutput = try rig.key(.redo, tick: 3)
        #expect(Self.describe(redo.actions) == ["redo 3"])
        _ = try rig.key(.pendingUp, tick: 4)
        let restart: HelixInteractionOutput = try rig.key(.restart, tick: 4)
        #expect(Self.describe(restart.actions) == ["restart 4"])
        #expect(restart.pending == nil && rig.interaction.pending == nil, "restart clears the pending turn")
        let check: HelixInteractionOutput = try rig.key(.check, tick: 5)
        #expect(Self.describe(check.actions) == ["commit 5"])
        #expect(Self.describe(rig.sent) == ["turn 0 2 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every command was accepted")
        guard let start = Self.surfacePoint("empty", index: 0, rig: rig, viewport: viewport)?.0 else {
            Issue.record("hh-001: no empty point")
            return
        }
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, start, &clock), viewport: viewport, tick: 6)
        _ = try rig.pointer(Self.event(1, .moved, start + Vec2(60, 40), &clock), viewport: viewport, tick: 6)
        _ = try rig.pointer(Self.event(1, .ended, start + Vec2(60, 40), &clock), viewport: viewport, tick: 6)
        #expect(rig.interaction.orbit.isMoved, "the drag on empty space moved the camera")
        let before: String = rig.play.state.fingerprint
        let reset: HelixInteractionOutput = try rig.key(.resetView, tick: 6)
        #expect(reset.actions.isEmpty && reset.cameraChanged, "0 resets the view and sends no action")
        #expect(!rig.interaction.orbit.isMoved, "the authored view again")
        #expect(rig.play.state.fingerprint == before, "the camera never touches the play")
    }

    // MARK: T-R03G0106-014 — clear answers to impossible moves (US5)

    /// The checks of one refusal: its reason and cue, the table's announcement (none for `text == nil`), no retry,
    /// exactly one action sent for the intent and the fingerprint unchanged.
    static func checkRefusal(_ label: String, _ rig: Rig, before: String, sentBefore: Int, reason: RejectReason,
                             cue: RejectCue, text: String?) {
        #expect(rig.refusals.count == 1, "\(label): one refusal")
        guard let refusal = rig.refusals.last else { return }
        #expect(refusal.rejection.reason == reason, "\(label): reason \(refusal.rejection.reason)")
        #expect(refusal.rejection.cue == cue, "\(label): cue \(refusal.rejection.cue)")
        let feedbackCues: [RejectCue] = cues(refusal.feedback)
        let texts: [String] = spoken(refusal.feedback)
        if cue == .none {
            #expect(feedbackCues.allSatisfy { (c: RejectCue) -> Bool in c == .none }, "\(label): no visible cue")
        } else {
            #expect(feedbackCues.contains(cue), "\(label): the feedback carries \(cue)")
        }
        if let text {
            #expect(texts == [text], "\(label): announces \(texts)")
        } else {
            #expect(texts.isEmpty, "\(label): announces nothing")
        }
        #expect(refusal.feedback.actions.isEmpty, "\(label): never retried")
        #expect(rig.sent.count == sentBefore + 1, "\(label): one action for the intent")
        #expect(rig.play.state.fingerprint == before, "\(label): the fingerprint is unchanged")
    }

    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var cases: Int = 0
        // 1. Budget exhausted: hh-081 (budget 5), five keyboard turns, then a sixth.
        do {
            var rig: Rig = try Rig(level: try Self.entry("hh-081").level)
            _ = try rig.focus(0)
            for tick in 1...rig.level.budget {
                _ = try rig.key(.pendingUp, tick: tick)
                _ = try rig.key(.apply, tick: tick)
            }
            #expect(rig.play.state.movesSpent == rig.level.budget && rig.refusals.isEmpty, "budget spent")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            _ = try rig.key(.pendingUp, tick: 9)
            _ = try rig.key(.apply, tick: 9)
            Self.checkRefusal("budgetExhausted", rig, before: before, sentBefore: sent, reason: .budgetExhausted,
                              cue: .flashBudget, text: Self.announcements[.budgetExhausted])
            cases += 1
        }
        // 2. Level ended: a drag on a solved level explains once; a late turn is refused (solved and failed texts).
        do {
            let entry: HelixCurriculumEntry = try Self.entry("hh-001")
            var rig: Rig = try Rig(level: entry.level,
                                   setup: HarmonicHelixReplay.actions(for: Self.witness(entry)))
            #expect(rig.play.state.status == .solved, "hh-001's witness solves")
            guard let start = Self.spiralStart(rig, spiral: 0, sample: 12, along: 48, across: 0, viewport: viewport)
            else {
                Issue.record("hh-001 solved: no visible spiral sample")
                return
            }
            var clock: Clock = Clock()
            var texts: [String] = []
            let path: [(PointerPhase, Vec2)] = [(.began, start.point), (.moved, start.point + start.direction * 24),
                                                (.moved, start.point + start.direction * 48),
                                                (.ended, start.point + start.direction * 48)]
            for (phase, at) in path {
                let output: HelixInteractionOutput = try rig.pointer(Self.event(1, phase, at, &clock),
                                                                     viewport: viewport, tick: 10)
                texts += Self.spoken(output)
                #expect(rig.interaction.pending == nil, "no preview on a solved level")
            }
            #expect(texts == [Self.solvedText], "the drag explains once: \(texts)")
            #expect(rig.sent.isEmpty, "the drag sends nothing")
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(.turn(dial: 0, by: 1, tick: 11))
            Self.checkRefusal("levelEnded solved", rig, before: before, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: Self.solvedText)
            let failed: Level = try Self.entry("hh-081").level
            var offset: Int = 1
            while offset < 15 {
                let steps: Int = failed.dials[0].steps
                let landing: Int = (failed.dials[0].start + offset) % steps
                if !HarmonicHelixField.judge(failed, steps: [landing]).isSolved { break }
                offset += 1
            }
            let setup: [Action] = [.turn(dial: 0, by: 1, tick: 1), .turn(dial: 0, by: -1, tick: 2),
                                   .turn(dial: 0, by: 1, tick: 3), .turn(dial: 0, by: -1, tick: 4),
                                   .turn(dial: 0, by: offset, tick: 5), .commit(tick: 6)]
            var ended: Rig = try Rig(level: failed, setup: setup)
            #expect(ended.play.state.status == .failed(.noMovesLeft), "hh-081 fails with no moves left")
            let failedBefore: String = ended.play.state.fingerprint
            _ = try ended.forge(.turn(dial: 0, by: 1, tick: 11))
            Self.checkRefusal("levelEnded failed", ended, before: failedBefore, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: Self.failedText)
            cases += 1
        }
        // 3, 4. Nothing to undo, nothing to redo (keyboard on a fresh hh-001).
        let empties: [(HelixKeyCommand, RejectReason)] = [(.undo, .nothingToUndo), (.redo, .nothingToRedo)]
        for (command, reason) in empties {
            var rig: Rig = try Rig(level: try Self.entry("hh-001").level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.key(command, tick: 1)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .none,
                              text: Self.announcements[reason])
            cases += 1
        }
        // 5. Stale tick: a keyboard turn at tick 10, then one at tick 5.
        do {
            var rig: Rig = try Rig(level: try Self.entry("hh-001").level)
            _ = try rig.focus(0)
            _ = try rig.key(.pendingUp, tick: 10)
            _ = try rig.key(.apply, tick: 10)
            #expect(rig.refusals.isEmpty && rig.play.state.movesSpent == 1, "the first turn is accepted")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            _ = try rig.key(.pendingUp, tick: 5)
            _ = try rig.key(.apply, tick: 5)
            Self.checkRefusal("staleTick", rig, before: before, sentBefore: sent, reason: .staleTick, cue: .none,
                              text: nil)
            cases += 1
        }
        // 6, 7, 8. Forged actions: a set out of range, a turn by 0, a turn of an unknown dial.
        let forged: [(Action, RejectReason)] = [(.set(dial: 0, step: 99, tick: 1), .stepOutOfRange),
                                                (.turn(dial: 0, by: 0, tick: 1), .invalidAmount),
                                                (.turn(dial: 7, by: 1, tick: 1), .unknownDial)]
        for (action, reason) in forged {
            var rig: Rig = try Rig(level: try Self.entry("hh-001").level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(action)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .shakeDial,
                              text: Self.announcements[reason])
            cases += 1
        }
        #expect(cases == 8)
    }

    // MARK: T-R03G0106-016 — replay and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.result == second.result, "\(spec.name): the same outputs twice")
            let digest: String = HarmonicHelixReplay.digest(first.level, actions: first.result.sent)
            var expected: [Action] = []
            for text in spec.expect.actions { if let action = Self.parseAction(text) { expected.append(action) } }
            #expect(digest == HarmonicHelixReplay.digest(first.level, actions: expected),
                    "\(spec.name): the replay digest of the expected actions")
            lines += "\(spec.name) \(first.result.fingerprint) \(digest)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE interaction-digest \(hex)")
        #expect(hex.count == 64)
        if Self.pinnedInteractionDigest == "RECORD" {
            Issue.record("interaction digest not pinned yet: \(hex)")
        } else {
            #expect(hex == Self.pinnedInteractionDigest, "pinned interaction digest")
        }
    }

    // MARK: R03-G17-06 T-R03G1706-019b — a command ends a sweep

    /// Drags spiral 0 by 30 points along its drag direction (one step at 24 points per step) without a lift and
    /// returns the finger's release. No visible sample, an action before the release or a count other than +1 throws,
    /// so no caller passes by accident.
    static func holdDrag(_ rig: inout Rig, viewport: Vec2, clock: inout Clock) throws -> PointerEvent {
        guard let start = spiralStart(rig, spiral: 0, sample: 10, along: 30, across: 0, viewport: viewport) else {
            throw FixtureError.missing("\(rig.level.id): no visible sample of spiral 0")
        }
        let tick: Int = rig.play.state.lastTick + 1
        var outputs: [HelixInteractionOutput] = []
        outputs.append(try rig.pointer(event(1, .began, start.point, &clock, gap: 1.0), viewport: viewport, tick: tick))
        var last: Vec2 = start.point
        for i in 1...4 {
            last = start.point + start.direction * (30 * Double(i) / 4)
            outputs.append(try rig.pointer(event(1, .moved, last, &clock), viewport: viewport, tick: tick))
        }
        for output in outputs where !output.actions.isEmpty {
            throw FixtureError.missing("\(rig.level.id): an action before the release")
        }
        guard rig.interaction.pending == HelixPendingTurn(dial: 0, steps: 1) else {
            throw FixtureError.missing("held at \(String(describing: rig.interaction.pending)), not at +1")
        }
        return event(1, .ended, last, &clock)
    }

    /// Undo while a finger holds a drag at +1: the undo is the only action, nothing stays pending, the release costs
    /// no move and the next drag acts again.
    @Test func undoDuringASweepSendsNoTurnOnRelease() throws {
        let viewport: Vec2 = Self.vec(try Self.fixture.get().viewport)
        var rig: Rig = try Rig(level: try Self.entry("hh-001").level)
        var clock: Clock = Clock()
        // One accepted turn, so the undo has something to take back.
        let first: PointerEvent = try Self.holdDrag(&rig, viewport: viewport, clock: &clock)
        _ = try rig.pointer(first, viewport: viewport, tick: 1)
        try #require(Self.describe(rig.sent) == ["turn 0 1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second drag, held at +1.
        let release: PointerEvent = try Self.holdDrag(&rig, viewport: viewport, clock: &clock)
        let undo: HelixInteractionOutput = try rig.key(.undo, tick: 2)
        #expect(Self.describe(undo.actions) == ["undo 2"], "the undo is the only action")
        #expect(rig.interaction.pending == nil, "nothing is pending after the undo")
        try #require(rig.refusals.isEmpty, "the undo was accepted")
        let after: String = rig.play.state.fingerprint
        let lifted: HelixInteractionOutput = try rig.pointer(release, viewport: viewport, tick: 3)
        #expect(lifted.actions.isEmpty, "the release after an undo sends no turn: \(Self.describe(lifted.actions))")
        #expect(rig.play.state.fingerprint == after, "the release changes nothing in the play")
        #expect(rig.interaction.pending == nil, "nothing is pending after the release")
        // The next touch turns again.
        let again: PointerEvent = try Self.holdDrag(&rig, viewport: viewport, clock: &clock)
        _ = try rig.pointer(again, viewport: viewport, tick: 3)
        #expect(Self.describe(rig.sent) == ["turn 0 1 1", "undo 2", "turn 0 1 3"],
                "the next drag acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }

    /// A turn set by key stays while a finger rests on another spiral, Return sends it exactly once and the finger's
    /// release sends nothing.
    @Test func keyboardPendingSurvivesACommandAndApplies() throws {
        let viewport: Vec2 = Self.vec(try Self.fixture.get().viewport)
        var rig: Rig = try Rig(level: try Self.entry("hh-061").level)
        var clock: Clock = Clock()
        _ = try rig.focus(0)
        _ = try rig.key(.pendingUp, tick: 1)
        _ = try rig.key(.pendingUp, tick: 1)
        _ = try rig.key(.pendingDown, tick: 1)
        let set: HelixPendingTurn = HelixPendingTurn(dial: 0, steps: 1)
        try #require(rig.interaction.pending == set, "→ → ← set +1 on dial 0")
        let rest: (point: Vec2, direction: Vec2)? = Self.spiralStart(rig, spiral: 1, sample: 14, along: 30, across: 0,
                                                                     viewport: viewport)
        let point: Vec2 = try #require(rest?.point, "a visible point of spiral 1")
        _ = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport, tick: 1)
        #expect(rig.interaction.pending == set, "a resting finger keeps the turn")
        let sent: HelixInteractionOutput = try rig.key(.apply, tick: 1)
        #expect(Self.describe(sent.actions) == ["turn 0 1 1"], "Return sends the turn set by key")
        #expect(rig.interaction.pending == nil, "nothing is pending after Return")
        let lifted: HelixInteractionOutput = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05),
                                                    viewport: viewport, tick: 2)
        #expect(lifted.actions.isEmpty, "the finger's release sends nothing")
        let empty: HelixInteractionOutput = try rig.key(.apply, tick: 2)
        #expect(empty.actions.isEmpty, "a second Return has nothing to send")
        #expect(Self.describe(rig.sent) == ["turn 0 1 1"], "exactly one turn: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }

    /// Reset view while a finger holds a drag at +1 ends the drag and keeps its count as a visible, spoken pending
    /// turn, like one set by key: the release sends nothing and Return then sends exactly one turn with that count.
    @Test func resetViewEndsTheSweepAndKeepsItsCount() throws {
        let viewport: Vec2 = Self.vec(try Self.fixture.get().viewport)
        var rig: Rig = try Rig(level: try Self.entry("hh-001").level)
        var clock: Clock = Clock()
        let release: PointerEvent = try Self.holdDrag(&rig, viewport: viewport, clock: &clock)
        let reset: HelixInteractionOutput = try rig.key(.resetView, tick: 1)
        #expect(reset.actions.isEmpty, "Reset view sends no action")
        let lifted: HelixInteractionOutput = try rig.pointer(release, viewport: viewport, tick: 1)
        #expect(lifted.actions.isEmpty, "the release sends nothing: \(Self.describe(lifted.actions))")
        #expect(rig.interaction.pending == HelixPendingTurn(dial: 0, steps: 1), "the count stays pending")
        let value: String = rig.interaction.controls(state: rig.play.state).controls.first?.value ?? ""
        #expect(value.hasSuffix(", pending +1"), "the element reads the pending turn: \(value)")
        let sent: HelixInteractionOutput = try rig.key(.apply, tick: 1)
        #expect(Self.describe(sent.actions) == ["turn 0 1 1"], "Return sends the count: \(Self.describe(sent.actions))")
        let empty: HelixInteractionOutput = try rig.key(.apply, tick: 2)
        #expect(empty.actions.isEmpty, "a second Return has nothing to send")
        #expect(Self.describe(rig.sent) == ["turn 0 1 1"], "exactly one turn: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }
}
