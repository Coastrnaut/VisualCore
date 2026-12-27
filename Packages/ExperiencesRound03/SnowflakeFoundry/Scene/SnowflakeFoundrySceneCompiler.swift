// SnowflakeFoundrySceneCompiler — feature R03-G24-04 T-R03G2404-018, 019, 021, 023, 028 (FR-R03G2404-001 … 009, 011,
// 012; spec C1 … C9; contract specs/r03-g24-04-procedural-geometry-scene-compiler/contracts/scene.md §1 … §5). The pure
// scene compiler of Snowflake Foundry: one fixed layout with x to the east, y up and −z to the north, one lattice step
// per world unit, the six-sided mould in the middle and the console with the six dials south of it. Places come from
// the shared `HexLayout`; every shape is a shared builder (`Mesh.flatPrism`, `Mesh.bevelledBox`, `Mesh.framed`,
// `Mesh.beads`, `Mesh.band`, `Mesh.revolution`, `Mesh.capsule`, `Mesh.merged`, `MeshOutline.polar`,
// `MeshOutline.star`). Frames, target and judgement come from one `SnowflakeFoundryMould.readout` per snapshot; the
// scene grows no ice, counts no neighbours and judges nothing.
//
// Inside a part the shapes are merged in the order of the part's records, with one vertex count per shape and row, so
// shape n of a part is its vertex run n (contract §3).
//
// Parts an edit may rebuild: mould, rim, studs, target, seeds and console depend on the level and the detail row only;
// a dial on its value, the clock on the tick, arms and ice on the rule and the tick, so `SnowflakeFoundrySceneCache`
// (SnowflakeFoundrySceneCache.swift) rebuilds only those whose key is new; the verdict is built per snapshot.
import SnowflakeFoundryCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The places of one level: the shared layout with this level's origin, the outline's corners and the dials. The only
/// place that turns bounds into world positions.
///
/// Range: a checked level (six bounds 1 … 6). Cost: O(6) to make. Deterministic.
struct SnowflakeFoundrySceneLayout: Sendable, Equatable {
    /// The console's distance from the outline: 0.30.
    static let consoleGap: Double = 0.30
    /// The least dial pitch: 1.2.
    static let leastPitch: Double = 1.2
    /// The dial pitch per unit of the outline box's longer side: 0.24.
    static let pitchShare: Double = 0.24
    /// The offset of the outline beyond the bounds: 1 (the kernel's own half-planes).
    static let outlineOffset: Double = 1
    /// The offset of the walls and the solved frame beyond the bounds: 7/8.
    static let wallOffset: Double = 0.875

    /// The six facet bounds.
    let mould: [Int]
    /// The origin for `HexLayout.point`: (−cx, 0, cr · `rowStep`) with (cx, cr) the middle of the outline's box. Each
    /// shape adds its own height.
    let origin: Vec3
    /// P, the distance of neighbouring dial columns: max(1.2, 0.24 · longer side of the outline's box); 1.2 … 3.36.
    let pitch: Double
    /// The z of the console's northern edge: the outline's southern edge + 0.30.
    let consoleNorth: Double

    /// The layout of `level`. Range: a checked level. Cost: O(6). Deterministic.
    init(level: SnowflakeFoundryLevel) {
        self.init(mould: level.mould)
    }

    /// The layout of the mould with bounds `mould`. Range: six bounds 1 … 6. Cost: O(6). Deterministic; x is exact, z
    /// has at most three roundings.
    init(mould: [Int]) {
        var columns: [Double] = []
        var rows: [Double] = []
        for index in 0..<SnowflakeFoundryLevel.dialCount {
            let place: (q: Double, r: Double) = Self.corner(mould, index, offset: Self.outlineOffset)
            columns.append(place.q + place.r / 2)
            rows.append(place.r)
        }
        let west: Double = columns.min() ?? 0
        let east: Double = columns.max() ?? 0
        let south: Double = rows.min() ?? 0
        let north: Double = rows.max() ?? 0
        let depth: Double = (north - south) * HexLayout.rowStep
        self.mould = mould
        self.origin = Vec3(-(west + east) / 2, 0, (south + north) / 2 * HexLayout.rowStep)
        self.pitch = max(Self.leastPitch, Self.pitchShare * max(east - west, depth))
        self.consoleNorth = depth / 2 + Self.consoleGap
    }

    /// The axial place of corner `index`, between facets index − 1 and index, with both bounds moved out by `offset`.
    ///
    /// Range: six bounds; `index` is wrapped to 0 … 5. Cost: O(1). Deterministic; exact for multiples of 1/8, because
    /// the determinant of neighbouring normals is 1.
    static func corner(_ bounds: [Int], _ index: Int, offset: Double) -> (q: Double, r: Double) {
        let second: Int = RingTurns.wrapped(index, count: SnowflakeFoundryLevel.dialCount)
        let first: Int = RingTurns.wrapped(index - 1, count: SnowflakeFoundryLevel.dialCount)
        let m: (a: Int, b: Int) = SnowflakeFoundryMould.normals[first]
        let n: (a: Int, b: Int) = SnowflakeFoundryMould.normals[second]
        let d: Double = Double(bounds[first]) + offset
        let e: Double = Double(bounds[second]) + offset
        return (q: d * Double(n.b) - e * Double(m.b), r: e * Double(m.a) - d * Double(n.a))
    }

    /// d(i−1) + d(i+1) − d(i) per facet i, the rim record: the cells along the facet minus one.
    ///
    /// Range: six bounds. Cost: O(6). Deterministic; exact.
    static func facetSteps(_ bounds: [Int]) -> [Int] {
        let count: Int = bounds.count
        var steps: [Int] = []
        for index in 0..<count {
            let before: Int = bounds[RingTurns.wrapped(index - 1, count: count)]
            let after: Int = bounds[RingTurns.wrapped(index + 1, count: count)]
            steps.append(before + after - bounds[index])
        }
        return steps
    }

