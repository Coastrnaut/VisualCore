// TimeLockLabyrinthSceneCompiler — feature R03-G20-04 T-R03G2004-017, 019, 021, 026, 027 (FR-R03G2004-001 … 012;
// research D1 … D6; contract specs/r03-g20-04-procedural-geometry-scene-compiler/contracts/scene.md §3; data-model.md
// §3, §4). The pure scene compiler of Time-Lock Labyrinth and its per-level cache: the grid on the floor with the
// tiles, rails, doors and bodies of the shown tick, and above it the whole run as echoes, tick t at y 1.60 + 0.25 t.
//
// Only shared builders are used: cells and bed from `LatticeLayout`, every bead stack from `Mesh.beads`, the pointers
// from `SpokeLayout.point`, the dials from `Mesh.sectorRing` and `Mesh.dialMark`, the other shapes from
// `Mesh.flatPrism`, `Mesh.bevelledBox`, `Mesh.sphere`, `Mesh.capsule` and `Mesh.band`, every glyph from
// `MeshOutline.glyphShape`. Every record comes from one `TimeLockLabyrinthRun.readout` per snapshot, whose judgement is
// the physical one; no float decides a cell, a wait, a contact or a verdict, and no run rule is written again here.
//
// Parts a step may rebuild: ground, route, corridors and sweeps depend on the level and the detail row only; door,
// dial, path, traveler and sentinel meshes on a small integer key, so `LabyrinthSceneCache` rebuilds only those whose
// key changed; the cursor and the verdict are built per snapshot.
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The pure scene compiler of Time-Lock Labyrinth.
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give equal snapshots.
public enum TimeLockLabyrinthSceneCompiler {
    /// The height of tick 0's echoes: 1.60 world units.
    public static let timeBase: Double = 1.60
    /// World units per tick upward: 0.25.
    public static let tickPitch: Double = 0.25

    /// The render family whose budgets the scene is planned against.
    static let family: RenderFamily = .temporalPuzzles
    /// The bed's overhang beyond the grid: 0.40.
    static let bedMargin: Double = 0.40
    /// The bed's thickness, y 0 … 0.10.
    static let bedThickness: Double = 0.10
    /// The centre height of a route tile: 0.12 (y 0.10 … 0.14).
    static let tileY: Double = 0.12
    /// The depth of a route tile: 0.04.
    static let tileDepth: Double = 0.04
    /// The glyph shape of the entry tile: 3, a diamond.
    static let entryShape: Int = 3
    /// The glyph shape of every other tile: 2, a square.
    static let tileShape: Int = 2
    /// The circumradius of the entry tile: 0.36.
    static let entryRadius: Double = 0.36
    /// The circumradius of every other tile: 0.40.
    static let tileRadius: Double = 0.40
    /// The exit ring's inner radius: 0.42.
    static let exitInner: Double = 0.42
    /// The exit ring's outer radius: 0.48.
    static let exitOuter: Double = 0.48
    /// The exit ring's bottom: 0.10.
    static let exitBottom: Double = 0.10
    /// The exit ring's top: 0.16.
    static let exitTop: Double = 0.16
    /// The centre height of a rail: 0.11 (y 0.10 … 0.12).
    static let railY: Double = 0.11
    /// The depth of a rail: 0.02.
    static let railDepth: Double = 0.02
    /// The width of a rail: 0.12.
    static let railWidth: Double = 0.12
    /// How far a rail runs past the centre of its last cell: 0.30.
    static let railOverhang: Double = 0.30
    /// The centre height of a rail's badge: 0.145 (y 0.13 … 0.16).
    static let badgeY: Double = 0.145
    /// The depth of a rail's badge: 0.03.
    static let badgeDepth: Double = 0.03
    /// The circumradius of a rail's badge: 0.20.
    static let badgeRadius: Double = 0.20
    /// The bevel of every box of a door: 0.02.
    static let doorBevel: Double = 0.02
    /// The edge of a door post in plan: 0.12.
    static let postWidth: Double = 0.12
    /// The height of a door post: 0.78.
    static let postHeight: Double = 0.78
    /// The centre height of a door post: 0.49 (y 0.10 … 0.88).
    static let postY: Double = 0.49
    /// The distance of a post from the cell's centre across the step: 0.36.
    static let postOffset: Double = 0.36
    /// The lintel's length across the step: 0.84.
    static let lintelAcross: Double = 0.84
    /// The lintel's height: 0.10.
    static let lintelHeight: Double = 0.10
    /// The lintel's depth along the step: 0.12.
    static let lintelDepth: Double = 0.12
    /// The lintel's centre height: 0.95 (y 0.90 … 1.00).
    static let lintelY: Double = 0.95
    /// The panel's length across the step: 0.56.
    static let panelAcross: Double = 0.56
    /// The panel's height: 0.68.
    static let panelHeight: Double = 0.68
    /// The panel's depth along the step: 0.06.
    static let panelDepth: Double = 0.06
    /// The panel's centre height: 0.50 (y 0.16 … 0.84).
    static let panelY: Double = 0.50
    /// The base height of a dial's sectors: 1.02.
    static let dialY: Double = 1.02
    /// The dial's inner radius: 0.22.
    static let dialInner: Double = 0.22
    /// The dial's outer radius: 0.40.
    static let dialOuter: Double = 0.40
    /// The share of its arc a dial sector fills: 0.8.
    static let dialShare: Double = 0.8
    /// The sector height of an open slot: 0.18.
    static let openHeight: Double = 0.18
    /// The sector height of a closed slot: 0.06.
    static let closedHeight: Double = 0.06
    /// The centre height of a dial's hub: 1.12.
    static let hubY: Double = 1.12
    /// The sphere radius of a free gate's hub: 0.10.
    static let hubRadius: Double = 0.10
    /// The cube edge of a locked gate's hub: 0.16.
    static let hubCube: Double = 0.16
    /// The bevel of a locked gate's hub: 0.03.
    static let hubBevel: Double = 0.03
    /// The sphere radius of a path echo the traveler moved into: 0.10.
    static let echoRadius: Double = 0.10
    /// The edge of a path echo the traveler waited into, without bevel: 0.16.
    static let echoCube: Double = 0.16
    /// The circumradius of a sweep echo: 0.12.
    static let sweepRadius: Double = 0.12
    /// The depth of a sweep echo: 0.05.
    static let sweepDepth: Double = 0.05
    /// The centre height of the traveler: 0.40.
    static let travelerY: Double = 0.40
    /// The sphere radius of the traveler: 0.24.
    static let travelerRadius: Double = 0.24
    /// The centre height of a sentinel's cube: 0.36.
    static let sentinelY: Double = 0.36
    /// The edge of a sentinel's cube: 0.40.
    static let sentinelCube: Double = 0.40
    /// The bevel of a sentinel's cube: 0.06.
    static let sentinelBevel: Double = 0.06
    /// The centre height of a sentinel's tag: 0.585 (y 0.57 … 0.60).
    static let tagY: Double = 0.585
    /// The circumradius of a sentinel's tag: 0.14.
    static let tagRadius: Double = 0.14
    /// The depth of a sentinel's tag: 0.03.
    static let tagDepth: Double = 0.03
    /// The radius of the cursor's rail: 0.03.
    static let cursorRadius: Double = 0.03
    /// How far the cursor's rail lies outside the grid on every side: 0.30.
    static let cursorOverhang: Double = 0.30
    /// The distance of a slot pointer from its dial's axis: 0.50.
    static let pointerReach: Double = 0.50
    /// The height of a slot pointer: 1.10.
    static let pointerY: Double = 1.10
    /// The sphere radius of a slot pointer: 0.05.
    static let pointerRadius: Double = 0.05
    /// The inner radius of an escape ring and of the contact frame (there centre to corner): 0.16.
    static let ringInner: Double = 0.16
    /// The outer radius of an escape ring and of the contact frame (there centre to corner): 0.21.
    static let ringOuter: Double = 0.21
    /// Half the height of an escape ring and of the contact frame: 0.03.
    static let ringHalf: Double = 0.03
    /// The segments of the contact frame: 4 (a square, told from the rings by shape).
    static let frameSegments: Int = 4

