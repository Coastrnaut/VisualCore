// TimeLockLabyrinthPickingTests — feature R03-G20-06 T-R03G2006-007, 023 (FR-R03G2006-002; SC-R03G2006-002; spec US3
// scenarios 1 and 2, edge cases "Tap during a moving step", "A pane is see-through but solid to a tap", "A part whose
// codes failed" and "A picture of another level at touch-down"; research D8; contract
// specs/r03-g20-06-touch-and-spatial-interaction/contracts/interaction.md; data-model.md §Pick ids). Host tests of
// `TimeLockLabyrinthPicking`.
//
// The expected side is `LabyrinthRays`: a two-sided ray test over the triangles of the drawn snapshot, nearest in
// depth, else the piece whose projected triangles come nearest within 22 points. It calls neither the picker nor
// `Pickable`, and it reads no part code: a triangle belongs to a slot by its angle round the dial, to an echo by its
// height, to a pane by its place between the posts and to the rail by its height above the pointers. The sizes are
// those of the scene contract of R03-G20-04, written out again. `TimeLockLabyrinthInteractionTests` uses it too.
//
// The 100 start schedules are compiled once for the suite (`sweep`). No clock, no random draw.
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import TimeLockLabyrinthScene

// MARK: - The ray test

/// A part of the picture that a touch can hit, before it becomes a control.
enum LabyrinthPart: Hashable {
    case slot(Int, Int), hub(Int), frame(Int), pane(Int), echo(Int, Int), rail, traveler, sentinel(Int)

    /// The control a touch on this part names (spec FR-R03G2006-003).
    var control: LabyrinthControl {
        switch self {
        case .slot(let k, let s): return .slot(gate: k, slot: s)
        case .hub(let k), .frame(let k), .pane(let k): return .gate(k)
        case .echo(let body, let tick): return .echo(body: body, tick: tick)
        case .rail: return .rail
        case .traveler: return .traveler
        case .sentinel(let j): return .sentinel(j)
        }
    }
}

/// A camera and a window with the matrix kept.
struct LabyrinthView {
    let camera: OrbitCamera
    let viewport: Vec2
    let matrix: Mat4

    init(_ camera: OrbitCamera, _ viewport: Vec2) {
        self.camera = camera
        self.viewport = viewport
        matrix = SceneTestGeometry.viewProjection(camera, viewport)
    }

    /// The screen point of `p`, nil behind the eye.
    func screen(_ p: Vec3) -> Vec2? {
        ScreenProjection.project(p, viewProjection: matrix, viewport: viewport)?.point
    }

    func ray(_ p: Vec2) -> (origin: Vec3, direction: Vec3) {
        let ndc: Vec2 = Vec2(2 * p.x / viewport.x - 1, 1 - 2 * p.y / viewport.y)
        return camera.ray(ndc: ndc, aspect: viewport.x / viewport.y)
    }

    /// Whether `p` lies in the window, 2 points from its edge.
    func holds(_ p: Vec2) -> Bool { SceneTestGeometry.inside(p, viewport, margin: 2) }
}

/// The triangles of one part, boxed.
struct LabyrinthPiece {
    var corners: [Vec3] = []
    var low: Vec3 = Vec3(1e9, 1e9, 1e9)
    var high: Vec3 = Vec3(-1e9, -1e9, -1e9)

    mutating func add(_ p: Vec3) {
        corners.append(p)
        low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
        high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
    }

