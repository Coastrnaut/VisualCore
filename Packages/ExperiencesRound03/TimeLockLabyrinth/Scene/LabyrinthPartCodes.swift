// LabyrinthPartCodes — feature R03-G20-05 T-R03G2005-015, 019, 023, 027 (agent B) (FR-R03G2005-003 … 008;
// data-model.md §Part codes, §Derived values; research D2, D4, D7; contract
// specs/r03-g20-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the shading knows about a snapshot: the
// present (a compiled tick and the share of the step after it, from the shared `TickBlend`), the vertex codes of the
// merged parts, the split of a door into frame and pane, the tick of an echo vertex and every state as uniforms.
//
// The code runs follow the merge order of the scene compiler and the vertex counts of its shared builders on the
// snapshot's detail row; a part whose runs do not add up to its vertex count is refused and drawn uncoded, never
// guessed. Every state comes from the records of the drawn snapshots, the level and the present; no rule of the play is
// evaluated here, and the direction of a step is unknown to every value, so a step back shows the frames of the step
// forward.
import Foundation
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The present the look is drawn at: a compiled tick and the eased share of the step after it.
///
/// Range: share 0 ..< 1. Cost: O(1). Deterministic.
public struct LabyrinthPresent: Sendable, Equatable {
    /// The tick at rest, or the lower tick of the step.
    public let tick: Int
    /// The share p of the step to `tick` + 1; exactly 0 at rest.
    public let share: Double

    /// τ = tick + share. Cost: O(1). Deterministic.
    public var tau: Double { Double(tick) + share }

    /// At rest on `tick`. Range: any tick. Cost: O(1). Deterministic.
    public init(tick: Int) {
        self.tick = tick
        self.share = 0
    }

    /// At rest on `blend.restingTick` when it has one, else (`blend.lower`, `blend.progress`). Cost: O(1).
    /// Deterministic.
    public init(blend: TickBlend) {
        if let resting = blend.restingTick {
            self.tick = resting
            self.share = 0
        } else {
            self.tick = blend.lower
            self.share = blend.progress
        }
    }
}

/// The part codes in uv.x, the echo band rule and the split of a door.
///
/// Range: parts of a snapshot compiled from the level. Cost: O(part vertices). Deterministic.
public enum LabyrinthPartCodes {
    /// The code scale of every coded part but the route, 16. Range: one constant. Cost: O(1).
    public static let scale: Int = 16
    /// The code scale of the route, 64: at most 32 tiles and the ring. Range: one constant. Cost: O(1).
    public static let routeScale: Int = 64
    /// The code of a door's pane; 0 and 1 are its posts, 2 its lintel.
    static let paneCode: Int = 3
    /// The vertices of a flat tile or rail, a prism of four sides.
    private static let tileVertices: Int = 24
    /// The vertices of a glyph prism per sentinel: a 12-gon, a triangle and a square.
    private static let glyphVertices: [Int] = [72, 18, 24]

    /// The runs of `part` in vertex order on the snapshot's detail row; nil for ground, path, sweep, traveler and
    /// verdict. Cost: O(pieces). Deterministic.
    /// - Throws: `.codes(part:)` when the runs do not add up to the part's vertex count.
    public static func runs(_ part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot,
                            level: TimeLockLabyrinthLevel) throws(LabyrinthLookError) -> [VertexCodeRun]? {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let d: LabyrinthSceneDetail = LabyrinthSceneDetail.table[min(max(snapshot.detailTier, 0), 3)]
        let edge: Int = 2 * d.bevelSegments + 2
        let box: Int = 6 * edge * edge - 4
        let ball: Int = 4 * d.echoSegments * d.echoSegments + 1
        let bodies: Int = level.sentinelCount
        var counts: [Int] = []
        switch part.kind {
        case .ground, .path, .sweep, .traveler, .verdict: return nil
        case .route:
            counts = Array(repeating: tileVertices, count: level.route.count) + [5 * (d.ringSegments + 1)]
        case .corridors:
            guard bodies <= glyphVertices.count else { throw .codes(part: name) }
            for sentinel in 0..<bodies { counts += [tileVertices, glyphVertices[sentinel]] }
        case .door:
            guard part.index >= 0, part.index < level.gateCount else { throw .codes(part: name) }
            counts = Array(repeating: box, count: doorIsOpen(part.records) ? 3 : 4)
        case .dial:
            guard part.index >= 0, part.index < level.gateCount else { throw .codes(part: name) }
            let hub: Int = isLocked(part.records) ? box : ball
            counts = Array(repeating: 6 * (2 * d.arcSteps + 2), count: level.loop) + [hub]
        case .sentinel:
            guard part.index >= 0, part.index < min(bodies, glyphVertices.count) else { throw .codes(part: name) }
            counts = [box, glyphVertices[part.index]]
        case .cursor:
            let c: Int = d.capsuleSegments
            counts = [4 * c * c + 2 * c + 2] + Array(repeating: ball, count: level.gateCount)
        }
        guard counts.reduce(0, +) == part.mesh.positions.count else { throw .codes(part: name) }
        return counts.enumerated().map { VertexCodeRun(count: $0.element, code: $0.offset) }
    }