    /// The height of tick `tick`'s echoes: 1.60 + 0.25 t.
    ///
    /// Range: any tick (compiled scenes use 0 … horizon). Cost: O(1). Deterministic.
    public static func tickY(_ tick: Int) -> Double {
        timeBase + tickPitch * Double(tick)
    }

    /// The world centre of `cell` at height `y`: `LatticeLayout.cellCentre` of (cell mod columns, cell ÷ columns), row
    /// 0 nearest the authored camera.
    ///
    /// Range: any cell of the grid (another cell is placed by the same formula). Cost: O(1). Deterministic.
    public static func cellCentre(_ level: TimeLockLabyrinthLevel, _ cell: Int, y: Double) -> Vec3 {
        LatticeLayout.cellCentre(GridPoint(x: cell % level.columns, y: cell / level.columns, z: 0),
                                 size: gridSize(level), lift: y)
    }

    /// The focus tick of `patterns`: the arrival tick of `TimeLockLabyrinthRun.physicalJudge` when escaped, the
    /// contact tick when caught, else the horizon.
    ///
    /// Range: any patterns the run accepts. Cost: one run. Deterministic.
    public static func focusTick(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> Int {
        switch TimeLockLabyrinthRun.physicalJudge(level, patterns) {
        case .escaped(let tick): return tick
        case .caught(let tick, _): return tick
        case .stranded, .impossible: return level.horizon
        }
    }

    /// The scene of `level` at `patterns`, `tick` and quality `tier` (through a fresh `LabyrinthSceneCache`), planned
    /// against the tier's "Temporal puzzles" budget.
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … horizon, `patterns` a board of the level (checked in that order; nothing is
    /// built before the checks pass). Cost: one readout, one judgement, one readout hash, the parts of each row tried
    /// (at most 4) and one validation per built mesh. Deterministic.
    /// - Throws: `.tier`, `.tick`, `.patterns(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public static func compile(_ level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int,
                               tier: Int) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot {
        let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
        return try cache.snapshot(patterns: patterns, tick: tick, tier: tier)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal tests). As the public overload, which
    /// passes the tier's family budget down the same path.
    /// - Throws: `.tier`, `.tick`, `.patterns(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    static func compile(_ level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int, tier: Int,
                        budget: FamilyBudget) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot {
        let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
        return try cache.snapshot(patterns: patterns, tick: tick, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounds.
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: LabyrinthSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// The tier, then the tick, then the first failing board check; nothing is read from the run or built before they
    /// pass. Cost: O(gates · loop). Deterministic.
    /// - Throws: `.tier(tier)` outside 0 … 3; `.tick(tick)` outside 0 … horizon; `.patterns(reason:)` with
    ///   `boardReason`'s text.
    static func validate(_ level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns, tick: Int,
                         tier: Int) throws(TimeLockLabyrinthSceneError) {
        guard tier >= 0, tier < LabyrinthSceneDetail.table.count else { throw .tier(tier) }
        guard tick >= 0, tick <= level.horizon else { throw .tick(tick) }
        if let reason = boardReason(level, patterns) { throw .patterns(reason: reason) }
    }

    /// `TimeLockLabyrinthPuzzle.isBoard`'s checks split by reason in its order: "gates" (gate count other than the
    /// level's), per gate k "gate <k>" (not exactly `loop` values of 0 or 1), per locked gate k in the level's order
    /// "locked <k>" (a list other than the stored one); nil exactly where `isBoard` holds.
    ///
    /// Range: any patterns. Cost: O(gates · loop). Deterministic.
    static func boardReason(_ level: TimeLockLabyrinthLevel, _ patterns: LabyrinthPatterns) -> String? {
        let gates: [[Int]] = patterns.gates
        guard gates.count == level.gateCount else { return "gates" }
        for (gate, pattern) in gates.enumerated() {
            guard pattern.count == level.loop else { return "gate \(gate)" }
            for value in pattern where value != 0 && value != 1 { return "gate \(gate)" }
        }
        for gate in level.locked where gates[gate] != level.gatePatterns[gate] { return "locked \(gate)" }
        return nil
    }

    // MARK: Shared shapes

    /// The grid as a lattice of one layer: (columns, rows, 1). Cost: O(1). Deterministic.
    static func gridSize(_ level: TimeLockLabyrinthLevel) -> GridPoint {
        GridPoint(x: level.columns, y: level.rows, z: 1)
    }

    /// The cell of gate `gate`: the route cell of its gate index.
    ///
    /// Range: a gate of the level. Cost: O(1). Deterministic.
    static func gateCell(_ level: TimeLockLabyrinthLevel, gate: Int) -> Int {
        level.route[level.gateIndices[gate]]
    }

    /// The flat bead of glyph shape `shape` (0 a 12-gon, 1 a triangle, 2 a square, any other a diamond).
    ///
    /// Range: any shape; `radius` and `depth` finite and > 0. Cost: at most 12 outline points. Deterministic.
    /// - Throws: `MeshError` from `MeshOutline.glyphShape`.
    static func glyphBead(_ shape: Int, radius: Double, depth: Double) throws(MeshError) -> BeadShape {
        .badge(outline: try MeshOutline.glyphShape(shape, circumradius: radius), depth: depth)
    }

    /// The path echo of a tick: a plain cube of 0.16 when the traveler `waited` into it, else a sphere of 0.10.
    ///
    /// Range: any row. Cost: O(1). Deterministic.
    static func echoBead(waited: Bool, detail: LabyrinthSceneDetail) -> BeadShape {
        waited ? .cube(edge: echoCube, bevel: 0, segments: detail.bevelSegments)
            : .sphere(radius: echoRadius, segments: detail.echoSegments)
    }

    /// A bevelled box of a door (bevel 0.02): `size` around `centre`.
    ///
    /// Range: positive sides above 0.04. Cost: one box. Deterministic. - Throws: `MeshError` from `Mesh.bevelledBox`.
    static func doorBox(size: Vec3, centre: Vec3, detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.bevelledBox(size: size, radius: doorBevel, segments: detail.bevelSegments).translated(by: centre)
    }

    /// The sectors of `pattern` around `base`: one per slot, 0.18 tall where the value is 1 (open) and 0.06 where it
    /// is not, slot 0 towards −z and the others clockwise from above.
    ///
    /// Range: at least one value. Cost: one sector ring. Deterministic. - Throws: `MeshError` from
    /// `Mesh.sectorRing`.
    static func dialSectors(around base: Vec3, pattern: [Int], detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        var heights: [Double] = []
        heights.reserveCapacity(pattern.count)
        for value in pattern { heights.append(value == 1 ? openHeight : closedHeight) }
        return try Mesh.sectorRing(around: base, inner: dialInner, outer: dialOuter, heights: heights,
                                   share: dialShare, firstSpoke: 0, steps: detail.arcSteps)
    }

    /// The exit ring about the y axis: a band 0.42 … 0.48, y 0.10 … 0.16, of the row's ring segments.
    ///
    /// Range: any row. Cost: one band. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func exitRing(detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.band(inner: exitInner, outer: exitOuter, bottom: exitBottom, top: exitTop,
                      segments: detail.ringSegments)
    }

