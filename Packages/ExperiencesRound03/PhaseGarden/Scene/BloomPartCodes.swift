// BloomPartCodes — feature R03-G21-05 T-R03G2105-008, 012, 016, 020 (agent A) (FR-R03G2105-005 … 008, 011;
// data-model.md §Derived values; research D1, D4, D5, D10; contract
// specs/r03-g21-05-glsl-lighting-and-post-processing-v/contracts/motion.md). What the shading knows about a snapshot:
// the present (a compiled tick and the share of the step after it, from the shared `TickBlend`), the vertex codes of
// the merged parts, the split and the far-to-near orders of the flowers, and every state as uniforms.
//
// The code runs follow the merge order of the scene compiler and the vertex counts of its shared builders on the
// snapshot's detail row; a part whose runs do not add up to its vertex count is refused and drawn uncoded, never
// guessed. Every state comes from the records of the drawn snapshots, the level, the present and the look; no rule of
// the play is evaluated here, neither the readout nor the judgement text is parsed, and the direction of a step is
// unknown to every value, so a step back shows the frames of the step forward.
import PhaseGardenCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes
import VisualCoreShaderSource

/// The present the look is drawn at: a compiled tick and the share of the step after it.
///
/// Range: share 0 ..< 1. Cost: O(1). Deterministic.
public struct BloomPresent: Sendable, Equatable {
    /// The tick at rest, or the lower tick a of the step.
    public let tick: Int
    /// The share p of the step to `tick` + 1, 0 ..< 1; exactly 0 at rest.
    public let share: Double

    /// τ = tick + share. Range: `tick` ..< `tick` + 1. Cost: O(1). Deterministic.
    public var tau: Double { Double(tick) + share }

    /// At rest on `tick`. Range: any tick. Cost: O(1). Deterministic.
    public init(tick: Int) {
        self.init(tick: tick, share: 0)
    }

    /// At rest on `blend.restingTick` when it has one, else (`blend.lower`, `blend.progress`). Range: any blend.
    /// Cost: O(1). Deterministic.
    public init(blend: TickBlend) {
        if let resting = blend.restingTick {
            self.init(tick: resting, share: 0)
        } else {
            self.init(tick: blend.lower, share: blend.progress)
        }
    }

    /// An unchecked present; the tests take share 1 here to compare a step's end with the upper snapshot. Cost: O(1).
    init(tick: Int, share: Double) {
        self.tick = tick
        self.share = share
    }

    /// The growth share G = clamp(p ÷ hold, 0, 1), `TickBlend.windowShare` from 0 to `hold`. Range: 0 … 1. Cost:
    /// O(1). Deterministic.
    public func growth(hold: Double) -> Double {
        TickBlend.windowShare(share, from: 0, to: hold)
    }

    /// The opening share O = clamp((p − hold) ÷ (1 − hold), 0, 1), `TickBlend.windowShare` from `hold` to 1. Range:
    /// 0 … 1, above 0 only where the growth is 1. Cost: O(1). Deterministic.
    public func opening(hold: Double) -> Double {
        TickBlend.windowShare(share, from: hold, to: 1)
    }
}

/// The nine drawn kinds. The raw value is `PG_PROGRAM` and the program class; the backdrop is program 9 and no kind.
///
/// Range: 0 … 8. Cost: O(1). Deterministic.
public enum BloomDrawKind: Int, Sendable, CaseIterable {
    /// Seven scene parts, a flower drawn as plant, corolla and petals; the petals are the translucent class.
    case ground = 0, loop, pollen, plant, corolla, petals, trail, cursor, verdict
}

/// The part codes in uv.x at scale 64, the split of a coded flower and the far-to-near orders.
///
/// Range: parts of a snapshot compiled from the level. Cost: stated per function. Deterministic.
public enum BloomPartCodes {
    /// The code scale, 64 (codes 0 … 29 are used). Range: one constant. Cost: O(1). Deterministic.
    public static let scale: Int = 64
    /// The code of a flower's corolla.
    static let corollaCode: Int = 2
    /// The code of petal 0.
    static let firstPetal: Int = 8
    /// The code of pip 0; also the first code after the petals' that a plant keeps.
    static let firstPip: Int = 24
    /// The vertices of a glyph prism per flower: circle, triangle, square and diamond.
    private static let glyphVertices: [Int] = [72, 18, 24, 24]

