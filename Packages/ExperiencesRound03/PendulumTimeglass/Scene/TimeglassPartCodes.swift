// TimeglassPartCodes — feature R03-G19-05 T-R03G1905-012, 016, 020, 024 (agent B) (FR-R03G1905-003 … 007;
// data-model.md §Part codes, §Derived values; research D2, D4; contract
// specs/r03-g19-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the shading knows about a snapshot:
// the present (a compiled tick and the smoothed share of the step after it, from the shared `TickBlend`), the vertex
// codes of the merged parts, the tick of an echo vertex and every state as uniforms.
//
// The code runs follow the merge order of the scene compiler and the vertex counts of its shared builders on the
// snapshot's detail row; a part whose runs do not add up to its vertex count is refused and drawn uncoded, never
// guessed. Every state comes from the snapshot's records, the level and the present; no rule of the play is evaluated
// here, and the direction of a step is unknown to every value, so a step back shows the frames of the step forward.
import Foundation
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes

/// The present the look is drawn at: a compiled tick and the smoothed share of the step after it.
///
/// Range: share 0 ..< 1. Cost: O(1). Deterministic.
public struct TimeglassPresent: Sendable, Equatable {
    /// The tick whose snapshot is drawn (the lower tick during a transition).
    public let tick: Int
    /// The share of the step to `tick + 1`, 0 ..< 1; exactly 0 at rest.
    public let share: Double

    /// τ = tick + share. Cost: O(1). Deterministic.
    public var tau: Double { Double(tick) + share }

    /// At rest on `tick`. Range: any tick. Cost: O(1). Deterministic.
    public init(tick: Int) {
        self.init(tick: tick, share: 0)
    }

    private init(tick: Int, share: Double) {
        self.tick = tick
        self.share = share
    }

    /// The blend's present: at rest on `blend.restingTick` when it has one, else (`blend.lower`, `blend.progress`).
    /// Range: any blend. Cost: O(1). Deterministic.
    public init(blend: TickBlend) {
        if let resting = blend.restingTick {
            self.init(tick: resting)
        } else {
            self.init(tick: blend.lower, share: blend.progress)
        }
    }
}

/// The part codes: `VertexCode` in uv.x at scale 16, and the echo band rule.
///
/// Range: parts of a snapshot compiled from the level. Cost: O(part vertices). Deterministic.
public enum TimeglassPartCodes {
    /// The code scale: 16 (codes 0 … 8 used). Range: one constant. Cost: O(1).
    public static let scale: Int = 16

    /// The runs of `part` in vertex order on the snapshot's detail row; nil for ground, frame, window, echoes and
    /// the contact frame. Cost: O(pieces). Deterministic.
    /// - Throws: `.codes(part:)` when the runs do not add up to the part's vertex count, or a dial's records text is
    ///   not `level.loop` flags with an optional "l".
    public static func runs(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                            level: PendulumTimeglassLevel) throws(TimeglassLookError) -> [VertexCodeRun]? {
        let d: TimeglassSceneDetail = TimeglassSceneDetail.table[min(max(snapshot.detailTier, 0), 3)]
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let badge: [Int] = [72, 18, 24, 24]
        let n: Int = snapshot.pendulums.count
        guard part.index >= 0, part.index < n, n <= badge.count else { throw .codes(part: name) }
        var counts: [Int] = []
        switch part.kind {
        case .ground, .frame, .window, .echoes: return nil
        case .marks: for k in 0..<n { counts.append(badge[k]) }
        case .dial:
            guard heldFlags(part.records, loop: level.loop) != nil else { throw .codes(part: name) }
            counts = Array(repeating: 6 * (2 * d.arcSteps + 2), count: level.loop) + [badge[part.index]]
        case .pendulum:
            let c: Int = d.capsuleSegments, g: Int = d.sphereSegments, b: Int = d.bevelSegments
            let bob: Int = snapshot.pendulums[part.index].locked ? 6 * (2 * b + 2) * (2 * b + 2) - 4 : 4 * g * g + 1
            counts = [2 * (d.ringSegments + 1) + 2, 4 * c * c + 2 * c + 2, bob, badge[part.index]]
        case .cursor:
            let c: Int = d.capsuleSegments, g: Int = d.echoSegments
            counts = [4 * c * c + 2 * c + 2] + Array(repeating: 4 * g * g + 1, count: n)
        case .verdict:
            guard snapshot.verdict?.hasPrefix("synced:") == true else { return nil }
            counts = Array(repeating: 5 * (d.ringSegments + 1), count: n)
        }
        guard counts.reduce(0, +) == part.mesh.positions.count else { throw .codes(part: name) }
        return counts.enumerated().map { VertexCodeRun(count: $0.element, code: $0.offset) }
    }