    /// The world point of `cell`'s middle at height `y`. Range: total. Cost: O(1). Deterministic.
    func point(_ cell: SnowflakeFoundryCell, y: Double) -> Vec3 {
        HexLayout.point(cell, origin: origin) + Vec3(0, y, 0)
    }

    /// The world point of corner `index` at `offset` and height `y`. Range: as `corner`. Cost: O(1). Deterministic.
    func cornerPoint(_ index: Int, offset: Double, y: Double) -> Vec3 {
        let place: (q: Double, r: Double) = Self.corner(mould, index, offset: offset)
        return HexLayout.point(q: place.q, r: place.r, origin: origin) + Vec3(0, y, 0)
    }

    /// The world point of dial `dial`'s middle at height `y`: (k mod 3 − 1) P east, 0.65 P + 1.1 P · (k div 3) south
    /// of the console's northern edge.
    ///
    /// Range: 0 … 5. Cost: O(1). Deterministic.
    func dialPoint(_ dial: Int, y: Double) -> Vec3 {
        let column: Double = Double(dial % 3 - 1)
        let row: Double = Double(dial / 3)
        return Vec3(column * pitch, y, consoleNorth + 0.65 * pitch + 1.1 * pitch * row)
    }
}

/// What one snapshot shows, read once from the kernel before any mesh is built: the readout, the ages and arms of the
/// shown frame and the closing values.
///
/// Range: those of a board of a checked level. Cost: O(ice · ticks). Deterministic.
struct SnowflakeFoundrySceneFacts: Sendable {
    /// The rule shown.
    let rule: SnowflakeFoundryRule
    /// The tick shown.
    let tick: Int
    /// The one readout every part and record uses.
    let readout: SnowflakeFoundryReadout
    /// The ice of the shown frame, row-major.
    let ice: [SnowflakeFoundrySceneIce]
    /// The pairs of neighbouring ice cells of the shown frame: cell row-major, then direction 0, 1, 2.
    let arms: [(cell: SnowflakeFoundryCell, direction: Int)]
    /// The physical judgement at the last tick, else nil.
    let verdict: SnowflakeFoundryJudgement?
    /// `readoutHash(level, rule)`: 64 hex characters.
    let readoutHash: String
    /// `judge(level, rule).canonicalText`.
    let judgement: String
}

/// The pure scene compiler of Snowflake Foundry.
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give equal snapshots.
public enum SnowflakeFoundrySceneCompiler {
    /// The authored camera's yaw: 0 (north is up).
    public static let cameraYaw: Double = 0
    /// The authored camera's pitch: 1.0 radian (steep, so no spire hides the next row's plinth).
    public static let cameraPitch: Double = 1.0

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .crystalSolids
    /// The top of the mould and the console: 0.20.
    static let floorY: Double = 0.20
    /// The top of a plinth: 0.32.
    static let plinthTop: Double = 0.32
    /// The circumradius of a plinth: 0.54.
    static let plinthRadius: Double = 0.54
    /// What a wall is shorter than its side at the wall's offset: 0.24.
    static let wallInset: Double = 0.24
    /// The height of a wall: 0.24 (y 0.20 … 0.44).
    static let wallHeight: Double = 0.24
    /// The thickness of a wall: 0.10.
    static let wallThickness: Double = 0.10
    /// The centre height of a wall: 0.32.
    static let wallY: Double = 0.32
    /// The bevel of the walls and the lock bars: 0.02.
    static let barBevel: Double = 0.02
    /// The radius of a stud: 0.07.
    static let studRadius: Double = 0.07
    /// The sphere segments of a stud on every row: 2.
    static let studSegments: Int = 2
    /// The points of a seed star: 6.
    static let starPoints: Int = 6
    /// The radius of a star's tips: 0.46.
    static let starOuter: Double = 0.46
    /// The radius between a star's tips: 0.27.
    static let starInner: Double = 0.27
    /// The top of a star: 0.35 (it lies on the plinth).
    static let starTop: Double = 0.35
    /// The segments of a spire: 6.
    static let spireSegments: Int = 6
    /// The radius of an ice spire: 0.22.
    static let spireRadius: Double = 0.22
    /// The height of an ice spire of age 0: 0.42 (its tip at 0.62).
    static let spireHeight: Double = 0.42
    /// What a spire grows per tick of age: 0.06.
    static let spireGrowth: Double = 0.06
    /// The bottom of an arm: 0.36.
    static let armBottom: Double = 0.36
    /// The top of an arm: 0.44.
    static let armTop: Double = 0.44
    /// The height of the solved frame: 0.56.
    static let frameY: Double = 0.56
    /// The radius of the solved frame's corner balls: 0.12.
    static let frameBall: Double = 0.12
    /// The radius of the solved frame's rods: 0.03.
    static let frameRod: Double = 0.03
    /// How far a rod's axis stops short of a corner: 0.05, so the two rods of a corner stay apart.
    static let frameInset: Double = 0.05

    /// The middle of `cell` on the mould's floor (y 0.20): a cell mark or a step target.
    ///
    /// Range: total; a cell outside the mould is placed by the same formula (ask `SnowflakeFoundryMould.contains`
    /// first). Cost: O(6). Deterministic; exact in x.
    public static func cellPoint(_ level: SnowflakeFoundryLevel, _ cell: SnowflakeFoundryCell) -> Vec3 {
        SnowflakeFoundrySceneLayout(level: level).point(cell, y: floorY)
    }

    /// The middle of dial `dial` on the console (y 0.20).
    ///
    /// Range: total; an index outside 0 … 5 is clamped. Cost: O(6). Deterministic.
    public static func dialPoint(_ level: SnowflakeFoundryLevel, _ dial: Int) -> Vec3 {
        let index: Int = min(max(dial, 0), SnowflakeFoundryLevel.dialCount - 1)
        return SnowflakeFoundrySceneLayout(level: level).dialPoint(index, y: floorY)
    }