    /// The runs of `part` of `snapshot` in vertex order; nil for ground, trail and wilt frame.
    ///
    /// Range: codes 0 … 29; the counts add up to the part's vertices. Cost: O(pieces). Deterministic.
    /// - Throws: `.codes(part: "<kind> <index>")` when they do not add up, or the records do not fit the level.
    public static func runs(_ part: BloomScenePart, snapshot: BloomSceneSnapshot,
                            level: PhaseGardenLevel) throws(BloomLookError) -> [VertexCodeRun]? {
        let refused: BloomLookError = .codes(part: "\(part.kind.rawValue) \(part.index)")
        let row: Int = min(max(snapshot.detailTier, 0), BloomSceneDetail.table.count - 1)
        let d: BloomSceneDetail = BloomSceneDetail.table[row]
        let sector: Int = 6 * (2 * d.arcSteps + 2)
        let capsule: Int = 4 * d.capsuleSegments * d.capsuleSegments + 2 * d.capsuleSegments + 2
        let ball: Int = 4 * d.sphereSegments * d.sphereSegments + 1
        let ring: Int = 5 * (d.ringSegments + 1)
        var runs: [VertexCodeRun] = []
        func add(_ code: Int, _ count: Int) { runs.append(VertexCodeRun(count: count, code: code)) }
        switch part.kind {
        case .ground, .trail: return nil
        case .loop:
            let edge: Int = 2 * d.bevelSegments + 2
            let box: Int = 6 * edge * edge - 4
            let values: [Int] = snapshot.gusts.values
            guard values.count == level.loop, values.allSatisfy({ $0 >= 0 && $0 <= glyphVertices.count }) else {
                throw refused
            }
            for slot in 0..<values.count { add(slot, sector) }
            for (slot, value) in values.enumerated() where value > 0 { add(8 + slot, glyphVertices[value - 1]) }
            for slot in 0..<values.count {
                let locked: Bool = level.locked.contains(slot)
                add(locked ? 17 : 16, locked ? box : ball)
            }
        case .pollen:
            for (link, nudge) in level.linkNudge.enumerated() {
                add(2 * link, capsule)
                if nudge > 0 { add(2 * link + 1, nudge * ball) }
            }
        case .flower:
            let k: Int = part.index
            guard k >= 0, k < min(level.flowerCount, glyphVertices.count), snapshot.flowers.indices.contains(k) else {
                throw refused
            }
            add(0, capsule)
            for petal in 0..<level.periods[k] { add(firstPetal + petal, sector) }
            add(1, glyphVertices[k])
            if snapshot.flowers[k].bloom != nil { add(corollaCode, ring) }
            for pip in 0..<max(level.stamina[k], 0) { add(firstPip + pip, sector) }
        case .cursor:
            add(0, ring)
            add(1, ball)
        case .verdict:
            guard BloomVerdictRecord(snapshot.verdict).kind == BloomVerdictRecord.synced else { return nil }
            add(0, ring)
            if level.hold > 0 { add(1, ring) }
        }
        var total: Int = 0
        for run in runs { total += run.count }
        guard total == part.mesh.positions.count else { throw refused }
        return runs
    }