    /// A band 0.16 … 0.21, ±0.03 high, of `segments` around `centre`: an escape ring, or with 4 segments the square
    /// contact frame.
    ///
    /// Range: `segments` ≥ 3, finite `centre`. Cost: one band. Deterministic. - Throws: `MeshError` from `Mesh.band`.
    static func verdictBand(at centre: Vec3, segments: Int) throws(MeshError) -> Mesh {
        try Mesh.band(inner: ringInner, outer: ringOuter, bottom: -ringHalf, top: ringHalf, segments: segments)
            .translated(by: centre)
    }

    /// The traveler's sphere of 0.24 around `centre`.
    ///
    /// Range: finite `centre`. Cost: one sphere. Deterministic. - Throws: `MeshError` from `Mesh.sphere`.
    static func travelerSphere(at centre: Vec3, detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        try Mesh.sphere(centre: centre, radius: travelerRadius, segments: detail.sphereSegments)
    }

    /// The cursor's rail: a capsule of 0.03 along x at height `y`, 0.30 outside the grid's front edge and sides.
    ///
    /// Range: finite `y`. Cost: one capsule. Deterministic. - Throws: `MeshError` from `Mesh.capsule`.
    static func cursorRail(_ level: TimeLockLabyrinthLevel, y: Double,
                           detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        let reach: Double = Double(level.columns) / 2 + cursorOverhang
        let front: Double = Double(level.rows) / 2 + cursorOverhang
        return try Mesh.capsule(from: Vec3(-reach, y, front), to: Vec3(reach, y, front), radius: cursorRadius,
                                segments: detail.capsuleSegments)
    }

    // MARK: Part builders

    /// The bed: `LatticeLayout.bed` of the grid, margin 0.40, y 0 … 0.10.
    ///
    /// Range: a checked level. Cost: 24 vertices. Deterministic. - Throws: `MeshError` from `LatticeLayout.bed`.
    static func bedMesh(_ level: TimeLockLabyrinthLevel) throws(MeshError) -> Mesh {
        try LatticeLayout.bed(size: gridSize(level), margin: bedMargin, thickness: bedThickness)
    }

    /// The route: one flat tile per route cell in route order (a diamond of 0.36 on the entry, squares of 0.40 after
    /// it), then the ring around the exit, merged.
    ///
    /// Range: a checked level. Cost: at most 32 tiles and one band. Deterministic.
    /// - Throws: `MeshError` from a builder.
    static func routeMesh(_ level: TimeLockLabyrinthLevel, detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        let entry: BeadShape = try glyphBead(entryShape, radius: entryRadius, depth: tileDepth)
        let tile: BeadShape = try glyphBead(tileShape, radius: tileRadius, depth: tileDepth)
        var centres: [Vec3] = []
        var shapes: [BeadShape] = []
        for (index, cell) in level.route.enumerated() {
            centres.append(cellCentre(level, cell, y: tileY))
            shapes.append(index == 0 ? entry : tile)
        }
        let exit: Vec3 = cellCentre(level, level.route[level.route.count - 1], y: 0)
        let ring: Mesh = try exitRing(detail: detail).translated(by: exit)
        return try Mesh.merged([try Mesh.beads(at: centres, shapes: shapes), ring])
    }

    /// The corridors: per sentinel j its rail, (2 A + 0.60) × 0.12 along its axis about the pivot, then its glyph-j
    /// badge of 0.20 at the pivot, merged. No row changes it.
    ///
    /// Range: a checked level. Cost: at most 3 rails and 3 badges. Deterministic. - Throws: `MeshError` from a
    /// builder.
    static func corridorsMesh(_ level: TimeLockLabyrinthLevel) throws(MeshError) -> Mesh {
        var centres: [Vec3] = []
        var shapes: [BeadShape] = []
        for sentinel in 0..<level.sentinelCount {
            let along: Double = Double(level.sentinelAmplitudes[sentinel]) + railOverhang
            let across: Double = railWidth / 2
            let alongX: Bool = level.sentinelAxes[sentinel] == 0
            let x: Double = alongX ? along : across
            let z: Double = alongX ? across : along
            let pivot: Int = level.sentinelPivots[sentinel]
            centres.append(cellCentre(level, pivot, y: railY))
            shapes.append(.badge(outline: [Vec2(-x, -z), Vec2(x, -z), Vec2(x, z), Vec2(-x, z)], depth: railDepth))
            centres.append(cellCentre(level, pivot, y: badgeY))
            shapes.append(try glyphBead(sentinel, radius: badgeRadius, depth: badgeDepth))
        }
        return try Mesh.beads(at: centres, shapes: shapes)
    }

    /// The door of gate `gate`: on its cell, across the step into it, two posts, the lintel and, unless `open`, the
    /// panel between the posts, merged.
    ///
    /// Range: a gate of a checked level (its route index is ≥ 1, so the step into it exists). Cost: 3 or 4 boxes.
    /// Deterministic. - Throws: `MeshError` from a builder.
    static func doorMesh(_ level: TimeLockLabyrinthLevel, gate: Int, open: Bool,
                         detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        let cell: Int = gateCell(level, gate: gate)
        let previous: Int = level.route[level.gateIndices[gate] - 1]
        let stepsAlongX: Bool = cell / level.columns == previous / level.columns
        let across: Vec3 = stepsAlongX ? Vec3(0, 0, 1) : Vec3(1, 0, 0)
        func size(_ width: Double, _ height: Double, _ depth: Double) -> Vec3 {
            stepsAlongX ? Vec3(depth, height, width) : Vec3(width, height, depth)
        }
        let post: Vec3 = size(postWidth, postHeight, postWidth)
        let postCentre: Vec3 = cellCentre(level, cell, y: postY)
        var meshes: [Mesh] = [
            try doorBox(size: post, centre: postCentre - across * postOffset, detail: detail),
            try doorBox(size: post, centre: postCentre + across * postOffset, detail: detail),
            try doorBox(size: size(lintelAcross, lintelHeight, lintelDepth),
                        centre: cellCentre(level, cell, y: lintelY), detail: detail),
        ]
        if !open {
            meshes.append(try doorBox(size: size(panelAcross, panelHeight, panelDepth),
                                      centre: cellCentre(level, cell, y: panelY), detail: detail))
        }
        return try Mesh.merged(meshes)
    }