    /// P, the distance of neighbouring dial columns; the rows are 1.1 P apart.
    ///
    /// Range: 1.2 … 3.36 for a checked level. Cost: O(6). Deterministic.
    public static func dialPitch(_ level: SnowflakeFoundryLevel) -> Double {
        SnowflakeFoundrySceneLayout(level: level).pitch
    }

    /// The scene of `level` at `rule`, `tick` and quality `tier` (through a fresh `SnowflakeFoundrySceneCache`),
    /// planned against the tier's "Crystal solids" budget.
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … the level's ticks, `rule` a board of the level (checked in that order; nothing
    /// is built before the checks pass). Cost: one readout, one judgement, one readout hash, the parts of each row
    /// tried (at most 4) and one validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.tick`, `.rule(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule, tick: Int, tier: Int)
        throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot {
        let cache: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        return try cache.snapshot(rule: rule, tick: tick, tier: tier)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:aspect:)` of its bounds with
    /// yaw 0 and pitch 1.0.
    ///
    /// Range: any snapshot and aspect (width ÷ height; an aspect that is not finite and positive is framed as 1).
    /// Cost: O(1). Deterministic.
    public static func camera(_ snapshot: SnowflakeFoundrySceneSnapshot, aspect: Double = 1) -> OrbitCamera {
        var camera: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                               radius: snapshot.boundsRadius, aspect: aspect)
        camera.yaw = cameraYaw
        camera.pitch = cameraPitch
        return camera
    }
}

// MARK: - Checks and facts

extension SnowflakeFoundrySceneCompiler {
    /// The scene planned against an explicit `budget` (the step-down and refusal seam). As the public overload, which
    /// passes the tier's family budget down the same path.
    ///
    /// Range, cost and determinism: as the public overload; any `budget`.
    /// - Throws: `.tier`, `.tick`, `.rule(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    static func compile(_ level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule, tick: Int, tier: Int,
                        budget: FamilyBudget) throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneSnapshot {
        let cache: SnowflakeFoundrySceneCache = SnowflakeFoundrySceneCache(level: level)
        return try cache.snapshot(rule: rule, tick: tick, tier: tier, budget: budget)
    }

    /// The tier, then the tick, then the first failing board check; nothing is grown or built before they pass.
    ///
    /// Range: any input. Cost: O(6). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.tick(tick)` outside 0 … the level's ticks; `.rule(reason:)` with
    ///   `boardReason`'s text.
    static func validate(_ level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule, tick: Int,
                         tier: Int) throws(SnowflakeFoundrySceneError) {
        guard tier >= 0, tier < SnowflakeFoundrySceneDetail.table.count else { throw .tier(tier) }
        guard tick >= 0, tick <= level.ticks else { throw .tick(tick) }
        if let reason = boardReason(level, rule) { throw .rule(reason: reason) }
    }

    /// `SnowflakeFoundryPuzzle.isBoard`'s checks split by reason: "dials" (not six values), then per dial i "dial <i>"
    /// (outside 0 … 2), then per locked dial i "locked <i>" (not as stored); nil exactly where `isBoard` holds.
    ///
    /// Range: any rule; never traps. Cost: O(6). Deterministic.
    static func boardReason(_ level: SnowflakeFoundryLevel, _ rule: SnowflakeFoundryRule) -> String? {
        let dials: [Int] = rule.dials
        guard dials.count == SnowflakeFoundryLevel.dialCount else { return "dials" }
        for index in 0..<dials.count where dials[index] < 0 || dials[index] >= SnowflakeFoundryLevel.dialValues {
            return "dial \(index)"
        }
        for index in level.locked where dials[index] != level.dials[index] { return "locked \(index)" }
        return nil
    }

    /// The rule in base three, dial 0 the highest digit.
    ///
    /// Range: 0 … 728 for a board, one number per rule. Cost: O(6). Deterministic.
    static func ruleNumber(_ rule: SnowflakeFoundryRule) -> Int {
        var number: Int = 0
        for value in rule.dials { number = number * SnowflakeFoundryLevel.dialValues + value }
        return number
    }

    /// Per cell of `frames[tick]`, in its order, the tick since which it has been ice without a break, and its age.
    ///
    /// Range: total; [] for a tick without a frame. Cost: O(Σ frame cells up to `tick`). Deterministic.
    static func iceAges(_ frames: [[SnowflakeFoundryCell]], tick: Int) -> [SnowflakeFoundrySceneIce] {
        guard frames.indices.contains(tick) else { return [] }
        var since: [SnowflakeFoundryCell: Int] = [:]
        for time in 0...tick {
            var next: [SnowflakeFoundryCell: Int] = [:]
            for cell in frames[time] { next[cell] = since[cell] ?? time }
            since = next
        }
        var result: [SnowflakeFoundrySceneIce] = []
        for cell in frames[tick] {
            let start: Int = since[cell] ?? tick
            result.append(SnowflakeFoundrySceneIce(cell: cell, frozenAt: start, age: tick - start))
        }
        return result
    }

    /// The pairs of neighbouring cells of `cells`: per cell in order the directions 0, 1, 2 whose neighbour is in
    /// `cells` too, so every pair is named once.
    ///
    /// Range: distinct cells; at most 342 pairs in a mould. Cost: O(cells). Deterministic.
    static func armPairs(_ cells: [SnowflakeFoundryCell]) -> [(cell: SnowflakeFoundryCell, direction: Int)] {
        let present: Set<SnowflakeFoundryCell> = Set(cells)
        var result: [(cell: SnowflakeFoundryCell, direction: Int)] = []
        for cell in cells {
            let around: [SnowflakeFoundryCell] = cell.neighbours()
            for direction in 0..<3 where present.contains(around[direction]) {
                result.append((cell: cell, direction: direction))
            }
        }
        return result
    }

    /// The mould cells without a plinth: `cells` less `target`, in order. Range: any lists. Cost: O(cells).
    /// Deterministic.
    static func studCells(_ cells: [SnowflakeFoundryCell], target: [SnowflakeFoundryCell]) -> [SnowflakeFoundryCell] {
        let wanted: Set<SnowflakeFoundryCell> = Set(target)
        var result: [SnowflakeFoundryCell] = []
        for cell in cells where !wanted.contains(cell) { result.append(cell) }
        return result
    }

    /// The facts of `rule` at `tick`: one readout, the ages and arms of the frame, the readout hash and the judgement.
    ///
    /// Range: a board and a tick of the level. Cost: three kernel evaluations. Deterministic.
    static func facts(_ level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule,
                      tick: Int) -> SnowflakeFoundrySceneFacts {
        let readout: SnowflakeFoundryReadout = SnowflakeFoundryMould.readout(level, rule)
        let ice: [SnowflakeFoundrySceneIce] = iceAges(readout.frames, tick: tick)
        var cells: [SnowflakeFoundryCell] = []
        for entry in ice { cells.append(entry.cell) }
        return SnowflakeFoundrySceneFacts(rule: rule, tick: tick, readout: readout, ice: ice, arms: armPairs(cells),
                                          verdict: tick == level.ticks ? readout.judgement : nil,
                                          readoutHash: SnowflakeFoundryMould.readoutHash(level, rule),
                                          judgement: SnowflakeFoundryMould.judge(level, rule).canonicalText)
    }

    /// The colour role of `kind`: the role of the same name. Range: every kind. Cost: O(1). Deterministic.
    static func role(_ kind: SnowflakeFoundryScenePartKind) -> SnowflakeFoundrySceneColorRole {
        switch kind {
        case .mould: return .mould
        case .rim: return .rim
        case .studs: return .studs
        case .target: return .target
        case .seeds: return .seeds
        case .console: return .console
        case .dial: return .dial
        case .clock: return .clock
        case .arms: return .arms
        case .ice: return .ice
        case .verdict: return .verdict
        }
    }
}

// MARK: - Records

extension SnowflakeFoundrySceneCompiler {
    /// "<q.r>" of each cell joined by ",": the records of the target and the seeds. Range: any cells. Cost: O(cells).
    /// Deterministic.
    static func cellsText(_ cells: [SnowflakeFoundryCell]) -> String {
        var texts: [String] = []
        for cell in cells { texts.append(cell.text) }
        return texts.joined(separator: ",")
    }