    /// The coded copy of `part` through `VertexCode.coded`; nil where `runs` is nil. Range: as `runs`. Cost: O(part
    /// vertices). Deterministic.
    /// - Throws: `.codes(part: "<kind> <index>")`, as `runs` or for a refusal of the shared coding.
    public static func coded(_ part: BloomScenePart, snapshot: BloomSceneSnapshot,
                             level: PhaseGardenLevel) throws(BloomLookError) -> Mesh? {
        guard let runs = try runs(part, snapshot: snapshot, level: level) else { return nil }
        do {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: "\(part.kind.rawValue) \(part.index)")
        }
    }

    /// The three drawn meshes of a coded flower: the plant (codes 0, 1 and 24 …), the corolla (code 2; nil when the
    /// flower holds none) and the petals (codes 8 …), whose triangles stand in the blocks of `order`. Each keeps every
    /// vertex (`Mesh.subMesh(triangles:)`).
    ///
    /// Range: a coded flower; `order` a permutation of its petals (a petal left out is not drawn). Cost: O(triangles
    /// · petals). Deterministic.
    public static func split(_ coded: Mesh, order: [Int]) -> (plant: Mesh, corolla: Mesh?, petals: Mesh) {
        func triangles(_ codes: ClosedRange<Int>) -> [Int] {
            VertexCode.triangles(of: coded, codes: codes, scale: scale)
        }
        let corolla: [Int] = triangles(corollaCode...corollaCode)
        var petals: [Int] = []
        for petal in order { petals += triangles((firstPetal + petal)...(firstPetal + petal)) }
        return (coded.subMesh(triangles: triangles(0...1) + triangles(firstPip...(scale - 1))),
                corolla.isEmpty ? nil : coded.subMesh(triangles: corolla), coded.subMesh(triangles: petals))
    }

    /// The flowers far to near from `eye`, by `SphereFraming.farToNear` of their head centres; ties by index.
    ///
    /// Range: a permutation of 0 ..< `count`; empty for a count below 1. Cost: O(count log count). Deterministic.
    public static func headOrder(flowers count: Int, eye: Vec3) -> [Int] {
        var centres: [Vec3] = []
        for flower in 0..<max(count, 0) { centres.append(headCentre(flower, of: count)) }
        return SphereFraming.farToNear(centres, eye: eye)
    }

    /// The petals of flower `flower` of `count` with `period` petals far to near from `eye`, by
    /// `SphereFraming.farToNear` of their centres (radius 0.26 about the head, y 0.86); ties by index.
    ///
    /// Range: a permutation of 0 ..< `period`; empty for a period below 1. Cost: O(period log period). Deterministic.
    public static func petalOrder(flower: Int, of count: Int, period: Int, eye: Vec3) -> [Int] {
        let head: Vec3 = headCentre(flower, of: count)
        var centres: [Vec3] = []
        for petal in 0..<max(period, 0) {
            centres.append(SpokeLayout.point(around: head, radius: BloomShading.petalCentre, spoke: petal, of: period,
                                             y: BloomShading.headY))
        }
        return SphereFraming.farToNear(centres, eye: eye)
    }

    /// The tick of a trail vertex from its plan radius √(x² + z²), by `GhostTrail.tick` with origin 2.40 and pitch
    /// 0.40. Range: any finite place; −1 for no tick. Cost: O(1). Deterministic.
    public static func beadTick(x: Double, z: Double) -> Int {
        GhostTrail.tick(at: (x * x + z * z).squareRoot(), origin: BloomShading.tickOrigin,
                        pitch: BloomShading.tickPitch)
    }

    /// Whether one step may be drawn from both: equal level fingerprint, gusts, tier and detail row, ticks a and
    /// a + 1. Range: any two snapshots. Cost: O(loop). Deterministic.
    public static func joins(_ lower: BloomSceneSnapshot, _ upper: BloomSceneSnapshot) -> Bool {
        upper.tick - 1 == lower.tick && upper.tier == lower.tier && upper.detailTier == lower.detailTier
            && upper.gusts == lower.gusts && upper.fingerprint == lower.fingerprint
    }

    /// The centre of flower `flower`'s head, spoke `flower` of `count` at radius 1.60, y 0.86. Cost: O(1).
    private static func headCentre(_ flower: Int, of count: Int) -> Vec3 {
        SpokeLayout.point(around: Vec3(0, 0, 0), radius: BloomShading.headRadius, spoke: flower, of: count,
                          y: BloomShading.headY)
    }
}