    /// The dial of gate `gate` with `pattern`: its sectors on the lintel at y 1.02 and the hub at y 1.12
    /// (`Mesh.dialMark`: a sphere of 0.10 when free, a cube of 0.16 when locked), merged.
    ///
    /// Range: a gate of a checked level, at least one value. Cost: one sector ring and one hub. Deterministic.
    /// - Throws: `MeshError` from a builder.
    static func dialMesh(_ level: TimeLockLabyrinthLevel, gate: Int, pattern: [Int],
                         detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        let cell: Int = gateCell(level, gate: gate)
        let sectors: Mesh = try dialSectors(around: cellCentre(level, cell, y: dialY), pattern: pattern,
                                            detail: detail)
        let hub: Mesh = try Mesh.dialMark(at: cellCentre(level, cell, y: hubY),
                                          adjustable: !level.locked.contains(gate), radius: hubRadius,
                                          cubeSize: hubCube, cubeBevel: hubBevel,
                                          sphereSegments: detail.echoSegments, bevelSegments: detail.bevelSegments)
        return try Mesh.merged([sectors, hub])
    }

    /// The traveler's echoes: `Mesh.beads` with one bead per tick on its cell at `tickY`, a cube where
    /// `waited[tick]`, else a sphere.
    ///
    /// Range: as many flags as cells, tick 0 first, at least one. Cost: one bead per tick. Deterministic.
    /// - Throws: `MeshError` from `Mesh.beads`.
    static func pathMesh(_ level: TimeLockLabyrinthLevel, cells: [Int], waited: [Bool],
                         detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        var shapes: [BeadShape] = []
        shapes.reserveCapacity(waited.count)
        for flag in waited { shapes.append(echoBead(waited: flag, detail: detail)) }
        return try Mesh.beads(at: stack(level, cells: cells), shapes: shapes)
    }

    /// The echoes of sentinel `sentinel`: `Mesh.beads` with one flat glyph prism (0.12, depth 0.05) per tick on its
    /// cell at `tickY`. No row changes it.
    ///
    /// Range: at least one cell. Cost: one prism per tick. Deterministic. - Throws: `MeshError` from a builder.
    static func sweepMesh(_ level: TimeLockLabyrinthLevel, sentinel: Int, cells: [Int]) throws(MeshError) -> Mesh {
        let echo: BeadShape = try glyphBead(sentinel, radius: sweepRadius, depth: sweepDepth)
        return try Mesh.beads(at: stack(level, cells: cells), shapes: Array(repeating: echo, count: cells.count))
    }

    /// The echo centres of a run: `cells[t]` at `tickY(t)`. Cost: O(ticks). Deterministic.
    static func stack(_ level: TimeLockLabyrinthLevel, cells: [Int]) -> [Vec3] {
        var centres: [Vec3] = []
        centres.reserveCapacity(cells.count)
        for (tick, cell) in cells.enumerated() { centres.append(cellCentre(level, cell, y: tickY(tick))) }
        return centres
    }

    /// Sentinel `sentinel` on `cell`: a bevelled cube of 0.40 (bevel 0.06) at y 0.36 and its glyph tag of 0.14 above
    /// it, merged.
    ///
    /// Range: a cell of the grid. Cost: one box and one prism. Deterministic. - Throws: `MeshError` from a builder.
    static func sentinelMesh(_ level: TimeLockLabyrinthLevel, sentinel: Int, cell: Int,
                             detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        let body: BeadShape = .cube(edge: sentinelCube, bevel: sentinelBevel, segments: detail.bevelSegments)
        let tag: BeadShape = try glyphBead(sentinel, radius: tagRadius, depth: tagDepth)
        return try Mesh.beads(at: [cellCentre(level, cell, y: sentinelY), cellCentre(level, cell, y: tagY)],
                              shapes: [body, tag])
    }

    /// The cursor at `tick`: its rail at `tickY(tick)` and per gate a pointer sphere of 0.05 on spoke `tick` mod loop
    /// of the gate's dial (`SpokeLayout.point`, reach 0.50, y 1.10: the slot of the step from `tick` on), merged.
    ///
    /// Range: `tick` ≥ 0. Cost: one capsule and at most 6 spheres. Deterministic (libm). - Throws: `MeshError` from a
    /// builder.
    static func cursorMesh(_ level: TimeLockLabyrinthLevel, tick: Int,
                           detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        var meshes: [Mesh] = [try cursorRail(level, y: tickY(tick), detail: detail)]
        for gate in 0..<level.gateCount {
            let door: Vec3 = cellCentre(level, gateCell(level, gate: gate), y: pointerY)
            let point: Vec3 = SpokeLayout.point(around: door, radius: pointerReach, spoke: tick % level.loop,
                                                of: level.loop, y: pointerY)
            meshes.append(try Mesh.sphere(centre: point, radius: pointerRadius, segments: detail.echoSegments))
        }
        return try Mesh.merged(meshes)
    }

    /// The verdict part. Escaped: one ring around the exit's echo height of every tick arrival … arrival + hold,
    /// merged. Caught: one square frame on the shared cell at the contact tick, or for a swap halfway between the two
    /// cells and the two ticks.
    ///
    /// Range: a verdict of a checked level. Cost: at most 7 bands. Deterministic. - Throws: `MeshError` from a
    /// builder.
    static func verdictMesh(_ level: TimeLockLabyrinthLevel, verdict: LabyrinthVerdict,
                            detail: LabyrinthSceneDetail) throws(MeshError) -> Mesh {
        switch verdict {
        case .escaped(let arrival, let hold):
            let exit: Int = level.route[level.route.count - 1]
            var meshes: [Mesh] = []
            for tick in arrival...(arrival + hold) {
                meshes.append(try verdictBand(at: cellCentre(level, exit, y: tickY(tick)),
                                              segments: detail.ringSegments))
            }
            return try Mesh.merged(meshes)
        case .met(let tick, _, let cell):
            return try verdictBand(at: cellCentre(level, cell, y: tickY(tick)), segments: frameSegments)
        case .swapped(let tick, _, let traveler, let other):
            let y: Double = timeBase + tickPitch * (Double(tick) - 0.5)
            let middle: Vec3 = (cellCentre(level, traveler, y: y) + cellCentre(level, other, y: y)) * 0.5
            return try verdictBand(at: Vec3(middle.x, y, middle.z), segments: frameSegments)
        }
    }

    // MARK: Parts

    /// The colour role of `kind` (one per kind). Cost: O(1). Deterministic.
    static func role(_ kind: LabyrinthPartKind) -> LabyrinthColorRole {
        switch kind {
        case .ground: return .ground
        case .route: return .route
        case .corridors: return .corridor
        case .door: return .door
        case .dial: return .dial
        case .path: return .path
        case .sweep: return .sweep
        case .traveler: return .traveler
        case .sentinel: return .sentinel
        case .cursor: return .cursor
        case .verdict: return .verdict
        }
    }

    /// `SceneMeshBuild.closed` named "<kind> <index>": the build and its closed validation. Cost: the build and one
    /// validation. Deterministic when `make` is.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)` for a builder error or an open or invalid mesh.
    static func closedMesh(_ kind: LabyrinthPartKind, index: Int,
                           _ make: () throws(MeshError) -> Mesh) throws(TimeLockLabyrinthSceneError) -> Mesh {
        try SceneMeshBuild.closed("\(kind.rawValue) \(index)", as: TimeLockLabyrinthSceneError.self, make)
    }