    /// "<value>", then "l" when locked: a dial's records. Range: any value. Cost: O(1). Deterministic.
    static func dialText(value: Int, locked: Bool) -> String {
        String(value) + (locked ? "l" : "")
    }

    /// "<q.r>/<j>" of each arm joined by ",". Range: any pairs. Cost: O(arms). Deterministic.
    static func armsText(_ arms: [(cell: SnowflakeFoundryCell, direction: Int)]) -> String {
        var texts: [String] = []
        for arm in arms { texts.append(arm.cell.text + "/" + String(arm.direction)) }
        return texts.joined(separator: ",")
    }

    /// "<q.r>:<frozenAt>" of each ice cell joined by ",". Range: any ice. Cost: O(ice). Deterministic.
    static func iceText(_ ice: [SnowflakeFoundrySceneIce]) -> String {
        var texts: [String] = []
        for entry in ice { texts.append(entry.cell.text + ":" + String(entry.frozenAt)) }
        return texts.joined(separator: ",")
    }
}

// MARK: - Shapes

extension SnowflakeFoundrySceneCompiler {
    /// The outline of a hexagon of circumradius `radius` with corners to the north and south, like the lattice cells.
    ///
    /// Range: a finite positive radius. Cost: O(6). Deterministic. - Throws: `MeshError` from `MeshOutline.polar`.
    static func hexagon(_ radius: Double) throws(MeshError) -> [Vec2] {
        try MeshOutline.polar(radii: Array(repeating: radius, count: 6), samples: 1, from: Double.pi / 6)
    }

    /// `outline` as a closed prism from `bottom` to `top` round (`x`, `z`) of `centre` (its y is not read).
    ///
    /// Range: a simple outline, `bottom` < `top`. Cost: O(outline). Deterministic. - Throws: `MeshError` from
    /// `Mesh.flatPrism`.
    static func prism(_ outline: [Vec2], bottom: Double, top: Double, at centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.flatPrism(outline: outline, depth: top - bottom,
                           centre: Vec3(centre.x, (bottom + top) / 2, centre.z))
    }

    /// A six-sided faceted spire on the y axis: foot at y 0, `height` tall, widest (`radius`) at 0.30 of it, with the
    /// shoulder point (0.60 radius at 0.72 height) when `shouldered`; flat normals.
    ///
    /// Range: finite positive sizes. Cost: 108 vertices, 72 without the shoulder. Deterministic. - Throws: `MeshError`
    /// from `Mesh.revolution`.
    static func spire(radius: Double, height: Double, shouldered: Bool) throws(MeshError) -> Mesh {
        var profile: [Vec2] = [Vec2(0, 0), Vec2(0.86 * radius, 0), Vec2(radius, 0.30 * height)]
        if shouldered { profile.append(Vec2(0.60 * radius, 0.72 * height)) }
        profile.append(Vec2(0, height))
        return try Mesh.revolution(profile: profile, segments: spireSegments).withFlatNormals()
    }

    /// A hollow ring of `segments` flat sides round (`x`, `z`) of `centre`: `Mesh.band` with flat normals.
    ///
    /// Range: 0 < `inner` < `outer`, `bottom` < `top`. Cost: 24 · `segments` vertices. Deterministic. - Throws:
    /// `MeshError` from `Mesh.band`.
    static func ring(inner: Double, outer: Double, bottom: Double, top: Double, segments: Int,
                     at centre: Vec3) throws(MeshError) -> Mesh {
        try Mesh.band(inner: inner, outer: outer, bottom: bottom, top: top, segments: segments).withFlatNormals()
            .translated(by: Vec3(centre.x, 0, centre.z))
    }

