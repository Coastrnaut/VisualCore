// WavefrontWeaverPicking — feature R03-G18-06 T-R03G1806-020, 022, 026 (agent C) (FR-R03G1806-002, 003, 004;
// SC-R03G1806-002; spec §Edge Cases, §Counterexamples 1 and 3; research D3 … D6; data-model.md §WeaveControl,
// §WeaveDrawnStep; contract specs/r03-g18-06-touch-and-spatial-interaction/contracts/interaction.md §Picking). The
// pickable pieces of a Wavefront Weaver scene, the touch query over them through the shared `ScenePicker`, the ring of
// a dial and the chooser that reads a lattice axis from a drag:
//   | piece                                   | id      | names                               | wins a near miss  |
//   | body of source k (code 0)               | 100 + k | the ball, or the only control       | first             |
//   | ring and hand of source k (codes 1, 2)  | 200 + k | the dial, or the only control       | first             |
//   | source k whose part codes failed        | 300 + k | the ball, or the only control       | first             |
//   | ring of target i                        | 400 + i | target i                            | after the sources |
//   | frame of forbidden cell i               | 500 + i | forbidden cell i                    | after the sources |
//   | every rock                              | 900     | a blocker                           | never             |
//   | every node bead                         | 901     | the mark of its cell, else a blocker | never            |
//   - shells and the bed give no pickable: a touch on a shell reaches what is behind it;
//   - the nearest surface hit in depth wins. Without one the shared mesh screen fallback takes the nearest source
//     within the touch radius, and without a source the nearest mark within it;
//   - a source part is cut by its R03-G18-05 part codes (`WeavePartCodes.coded`, scale 16) with the shared
//     `PickShape.codedMesh`. The marks part has no code: a triangle belongs to the mark in whose cell its first vertex
//     lies (`WeaveShading.cell(at:size:)`), the rule the marks program draws by;
//   - drawn steps and the ring are measured at a given state, the one of the touch-down snapshot.
// The ring of a dial is the shared `RingTwist` about world (0, −1, 0), so clockwise seen from above counts +1.
// Pure, deterministic `Double` arithmetic; no clock, no random source, no UIKit, no GPU state.
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore

/// A mark: target ring i or forbidden frame i, by its index in the level's list.
///
/// Range: i in 0 ..< targets or 0 ..< forbidden cells of the level. Cost: O(1). Deterministic.
public enum WeaveMark: Sendable, Hashable {
    /// Target `i`.
    case target(Int)
    /// Forbidden cell `i`.
    case forbidden(Int)
}

/// What the shared carry flow holds as its source: the ball or dial of source k, a source with no control, or a mark.
///
/// Range: k in 0 ..< sources of the level. Cost: O(1). Deterministic.
public enum WeaveControl: Sendable, Hashable {
    /// The ball of source `k`: a drag moves it.
    case ball(Int)
    /// The dial of source `k`: a drag turns it.
    case dial(Int)
    /// Source `k`, anchored and locked: a drag gives the lock cue.
    case fixed(Int)
    /// A mark: only readable.
    case mark(WeaveMark)
}

/// What a touch met first.
///
/// Range: controls and marks of the touch-down snapshot's level. Cost: O(1). Deterministic.
public enum WeavePick: Sendable, Equatable {
    /// A source's control, a fixed source or a mark.
    case control(WeaveControl)
    /// A rock, or a node bead in a cell without a mark.
    case blocker
    /// Nothing.
    case none
}