    /// The coded copy of `part`; nil where `runs` is nil. Cost: O(part vertices). Deterministic.
    /// - Throws: `.codes(part:)` (a `VertexCodeError` is mapped with a plain `catch`).
    public static func coded(_ part: LabyrinthScenePart, snapshot: LabyrinthSceneSnapshot,
                             level: TimeLockLabyrinthLevel) throws(LabyrinthLookError) -> Mesh? {
        guard let runs = try runs(part, snapshot: snapshot, level: level) else { return nil }
        do {
            return try VertexCode.coded(part.mesh, runs: runs, scale: part.kind == .route ? routeScale : scale)
        } catch {
            throw .codes(part: "\(part.kind.rawValue) \(part.index)")
        }
    }

    /// A coded door as its frame (codes 0 … 2) and its pane (code 3; nil for an open door), each through
    /// `Mesh.subMesh(triangles:)`, so both keep all vertices. Cost: O(triangles). Deterministic.
    public static func doorPieces(_ coded: Mesh) -> (frame: Mesh, pane: Mesh?) {
        var frame: [Int] = []
        var pane: [Int] = []
        for triangle in 0..<(coded.indices.count / 3) {
            let vertex: Int = Int(coded.indices[triangle * 3])
            if VertexCode.code(uvx: coded.uvs[vertex].x, scale: scale) == paneCode {
                pane.append(triangle)
            } else {
                frame.append(triangle)
            }
        }
        return (coded.subMesh(triangles: frame), pane.isEmpty ? nil : coded.subMesh(triangles: pane))
    }

    /// The tick of an echo vertex: `GhostTrail.tick(at: y, origin: 1.60, pitch: 0.25)`. Range: any undeformed height;
    /// −1 for no tick. Cost: O(1). Deterministic.
    public static func echoTick(y: Double) -> Int {
        GhostTrail.tick(at: y, origin: LabyrinthShading.bandOrigin, pitch: LabyrinthShading.tickPitch)
    }

    /// Whether a door's records "<route index>,<cell>,<1 or 0>[l]" name an open gate. Cost: O(1).
    static func doorIsOpen(_ records: String) -> Bool {
        let fields: [Substring] = records.split(separator: ",")
        return fields.count == 3 && fields[2].hasPrefix("1")
    }

    /// Whether a door's or dial's records carry the lock mark "l". Cost: O(1).
    static func isLocked(_ records: String) -> Bool { records.hasSuffix("l") }
}