    /// The outline of an arm that runs along direction `direction`: tips at 0.26 both ways, side tips at 0.15 between
    /// waists of 0.09 with 12 points, or the lozenge of 0.26 and 0.15 with 4.
    ///
    /// Range: `direction` 0 … 5; a `points` other than 12 gives the lozenge. Cost: O(points). Deterministic. - Throws:
    /// `MeshError` from `MeshOutline.polar`.
    static func armOutline(direction: Int, points: Int) throws(MeshError) -> [Vec2] {
        let half: [Double] = points == 12 ? [0.26, 0.09, 0.15, 0.09, 0.15, 0.09] : [0.26, 0.15]
        return try MeshOutline.polar(radii: half + half, samples: 1, from: Double(direction) * Double.pi / 3)
    }

    /// A lock mark: a bevelled bar of 0.60 `pitch` × 0.14 `pitch` × 0.14 `pitch` round `centre`.
    ///
    /// Range: a finite positive pitch. Cost: one box. Deterministic. - Throws: `MeshError` from `Mesh.bevelledBox`.
    static func lockBar(pitch: Double, at centre: Vec3, detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        let size: Vec3 = Vec3(0.60 * pitch, 0.14 * pitch, 0.14 * pitch)
        return try Mesh.bevelledBox(size: size, radius: barBevel, segments: detail.bevelSegments)
            .translated(by: centre)
    }

    /// Wall `facet`: a bevelled bar of (facet steps + 7/8 − 0.24) × 0.24 × 0.10 on the facet's line at offset 7/8, its
    /// axes the facet's direction, up and outward.
    ///
    /// Range: 0 … 5; the shortest wall is 0.635 long. Cost: one box. Deterministic. - Throws: `MeshError` from a
    /// builder.
    static func wall(_ layout: SnowflakeFoundrySceneLayout, facet: Int,
                     detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        let offset: Double = SnowflakeFoundrySceneLayout.wallOffset
        let steps: Int = SnowflakeFoundrySceneLayout.facetSteps(layout.mould)[facet]
        let size: Vec3 = Vec3(Double(steps) + offset - wallInset, wallHeight, wallThickness)
        let start: Vec3 = layout.cornerPoint(facet, offset: offset, y: wallY)
        let end: Vec3 = layout.cornerPoint(facet + 1, offset: offset, y: wallY)
        let along: Vec3 = HexLayout.direction(facet + 1)
        let up: Vec3 = Vec3(0, 1, 0)
        return try Mesh.bevelledBox(size: size, radius: barBevel, segments: detail.bevelSegments)
            .framed(origin: (start + end) * 0.5, x: along, y: up, z: along.cross(up))
    }

    /// Rod `facet` of the solved frame: a capsule of 0.03 from corner `facet` to the next, its axis 0.05 short of both.
    ///
    /// Range: 0 … 5. Cost: one capsule. Deterministic. - Throws: `MeshError` from `Mesh.capsule`.
    static func frameRodMesh(_ layout: SnowflakeFoundrySceneLayout, facet: Int,
                             detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        let offset: Double = SnowflakeFoundrySceneLayout.wallOffset
        let inset: Vec3 = HexLayout.direction(facet + 1) * frameInset
        let start: Vec3 = layout.cornerPoint(facet, offset: offset, y: frameY)
        let end: Vec3 = layout.cornerPoint(facet + 1, offset: offset, y: frameY)
        return try Mesh.capsule(from: start + inset, to: end - inset, radius: frameRod,
                                segments: detail.rodSegments)
    }
}

// MARK: - Part builders

extension SnowflakeFoundrySceneCompiler {
    /// `SceneMeshBuild.closed` under the part name "<kind> <index>": the built mesh, validated as closed.
    ///
    /// Range: any closure. Cost: the build and one validation. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a build error or an open mesh.
    static func closedMesh(_ kind: SnowflakeFoundryScenePartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(SnowflakeFoundrySceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: SnowflakeFoundrySceneError.self, make)
    }

    /// The mould: the slab on the six outline corners (offset 1), y 0 … 0.20.
    ///
    /// Range: any layout of a checked mould. Cost: 36 vertices. Deterministic. - Throws: `MeshError` from `flatPrism`.
    static func mouldMesh(_ layout: SnowflakeFoundrySceneLayout) throws(MeshError) -> Mesh {
        var outline: [Vec2] = []
        for index in 0..<SnowflakeFoundryLevel.dialCount {
            let corner: Vec3 = layout.cornerPoint(index, offset: SnowflakeFoundrySceneLayout.outlineOffset, y: 0)
            outline.append(Vec2(corner.x, -corner.z))
        }
        return try prism(outline, bottom: 0, top: floorY, at: Vec3(0, 0, 0))
    }