/// Turns a snapshot into pickables and a touch into a ``WeavePick``.
///
/// Range: see each member. Cost: at most one pass over a part's triangles per piece. Deterministic: equal inputs give
/// equal results on every platform; nothing here keeps state or reads a clock, a random source or the GPU.
public enum WavefrontWeaverPicking {
    /// Id of the body of source 0; source k is 100 + k, also as an element. Range: fixed. Cost: O(1). Deterministic.
    public static let bodyBase: Int = 100
    /// Id of the ring and hand of source 0; source k is 200 + k. Range: fixed. Cost: O(1). Deterministic.
    public static let dialBase: Int = 200
    /// Id of source 0 when its part codes failed; source k is 300 + k. Range: fixed. Cost: O(1). Deterministic.
    public static let wholeBase: Int = 300
    /// Id of target ring 0; target i is 400 + i, also as an element. Range: fixed. Cost: O(1). Deterministic.
    public static let targetBase: Int = 400
    /// Id of forbidden frame 0; forbidden cell i is 500 + i, also as an element. Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let forbiddenBase: Int = 500
    /// Id of the rocks part, one pickable for every rock. Range: 900. Cost: O(1). Deterministic.
    public static let rocksID: Int = 900
    /// Id of the nodes part; the hit point's cell names the mark or blocks. Range: 901. Cost: O(1). Deterministic.
    public static let nodesID: Int = 901
    /// The width of each id block: 100. An index that does not fit has no id.
    static let block: Int = 100
    /// The world axis a dial turns about: (0, −1, 0), so clockwise seen from above is positive (research D4).
    static let twistAxis: Vec3 = Vec3(0, -1, 0)
    /// The radius of a dial's ring: 0.30, the oscillator's in `WavefrontWeaverSceneCompiler.oscillatorMesh`.
    static let twistRadius: Double = 0.30