/// The verdict record "synced:<T>+<hold>" or "wilted:<t>:<f>" read once; any other text counts as none.
///
/// Range: kind 0, 1 or 2. Cost: O(record). Deterministic.
struct BloomVerdictRecord: Sendable, Equatable {
    /// The kind of a synced run, 1.
    static let synced: Int = 1
    /// The kind of a wilted run, 2.
    static let wilted: Int = 2
    /// 0 none, 1 synced, 2 wilted.
    let kind: Int
    /// The sync tick T or the wilt tick; 0 for none.
    let tick: Int
    /// The wilted flower; −1 otherwise.
    let flower: Int

    /// The record `text` of a snapshot. Cost: O(record). Deterministic.
    init(_ text: String?) {
        let words: [Substring] = (text ?? "").split(whereSeparator: { $0 == ":" || $0 == "+" })
        if words.count == 3, words[0] == "synced", let tick = Int(words[1]) {
            (self.kind, self.tick, self.flower) = (Self.synced, tick, -1)
        } else if words.count == 3, words[0] == "wilted", let tick = Int(words[1]), let flower = Int(words[2]) {
            (self.kind, self.tick, self.flower) = (Self.wilted, tick, flower)
        } else {
            (self.kind, self.tick, self.flower) = (0, 0, -1)
        }
    }
}

/// Every state the look shows in one frame, from one or two snapshots, the level, the present and the look only.
///
/// Range: arrays of fixed lengths (4 flowers, 12 petals, 6 pips, 8 slots, 12 links); an unused entry holds the value
/// in brackets. Cost: O(records) to build. Deterministic.
public struct BloomStateUniforms: Sendable, Equatable {
    /// The most flowers, 4. Range: one constant. Cost: O(1). Deterministic.
    public static let maxFlowers: Int = 4
    /// The most petals of a flower, 12. Range: one constant. Cost: O(1). Deterministic.
    public static let maxPetals: Int = 12
    /// The most pips of a flower, 6. Range: one constant. Cost: O(1). Deterministic.
    public static let maxPips: Int = 6
    /// The most slots of the dial, 8. Range: one constant. Cost: O(1). Deterministic.
    public static let maxSlots: Int = 8
    /// The most pollen links, 12. Range: one constant. Cost: O(1). Deterministic.
    public static let maxLinks: Int = 12

    /// The present the states are for.
    public let present: BloomPresent
    /// The level's horizon H, 1 … 120.
    public let horizon: Int
    /// The level's loop length L, 2 … 8.
    public let loop: Int
    /// The number of flowers n, 2 … 4.
    public let flowerCount: Int
    /// Per flower its period P, 3 … 12 (0).
    public let periods: [Int]
    /// Per slot 0 for calm or k + 1 for a gust on flower k (0).
    public let slotFlowers: [Int]
    /// The slots in use, a mod L and b mod L; equal at rest. Their weights are 1 − p and p.
    public let slots: SIMD2<Int>
    /// Per link its source flower (0).
    public let linkSources: [Int]
    /// Per flower and petal the tick it was born at; −1 for a petal that neither stands nor rises (−1).
    public let births: [[Int]]
    /// Per flower and petal the height share r, 0 … 1 (0).
    public let petalShares: [[Double]]
    /// Per flower and petal the light share, budShade … 1 (budShade).
    public let petalShades: [[Double]]
    /// Per flower and petal the drawn height over the lower snapshot's compiled one (1).
    public let petalScales: [[Double]]
    /// Per flower and pip the spent share u, 0 … 1 (0).
    public let spent: [[Double]]
    /// Per flower and pip the drawn height over the lower snapshot's compiled one (1).
    public let pipScales: [[Double]]
    /// Per flower the corolla's opening o, 0 … 1 (0).
    public let corollas: [Double]
    /// Per flower the bloom light β, 0 … 1; above 0 only in a synced run (0).
    public let lights: [Double]
    /// Per flower the released weight ρ of the links it sends, 0 … 1 (0).
    public let released: [Double]
    /// Per flower the grey weight A, 0 … 1 (0).
    public let greys: [Double]
    /// 0 none, 1 synced, 2 wilt, from the lower snapshot's verdict record.
    public let verdict: Int
    /// The reached weight y of the sync ring, 0 … 1.
    public let synced: Double
    /// The reached weight h of the hold ring, 0 … 1; 0 without a hold.
    public let held: Double
    /// The growth of the cursor ring's radius, 0.40 p.
    public let ringShift: Double
    /// The pointer's shift in x and z, R(2π p ÷ L) · c − c with c its centre at tick a.
    public let pointerShift: SIMD2<Double>