    /// The coded copy of `part`; nil where `runs` is nil. Cost: O(part vertices). Deterministic.
    /// - Throws: `.codes(part:)` (a `VertexCodeError` is mapped with a plain `catch`).
    public static func coded(_ part: TimeglassScenePart, snapshot: TimeglassSceneSnapshot,
                             level: PendulumTimeglassLevel) throws(TimeglassLookError) -> Mesh? {
        guard let runs = try runs(part, snapshot: snapshot, level: level) else { return nil }
        do {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: "\(part.kind.rawValue) \(part.index)")
        }
    }

    /// The tick of an echo vertex: floor((0.20 − z) ÷ 0.5 + 0.5).
    ///
    /// Range: any finite undeformed z; a non-finite z or a result outside Int32 gives −1 (no tick). Cost: O(1).
    /// Deterministic.
    public static func echoTick(z: Double) -> Int {
        let t: Double = ((TimeglassShading.bandOrigin - z) / TimeglassShading.tickPitch + 0.5).rounded(.down)
        return Int(exactly: t).flatMap { Int32(exactly: $0) }.map { Int($0) } ?? -1
    }

    /// The slot flags of a dial's records text; nil for a text of another form. Cost: O(loop).
    static func heldFlags(_ text: String, loop: Int) -> [Bool]? {
        let flags: Substring = text.hasSuffix("l") ? text.dropLast() : text[...]
        guard flags.count == loop, flags.allSatisfy({ $0 == "0" || $0 == "1" }) else { return nil }
        return flags.map { $0 == "1" }
    }
}

/// Every state the look shows, from the snapshot's records, the level and the present only.
///
/// Range: arrays padded to the rules maxima. Cost: O(records) to build. Deterministic.
public struct TimeglassStateUniforms: Sendable, Equatable {
    /// The most pendulums, 4 (`PendulumTimeglassLevel.maxPendulums`).
    public static let maxPendulums: Int = PendulumTimeglassLevel.maxPendulums
    /// The most slots of a dial, 8 (`PendulumTimeglassLevel.maxLoop`).
    public static let maxSlots: Int = PendulumTimeglassLevel.maxLoop
    /// The present the states are for.
    public let present: TimeglassPresent
    /// The level's horizon H, 1 … 120.
    public let horizon: Int
    /// The level's loop length L, 2 … 8.
    public let loop: Int
    /// The number of pendulums, 1 … 4.
    public let pendulumCount: Int
    /// Per pendulum (pivot x, reach d = X(x_k(a)) − pivot x, shift Δ_k = (X(x_k(a + 1)) − X(x_k(a))) · share, width
    /// gain g_k) (A4), padded with (0, 0, 0, 1) to 4: `u_rod`, and Δ_k the shift of shadow, bob and tag.
    public let rods: [SIMD4<Double>]
    /// The slide of the cursor rail in z, −0.5 · share.
    public let slide: Double
    /// The pointers' turn in radians, 2π · share ÷ L.
    public let turn: Double
    /// The first dial centre's x and the dials' z; dial k's centre lies at x + k.
    public let dialOrigin: SIMD2<Double>
    /// Per pendulum the 8 held flags of its dial record (false past the loop), padded to 4 × 8.
    public let held: [[Bool]]
    /// The slots in use, a mod L and (a + 1) mod L; their weights are 1 − share and share.
    public let slots: SIMD2<Int>
    /// Per pendulum the on-mark weight m(a) · (1 − share) + m(a + 1) · share, padded with 0 to 4.
    public let onMark: [Double]
    /// 0 none, 1 synced, 2 contact, from the verdict record's prefix only.
    public let verdict: Int
    /// Per pendulum whether its bob is locked (steel), padded with false to 4.
    public let locked: [Bool]

