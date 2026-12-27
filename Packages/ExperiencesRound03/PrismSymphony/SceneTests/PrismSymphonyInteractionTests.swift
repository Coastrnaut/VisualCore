// PrismSymphonyInteractionTests — feature R03-G03-06 T-R03G0306-008, 010, 012, 013, 015, 017 and 019 (agent D)
// (FR-R03G0306-001 … 011; SC-R03G0306-001 … 006; spec US1 … US5, Edge Cases and Counterexamples; research D2 … D8;
// data-model.md; contracts/interaction.md). Host tests of the pure Prism Symphony input controller, modelled on
// RippleClockworkInteractionTests. The transcripts are defined in Fixtures/interaction-transcripts.json (schema 1,
// sorted keys): level, kind, prism (and occurrence), signed arc travel in points, sub-steps, finish, camera offsets
// and the expected actions, moves, pending count, final state fingerprint and R03-G03-02 replay digest (computed
// from the curriculum levels alone, independently of the controller).
// Pointer locations are computed, never stored: occurrence centres of `PrismSceneLayout`, part triangle centroids and
// screen scans are projected with the controller's camera into the fixed viewport, and the first candidate that an
// independent brute force (a ray against every part's triangles, nearest in depth; else the 22-point screen distance
// to the projected prism and ring triangles) names as the wanted part is used. A twist moves the finger on a screen
// circle about the projected occurrence centre c at 28 … 44 points, so its tangential travel is the fixture's arc:
// the finger turns by sense · arc ÷ ρ radians (perp(x, y) = (y, −x) is anticlockwise on the y-down screen, sense =
// sign(x̂ · (eye − centre))), in steps of at most 0.1 rad. When no circle start gives a ring twist (a projected
// extent under 22 points) or the prism is seen end-on, the finger moves along screen +x from a point near the centre.
// The harness plays the presenter: it applies every returned action to `PrismSymphonyPlay` at a tick that starts at
// 1 and grows by 1 per sent action, recompiles the snapshot when the settings change, and reports refusals with
// `rejected(_:action:state:)`.
// Checked: 12 touch transcripts (4 levels × twist forward one place, twist back two places, cancelled twist) give
// exactly their actions (a turn for one place, a set for more), one per gesture and only on release, with the
// pending count and preview before it; a 0-place twist, a system cancel, ±5,000-point twists (clamped to ±(n − 1)),
// a second finger (cancels and pinches), a viewport change mid-twist, a prism seen from behind (yaw at its limit, the
// opposite sense, the key vertex still moves with the finger), an exactly end-on prism (no ring twist, screen +x), a
// shared prism twisted at its second occurrence and a snapshot of another level; ring taps on ps-021 and ps-081 read
// the judgement and send nothing; picking of ps-021, ps-041 and ps-081 agrees on an 8 × 8 lattice with the brute
// force (`PROBE picking <level> <agree>/64`) and drags from everything but an adjustable prism never act; the ps-041
// ring-in-front-of-prism point picks the ring (counterexample 1); a point 15 points off a prism's silhouette selects
// it; camera transcripts stay within the limits and the double tap resets exactly to the compiler's camera; keyboard
// (arrows and digits) and accessibility transcripts equal the 12 touch intents; the key table and `controls(…)`;
// 9 refusals (one per `RejectReason`); every transcript replayed twice, fed to the replay digest and hashed into
// `PROBE interaction-digest <hex>` (fails while the pin is "RECORD").
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
// R03-G08-06 T-R03G0806-007 (research D8, lift M6): projection, the on-screen test, the slab test and the
// Möller–Trumbore entry are the shared `SceneTestGeometry` oracles (byte-equal bodies); the local copies are gone.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import PrismSymphonyCore
@testable import PrismSymphonyScene

@Suite struct PrismSymphonyInteractionTests {
    typealias Compiler = PrismSymphonySceneCompiler
    typealias Level = PrismSymphonyLevel
    typealias Snapshot = PrismSceneSnapshot
    typealias Action = PrismSymphonyAction
    typealias Output = PrismInteractionOutput
    typealias State = PrismSymphonyState

    /// The pinned interaction digest (T-R03G0306-019: the lead pins it after two agreeing host runs).
    static let pinnedInteractionDigest: String = "7c52574152606742d43407dddfeeec35140de1860ed71b92c6bafae31eb1344d"
    /// The shared picker's minimum touch radius, points.
    static let touchRadius: Double = 22
    /// The levels of the picking lattice.
    static let pickingLevels: [String] = ["ps-021", "ps-041", "ps-081"]
    /// The levels of the transcripts, the camera and the control checks.
    static let transcriptLevels: [String] = ["ps-001", "ps-021", "ps-041", "ps-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a gesture's start keeps from the viewport edge, points.
    static let edgeMargin: Double = 30
    /// The finger distances from the projected occurrence centre tried for a ring twist, points (all above 22).
    static let twistRadii: [Double] = [44, 40, 36, 32, 28]
    /// The finger angles tried per radius.
    static let twistAngles: Int = 48
    /// The largest finger turn per moved event of a twist, radians.
    static let twistAngleStep: Double = 0.1
    /// The radius of a prism's key vertex (`PrismSymphonySceneCompiler.prismKeyRadius`).
    static let keyRadius: Double = 0.36
    /// The named actions of every adjustable prism control.
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The fixture's transcript kinds.
    static let touchKinds: Set<String> = ["twist", "secondFinger", "viewportChange", "behind", "edgeOn", "otherLevel"]
    static let cameraKinds: Set<String> = ["cameraDrag", "pinch", "doubleTapReset"]
    static let allKinds: Set<String> = touchKinds.union(cameraKinds).union(["surfaceDrag"])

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
        let prism: Int?
        /// The occurrence (by voice order) the twist starts on; 0 when absent.
        let occurrence: Int?
        /// Signed arc travel in points: positive asks for +places (the finger follows the prism's sense).
        let arc: Double?
        /// A second, signed arc travelled after `arc` (the 0-place twist goes forward, then back).
        let returnArc: Double?
        let substeps: Int?
        let finish: String?
        let parity: Bool?
        let secondOffset: [Double]?
        let pinchScale: Double?
        let startSpan: Double?
        let viewport2: [Double]?
        let otherLevel: String?
        /// "voice", "links", "fixedPrism", "ring" or "empty".
        let surface: String?
        let surfaceIndex: Int?
        let deltaPoints: [Double]?
        let cameraDelta: [Double]?
    }

    /// What a transcript must give.
    struct Expect: Decodable, Sendable {
        /// "turn <prism> <by> <tick>", "set <prism> <index> <tick>", "undo|redo|restart|commit <tick>".
        let actions: [String]
        let moves: Int
        /// The SHA-256 state fingerprint after the transcript (computed independently of the play).
        let fingerprint: String
        /// The R03-G03-02 replay digest of the actions sent (computed independently of the play).
        let replayDigest: String
        /// The pending places just before the finishing event (0: none).
        let pending: Int?
        let cameraMoved: Bool?
        /// "yawMax", "yawMin", "pitchMax", "pitchMin", "distanceMax", "distanceMin" or "authored".
        let orbitEnd: String?
        /// The reasons of the refused actions, in order (none when absent).
        let refusals: [String]?
        /// Every feedback item of the transcript, "cue <cue> <prism|->" or "announce <text>" (unchecked when absent).
        let feedback: [String]?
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
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> PrismCurriculumEntry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The witness turns of `entry` as actions at ticks 1, 2, …, then a commit at the next tick.
    static func witnessActions(_ entry: PrismCurriculumEntry) -> [Action] {
        var actions: [Action] = []
        var tick: Int = 1
        for move in entry.turns {
            actions.append(.turn(prism: move.prism, by: move.delta, tick: tick))
            tick += 1
        }
        actions.append(.commit(tick: tick))
        return actions
    }

    // MARK: Actions and feedback as text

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
        case ("turn", 3): return .turn(prism: numbers[0], by: numbers[1], tick: numbers[2])
        case ("set", 3): return .set(prism: numbers[0], index: numbers[1], tick: numbers[2])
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
        case .turn(let prism, let by, let tick): return "turn \(prism) \(by) \(tick)"
        case .set(let prism, let index, let tick): return "set \(prism) \(index) \(tick)"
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

    /// The fixture texts of feedback items.
    static func describe(feedback: [PrismFeedback]) -> [String] {
        var texts: [String] = []
        for item in feedback {
            switch item {
            case .cue(let cue, let prism):
                let named: String = prism.map { (p: Int) -> String in String(p) } ?? "-"
                texts.append("cue \(cue.rawValue) \(named)")
            case .announce(let text):
                texts.append("announce " + text)
            }
        }
        return texts
    }

    /// The parsed expected actions of a spec (unparsable texts are reported).
    static func expectedActions(_ spec: Spec) -> [Action] {
        var actions: [Action] = []
        for text in spec.expect.actions {
            if let action = parseAction(text) { actions.append(action) } else { Issue.record("\(spec.name): \(text)") }
        }
        return actions
    }

    /// The fingerprint and moves after applying `actions` to a fresh play (independent of the controller).
    static func expectedEnd(_ level: Level, _ actions: [Action]) -> (fingerprint: String, moves: Int) {
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return (play.state.fingerprint, play.state.movesSpent)
    }

    /// The cues of feedback.
    static func cues(_ feedback: [PrismFeedback]) -> [RejectCue] {
        var result: [RejectCue] = []
        for item in feedback {
            if case .cue(let cue, _) = item { result.append(cue) }
        }
        return result
    }

    /// The prisms named by the cues of feedback.
    static func cuePrisms(_ feedback: [PrismFeedback]) -> [Int?] {
        var result: [Int?] = []
        for item in feedback {
            if case .cue(_, let prism) = item { result.append(prism) }
        }
        return result
    }

    /// The announcements of feedback.
    static func spoken(_ feedback: [PrismFeedback]) -> [String] {
        var result: [String] = []
        for item in feedback {
            if case .announce(let text) = item { result.append(text) }
        }
        return result
    }

    /// Whether `pending` matches `steps` on `prism` (0 or nil: nothing pending).
    static func pendingMatches(_ pending: PrismPendingStep?, prism: Int?, steps: Int?) -> Bool {
        let wanted: Int = steps ?? 0
        guard let pending else { return wanted == 0 }
        return pending.prism == prism && pending.steps == wanted
    }

    /// `settings` with prism `prism` moved `steps` places round its allowed list.
    static func shifted(_ settings: PrismSettings, prism: Int, steps: Int, level: Level) -> PrismSettings {
        var result: PrismSettings = settings
        let count: Int = level.prisms[prism].allowed.count
        result.indices[prism] = ((result.indices[prism] + steps) % count + count) % count
        return result
    }

    /// The pending count of an arc travel at `stepTravel`, rounded half away from zero, clamped to ±(n − 1).
    static func places(_ travel: Double, stepTravel: Double, count: Int) -> Int {
        let raw: Int = Int((travel / stepTravel).rounded(.toNearestOrAwayFromZero))
        return min(max(raw, -(count - 1)), count - 1)
    }

    /// The expected ring reading of clarification 8 at `settings`, built from the level and the judgement.
    static func reading(_ level: Level, ring: Int, settings: PrismSettings) -> String {
        let judged: PrismJudgement = PrismSymphonyField.judge(level, settings)
        let sounds: Bool = !judged.junctionRoots[ring].isEmpty
        return "Ring \(ring + 1): wants " + chord(level, ring: ring) + ", " + (sounds ? "sounding" : "silent")
    }

