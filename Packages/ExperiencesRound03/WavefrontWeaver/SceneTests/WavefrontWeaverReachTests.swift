// WavefrontWeaverReachTests — feature R03-G18-06 T-R03G1806-019, 021, 025, 029 (agent J) (FR-R03G1806-002, 003, 004;
// SC-R03G1806-002; spec §Edge Cases, §Counterexamples 1 and 3; research D4, D5, D6; contract
// specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Picking). Host tests of the pickable pieces,
// the touch query, the direction chooser and the ring of a dial, with the proof that every source can be touched.
//
// Data: the 100 stored levels and the 515 states of their stored solutions (`WavefrontWeaverField.applied` step by
// step). The camera is the one the controller starts with: the authored view of the level's start scene, framed for the
// view's aspect. Scenes are compiled at the lowest detail (tier 3) unless a test says otherwise.
//
// The expected side is written here and calls neither the picker nor the chooser:
//   - `centre`: the cell layout of R03-G18-04 written again;
//   - `Oracle`: a two-sided ray test over every triangle of sources, marks, rocks and beads (`SceneTestGeometry`),
//     nearest in depth; without a hit the source whose projected triangles come nearest within the radius, then the
//     mark. A triangle of the marks or nodes part belongs to the cell its centre lies in;
//   - `role`: what a source can do, from the level's `anchored` and `locked` lists;
//   - `angleRule`: the direction rule with `atan2`, where the chooser compares cosines.
// `PickableSampling` only proposes points to touch; the answer at a point is always the real pick.
//
// Counts are printed as `PROBE ww-reach …` lines. The figures 1,016 pairs, 25 of two controls, and 2,742 directions per
// view are facts of the stored curriculum; that all of them are read right was a prediction of the planning model.
//
// Explicit types, plain loops, no time assertion, no random draw.
import Dispatch
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore
@testable import WavefrontWeaverScene

@Suite("WavefrontWeaverReach")
struct WavefrontWeaverReachTests {
    typealias Level = WavefrontWeaverLevel
    typealias Snapshot = WavefrontSceneSnapshot
    typealias Picking = WavefrontWeaverPicking
    typealias Chooser = WeaveStepChooser

    // MARK: Constants

    static let phone: Vec2 = Vec2(390, 844)
    static let tablet: Vec2 = Vec2(1024, 768)
    static let landscape: Vec2 = Vec2(844, 390)
    static let touchRadius: Double = 22
    /// The lowest detail row.
    static let lowest: Int = 3
    /// The three levels of SC-R03G1806-002.
    static let fixtureLevels: [String] = ["ww-001", "ww-061", "ww-081"]
    /// The seven levels whose one source both moves and turns or holds such a source (spec §Edge Cases).
    static let twoControlLevels: [String] = [
        "ww-026", "ww-027", "ww-028", "ww-031", "ww-032", "ww-035", "ww-038",
    ]

    enum FixtureError: Error { case missing(String) }

    // MARK: Levels, states and views

    static let entries: Result<[WeaveCurriculumEntry], any Error> = loadEntries()

    static func loadEntries() -> Result<[WeaveCurriculumEntry], any Error> {
        do { return .success(try WavefrontWeaverCurriculum.load().entries) } catch { return .failure(error) }
    }

    static func entry(_ id: String) throws -> WeaveCurriculumEntry {
        for entry in try entries.get() where entry.level.id == id { return entry }
        throw FixtureError.missing(id)
    }

    /// The states of an entry's stored solution, the start first.
    static func states(_ entry: WeaveCurriculumEntry) throws -> [WeaveState] {
        var out: [WeaveState] = [entry.level.startState]
        for move in entry.moves {
            let last: WeaveState = out[out.count - 1]
            guard let next = WavefrontWeaverField.applied(entry.level, last, move) else {
                throw FixtureError.missing("a legal step of \(entry.level.id)")
            }
            out.append(next)
        }
        return out
    }

    /// A camera and viewport.
    struct View: Sendable {
        let camera: OrbitCamera
        let viewport: Vec2

        /// The controller's first view of a level whose start scene is `start`.
        init(start: Snapshot, viewport: Vec2) {
            let framer: SphereFramer = SphereFramer(centre: start.boundsCentre, radius: start.boundsRadius,
                                                    aspect: viewport.x / viewport.y)
            self.init(camera: framer.camera(orbit: framer.initialOrbit), viewport: viewport)
        }

        init(camera: OrbitCamera, viewport: Vec2) {
            self.camera = camera
            self.viewport = viewport
        }

        func screen(_ world: Vec3) -> Vec2? { SceneTestGeometry.screen(world, camera, viewport) }

        func holds(_ point: Vec2) -> Bool { SceneTestGeometry.inside(point, viewport, margin: 1) }