    /// The pickables of `snapshot`, in its part order: rocks, the marks (targets, then forbidden cells), per source its
    /// body and its dial (or the whole source when its codes failed), the nodes. Shells and bed give none, and neither
    /// does a piece without a triangle.
    ///
    /// Range: a snapshot compiled from `level`; at most 26 (4 sources × 2, 16 marks, rocks, nodes), ids unique. Cost:
    /// O(vertices), and one pass over a source's triangles per piece. Deterministic.
    public static func pickables(_ snapshot: WavefrontSceneSnapshot, level: WavefrontWeaverLevel) -> [Pickable] {
        var out: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .rocks:
                out.append(Pickable(id: rocksID, shape: .mesh(part.mesh)))
            case .marks:
                for piece in markPieces(part.mesh, level: level) {
                    out.append(Pickable(id: piece.id, shape: .mesh(piece.mesh)))
                }
            case .source:
                guard isSource(part.index, level: level) else { continue }
                let coded: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(part, snapshot: snapshot,
                                                                                        level: level)
                guard coded.reason == nil else {
                    out.append(Pickable(id: wholeBase + part.index, shape: .mesh(part.mesh)))
                    continue
                }
                let body: ClosedRange<Int> = WeavePartCodes.bodyCode...WeavePartCodes.bodyCode
                let dial: ClosedRange<Int> = WeavePartCodes.oscillatorCode...WeavePartCodes.handCode
                if let shape = PickShape.codedMesh(coded.mesh, codes: body, scale: WeavePartCodes.scale) {
                    out.append(Pickable(id: bodyBase + part.index, shape: shape))
                }
                if let shape = PickShape.codedMesh(coded.mesh, codes: dial, scale: WeavePartCodes.scale) {
                    out.append(Pickable(id: dialBase + part.index, shape: shape))
                }
            case .nodes:
                out.append(Pickable(id: nodesID, shape: .mesh(part.mesh)))
            case .ground, .shells:
                continue
            }
        }
        return out
    }

    /// One pickable per accessibility element: each source as a whole (100 + k), each target (400 + i) and each
    /// forbidden cell (500 + i). A mark is the box of its own vertices, because a cut piece keeps every vertex of the
    /// marks part and the shared frame is taken from all vertices of a mesh. For frames only, never for a pick.
    ///
    /// Range: a snapshot compiled from `level`; at most 20, ids unique; the marks come first, as in the part order.
    /// Cost: O(vertices), and one pass over the marks' triangles. Deterministic.
    public static func elementPickables(_ snapshot: WavefrontSceneSnapshot,
                                        level: WavefrontWeaverLevel) -> [Pickable] {
        var out: [Pickable] = []
        for part in snapshot.parts {
            switch part.kind {
            case .marks:
                for piece in markPieces(part.mesh, level: level) {
                    guard let box = PickShape.codedBox(VertexCode.uncoded(piece.mesh), codes: 0...0,
                                                       scale: WeavePartCodes.scale) else { continue }
                    out.append(Pickable(id: piece.id, shape: box))
                }
            case .source:
                guard isSource(part.index, level: level) else { continue }
                out.append(Pickable(id: bodyBase + part.index, shape: .mesh(part.mesh)))
            case .ground, .rocks, .shells, .nodes:
                continue
            }
        }
        return out
    }

    /// The first part under `touch`: the exact hit nearest in depth, else the nearest source, else the nearest mark
    /// within `touchRadius` points on screen. Rocks and beads never win a near miss.
    ///
    /// `pickables` is ``pickables(_:level:)`` of the snapshot drawn. A query the picker refuses, a touch outside the
    /// viewport and an id the level does not have are `.none`.
    ///
    /// Range: any input; a radius below 22 points or not finite counts as 22. Cost: one pick over at most 26 pickables;
    /// a miss adds one projection per vertex of the sources, then of the marks. Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: WavefrontWeaverLevel, touchRadius: Double) -> WeavePick {
        let isSourceID: (Int) -> Bool = { (id: Int) -> Bool in id >= bodyBase && id < targetBase }
        let isMarkID: (Int) -> Bool = { (id: Int) -> Bool in id >= targetBase && id < forbiddenBase + block }
        if let hit = ScenePicker.touchHit(touch: touch, viewport: viewport, camera: camera, among: pickables,
                                          touchRadius: touchRadius, fallbackEligible: isSourceID) {
            return classify(hit.id, at: hit.point, level: level)
        }
        guard touch.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0, touch.x >= 0, touch.x <= viewport.x,
              touch.y >= 0, touch.y <= viewport.y else { return .none }
        let least: Double = ScenePicker.minimumTouchRadius
        let radius: Double = touchRadius.isFinite ? max(touchRadius, least) : least
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        guard let near = ScenePicker.nearestProjectedMesh(touch: touch, viewport: viewport,
                                                          viewProjection: viewProjection, among: pickables,
                                                          radius: radius, eligible: isMarkID) else { return .none }
        return classify(near.id, at: near.point, level: level)
    }

    /// The control a touch on source `source` takes: what the source can do, and only for one that both moves and turns
    /// the part touched (`onDial` true for its ring or hand; false for its ball and for a source picked as a whole).
    ///
    /// Range: nil for an index the level does not have. Cost: O(sources). Deterministic.
    public static func control(source: Int, onDial: Bool, level: WavefrontWeaverLevel) -> WeaveControl? {
        guard isSource(source, level: level) else { return nil }
        let moves: Bool = !level.anchored.contains(source)
        let turns: Bool = !level.locked.contains(source)
        if moves && turns { return onDial ? .dial(source) : .ball(source) }
        if moves { return .ball(source) }
        return turns ? .dial(source) : .fixed(source)
    }

    /// The lattice cell of `mark`.
    ///
    /// Range: nil when the level has no such mark. Cost: O(1). Deterministic.
    public static func cell(of mark: WeaveMark, level: WavefrontWeaverLevel) -> GridPoint? {
        let cells: [[Int]]
        let index: Int
        switch mark {
        case .target(let target):
            cells = level.targetCells
            index = target
        case .forbidden(let forbidden):
            cells = level.forbiddenCells
            index = forbidden
        }
        guard cells.indices.contains(index) else { return nil }
        return WavefrontWeaverSceneCompiler.gridPoint(cells[index])
    }

    /// The ring twist of source `source` about its vertical axis at `state`, clockwise seen from above as +1; nil when
    /// the dial reads as screen x: the ring's reach is under `touchRadius`, or `touch` lies within `touchRadius` of its
    /// centre. Decided once, at the touch-down. A later move that ends within `touchRadius` of the centre travels 0.
    ///
    /// Range: nil also for an index the level or the state does not have, a viewport that is not finite and positive, a
    /// ring seen edge-on and a centre behind the camera. Cost: five projections, O(1). Deterministic.
    public static func twist(source: Int, state: WeaveState, level: WavefrontWeaverLevel, touch: Vec2, viewport: Vec2,
                             camera: OrbitCamera, touchRadius: Double) -> RingTwist? {
        guard let centre = centre(source: source, state: state, level: level) else { return nil }
        let ring: RingTwist? = RingTwist(centre: centre, axis: twistAxis, radius: twistRadius, camera: camera,
                                         viewport: viewport, minimumExtent: touchRadius)
        return ring?.usable(at: touch, touchRadius: touchRadius)
    }

    // MARK: - Helpers

    /// True when `source` is a source of `level` (and its index fits the id block). Cost: O(1). Deterministic.
    static func isSource(_ source: Int, level: WavefrontWeaverLevel) -> Bool {
        source >= 0 && source < min(level.sourceCells.count, block)
    }

    /// The world centre of source `source` at `state`, or nil for an index the level or the state does not have.
    /// Cost: O(1). Deterministic.
    static func centre(source: Int, state: WeaveState, level: WavefrontWeaverLevel) -> Vec3? {
        guard isSource(source, level: level), source < state.positions.count else { return nil }
        return WavefrontWeaverSceneCompiler.cellCentre(level, state.positions[source])
    }

    /// The marks part cut into its marks, targets first, each with the triangles whose first vertex lies in the mark's
    /// cell; a mark without a triangle is left out. Cost: O(triangles + marks). Deterministic.
    static func markPieces(_ mesh: Mesh, level: WavefrontWeaverLevel) -> [(id: Int, mesh: Mesh)] {
        let size: GridPoint = level.latticeSize
        var triangles: [GridPoint: [Int]] = [:]
        for triangle in 0..<mesh.triangleCount {
            let first: Vec3 = mesh.positions[Int(mesh.indices[triangle * 3])]
            triangles[WeaveShading.cell(at: first, size: size), default: []].append(triangle)
        }
        var out: [(id: Int, mesh: Mesh)] = []
        let lists: [(base: Int, cells: [[Int]])] = [(base: targetBase, cells: level.targetCells),
                                                    (base: forbiddenBase, cells: level.forbiddenCells)]
        for list in lists {
            for (index, cell) in list.cells.prefix(block).enumerated() {
                guard let own = triangles[WavefrontWeaverSceneCompiler.gridPoint(cell)] else { continue }
                out.append((id: list.base + index, mesh: mesh.subMesh(triangles: own)))
            }
        }
        return out
    }

    /// The mark in `cell`, targets first; nil for a cell without one. Cost: O(marks). Deterministic.
    static func mark(in cell: GridPoint, level: WavefrontWeaverLevel) -> WeaveMark? {
        let stored: [Int] = [cell.x, cell.y, cell.z]
        if let target = level.targetCells.firstIndex(of: stored) { return .target(target) }
        if let forbidden = level.forbiddenCells.firstIndex(of: stored) { return .forbidden(forbidden) }
        return nil
    }

    /// The pick that pickable `id`, met at world `point`, stands for (the table of the file header).
    ///
    /// Range: `.none` for an id the level has no object for. Cost: O(sources + marks). Deterministic.
    static func classify(_ id: Int, at point: Vec3, level: WavefrontWeaverLevel) -> WeavePick {
        let control: WeaveControl?
        switch id {
        case bodyBase..<(bodyBase + block):
            control = Self.control(source: id - bodyBase, onDial: false, level: level)
        case dialBase..<(dialBase + block):
            control = Self.control(source: id - dialBase, onDial: true, level: level)
        case wholeBase..<(wholeBase + block):
            control = Self.control(source: id - wholeBase, onDial: false, level: level)
        case targetBase..<(targetBase + block):
            let target: Int = id - targetBase
            control = level.targetCells.indices.contains(target) ? .mark(.target(target)) : nil
        case forbiddenBase..<(forbiddenBase + block):
            let forbidden: Int = id - forbiddenBase
            control = level.forbiddenCells.indices.contains(forbidden) ? .mark(.forbidden(forbidden)) : nil
        case nodesID:
            let cell: GridPoint = WeaveShading.cell(at: point, size: level.latticeSize)
            guard let mark = mark(in: cell, level: level) else { return .blocker }
            control = .mark(mark)
        case rocksID:
            return .blocker
        default:
            return .none
        }
        guard let control else { return .none }
        return .control(control)
    }
}