    /// The states of `snapshot` at `present`. A present whose tick is not the snapshot's, or a share at the horizon,
    /// is drawn at rest on the snapshot's tick (share 0).
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(records). Deterministic.
    public init(snapshot: TimeglassSceneSnapshot, level: PendulumTimeglassLevel, present: TimeglassPresent) {
        let a: Int = snapshot.tick
        let moves: Bool = present.tick == a && a < level.horizon
        let p: TimeglassPresent = moves ? present : TimeglassPresent(tick: a)
        let share: Double = p.share, span: Double = TimeglassShading.rodSpan
        var rods: [SIMD4<Double>] = [], onMark: [Double] = [], locked: [Bool] = [], held: [[Bool]] = []
        for (k, echo) in snapshot.echoes.enumerated() {
            let from: Int = echo.positions[a], to: Int = echo.positions[min(a + 1, level.horizon)]
            let pivot: Double = PendulumTimeglassSceneCompiler.lineX(level, level.pivots[k])
            let x: Double = PendulumTimeglassSceneCompiler.lineX(level, from)
            let shift: Double = (PendulumTimeglassSceneCompiler.lineX(level, to) - x) * share
            let d: Double = x - pivot
            let gain: Double = (span * span + (d + shift) * (d + shift)).squareRoot()
                / (span * span + d * d).squareRoot()
            rods.append(SIMD4<Double>(pivot, d, shift, gain))
            onMark.append((from == level.marks[k] ? 1 - share : 0) + (to == level.marks[k] ? share : 0))
            locked.append(snapshot.pendulums[k].locked)
            let text: String = snapshot.parts.first { $0.kind == .dial && $0.index == k }?.records ?? ""
            let flags: [Bool] = TimeglassPartCodes.heldFlags(text, loop: level.loop) ?? []
            held.append(flags + Array(repeating: false, count: max(0, Self.maxSlots - flags.count)))
        }
        let count: Int = snapshot.echoes.count
        while rods.count < Self.maxPendulums {
            rods.append(SIMD4<Double>(0, 0, 0, 1))
            onMark.append(0)
            locked.append(false)
            held.append(Array(repeating: false, count: Self.maxSlots))
        }
        let first: Vec3 = PendulumTimeglassSceneCompiler.dialCentre(0, count: count)
        self.present = p
        self.horizon = level.horizon
        self.loop = level.loop
        self.pendulumCount = count
        self.rods = rods
        self.slide = -TimeglassShading.tickPitch * share
        self.turn = 2 * Double.pi * share / Double(level.loop)
        self.dialOrigin = SIMD2<Double>(first.x, first.z)
        self.held = held
        self.slots = SIMD2<Int>(a % level.loop, (a + 1) % level.loop)
        self.onMark = onMark
        self.verdict = snapshot.verdict.map { $0.hasPrefix("synced:") ? 1 : 2 } ?? 0
        self.locked = locked
    }

    /// max(0, 1 − |t − τ|). Range: 0 … 1. Cost: O(1). Deterministic.
    public func presence(tick: Int) -> Double { max(0, 1 - abs(Double(tick) - present.tau)) }

    /// clamp(τ − t, 0, 1): 1 on the past side, 0 at and after the present, linear in between (A1). Cost: O(1).
    /// Deterministic.
    public func sand(tick: Int) -> Double { min(max(present.tau - Double(tick), 0), 1) }
}