/// Every state the look shows, from one or two snapshots, the level and the present only.
///
/// Range: arrays padded to the rules maxima (6 gates, 8 slots, 3 sentinels). Cost: O(records) to build. Deterministic.
public struct LabyrinthStateUniforms: Sendable, Equatable {
    /// The present the states are for.
    public let present: LabyrinthPresent
    /// The level's horizon H.
    public let horizon: Int
    /// The level's loop L.
    public let loop: Int
    /// The number of route tiles n.
    public let tileCount: Int
    /// The route indices reached at a and at b.
    public let indices: SIMD2<Int>
    /// The goal ring's lit weight: 0 unless the verdict record starts with "escaped:", else the exit weight at τ.
    public let goal: Double
    /// The shift of the traveler in x and z.
    public let travelerShift: SIMD2<Double>
    /// The shifts of sentinels 0 … 2 in x and z.
    public let sentinelShifts: [SIMD2<Double>]
    /// The cursor rail's rise, 0.25 p.
    public let rise: Double
    /// Per gate the shift (x, z) of its slot pointer: R(2π p ÷ L) · c − c, c the pointer's compiled centre relative to
    /// its dial's axis, clockwise from above; zero at rest.
    public let pointerShifts: [SIMD2<Double>]
    /// Per gate the door and dial centre (x, z).
    public let centres: [SIMD2<Double>]
    /// Per gate whether the door spans z (its step runs along x).
    public let spansZ: [Bool]
    /// Per gate the closure c, 1 closed and 0 open; the lintel's openness is 1 − c.
    public let closure: [Double]
    /// Per gate its 8 pattern flags, false past the loop.
    public let open: [[Bool]]
    /// Per gate whether it is locked.
    public let locked: [Bool]
    /// The slots a mod L and b mod L; their use weights are 1 − p and p.
    public let slots: SIMD2<Int>
    /// 0 none, 1 escaped, 2 caught, from the verdict record's prefix only.
    public let verdict: Int
    /// Per gate whether a pane stands in the lower or, during a step, in the upper snapshot. Internal: the closure
    /// cannot tell it, because it is 0 up to p = doorHold while the pane already exists.
    let panes: [Bool]

    /// The states at `present`. `upper` is the snapshot of `present.tick` + 1 and needed only during a step; without a
    /// matching one (level, patterns, tier, detail row, tick) the states rest on `lower`'s tick; the drawing never asks
    /// for that, because it cuts to the step's end tick first.
    ///
    /// Range: snapshots compiled from `level`. Cost: O(records). Deterministic.
    public init(lower: LabyrinthSceneSnapshot, upper: LabyrinthSceneSnapshot?, level: TimeLockLabyrinthLevel,
                present: LabyrinthPresent, look: LabyrinthLook) {
        typealias Compiler = TimeLockLabyrinthSceneCompiler
        let a: Int = lower.tick
        let stepping: Bool = present.share != 0 && present.tick == a && Self.follows(upper, lower)
        let next: LabyrinthSceneSnapshot = stepping ? (upper ?? lower) : lower
        let now: LabyrinthPresent = stepping ? present : LabyrinthPresent(tick: a)
        let p: Double = now.share
        let b: Int = min(a + 1, lower.path.indices.count - 1)
        func glide(_ from: Int, _ to: Int) -> SIMD2<Double> {
            guard stepping else { return .zero }
            let start: Vec3 = Compiler.cellCentre(level, from, y: 0)
            let end: Vec3 = Compiler.cellCentre(level, to, y: 0)
            return SIMD2<Double>((end.x - start.x) * p, (end.z - start.z) * p)
        }
        var bodies: [SIMD2<Double>] = []
        for (from, to) in zip(lower.sentinels, next.sentinels) { bodies.append(glide(from.cell, to.cell)) }

        let share: Double = LabyrinthShading.doorShare(p, look: look)
        let shift: SIMD2<Double> = stepping
            ? Self.pointerShift(slot: a % level.loop, loop: level.loop, share: p) : .zero
        var pointers: [SIMD2<Double>] = [], centres: [SIMD2<Double>] = [], spansZ: [Bool] = []
        var closure: [Double] = [], open: [[Bool]] = [], locked: [Bool] = [], panes: [Bool] = []
        for gate in 0..<level.gateCount {
            let cell: Int = Compiler.gateCell(level, gate: gate)
            let previous: Int = level.route[level.gateIndices[gate] - 1]
            let centre: Vec3 = Compiler.cellCentre(level, cell, y: 0)
            let from: Double = Self.isClosed(lower, gate: gate) ? 1 : 0
            let to: Double = Self.isClosed(next, gate: gate) ? 1 : 0
            let dial: String = Self.records(lower, .dial, gate)
            pointers.append(shift)
            centres.append(SIMD2<Double>(centre.x, centre.z))
            spansZ.append(cell / level.columns == previous / level.columns)
            closure.append(from + (to - from) * share)
            open.append(Self.filled(dial.prefix(level.loop).map { $0 == "1" }, with: false, count: Self.maxSlots))
            locked.append(LabyrinthPartCodes.isLocked(dial))
            panes.append(from == 1 || to == 1)
        }
        let exit: Int = level.route.count - 1
        let reached: SIMD2<Int> = SIMD2<Int>(lower.path.indices[a], lower.path.indices[b])
        let onExit: Double = reached.x == exit ? 1 : 0
        let nextOnExit: Double = reached.y == exit ? 1 : 0
        let escaped: Bool = lower.verdict?.hasPrefix("escaped:") ?? false
        let caught: Bool = lower.verdict?.hasPrefix("caught:") ?? false
        let gates: Int = TimeLockLabyrinthLevel.maxGates
        let noSlots: [Bool] = Array(repeating: false, count: Self.maxSlots)
        self.present = now
        self.horizon = level.horizon
        self.loop = level.loop
        self.tileCount = level.route.count
        self.indices = reached
        self.goal = escaped ? onExit + (nextOnExit - onExit) * p : 0
        self.travelerShift = glide(lower.path.cells[a], lower.path.cells[b])
        self.sentinelShifts = Self.filled(bodies, with: .zero, count: TimeLockLabyrinthLevel.maxSentinels)
        self.rise = LabyrinthShading.tickPitch * p
        self.pointerShifts = Self.filled(pointers, with: .zero, count: gates)
        self.centres = Self.filled(centres, with: .zero, count: gates)
        self.spansZ = Self.filled(spansZ, with: false, count: gates)
        self.closure = Self.filled(closure, with: 0, count: gates)
        self.open = Self.filled(open, with: noSlots, count: gates)
        self.locked = Self.filled(locked, with: false, count: gates)
        self.slots = SIMD2<Int>(a % level.loop, (a + 1) % level.loop)
        self.verdict = escaped ? 1 : (caught ? 2 : 0)
        self.panes = Self.filled(panes, with: false, count: gates)
    }