        func pick(_ point: Vec2, _ pickables: [Pickable], _ level: Level) -> WeavePick {
            WavefrontWeaverPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                        level: level, touchRadius: WavefrontWeaverReachTests.touchRadius)
        }
    }

    /// One stored level with its start scene at the lowest detail and the states of its solution.
    struct Case: Sendable {
        let level: Level
        let start: Snapshot
        let states: [WeaveState]
    }

    static let cases: Result<[Case], any Error> = loadCases()

    static func loadCases() -> Result<[Case], any Error> {
        do {
            var out: [Case] = []
            for entry in try entries.get() {
                let start: Snapshot = try WavefrontWeaverSceneCompiler.compile(
                    entry.level, state: entry.level.startState, tier: lowest)
                out.append(Case(level: entry.level, start: start, states: try states(entry)))
            }
            return .success(out)
        } catch { return .failure(error) }
    }

    static func stored(_ id: String) throws -> Case {
        for stored in try cases.get() where stored.level.id == id { return stored }
        throw FixtureError.missing(id)
    }

    // MARK: The expected side

    /// The world centre of a cell, the layout rule of R03-G18-04 written again.
    static func centre(_ level: Level, _ cell: GridPoint) -> Vec3 {
        let x: Double = Double(cell.x) - Double(level.size[0] - 1) / 2
        let z: Double = Double(level.size[1] - 1) / 2 - Double(cell.y)
        return Vec3(x, 0.70 + Double(cell.z), z)
    }

    static func point(_ cell: [Int]) throws -> GridPoint {
        try #require(cell.count == 3)
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    /// What source `k` can do: "move", "turn", "both" or "none".
    static func role(_ level: Level, _ k: Int) -> String {
        let anchored: Bool = level.anchored.contains(k)
        let locked: Bool = level.locked.contains(k)
        if anchored { return locked ? "none" : "turn" }
        return locked ? "move" : "both"
    }

    /// The controls a touch on source `k` may give: one, or ball and dial.
    static func controls(_ level: Level, _ k: Int) -> [WeaveControl] {
        switch role(level, k) {
        case "move": return [.ball(k)]
        case "turn": return [.dial(k)]
        case "both": return [.ball(k), .dial(k)]
        default: return [.fixed(k)]
        }
    }

    /// The owner of a triangle in the ray test.
    enum Owner: Hashable {
        case source(Int)
        case mark(WeaveMark)
        case rock
        /// A bead in a cell without a mark.
        case bead
        case shell
    }

    /// The triangles of one owner, boxed.
    struct Piece {
        let owner: Owner
        var corners: [Vec3] = []
        var low: Vec3 = Vec3(1e9, 1e9, 1e9)
        var high: Vec3 = Vec3(-1e9, -1e9, -1e9)

        init(_ owner: Owner) { self.owner = owner }

        mutating func add(_ p: Vec3) {
            corners.append(p)
            low = Vec3(min(low.x, p.x - 1e-6), min(low.y, p.y - 1e-6), min(low.z, p.z - 1e-6))
            high = Vec3(max(high.x, p.x + 1e-6), max(high.y, p.y + 1e-6), max(high.z, p.z + 1e-6))
        }

        /// The nearest entry of the ray `o + t · d`.
        func entry(_ o: Vec3, _ d: Vec3) -> Double? {
            guard SceneTestGeometry.rayHitsBox(o, d, low, high) else { return nil }
            var best: Double?
            for i in stride(from: 0, to: corners.count, by: 3) {
                let t: Double? = SceneTestGeometry.triangleEntry(o, d, corners[i], corners[i + 1], corners[i + 2])
                if let t, t < best ?? Double.infinity { best = t }
            }
            return best
        }

        /// The projected corners in `view`, nil behind the camera.
        func projected(_ view: View) -> [Vec2?] {
            var points: [Vec2?] = []
            for corner in corners { points.append(view.screen(corner)) }
            return points
        }

        /// The distance from `p` to the nearest of the projected triangles `points`, for a `p` outside all of them.
        static func screenDistance(_ p: Vec2, _ points: [Vec2?]) -> Double {
            var best: Double = Double.infinity
            for i in stride(from: 0, to: points.count, by: 3) {
                guard let a = points[i], let b = points[i + 1], let c = points[i + 2] else { continue }
                best = min(best, segment(p, a, b))
                best = min(best, segment(p, b, c))
                best = min(best, segment(p, c, a))
            }
            return best
        }

        static func segment(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> Double {
            let span: Vec2 = b - a
            let square: Double = span.dot(span)
            let u: Double = square > 0 ? min(1, max(0, (p - a).dot(span) / square)) : 0
            return (p - (a + span * u)).length
        }

        /// The centres of its triangles.
        var centres: [Vec3] {
            var out: [Vec3] = []
            for i in stride(from: 0, to: corners.count, by: 3) {
                out.append((corners[i] + corners[i + 1] + corners[i + 2]) / 3)
            }
            return out
        }
    }

    /// The ray test of one scene.
    struct Oracle {
        var pieces: [Piece] = []
        /// The shells, kept apart: never an answer.
        var shells: [Piece] = []
        /// The mark cells, in the order targets, forbidden cells.
        var marks: [(cell: GridPoint, mark: WeaveMark)] = []

        init(_ snapshot: Snapshot, _ level: Level) throws {
            for (i, cell) in level.targetCells.enumerated() {
                marks.append((cell: try WavefrontWeaverReachTests.point(cell), mark: .target(i)))
            }
            for (i, cell) in level.forbiddenCells.enumerated() {
                marks.append((cell: try WavefrontWeaverReachTests.point(cell), mark: .forbidden(i)))
            }
            for part in snapshot.parts {
                switch part.kind {
                case .ground: continue
                case .shells:
                    var piece: Piece = Piece(.shell)
                    for index in part.mesh.indices { piece.add(part.mesh.positions[Int(index)]) }
                    shells.append(piece)
                case .source, .rocks:
                    var piece: Piece = Piece(part.kind == .rocks ? .rock : .source(part.index))
                    for index in part.mesh.indices { piece.add(part.mesh.positions[Int(index)]) }
                    pieces.append(piece)
                case .marks, .nodes:
                    try split(part.mesh, level, isMarks: part.kind == .marks)
                }
            }
        }

        /// Gives each triangle of a merged part to the mark of the cell its centre lies in.
        mutating func split(_ mesh: Mesh, _ level: Level, isMarks: Bool) throws {
            var own: [Owner: Piece] = [:]
            for i in stride(from: 0, to: mesh.indices.count, by: 3) {
                let a: Vec3 = mesh.positions[Int(mesh.indices[i])]
                let b: Vec3 = mesh.positions[Int(mesh.indices[i + 1])]
                let c: Vec3 = mesh.positions[Int(mesh.indices[i + 2])]
                let middle: Vec3 = (a + b + c) / 3
                var owner: Owner = .bead
                for entry in marks {
                    let gap: Vec3 = middle - WavefrontWeaverReachTests.centre(level, entry.cell)
                    if abs(gap.x) < 0.5, abs(gap.y) < 0.5, abs(gap.z) < 0.5 { owner = .mark(entry.mark) }
                }
                if isMarks { try #require(owner != .bead, "a ring or frame outside every mark's cell") }
                var piece: Piece = own[owner] ?? Piece(owner)
                for p in [a, b, c] { piece.add(p) }
                own[owner] = piece
            }
            for piece in own.values { pieces.append(piece) }
        }

        /// The nearest entry among `list` on the ray through `p`.
        static func nearest(_ list: [Piece], _ p: Vec2, _ view: View) -> (owner: Owner, distance: Double)? {
            let ndc: Vec2 = Vec2(2 * p.x / view.viewport.x - 1, 1 - 2 * p.y / view.viewport.y)
            let aspect: Double = view.viewport.x / view.viewport.y
            let ray: (origin: Vec3, direction: Vec3) = view.camera.ray(ndc: ndc, aspect: aspect)
            var best: (owner: Owner, distance: Double)?
            for piece in list {
                guard let t = piece.entry(ray.origin, ray.direction) else { continue }
                if t < best?.distance ?? Double.infinity { best = (piece.owner, t) }
            }
            return best
        }

        /// What a touch at `p` means, and whether it is a near miss; nil for nothing. `projected` holds the projected
        /// corners of every piece in `view`.
        func answer(_ p: Vec2, _ view: View, projected: [[Vec2?]], radius: Double)
            -> (owner: Owner, isNearMiss: Bool)? {
            if let hit = Self.nearest(pieces, p, view) { return (hit.owner, false) }
            var source: (owner: Owner, distance: Double)?
            var mark: (owner: Owner, distance: Double)?
            for (piece, points) in zip(pieces, projected) {
                switch piece.owner {
                case .source:
                    let d: Double = Piece.screenDistance(p, points)
                    if d <= radius, d < source?.distance ?? Double.infinity { source = (piece.owner, d) }
                case .mark:
                    let d: Double = Piece.screenDistance(p, points)
                    if d <= radius, d < mark?.distance ?? Double.infinity { mark = (piece.owner, d) }
                case .rock, .bead, .shell: continue
                }
            }
            if let source { return (source.owner, true) }
            if let mark { return (mark.owner, true) }
            return nil
        }
    }

    /// The pick an owner must give in a level without a two-control source.
    static func expected(_ owner: Owner?, _ level: Level) throws -> WeavePick {
        switch owner {
        case .source(let k):
            let list: [WeaveControl] = controls(level, k)
            try #require(list.count == 1)
            return .control(list[0])
        case .mark(let mark): return .control(.mark(mark))
        case .rock, .bead: return .blocker
        case .shell, nil: return .none
        }
    }

    // MARK: Pickables and controls (T-R03G1806-019)

    @Test func pickablesCoverEverySourceAndMark() throws {
        var most: Int = 0
        for stored in try Self.cases.get() {
            let level: Level = stored.level
            var ids: [Int] = []
            var elements: [Int] = []
            for k in 0..<level.sourceCells.count {
                ids += [100 + k, 200 + k]
                elements.append(100 + k)
            }
            for i in 0..<level.targetCells.count {
                ids.append(400 + i)
                elements.append(400 + i)
            }
            for i in 0..<level.forbiddenCells.count {
                ids.append(500 + i)
                elements.append(500 + i)
            }
            if !level.rockCells.isEmpty { ids.append(900) }
            if !stored.start.nodes.isEmpty { ids.append(901) }
            let pickables: [Pickable] = Picking.pickables(stored.start, level: level)
            #expect(pickables.map(\.id).sorted() == ids.sorted(), "\(level.id)")
            most = max(most, pickables.count)
            // Every triangle of the sources, marks, rocks and beads is there once: nothing of a shell or the bed.
            var drawn: Int = 0
            for part in stored.start.parts where part.kind != .shells && part.kind != .ground {
                drawn += part.mesh.triangleCount
            }
            var held: Int = 0
            for pickable in pickables {
                guard case .mesh(let mesh) = pickable.shape else { throw FixtureError.missing("mesh \(pickable.id)") }
                held += mesh.triangleCount
                if pickable.id < 300 { try Self.checkPiece(pickable.id, mesh, level) }
            }
            #expect(held == drawn, "\(level.id)")
            let framed: [Pickable] = Picking.elementPickables(stored.start, level: level)
            #expect(framed.map(\.id).sorted() == elements.sorted(), "\(level.id)")
            for pickable in framed { try Self.checkFrame(pickable, level) }
        }
        print("PROBE ww-reach pickables-most \(most)")
        #expect(most <= 16)
    }

    /// The body lies within 0.25 of its source's centre (ball 0.18; bevelled cube at most 0.24), ring and hand beyond.
    static func checkPiece(_ id: Int, _ mesh: Mesh, _ level: Level) throws {
        let middle: Vec3 = centre(level, try point(level.sourceCells[id % 100]))
        var nearest: Double = Double.infinity
        var farthest: Double = 0
        for index in mesh.indices {
            let gap: Double = (mesh.positions[Int(index)] - middle).length
            nearest = min(nearest, gap)
            farthest = max(farthest, gap)
        }
        #expect(id < 200 ? farthest < 0.25 : nearest > 0.25, "\(level.id) \(id): \(nearest) … \(farthest)")
    }

    /// An element's bounds lie round its own cell and inside it.
    static func checkFrame(_ pickable: Pickable, _ level: Level) throws {
        let cells: [[Int]]
        switch pickable.id / 100 {
        case 1: cells = level.sourceCells
        case 4: cells = level.targetCells
        default: cells = level.forbiddenCells
        }
        let middle: Vec3 = centre(level, try point(cells[pickable.id % 100]))
        let low: Vec3
        let high: Vec3
        switch pickable.shape {
        case .box(let a, let b): (low, high) = (a, b)
        case .mesh(let mesh):
            guard case .box(let a, let b) = mesh.bounds else { throw FixtureError.missing("bounds") }
            (low, high) = (a, b)
        default: throw FixtureError.missing("a box or mesh")
        }
        let a: Vec3 = low - middle
        let b: Vec3 = high - middle
        #expect(min(a.x, min(a.y, a.z)) >= -0.5 && max(b.x, max(b.y, b.z)) <= 0.5, "\(level.id) \(pickable.id)")
        #expect(a.x < -0.15 && b.x > 0.15 && a.z < -0.15 && b.z > 0.15, "\(level.id) \(pickable.id)")
    }

    @Test func failedCodesGiveAWholeSource() throws {
        // One source of each kind: both controls, turn only, move only, fixed.
        let levels: [String] = ["ww-026", "ww-001", "ww-021", "ww-062"]
        let answers: [WeaveControl] = [.ball(0), .dial(0), .ball(0), .fixed(0)]
        for (id, answer) in zip(levels, answers) {
            let stored: Case = try Self.stored(id)
            let forged: Snapshot = Self.forgingSource0(stored.start)
            let part: WavefrontScenePart = try #require(forged.parts.first { $0.kind == .source && $0.index == 0 })
            let reason: WeaveLookError? = WeavePartCodes.coded(part, snapshot: forged, level: stored.level).reason
            try #require(reason != nil, "the forged part must fail its codes")
            let pickables: [Pickable] = Picking.pickables(forged, level: stored.level)
            var own: [Int] = []
            for pickable in pickables where pickable.id < 400 && pickable.id % 100 == 0 { own.append(pickable.id) }
            #expect(own == [300], "\(id)")
            // Whatever is touched of it, body, ring or hand, the answer is the same.
            let view: View = View(start: stored.start, viewport: Self.phone)
            let oracle: Oracle = try Oracle(stored.start, stored.level)
            var touched: Int = 0
            for world in PickableSampling.centroids(of: part.mesh, limit: 100) {
                guard let p = view.screen(world), view.holds(p) else { continue }
                guard Oracle.nearest(oracle.pieces, p, view)?.owner == .source(0) else { continue }
                touched += 1
                #expect(view.pick(p, pickables, stored.level) == .control(answer), "\(id)")
            }
            #expect(touched >= 20, "\(id)")
        }
    }

    /// `snapshot` with one vertex more on source 0's part, so that its runs no longer add up.
    static func forgingSource0(_ snapshot: Snapshot) -> Snapshot {
        var parts: [WavefrontScenePart] = []
        for part in snapshot.parts {
            guard part.kind == .source, part.index == 0, let position = part.mesh.positions.last,
                  let normal = part.mesh.normals.last, let uv = part.mesh.uvs.last else {
                parts.append(part)
                continue
            }
            var mesh: Mesh = part.mesh
            mesh.positions.append(position)
            mesh.normals.append(normal)
            mesh.uvs.append(uv)
            parts.append(WavefrontScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh,
                                            records: part.records))
        }
        return Snapshot(levelFingerprint: snapshot.levelFingerprint, state: snapshot.state, tier: snapshot.tier,
                        detailTier: snapshot.detailTier, parts: parts, sources: snapshot.sources,
                        shells: snapshot.shells, targets: snapshot.targets, forbidden: snapshot.forbidden,
                        nodes: snapshot.nodes, intensities: snapshot.intensities, judgement: snapshot.judgement,
                        vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls,
                        boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    @Test func controlTable() throws {
        var counts: [String: Int] = [:]
        var both: [String] = []
        for stored in try Self.cases.get() {
            let level: Level = stored.level
            let sources: Int = level.sourceCells.count
            for k in 0..<sources {
                let role: String = Self.role(level, k)
                counts[role, default: 0] += 1
                if role == "both" { both.append(level.id) }
                let list: [WeaveControl] = Self.controls(level, k)
                #expect(Picking.control(source: k, onDial: false, level: level) == list[0], "\(level.id) \(k)")
                #expect(Picking.control(source: k, onDial: true, level: level) == list[list.count - 1],
                        "\(level.id) \(k)")
            }
            for k in [-1, sources, 100] {
                #expect(Picking.control(source: k, onDial: false, level: level) == nil)
                #expect(Picking.control(source: k, onDial: true, level: level) == nil)
            }
            #expect(Picking.cell(of: .target(level.targetCells.count), level: level) == nil)
            #expect(Picking.cell(of: .forbidden(-1), level: level) == nil)
            for (i, cell) in level.targetCells.enumerated() {
                #expect(Picking.cell(of: .target(i), level: level) == (try Self.point(cell)))
            }
            for (i, cell) in level.forbiddenCells.enumerated() {
                #expect(Picking.cell(of: .forbidden(i), level: level) == (try Self.point(cell)))
            }
        }
        #expect(counts == ["move": 91, "turn": 53, "both": 7, "none": 18])
        #expect(both == Self.twoControlLevels)
    }

    @Test func beadReadsAsTheMarkOfItsCell() throws {
        // The last state of every solution lights its targets; the start of ww-058 burns a forbidden cell.
        var scenes: [(stored: Case, state: WeaveState)] = [(stored: try Self.stored("ww-058"),
                                                            state: try Self.stored("ww-058").level.startState)]
        for stored in try Self.cases.get() {
            scenes.append((stored: stored, state: try #require(stored.states.last)))
        }
        var seen: [String: Int] = ["target": 0, "forbidden": 0, "unmarked": 0]
        for scene in scenes {
            let level: Level = scene.stored.level
            let snapshot: Snapshot = try WavefrontWeaverSceneCompiler.compile(level, state: scene.state,
                                                                              tier: Self.lowest)
            let pickables: [Pickable] = Picking.pickables(snapshot, level: level)
            guard let nodes = pickables.first(where: { $0.id == 901 }), case .mesh(let mesh) = nodes.shape else {
                throw FixtureError.missing("beads of \(level.id)")
            }
            let view: View = View(start: scene.stored.start, viewport: Self.phone)
            let oracle: Oracle = try Oracle(snapshot, level)
            // The other pieces, to know that the bead itself is met first.
            var others: [Piece] = []
            for part in snapshot.parts where part.kind == .source || part.kind == .rocks || part.kind == .marks {
                var piece: Piece = Piece(.rock)
                for index in part.mesh.indices { piece.add(part.mesh.positions[Int(index)]) }
                others.append(piece)
            }
            for world in PickableSampling.centroids(of: mesh, limit: 8 * snapshot.nodes.count) {
                guard let p = view.screen(world), view.holds(p),
                      let first = Oracle.nearest(oracle.pieces, p, view) else { continue }
                if let other = Oracle.nearest(others, p, view), other.distance <= first.distance { continue }
                let answer: WeavePick = view.pick(p, pickables, level)
                #expect(answer == (try Self.expected(first.owner, level)), "\(level.id)")
                switch first.owner {
                case .mark(.target): seen["target", default: 0] += 1
                case .mark(.forbidden): seen["forbidden", default: 0] += 1
                default: seen["unmarked", default: 0] += 1
                }
            }
        }
        print("PROBE ww-reach beads \(seen.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        for (kind, count) in seen { #expect(count > 0, "no visible bead: \(kind)") }
    }

    // MARK: The direction chooser (T-R03G1806-021)

    /// One direction of a movable source in one state of a stored solution.
    struct Direction: Sendable {
        /// Level, state and source, for messages.
        let name: String
        let axis: LatticeAxis
        /// The drawn step of `axis`, measured here.
        let step: Vec2
        /// Every candidate direction of the source, measured here, in axis order.
        let all: [WeaveDrawnStep]
        /// The chooser's own candidates.
        let candidates: [WeaveDrawnStep]
    }

    static let views: [Vec2] = [phone, tablet, landscape]
    static let directions: Result<[[Direction]], any Error> = loadDirections()

    static func loadDirections() -> Result<[[Direction]], any Error> {
        do {
            var out: [[Direction]] = []
            for viewport in views {
                var list: [Direction] = []
                for stored in try cases.get() {
                    let view: View = View(start: stored.start, viewport: viewport)
                    for (index, state) in stored.states.enumerated() {
                        for k in 0..<state.positions.count where !stored.level.anchored.contains(k) {
                            let all: [WeaveDrawnStep] = try drawnSteps(stored.level, state.positions[k], view)
                            let own: [WeaveDrawnStep] = Chooser.candidates(
                                source: k, state: state, level: stored.level, viewport: viewport,
                                camera: view.camera)
                            for entry in all {
                                list.append(Direction(name: "\(stored.level.id) state \(index) s\(k)", axis: entry.axis,
                                                      step: entry.step, all: all, candidates: own))
                            }
                        }
                    }
                }
                out.append(list)
            }
            return .success(out)
        } catch { return .failure(error) }
    }

    /// The drawn step of both directions of every axis longer than one cell, however short.
    static func drawnSteps(_ level: Level, _ cell: GridPoint, _ view: View) throws -> [WeaveDrawnStep] {
        let start: Vec2 = try #require(view.screen(centre(level, cell)))
        let units: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]
        var out: [WeaveDrawnStep] = []
        for (raw, unit) in units.enumerated() where level.size[raw % 3] > 1 {
            let next: GridPoint = GridPoint(x: cell.x + unit[0], y: cell.y + unit[1], z: cell.z + unit[2])
            let end: Vec2 = try #require(view.screen(centre(level, next)))
            out.append(WeaveDrawnStep(axis: try #require(LatticeAxis(rawValue: raw)), step: end - start))
        }
        return out
    }

    /// FR-R03G1806-003 with angles: the smallest angle wins, a tie goes to the lower axis, and the displacement along
    /// it must reach the larger of `fraction` of the step and 10 points.
    static func angleRule(_ d: Vec2, _ steps: [WeaveDrawnStep], fraction: Double) -> LatticeAxis? {
        var best: (axis: LatticeAxis, angle: Double, length: Double)?
        for entry in steps where hypot(entry.step.x, entry.step.y) >= 8 {
            var angle: Double = abs(atan2(d.y, d.x) - atan2(entry.step.y, entry.step.x))
            if angle > Double.pi { angle = 2 * Double.pi - angle }
            if let current = best, angle >= current.angle - 1e-9 { continue }
            best = (entry.axis, angle, hypot(entry.step.x, entry.step.y))
        }
        guard let best else { return nil }
        let along: Double = hypot(d.x, d.y) * cos(best.angle)
        return along >= max(fraction * best.length, 10) - 1e-6 ? best.axis : nil
    }

    /// Reads one drag of every direction of every view and prints how many were read as `wanted`.
    static func readDrags(_ title: String, perView: Int, drags: (Direction) -> [Vec2],
                          wanted: (Direction) -> LatticeAxis?) throws {
        for (viewport, list) in zip(views, try directions.get()) {
            var right: Int = 0
            var total: Int = 0
            for direction in list {
                for drag in drags(direction) {
                    total += 1
                    let answer: LatticeAxis? = Chooser.axis(drag, among: direction.candidates, moveFraction: 0.5)
                    let rule: LatticeAxis? = angleRule(drag, direction.all, fraction: 0.5)
                    if answer == wanted(direction) && answer == rule {
                        right += 1
                    } else {
                        Issue.record("\(direction.name) \(direction.axis): \(String(describing: answer))")
                    }
                }
            }
            print("PROBE ww-reach \(title) \(Int(viewport.x))x\(Int(viewport.y)) \(right) of \(total)")
            #expect(right == total)
            #expect(total == perView)
        }
    }

    @Test func straightDragsReadRight() throws {
        try Self.readDrags("straight", perView: 10_968, drags: { (direction: Direction) -> [Vec2] in
            var out: [Vec2] = []
            for factor in [1.0, 1.5, 2.0, 3.0] { out.append(direction.step * factor) }
            return out
        }, wanted: { (direction: Direction) -> LatticeAxis? in direction.axis })
    }

    @Test func turnedDragsReadRight() throws {
        try Self.readDrags("turned", perView: 10_968, drags: { (direction: Direction) -> [Vec2] in
            var out: [Vec2] = []
            for degrees in [-8.0, -5.0, 5.0, 8.0] {
                let angle: Double = degrees * Double.pi / 180
                let step: Vec2 = direction.step
                out.append(Vec2(step.x * cos(angle) - step.y * sin(angle), step.x * sin(angle) + step.y * cos(angle)))
            }
            return out
        }, wanted: { (direction: Direction) -> LatticeAxis? in direction.axis })
    }

    @Test func dragsUnderTheThresholdGiveNothing() throws {
        try Self.readDrags("one-point-short", perView: 2_742, drags: { (direction: Direction) -> [Vec2] in
            let length: Double = direction.step.length
            return [direction.step * ((max(0.5 * length, 10) - 1) / length)]
        }, wanted: { (_: Direction) -> LatticeAxis? in nil })
        // The same drag at the bound itself is read.
        try Self.readDrags("at-the-bound", perView: 2_742, drags: { (direction: Direction) -> [Vec2] in
            let length: Double = direction.step.length
            return [direction.step * (max(0.5 * length, 10) / length)]
        }, wanted: { (direction: Direction) -> LatticeAxis? in direction.axis })
    }

    @Test func shortStepsAndTies() throws {
        // Over the orbit's range: exactly the directions drawn at least 8 points long are candidates.
        var short: Int = 0
        var total: Int = 0
        for id in ["ww-001", "ww-021", "ww-061", "ww-081"] {
            let stored: Case = try Self.stored(id)
            let authored: OrbitCamera = View(start: stored.start, viewport: Self.phone).camera
            for turn in 0..<24 {
                for tilt in -4...4 {
                    var camera: OrbitCamera = authored
                    camera.yaw = 0.6 + Double(turn) * Double.pi / 12
                    camera.pitch = Double(tilt) * 0.3
                    let view: View = View(camera: camera, viewport: Self.phone)
                    let state: WeaveState = stored.level.startState
                    for k in 0..<state.positions.count where !stored.level.anchored.contains(k) {
                        var kept: [WeaveDrawnStep] = []
                        for entry in try Self.drawnSteps(stored.level, state.positions[k], view) {
                            total += 1
                            if entry.step.length < 8 { short += 1 } else { kept.append(entry) }
                        }
                        let own: [WeaveDrawnStep] = Chooser.candidates(source: k, state: state, level: stored.level,
                                                                       viewport: Self.phone, camera: camera)
                        #expect(own.map(\.axis) == kept.map(\.axis), "\(id) \(turn) \(tilt)")
                        for (a, b) in zip(own, kept) { #expect((a.step - b.step).length < 1e-6) }
                    }
                }
            }
        }
        print("PROBE ww-reach short-directions \(short) of \(total)")
        #expect(short > 0 && short < total)

        // A tie goes to the lower axis, whatever the order of the list.
        let up: WeaveDrawnStep = WeaveDrawnStep(axis: .plusZ, step: Vec2(30, -10))
        let down: WeaveDrawnStep = WeaveDrawnStep(axis: .plusY, step: Vec2(30, 10))
        #expect(Chooser.axis(Vec2(40, 0), among: [down, up], moveFraction: 0.5) == .plusY)
        #expect(Chooser.axis(Vec2(40, 0), among: [up, down], moveFraction: 0.5) == .plusY)
        #expect(Chooser.axis(Vec2(40, -1), among: [down, up], moveFraction: 0.5) == .plusZ)

        // 30 points at 10° miss half of the long step; the short one, 20° further, would have been reached.
        let long: WeaveDrawnStep = WeaveDrawnStep(axis: .plusX, step: Vec2(100, 0))
        let near: WeaveDrawnStep = WeaveDrawnStep(axis: .minusX, step: Vec2(20 * cos(Double.pi / 6),
                                                                           20 * sin(Double.pi / 6)))
        let finger: Vec2 = Vec2(30 * cos(Double.pi / 18), 30 * sin(Double.pi / 18))
        #expect(Chooser.axis(finger, among: [near], moveFraction: 0.5) == .minusX)
        #expect(Chooser.axis(finger, among: [long, near], moveFraction: 0.5) == nil)
        #expect(Chooser.axis(finger, among: [long, near], moveFraction: 0.25) == .plusX)

        // The 10 points hold for a short step; the fraction holds for a long one.
        let small: WeaveDrawnStep = WeaveDrawnStep(axis: .plusX, step: Vec2(12, 0))
        #expect(Chooser.axis(Vec2(9, 0), among: [small], moveFraction: 0.5) == nil)
        #expect(Chooser.axis(Vec2(10, 0), among: [small], moveFraction: 0.5) == .plusX)
        #expect(Chooser.axis(Vec2(99, 0), among: [long], moveFraction: 1) == nil)
        #expect(Chooser.axis(Vec2(100, 0), among: [long], moveFraction: 1) == .plusX)

        // Nothing to choose from, no displacement, and a displacement away from the only direction.
        #expect(Chooser.axis(Vec2(40, 0), among: [], moveFraction: 0.5) == nil)
        #expect(Chooser.axis(Vec2(0, 0), among: [long], moveFraction: 0.5) == nil)
        #expect(Chooser.axis(Vec2(Double.nan, 0), among: [long], moveFraction: 0.5) == nil)
        #expect(Chooser.axis(Vec2(-80, 0), among: [long], moveFraction: 0.5) == nil)
        #expect(Chooser.axis(Vec2(0, 80), among: [long], moveFraction: 0.5) == nil)
        let first: Case = try Self.stored("ww-021")
        #expect(Chooser.candidates(source: 1, state: first.level.startState, level: first.level, viewport: Self.phone,
                                   camera: View(start: first.start, viewport: Self.phone).camera).isEmpty)
    }

    // MARK: The ring twist (T-R03G1806-025)

    static func twist(_ stored: Case, _ k: Int, touch: Vec2, _ view: View,
                      radius: Double = touchRadius) -> RingTwist? {
        Picking.twist(source: k, state: stored.level.startState, level: stored.level, touch: touch,
                      viewport: view.viewport, camera: view.camera, touchRadius: radius)
    }

    /// The view point `gap` points from `middle` at `turn` eighths of a circle.
    static func around(_ middle: Vec2, _ gap: Double, _ turn: Int) -> Vec2 {
        let angle: Double = Double(turn) * Double.pi / 4
        return Vec2(middle.x + gap * cos(angle), middle.y + gap * sin(angle))
    }

    @Test func twistNeedsRoomOnTheScreen() throws {
        var sources: Int = 0
        for stored in try Self.cases.get() {
            let view: View = View(start: stored.start, viewport: Self.phone)
            for (k, cell) in stored.level.startState.positions.enumerated() {
                sources += 1
                let middle: Vec2 = try #require(view.screen(Self.centre(stored.level, cell)))
                // Far from the centre, so only the ring's reach can refuse.
                #expect(Self.twist(stored, k, touch: Self.around(middle, 60, sources), view) == nil,
                        "\(stored.level.id) \(k)")
            }
        }
        #expect(sources == 169)

        let first: Case = try Self.stored("ww-001")
        let wide: View = View(start: first.start, viewport: Self.tablet)
        let middle: Vec2 = try #require(wide.screen(Self.centre(first.level, first.level.startState.positions[0])))
        for turn in 0..<8 {
            let outside: RingTwist = try #require(Self.twist(first, 0, touch: Self.around(middle, 22.5, turn), wide))
            #expect((outside.centre - middle).length < 1e-6)
            #expect(outside.minimumExtent == Self.touchRadius)
            #expect(Self.twist(first, 0, touch: Self.around(middle, 21.5, turn), wide) == nil)
            // A larger touch radius than the ring's reach refuses it everywhere.
            #expect(outside.extent > 22 && outside.extent < 44)
            #expect(Self.twist(first, 0, touch: Self.around(middle, 60, turn), wide, radius: 44) == nil)
            #expect(Self.twist(first, 1, touch: Self.around(middle, 60, turn), wide) == nil)
            if turn == 0 { print("PROBE ww-reach ring-reach ww-001 1024x768 \(outside.extent)") }
        }
    }

    @Test func clockwiseFromAboveIsPlusOne() throws {
        let first: Case = try Self.stored("ww-001")
        let authored: OrbitCamera = View(start: first.start, viewport: Self.tablet).camera
        let middle: Vec3 = Self.centre(first.level, first.level.startState.positions[0])
        // Seen from the front, from behind and from below the bed: clockwise from above stays +1.
        let poses: [(yaw: Double, pitch: Double)] = [(0.6, 0.35), (0.6 + Double.pi, 0.35), (0.6, 1.1), (0.6, -0.5)]
        for pose in poses {
            var camera: OrbitCamera = authored
            camera.yaw = pose.yaw
            camera.pitch = pose.pitch
            let view: View = View(camera: camera, viewport: Self.tablet)
            for hour in 0..<12 {
                // The way the hand goes when the phase rises: (sin α, −cos α) in world x and z.
                for direction in [1.0, -1.0] {
                    var points: [Vec2] = []
                    for i in 0...10 {
                        let alpha: Double = 2 * Double.pi * (Double(hour) + direction * Double(i) / 10) / 12
                        let world: Vec3 = middle + Vec3(0.9 * sin(alpha), 0, -0.9 * cos(alpha))
                        points.append(try #require(view.screen(world)))
                    }
                    let twist: RingTwist = try #require(Self.twist(first, 0, touch: points[0], view))
                    var travel: Double = 0
                    for i in 1...10 {
                        let part: Double = twist.travel(at: points[i], delta: points[i] - points[i - 1])
                        #expect(part * direction > 0, "yaw \(pose.yaw) pitch \(pose.pitch) hour \(hour)")
                        travel += part
                    }
                    #expect(travel * direction > 1)
                }
            }
        }
    }

    @Test func moveThroughTheCentreAddsNothing() throws {
        let first: Case = try Self.stored("ww-001")
        let view: View = View(start: first.start, viewport: Self.tablet)
        let middle: Vec2 = try #require(view.screen(Self.centre(first.level, first.level.startState.positions[0])))
        let start: Vec2 = Vec2(middle.x - 60, middle.y + 5)
        let twist: RingTwist = try #require(Self.twist(first, 0, touch: start, view))
        var inside: Int = 0
        var outside: Int = 0
        var last: Vec2 = start
        for i in 1...30 {
            // A straight line that passes 5 points from the centre.
            let next: Vec2 = Vec2(start.x + 4 * Double(i), start.y)
            let travel: Double = twist.travel(at: next, delta: next - last)
            if (next - middle).length < Self.touchRadius {
                inside += 1
                #expect(travel == 0)
            } else {
                outside += 1
                #expect(travel != 0)
            }
            last = next
        }
        #expect(inside >= 10 && outside >= 10)
        // One long move across the whole ring that ends near the centre.
        #expect(twist.travel(at: Vec2(middle.x + 3, middle.y - 4), delta: Vec2(63, -9)) == 0)
    }

    // MARK: Picking against the ray test (T-R03G1806-029)

    @Test func sixtyFourPointsPerLevel() throws {
        var kinds: [String: Int] = [:]
        var behindShell: Int = 0
        for id in Self.fixtureLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try WavefrontWeaverSceneCompiler.compile(level, state: level.startState, tier: 0)
            let view: View = View(start: snapshot, viewport: Self.phone)
            let pickables: [Pickable] = Picking.pickables(snapshot, level: level)
            let oracle: Oracle = try Oracle(snapshot, level)
            var projected: [[Vec2?]] = []
            for piece in oracle.pieces { projected.append(piece.projected(view)) }
            // The projected scene box, cut to the viewport.
            var low: Vec2 = Self.phone
            var high: Vec2 = Vec2(0, 0)
            for part in snapshot.parts {
                for world in part.mesh.positions {
                    let p: Vec2 = try #require(view.screen(world))
                    low = Vec2(max(0, min(low.x, p.x)), max(0, min(low.y, p.y)))
                    high = Vec2(min(Self.phone.x, max(high.x, p.x)), min(Self.phone.y, max(high.y, p.y)))
                }
            }
            var right: Int = 0
            for index in 0..<64 {
                let column: Double = (Double(index % 8) + 0.5) / 8
                let row: Double = (Double(index / 8) + 0.5) / 8
                let p: Vec2 = Vec2(low.x + (high.x - low.x) * column, low.y + (high.y - low.y) * row)
                let answer: (owner: Owner, isNearMiss: Bool)? = oracle.answer(p, view, projected: projected,
                                                                               radius: Self.touchRadius)
                let picked: WeavePick = view.pick(p, pickables, level)
                if picked == (try Self.expected(answer?.owner, level)) {
                    right += 1
                } else {
                    Issue.record("\(id) point \(index): \(picked), not \(String(describing: answer))")
                }
                switch answer?.owner {
                case .source: kinds["source", default: 0] += 1
                case .mark: kinds["mark", default: 0] += 1
                case .rock, .bead: kinds["blocker", default: 0] += 1
                case .shell, nil: kinds["nothing", default: 0] += 1
                }
                if answer?.isNearMiss == true { kinds["near miss", default: 0] += 1 }
                if let answer, !answer.isNearMiss, let shell = Oracle.nearest(oracle.shells, p, view),
                   let hit = Oracle.nearest(oracle.pieces, p, view), shell.distance < hit.distance {
                    behindShell += 1
                }
            }
            print("PROBE ww-reach grid \(id) \(right) of 64")
            #expect(right == 64)
        }
        print("PROBE ww-reach grid-kinds \(kinds.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" })")
        // The grid is no empty proof: it meets every kind, near misses, and objects behind a shell.
        for kind in ["source", "mark", "blocker", "nothing", "near miss"] {
            #expect(kinds[kind, default: 0] > 0, "\(kind)")
        }
        #expect(behindShell > 0)
        try Self.checkSourceBeforeMark()
    }

    /// A near miss with a mark closer than the source still takes the source (ww-061, a finer grid, five such points).
    static func checkSourceBeforeMark() throws {
        let stored: Case = try stored("ww-061")
        let view: View = View(start: stored.start, viewport: phone)
        let pickables: [Pickable] = Picking.pickables(stored.start, level: stored.level)
        let oracle: Oracle = try Oracle(stored.start, stored.level)
        let middle: Vec2 = try #require(view.screen(centre(stored.level, stored.level.startState.positions[0])))
        var projected: [[Vec2?]] = []
        for piece in oracle.pieces { projected.append(piece.projected(view)) }
        var found: Int = 0
        for index in 0..<900 where found < 5 {
            let p: Vec2 = Vec2(middle.x + 2 * Double(index % 30 - 15), middle.y + 2 * Double(index / 30 - 15))
            guard Oracle.nearest(oracle.pieces, p, view) == nil else { continue }
            var source: Double = Double.infinity
            var mark: Double = Double.infinity
            for (piece, points) in zip(oracle.pieces, projected) {
                let distance: Double = Piece.screenDistance(p, points)
                if case .source = piece.owner { source = min(source, distance) }
                if case .mark = piece.owner { mark = min(mark, distance) }
            }
            guard source <= touchRadius, mark < source - 0.5 else { continue }
            found += 1
            #expect(view.pick(p, pickables, stored.level) == .control(.ball(0)))
        }
        #expect(found == 5)
    }

    /// One point at which a touch gives a control.
    struct Reach: Sendable {
        /// The index of the level in ``cases``.
        let level: Int
        /// The index of the state in the level's solution.
        let state: Int
        /// The source touched.
        let source: Int
        /// The control the pick gave.
        let control: WeaveControl
        /// The view point.
        let point: Vec2
    }

    /// The points found in some states and what could not be reached.
    struct Sweep: Sendable {
        var found: [Reach] = []
        var missing: [String] = []
        /// Pairs of state and source.
        var pairs: Int = 0
    }

    /// The sweeps of the levels, written by index from the worker threads under a lock.
    final class SweepBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var sweeps: [Sweep]

        init(count: Int) { sweeps = Array(repeating: Sweep(), count: count) }

        func set(_ index: Int, _ sweep: Sweep) {
            lock.lock()
            defer { lock.unlock() }
            sweeps[index] = sweep
        }

        /// All of them as one, in level order.
        func merged() -> Sweep {
            lock.lock()
            defer { lock.unlock() }
            var out: Sweep = Sweep()
            for sweep in sweeps {
                out.found += sweep.found
                out.missing += sweep.missing
                out.pairs += sweep.pairs
            }
            return out
        }
    }

    /// Every state of every stored solution on the phone view, at the lowest detail.
    static let phoneSweep: Result<Sweep, any Error> = loadPhoneSweep()

    static func loadPhoneSweep() -> Result<Sweep, any Error> {
        do {
            let count: Int = try cases.get().count
            let box: SweepBox = SweepBox(count: count)
            DispatchQueue.concurrentPerform(iterations: count) { (index: Int) in
                var own: Sweep = Sweep()
                do {
                    try reach(index, viewport: phone, tier: lowest, into: &own)
                } catch {
                    own.missing.append("level \(index): \(error)")
                }
                box.set(index, own)
            }
            return .success(box.merged())
        } catch { return .failure(error) }
    }

    /// Looks, in every state of level `index`, for a touch point of every control of every source: the projected
    /// centres of the source's triangles, nearest to the source's centre first.
    static func reach(_ index: Int, viewport: Vec2, tier: Int, into sweep: inout Sweep) throws {
        let stored: Case = try cases.get()[index]
        let level: Level = stored.level
        let cache: WavefrontSceneCache = WavefrontSceneCache(level: level)
        let start: Snapshot = try cache.snapshot(state: level.startState, tier: tier)
        let view: View = View(start: start, viewport: viewport)
        for (step, state) in stored.states.enumerated() {
            let snapshot: Snapshot = try cache.snapshot(state: state, tier: tier)
            let pickables: [Pickable] = Picking.pickables(snapshot, level: level)
            for part in snapshot.parts where part.kind == .source {
                let k: Int = part.index
                sweep.pairs += 1
                let middle: Vec2 = try #require(view.screen(centre(level, state.positions[k])))
                var points: [(gap: Double, point: Vec2)] = []
                for world in PickableSampling.centroids(of: part.mesh, limit: 2_000) {
                    guard let p = view.screen(world), view.holds(p) else { continue }
                    points.append((gap: (p - middle).length, point: p))
                }
                points.sort { $0.gap < $1.gap }
                var wanted: [WeaveControl] = controls(level, k)
                for entry in points where !wanted.isEmpty {
                    guard case .control(let control) = view.pick(entry.point, pickables, level),
                          let at = wanted.firstIndex(of: control) else { continue }
                    wanted.remove(at: at)
                    sweep.found.append(Reach(level: index, state: step, source: k, control: control,
                                             point: entry.point))
                }
                for control in wanted { sweep.missing.append("\(level.id) state \(step): \(control)") }
            }
        }
    }

    @Test func everySourceIsTouchable() throws {
        let sweep: Sweep = try Self.phoneSweep.get()
        #expect(sweep.missing.isEmpty, "\(sweep.missing)")
        // A pair found twice is one of a two-control source: once for its ball, once for its dial.
        var pairs: Set<[Int]> = []
        var twoControl: Set<[Int]> = []
        for reach in sweep.found {
            let key: [Int] = [reach.level, reach.state, reach.source]
            if !pairs.insert(key).inserted { twoControl.insert(key) }
        }
        print("PROBE ww-reach sources 390x844 \(pairs.count) of \(sweep.pairs), both controls \(twoControl.count)")
        #expect(pairs.count == sweep.pairs)
        #expect(sweep.pairs == 1_016)
        #expect(twoControl.count == 25)

        // The other two views, on the fixture levels at full detail.
        for viewport in [Self.tablet, Self.landscape] {
            var other: Sweep = Sweep()
            for (index, stored) in try Self.cases.get().enumerated()
            where Self.fixtureLevels.contains(stored.level.id) {
                try Self.reach(index, viewport: viewport, tier: 0, into: &other)
            }
            #expect(other.missing.isEmpty, "\(other.missing)")
            #expect(other.pairs > 0 && other.found.count == other.pairs)
            print("PROBE ww-reach sources \(Int(viewport.x))x\(Int(viewport.y)) \(other.found.count) of \(other.pairs)")
        }
    }

    @Test func everyMarkIsReadable() throws {
        var read: Int = 0
        var total: Int = 0
        for stored in try Self.cases.get() {
            let level: Level = stored.level
            let view: View = View(start: stored.start, viewport: Self.phone)
            let pickables: [Pickable] = Picking.pickables(stored.start, level: level)
            var rings: [Piece] = []
            for piece in try Oracle(stored.start, level).pieces {
                if case .mark = piece.owner { rings.append(piece) }
            }
            var marks: Set<WeaveMark> = []
            var found: Set<WeaveMark> = []
            for ring in rings {
                guard case .mark(let mark) = ring.owner else { continue }
                marks.insert(mark)
                for world in ring.centres where !found.contains(mark) {
                    guard let p = view.screen(world), view.holds(p) else { continue }
                    if view.pick(p, pickables, level) == .control(.mark(mark)) { found.insert(mark) }
                }
            }
            #expect(marks.count == level.targetCells.count + level.forbiddenCells.count, "\(level.id)")
            #expect(found == marks, "\(level.id)")
            read += found.count
            total += marks.count
        }
        print("PROBE ww-reach marks 390x844 \(read) of \(total)")
        #expect(read == total && total > 0)
    }
}