    // MARK: Records

    /// The corridors' records: "<pivot>,<axis>,<amplitude>" per sentinel, joined by ";". Cost: O(sentinels).
    /// Deterministic.
    static func corridorsText(_ level: TimeLockLabyrinthLevel) -> String {
        var groups: [String] = []
        for sentinel in 0..<level.sentinelCount {
            groups.append(CurriculumText.joined([level.sentinelPivots[sentinel], level.sentinelAxes[sentinel],
                                                 level.sentinelAmplitudes[sentinel]]))
        }
        return groups.joined(separator: ";")
    }

    /// The mark that closes a door's or dial's records: "l" for a locked gate, else "". Cost: O(locked).
    /// Deterministic.
    static func lockText(_ level: TimeLockLabyrinthLevel, gate: Int) -> String {
        level.locked.contains(gate) ? "l" : ""
    }

    /// The records of a validated (patterns, tick) from one `TimeLockLabyrinthRun.readout`: the traveler's run, every
    /// sentinel's cells and its record at `tick`, the verdict of the readout's judgement (the physical one),
    /// `readoutHash` and the canonical text of `judge`. A wait is `LabyrinthTick.waited`, a swap `BodyContact.swapped`
    /// and an offset the index of the sentinel's cell in `level.corridor` minus its amplitude; no rule is repeated.
    ///
    /// Range: a board of the level and a tick 0 … horizon. Cost: one readout, one readout hash, one judgement.
    /// Deterministic.
    static func records(_ level: TimeLockLabyrinthLevel, patterns: LabyrinthPatterns,
                        tick: Int) -> LabyrinthSceneRecords {
        let readout: LabyrinthReadout = TimeLockLabyrinthRun.readout(level, patterns)
        let path: LabyrinthPathRecord = LabyrinthPathRecord(indices: readout.ticks.map(\.routeIndex),
                                                            cells: readout.ticks.map { $0.cells[0] },
                                                            waited: readout.ticks.dropFirst().map(\.waited))
        var sweeps: [[Int]] = []
        var sentinels: [LabyrinthSentinelRecord] = []
        for sentinel in 0..<level.sentinelCount {
            let cells: [Int] = readout.ticks.map { $0.cells[sentinel + 1] }
            let place: Int = level.corridor(sentinel).firstIndex(of: cells[tick]) ?? 0
            sweeps.append(cells)
            sentinels.append(LabyrinthSentinelRecord(sentinel: sentinel,
                                                     offset: place - level.sentinelAmplitudes[sentinel],
                                                     cell: cells[tick]))
        }
        let verdict: LabyrinthVerdict?
        switch readout.judgement {
        case .escaped(let arrival):
            verdict = .escaped(tick: arrival, hold: level.hold)
        case .caught(let contact, let sentinel):
            let row: LabyrinthTick = readout.ticks[contact]
            if row.contact?.swapped == true {
                verdict = .swapped(tick: contact, sentinel: sentinel, traveler: row.cells[0],
                                   other: row.cells[sentinel + 1])
            } else {
                verdict = .met(tick: contact, sentinel: sentinel, cell: row.cells[0])
            }
        case .stranded, .impossible:
            verdict = nil
        }
        return LabyrinthSceneRecords(path: path, sweeps: sweeps, sentinels: sentinels, verdict: verdict,
                                     readout: TimeLockLabyrinthRun.readoutHash(level, patterns),
                                     judgement: TimeLockLabyrinthRun.judge(level, patterns).canonicalText)
    }
}

/// The verdict part's content, read from the physical judgement.
///
/// Range: ticks 1 … horizon. Cost: O(1). Deterministic.
enum LabyrinthVerdict: Sendable, Equatable {
    /// The traveler arrived at `tick` and held the exit `hold` more ticks.
    case escaped(tick: Int, hold: Int)
    /// The traveler and `sentinel` share `cell` at `tick`.
    case met(tick: Int, sentinel: Int, cell: Int)
    /// The traveler and `sentinel` swapped cells during the step into `tick`; then they stand on `traveler` and
    /// `other`.
    case swapped(tick: Int, sentinel: Int, traveler: Int, other: Int)

    /// The verdict part's records: "escaped:<a>+<hold>", "caught:<t>:<j>@<cell>" or
    /// "caught:<t>:<j>s@<traveler cell>,<sentinel cell>". Cost: O(1). Deterministic.
    var text: String {
        switch self {
        case .escaped(let tick, let hold):
            return "escaped:\(tick)+\(hold)"
        case .met(let tick, let sentinel, let cell):
            return "caught:\(tick):\(sentinel)@\(cell)"
        case .swapped(let tick, let sentinel, let traveler, let other):
            return "caught:\(tick):\(sentinel)s@\(traveler),\(other)"
        }
    }
}

/// The records of one validated (patterns, tick), read from one readout per snapshot.
///
/// Range: those of a checked level. Cost: O(sentinels · horizon) to hold. Deterministic.
struct LabyrinthSceneRecords: Sendable, Equatable {
    /// The traveler's run.
    let path: LabyrinthPathRecord
    /// Every sentinel's cells at ticks 0 … horizon (they never depend on the patterns).
    let sweeps: [[Int]]
    /// Every sentinel at the shown tick.
    let sentinels: [LabyrinthSentinelRecord]
    /// The verdict, nil when stranded.
    let verdict: LabyrinthVerdict?
    /// `TimeLockLabyrinthRun.readoutHash`.
    let readout: String
    /// `TimeLockLabyrinthRun.judge(…).canonicalText`.
    let judgement: String
}

// MARK: Cache

/// The level-only meshes of one detail row.
///
/// Range: those of a checked level. Cost: its meshes. Deterministic.
struct LabyrinthLevelMeshes: Sendable, Equatable {
    /// The ground part's mesh.
    let ground: Mesh
    /// The route part's mesh.
    let route: Mesh
    /// The corridors part's mesh.
    let corridors: Mesh
    /// One sweep mesh per sentinel.
    let sweeps: [Mesh]
}

/// The scene cache of one level: the level-only meshes (ground, route, corridors, sweeps) once per detail row and one
/// `MeshCache` of 256 door, dial, path, traveler and sentinel parts under exact keys, `UInt64` kind << 56 | row << 52 |
/// index << 48 | value (kind and value: 0 door, the open bit; 1 dial, the slot bits; 2 path, every gate's slot bits; 3
/// traveler, the route index; 4 sentinel, offset + 8). The cursor, the verdict and the records are built per snapshot.
///
/// Ownership: not `Sendable`, like the shared `MeshCache` it holds; one actor owns a cache (the presenter on the main
/// actor, or one test) and never shares it. Cost: a snapshot builds only the parts it has not seen. Deterministic: a
/// snapshot equals `TimeLockLabyrinthSceneCompiler.compile` of the same input, whatever was compiled before.
public final class LabyrinthSceneCache {
    /// The entry cap of the part cache: 256 (a witness of the curriculum needs at most 45 keys × 4 rows = 180).
    static let partCapacity: Int = 256
    /// The level the cache serves.
    let level: TimeLockLabyrinthLevel
    /// The level's fingerprint, read once.
    let fingerprint: String
    /// The door, dial, path, traveler and sentinel meshes (least recently used evicted first past the cap).
    let partMeshes: MeshCache
    /// The level-only meshes per detail row (at most 4 entries; read by key only).
    private var levelMeshes: [Int: LabyrinthLevelMeshes] = [:]