/// One candidate direction of a move drag: a lattice axis and its drawn step in points.
///
/// Range: `step` finite, at least 8 points long when it comes from the chooser. Cost: O(1). Deterministic.
public struct WeaveDrawnStep: Sendable, Equatable {
    /// The lattice axis.
    public let axis: LatticeAxis
    /// The screen displacement of one cell along it, in points (x right, y down).
    public let step: Vec2

    /// A candidate; values are not checked. Cost: O(1). Deterministic.
    init(axis: LatticeAxis, step: Vec2) {
        self.axis = axis
        self.step = step
    }
}

/// The direction chooser (FR-R03G1806-003): the lattice axis a finger's displacement means.
///
/// The angle decides, not the nearest neighbour cell: drawn axes meet at angles down to 18.4°, and the nearest drawn
/// centre misreads straight drags (spec counterexample 3). Range: see each member. Cost: at most 7 projections and 6
/// comparisons. Deterministic.
public enum WeaveStepChooser {
    /// The shortest drawn step a drag can mean, in points. Range: 8. Cost: O(1). Deterministic.
    public static let shortestStep: Double = 8
    /// The shortest displacement along a direction that means it, in points: 10, the shared drag start
    /// (`GestureDeclaration.sceneDefaults`).
    static let dragStart: Double = 10
    /// Two cosines this close count as the same angle.
    static let tieTolerance: Double = 1e-12
    /// The rounding a displacement may fall short of the bound by, in points.
    static let slack: Double = 1e-9