    /// The rim: walls 0 … 5, merged. Range: as `wall`. Cost: six boxes. Deterministic. - Throws: `MeshError` from a
    /// builder.
    static func rimMesh(_ layout: SnowflakeFoundrySceneLayout,
                        detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = []
        for facet in 0..<SnowflakeFoundryLevel.dialCount {
            meshes.append(try wall(layout, facet: facet, detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    /// The studs: a sphere of 0.07 at y 0.20 on every cell of `cells`, merged in order.
    ///
    /// Range: at least one cell. Cost: 17 vertices per cell. Deterministic. - Throws: `MeshError` from `Mesh.beads`.
    static func studsMesh(_ layout: SnowflakeFoundrySceneLayout,
                          cells: [SnowflakeFoundryCell]) throws(MeshError) -> Mesh {
        var centres: [Vec3] = []
        for cell in cells { centres.append(layout.point(cell, y: floorY)) }
        let stud: BeadShape = .sphere(radius: studRadius, segments: studSegments)
        return try Mesh.beads(at: centres, shapes: Array(repeating: stud, count: centres.count))
    }

    /// The plinths: a hexagon of 0.54, y 0.20 … 0.32, on every cell of `cells`, merged in order.
    ///
    /// Range: at least one cell. Cost: 36 vertices per cell. Deterministic. - Throws: `MeshError` from a builder.
    static func targetMesh(_ layout: SnowflakeFoundrySceneLayout,
                           cells: [SnowflakeFoundryCell]) throws(MeshError) -> Mesh {
        var centres: [Vec3] = []
        for cell in cells { centres.append(layout.point(cell, y: (floorY + plinthTop) / 2)) }
        let plinth: BeadShape = .badge(outline: try hexagon(plinthRadius), depth: plinthTop - floorY)
        return try Mesh.beads(at: centres, shapes: Array(repeating: plinth, count: centres.count))
    }

    /// The seed stars: six tips of 0.46 and 0.27 between them, y 0.32 … 0.35, on every cell of `cells`, merged in
    /// order.
    ///
    /// Range: at least one cell. Cost: 72 vertices per cell. Deterministic. - Throws: `MeshError` from a builder.
    static func seedsMesh(_ layout: SnowflakeFoundrySceneLayout,
                          cells: [SnowflakeFoundryCell]) throws(MeshError) -> Mesh {
        var centres: [Vec3] = []
        for cell in cells { centres.append(layout.point(cell, y: (plinthTop + starTop) / 2)) }
        let outline: [Vec2] = try MeshOutline.star(points: starPoints, outer: starOuter, inner: starInner)
        let star: BeadShape = .badge(outline: outline, depth: starTop - plinthTop)
        return try Mesh.beads(at: centres, shapes: Array(repeating: star, count: centres.count))
    }

    /// The console: a slab 3 P wide and 2.4 P deep, y 0 … 0.20, south of `consoleNorth`.
    ///
    /// Range: any layout. Cost: 24 vertices. Deterministic. - Throws: `MeshError` from `flatPrism`.
    static func consoleMesh(_ layout: SnowflakeFoundrySceneLayout) throws(MeshError) -> Mesh {
        let x: Double = 1.5 * layout.pitch
        let z: Double = 1.2 * layout.pitch
        let outline: [Vec2] = [Vec2(-x, -z), Vec2(x, -z), Vec2(x, z), Vec2(-x, z)]
        return try prism(outline, bottom: 0, top: floorY, at: Vec3(0, 0, layout.consoleNorth + z))
    }

    /// Dial `index`: six hexagonal tiles round its middle in direction order, the first index + 1 tall; the middle
    /// (`dialMiddle`); then 0.50 P south the free ball or the lock bar.
    ///
    /// Range: `index` 0 … 5, `value` 0 … 2 (another value shows the inert disc). Cost: eight shapes. Deterministic.
    /// - Throws: `MeshError` from a builder.
    static func dialMesh(_ layout: SnowflakeFoundrySceneLayout, index: Int, value: Int, locked: Bool,
                         detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        let p: Double = layout.pitch
        let centre: Vec3 = layout.dialPoint(index, y: floorY)
        let tile: [Vec2] = try hexagon(0.13 * p)
        var meshes: [Mesh] = []
        for direction in 0..<HexCell.directions.count {
            let place: Vec3 = centre + HexLayout.direction(direction) * (0.27 * p)
            let height: Double = (direction <= index ? 0.20 : 0.04) * p
            meshes.append(try prism(tile, bottom: floorY, top: floorY + height, at: place))
        }
        meshes.append(try dialMiddle(value, pitch: p, at: centre, detail: detail))
        let mark: Vec3 = centre + Vec3(0, 0.07 * p, 0.50 * p)
        if locked {
            meshes.append(try lockBar(pitch: p, at: mark, detail: detail))
        } else {
            meshes.append(try Mesh.sphere(centre: mark, radius: 0.07 * p, segments: detail.ballSegments))
        }
        return try Mesh.merged(meshes)
    }

    /// The middle of a dial at `centre` on the console: a 12-cornered disc (0.10 P, 0.05 P high) for inert, a spire
    /// (0.12 P, 0.46 P high) for freeze (1), a hollow band (0.06 P … 0.12 P, 0.10 P high) for thaw (2).
    ///
    /// Range: 0 … 2; another value gives the disc. Cost: at most 288 vertices. Deterministic. - Throws: `MeshError`
    /// from a builder.
    static func dialMiddle(_ value: Int, pitch p: Double, at centre: Vec3,
                           detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        switch value {
        case 1:
            return try spire(radius: 0.12 * p, height: 0.46 * p, shouldered: detail.shoulderedSpires)
                .translated(by: centre)
        case 2:
            return try ring(inner: 0.06 * p, outer: 0.12 * p, bottom: floorY, top: floorY + 0.10 * p, segments: 12,
                            at: centre)
        default:
            let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: 0.10 * p, count: 12), samples: 1)
            return try prism(outline, bottom: floorY, top: floorY + 0.05 * p, at: centre)
        }
    }

    /// The clock: `ticks` hexagonal pips of 0.10 P from west to east, P ÷ 3 apart, 0.15 P south of the console's
    /// northern edge; the first `tick` are 0.24 P tall, the others 0.05 P.
    ///
    /// Range: `ticks` 1 … 8. Cost: 36 vertices per pip. Deterministic. - Throws: `MeshError` from a builder.
    static func clockMesh(_ layout: SnowflakeFoundrySceneLayout, tick: Int, ticks: Int) throws(MeshError) -> Mesh {
        let p: Double = layout.pitch
        let outline: [Vec2] = try hexagon(0.10 * p)
        let middle: Double = Double(ticks - 1) / 2
        var meshes: [Mesh] = []
        for pip in 0..<ticks {
            let place: Vec3 = Vec3((Double(pip) - middle) * p / 3, 0, layout.consoleNorth + 0.15 * p)
            let height: Double = (pip < tick ? 0.24 : 0.05) * p
            meshes.append(try prism(outline, bottom: floorY, top: floorY + height, at: place))
        }
        return try Mesh.merged(meshes)
    }

    /// The arms: per pair of `arms` one arm along its direction with its middle between both cells, y 0.36 … 0.44,
    /// merged in order.
    ///
    /// Range: at least one pair, directions 0 … 2. Cost: 72 or 24 vertices per arm. Deterministic. - Throws:
    /// `MeshError` from a builder.
    static func armsMesh(_ layout: SnowflakeFoundrySceneLayout,
                         arms: [(cell: SnowflakeFoundryCell, direction: Int)],
                         detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        var shapes: [Mesh] = []
        for direction in 0..<3 {
            let outline: [Vec2] = try armOutline(direction: direction, points: detail.armPoints)
            shapes.append(try prism(outline, bottom: armBottom, top: armTop, at: Vec3(0, 0, 0)))
        }
        var meshes: [Mesh] = []
        meshes.reserveCapacity(arms.count)
        for arm in arms {
            let half: Vec3 = HexLayout.direction(arm.direction) * 0.5
            meshes.append(shapes[arm.direction].translated(by: layout.point(arm.cell, y: 0) + half))
        }
        return try Mesh.merged(meshes)
    }

    /// The ice: per cell of `ice` a spire of 0.22 on the floor, 0.42 + 0.06 · age tall, merged in order.
    ///
    /// Range: at least one cell, ages ≥ 0. Cost: 108 or 72 vertices per cell. Deterministic. - Throws: `MeshError`
    /// from a builder.
    static func iceMesh(_ layout: SnowflakeFoundrySceneLayout, ice: [SnowflakeFoundrySceneIce],
                        detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        var shapes: [Int: Mesh] = [:]
        var meshes: [Mesh] = []
        meshes.reserveCapacity(ice.count)
        for entry in ice {
            let shape: Mesh
            if let known = shapes[entry.age] {
                shape = known
            } else {
                shape = try spire(radius: spireRadius, height: spireHeight + spireGrowth * Double(entry.age),
                                  shouldered: detail.shoulderedSpires)
                shapes[entry.age] = shape
            }
            meshes.append(shape.translated(by: layout.point(entry.cell, y: floorY)))
        }
        return try Mesh.merged(meshes)
    }

    /// The verdict: for `solved` a ball of 0.12 on corners 0 … 5, then rods 0 … 5, all at y 0.56 and offset 7/8; for
    /// `missing` a six-sided cup round the empty plinth; for `excess` a four-sided fence round the spire's foot.
    ///
    /// Range: a physical judgement. Cost: at most 1,134 vertices. Deterministic. - Throws: `.invalidInput` for
    /// `impossible` (never a physical judgement); otherwise `MeshError` from a builder.
    static func verdictMesh(_ layout: SnowflakeFoundrySceneLayout, judgement: SnowflakeFoundryJudgement,
                            detail: SnowflakeFoundrySceneDetail) throws(MeshError) -> Mesh {
        switch judgement {
        case .solved:
            let facets: Int = SnowflakeFoundryLevel.dialCount
            var meshes: [Mesh] = []
            for index in 0..<facets {
                let centre: Vec3 = layout.cornerPoint(index, offset: SnowflakeFoundrySceneLayout.wallOffset,
                                                      y: frameY)
                meshes.append(try Mesh.sphere(centre: centre, radius: frameBall, segments: detail.ballSegments))
            }
            for facet in 0..<facets { meshes.append(try frameRodMesh(layout, facet: facet, detail: detail)) }
            return try Mesh.merged(meshes)
        case .missing(let cell):
            return try cup(at: layout.point(cell, y: 0))
        case .excess(let cell):
            return try fence(at: layout.point(cell, y: 0))
        case .impossible:
            throw .invalidInput("impossible is not a physical judgement")
        }
    }

    /// The cup of a missing cell: 0.44 … 0.54, y 0.32 … 0.60, six sides, flat normals. Range: finite `centre`. Cost:
    /// 144 vertices. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func cup(at centre: Vec3) throws(MeshError) -> Mesh {
        try ring(inner: 0.44, outer: 0.54, bottom: plinthTop, top: 0.60, segments: 6, at: centre)
    }

    /// The fence of an excess cell: 0.34 … 0.46, y 0.20 … 0.32, four sides, flat normals. Range: finite `centre`.
    /// Cost: 96 vertices. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func fence(at centre: Vec3) throws(MeshError) -> Mesh {
        try ring(inner: 0.34, outer: 0.46, bottom: floorY, top: 0.32, segments: 4, at: centre)
    }
}

// MARK: - Test seams

#if DEBUG || VISUALCORE_AUTOMATION
extension SnowflakeFoundrySceneCompiler {
    /// The detail row `row`. Range: 0 … 3. Cost: O(1). Deterministic. - Throws: `.tier(row)` outside it.
    static func detailRow(_ row: Int) throws(SnowflakeFoundrySceneError) -> SnowflakeFoundrySceneDetail {
        guard SnowflakeFoundrySceneDetail.table.indices.contains(row) else { throw .tier(row) }
        return SnowflakeFoundrySceneDetail.table[row]
    }