    /// "<kind>" plus " on <HueStep.name>" for a fixed root.
    static func chord(_ level: Level, ring: Int) -> String {
        let junction: ChordJunction = level.junctions[ring]
        var text: String = junction.kind.rawValue
        if let root = junction.root { text += " on " + HueStep(wrapping: root).name }
        return text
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

    /// The sign (−1, 0, +1) of the screen turn from `a` to `b` about the origin (z of the 2-D cross product).
    static func turnSign(_ a: Vec2, _ b: Vec2) -> Double {
        let z: Double = a.x * b.y - a.y * b.x
        return z > 0 ? 1 : (z < 0 ? -1 : 0)
    }

    /// `v` turned by `angle` radians so that a positive angle starts along perp(v) = (v.y, −v.x), anticlockwise on
    /// the y-down screen.
    static func rotate(_ v: Vec2, _ angle: Double) -> Vec2 {
        let c: Double = cos(angle)
        let s: Double = sin(angle)
        return Vec2(v.x * c + v.y * s, -v.x * s + v.y * c)
    }

    /// The target the brute force expects for a pick id (data-model.md §PrismPickTarget, written independently).
    static func target(of id: Int, level: Level) -> PrismPickTarget {
        if id < 100 {
            guard id < level.prisms.count else { return .empty }
            return level.prisms[id].allowed.count >= 2 ? .prism(id) : .fixedPrism(id)
        }
        if id < 200 { return id - 100 < level.junctions.count ? .ring(id - 100) : .empty }
        if id < 300 { return .blocker(.voice, id - 200) }
        return .blocker(.links, 0)
    }

    /// The pick id of a scene part: prism p → p, ring j → 100 + j, voice v → 200 + v, links → 300.
    static func pickID(_ part: PrismScenePart) -> Int {
        switch part.kind {
        case .prism: return part.index
        case .ring: return 100 + part.index
        case .voice: return 200 + part.index
        case .links: return 300
        }
    }

    // MARK: Prism geometry (research D3, written independently)

    /// The world occurrence centres of prism `prism`, by voice order (one per voice whose path holds it).
    static func occurrenceCentres(_ level: Level, prism: Int) -> [Vec3] {
        let layout: PrismSceneLayout = PrismSceneLayout(level: level)
        var found: [Vec3] = []
        for voice in 0..<level.voices.count {
            if let k = level.voices[voice].path.firstIndex(of: prism) { found.append(layout.centres[voice][k]) }
        }
        return found
    }

    /// The prism's sense seen from `camera`: sign(x̂ · (eye − centre)).
    static func sense(centre: Vec3, camera: OrbitCamera) -> Double {
        let d: Double = camera.eye.x - centre.x
        return d > 0 ? 1 : (d < 0 ? -1 : 0)
    }

    /// The world key vertex of an occurrence at setting index `index`: the polygon's vertex m = 0 at angle
    /// 2π · index ÷ max(3, n) in the (y, z) plane through the centre, radius 0.36.
    static func keyVertex(_ level: Level, prism: Int, centre: Vec3, index: Int) -> Vec3 {
        let sides: Int = max(3, level.prisms[prism].allowed.count)
        let angle: Double = 2 * Double.pi * Double(index) / Double(sides)
        return centre + Vec3(0, keyRadius * cos(angle), keyRadius * sin(angle))
    }

    // MARK: Brute-force depth picking (independent of ScenePicker)

    /// Up to 32 consecutive triangles of a part with their bounding box.
    struct Chunk {
        let low: Vec3
        let high: Vec3
        /// The first corner index (into the part's indices) and one past the last.
        let begin: Int
        let end: Int
    }

    /// One part of the brute force: its pick id, triangles and chunk boxes.
    struct Part {
        let id: Int
        let positions: [Vec3]
        let indices: [UInt32]
        let chunks: [Chunk]
    }

    /// Every part of a snapshot in ascending id order.
    struct Geometry {
        let parts: [Part]

        init(snapshot: Snapshot) {
            var parts: [Part] = []
            for part in snapshot.parts {
                let mesh: Mesh = part.mesh
                var chunks: [Chunk] = []
                var corner: Int = 0
                while corner + 2 < mesh.indices.count {
                    let end: Int = min(mesh.indices.count - mesh.indices.count % 3, corner + 96)
                    var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
                    var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
                    for k in corner..<end {
                        let p: Vec3 = mesh.positions[Int(mesh.indices[k])]
                        low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                        high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
                    }
                    let pad: Vec3 = Vec3(1e-6, 1e-6, 1e-6)
                    chunks.append(Chunk(low: low - pad, high: high + pad, begin: corner, end: end))
                    corner = end
                }
                parts.append(Part(id: PrismSymphonyInteractionTests.pickID(part), positions: mesh.positions,
                                  indices: mesh.indices, chunks: chunks))
            }
            parts.sort { (a: Part, b: Part) -> Bool in a.id < b.id }
            self.parts = parts
        }

        /// The part with pick id `id`, or nil.
        func part(_ id: Int) -> Part? {
            for part in parts where part.id == id { return part }
            return nil
        }
    }

    /// The brute-force answer: the target, whether it was a surface hit, and the fallback's screen distance.
    struct BruteHit: Equatable {
        let target: PrismPickTarget
        let geometric: Bool
        let screen: Double
    }

    /// The nearest entry of the ray (unit `d`) into `part`, or nil.
    static func partEntry(_ o: Vec3, _ d: Vec3, _ part: Part) -> Double? {
        var best: Double? = nil
        for chunk in part.chunks where SceneTestGeometry.rayHitsBox(o, d, chunk.low, chunk.high) {
            var k: Int = chunk.begin
            while k + 2 < chunk.end {
                let a: Vec3 = part.positions[Int(part.indices[k])]
                let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                k += 3
                if let t = SceneTestGeometry.triangleEntry(o, d, a, b, c), best == nil || t < best! { best = t }
            }
        }
        return best
    }

    /// The screen distance from `p` to segment a–b.
    static func segmentDistance(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> Double {
        let span: Vec2 = b - a
        let length2: Double = span.dot(span)
        let u: Double = length2 > 0 ? min(1, max(0, (p - a).dot(span) / length2)) : 0
        return (p - (a + span * u)).length
    }

    /// The screen distance from `touch` to the projected triangles of `part` (triangles with a vertex behind the
    /// camera skipped; 0 inside a triangle), or nil when no triangle projects.
    static func screenDistance(_ touch: Vec2, part: Part, viewProjection vp: Mat4, viewport: Vec2) -> Double? {
        var projected: [Vec2?] = []
        projected.reserveCapacity(part.positions.count)
        for position in part.positions {
            projected.append(ScreenProjection.project(position, viewProjection: vp, viewport: viewport)?.point)
        }
        var best: Double? = nil
        var k: Int = 0
        while k + 2 < part.indices.count {
            let ia: Int = Int(part.indices[k])
            let ib: Int = Int(part.indices[k + 1])
            let ic: Int = Int(part.indices[k + 2])
            k += 3
            guard let a = projected[ia], let b = projected[ib], let c = projected[ic] else { continue }
            let area: Double = (b - a).cross(c - a)
            var distance: Double = min(segmentDistance(touch, a, b), segmentDistance(touch, b, c),
                                       segmentDistance(touch, c, a))
            if area != 0 {
                let wa: Double = (b - touch).cross(c - touch) / area
                let wb: Double = (c - touch).cross(a - touch) / area
                if wa >= 0, wb >= 0, 1 - wa - wb >= 0 { distance = 0 }
            }
            if best == nil || distance < best! { best = distance }
        }
        return best
    }

    /// The brute-force pick at `touch`: the nearest triangle along the ray among all parts (ties within
    /// 1e-9 · max(1, d): the lower id); without a surface hit, the prism or ring part whose projected triangles come
    /// nearest within 22 points (ties: the lower id); else empty.
    static func bruteForce(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry,
                           level: Level) -> BruteHit {
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        guard let inverse = vp.inverse,
              let ray = ScreenProjection.ray(through: touch, viewport: viewport, inverseViewProjection: inverse) else {
            return BruteHit(target: .empty, geometric: false, screen: 0)
        }
        let o: Vec3 = ray.origin
        let d: Vec3 = ray.direction.normalized
        var best: (id: Int, t: Double)? = nil
        for part in geometry.parts {
            guard let t = partEntry(o, d, part) else { continue }
            if let current = best {
                let tolerance: Double = 1e-9 * max(1, max(t, current.t))
                if t < current.t - tolerance { best = (part.id, t) }
            } else {
                best = (part.id, t)
            }
        }
        if let hit = best { return BruteHit(target: target(of: hit.id, level: level), geometric: true, screen: 0) }
        var fallback: (id: Int, screen: Double)? = nil
        for part in geometry.parts where part.id < 200 {
            guard let distance = screenDistance(touch, part: part, viewProjection: vp, viewport: viewport),
                  distance <= touchRadius else { continue }
            if let current = fallback {
                let tolerance: Double = 1e-9 * max(1, max(distance, current.screen))
                if distance < current.screen - tolerance { fallback = (part.id, distance) }
            } else {
                fallback = (part.id, distance)
            }
        }
        if let winner = fallback {
            return BruteHit(target: target(of: winner.id, level: level), geometric: false, screen: winner.screen)
        }
        return BruteHit(target: .empty, geometric: false, screen: 0)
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

    /// A refusal the play gave and the controller's feedback for it.
    struct Refusal {
        let rejection: ActionRejected
        let action: Action
        let feedback: [PrismFeedback]
    }

    /// The snapshot and state of another level, for `Step.foreign`.
    struct Foreign {
        let snapshot: Snapshot
        let state: State
    }

    /// The presenter's side: the play, the scene cache and the controller; every returned action is applied at the
    /// rig's tick (1, then one more per sent action) and every refusal reported back with `rejected(_:action:state:)`.
    struct Rig {
        let level: Level
        var play: PrismSymphonyPlay
        var cache: PrismSceneCache
        var snapshot: Snapshot
        var interaction: PrismSymphonyInteraction
        /// The tick of the next action.
        var tick: Int
        /// Every output in order.
        var outputs: [Output] = []
        /// Every feedback item in order, refusal feedback included.
        var feedback: [PrismFeedback] = []
        /// Every action sent to the play (accepted or refused).
        var sent: [Action] = []
        /// The refusals and their feedback.
        var refusals: [Refusal] = []
        /// Contract breaches seen (more than one action per call).
        var problems: [String] = []
        /// The snapshot and state of another level.
        var foreign: Foreign? = nil

        /// A rig at the level's start after `setup` (applied to the play only), with the controller built on the
        /// resulting snapshot at tier 0.
        init(level: Level, setup: [Action] = []) throws {
            self.level = level
            var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
            for action in setup {
                if case .failure(let rejection) = play.apply(action) {
                    throw FixtureError.missing("setup \(action) refused: \(rejection.reason)")
                }
            }
            var cache: PrismSceneCache = PrismSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(settings: play.state.settings, tier: 0)
            self.play = play
            self.cache = cache
            self.snapshot = snapshot
            self.interaction = PrismSymphonyInteraction(level: level, snapshot: snapshot)
            self.tick = play.state.lastTick + 1
        }

        mutating func pointer(_ event: PointerEvent, viewport: Vec2) throws -> Output {
            let output: Output = interaction.handle(event, viewport: viewport, snapshot: snapshot, state: play.state,
                                                    tick: tick)
            try settle(output)
            return output
        }

        mutating func key(_ command: PrismKeyCommand) throws -> Output {
            let output: Output = interaction.command(command, state: play.state, tick: tick)
            try settle(output)
            return output
        }

        mutating func focus(_ prism: Int?) throws -> Output {
            let output: Output = interaction.select(prism: prism, state: play.state)
            try settle(output)
            return output
        }

        mutating func access(_ action: ControlAction, _ id: Int) throws -> Output {
            let output: Output = interaction.accessibility(action, control: id, state: play.state, tick: tick)
            try settle(output)
            return output
        }

        mutating func perform(_ step: Step) throws -> Output {
            switch step {
            case .pointer(let event, let viewport):
                return try pointer(event, viewport: viewport)
            case .foreign(let event, let viewport):
                guard let foreign else { throw FixtureError.missing("no foreign snapshot") }
                let output: Output = interaction.handle(event, viewport: viewport, snapshot: foreign.snapshot,
                                                        state: foreign.state, tick: tick)
                try settle(output)
                return output
            case .systemCancel:
                let output: Output = interaction.cancel()
                try settle(output)
                return output
            case .focus(let prism):
                return try focus(prism)
            case .key(let command):
                return try key(command)
            case .access(let action, let id):
                return try access(action, id)
            }
        }

        /// Sends an action no input produced (a forged or late action) as the presenter would; returns the refusal
        /// feedback, or nil when the play accepted it.
        mutating func forge(_ action: Action) throws -> [PrismFeedback]? {
            sent.append(action)
            tick += 1
            return try apply(action)
        }

        /// Records `output` and applies its actions.
        mutating func settle(_ output: Output) throws {
            outputs.append(output)
            feedback += output.feedback
            if output.actions.count > 1 { problems.append("\(output.actions.count) actions in one output") }
            for action in output.actions {
                sent.append(action)
                tick += 1
                _ = try apply(action)
            }
        }

        /// Applies `action`; changed settings recompile the snapshot, a refusal is reported back.
        private mutating func apply(_ action: Action) throws -> [PrismFeedback]? {
            switch play.apply(action) {
            case .success(let state):
                if state.settings != snapshot.settings {
                    snapshot = try cache.snapshot(settings: state.settings, tier: 0)
                }
                return nil
            case .failure(let rejection):
                let answer: [PrismFeedback] = interaction.rejected(rejection.reason, action: action, state: play.state)
                refusals.append(Refusal(rejection: rejection, action: action, feedback: answer))
                feedback += answer
                return answer
            }
        }
    }

    /// One input of a transcript.
    enum Step {
        case pointer(PointerEvent, Vec2)
        case foreign(PointerEvent, Vec2)
        case systemCancel
        case focus(Int?)
        case key(PrismKeyCommand)
        case access(ControlAction, Int)
    }

    /// The screen geometry of a twist: the projected occurrence centre, the independent sense, the camera at
    /// touch-down, the finger's first and last points and whether it is a ring twist (false: screen +x travel).
    struct TwistGeometry {
        let centre: Vec2
        let world: Vec3
        let sense: Double
        let camera: OrbitCamera
        let start: Vec2
        var end: Vec2
        let ring: Bool
    }

    /// A transcript's inputs, its marked step indices and the part its first touch must pick.
    struct Plan {
        var steps: [Step] = []
        var marks: [String: Int] = [:]
        var start: Vec2? = nil
        var startTarget: PrismPickTarget? = nil
        var startCamera: OrbitCamera? = nil
        var twist: TwistGeometry? = nil
        var foreign: Foreign? = nil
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

    /// The finger points of a twist from `start` about `centre`: `arcs` travelled one after the other, each turning
    /// the finger by sense · arc ÷ ρ radians in moves of at most `twistAngleStep` (at least `substeps` per arc).
    static func twistPath(start: Vec2, centre: Vec2, sense: Double, arcs: [Double], substeps: Int) -> [Vec2] {
        let offset: Vec2 = start - centre
        let rho: Double = offset.length
        var points: [Vec2] = []
        var angle: Double = 0
        for arc in arcs where arc != 0 {
            let total: Double = sense * arc / rho
            let count: Int = max(substeps, Int((abs(total) / twistAngleStep).rounded(.up)))
            let begin: Double = angle
            for i in 1...count {
                angle = begin + total * Double(i) / Double(count)
                points.append(centre + rotate(offset, angle))
            }
        }
        return points
    }

    /// The finger points of a screen +x twist: the arcs as x offsets in `substeps` moves each.
    static func linePath(start: Vec2, arcs: [Double], substeps: Int) -> [Vec2] {
        var points: [Vec2] = []
        var x: Double = 0
        for arc in arcs where arc != 0 {
            let begin: Double = x
            for i in 1...substeps {
                x = begin + arc * Double(i) / Double(substeps)
                points.append(start + Vec2(x, 0))
            }
        }
        return points
    }

    /// A ring-twist start for prism `prism` at occurrence `occurrence`: the first point on a screen circle (radius
    /// 44 … 28 points, 48 angles) about the projected occurrence centre whose whole circle fits the viewport, that the
    /// brute force names as the prism, and at which the controller's pick and `PrismSymphonyPicking.twist` give a
    /// ring twist with the independent centre and sense; nil when none qualifies.
    static func ringStart(_ rig: Rig, prism: Int, occurrence: Int, camera: OrbitCamera,
                          viewport: Vec2) -> TwistGeometry? {
        let centres: [Vec3] = occurrenceCentres(rig.level, prism: prism)
        guard occurrence < centres.count, let c = SceneTestGeometry.screen(centres[occurrence], camera, viewport)
              else { return nil }
        let s: Double = sense(centre: centres[occurrence], camera: camera)
        guard s != 0 else { return nil }
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let pickables: [Pickable] = PrismSymphonyPicking.pickables(rig.snapshot)
        let wanted: PrismPickTarget = target(of: prism, level: rig.level)
        for rho in twistRadii {
            let box: Bool = c.x - rho >= 2 && c.x + rho <= viewport.x - 2 && c.y - rho >= 2
                && c.y + rho <= viewport.y - 2
            guard box else { continue }
            for j in 0..<twistAngles {
                let angle: Double = 2 * Double.pi * Double(j) / Double(twistAngles)
                let start: Vec2 = c + Vec2(rho * cos(angle), rho * sin(angle))
                guard SceneTestGeometry.inside(start, viewport, margin: edgeMargin) else { continue }
                let hit: BruteHit = bruteForce(start, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                guard hit.target == wanted else { continue }
                let picked: (target: PrismPickTarget, point: Vec3?) = PrismSymphonyPicking.target(
                    at: start, viewport: viewport, camera: camera, pickables: pickables, level: rig.level,
                    touchRadius: touchRadius)
                guard picked.target == wanted, let point = picked.point,
                      let ring = PrismSymphonyPicking.twist(prism: prism, near: point, level: rig.level,
                                                            viewport: viewport, camera: camera,
                                                            minimumExtent: touchRadius) else { continue }
                guard (ring.centre - c).length <= 1e-6 * (1 + c.length), ring.sense == s else { continue }
                return TwistGeometry(centre: c, world: centres[occurrence], sense: s, camera: camera, start: start,
                                     end: start, ring: true)
            }
        }
        return nil
    }

    /// A screen +x start for prism `prism` at occurrence `occurrence`: the first point within 21 points of the
    /// projected occurrence centre (vertical offsets first) that the brute force names as the prism by a surface hit.
    static func lineStart(_ rig: Rig, prism: Int, occurrence: Int, camera: OrbitCamera,
                          viewport: Vec2) -> TwistGeometry? {
        let centres: [Vec3] = occurrenceCentres(rig.level, prism: prism)
        guard occurrence < centres.count, let c = SceneTestGeometry.screen(centres[occurrence], camera, viewport)
              else { return nil }
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let wanted: PrismPickTarget = target(of: prism, level: rig.level)
        let directions: [Vec2] = [Vec2(0, -1), Vec2(0, 1), Vec2(-1, 0), Vec2(1, 0)]
        for step in 0..<8 {
            for direction in directions {
                let start: Vec2 = c + direction * (3 * Double(step))
                guard SceneTestGeometry.inside(start, viewport, margin: edgeMargin) else { continue }
                let hit: BruteHit = bruteForce(start, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                guard hit.target == wanted, hit.geometric else { continue }
                return TwistGeometry(centre: c, world: centres[occurrence], sense: sense(centre: centres[occurrence],
                                     camera: camera), camera: camera, start: start, end: start, ring: false)
            }
        }
        return nil
    }

    /// The first point of a coarse scan of the viewport that the brute force names empty.
    static func emptyPoint(_ rig: Rig, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        for row in 0..<20 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + 25 * Double(column), 40 + 38 * Double(row))
                guard SceneTestGeometry.inside(p, viewport, margin: 20) else { continue }
                let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                if hit.target == .empty { return p }
            }
        }
        return nil
    }

    /// A screen point that the brute force names as `wanted` by a surface hit: the projected centroids of the part
    /// with pick id `id` (every `stride`-th triangle), first within the edge margin.
    static func partPoint(_ rig: Rig, id: Int, wanted: PrismPickTarget, camera: OrbitCamera,
                          viewport: Vec2) -> Vec2? {
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        guard let part = geometry.part(id) else { return nil }
        let triangles: Int = part.indices.count / 3
        // A sparse pass first (every `stride`-th triangle), then every triangle: a ring mostly hidden behind the
        // glass may show only a few triangles (ps-081 ring 2).
        let sparse: Int = max(1, triangles / 160)
        for stride in sparse > 1 ? [sparse, 1] : [1] {
            var t: Int = 0
            while t < triangles {
                let k: Int = 3 * t
                t += stride
                let a: Vec3 = part.positions[Int(part.indices[k])]
                let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                let centroid: Vec3 = (a + b + c) / 3
                guard let p = SceneTestGeometry.screen(centroid, camera, viewport),
                      SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else { continue }
                let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                if hit.geometric && hit.target == wanted { return p }
            }
        }
        return nil
    }

    /// A two-finger pinch from an empty point that narrows the finger span from 200 to 40 points (zooming out).
    static func pinchOut(_ rig: inout Rig, viewport: Vec2, clock: inout Clock) throws {
        guard let start = emptyPoint(rig, camera: rig.interaction.camera, viewport: viewport) else {
            Issue.record("no empty point to pinch from")
            return
        }
        _ = clock.next(1.0)
        _ = try rig.pointer(event(1, .began, start, &clock), viewport: viewport)
        _ = try rig.pointer(event(2, .began, start + Vec2(0, 200), &clock), viewport: viewport)
        for i in 1...8 {
            let at: Vec2 = start + Vec2(0, 200 - 160 * Double(i) / 8)
            _ = try rig.pointer(event(2, .moved, at, &clock), viewport: viewport)
        }
        _ = try rig.pointer(event(2, .ended, start + Vec2(0, 40), &clock), viewport: viewport)
        _ = try rig.pointer(event(1, .ended, start, &clock), viewport: viewport)
    }

    /// The screen point and target of a surface drag's start ("voice", "links", "fixedPrism", "ring", "empty").
    static func surfacePoint(_ surface: String, index: Int, rig: Rig, camera: OrbitCamera,
                             viewport: Vec2) -> (Vec2, PrismPickTarget)? {
        let id: Int
        let wanted: PrismPickTarget
        switch surface {
        case "voice":
            id = 200 + index
            wanted = .blocker(.voice, index)
        case "links":
            id = 300
            wanted = .blocker(.links, 0)
        case "fixedPrism":
            id = index
            wanted = .fixedPrism(index)
        case "ring":
            id = 100 + index
            wanted = .ring(index)
        case "prism":
            id = index
            wanted = .prism(index)
        default:
            guard let p = emptyPoint(rig, camera: camera, viewport: viewport) else { return nil }
            return (p, .empty)
        }
        guard let p = partPoint(rig, id: id, wanted: wanted, camera: camera, viewport: viewport) else { return nil }
        return (p, wanted)
    }

    /// The camera drag steps of `delta` from an empty point in `substeps` moved events, ended at the last point.
    static func cameraDragSteps(_ rig: Rig, delta: Vec2, viewport: Vec2, substeps: Int,
                                clock: inout Clock) -> [Step]? {
        guard let start = emptyPoint(rig, camera: rig.interaction.camera, viewport: viewport) else { return nil }
        var steps: [Step] = [.pointer(event(1, .began, start, &clock), viewport)]
        for i in 1...max(1, substeps) {
            let f: Double = Double(i) / Double(max(1, substeps))
            steps.append(.pointer(event(1, .moved, start + delta * f, &clock), viewport))
        }
        steps.append(.pointer(event(1, .ended, start + delta, &clock), viewport))
        return steps
    }

    /// x̂ · (eye − centre) for an orbit camera at `yaw` with the authored pitch and distance.
    static func endOnValue(_ limits: OrbitLimits, _ centre: Vec3, yaw: Double) -> Double {
        let camera: OrbitCamera = OrbitCamera(target: limits.target, distance: limits.authoredDistance, yaw: yaw,
                                              pitch: limits.authoredPitch, fovY: limits.fovY)
        return camera.eye.x - centre.x
    }

    /// The yaw within the orbit limits at which an occurrence centre is seen exactly end-on from the authored pitch
    /// and distance (x̂ · (eye − centre) = 0), by bisection; nil when no sign change lies within the limits.
    static func endOnYaw(_ limits: OrbitLimits, centre: Vec3) -> Double? {
        let authored: Double = limits.authoredYaw
        let ranges: [(Double, Double)] = [(max(authored - Double.pi, limits.yaw.lowerBound), authored),
                                          (authored, min(authored + Double.pi, limits.yaw.upperBound))]
        for range in ranges {
            var low: Double = range.0
            var high: Double = range.1
            let fLow: Double = endOnValue(limits, centre, yaw: low)
            let fHigh: Double = endOnValue(limits, centre, yaw: high)
            guard fLow * fHigh < 0 else { continue }
            for _ in 0..<200 {
                let mid: Double = 0.5 * (low + high)
                if (endOnValue(limits, centre, yaw: mid) > 0) == (fLow > 0) { low = mid } else { high = mid }
            }
            return 0.5 * (low + high)
        }
        return nil
    }

    /// The twist inputs of a twist-like spec (camera move first for "behind" and "edgeOn").
    static func makeTwist(_ spec: Spec, rig: Rig, fixture: Fixture, plan: inout Plan, clock: inout Clock) throws {
        let viewport: Vec2 = vec(fixture.viewport)
        let substeps: Int = max(1, spec.substeps ?? 8)
        guard let prism = spec.prism else { throw FixtureError.missing("\(spec.name): prism") }
        let occurrence: Int = spec.occurrence ?? 0
        let arcs: [Double] = [spec.arc ?? 0, spec.returnArc ?? 0]
        var probe: Rig = rig
        if spec.kind == "behind" || spec.kind == "edgeOn" {
            let delta: Vec2
            if spec.kind == "behind" {
                delta = vec(spec.cameraDelta ?? [2000, 0])
            } else {
                let centres: [Vec3] = occurrenceCentres(rig.level, prism: prism)
                let limits: OrbitLimits = rig.interaction.orbit.limits
                guard occurrence < centres.count, let yaw = endOnYaw(limits, centre: centres[occurrence]) else {
                    throw FixtureError.missing("\(spec.name): no end-on yaw within the limits")
                }
                delta = Vec2((yaw - limits.authoredYaw) / CameraGestureMap.defaultRadiansPerPoint, 0)
            }
            let count: Int = spec.kind == "behind" ? 20 : 1
            guard let drag = cameraDragSteps(rig, delta: delta, viewport: viewport, substeps: count,
                                             clock: &clock) else {
                throw FixtureError.missing("\(spec.name): no empty point for the camera drag")
            }
            for step in drag {
                plan.steps.append(step)
                _ = try probe.perform(step)
            }
            plan.marks["camera"] = plan.steps.count - 1
            _ = clock.next(1.0)
        }
        let camera: OrbitCamera = probe.interaction.camera
        plan.startCamera = camera
        var geometry: TwistGeometry? = nil
        if spec.kind != "edgeOn" {
            geometry = ringStart(probe, prism: prism, occurrence: occurrence, camera: camera, viewport: viewport)
        }
        if geometry == nil {
            geometry = lineStart(probe, prism: prism, occurrence: occurrence, camera: camera, viewport: viewport)
        }
        guard var twist = geometry else {
            throw FixtureError.missing("\(spec.name): no visible, unoccluded point of prism \(prism)")
        }
        let path: [Vec2] = twist.ring
            ? twistPath(start: twist.start, centre: twist.centre, sense: twist.sense, arcs: arcs, substeps: substeps)
            : linePath(start: twist.start, arcs: arcs, substeps: substeps)
        twist.end = path.last ?? twist.start
        plan.twist = twist
        plan.start = twist.start
        plan.startTarget = target(of: prism, level: rig.level)
        print("PROBE interaction-mode \(spec.name) \(twist.ring ? "ring" : "screenX") \(text(twist.start))")
        let late: Vec2 = spec.kind == "viewportChange" ? vec(spec.viewport2 ?? fixture.viewport) : viewport
        plan.steps.append(.pointer(event(1, .began, twist.start, &clock), viewport))
        for i in 0..<path.count {
            let size: Vec2 = 2 * (i + 1) > path.count ? late : viewport
            plan.steps.append(.pointer(event(1, .moved, path[i], &clock), size))
        }
        let last: Vec2 = path.last ?? twist.start
        if spec.kind == "secondFinger" {
            let offset: Vec2 = vec(spec.secondOffset ?? [0, 120])
            let scale: Double = spec.pinchScale ?? 0.5
            plan.marks["second"] = plan.steps.count
            plan.steps.append(.pointer(event(2, .began, last + offset, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(2, .moved, last + offset * (1 + (scale - 1) * f), &clock),
                                           viewport))
            }
            plan.steps.append(.pointer(event(2, .ended, last + offset * scale, &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, last, &clock), viewport))
            return
        }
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

    /// The inputs of a fixture transcript on `rig`.
    static func makePlan(_ spec: Spec, rig: Rig, fixture: Fixture) throws -> Plan {
        let viewport: Vec2 = vec(fixture.viewport)
        let substeps: Int = max(1, spec.substeps ?? 4)
        var clock: Clock = Clock()
        var plan: Plan = Plan()
        let camera: OrbitCamera = rig.interaction.camera
        switch spec.kind {
        case "twist", "viewportChange", "secondFinger", "behind", "edgeOn":
            try makeTwist(spec, rig: rig, fixture: fixture, plan: &plan, clock: &clock)
        case "surfaceDrag", "cameraDrag":
            guard let found = surfacePoint(spec.surface ?? "empty", index: spec.surfaceIndex ?? 0, rig: rig,
                                           camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no screen point on the \(spec.surface ?? "empty") part")
            }
            plan.start = found.0
            plan.startTarget = found.1
            plan.startCamera = camera
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, found.0 + delta * f, &clock), viewport))
            }
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0 + delta, &clock), viewport))
        case "pinch":
            guard let start = emptyPoint(rig, camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = start
            plan.startTarget = .empty
            plan.startCamera = camera
            let span: Double = spec.startSpan ?? 100
            let scale: Double = spec.pinchScale ?? 1
            plan.steps.append(.pointer(event(1, .began, start, &clock), viewport))
            plan.steps.append(.pointer(event(2, .began, start + Vec2(0, span), &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                let at: Vec2 = start + Vec2(0, span * (1 + (scale - 1) * f))
                plan.steps.append(.pointer(event(2, .moved, at, &clock), viewport))
            }
            plan.steps.append(.pointer(event(2, .ended, start + Vec2(0, span * scale), &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, start, &clock), viewport))
        case "doubleTapReset":
            guard let start = emptyPoint(rig, camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = start
            plan.startTarget = .empty
            plan.startCamera = camera
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, start, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, start + delta * f, &clock), viewport))
            }
            plan.steps.append(.pointer(event(1, .ended, start + delta, &clock), viewport))
            plan.marks["moved"] = plan.steps.count - 1
            plan.steps.append(.pointer(event(1, .began, start, &clock, gap: 1.0), viewport))
            plan.steps.append(.pointer(event(1, .ended, start, &clock, gap: 0.05), viewport))
            plan.steps.append(.pointer(event(1, .began, start, &clock, gap: 0.08), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, start, &clock, gap: 0.05), viewport))
        case "otherLevel":
            guard let otherID = spec.otherLevel else { throw FixtureError.missing("\(spec.name): otherLevel") }
            let other: Rig = try Rig(level: try entry(otherID).level)
            guard let found = emptyPoint(other, camera: other.interaction.camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point in \(otherID)")
            }
            plan.foreign = Foreign(snapshot: other.snapshot, state: other.play.state)
            plan.steps.append(.focus(spec.prism ?? 0))
            plan.steps.append(.key(.pendingUp))
            plan.marks["foreign"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .began, found, &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .ended, found, &clock), viewport))
        default:
            throw FixtureError.missing("\(spec.name): unknown kind \(spec.kind)")
        }
        return plan
    }

    /// What a transcript run gave, per step and at its end. Equal inputs must give equal results.
    struct RunResult: Equatable {
        var outputs: [Output] = []
        var actionCounts: [Int] = []
        var pendings: [PrismPendingStep?] = []
        var selections: [PrismSelection?] = []
        var orbits: [BoundedOrbit] = []
        var changed: [Bool] = []
        var previews: [PrismSettings] = []
        var states: [PrismSettings] = []
        var sent: [Action] = []
        var feedback: [String] = []
        var refusals: [String] = []
        var fingerprint: String = ""
        var moves: Int = 0
        var problems: [String] = []
    }

    /// A run with its plan, level and the limits and settings of its first snapshot.
    struct Run {
        let level: Level
        let plan: Plan
        let limits: OrbitLimits
        let initialFingerprint: String
        let initialSettings: PrismSettings
        let finalCamera: OrbitCamera
        let authoredCamera: OrbitCamera
        let result: RunResult
    }

    /// Plays a fixture transcript on a fresh rig.
    static func run(_ spec: Spec, fixture: Fixture) throws -> Run {
        let level: Level = try entry(spec.level).level
        var rig: Rig = try Rig(level: level)
        rig.tick = spec.tick
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: rig.snapshot.boundsCentre,
                                                            radius: rig.snapshot.boundsRadius)
        let initial: String = rig.play.state.fingerprint
        let settings: PrismSettings = rig.play.state.settings
        let authored: OrbitCamera = Compiler.camera(rig.snapshot)
        let plan: Plan = try makePlan(spec, rig: rig, fixture: fixture)
        rig.foreign = plan.foreign
        var result: RunResult = RunResult()
        for step in plan.steps {
            let output: Output = try rig.perform(step)
            result.actionCounts.append(output.actions.count)
            result.pendings.append(rig.interaction.pending)
            result.selections.append(rig.interaction.selection)
            result.orbits.append(rig.interaction.orbit)
            result.changed.append(output.cameraChanged)
            result.previews.append(rig.interaction.previewSettings(rig.play.state))
            result.states.append(rig.play.state.settings)
        }
        result.outputs = rig.outputs
        result.sent = rig.sent
        result.feedback = describe(feedback: rig.feedback)
        for refusal in rig.refusals { result.refusals.append(refusal.rejection.reason.rawValue) }
        result.fingerprint = rig.play.state.fingerprint
        result.moves = rig.play.state.movesSpent
        result.problems = rig.problems
        return Run(level: level, plan: plan, limits: limits, initialFingerprint: initial, initialSettings: settings,
                   finalCamera: rig.interaction.camera, authoredCamera: authored, result: result)
    }

    /// The checks every transcript shares: actions, fingerprint (fixture and fresh play), moves, refusals, feedback,
    /// one action per call and only on the finishing step, nothing pending at the end, the orbit inside its limits at
    /// every step, and the camera expectations.
    static func checkCommon(_ spec: Spec, _ run: Run) {
        let label: String = spec.name
        let result: RunResult = run.result
        let expected: [Action] = expectedActions(spec)
        #expect(describe(result.sent) == spec.expect.actions, "\(label): the actions sent \(describe(result.sent))")
        let end: (fingerprint: String, moves: Int) = expectedEnd(run.level, expected)
        #expect(result.fingerprint == end.fingerprint, "\(label): the final fingerprint")
        #expect(result.fingerprint == spec.expect.fingerprint, "\(label): the fixture's fingerprint")
        #expect(result.moves == spec.expect.moves && end.moves == spec.expect.moves, "\(label): the moves spent")
        #expect(result.refusals == (spec.expect.refusals ?? []), "\(label): refusals \(result.refusals)")
        if let feedback = spec.expect.feedback {
            #expect(result.feedback == feedback, "\(label): feedback \(result.feedback)")
        }
        #expect(result.problems.isEmpty, "\(label): \(result.problems)")
        let finish: Int = run.plan.marks["finish"] ?? -1
        for i in 0..<result.actionCounts.count where i != finish {
            #expect(result.actionCounts[i] == 0, "\(label): no action at step \(i), only on release")
        }
        #expect((result.pendings.last ?? nil) == nil, "\(label): nothing pending at the end")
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

    /// The controller's own pick at the transcript's first touch names the expected part.
    static func checkStartPick(_ spec: Spec, _ run: Run, fixture: Fixture) throws {
        guard let start = run.plan.start, let wanted = run.plan.startTarget, let camera = run.plan.startCamera else {
            return
        }
        let rig: Rig = try Rig(level: run.level)
        let viewport: Vec2 = vec(fixture.viewport)
        let picked: (target: PrismPickTarget, point: Vec3?) = PrismSymphonyPicking.target(
            at: start, viewport: viewport, camera: camera, pickables: PrismSymphonyPicking.pickables(rig.snapshot),
            level: rig.level, touchRadius: touchRadius)
        #expect(picked.target == wanted, "\(spec.name): the touch at \(text(start)) picks \(wanted)")
    }

    /// The key vertex of the twisted prism turns about the projected occurrence centre the way the finger did
    /// (counterexample 3): the screen turn from the key vertex before to after has the finger's sign. Only for a
    /// ring twist of at least 3 transfers and 2 |k| < n (an unambiguous turn of less than half a revolution).
    static func checkKeyVertexFollowsFinger(_ spec: Spec, _ run: Run, fixture: Fixture) {
        guard let twist = run.plan.twist, twist.ring, let prism = spec.prism, let k = spec.expect.pending,
              let after = run.result.states.last else { return }
        let count: Int = run.level.prisms[prism].allowed.count
        guard count >= 3, k != 0, 2 * abs(k) < count else { return }
        let viewport: Vec2 = vec(fixture.viewport)
        let before: Vec3 = keyVertex(run.level, prism: prism, centre: twist.world,
                                     index: run.initialSettings.indices[prism])
        let moved: Vec3 = keyVertex(run.level, prism: prism, centre: twist.world, index: after.indices[prism])
        guard let r0 = SceneTestGeometry.screen(before, twist.camera, viewport),
              let r1 = SceneTestGeometry.screen(moved, twist.camera, viewport) else {
            Issue.record("\(spec.name): the key vertex is behind the camera")
            return
        }
        let finger: Double = turnSign(twist.start - twist.centre, twist.end - twist.centre)
        let vertexTurn: Double = turnSign(r0 - twist.centre, r1 - twist.centre)
        #expect(after.indices[prism] != run.initialSettings.indices[prism], "\(spec.name): the prism turned")
        #expect(finger != 0 && vertexTurn == finger,
                "\(spec.name): the key vertex turns \(vertexTurn) with the finger \(finger)")
    }

    // MARK: Fixture shape and settings

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.stepTravel == PrismSymphonyInputSettings.standard.stepTravel, "the standard step travel")
        #expect(fixture.viewport == [390, 844])
        var names: Set<String> = []
        var parity: Int = 0
        for spec in fixture.transcripts {
            #expect(!names.contains(spec.name), "\(spec.name): unique")
            names.insert(spec.name)
            if spec.parity == true && spec.kind == "twist" { parity += 1 }
            #expect(Self.allKinds.contains(spec.kind), "\(spec.name): kind \(spec.kind)")
            #expect(Self.transcriptLevels.contains(spec.level), "\(spec.name): level \(spec.level)")
            #expect(spec.tick == 1, "\(spec.name): ticks start at 1")
            #expect(spec.expect.fingerprint.count == 64 && spec.expect.replayDigest.count == 64, "\(spec.name): hex")
            for text in spec.expect.actions { #expect(Self.parseAction(text) != nil, "\(spec.name): \(text)") }
        }
        #expect(fixture.transcripts.count == 35)
        #expect(parity == 12, "4 levels × twist forward, twist back and cancelled twist")
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: PrismSymphonyInputSettings = PrismSymphonyInputSettings.standard
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5)
        _ = try PrismSymphonyInputSettings(stepTravel: 8, touchRadius: 44, highlightGain: 0.0)
        _ = try PrismSymphonyInputSettings(stepTravel: 64, touchRadius: 22, highlightGain: 1.0)
        let names: [String] = ["stepTravel", "stepTravel", "touchRadius", "touchRadius", "highlightGain",
                               "highlightGain", "stepTravel"]
        let rows: [[Double]] = [[7.9, 22, 0.5], [64.5, 22, 0.5], [24, 21.9, 0.5], [24, 44.5, 0.5],
                                [24, 22, -0.1], [24, 22, 1.1], [Double.infinity, 22, 0.5]]
        let bad: [Double] = [7.9, 64.5, 21.9, 44.5, -0.1, 1.1, Double.infinity]
        for index in 0..<rows.count {
            let values: [Double] = rows[index]
            do {
                _ = try PrismSymphonyInputSettings(stepTravel: values[0], touchRadius: values[1],
                                                   highlightGain: values[2])
                Issue.record("\(names[index]) \(bad[index]) was accepted")
            } catch {
                // Typed throws: `error` is a PrismSymphonyInputError (an `as` pattern crashed the CI compiler).
                #expect(error == .setting(name: names[index], value: bad[index]), "\(names[index]) \(bad[index])")
                #expect(error.reasonCode == "r3-g03.input")
            }
        }
    }

    // MARK: T-R03G0306-008 — twist a prism to change its transfer (US1, edge cases)

    @Test func touchTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var count: Int = 0
        for spec in fixture.transcripts where Self.touchKinds.contains(spec.kind) {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            let result: RunResult = run.result
            let finish: Int = run.plan.marks["finish"] ?? 0
            let prism: Int = spec.prism ?? 0
            switch spec.kind {
            case "twist", "viewportChange", "behind", "edgeOn":
                let before: PrismPendingStep? = result.pendings[finish - 1]
                #expect(Self.pendingMatches(before, prism: prism, steps: spec.expect.pending),
                        "\(spec.name): pending \(String(describing: before)) before release")
                var preview: PrismSettings = result.states[finish - 1]
                if let k = spec.expect.pending, k != 0 {
                    preview = Self.shifted(preview, prism: prism, steps: k, level: run.level)
                }
                #expect(result.previews[finish - 1] == preview,
                        "\(spec.name): the preview shows the pending index of the touched prism only")
                if spec.expect.pending != nil && spec.expect.pending != 0 {
                    #expect(result.selections[finish - 1] == .prism(prism), "\(spec.name): the prism is selected")
                }
                if !spec.expect.actions.isEmpty {
                    #expect((result.selections.last ?? nil) == .prism(prism), "\(spec.name): still selected")
                    Self.checkKeyVertexFollowsFinger(spec, run, fixture: fixture)
                }
            case "secondFinger":
                let second: Int = run.plan.marks["second"] ?? 1
                #expect(Self.pendingMatches(result.pendings[second - 1], prism: prism, steps: spec.expect.pending),
                        "\(spec.name): pending before the second finger")
                #expect(result.pendings[second] == nil, "\(spec.name): the second finger cancels the twist")
            case "otherLevel":
                let foreign: Int = run.plan.marks["foreign"] ?? 2
                #expect(Self.pendingMatches(result.pendings[foreign - 1], prism: prism, steps: 1),
                        "\(spec.name): a count was pending before the other level's snapshot")
                #expect(result.selections[foreign] == nil, "\(spec.name): the selection clears")
                #expect(result.pendings[foreign] == nil, "\(spec.name): the pending count clears")
            default:
                break
            }
            if spec.kind == "behind" {
                if let twist = run.plan.twist, twist.ring {
                    let rig: Rig = try Rig(level: run.level)
                    let authored: Double = Self.sense(centre: twist.world, camera: rig.interaction.camera)
                    let yaw: Double = result.orbits[run.plan.marks["camera"] ?? 0].yaw
                    #expect(yaw == run.limits.yaw.upperBound || yaw == run.limits.yaw.lowerBound,
                            "\(spec.name): the camera drag ends at a yaw limit")
                    #expect(twist.sense == -authored, "\(spec.name): the prism is seen from its other side")
                } else {
                    Issue.record("\(spec.name): no ring twist from behind; the sense flip is untested")
                }
            }
            if spec.kind == "edgeOn", let camera = run.plan.startCamera, let twist = run.plan.twist {
                let rig: Rig = try Rig(level: run.level)
                let toEye: Vec3 = camera.eye - twist.world
                let cosine: Double = abs(toEye.x) / toEye.length
                #expect(cosine <= 1e-12, "\(spec.name): the prism is seen end-on (|cos| \(cosine))")
                let endOn: RingTwist? = PrismSymphonyPicking.twist(
                    prism: prism, near: twist.world, level: rig.level, viewport: viewport, camera: camera,
                    minimumExtent: Self.touchRadius)
                #expect(endOn == nil, "\(spec.name): no ring twist end-on; screen +x travel instead")
                let authored: RingTwist? = PrismSymphonyPicking.twist(
                    prism: prism, near: twist.world, level: rig.level, viewport: viewport,
                    camera: rig.interaction.camera, minimumExtent: Self.touchRadius)
                #expect(authored != nil, "\(spec.name): the authored view has a ring twist")
            }
            if spec.occurrence == 1, let twist = run.plan.twist {
                let centres: [Vec3] = Self.occurrenceCentres(run.level, prism: prism)
                #expect(centres.count >= 2, "\(spec.name): prism \(prism) is shared")
                if centres.count >= 2, let first = SceneTestGeometry.screen(centres[0], twist.camera, viewport) {
                    #expect((twist.start - twist.centre).length < (twist.start - first).length,
                            "\(spec.name): the twist starts at the second occurrence")
                }
            }
            print("PROBE interaction-transcript \(spec.name) \(result.fingerprint)")
            count += 1
        }
        #expect(count == 23)
    }

    // MARK: T-R03G0306-010 — read a chord ring (US2)

    @Test func ringTapsReadTheJudgement() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var changedRings: Int = 0
        for id in ["ps-021", "ps-081"] {
            let entry: PrismCurriculumEntry = try Self.entry(id)
            var rig: Rig = try Rig(level: entry.level)
            let level: Level = rig.level
            let before: String = rig.play.state.fingerprint
            var clock: Clock = Clock()
            for ring in 0..<level.junctions.count {
                var seen: Vec2? = Self.surfacePoint("ring", index: ring, rig: rig, camera: rig.interaction.camera,
                                                    viewport: viewport)?.0
                if seen == nil {
                    // The authored view frames the bounding sphere vertically, so a portrait viewport can leave an
                    // outer ring out of view (ps-081 ring 2 at 390 × 844): the player pinches out to reach it.
                    try Self.pinchOut(&rig, viewport: viewport, clock: &clock)
                    seen = Self.surfacePoint("ring", index: ring, rig: rig, camera: rig.interaction.camera,
                                             viewport: viewport)?.0
                    print("PROBE ring-reach \(id) \(ring) pinched-out distance="
                          + String(format: "%.3f", rig.interaction.orbit.distance))
                }
                guard let point = seen else {
                    Issue.record("\(id): no visible point of ring \(ring), even pinched out")
                    continue
                }
                _ = clock.next(1.0)
                let down: Output = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
                let up: Output = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05), viewport: viewport)
                let expected: String = Self.reading(level, ring: ring, settings: rig.play.state.settings)
                #expect(rig.interaction.selection == .ring(ring), "\(id): the tap selects ring \(ring)")
                #expect(Self.spoken(down.feedback + up.feedback) == [expected], "\(id) ring \(ring): \(expected)")
                #expect(PrismSymphonyInputMap.ringReading(ring, level: level, state: rig.play.state) == expected)
                print("PROBE ring-reading \(id) \(ring) \(expected)")
            }
            #expect(rig.sent.isEmpty && rig.play.state.fingerprint == before, "\(id): ring taps send nothing")
            // A ring tap discards a pending count without a move.
            guard let first = level.adjustablePrisms.first,
                  let point = Self.surfacePoint("ring", index: 0, rig: rig, camera: rig.interaction.camera,
                                                viewport: viewport)?.0 else { continue }
            _ = try rig.focus(first)
            _ = try rig.key(.pendingUp)
            #expect(rig.interaction.pending == PrismPendingStep(prism: first, steps: 1), "\(id): pending +1")
            _ = clock.next(1.0)
            _ = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
            _ = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05), viewport: viewport)
            #expect(rig.interaction.pending == nil && rig.interaction.selection == .ring(0),
                    "\(id): the ring tap discards the pending count")
            #expect(rig.sent.isEmpty && rig.play.state.movesSpent == 0, "\(id): no move spent")
            // After actions that change the rings' states, the ring values follow the judgement.
            let start: [String] = Self.ringValues(rig)
            for prism in level.adjustablePrisms {
                let current: Int = rig.play.state.settings.indices[prism]
                guard entry.target.indices[prism] != current else { continue }
                _ = try rig.focus(prism)
                _ = try rig.key(.place(entry.target.indices[prism] + 1))
                _ = try rig.key(.apply)
            }
            #expect(rig.play.state.settings == entry.target && rig.refusals.isEmpty, "\(id): the target is set")
            let end: [String] = Self.ringValues(rig)
            let judged: PrismJudgement = PrismSymphonyField.judge(level, rig.play.state.settings)
            for ring in 0..<level.junctions.count {
                let word: String = judged.junctionRoots[ring].isEmpty ? "silent" : "sounding"
                let expected: String = word + Self.ringHues(level, ring: ring, judged)
                #expect(end[ring] == expected, "\(id) ring \(ring): value \(end[ring]) follows the judgement")
                if start[ring] != end[ring] { changedRings += 1 }
            }
        }
        #expect(changedRings >= 1, "at least one ring changed state and its value followed")
    }

    /// The values of the ring controls, in junction order.
    static func ringValues(_ rig: Rig) -> [String] {
        var values: [String] = []
        let controls: [ObjectControl] = PrismSymphonyInputMap.controls(level: rig.level, state: rig.play.state,
                                                                       pending: rig.interaction.pending)
        for control in controls where control.id >= 100 { values.append(control.value) }
        return values
    }

    // MARK: T-R03G0306-012 — pick in depth (US3)

    @Test func pickingAgreesWithBruteForce() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in Self.pickingLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let camera: OrbitCamera = rig.interaction.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            let pickables: [Pickable] = PrismSymphonyPicking.pickables(rig.snapshot)
            var agree: Int = 0
            var mismatches: [String] = []
            var acted: [String] = []
            let points: [Vec2] = Self.lattice(rig.snapshot, camera: camera, viewport: viewport)
            for index in 0..<points.count {
                let point: Vec2 = points[index]
                let expected: PrismPickTarget = Self.bruteForce(point, viewport: viewport, camera: camera,
                                                                geometry: geometry, level: rig.level).target
                let actual: PrismPickTarget = PrismSymphonyPicking.target(
                    at: point, viewport: viewport, camera: camera, pickables: pickables, level: rig.level,
                    touchRadius: Self.touchRadius).target
                if actual == expected {
                    agree += 1
                } else {
                    mismatches.append("\(index) \(Self.text(point)): brute force \(expected), picked \(actual)")
                }
                if case .prism = expected { continue }
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try probe.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(36, 0), &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(72, 0), &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .ended, point + Vec2(72, 0), &clock), viewport: viewport)
                if !probe.sent.isEmpty { acted.append("\(index) \(expected): \(Self.describe(probe.sent))") }
            }
            print("PROBE picking \(id) \(agree)/\(points.count)")
            #expect(points.count == 64)
            #expect(agree == points.count, "\(id): \(mismatches.prefix(5))")
            #expect(acted.isEmpty, "\(id): drags off adjustable prisms acted \(acted.prefix(5))")
        }
    }

    @Test func surfaceDragsNeverAct() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where spec.kind == "surfaceDrag" {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            #expect(run.result.sent.isEmpty, "\(spec.name): a drag from \(spec.surface ?? "?") sends nothing")
            #expect(run.result.fingerprint == run.initialFingerprint, "\(spec.name): the play state is unchanged")
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 5)
    }

    /// Counterexample 1: on ps-041 a chord ring passes in front of a prism; the depth pick chooses the ring.
    @Test func ringInFrontOfPrismPicksTheRing() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("ps-041").level)
        let camera: OrbitCamera = rig.interaction.camera
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        let layout: PrismSceneLayout = PrismSceneLayout(level: rig.level)
        var found: (point: Vec2, ring: Int, prism: Int)? = nil
        for ring in 0..<rig.level.junctions.count where found == nil {
            for k in 0..<256 where found == nil {
                let angle: Double = 2 * Double.pi * Double(k) / 256
                let world: Vec3 = Vec3(layout.columns[ring], 1.4 * cos(angle), 1.4 * sin(angle))
                guard let p = SceneTestGeometry.screen(world, camera, viewport),
                      SceneTestGeometry.inside(p, viewport, margin: Self.edgeMargin),
                      let inverse = vp.inverse,
                      let ray = ScreenProjection.ray(through: p, viewport: viewport, inverseViewProjection: inverse)
                else { continue }
                let hit: BruteHit = Self.bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                                    level: rig.level)
                guard hit.geometric, hit.target == .ring(ring) else { continue }
                let d: Vec3 = ray.direction.normalized
                for part in geometry.parts where part.id < 100 && found == nil {
                    if Self.partEntry(ray.origin, d, part) != nil { found = (p, ring, part.id) }
                }
            }
        }
        guard let witness = found else {
            Issue.record("ps-041: no point where a ring tube lies in front of a prism (counterexample 1)")
            return
        }
        let picked: (target: PrismPickTarget, point: Vec3?) = PrismSymphonyPicking.target(
            at: witness.point, viewport: viewport, camera: camera,
            pickables: PrismSymphonyPicking.pickables(rig.snapshot), level: rig.level, touchRadius: Self.touchRadius)
        #expect(picked.target == .ring(witness.ring), "the ring in front of prism \(witness.prism) is picked")
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, witness.point, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, witness.point, &clock, gap: 0.05), viewport: viewport)
        #expect(rig.interaction.selection == .ring(witness.ring), "the tap selects the ring, not the prism")
        print("PROBE ring-in-front ps-041 \(Self.text(witness.point)) ring \(witness.ring) prism \(witness.prism)")
    }

    @Test func touchFifteenPointsOffPrismSelectsIt() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
        let camera: OrbitCamera = rig.interaction.camera
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        let prism: Int = 0
        guard let part = geometry.part(prism), let centre = Self.occurrenceCentres(rig.level, prism: prism).first,
              let c = SceneTestGeometry.screen(centre, camera, viewport) else {
            Issue.record("ps-001: prism 1 not visible")
            return
        }
        var found: Vec2? = nil
        for j in 0..<64 where found == nil {
            let angle: Double = 2 * Double.pi * Double(j) / 64
            let direction: Vec2 = Vec2(cos(angle), sin(angle))
            var rho: Double = 1
            while rho < 200 && found == nil {
                let q: Vec2 = c + direction * rho
                rho += 0.5
                guard let distance = Self.screenDistance(q, part: part, viewProjection: vp, viewport: viewport),
                      distance >= 15 else { continue }
                guard distance <= 15.5, SceneTestGeometry.inside(q, viewport, margin: Self.edgeMargin) else { break }
                let hit: BruteHit = Self.bruteForce(q, viewport: viewport, camera: camera, geometry: geometry,
                                                    level: rig.level)
                if hit.target == .prism(prism) && !hit.geometric { found = q }
                break
            }
        }
        guard let q = found else {
            Issue.record("ps-001: no point 15 points off prism 1's silhouette outside every surface")
            return
        }
        let picked: (target: PrismPickTarget, point: Vec3?) = PrismSymphonyPicking.target(
            at: q, viewport: viewport, camera: camera, pickables: PrismSymphonyPicking.pickables(rig.snapshot),
            level: rig.level, touchRadius: Self.touchRadius)
        #expect(picked.target == .prism(prism), "the 22-point fallback picks the prism at \(Self.text(q))")
        #expect(picked.point != nil, "the fallback gives a point on the prism")
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, q, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, q, &clock, gap: 0.05), viewport: viewport)
        #expect(rig.interaction.selection == .prism(prism), "a tap 15 points off the prism selects it")
        #expect(rig.sent.isEmpty, "a tap sends no action")
        print("PROBE picking-fallback ps-001 \(Self.text(q)) \(picked.target)")
    }

    // MARK: T-R03G0306-013 — look around (US3)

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
                let a: OrbitCamera = run.finalCamera
                let b: OrbitCamera = run.authoredCamera
                #expect(a.target == b.target && a.yaw == b.yaw && a.pitch == b.pitch && a.distance == b.distance
                        && a.fovY == b.fovY, "\(spec.name): exactly PrismSymphonySceneCompiler.camera(_:)")
            }
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 7)
    }

    @Test func authoredOrbitCameraEqualsStillCamera() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let still: OrbitCamera = Compiler.camera(rig.snapshot)
            let own: OrbitCamera = rig.interaction.camera
            #expect(!rig.interaction.orbit.isMoved, "\(id): starts at the authored view")
            #expect(own.target == still.target && own.yaw == still.yaw && own.pitch == still.pitch
                    && own.distance == still.distance && own.fovY == still.fovY,
                    "\(id): the controller's camera is the authored one (near and far may differ)")
        }
    }

    // MARK: T-R03G0306-015 — play without touch (US4)

    /// The non-touch path of a parity intent.
    enum NonTouch {
        case arrows
        case digits
        case accessibility
    }

    /// Drives a keyboard (Tab until the prism is selected; →/← k times or digit d) or accessibility (`select(prism:)`,
    /// increment or decrement) transcript of the intent, then Return / activate, or Escape / focus leaving for a
    /// cancelled twist.
    static func nonTouch(_ spec: Spec, level: Level, mode: NonTouch, stepTravel: Double) throws -> Rig {
        var rig: Rig = try Rig(level: level)
        rig.tick = spec.tick
        let prism: Int = spec.prism ?? 0
        if mode == .accessibility {
            _ = try rig.focus(prism)
        } else {
            var presses: Int = 0
            while rig.interaction.selection != .prism(prism) && presses <= level.prisms.count {
                _ = try rig.key(.nextPrism)
                presses += 1
            }
        }
        #expect(rig.interaction.selection == .prism(prism), "\(spec.name): prism \(prism) is selected")
        let count: Int = level.prisms[prism].allowed.count
        let current: Int = rig.play.state.settings.indices[prism]
        let k: Int = places((spec.arc ?? 0) + (spec.returnArc ?? 0), stepTravel: stepTravel, count: count)
        var wanted: Int = k
        switch mode {
        case .arrows:
            for _ in 0..<abs(k) { _ = try rig.key(k > 0 ? .pendingUp : .pendingDown) }
        case .accessibility:
            for _ in 0..<abs(k) { _ = try rig.access(k > 0 ? .increment : .decrement, prism) }
        case .digits:
            let target: Int = ((current + k) % count + count) % count
            wanted = target - current
            _ = try rig.key(.place(target + 1))
        }
        #expect(Self.pendingMatches(rig.interaction.pending, prism: prism, steps: wanted),
                "\(spec.name) \(mode): pending \(wanted)")
        let controls: [ObjectControl] = PrismSymphonyInputMap.controls(level: level, state: rig.play.state,
                                                                       pending: rig.interaction.pending)
        for control in controls where control.id == prism {
            #expect(control.value.contains(", pending "), "\(spec.name): the value reads the pending count")
        }
        if spec.finish == "ended" {
            if mode == .accessibility { _ = try rig.access(.activate, prism) } else { _ = try rig.key(.apply) }
        } else {
            if mode == .accessibility { _ = try rig.focus(nil) } else { _ = try rig.key(.clearPending) }
        }
        #expect(rig.interaction.pending == nil, "\(spec.name) \(mode): nothing pending afterwards")
        return rig
    }

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        let modes: [NonTouch] = [.arrows, .digits, .accessibility]
        for spec in fixture.transcripts where spec.parity == true {
            let touch: Run = try Self.run(spec, fixture: fixture)
            let touchActions: [String] = Self.describe(touch.result.sent)
            #expect(touchActions == spec.expect.actions, "\(spec.name): touch actions")
            for mode in modes {
                let rig: Rig = try Self.nonTouch(spec, level: touch.level, mode: mode, stepTravel: fixture.stepTravel)
                #expect(Self.describe(rig.sent) == touchActions, "\(spec.name) \(mode): actions equal touch")
                #expect(rig.play.state.movesSpent == touch.result.moves, "\(spec.name) \(mode): moves")
                #expect(rig.play.state.fingerprint == touch.result.fingerprint, "\(spec.name) \(mode): fingerprint")
                #expect(rig.problems.isEmpty && rig.refusals.isEmpty, "\(spec.name) \(mode): one action, accepted")
            }
            count += 1
        }
        #expect(count == 12, "12 twist intents, each by arrows, digits and accessibility")
    }

    @Test func keyTableAndCommands() throws {
        let table: [SceneKeyBinding<PrismKeyCommand>] = PrismSymphonyInputMap.bindings
        #expect(table.count == 22)
        var seen: Set<String> = []
        for row in table {
            let key: String = "\(row.input) \(row.modifiers.rawValue)"
            #expect(!seen.contains(key), "unique key \(key)")
            seen.insert(key)
        }
        let none: SceneKeyModifiers = []
        let shift: SceneKeyModifiers = [.shift]
        let command: SceneKeyModifiers = [.command]
        let shiftCommand: SceneKeyModifiers = [.shift, .command]
        #expect(PrismSymphonyInputMap.command(input: "\t", modifiers: none) == .nextPrism)
        #expect(PrismSymphonyInputMap.command(input: "\t", modifiers: shift) == .previousPrism)
        #expect(PrismSymphonyInputMap.command(input: "r", modifiers: none) == .nextRing)
        #expect(PrismSymphonyInputMap.command(input: "r", modifiers: shift) == .previousRing)
        #expect(PrismSymphonyInputMap.command(input: SceneKeyInput.rightArrow, modifiers: none) == .pendingUp)
        #expect(PrismSymphonyInputMap.command(input: SceneKeyInput.leftArrow, modifiers: none) == .pendingDown)
        for digit in 1...9 {
            #expect(PrismSymphonyInputMap.command(input: String(digit), modifiers: none) == .place(digit))
        }
        #expect(PrismSymphonyInputMap.command(input: "\r", modifiers: none) == .apply)
        #expect(PrismSymphonyInputMap.command(input: SceneKeyInput.escape, modifiers: none) == .clearPending)
        #expect(PrismSymphonyInputMap.command(input: "z", modifiers: command) == .undo)
        #expect(PrismSymphonyInputMap.command(input: "z", modifiers: shiftCommand) == .redo)
        #expect(PrismSymphonyInputMap.command(input: "r", modifiers: command) == .restart)
        #expect(PrismSymphonyInputMap.command(input: " ", modifiers: none) == .check)
        #expect(PrismSymphonyInputMap.command(input: "0", modifiers: none) == .resetView)
        #expect(PrismSymphonyInputMap.command(input: "z", modifiers: none) == nil, "no bare z")
        for name in Self.commonActions { #expect(PrismSymphonyInputMap.command(action: name) != nil, "\(name)") }
        // ⌘Z, ⇧⌘Z, ⌘R and Space on ps-001 after one keyboard set; then 0 resets the view.
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
        _ = try rig.focus(0)
        _ = try rig.key(.pendingUp)
        _ = try rig.key(.pendingUp)
        _ = try rig.key(.apply)
        let undo: Output = try rig.key(.undo)
        #expect(Self.describe(undo.actions) == ["undo 2"])
        let redo: Output = try rig.key(.redo)
        #expect(Self.describe(redo.actions) == ["redo 3"])
        _ = try rig.key(.pendingUp)
        let restart: Output = try rig.key(.restart)
        #expect(Self.describe(restart.actions) == ["restart 4"])
        #expect(restart.pending == nil && rig.interaction.pending == nil, "restart clears the pending count")
        let check: Output = try rig.key(.check)
        #expect(Self.describe(check.actions) == ["commit 5"])
        #expect(Self.describe(rig.sent) == ["set 0 2 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every command was accepted")
        guard let start = Self.emptyPoint(rig, camera: rig.interaction.camera, viewport: viewport) else {
            Issue.record("ps-001: no empty point")
            return
        }
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, start, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .moved, start + Vec2(60, 40), &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, start + Vec2(60, 40), &clock), viewport: viewport)
        #expect(rig.interaction.orbit.isMoved, "the drag on empty space moved the camera")
        let before: String = rig.play.state.fingerprint
        let reset: Output = try rig.key(.resetView)
        #expect(reset.actions.isEmpty && reset.cameraChanged, "0 resets the view and sends no action")
        #expect(!rig.interaction.orbit.isMoved, "the authored view again")
        #expect(rig.play.state.fingerprint == before, "the camera never touches the play")
        // Digits: d above n, and d naming the current place, do nothing.
        var digits: Rig = try Rig(level: try Self.entry("ps-001").level)
        _ = try digits.focus(0)
        let n: Int = digits.level.prisms[0].allowed.count
        _ = try digits.key(.place(n + 1))
        _ = try digits.key(.place(9))
        #expect(digits.interaction.pending == nil, "a digit above n does nothing")
        _ = try digits.key(.place(digits.play.state.settings.indices[0] + 1))
        #expect(digits.interaction.pending == nil, "the current place leaves nothing pending")
        _ = try digits.key(.apply)
        #expect(digits.sent.isEmpty, "no action")
        // Tab visits only adjustable prisms; ⇧Tab from none picks the last; focus on a fixed prism does nothing.
        var tab: Rig = try Rig(level: try Self.entry("ps-081").level)
        let order: [Int] = tab.level.adjustablePrisms
        _ = try tab.key(.previousPrism)
        #expect(tab.interaction.selection == .prism(order[order.count - 1]), "⇧Tab from none: the last")
        for prism in order {
            _ = try tab.key(.nextPrism)
            #expect(tab.interaction.selection == .prism(prism), "Tab reaches prism \(prism)")
        }
        _ = try tab.focus(6)
        #expect(tab.interaction.selection == .prism(order[order.count - 1]), "a fixed prism is never selected")
        // R and ⇧R cycle the rings and read them.
        let rings: Int = tab.level.junctions.count
        let sequence: [PrismKeyCommand] = [.nextRing, .nextRing, .previousRing, .previousRing]
        let wanted: [Int] = [0, 1, 0, rings - 1]
        for index in 0..<sequence.count {
            let out: Output = try tab.key(sequence[index])
            let ring: Int = wanted[index]
            #expect(tab.interaction.selection == .ring(ring), "ring \(ring) selected")
            let text: String = Self.reading(tab.level, ring: ring, settings: tab.play.state.settings)
            #expect(Self.spoken(out.feedback) == [text], "R reads ring \(ring)")
        }
        #expect(tab.sent.isEmpty, "selection sends nothing")
    }

    @Test func accessibilityControls() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let level: Level = rig.level
            let settings: PrismSettings = rig.play.state.settings
            let judged: PrismJudgement = PrismSymphonyField.judge(level, settings)
            let controls: [ObjectControl] = PrismSymphonyInputMap.controls(level: level, state: rig.play.state,
                                                                           pending: nil)
            #expect(controls.count == level.prisms.count + level.junctions.count, "\(id): one per prism and ring")
            guard controls.count == level.prisms.count + level.junctions.count else { continue }
            for prism in 0..<level.prisms.count {
                let control: ObjectControl = controls[prism]
                let allowed: [Int] = level.prisms[prism].allowed
                let index: Int = settings.indices[prism]
                #expect(control.id == prism, "\(id) prism \(prism): id")
                if allowed.count >= 2 {
                    #expect(control.label == "Prism \(prism + 1)", "\(id): \(control.label)")
                    #expect(control.value == "transfer +\(allowed[index]), place \(index + 1) of \(allowed.count)"
                            + Self.prismHues(level, prism: prism, judged), "\(id): \(control.value)")
                    #expect(control.kind == .adjustable && control.actions == Self.commonActions, "\(id): kind")
                } else {
                    #expect(control.label == "Prism \(prism + 1), fixed", "\(id): \(control.label)")
                    #expect(control.value == "transfer +\(allowed[0])" + Self.prismHues(level, prism: prism, judged),
                            "\(id): \(control.value)")
                    #expect(control.kind == .staticElement && control.actions.isEmpty,
                            "\(id): a fixed prism is static")
                }
            }
            for ring in 0..<level.junctions.count {
                let control: ObjectControl = controls[level.prisms.count + ring]
                #expect(control.id == 100 + ring, "\(id) ring \(ring): id")
                #expect(control.label == "Ring \(ring + 1), " + Self.chord(level, ring: ring), "\(control.label)")
                #expect(control.value == (judged.junctionRoots[ring].isEmpty ? "silent" : "sounding")
                        + Self.ringHues(level, ring: ring, judged), "\(id) ring \(ring): \(control.value)")
                #expect(control.kind == .staticElement && control.actions.isEmpty, "\(id): a ring is static")
            }
            // A pending count reads in the prism's value (U+2212 for minus) and in every ring's value.
            guard let prism = level.adjustablePrisms.first else { continue }
            let allowed: [Int] = level.prisms[prism].allowed
            for steps in [2, -1] {
                let pending: PrismPendingStep = PrismPendingStep(prism: prism, steps: steps)
                let preview: PrismSettings = Self.shifted(settings, prism: prism, steps: steps, level: level)
                let list: [ObjectControl] = PrismSymphonyInputMap.controls(level: level, state: rig.play.state,
                                                                           pending: pending)
                let sign: String = steps > 0 ? "+\(steps)" : "\u{2212}\(-steps)"
                let index: Int = settings.indices[prism]
                let value: String = "transfer +\(allowed[index]), place \(index + 1) of \(allowed.count)"
                    + Self.prismHues(level, prism: prism, judged) + ", pending " + sign + ", transfer +\(allowed[preview.indices[prism]])"
                #expect(list[prism].value == value, "\(id): \(list[prism].value)")
                let previewJudged: PrismJudgement = PrismSymphonyField.judge(level, preview)
                for ring in 0..<level.junctions.count {
                    let now: String = judged.junctionRoots[ring].isEmpty ? "silent" : "sounding"
                    let then: String = previewJudged.junctionRoots[ring].isEmpty ? "silent" : "sounding"
                    #expect(list[level.prisms.count + ring].value
                            == now + Self.ringHues(level, ring: ring, judged) + ", at pending setting " + then,
                            "\(id) ring \(ring): \(list[level.prisms.count + ring].value)")
                }
            }
        }
    }

    /// The expected hue clause of a prism value (R03-G03-07 T-R03G0307-017, clarification 4): ", voice X to hue h
    /// (glyph)" per voice through the prism, in voice order, the hue after it.
    static func prismHues(_ level: Level, prism: Int, _ judged: PrismJudgement) -> String {
        let names: [String] = ["A", "B", "C"]
        var text: String = ""
        for voice in 0..<level.voices.count {
            let path: [Int] = level.voices[voice].path
            for position in 0..<path.count where path[position] == prism {
                let hue: HueStep = judged.hues[voice][position + 1]
                text += ", voice " + names[voice] + " to hue \(hue.rawValue) (" + hue.glyph.text + ")"
            }
        }
        return text
    }

    /// The expected hue clause of a ring value (R03-G03-07): ", hues a (glyph), b (glyph), c (glyph)" in voice order.
    static func ringHues(_ level: Level, ring: Int, _ judged: PrismJudgement) -> String {
        var parts: [String] = []
        let at: [Int] = level.junctions[ring].at
        for voice in 0..<at.count {
            let hue: HueStep = judged.hues[voice][at[voice]]
            parts.append("\(hue.rawValue) (" + hue.glyph.text + ")")
        }
        return ", hues " + parts.joined(separator: ", ")
    }

    // MARK: T-R03G0306-017 — clear answers to impossible moves (US5)

    /// The checks of one refusal: its reason and cue, the table's announcement (none for `text == nil`), no retry,
    /// exactly one action sent for the intent and the fingerprint unchanged.
    static func checkRefusal(_ label: String, _ rig: Rig, before: String, sentBefore: Int, reason: RejectReason,
                             cue: RejectCue, text: String?) {
        #expect(rig.refusals.count == 1, "\(label): one refusal")
        guard let refusal = rig.refusals.last else { return }
        #expect(refusal.rejection.reason == reason, "\(label): reason \(refusal.rejection.reason)")
        #expect(refusal.rejection.cue == cue, "\(label): cue \(refusal.rejection.cue)")
        #expect(cues(refusal.feedback) == [cue], "\(label): the feedback carries \(cue)")
        if let text {
            #expect(spoken(refusal.feedback) == [text], "\(label): announces \(spoken(refusal.feedback))")
        } else {
            #expect(spoken(refusal.feedback).isEmpty, "\(label): announces nothing")
        }
        #expect(rig.sent.count == sentBefore + 1, "\(label): one action for the intent, never retried")
        #expect(rig.play.state.fingerprint == before, "\(label): the fingerprint is unchanged")
    }

    /// A twist of prism 0 on an ended level: the announcements of the whole gesture, and whether anything was
    /// pending or sent.
    static func endedTwist(_ rig: inout Rig, viewport: Vec2) throws -> [String] {
        let camera: OrbitCamera = rig.interaction.camera
        var geometry: TwistGeometry? = ringStart(rig, prism: 0, occurrence: 0, camera: camera, viewport: viewport)
        if geometry == nil { geometry = lineStart(rig, prism: 0, occurrence: 0, camera: camera, viewport: viewport) }
        guard let twist = geometry else { throw FixtureError.missing("no visible point of prism 0") }
        let path: [Vec2] = twist.ring
            ? twistPath(start: twist.start, centre: twist.centre, sense: twist.sense, arcs: [54], substeps: 8)
            : linePath(start: twist.start, arcs: [54], substeps: 8)
        var clock: Clock = Clock()
        var texts: [String] = []
        texts += spoken(try rig.pointer(event(1, .began, twist.start, &clock), viewport: viewport).feedback)
        for point in path {
            texts += spoken(try rig.pointer(event(1, .moved, point, &clock), viewport: viewport).feedback)
            #expect(rig.interaction.pending == nil, "no preview on an ended level")
        }
        let last: Vec2 = path.last ?? twist.start
        texts += spoken(try rig.pointer(event(1, .ended, last, &clock), viewport: viewport).feedback)
        return texts
    }

    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var reasons: Set<RejectReason> = []
        // 1. Budget exhausted: ps-001 (budget 7), seven keyboard turns, then an eighth.
        do {
            var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
            _ = try rig.focus(0)
            for _ in 0..<rig.level.budget {
                _ = try rig.key(.pendingUp)
                _ = try rig.key(.apply)
            }
            #expect(rig.play.state.movesSpent == rig.level.budget && rig.refusals.isEmpty, "budget spent")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            _ = try rig.key(.pendingUp)
            _ = try rig.key(.apply)
            Self.checkRefusal("budgetExhausted", rig, before: before, sentBefore: sent, reason: .budgetExhausted,
                              cue: .flashBudget, text: SceneAnnouncements.noMovesLeft)
            let prisms: [Int?] = rig.refusals.last.map { (r: Refusal) -> [Int?] in Self.cuePrisms(r.feedback) } ?? []
            #expect(prisms == [0], "budgetExhausted: the cue names prism 1")
            reasons.insert(.budgetExhausted)
        }
        // 2. Level ended: a twist on a solved or failed level explains once; a late turn is refused.
        do {
            let entry: PrismCurriculumEntry = try Self.entry("ps-001")
            var rig: Rig = try Rig(level: entry.level, setup: Self.witnessActions(entry))
            #expect(rig.play.state.status == .solved, "ps-001's witness solves")
            let texts: [String] = try Self.endedTwist(&rig, viewport: viewport)
            #expect(texts == [SceneAnnouncements.solved], "the twist explains once: \(texts)")
            #expect(rig.sent.isEmpty, "the twist sends nothing")
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(.turn(prism: 0, by: 1, tick: rig.tick))
            Self.checkRefusal("levelEnded solved", rig, before: before, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: SceneAnnouncements.solved)
            // Seven turns of prism 1 that end one place on, then a commit: no move left, so the level fails.
            var setup: [Action] = []
            for tick in 1...entry.level.budget {
                setup.append(.turn(prism: 0, by: tick % 2 == 1 ? 1 : -1, tick: tick))
            }
            setup.append(.commit(tick: entry.level.budget + 1))
            var ended: Rig = try Rig(level: entry.level, setup: setup)
            #expect(ended.play.state.status == .failed(.noMovesLeft), "ps-001 fails with no moves left")
            let failedTexts: [String] = try Self.endedTwist(&ended, viewport: viewport)
            #expect(failedTexts == [SceneAnnouncements.outOfMoves], "the twist explains once: \(failedTexts)")
            let failedBefore: String = ended.play.state.fingerprint
            _ = try ended.forge(.turn(prism: 0, by: 1, tick: ended.tick))
            Self.checkRefusal("levelEnded failed", ended, before: failedBefore, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: SceneAnnouncements.outOfMoves)
            reasons.insert(.levelEnded)
        }
        // 3, 4. Nothing to undo, nothing to redo (keyboard on a fresh ps-001).
        let empties: [(PrismKeyCommand, RejectReason, String)] = [
            (.undo, .nothingToUndo, SceneAnnouncements.nothingToUndo),
            (.redo, .nothingToRedo, SceneAnnouncements.nothingToRedo),
        ]
        for (command, reason, text) in empties {
            var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.key(command)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .none,
                              text: text)
            reasons.insert(reason)
        }
        // 5. Stale tick: a keyboard turn at tick 10, then one at tick 5 (the caller's timing fault): silent.
        do {
            var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
            _ = try rig.focus(0)
            rig.tick = 10
            _ = try rig.key(.pendingUp)
            _ = try rig.key(.apply)
            #expect(rig.refusals.isEmpty && rig.play.state.movesSpent == 1, "the first turn is accepted")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            rig.tick = 5
            _ = try rig.key(.pendingUp)
            _ = try rig.key(.apply)
            Self.checkRefusal("staleTick", rig, before: before, sentBefore: sent, reason: .staleTick, cue: .none,
                              text: nil)
            reasons.insert(.staleTick)
        }
        // 6. Fixed prism: a set naming ps-001's fixed prism 3; a tap explains it without selecting it.
        do {
            var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
            let fixedText: String = "Prism 3 is fixed: transfer +\(rig.level.prisms[2].allowed[0])"
            #expect(PrismSymphonyInputMap.fixedText(2, level: rig.level) == fixedText)
            _ = try rig.focus(2)
            #expect(rig.interaction.selection == nil, "focus on a fixed prism selects nothing")
            if let point = Self.surfacePoint("fixedPrism", index: 2, rig: rig, camera: rig.interaction.camera,
                                             viewport: viewport)?.0 {
                var clock: Clock = Clock()
                let down: Output = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
                let up: Output = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05),
                                                 viewport: viewport)
                #expect(Self.spoken(down.feedback + up.feedback) == [fixedText], "a tap explains the fixed prism")
                #expect(rig.interaction.selection == nil && rig.sent.isEmpty, "the tap selects and sends nothing")
            } else {
                Issue.record("ps-001: no visible point of fixed prism 3")
            }
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(.set(prism: 2, index: 0, tick: rig.tick))
            Self.checkRefusal("fixedPrism", rig, before: before, sentBefore: 0, reason: .fixedPrism, cue: .lockPrism,
                              text: fixedText)
            let prisms: [Int?] = rig.refusals.last.map { (r: Refusal) -> [Int?] in Self.cuePrisms(r.feedback) } ?? []
            #expect(prisms == [2], "fixedPrism: the cue names prism 3")
            reasons.insert(.fixedPrism)
        }
        // 7, 8, 9. Forged actions: an unknown prism, a set out of range, a turn by 2.
        let forged: [(Action, RejectReason)] = [(.turn(prism: 99, by: 1, tick: 1), .unknownControl),
                                                (.set(prism: 0, index: 99, tick: 1), .indexOutOfRange),
                                                (.turn(prism: 0, by: 2, tick: 1), .invalidAmount)]
        for (action, reason) in forged {
            var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(action)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .shakePrism,
                              text: SceneAnnouncements.notPossible)
            reasons.insert(reason)
        }
        #expect(reasons.count == 9, "one case per RejectReason: \(reasons.count)")
    }

    // MARK: T-R03G0306-019 — replay and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.result == second.result, "\(spec.name): the same outputs twice")
            let digest: String = PrismSymphonyReplay.digest(first.level, actions: first.result.sent)
            let expected: [Action] = Self.expectedActions(spec)
            #expect(digest == PrismSymphonyReplay.digest(first.level, actions: expected),
                    "\(spec.name): the replay digest of the expected actions")
            #expect(digest == spec.expect.replayDigest, "\(spec.name): the fixture's replay digest")
            #expect(first.result.fingerprint == spec.expect.fingerprint, "\(spec.name): the fixture's fingerprint")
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

    // MARK: R03-G17-06 T-R03G1706-013 — a command ends a sweep

    /// Plays the +1 twist of fixture transcript `name` on `rig` up to its last move and returns the finger's release.
    /// An unknown name, an action before the release or a count other than +1 throws, so no caller passes by accident.
    static func holdTwist(_ name: String, rig: inout Rig, fixture: Fixture, clock: inout Clock) throws -> Step {
        var found: Spec? = nil
        for spec in fixture.transcripts where spec.name == name { found = spec }
        guard let spec = found, let prism = spec.prism else {
            throw FixtureError.missing("\(name): a twist transcript")
        }
        var plan: Plan = Plan()
        _ = clock.next(1.0)
        try makeTwist(spec, rig: rig, fixture: fixture, plan: &plan, clock: &clock)
        guard let release = plan.steps.popLast(), case .pointer(let event, _) = release, event.phase == .ended else {
            throw FixtureError.missing("\(name): a twist that ends with a release")
        }
        for step in plan.steps {
            let output: Output = try rig.perform(step)
            guard output.actions.isEmpty else {
                throw FixtureError.missing("\(name): an action before the release")
            }
        }
        guard rig.interaction.pending == PrismPendingStep(prism: prism, steps: 1) else {
            throw FixtureError.missing("\(name): held at \(String(describing: rig.interaction.pending)), not at +1")
        }
        return release
    }

    /// Undo while a finger holds a twist at +1: the undo is the only action, nothing stays pending, the release costs
    /// no move and the next twist acts again.
    @Test func undoDuringASweepSendsNoTurnOnRelease() throws {
        let fixture: Fixture = try Self.fixture.get()
        var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
        var clock: Clock = Clock()
        // One accepted turn, so the undo has something to take back.
        let first: Step = try Self.holdTwist("ps-001-twist-forward", rig: &rig, fixture: fixture, clock: &clock)
        _ = try rig.perform(first)
        try #require(Self.describe(rig.sent) == ["turn 0 1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second twist, held at +1.
        let release: Step = try Self.holdTwist("ps-001-twist-forward", rig: &rig, fixture: fixture, clock: &clock)
        let undo: Output = try rig.key(.undo)
        #expect(Self.describe(undo.actions) == ["undo 2"], "the undo is the only action")
        #expect(rig.interaction.pending == nil, "nothing is pending after the undo")
        try #require(rig.refusals.isEmpty, "the undo was accepted")
        let after: String = rig.play.state.fingerprint
        let lifted: Output = try rig.perform(release)
        #expect(lifted.actions.isEmpty, "the release after an undo sends no turn: \(Self.describe(lifted.actions))")
        #expect(rig.play.state.fingerprint == after, "the release changes nothing in the play")
        #expect(rig.interaction.pending == nil, "nothing is pending after the release")
        // The next touch turns again.
        let again: Step = try Self.holdTwist("ps-001-twist-forward", rig: &rig, fixture: fixture, clock: &clock)
        _ = try rig.perform(again)
        #expect(Self.describe(rig.sent) == ["turn 0 1 1", "undo 2", "turn 0 1 3"],
                "the next twist acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }

    /// A count set by key belongs to no twist: it stays while a finger rests on another prism, Return sends it exactly
    /// once and the finger's release sends nothing. Return during a twist sends nothing, because the twist's own count
    /// is discarded first.
    @Test func keyboardPendingSurvivesACommandAndApplies() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("ps-001").level)
        var clock: Clock = Clock()
        _ = try rig.focus(0)
        _ = try rig.key(.pendingUp)
        let set: PrismPendingStep = PrismPendingStep(prism: 0, steps: 1)
        try #require(rig.interaction.pending == set, "→ sets +1 on prism 0")
        let camera: OrbitCamera = rig.interaction.camera
        var rest: TwistGeometry? = Self.ringStart(rig, prism: 1, occurrence: 0, camera: camera, viewport: viewport)
        if rest == nil {
            rest = Self.lineStart(rig, prism: 1, occurrence: 0, camera: camera, viewport: viewport)
        }
        let point: Vec2 = try #require(rest?.start, "a visible point of prism 1")
        _ = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
        #expect(rig.interaction.pending == set, "a resting finger keeps the count")
        let sent: Output = try rig.key(.apply)
        #expect(Self.describe(sent.actions) == ["turn 0 1 1"], "Return sends the count set by key")
        #expect(rig.interaction.pending == nil, "nothing is pending after Return")
        let lifted: Output = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05), viewport: viewport)
        #expect(lifted.actions.isEmpty, "the finger's release sends nothing")
        let empty: Output = try rig.key(.apply)
        #expect(empty.actions.isEmpty, "a second Return has nothing to send")
        #expect(Self.describe(rig.sent) == ["turn 0 1 1"], "exactly one turn: \(Self.describe(rig.sent))")
        // Return during a twist: neither the key nor the release sends the twist's count.
        let release: Step = try Self.holdTwist("ps-001-twist-forward", rig: &rig, fixture: fixture, clock: &clock)
        let during: Output = try rig.key(.apply)
        #expect(during.actions.isEmpty, "Return during a twist sends nothing: \(Self.describe(during.actions))")
        #expect(rig.interaction.pending == nil, "the twist's count is discarded")
        let end: Output = try rig.perform(release)
        #expect(end.actions.isEmpty, "the release after Return sends nothing: \(Self.describe(end.actions))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }
}