    /// The candidates of source `source` at the drawn `state`: both directions of every axis longer than one cell, the
    /// lattice edge included, drawn at least 8 points long, in `LatticeAxis` order.
    ///
    /// Range: 0 … 6; none for an index the level or the state does not have, or a centre behind the camera. Cost: at
    /// most 7 projections. Deterministic.
    public static func candidates(source: Int, state: WeaveState, level: WavefrontWeaverLevel, viewport: Vec2,
                                  camera: OrbitCamera) -> [WeaveDrawnStep] {
        guard let centre = WavefrontWeaverPicking.centre(source: source, state: state, level: level),
              viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return [] }
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        guard let start = ScreenProjection.project(centre, viewProjection: viewProjection,
                                                   viewport: viewport)?.point else { return [] }
        let cell: GridPoint = state.positions[source]
        let size: GridPoint = level.latticeSize
        var out: [WeaveDrawnStep] = []
        for axis in LatticeAxis.allCases {
            let unit: GridPoint = axis.unit
            let side: Int = abs(unit.x) * size.x + abs(unit.y) * size.y + abs(unit.z) * size.z
            guard side > 1, let neighbour = cell.stepped(along: axis) else { continue }
            let next: Vec3 = WavefrontWeaverSceneCompiler.cellCentre(level, neighbour)
            guard let end = ScreenProjection.project(next, viewProjection: viewProjection,
                                                     viewport: viewport)?.point else { continue }
            let step: Vec2 = end - start
            guard step.isFinite, step.length >= shortestStep else { continue }
            out.append(WeaveDrawnStep(axis: axis, step: step))
        }
        return out
    }

    /// The candidate at the smallest angle to `displacement`; nil while the displacement along it is under
    /// `moveFraction` of its step or under 10 points. A tie goes to the lower axis. The second-best direction never
    /// stands in for one that misses its bound.
    ///
    /// Range: any displacement (nil when it is 0 or not finite); a fraction that is not finite gives nil; a candidate
    /// without a length is left out. Cost: at most 6 comparisons. Deterministic.
    public static func axis(_ displacement: Vec2, among candidates: [WeaveDrawnStep],
                            moveFraction: Double) -> LatticeAxis? {
        let travelled: Double = displacement.length
        guard travelled.isFinite, travelled > 0, moveFraction.isFinite else { return nil }
        var best: (axis: LatticeAxis, cosine: Double, length: Double)?
        for candidate in candidates {
            let length: Double = candidate.step.length
            guard length.isFinite, length > 0 else { continue }
            let cosine: Double = displacement.dot(candidate.step) / (length * travelled)
            if let current = best {
                let gain: Double = cosine - current.cosine
                let isTie: Bool = abs(gain) <= tieTolerance
                guard isTie ? candidate.axis.rawValue < current.axis.rawValue : gain > 0 else { continue }
            }
            best = (candidate.axis, cosine, length)
        }
        guard let best else { return nil }
        let bound: Double = max(moveFraction * best.length, dragStart)
        return best.cosine * travelled + slack >= bound ? best.axis : nil
    }
}
