// GeodeLocksmithSceneCrystals — feature R03-G25-04 T-R03G2504-005 (FR-R03G2504-004, 009; spec C5, C6; contract
// specs/r03-g25-04-procedural-geometry-scene-compiler/contracts/scene.md §2.2). The four exact solids of the scene in
// thousandths of a step, x to the east, y up, z to the south, at three bevel levels: a pointed crystal (free rings and
// the druse) and a square block (locked rings), each at full height and as the flat stub the cleavage leaves.
//
// Every bevel of a pointed crystal is one more half-space. `PolytopeMeshes.chamfered` serves the block alone: it adds
// reduced face normals, which are of equal length on the block and of three lengths on the pointed crystal, so there it
// would cut the edges unevenly and remove faces. The arithmetic is exact (`ExactPolytope`); only the finished mesh is
// rounded. The twelve solids and their meshes are built once per process and never change.
import VisualCoreMath
import VisualCoreScenes

/// The four exact solids of the scene and their meshes in thousandths of a step. A namespace; no mutable state.
enum GeodeLocksmithSceneCrystals {
    /// The solids; `pointed` stands on free rings and in the druse, `block` on locked rings.
    ///
    /// Range: four shapes. Cost: O(1). Deterministic.
    enum Shape: Int, CaseIterable, Sendable {
        /// The pointed crystal at full height: 595 with bevels, 620 without.
        case pointedFull
        /// The pointed crystal cleaved to 120.
        case pointedStub
        /// The block at full height: 500.
        case blockFull
        /// The block cleaved to 120.
        case blockStub
    }

    /// The bevel levels: 0 none, 1 uprights and ridges, 2 all. Range: three. Cost: O(1). Deterministic.
    static let bevelLevels: Range<Int> = 0..<3

    /// The exact solid of `shape` with bevel level 0, 1 or 2.
    ///
    /// Range: any shape; at most 30 of 64 cuts, coefficients at most 60. Cost: O(1), a table look-up after the first
    /// call of the process. Deterministic; exact.
    /// - Throws: `.mesh(part: "<shape>", reason:)` for a level outside 0 … 2 or a refused cut (unreachable for the
    ///   recipes of this file).
    static func solid(_ shape: Shape, bevelLevel: Int) throws(GeodeLocksmithSceneError) -> ExactPolytope {
        try entry(shape, bevelLevel).solid
    }

    /// The solid's mesh in thousandths, unscaled: Σk vertices and Σ(k − 2) triangles over its k-sided faces.
    ///
    /// Range: as `solid`; 24 … 168 vertices. Cost: O(1) after the first call of the process. Deterministic.
    /// - Throws: as `solid`.
    static func mesh(_ shape: Shape, bevelLevel: Int) throws(GeodeLocksmithSceneError) -> Mesh {
        try entry(shape, bevelLevel).mesh
    }

    // MARK: Recipes

    /// One solid with its mesh.
    private struct Entry: Sendable {
        /// The exact solid.
        let solid: ExactPolytope
        /// Its faceted mesh.
        let mesh: Mesh
    }

    /// Every (shape, bevel level) in the order shape, then level.
    private static let table: [Result<Entry, GeodeLocksmithSceneError>] = {
        var entries: [Result<Entry, GeodeLocksmithSceneError>] = []
        for shape in Shape.allCases {
            for level in bevelLevels {
                do {
                    let solid: ExactPolytope = try build(shape, bevelLevel: level)
                    entries.append(.success(Entry(solid: solid, mesh: PolytopeMeshes.mesh(solid))))
                } catch {
                    entries.append(.failure(.mesh(part: "\(shape)", reason: "\(error)")))
                }
            }
        }
        return entries
    }()

    /// The table's entry of `shape` and `level`. Range: as `solid`. Cost: O(1). Deterministic. - Throws: as `solid`.
    private static func entry(_ shape: Shape, _ level: Int) throws(GeodeLocksmithSceneError) -> Entry {
        guard bevelLevels.contains(level) else {
            throw .mesh(part: "\(shape)", reason: "bevel level \(level) is outside 0 … 2")
        }
        return try table[shape.rawValue * bevelLevels.count + level].get()
    }

    /// The solid of `shape` from its recipe. Range: `level` 0 … 2. Cost: at most 30 exact cuts. Deterministic; exact.
    /// - Throws: `PolytopeError` or `PolytopeMeshError` (unreachable for these recipes).
    private static func build(_ shape: Shape, bevelLevel level: Int) throws -> ExactPolytope {
        switch shape {
        case .pointedFull:
            return try pointed(height: 700, cuts: fullCuts(level))
        case .pointedStub:
            return try pointed(height: 120, cuts: stubCuts(level))
        case .blockFull:
            return try block(height: 500, bevelLevel: level)
        case .blockStub:
            return try block(height: 120, bevelLevel: level)
        }
    }