    /// Whether gate `gate` has a pane in either snapshot (`panes`), so its pane part is in the list; false outside 0 …
    /// 5. Range: any index. Cost: O(1). Deterministic.
    public func hasPane(_ gate: Int) -> Bool {
        panes.indices.contains(gate) && panes[gate]
    }

    /// The most slots of a dial, 8.
    private static let maxSlots: Int = TimeLockLabyrinthLevel.maxLoop

    /// Whether `upper` is the snapshot one tick after `lower` of the same level, patterns, tier and detail row. Cost:
    /// O(gates · slots).
    private static func follows(_ upper: LabyrinthSceneSnapshot?, _ lower: LabyrinthSceneSnapshot) -> Bool {
        guard let upper else { return false }
        return upper.tick == lower.tick + 1 && upper.tier == lower.tier && upper.detailTier == lower.detailTier
            && upper.levelFingerprint == lower.levelFingerprint && upper.patterns == lower.patterns
    }

    /// R(2π · share ÷ loop) · c − c for the pointer compiled on spoke `slot`, c its centre relative to the dial's axis;
    /// `Mat3.rotation` in (x, z) turns clockwise seen from above. Cost: O(1).
    private static func pointerShift(slot: Int, loop: Int, share: Double) -> SIMD2<Double> {
        let point: Vec3 = SpokeLayout.point(around: Vec3(0, 0, 0), radius: TimeLockLabyrinthSceneCompiler.pointerReach,
                                            spoke: slot, of: loop, y: 0)
        let turn: Double = 2 * Double.pi * share / Double(loop)
        let moved: Vec2 = Mat3.rotation(turn).apply(Vec2(point.x, point.z))
        return SIMD2<Double>(moved.x - point.x, moved.y - point.z)
    }

    /// The records text of part `kind` `index`; "" when the snapshot has none. Cost: O(parts).
    private static func records(_ snapshot: LabyrinthSceneSnapshot, _ kind: LabyrinthPartKind, _ index: Int) -> String {
        snapshot.parts.first { $0.kind == kind && $0.index == index }?.records ?? ""
    }

    /// Whether gate `gate`'s door is closed in `snapshot`, from its records. Cost: O(parts).
    private static func isClosed(_ snapshot: LabyrinthSceneSnapshot, gate: Int) -> Bool {
        !LabyrinthPartCodes.doorIsOpen(records(snapshot, .door, gate))
    }

    /// `values` cut or filled with `value` to `count` elements: `UniformArrayPadding`'s rule for the states' own
    /// element types (that function takes the `Float` arrays of the uniform writers). Cost: O(count).
    private static func filled<Element>(_ values: [Element], with value: Element, count: Int) -> [Element] {
        var result: [Element] = Array(values.prefix(count))
        while result.count < count { result.append(value) }
        return result
    }
}