    /// The distance along the ray to the nearest triangle, nil for a miss.
    func entry(_ o: Vec3, _ d: Vec3) -> Double? {
        let pad: Vec3 = Vec3(1e-6, 1e-6, 1e-6)
        guard SceneTestGeometry.rayHitsBox(o, d, low - pad, high + pad) else { return nil }
        var best: Double?
        for k in stride(from: 0, to: corners.count, by: 3) {
            let t: Double? = SceneTestGeometry.triangleEntry(o, d, corners[k], corners[k + 1], corners[k + 2])
            if let t, t < best ?? Double.infinity { best = t }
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

/// The triangles of one part on the screen, boxed.
struct LabyrinthOutline {
    private var corners: [Vec2] = []
    private var low: Vec2 = Vec2(1e9, 1e9)
    private var high: Vec2 = Vec2(-1e9, -1e9)

    /// The triangles of `piece` in front of the eye.
    init(_ piece: LabyrinthPiece, _ view: LabyrinthView) {
        for k in stride(from: 0, to: piece.corners.count, by: 3) {
            guard let a = view.screen(piece.corners[k]), let b = view.screen(piece.corners[k + 1]),
                  let c = view.screen(piece.corners[k + 2]) else { continue }
            for p in [a, b, c] {
                corners.append(p)
                low = Vec2(min(low.x, p.x), min(low.y, p.y))
                high = Vec2(max(high.x, p.x), max(high.y, p.y))
            }
        }
    }

    /// The distance from `p`, a point outside all of them, to the nearest triangle; nil when it is above `limit`.
    func distance(_ p: Vec2, limit: Double) -> Double? {
        guard p.x >= low.x - limit, p.x <= high.x + limit, p.y >= low.y - limit, p.y <= high.y + limit else {
            return nil
        }
        var best: Double = Double.infinity
        for k in stride(from: 0, to: corners.count, by: 3) {
            best = min(best, LabyrinthPiece.segment(p, corners[k], corners[k + 1]))
            best = min(best, LabyrinthPiece.segment(p, corners[k + 1], corners[k + 2]))
            best = min(best, LabyrinthPiece.segment(p, corners[k + 2], corners[k]))
        }
        return best <= limit ? best : nil
    }
}

/// The parts of a snapshot at rest that a touch may name, cut by position alone.
struct LabyrinthRays {
    var pieces: [LabyrinthPart: LabyrinthPiece] = [:]
    /// The box of every vertex of the snapshot, board and marks included.
    private(set) var low: Vec3 = Vec3(1e9, 1e9, 1e9)
    private(set) var high: Vec3 = Vec3(-1e9, -1e9, -1e9)

    init(_ snapshot: LabyrinthSceneSnapshot, _ level: TimeLockLabyrinthLevel) throws {
        var all: LabyrinthPiece = LabyrinthPiece()
        for part in snapshot.parts {
            let mesh: Mesh = part.mesh
            for i in stride(from: 0, to: mesh.indices.count, by: 3) {
                let a: Vec3 = mesh.positions[Int(mesh.indices[i])]
                let b: Vec3 = mesh.positions[Int(mesh.indices[i + 1])]
                let c: Vec3 = mesh.positions[Int(mesh.indices[i + 2])]
                for p in [a, b, c] { all.add(p) }
                guard let owner = try Self.owner(part, (a + b + c) / 3, level) else { continue }
                for p in [a, b, c] { pieces[owner, default: LabyrinthPiece()].add(p) }
            }
        }
        low = all.low
        high = all.high
    }

    /// The middle of `cell` at height `y`: columns along +x, row 0 nearest the camera.
    static func centre(_ level: TimeLockLabyrinthLevel, _ cell: Int, _ y: Double) -> Vec3 {
        let column: Double = Double(cell % level.columns)
        let row: Double = Double(cell / level.columns)
        return Vec3(column - Double(level.columns - 1) / 2, y, Double(level.rows - 1) / 2 - row)
    }

    static func gateCentre(_ level: TimeLockLabyrinthLevel, _ gate: Int, _ y: Double) -> Vec3 {
        centre(level, level.route[level.gateIndices[gate]], y)
    }

    static func echoY(_ tick: Int) -> Double { 1.60 + 0.25 * Double(tick) }

    /// The part a triangle with centroid `m` belongs to; nil for board, tiles, sentinel rails, pointers and verdict.
    static func owner(_ part: LabyrinthScenePart, _ m: Vec3,
                      _ level: TimeLockLabyrinthLevel) throws -> LabyrinthPart? {
        let k: Int = part.index
        switch part.kind {
        case .ground, .route, .corridors, .verdict: return nil
        case .traveler: return .traveler
        case .sentinel: return .sentinel(k)
        case .cursor: return m.y > 1.4 ? .rail : nil
        case .path, .sweep:
            let tick: Int = Int(((m.y - 1.60) / 0.25).rounded())
            try #require(tick >= 0 && tick <= level.horizon && abs(m.y - echoY(tick)) < 0.12, "an echo between ticks")
            return .echo(part.kind == .path ? 0 : 1 + k, tick)
        case .door:
            let from: Vec3 = m - gateCentre(level, k, 0)
            return max(abs(from.x), abs(from.z)) < 0.29 && from.y < 0.87 ? .pane(k) : .frame(k)
        case .dial:
            let from: Vec3 = m - gateCentre(level, k, 0)
            if (from.x * from.x + from.z * from.z).squareRoot() < 0.13 { return .hub(k) }
            let turn: Double = atan2(from.x, -from.z) / (2 * Double.pi) * Double(level.loop)
            return .slot(k, (Int(turn.rounded()) + level.loop) % level.loop)
        }
    }

    /// The nearest surface under `p`.
    func surface(_ p: Vec2, _ view: LabyrinthView) -> LabyrinthPart? {
        let ray: (origin: Vec3, direction: Vec3) = view.ray(p)
        var best: (part: LabyrinthPart, distance: Double)?
        for (part, piece) in pieces {
            guard let t = piece.entry(ray.origin, ray.direction) else { continue }
            if t < best?.distance ?? Double.infinity { best = (part, t) }
        }
        return best?.part
    }

    /// The outline of every part in `view`; made once for many questions.
    func outlines(_ view: LabyrinthView) -> [LabyrinthPart: LabyrinthOutline] {
        pieces.mapValues { (piece: LabyrinthPiece) -> LabyrinthOutline in LabyrinthOutline(piece, view) }
    }

    /// What a touch at `p` names: the nearest surface, else the nearest piece within `radius` points, else nothing.
    /// `outlines` are those of the same view.
    func answer(_ p: Vec2, _ view: LabyrinthView, _ outlines: [LabyrinthPart: LabyrinthOutline],
                radius: Double = 22) -> LabyrinthPart? {
        if let hit = surface(p, view) { return hit }
        var best: (part: LabyrinthPart, distance: Double)?
        for (part, outline) in outlines {
            guard let d = outline.distance(p, limit: radius) else { continue }
            if d < best?.distance ?? Double.infinity { best = (part, d) }
        }
        return best?.part
    }

    /// The 64 cell centres of an 8 × 8 lattice over the screen rectangle of the projected scene box.
    func lattice(_ view: LabyrinthView) throws -> [Vec2] {
        var first: Vec2 = Vec2(1e9, 1e9)
        var last: Vec2 = Vec2(-1e9, -1e9)
        for x in [low.x, high.x] {
            for y in [low.y, high.y] {
                for z in [low.z, high.z] {
                    let p: Vec2 = try #require(view.screen(Vec3(x, y, z)))
                    first = Vec2(min(first.x, p.x), min(first.y, p.y))
                    last = Vec2(max(last.x, p.x), max(last.y, p.y))
                }
            }
        }
        var out: [Vec2] = []
        for i in 0..<64 {
            let u: Double = (Double(i % 8) + 0.5) / 8
            let v: Double = (Double(i / 8) + 0.5) / 8
            out.append(Vec2(first.x + u * (last.x - first.x), first.y + v * (last.y - first.y)))
        }
        return out
    }
}

// MARK: - The suite

@Suite("TimeLockLabyrinthPicking")
struct TimeLockLabyrinthPickingTests {
    typealias Level = TimeLockLabyrinthLevel
    typealias Snapshot = LabyrinthSceneSnapshot
    typealias Picking = TimeLockLabyrinthPicking

    static let phone: Vec2 = Vec2(390, 844)
    static let touchRadius: Double = 22
    static let look: LabyrinthLook = LabyrinthLookTable.standard.looks[0]

    enum LevelError: Error { case missing(String) }

    static let entries: Result<[LabyrinthCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[LabyrinthCurriculumEntry], any Error> {
        do { return .success(try TimeLockLabyrinthCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> LabyrinthCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw LevelError.missing(id)
    }

    /// One start schedule: at rest on its focus tick, and its step with the most closed gates; the coarsest detail row,
    /// which has the same parts and codes.
    struct Start: Sendable {
        let level: Level
        let focus: Int
        let rest: Snapshot
        let lower: Snapshot
        let upper: Snapshot
        /// The gates closed at the lower or at the upper tick of that step.
        let closed: [Int]
    }

    static let sweep: Result<[Start], any Error> = compileSweep()

    static func compileSweep() -> Result<[Start], any Error> {
        do {
            var out: [Start] = []
            for entry in try entries.get() {
                let level: Level = entry.level
                let patterns: LabyrinthPatterns = level.startPatterns
                let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, patterns)
                var step: (tick: Int, closed: [Int]) = (0, [])
                for tick in 0..<level.horizon {
                    var closed: [Int] = []
                    for k in 0..<level.gateCount where !patterns.isOpen(k, atTick: tick, loop: level.loop)
                        || !patterns.isOpen(k, atTick: tick + 1, loop: level.loop) { closed.append(k) }
                    if closed.count > step.closed.count { step = (tick, closed) }
                }
                let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
                out.append(Start(level: level, focus: focus,
                                 rest: try cache.snapshot(patterns: patterns, tick: focus, tier: 3),
                                 lower: try cache.snapshot(patterns: patterns, tick: step.tick, tier: 3),
                                 upper: try cache.snapshot(patterns: patterns, tick: step.tick + 1, tier: 3),
                                 closed: step.closed))
            }
            return .success(out)
        } catch { return .failure(error) }
    }

    // MARK: Helpers

    /// A drawn picture: at rest on `tick`, or frame `frame` of `length` on the way to `tick` + 1.
    struct Drawn {
        let level: Level
        let lower: Snapshot
        let upper: Snapshot?
        let present: LabyrinthPresent
        let states: LabyrinthStateUniforms
        let pickables: [Pickable]

        init(_ level: Level, lower: Snapshot, upper: Snapshot? = nil, frame: Int = 0, length: Int = 1) throws {
            self.level = level
            self.lower = lower
            self.upper = upper
            if let upper {
                let blend: TickBlend = try #require(TickBlend(from: lower.tick, to: upper.tick, frame: frame,
                                                              length: length))
                present = LabyrinthPresent(blend: blend)
            } else {
                present = LabyrinthPresent(tick: lower.tick)
            }
            states = LabyrinthStateUniforms(lower: lower, upper: upper, level: level, present: present,
                                            look: TimeLockLabyrinthPickingTests.look)
            let resting: [Pickable] = Picking.restingPickables(lower, level: level)
            pickables = Picking.pickables(resting: resting, snapshot: lower, upper: upper, level: level,
                                          states: states)
        }

        func pick(_ p: Vec2, camera: OrbitCamera) -> LabyrinthPick {
            Picking.pick(at: p, viewport: TimeLockLabyrinthPickingTests.phone, camera: camera, pickables: pickables,
                         level: level, touchRadius: TimeLockLabyrinthPickingTests.touchRadius)
        }
    }

    static func compiled(_ level: Level, _ patterns: LabyrinthPatterns, _ tick: Int, tier: Int = 0) throws -> Snapshot {
        try TimeLockLabyrinthSceneCompiler.compile(level, patterns: patterns, tick: tick, tier: tier)
    }

    /// The authored camera of `snapshot` on the phone.
    static func phoneCamera(_ snapshot: Snapshot) -> OrbitCamera {
        SphereFramer(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius, aspect: phone.x / phone.y)
            .camera(orbit: BoundedOrbit(limits: SphereFraming.orbitLimits(
                centre: snapshot.boundsCentre, radius: snapshot.boundsRadius, aspect: phone.x / phone.y)))
    }

    /// The pick id of a part by data-model.md §Pick ids.
    static func id(_ part: LabyrinthPart, _ level: Level) -> Int {
        switch part {
        case .slot(let k, let s): return Picking.dialBase + 16 * k + s
        case .hub(let k): return Picking.dialBase + 16 * k + level.loop
        case .frame(let k): return Picking.frameBase + k
        case .pane(let k): return Picking.paneBase + k
        case .echo(let body, _): return Picking.echoBase + body
        case .rail: return Picking.railID
        case .traveler: return Picking.travelerID
        case .sentinel(let j): return Picking.sentinelBase + j
        }
    }

    /// The vertices that a triangle of `pickable` uses, as triangles; nil for a shape that is not a mesh.
    static func piece(_ pickable: Pickable) -> LabyrinthPiece? {
        guard case .mesh(let mesh) = pickable.shape else { return nil }
        var out: LabyrinthPiece = LabyrinthPiece()
        for index in mesh.indices { out.add(mesh.positions[Int(index)]) }
        return out
    }

    /// The box of any shape used here.
    static func box(_ pickable: Pickable) -> (low: Vec3, high: Vec3)? {
        if case .box(let low, let high) = pickable.shape { return (low, high) }
        return piece(pickable).map { ($0.low, $0.high) }
    }

    static func joined(_ boxes: [(low: Vec3, high: Vec3)]) -> LabyrinthPiece {
        var out: LabyrinthPiece = LabyrinthPiece()
        for box in boxes {
            out.add(box.low)
            out.add(box.high)
        }
        return out
    }

    // MARK: - T-007

    @Test func pickIdsAreDisjoint() {
        var blocks: [[Int]] = [[], [], [], [], [Picking.travelerID, Picking.railID], []]
        for k in 0..<6 {
            for code in 0...8 { blocks[0].append(Picking.dialBase + 16 * k + code) }
            blocks[1].append(Picking.frameBase + k)
            blocks[2].append(Picking.paneBase + k)
        }
        for body in 0..<4 { blocks[3].append(Picking.echoBase + body) }
        for j in 0..<3 { blocks[5].append(Picking.sentinelBase + j) }
        var sizes: [Int] = []
        var all: [Int] = []
        for block in blocks {
            sizes.append(block.count)
            all += block
        }
        #expect(sizes == [54, 6, 6, 4, 2, 3] && all.count == 75)
        all.append(Picking.blockerID)
        #expect(Set(all).count == 76, "two blocks share an id")
        #expect(all.allSatisfy { $0 >= 0 })
    }

    @Test func pickablesCoverEveryPart() throws {
        var most: Int = 0
        var mostAtRest: Int = 0
        var fullest: [String] = []
        var bytes: Int = 0
        for start in try Self.sweep.get() {
            let level: Level = start.level
            // At rest: exactly the parts of the ray test, each with its triangles.
            let rays: LabyrinthRays = try LabyrinthRays(start.rest, level)
            var expected: [Int: LabyrinthPiece] = [:]
            for (part, piece) in rays.pieces {
                let id: Int = Self.id(part, level)
                for p in piece.corners { expected[id, default: LabyrinthPiece()].add(p) }
            }
            let resting: [Pickable] = try Drawn(level, lower: start.rest).pickables
            #expect(resting.map(\.id) == expected.keys.sorted(), "\(level.id): every part once, in id order")
            for pickable in resting {
                guard let piece = expected[pickable.id], let own = Self.piece(pickable) else {
                    Issue.record("\(level.id): pickable \(pickable.id) is no part")
                    continue
                }
                let gap: Double = max((own.low - piece.low).length, (own.high - piece.high).length)
                #expect(gap < 1e-6 && own.corners.count == piece.corners.count, "\(level.id) \(pickable.id): \(gap)")
            }
            mostAtRest = max(mostAtRest, resting.count)
            // Near the end of a step a pane is drawn for every gate that is closed at one of its ends.
            let moving: [Pickable] = try Drawn(level, lower: start.lower, upper: start.upper, frame: 95,
                                               length: 100).pickables
            var ids: Set<Int> = [Picking.travelerID, Picking.railID]
            for k in 0..<level.gateCount {
                for code in 0...level.loop { ids.insert(Picking.dialBase + 16 * k + code) }
                ids.insert(Picking.frameBase + k)
            }
            for body in 0...level.sentinelCount { ids.insert(Picking.echoBase + body) }
            for j in 0..<level.sentinelCount { ids.insert(Picking.sentinelBase + j) }
            for k in start.closed { ids.insert(Picking.paneBase + k) }
            #expect(moving.map(\.id) == ids.sorted(), "\(level.id): the step from tick \(start.lower.tick)")
            if moving.count > most {
                most = moving.count
                fullest = []
            }
            if moving.count == most { fullest.append(level.id) }
        }
        // The bytes on the finest row, on the levels with the most parts.
        for id in fullest {
            let level: Level = try Self.entry(id).level
            let patterns: LabyrinthPatterns = level.startPatterns
            let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, patterns)
            let lower: Snapshot = try Self.compiled(level, patterns, focus - 1)
            let upper: Snapshot = try Self.compiled(level, patterns, focus)
            let moving: [Pickable] = try Drawn(level, lower: lower, upper: upper, frame: 95, length: 100).pickables
            bytes = max(bytes, Self.ownBytes(moving, lower))
        }
        #expect(bytes > 0 && bytes < 1_000_000)
        print("PROBE tl-pickables most \(most) at-rest \(mostAtRest) own-bytes \(bytes) levels \(fullest)")
        #expect(most == 41 && mostAtRest == 40)
        #expect(fullest == ["tl-082", "tl-087", "tl-094", "tl-096", "tl-099"])
        // tl-098 has as many parts; its start never closes gates 0 and 1 in neighbouring slots, its target does.
        let last: LabyrinthCurriculumEntry = try Self.entry("tl-098")
        let closed: Snapshot = try Self.compiled(last.level, last.target, 3)
        #expect(try Drawn(last.level, lower: closed).pickables.count == 41)
    }

    /// The bytes of the arrays that `pickables` hold and `snapshot` does not; an array shared by several counts once.
    static func ownBytes(_ pickables: [Pickable], _ snapshot: Snapshot) -> Int {
        func address<T>(_ array: [T]) -> UInt { array.withUnsafeBufferPointer { UInt(bitPattern: $0.baseAddress) } }
        var known: Set<UInt> = []
        for part in snapshot.parts {
            known.formUnion([address(part.mesh.positions), address(part.mesh.normals), address(part.mesh.uvs),
                             address(part.mesh.indices)])
        }
        var bytes: Int = 0
        func count<T>(_ array: [T]) {
            guard known.insert(address(array)).inserted else { return }
            bytes += array.count * MemoryLayout<T>.stride
        }
        for pickable in pickables {
            guard case .mesh(let mesh) = pickable.shape else { continue }
            count(mesh.positions)
            count(mesh.normals)
            count(mesh.uvs)
            count(mesh.indices)
        }
        return bytes
    }

    @Test func echoFieldsGiveTheirTick() throws {
        for id in ["tl-001", "tl-061", "tl-098"] {
            let level: Level = try Self.entry(id).level
            for body in 0...level.sentinelCount {
                let field: Int = Picking.echoBase + body
                for tick in 0...level.horizon {
                    for offset in [0, 0.10, -0.10] {
                        let point: Vec3 = Vec3(0.3, 1.60 + 0.25 * Double(tick) + offset, -0.2)
                        #expect(Picking.control(id: field, point: point, level: level)
                                == .echo(body: body, tick: tick), "\(id) body \(body) tick \(tick) \(offset)")
                    }
                }
                for y in [Double.nan, Double.infinity, -Double.infinity] {
                    #expect(Picking.control(id: field, point: Vec3(0, y, 0), level: level) == nil, "\(id) \(y)")
                }
            }
            #expect(Picking.control(id: Picking.echoBase + level.sentinelCount + 1, point: Vec3(0, 1.6, 0),
                                    level: level) == nil, "\(id): no such body")
        }
    }

    @Test func elementFramesUseTheElementIds() throws {
        for id in ["tl-001", "tl-061", "tl-098"] {
            let level: Level = try Self.entry(id).level
            let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, level.startPatterns)
            let snapshot: Snapshot = try Self.compiled(level, level.startPatterns, focus)
            let rays: LabyrinthRays = try LabyrinthRays(snapshot, level)
            let elements: [Pickable] = Picking.elementPickables(try Drawn(level, lower: snapshot).pickables,
                                                                level: level)
            var controls: [Int] = []
            for control in TimeLockLabyrinthInputMap.controls(level: level, play: TimeLockLabyrinthPlay(level: level),
                                                              selection: nil, wantedTick: focus) {
                controls.append(control.id)
            }
            #expect(elements.map(\.id) == controls && controls == Array(0..<level.gateCount) + [16], "\(id)")
            // A gate's frame holds door and dial, that of Time the echoes and the rail.
            for element in elements {
                var boxes: [(low: Vec3, high: Vec3)] = []
                for (part, piece) in rays.pieces {
                    let isOwn: Bool
                    switch part {
                    case .slot(let k, _), .hub(let k), .frame(let k), .pane(let k): isOwn = element.id == k
                    case .echo, .rail: isOwn = element.id == 16
                    case .traveler, .sentinel: isOwn = false
                    }
                    if isOwn { boxes.append((piece.low, piece.high)) }
                }
                let expected: LabyrinthPiece = Self.joined(boxes)
                let own: (low: Vec3, high: Vec3) = try #require(Self.box(element), "\(id) \(element.id)")
                let gap: Double = max((own.low - expected.low).length, (own.high - expected.high).length)
                #expect(gap < 1e-6, "\(id) element \(element.id): off by \(gap)")
            }
        }
    }

    @Test func failedCodesPickTheWholeGate() throws {
        let level: Level = try Self.entry("tl-041").level
        let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, level.startPatterns)
        let real: Snapshot = try Self.compiled(level, level.startPatterns, focus)
        // The dial of gate 0 twice in one part: the same picture, but no vertex count its codes can fit.
        var parts: [LabyrinthScenePart] = []
        for part in real.parts {
            guard part.kind == .dial, part.index == 0 else {
                parts.append(part)
                continue
            }
            parts.append(LabyrinthScenePart(kind: .dial, index: 0, role: part.role,
                                            mesh: try Mesh.merged([part.mesh, part.mesh]), records: part.records))
        }
        let forged: Snapshot = Snapshot(
            levelFingerprint: real.levelFingerprint, patterns: real.patterns, tick: real.tick, tier: real.tier,
            detailTier: real.detailTier, parts: parts, path: real.path, sentinels: real.sentinels,
            verdict: real.verdict, readout: real.readout, judgement: real.judgement, vertexCount: real.vertexCount,
            drawCalls: real.drawCalls, boundsCentre: real.boundsCentre, boundsRadius: real.boundsRadius)
        let camera: OrbitCamera = Self.phoneCamera(real)
        let view: LabyrinthView = LabyrinthView(camera, Self.phone)
        let rays: LabyrinthRays = try LabyrinthRays(real, level)
        let whole: Drawn = try Drawn(level, lower: forged)
        var ofGate: [Int] = []
        for id in whole.pickables.map(\.id) where id >= Picking.dialBase && id < Picking.dialBase + 16 {
            ofGate.append(id)
            #expect(Picking.control(id: id, point: Vec3(0, 1, 0), level: level) == .gate(0), "\(id)")
        }
        #expect(ofGate.count == 1, "\(ofGate): the dial is one piece")
        var asked: Int = 0
        for s in 0..<level.loop {
            for k in 0..<2 {
                let piece: LabyrinthPiece = try #require(rays.pieces[.slot(k, s)])
                guard let p = Self.visiblePoint(of: .slot(k, s), piece, rays, view) else { continue }
                asked += 1
                let real: LabyrinthPick = try Drawn(level, lower: real).pick(p, camera: camera)
                #expect(real == .control(.slot(gate: k, slot: s)), "gate \(k) slot \(s)")
                #expect(whole.pick(p, camera: camera) == .control(k == 0 ? .gate(0) : .slot(gate: 1, slot: s)),
                        "gate \(k) slot \(s), codes failed")
            }
        }
        #expect(asked >= 4, "\(asked) visible slots")
    }

    /// The first projected triangle centre of `part` that the ray test names as it.
    static func visiblePoint(of part: LabyrinthPart, _ piece: LabyrinthPiece, _ rays: LabyrinthRays,
                             _ view: LabyrinthView) -> Vec2? {
        for i in stride(from: 0, to: piece.corners.count, by: 3) {
            let middle: Vec3 = (piece.corners[i] + piece.corners[i + 1] + piece.corners[i + 2]) / 3
            guard let p = view.screen(middle), view.holds(p) else { continue }
            if rays.surface(p, view) == part { return p }
        }
        return nil
    }

    @Test func foreignSceneOnlyBlocks() throws {
        let own: Level = try Self.entry("tl-001").level
        let foreign: Level = try Self.entry("tl-026").level
        let snapshot: Snapshot = try Self.compiled(foreign, foreign.startPatterns, 4)
        #expect(Picking.restingPickables(snapshot, level: own).allSatisfy { $0.id == Picking.blockerID })
        let drawn: Drawn = try Drawn(own, lower: snapshot)
        #expect(drawn.pickables.map(\.id) == [Picking.blockerID])
        #expect(Picking.elementPickables(drawn.pickables, level: own).isEmpty)
        let camera: OrbitCamera = Self.phoneCamera(snapshot)
        let view: LabyrinthView = LabyrinthView(camera, Self.phone)
        let rays: LabyrinthRays = try LabyrinthRays(snapshot, foreign)
        for part in [LabyrinthPart.frame(0), .traveler, .echo(0, 0), .slot(0, 0), .rail] {
            let piece: LabyrinthPiece = try #require(rays.pieces[part])
            guard let p = Self.visiblePoint(of: part, piece, rays, view) else { continue }
            #expect(drawn.pick(p, camera: camera) == .blocker, "\(part)")
            #expect(try Drawn(foreign, lower: snapshot).pick(p, camera: camera) == .control(part.control), "\(part)")
        }
        #expect(Picking.control(id: Picking.blockerID, point: Vec3(0, 1, 0), level: own) == nil)
    }

    @Test func targetsOfEveryPick() throws {
        for id in ["tl-001", "tl-061", "tl-098"] {
            let level: Level = try Self.entry(id).level
            var selectable: [LabyrinthControl] = [.traveler]
            for k in 0..<level.gateCount {
                selectable.append(.gate(k))
                for s in 0..<level.loop { selectable.append(.slot(gate: k, slot: s)) }
            }
            for j in 0..<level.sentinelCount { selectable.append(.sentinel(j)) }
            for control in selectable {
                #expect(Picking.target(.control(control), level: level) == .selectable(control), "\(id) \(control)")
            }
            var scrubs: [LabyrinthControl] = [.rail]
            for body in 0...level.sentinelCount {
                for tick in [0, level.horizon] { scrubs.append(.echo(body: body, tick: tick)) }
            }
            for control in scrubs {
                #expect(Picking.target(.control(control), level: level)
                        == .control(control, twist: nil, limit: level.horizon), "\(id) \(control)")
            }
            #expect(Picking.target(.blocker, level: level) == .blocker)
            #expect(Picking.target(.none, level: level) == .empty)
        }
    }

    // MARK: - T-023

    @Test func gateHidesTheSentinel() throws {
        let level: Level = try Self.entry("tl-076").level
        let snapshot: Snapshot = try Self.compiled(level, level.startPatterns, 1)
        let camera: OrbitCamera = Self.phoneCamera(snapshot)
        let view: LabyrinthView = LabyrinthView(camera, Self.phone)
        let cell: Int = TimeLockLabyrinthRun.readout(level, level.startPatterns).ticks[1].cells[1]
        let point: Vec2 = Vec2(204, 505)
        let centre: Vec2 = try #require(view.screen(LabyrinthRays.centre(level, cell, 0.36)))
        #expect((centre - point).length <= 1, "sentinel 0 at \(centre)")
        let rays: LabyrinthRays = try LabyrinthRays(snapshot, level)
        let ray: (origin: Vec3, direction: Vec3) = view.ray(point)
        #expect(rays.pieces[.sentinel(0)]?.entry(ray.origin, ray.direction) != nil, "the sentinel is behind it")
        #expect(rays.surface(point, view)?.control == .slot(gate: 0, slot: 2))
        #expect(try Drawn(level, lower: snapshot).pick(point, camera: camera) == .control(.slot(gate: 0, slot: 2)))
    }

    @Test func drawnTravelerIsPicked() throws {
        let entry: LabyrinthCurriculumEntry = try Self.entry("tl-026")
        let lower: Snapshot = try Self.compiled(entry.level, entry.target, 5)
        let upper: Snapshot = try Self.compiled(entry.level, entry.target, 6)
        let camera: OrbitCamera = Self.phoneCamera(lower)
        let middle: Vec2 = Vec2(236, 456)
        var points: [Vec2] = [middle]
        for i in 0..<8 {
            let turn: Double = Double(i) * Double.pi / 4
            points.append(middle + Vec2(cos(turn), sin(turn)) * 4)
        }
        let moving: Drawn = try Drawn(entry.level, lower: lower, upper: upper, frame: 9, length: 18)
        for (index, p) in points.enumerated() {
            #expect(moving.pick(p, camera: camera) == .control(.traveler), "half-way, point \(index)")
        }
        // Neither picture at rest has the traveler there.
        for snapshot in [lower, upper] {
            let resting: Drawn = try Drawn(entry.level, lower: snapshot)
            for (index, p) in points.enumerated() {
                #expect(resting.pick(p, camera: camera) != .control(.traveler), "tick \(snapshot.tick), \(index)")
            }
            #expect(Self.gate(resting.pick(middle, camera: camera)) == 0, "tick \(snapshot.tick)")
        }
    }

    /// The gate of a pick of a gate or one of its slots.
    static func gate(_ pick: LabyrinthPick) -> Int? {
        switch pick {
        case .control(.gate(let k)), .control(.slot(gate: let k, slot: _)): return k
        default: return nil
        }
    }

    @Test func latticeAgreesWithTheRayTest() throws {
        for id in ["tl-001", "tl-026", "tl-081"] {
            let level: Level = try Self.entry(id).level
            let focus: Int = TimeLockLabyrinthSceneCompiler.focusTick(level, level.startPatterns)
            let snapshot: Snapshot = try Self.compiled(level, level.startPatterns, focus)
            let camera: OrbitCamera = Self.phoneCamera(snapshot)
            let view: LabyrinthView = LabyrinthView(camera, Self.phone)
            let rays: LabyrinthRays = try LabyrinthRays(snapshot, level)
            let drawn: Drawn = try Drawn(level, lower: snapshot)
            let outlines: [LabyrinthPart: LabyrinthOutline] = rays.outlines(view)
            var same: Int = 0
            var hits: Int = 0
            var near: Int = 0
            for p in try rays.lattice(view) {
                let expected: LabyrinthPart? = rays.answer(p, view, outlines)
                let found: LabyrinthPick = drawn.pick(p, camera: camera)
                let wanted: LabyrinthPick = expected.map { .control($0.control) } ?? .none
                #expect(found == wanted, "\(id) at (\(p.x), \(p.y))")
                if found == wanted { same += 1 }
                if rays.surface(p, view) != nil { hits += 1 } else if expected != nil { near += 1 }
            }
            print("PROBE tl-lattice \(id) \(same) of 64 surface \(hits) near \(near)")
            #expect(same == 64 && hits > 0 && near > 0, "\(id)")
        }
    }

    @Test func panePickedOnlyWhereDrawn() throws {
        var asked: [Bool: Int] = [:]
        for id in ["tl-026", "tl-061", "tl-081"] {
            let level: Level = try Self.entry(id).level
            let patterns: LabyrinthPatterns = level.startPatterns
            for k in 0..<level.gateCount {
                var done: Set<Bool> = []
                for tick in 0..<level.horizon {
                    let opens: Bool = patterns.isOpen(k, atTick: tick + 1, loop: level.loop)
                    guard patterns.isOpen(k, atTick: tick, loop: level.loop) != opens, !done.contains(opens),
                          let camera = Self.clearCamera(level, patterns, k, tick) else { continue }
                    done.insert(opens)
                    asked[opens, default: 0] += 1
                    try Self.askHalfPane(level, patterns, k, tick, camera)
                }
            }
        }
        #expect(asked[true] ?? 0 >= 2 && asked[false] ?? 0 >= 2, "opening and closing panes: \(asked)")
    }

    /// A camera 1.4 in front of the door of gate `k`, level with its middle, on a side where no body stands in the next
    /// cell at either end of the step after `tick` and no other door; nil when neither side is free.
    static func clearCamera(_ level: Level, _ patterns: LabyrinthPatterns, _ k: Int, _ tick: Int) -> OrbitCamera? {
        let here: Int = level.route[level.gateIndices[k]]
        let before: Int = level.route[level.gateIndices[k] - 1]
        let alongX: Bool = here / level.columns == before / level.columns
        let gate: Vec3 = LabyrinthRays.gateCentre(level, k, 0.50)
        let ticks: [LabyrinthTick] = TimeLockLabyrinthRun.readout(level, patterns).ticks
        var others: [Int] = ticks[tick].cells + ticks[tick + 1].cells
        for index in level.gateIndices where level.route[index] != here { others.append(level.route[index]) }
        for turn in [0, Double.pi] {
            let camera: OrbitCamera = OrbitCamera(target: gate, distance: 1.4, yaw: turn + (alongX ? Double.pi / 2 : 0),
                                                  pitch: 0)
            let next: Vec3 = gate + (camera.eye - gate) * (1 / 1.4)
            var isFree: Bool = true
            for cell in others where (LabyrinthRays.centre(level, cell, 0.50) - next).length < 0.9 { isFree = false }
            if isFree { return camera }
        }
        return nil
    }

    /// Looks straight at the pane of gate `k` half-way through its change after `tick`: the upper half of the opening
    /// is the pane, the lower half is not.
    static func askHalfPane(_ level: Level, _ patterns: LabyrinthPatterns, _ k: Int, _ tick: Int,
                            _ camera: OrbitCamera) throws {
        let lower: Snapshot = try compiled(level, patterns, tick, tier: 3)
        let upper: Snapshot = try compiled(level, patterns, tick + 1, tier: 3)
        let tag: String = "\(level.id) gate \(k) tick \(tick)"
        // The frame of a long step whose drawn height is nearest one half.
        var best: (frame: Int, closure: Double) = (0, 9)
        for frame in 60..<100 {
            let blend: TickBlend = try #require(TickBlend(from: tick, to: tick + 1, frame: frame, length: 100))
            let share: Double = LabyrinthShading.doorShare(LabyrinthPresent(blend: blend).share, look: look)
            if abs(share - 0.5) < abs(best.closure - 0.5) { best = (frame, share) }
        }
        let half: Drawn = try Drawn(level, lower: lower, upper: upper, frame: best.frame, length: 100)
        best.closure = half.states.closure[k]
        try #require(abs(best.closure - 0.5) < 0.1, "\(tag): closure \(best.closure)")
        let view: LabyrinthView = LabyrinthView(camera, phone)
        // The opening is y 0.16 … 0.84; the pane hangs from its top.
        let edge: Double = 0.84 - 0.68 * best.closure
        for (y, isDrawn) in [(0.80, true), (edge + 0.04, true), (edge - 0.04, false), (0.24, false)] {
            let p: Vec2 = try #require(view.screen(LabyrinthRays.gateCentre(level, k, y)))
            var hits: Bool = false
            for pickable in half.pickables where pickable.id == Picking.paneBase + k {
                let ray: (origin: Vec3, direction: Vec3) = view.ray(p)
                hits = piece(pickable)?.entry(ray.origin, ray.direction) != nil
            }
            #expect(hits == isDrawn, "\(tag): the pane at height \(y)")
            if y == 0.80 { #expect(half.pick(p, camera: camera) == .control(.gate(k)), "\(tag)") }
            if y == 0.24 { #expect(half.pick(p, camera: camera) != .control(.gate(k)), "\(tag): rolled up") }
        }
    }
}