    /// The six side normals (a, c), counter-clockwise seen from above when z points south, first the one towards
    /// (26, 15). Two are 30 long and four √901, so the six sides lie within 0.14 thousandths of one distance.
    private static let sides: [(a: Int32, c: Int32)] = [(a: 26, c: 15), (a: 0, c: 30), (a: -26, c: 15),
                                                        (a: -26, c: -15), (a: 0, c: -30), (a: 26, c: -15)]

    /// The sums of neighbouring side normals: the directions of the six uprights and ridges.
    ///
    /// Range: six. Cost: O(6). Deterministic; exact.
    private static var edges: [(a: Int32, c: Int32)] {
        var sums: [(a: Int32, c: Int32)] = []
        for index in sides.indices {
            let next: (a: Int32, c: Int32) = sides[(index + 1) % sides.count]
            sums.append((a: sides[index].a + next.a, c: sides[index].c + next.c))
        }
        return sums
    }

    /// The half-spaces a·x + `rise`·y + c·z ≤ `d` for every (a, c) of `normals` times `factor`.
    ///
    /// Range: small integers. Cost: O(6). Deterministic; exact. - Throws: `PolytopeError` from `HalfSpace`.
    private static func cuts(_ normals: [(a: Int32, c: Int32)], factor: Int32 = 1, rise: Int32,
                             d: Int64) throws(PolytopeError) -> [HalfSpace] {
        var planes: [HalfSpace] = []
        for normal in normals {
            planes.append(try HalfSpace(a: normal.a * factor, b: rise, c: normal.c * factor, d: d))
        }
        return planes
    }

    /// The sides and, from level 1 on, the bevelled uprights: what both pointed solids begin with.
    ///
    /// Range: `level` 0 … 2. Cost: O(12). Deterministic; exact. - Throws: `PolytopeError` from `HalfSpace`.
    private static func columnCuts(_ level: Int) throws(PolytopeError) -> [HalfSpace] {
        var planes: [HalfSpace] = try cuts(sides, rise: 0, d: 7_280)
        if level >= 1 { planes += try cuts(edges, rise: 0, d: 13_624) }
        return planes
    }

    /// The full crystal: column, caps that meet at 620, from level 1 on the ridges and on level 2 the shoulder.
    ///
    /// Range: `level` 0 … 2. Cost: O(30). Deterministic; exact. - Throws: `PolytopeError` from `HalfSpace`.
    private static func fullCuts(_ level: Int) throws(PolytopeError) -> [HalfSpace] {
        var planes: [HalfSpace] = try columnCuts(level)
        planes += try cuts(sides, rise: 28, d: 17_360)
        if level >= 1 { planes += try cuts(edges, rise: 56, d: 33_320) }
        if level >= 2 { planes += try cuts(sides, factor: 2, rise: 28, d: 23_940) }
        return planes
    }

    /// The stub: column and on level 2 the bevelled top edge; its flat top is the start box's.
    ///
    /// Range: `level` 0 … 2. Cost: O(18). Deterministic; exact. - Throws: `PolytopeError` from `HalfSpace`.
    private static func stubCuts(_ level: Int) throws(PolytopeError) -> [HalfSpace] {
        var planes: [HalfSpace] = try columnCuts(level)
        if level >= 2 { planes += try cuts(sides, rise: 30, d: 10_480) }
        return planes
    }

    /// The box ±400 by 0 … `height` cut by `cuts` in order.
    ///
    /// Range: at most 64 cuts. Cost: one exact cut each. Deterministic; exact. - Throws: `PolytopeError`.
    private static func pointed(height: Int32, cuts: [HalfSpace]) throws(PolytopeError) -> ExactPolytope {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (-400, 0, -400), boxMax: (400, height, 400))
        for cut in cuts { solid = try solid.clipped(by: cut) }
        return solid
    }

    /// The box ±190 by 0 … `height`, its twelve edges chamfered by 24 on level 1 and by 40 on level 2.
    ///
    /// Range: `level` 0 … 2. Cost: at most 12 exact cuts. Deterministic; exact. - Throws: `PolytopeError` or
    /// `PolytopeMeshError`.
    private static func block(height: Int32, bevelLevel level: Int) throws -> ExactPolytope {
        let box: ExactPolytope = try ExactPolytope(boxMin: (-190, 0, -190), boxMax: (190, height, 190))
        if level == 0 { return box }
        return try PolytopeMeshes.chamfered(box, depth: level == 2 ? 40 : 24)
    }
}