    /// The layout of the largest mould (every bound 6). Range: one layout. Cost: O(6). Deterministic.
    static var widestLayout: SnowflakeFoundrySceneLayout {
        SnowflakeFoundrySceneLayout(mould: Array(repeating: SnowflakeFoundryLevel.maxBound,
                                                 count: SnowflakeFoundryLevel.dialCount))
    }

    /// The 14 shapes of detail row `row`, each validated as closed, on the largest mould and in the probe's order:
    /// mould, bar, stud, plinth, star, console, disc, spire, thaw, ball, arm, rod, cup, fence.
    ///
    /// Range: 0 … 3. Cost: 14 builds and validations. Deterministic.
    /// - Throws: `.tier(row)`; `.mesh(part: <name>, reason:)`.
    static func pieceMeshes(row: Int) throws(SnowflakeFoundrySceneError) -> [(name: String, mesh: Mesh)] {
        let detail: SnowflakeFoundrySceneDetail = try detailRow(row)
        let layout: SnowflakeFoundrySceneLayout = widestLayout
        let p: Double = layout.pitch
        let zero: Vec3 = Vec3(0, 0, 0)
        let cell: [SnowflakeFoundryCell] = [.origin]
        let fresh: [SnowflakeFoundrySceneIce] = [SnowflakeFoundrySceneIce(cell: .origin, frozenAt: 0, age: 0)]
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(SnowflakeFoundrySceneError) {
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: SnowflakeFoundrySceneError.self, make)
            pieces.append((name: name, mesh: mesh))
        }
        try add("mould") { () throws(MeshError) -> Mesh in try mouldMesh(layout) }
        try add("bar") { () throws(MeshError) -> Mesh in try wall(layout, facet: 0, detail: detail) }
        try add("stud") { () throws(MeshError) -> Mesh in try studsMesh(layout, cells: cell) }
        try add("plinth") { () throws(MeshError) -> Mesh in try targetMesh(layout, cells: cell) }
        try add("star") { () throws(MeshError) -> Mesh in try seedsMesh(layout, cells: cell) }
        try add("console") { () throws(MeshError) -> Mesh in try consoleMesh(layout) }
        try add("disc") { () throws(MeshError) -> Mesh in try dialMiddle(0, pitch: p, at: zero, detail: detail) }
        try add("spire") { () throws(MeshError) -> Mesh in try iceMesh(layout, ice: fresh, detail: detail) }
        try add("thaw") { () throws(MeshError) -> Mesh in try dialMiddle(2, pitch: p, at: zero, detail: detail) }
        try add("ball") { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: zero, radius: frameBall, segments: detail.ballSegments)
        }
        try add("arm") { () throws(MeshError) -> Mesh in
            try armsMesh(layout, arms: [(cell: .origin, direction: 0)], detail: detail)
        }
        try add("rod") { () throws(MeshError) -> Mesh in try frameRodMesh(layout, facet: 0, detail: detail) }
        try add("cup") { () throws(MeshError) -> Mesh in try cup(at: zero) }
        try add("fence") { () throws(MeshError) -> Mesh in try fence(at: zero) }
        return pieces
    }

    /// The 16 parts of the rules bound on detail row `row`, each kind at the most the rules allow at once on its own,
    /// so no level reaches the sum: the largest mould, 126 studs, 127 plinths, 3 stars, six thawing dials of which
    /// five are locked, 8 pips, ice of age 8 on all 127 cells with its 342 arms, and the solved frame.
    ///
    /// Range: 0 … 3. Cost: at most 54,101 vertices. Deterministic.
    /// - Throws: `.tier(row)`; `.mesh(part:reason:)`.
    static func rulesBoundParts(row: Int) throws(SnowflakeFoundrySceneError) -> [SnowflakeFoundryScenePart] {
        let detail: SnowflakeFoundrySceneDetail = try detailRow(row)
        let layout: SnowflakeFoundrySceneLayout = widestLayout
        var cells: [SnowflakeFoundryCell] = []
        for radius in 0...SnowflakeFoundryLevel.maxBound { cells += HexCell.ring(radius) }
        cells.sort()
        let studs: [SnowflakeFoundryCell] = studCells(cells, target: [.origin])
        let seeds: [SnowflakeFoundryCell] = Array(cells.prefix(SnowflakeFoundryLevel.maxSeeds))
        let ticks: Int = SnowflakeFoundryLevel.maxTicks
        let arms: [(cell: SnowflakeFoundryCell, direction: Int)] = armPairs(cells)
        var ice: [SnowflakeFoundrySceneIce] = []
        for cell in cells { ice.append(SnowflakeFoundrySceneIce(cell: cell, frozenAt: 0, age: ticks)) }
        var parts: [SnowflakeFoundryScenePart] = []
        func add(_ kind: SnowflakeFoundryScenePartKind, _ index: Int, _ records: String,
                 _ make: () throws(MeshError) -> Mesh) throws(SnowflakeFoundrySceneError) {
            let mesh: Mesh = try closedMesh(kind, index: index, make)
            parts.append(SnowflakeFoundryScenePart(kind: kind, index: index, mesh: mesh, records: records,
                                                   role: role(kind)))
        }
        let steps: [Int] = SnowflakeFoundrySceneLayout.facetSteps(layout.mould)
        try add(.mould, 0, CurriculumText.joined(layout.mould)) { () throws(MeshError) -> Mesh in
            try mouldMesh(layout)
        }
        try add(.rim, 0, CurriculumText.joined(steps)) { () throws(MeshError) -> Mesh in
            try rimMesh(layout, detail: detail)
        }
        try add(.studs, 0, String(studs.count)) { () throws(MeshError) -> Mesh in try studsMesh(layout, cells: studs) }
        try add(.target, 0, cellsText(cells)) { () throws(MeshError) -> Mesh in try targetMesh(layout, cells: cells) }
        try add(.seeds, 0, cellsText(seeds)) { () throws(MeshError) -> Mesh in try seedsMesh(layout, cells: seeds) }
        try add(.console, 0, String(SnowflakeFoundryLevel.dialCount)) { () throws(MeshError) -> Mesh in
            try consoleMesh(layout)
        }
        for index in 0..<SnowflakeFoundryLevel.dialCount {
            let locked: Bool = index + 1 < SnowflakeFoundryLevel.dialCount
            try add(.dial, index, dialText(value: 2, locked: locked)) { () throws(MeshError) -> Mesh in
                try dialMesh(layout, index: index, value: 2, locked: locked, detail: detail)
            }
        }
        try add(.clock, 0, "\(ticks)/\(ticks)") { () throws(MeshError) -> Mesh in
            try clockMesh(layout, tick: ticks, ticks: ticks)
        }
        try add(.arms, 0, armsText(arms)) { () throws(MeshError) -> Mesh in
            try armsMesh(layout, arms: arms, detail: detail)
        }
        try add(.ice, 0, iceText(ice)) { () throws(MeshError) -> Mesh in
            try iceMesh(layout, ice: ice, detail: detail)
        }
        let solved: SnowflakeFoundryJudgement = .solved
        try add(.verdict, 0, solved.canonicalText) { () throws(MeshError) -> Mesh in
            try verdictMesh(layout, judgement: solved, detail: detail)
        }
        return parts
    }
}
#endif