    /// The states at `present`. `upper` is nil at rest; a share without an upper snapshot that `joins` accepts, or a
    /// present of another tick, rests on `lower`'s tick (the drawing cuts before it asks for that).
    ///
    /// Range: snapshots compiled from `level`. Cost: O(records). Deterministic; no rule of the play is evaluated.
    public init(lower: BloomSceneSnapshot, upper: BloomSceneSnapshot?, level: PhaseGardenLevel, present: BloomPresent,
                look: BloomLook) {
        let a: Int = lower.tick
        var next: BloomSceneSnapshot = lower
        var now: BloomPresent = BloomPresent(tick: a)
        if let upper, present.share != 0, present.tick == a, BloomPartCodes.joins(lower, upper) {
            next = upper
            now = present
        }
        let b: Int = next.tick
        let steps: Bool = b != a
        let grown: Double = now.growth(hold: look.bloomHold)
        let opened: Double = now.opening(hold: look.bloomHold)
        let record: BloomVerdictRecord = BloomVerdictRecord(lower.verdict)
        let wins: Bool = record.kind == BloomVerdictRecord.synced
        func mixed(_ from: Bool, _ to: Bool) -> Double {
            let start: Double = from ? 1 : 0, end: Double = to ? 1 : 0
            return start + (end - start) * opened
        }
        func handed(_ from: Bool, _ to: Bool) -> Double {
            max(from ? 1 - grown : 0, to ? opened : 0)
        }
        func passes(_ tick: Int) -> Double { mixed(a >= tick, b >= tick) }

        let count: Int = min(lower.flowers.count, Self.maxFlowers)
        let petals: [Double] = Array(repeating: 0, count: Self.maxPetals)
        let pips: [Double] = Array(repeating: 0, count: Self.maxPips)
        var births: [[Int]] = Array(repeating: Array(repeating: -1, count: Self.maxPetals), count: Self.maxFlowers)
        var shares: [[Double]] = Array(repeating: petals, count: Self.maxFlowers)
        var shades: [[Double]] = Array(repeating: petals.map { _ in look.budShade }, count: Self.maxFlowers)
        var scales: [[Double]] = Array(repeating: petals.map { _ in 1 }, count: Self.maxFlowers)
        var spent: [[Double]] = Array(repeating: pips, count: Self.maxFlowers)
        var pipScales: [[Double]] = Array(repeating: pips.map { _ in 1 }, count: Self.maxFlowers)
        var periods: [Int] = Array(repeating: 0, count: Self.maxFlowers)
        var corollas: [Double] = Array(repeating: 0, count: Self.maxFlowers)
        var lights: [Double] = corollas, greys: [Double] = corollas
        for k in 0..<count {
            let from: BloomFlowerRecord = lower.flowers[k], to: BloomFlowerRecord = next.flowers[k]
            let blooms: Bool = steps && to.bloom != nil
            let born: [Int] = Self.births(lower.trails[k], tick: a, phase: from.phase)
            periods[k] = level.periods[k]
            for j in 0..<min(level.periods[k], Self.maxPetals) {
                let stands: Bool = j < from.phase
                let rises: Bool = !stands && (j < to.phase || blooms)
                var share: Double = stands ? 1 : (rises ? grown : 0)
                if blooms { share *= 1 - opened }
                shares[k][j] = share
                scales[k][j] = Self.height(share, flat: BloomShading.petalFlat, raised: BloomShading.petalRaised)
                    / (stands ? BloomShading.petalRaised : BloomShading.petalFlat)
                guard stands || rises else { continue }
                let birth: Int = stands ? born[j] : b
                births[k][j] = birth
                let weight: Double = GhostTrail.weight(age: max(0, now.tau - Double(birth)), life: look.ghostLife,
                                                       curve: look.ghostCurve, ghostFloor: look.petalFloor, opacity: 1)
                shades[k][j] = look.budShade + (weight - look.budShade) * share
            }
            for i in 0..<min(max(level.stamina[k], 0), Self.maxPips) {
                let share: Double = mixed(i < from.lone, i < to.lone)
                spent[k][i] = share
                pipScales[k][i] = Self.height(share, flat: BloomShading.pipFlat, raised: BloomShading.pipRaised)
                    / (i < from.lone ? BloomShading.pipRaised : BloomShading.pipFlat)
            }
            corollas[k] = handed(from.bloom != nil, to.bloom != nil)
            lights[k] = handed(wins && from.bloom == BloomSceneCode.common, wins && to.bloom == BloomSceneCode.common)
            if record.kind == BloomVerdictRecord.wilted, record.flower == k { greys[k] = passes(record.tick) }
        }
        var slotFlowers: [Int] = Array(repeating: 0, count: Self.maxSlots)
        for (slot, value) in lower.gusts.values.prefix(Self.maxSlots).enumerated() { slotFlowers[slot] = value }
        var sources: [Int] = Array(repeating: 0, count: Self.maxLinks)
        for (link, source) in level.linkFrom.prefix(Self.maxLinks).enumerated() { sources[link] = source }

        self.present = now
        self.horizon = level.horizon
        self.loop = level.loop
        self.flowerCount = count
        self.periods = periods
        self.slotFlowers = slotFlowers
        self.slots = SIMD2<Int>(a % level.loop, b % level.loop)
        self.linkSources = sources
        self.births = births
        self.petalShares = shares
        self.petalShades = shades
        self.petalScales = scales
        self.spent = spent
        self.pipScales = pipScales
        self.corollas = corollas
        self.lights = lights
        self.released = corollas
        self.greys = greys
        self.verdict = record.kind
        self.synced = wins ? passes(record.tick) : 0
        self.held = wins && level.hold > 0 ? passes(record.tick + level.hold) : 0
        self.ringShift = BloomShading.tickPitch * now.share
        self.pointerShift = steps ? Self.pointerShift(slot: a % level.loop, loop: level.loop, share: now.share) : .zero
    }