    /// How many times the level-only meshes of a row were built: at most once per row. Cost: O(1). Deterministic.
    public private(set) var levelBuilds: Int
    /// How many door, dial, path, traveler and sentinel parts were built: the part cache's misses. Cost: O(1).
    /// Deterministic.
    public var partBuilds: Int { partMeshes.misses }

    /// An empty cache for `level` keeping at most 256 part meshes.
    ///
    /// Range: any level. Cost: the level's fingerprint. Deterministic.
    public convenience init(level: TimeLockLabyrinthLevel) {
        self.init(level: level, cap: Self.partCapacity)
    }

    /// An empty cache keeping at most `cap` part meshes (the eviction seam).
    ///
    /// Range: `cap` below 1 keeps none, so every part is built again. Cost: the level's fingerprint. Deterministic.
    init(level: TimeLockLabyrinthLevel, cap: Int) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.partMeshes = MeshCache(maxEntries: cap)
        self.levelBuilds = 0
    }

    /// The scene at `patterns`, `tick` and `tier`, reusing cached meshes; equal to `compile`. Fail-closed order: tier,
    /// tick, board reasons, budget lookup, records, parts per row, batch plan; a throw leaves no partial snapshot and
    /// a refused input builds nothing.
    ///
    /// Range: `tier` 0 … 3, `tick` 0 … horizon, `patterns` a board of the level. Cost: one readout, one judgement, one
    /// readout hash, the parts not cached, the cursor and the verdict. Deterministic.
    /// - Throws: `.tier`, `.tick`, `.patterns(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    public func snapshot(patterns: LabyrinthPatterns, tick: Int,
                         tier: Int) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot {
        try TimeLockLabyrinthSceneCompiler.validate(level, patterns: patterns, tick: tick, tier: tier)
        let budget: FamilyBudget
        do {
            budget = try FamilyBudget.round3(TimeLockLabyrinthSceneCompiler.family, tier: tier)
        } catch {
            // Unreachable: the tier is validated first and the table holds tiers 0 … 3.
            throw .tier(tier)
        }
        return try planned(patterns: patterns, tick: tick, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the step-down and refusal seam). As the public overload.
    /// - Throws: `.tier`, `.tick`, `.patterns(reason:)`, `.mesh(part:reason:)`, `.budget(tier:vertices:)`.
    func snapshot(patterns: LabyrinthPatterns, tick: Int, tier: Int,
                  budget: FamilyBudget) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot {
        try TimeLockLabyrinthSceneCompiler.validate(level, patterns: patterns, tick: tick, tier: tier)
        return try planned(patterns: patterns, tick: tick, tier: tier, budget: budget)
    }

    /// The snapshot of validated inputs: the records (one readout), the parts row by row from `tier` until one fits
    /// `budget` (`SceneRowPlan.firstFitting`) and the bounds of `MeshBounds.sphere(enclosing:)`. Cost: as `snapshot`.
    /// Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a part or a plan error (`.mesh(part: "scene", …)`);
    ///   `.budget(tier:vertices:)` past row 3 with row 3's vertices.
    private func planned(patterns: LabyrinthPatterns, tick: Int, tier: Int,
                         budget: FamilyBudget) throws(TimeLockLabyrinthSceneError) -> LabyrinthSceneSnapshot {
        let found: LabyrinthSceneRecords = TimeLockLabyrinthSceneCompiler.records(level, patterns: patterns,
                                                                                  tick: tick)
        let fitted: (row: Int, parts: [LabyrinthScenePart], plan: BatchPlan) = try SceneRowPlan.firstFitting(
            from: tier, rowCount: LabyrinthSceneDetail.table.count, budget: budget,
            as: TimeLockLabyrinthSceneError.self, mesh: { (part: LabyrinthScenePart) -> Mesh in part.mesh }
        ) { (row: Int) throws(TimeLockLabyrinthSceneError) -> [LabyrinthScenePart] in
            try rowParts(row: row, patterns: patterns, tick: tick, records: found)
        }
        let sphere: (centre: Vec3, radius: Double) = MeshBounds.sphere(enclosing: fitted.parts.map(\.mesh))
        return LabyrinthSceneSnapshot(levelFingerprint: fingerprint, patterns: patterns, tick: tick, tier: tier,
                                      detailTier: fitted.row, parts: fitted.parts, path: found.path,
                                      sentinels: found.sentinels, verdict: found.verdict?.text,
                                      readout: found.readout, judgement: found.judgement,
                                      vertexCount: fitted.plan.vertexCount, drawCalls: fitted.plan.drawCalls,
                                      boundsCentre: sphere.centre, boundsRadius: sphere.radius)
    }

    /// Every part of row `row` in scene order: ground, route, corridors, doors, dials, path, sweeps, traveler,
    /// sentinels, cursor and the verdict (when escaped or caught), with their records texts. Cost: the parts not
    /// cached, the cursor and the verdict. Deterministic.
    /// - Throws: `.mesh(part:reason:)` from a builder.
    private func rowParts(row: Int, patterns: LabyrinthPatterns, tick: Int,
                          records: LabyrinthSceneRecords) throws(TimeLockLabyrinthSceneError) -> [LabyrinthScenePart] {
        typealias Compiler = TimeLockLabyrinthSceneCompiler
        let detail: LabyrinthSceneDetail = LabyrinthSceneDetail.table[row]
        let level: TimeLockLabyrinthLevel = self.level
        let fixed: LabyrinthLevelMeshes = try levelEntry(detail, sweeps: records.sweeps)
        var parts: [LabyrinthScenePart] = []
        func append(_ kind: LabyrinthPartKind, _ index: Int, _ mesh: Mesh, _ text: String) {
            parts.append(LabyrinthScenePart(kind: kind, index: index, role: Compiler.role(kind), mesh: mesh,
                                            records: text))
        }
        append(.ground, 0, fixed.ground, CurriculumText.joined([level.columns, level.rows, level.horizon]))
        append(.route, 0, fixed.route, CurriculumText.joined(level.route))
        append(.corridors, 0, fixed.corridors, Compiler.corridorsText(level))
        let slot: Int = tick % level.loop
        for gate in 0..<level.gateCount {
            let open: Bool = patterns.isOpen(gate, atTick: tick, loop: level.loop)
            let mesh: Mesh = try cached(row: row, kind: .door, index: gate, value: open ? 1 : 0) {
                () throws(MeshError) -> Mesh in
                try Compiler.doorMesh(level, gate: gate, open: open, detail: detail)
            }
            let place: [Int] = [level.gateIndices[gate], Compiler.gateCell(level, gate: gate), open ? 1 : 0]
            append(.door, gate, mesh, CurriculumText.joined(place) + Compiler.lockText(level, gate: gate))
        }
        var everySlot: UInt64 = 0
        for gate in 0..<level.gateCount {
            let pattern: [Int] = patterns.gates[gate]
            var slots: UInt64 = 0
            for (index, value) in pattern.enumerated() where value == 1 { slots |= 1 << UInt64(index) }
            everySlot |= slots << UInt64(gate * level.loop)
            let mesh: Mesh = try cached(row: row, kind: .dial, index: gate, value: slots) {
                () throws(MeshError) -> Mesh in
                try Compiler.dialMesh(level, gate: gate, pattern: pattern, detail: detail)
            }
            let line: String = LabyrinthPatterns(gates: [pattern]).line
            append(.dial, gate, mesh, line + Compiler.lockText(level, gate: gate))
        }
        let path: Mesh = try cached(row: row, kind: .path, index: 0, value: everySlot) { () throws(MeshError) -> Mesh in
            try Compiler.pathMesh(level, cells: records.path.cells, waited: [false] + records.path.waited,
                                  detail: detail)
        }
        append(.path, 0, path, records.path.text)
        for (sentinel, mesh) in fixed.sweeps.enumerated() {
            append(.sweep, sentinel, mesh, CurriculumText.joined(records.sweeps[sentinel]))
        }
        let place: Int = records.path.indices[tick]
        let cell: Int = records.path.cells[tick]
        let traveler: Mesh = try cached(row: row, kind: .traveler, index: 0, value: UInt64(place)) {
            () throws(MeshError) -> Mesh in
            try Compiler.travelerSphere(at: Compiler.cellCentre(level, cell, y: Compiler.travelerY), detail: detail)
        }
        append(.traveler, 0, traveler, CurriculumText.joined([place, cell])
                   + (place == level.route.count - 1 ? "e" : ""))
        for record in records.sentinels {
            let mesh: Mesh = try cached(row: row, kind: .sentinel, index: record.sentinel,
                                        value: UInt64(record.offset + 8)) { () throws(MeshError) -> Mesh in
                try Compiler.sentinelMesh(level, sentinel: record.sentinel, cell: record.cell, detail: detail)
            }
            append(.sentinel, record.sentinel, mesh, record.text)
        }
        let cursor: Mesh = try Compiler.closedMesh(.cursor, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.cursorMesh(level, tick: tick, detail: detail)
        }
        append(.cursor, 0, cursor, CurriculumText.joined([tick, slot]))
        if let verdict = records.verdict {
            let mesh: Mesh = try Compiler.closedMesh(.verdict, index: 0) { () throws(MeshError) -> Mesh in
                try Compiler.verdictMesh(level, verdict: verdict, detail: detail)
            }
            append(.verdict, 0, mesh, verdict.text)
        }
        return parts
    }

    /// The key's kind number of a cached part kind (data-model.md §4): door 0, dial 1, path 2, traveler 3, sentinel 4.
    /// The other kinds are never cached; they get their own number, so no key could be shared. Cost: O(1).
    /// Deterministic.
    private static func keyKind(_ kind: LabyrinthPartKind) -> UInt64 {
        switch kind {
        case .door: return 0
        case .dial: return 1
        case .path: return 2
        case .traveler: return 3
        case .sentinel: return 4
        case .ground, .route, .corridors, .sweep, .cursor, .verdict: return 5
        }
    }

    /// The cached or new part `kind` `index` of row `row` with key value `value`, under the key of the type comment. A
    /// thrown build is not stored.
    ///
    /// Range: `row` 0 … 3, `index` 0 … 15, `value` below 2⁴⁸ (at most 6 gates of 8 slots). Cost: O(1) on a hit, else
    /// the build. Deterministic.
    /// - Throws: `.mesh(part: "<kind> <index>", reason:)`.
    private func cached(row: Int, kind: LabyrinthPartKind, index: Int, value: UInt64,
                        _ make: () throws(MeshError) -> Mesh) throws(TimeLockLabyrinthSceneError) -> Mesh {
        let place: UInt64 = Self.keyKind(kind) << 56 | UInt64(row) << 52 | UInt64(index) << 48
        do {
            return try partMeshes.mesh(for: place | value) { () throws -> Mesh in
                try TimeLockLabyrinthSceneCompiler.closedMesh(kind, index: index, make)
            }
        } catch {
            // `MeshCache` rethrows untyped; the build throws only the scene's own `.mesh(part:reason:)`.
            if let scene = error as? TimeLockLabyrinthSceneError { throw scene }
            throw .mesh(part: "\(kind.rawValue) \(index)", reason: "\(error)")
        }
    }

    /// The cached or new level-only meshes of `detail`'s row; `levelBuilds` grows by 1 on a row's first use. `sweeps`
    /// holds every sentinel's cells, which depend on the level only.
    ///
    /// Range: the records of a validated input. Cost: O(1) after the first use, else the bed, the route, the
    /// corridors and the sweeps. Deterministic.
    /// - Throws: `.mesh(part:reason:)` (nothing is stored on a throw).
    private func levelEntry(_ detail: LabyrinthSceneDetail,
                            sweeps: [[Int]]) throws(TimeLockLabyrinthSceneError) -> LabyrinthLevelMeshes {
        typealias Compiler = TimeLockLabyrinthSceneCompiler
        if let entry = levelMeshes[detail.tier] { return entry }
        let level: TimeLockLabyrinthLevel = self.level
        let ground: Mesh = try Compiler.closedMesh(.ground, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.bedMesh(level)
        }
        let route: Mesh = try Compiler.closedMesh(.route, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.routeMesh(level, detail: detail)
        }
        let corridors: Mesh = try Compiler.closedMesh(.corridors, index: 0) { () throws(MeshError) -> Mesh in
            try Compiler.corridorsMesh(level)
        }
        var echoes: [Mesh] = []
        for (sentinel, cells) in sweeps.enumerated() {
            echoes.append(try Compiler.closedMesh(.sweep, index: sentinel) { () throws(MeshError) -> Mesh in
                try Compiler.sweepMesh(level, sentinel: sentinel, cells: cells)
            })
        }
        let entry: LabyrinthLevelMeshes = LabyrinthLevelMeshes(ground: ground, route: route, corridors: corridors,
                                                               sweeps: echoes)
        levelMeshes[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}

#if DEBUG || VISUALCORE_AUTOMATION
// MARK: Probe seams (debug and automation builds only)

extension TimeLockLabyrinthSceneCompiler {
    /// The level of the rules bound: 12 × 12, a route of 32 cells, 6 gates closed in all 8 slots with 5 locked, 3
    /// sentinels, horizon 120, hold 6.
    ///
    /// Range: none. Cost: one level check. Deterministic.
    /// - Throws: `.mesh(part: "rules bound", …)` if the level were refused (cannot occur: it keeps every rule).
    static func boundLevel() throws(TimeLockLabyrinthSceneError) -> TimeLockLabyrinthLevel {
        typealias Level = TimeLockLabyrinthLevel
        let side: Int = Level.maxSide, gates: Int = Level.maxGates
        // Along row 0, up the last column, then back along the last row.
        var route: [Int] = Array(0..<side)
        for row in 1..<side { route.append(row * side + side - 1) }
        while route.count < Level.maxRoute { route.append(route[route.count - 1] - 1) }
        let closed: [Int] = Array(repeating: 0, count: Level.maxLoop)
        do {
            return try Level(id: "rules-bound", columns: side, rows: side, route: route,
                             gateIndices: Array(1...gates), gatePatterns: Array(repeating: closed, count: gates),
                             loop: Level.maxLoop, locked: Array(0..<(gates - 1)),
                             sentinelPivots: [3 * side + 5, 5 * side + 5, 7 * side + 5], sentinelAxes: [0, 0, 0],
                             sentinelAmplitudes: [4, 4, 4], sentinelOffsets: [0, 0, 0], sentinelDirections: [1, 1, 1],
                             hold: Level.maxHold, horizon: Level.maxHorizon, budget: Level.maxBudget)
        } catch {
            throw .mesh(part: "rules bound", reason: "\(error)")
        }
    }

    /// The 14 pieces of contracts/scene.md §5 in the probe's order (bed, box, traveler, capsule, ring, frame, dial-3,
    /// dial-8, echo-sphere, echo-box, glyph-0 … glyph-3) on detail row `row`, from the compiler's own builders and
    /// constants, each validated closed. "box" is a door post, "ring" an escape ring, a dial has no hub.
    ///
    /// Range: `row` 0 … 3. Cost: 14 builds. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part: <name>, …)` from a builder (cannot occur).
    static func pieceMeshes(row: Int) throws(TimeLockLabyrinthSceneError) -> [(name: String, mesh: Mesh)] {
        guard row >= 0, row < LabyrinthSceneDetail.table.count else { throw .tier(row) }
        let detail: LabyrinthSceneDetail = LabyrinthSceneDetail.table[row]
        let level: TimeLockLabyrinthLevel = try boundLevel()
        let origin: Vec3 = Vec3(0, 0, 0)
        var pieces: [(name: String, mesh: Mesh)] = []
        func add(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(TimeLockLabyrinthSceneError) {
            let mesh: Mesh = try SceneMeshBuild.closed(name, as: TimeLockLabyrinthSceneError.self, make)
            pieces.append((name: name, mesh: mesh))
        }
        try add("bed") { () throws(MeshError) -> Mesh in try bedMesh(level) }
        try add("box") { () throws(MeshError) -> Mesh in
            try doorBox(size: Vec3(postWidth, postHeight, postWidth), centre: origin, detail: detail)
        }
        try add("traveler") { () throws(MeshError) -> Mesh in try travelerSphere(at: origin, detail: detail) }
        try add("capsule") { () throws(MeshError) -> Mesh in try cursorRail(level, y: 0, detail: detail) }
        try add("ring") { () throws(MeshError) -> Mesh in
            try verdictBand(at: origin, segments: detail.ringSegments)
        }
        try add("frame") { () throws(MeshError) -> Mesh in try verdictBand(at: origin, segments: frameSegments) }
        for slots in [3, 8] {
            try add("dial-\(slots)") { () throws(MeshError) -> Mesh in
                try dialSectors(around: origin, pattern: Array(repeating: 1, count: slots), detail: detail)
            }
        }
        try add("echo-sphere") { () throws(MeshError) -> Mesh in
            try Mesh.beads(at: [origin], shapes: [echoBead(waited: false, detail: detail)])
        }
        try add("echo-box") { () throws(MeshError) -> Mesh in
            try Mesh.beads(at: [origin], shapes: [echoBead(waited: true, detail: detail)])
        }
        for shape in 0..<4 {
            try add("glyph-\(shape)") { () throws(MeshError) -> Mesh in
                try Mesh.beads(at: [origin], shapes: [try glyphBead(shape, radius: sweepRadius, depth: sweepDepth)])
            }
        }
        return pieces
    }

    /// The 25 synthetic parts that attain the rules bound on detail row `row` (reachability ignored): the parts of
    /// `boundLevel()` with every gate closed at the shown slot, every path echo the shape of more vertices on that
    /// row, and the escape rings of the longest hold. From the compiler's own part builders, each validated closed.
    /// Records "bound".
    ///
    /// Range: `row` 0 … 3. Cost: 25 parts, at most 37,003 vertices. Deterministic.
    /// - Throws: `.tier(row)` outside 0 … 3; `.mesh(part:reason:)` from a builder (cannot occur).
    static func rulesBoundParts(row: Int) throws(TimeLockLabyrinthSceneError) -> [LabyrinthScenePart] {
        guard row >= 0, row < LabyrinthSceneDetail.table.count else { throw .tier(row) }
        let detail: LabyrinthSceneDetail = LabyrinthSceneDetail.table[row]
        let level: TimeLockLabyrinthLevel = try boundLevel()
        let horizon: Int = level.horizon
        var parts: [LabyrinthScenePart] = []
        func add(_ kind: LabyrinthPartKind, _ index: Int,
                 _ make: () throws(MeshError) -> Mesh) throws(TimeLockLabyrinthSceneError) {
            let mesh: Mesh = try closedMesh(kind, index: index, make)
            parts.append(LabyrinthScenePart(kind: kind, index: index, role: role(kind), mesh: mesh, records: "bound"))
        }
        try add(.ground, 0) { () throws(MeshError) -> Mesh in try bedMesh(level) }
        try add(.route, 0) { () throws(MeshError) -> Mesh in try routeMesh(level, detail: detail) }
        try add(.corridors, 0) { () throws(MeshError) -> Mesh in try corridorsMesh(level) }
        for gate in 0..<level.gateCount {
            try add(.door, gate) { () throws(MeshError) -> Mesh in
                try doorMesh(level, gate: gate, open: false, detail: detail)
            }
        }
        for gate in 0..<level.gateCount {
            try add(.dial, gate) { () throws(MeshError) -> Mesh in
                try dialMesh(level, gate: gate, pattern: level.gatePatterns[gate], detail: detail)
            }
        }
        try add(.path, 0) { () throws(MeshError) -> Mesh in
            let origin: Vec3 = Vec3(0, 0, 0)
            let moved: Mesh = try Mesh.beads(at: [origin], shapes: [echoBead(waited: false, detail: detail)])
            let waited: Mesh = try Mesh.beads(at: [origin], shapes: [echoBead(waited: true, detail: detail)])
            let larger: Bool = waited.positions.count > moved.positions.count
            return try pathMesh(level, cells: Array(repeating: level.route[0], count: horizon + 1),
                                waited: Array(repeating: larger, count: horizon + 1), detail: detail)
        }
        for sentinel in 0..<level.sentinelCount {
            try add(.sweep, sentinel) { () throws(MeshError) -> Mesh in
                try sweepMesh(level, sentinel: sentinel,
                              cells: Array(repeating: level.sentinelPivots[sentinel], count: horizon + 1))
            }
        }
        try add(.traveler, 0) { () throws(MeshError) -> Mesh in
            try travelerSphere(at: cellCentre(level, level.route[0], y: travelerY), detail: detail)
        }
        for sentinel in 0..<level.sentinelCount {
            try add(.sentinel, sentinel) { () throws(MeshError) -> Mesh in
                try sentinelMesh(level, sentinel: sentinel, cell: level.sentinelPivots[sentinel], detail: detail)
            }
        }
        try add(.cursor, 0) { () throws(MeshError) -> Mesh in try cursorMesh(level, tick: horizon, detail: detail) }
        try add(.verdict, 0) { () throws(MeshError) -> Mesh in
            try verdictMesh(level, verdict: .escaped(tick: horizon - level.hold, hold: level.hold), detail: detail)
        }
        return parts
    }
}
#endif