    /// The birth ticks of the `phase` raised petals of `trail` at `tick`: for petal j the first tick since the last
    /// bloom (or tick 0) whose phase is above j. Range: `phase` values, non-decreasing for a compiled record. Cost:
    /// O(tick + phase). Deterministic.
    private static func births(_ trail: BloomTrailRecord, tick: Int, phase: Int) -> [Int] {
        var at: Int = tick
        while at > 0, trail.blooms[at] == BloomSceneCode.none { at -= 1 }
        var births: [Int] = []
        for petal in 0..<max(phase, 0) {
            while at < tick, trail.phases[at] <= petal { at += 1 }
            births.append(at)
        }
        return births
    }

    /// The height at `share` between `flat` and `raised`, exact at 0 and 1. Range: `flat` … `raised`. Cost: O(1).
    private static func height(_ share: Double, flat: Double, raised: Double) -> Double {
        flat * (1 - share) + raised * share
    }

    /// R(2π · share ÷ loop) · c − c for the pointer compiled on spoke `slot`; `Mat3.rotation` in (x, z) turns
    /// clockwise seen from above. Cost: O(1). Deterministic.
    private static func pointerShift(slot: Int, loop: Int, share: Double) -> SIMD2<Double> {
        let centre: Vec3 = SpokeLayout.point(around: Vec3(0, 0, 0), radius: BloomShading.pointerReach, spoke: slot,
                                             of: loop, y: 0)
        let turned: Vec2 = Mat3.rotation(2 * Double.pi * share / Double(loop)).apply(Vec2(centre.x, centre.z))
        return SIMD2<Double>(turned.x - centre.x, turned.y - centre.z)
    }
}
