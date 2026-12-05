// LockPartCodes — feature R03-G06-05 T-R03G0605-014, 016 (agent C) (FR-R03G0605-003, 004; data-model.md
// §LockPartCodes, §LockPinUniforms; research D3, D4; spec clarifications 1, 2, 3; plan §Analysis amendments A1, A4;
// contract specs/r03-g06-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of the
// lock: the part code of every wheel and pins vertex, the belt bars' arc fractions, and per pin its held or dim state
// and hues, per wheel its spoke hues and metal, and whether the lock is open. Pure CPU truth from
// `GradientLocksmithLock` and the R03-G06-04 layout; drawing never feeds back into the rules.
//
// Part codes (research D3, clarification 1) follow from the R03-G06-04 merge order and exact vertex counts, never from
// positions, through the shared `VertexCode` (a coded copy writes uv.x = code ÷ scale and keeps positions, normals,
// indices and uv.y):
// - wheel w at offset r_w (scale 16): b = the vertex count of one block, `Mesh.flatPrism` of the compiler's own
//   `MeshOutline.annularSector(inner: a_w, outer: a_w + ringWidth, from: φ − blockShare · π ÷ S, to: φ + blockShare ·
//   π ÷ S, steps: row arc steps)` at the wheel kind's height; runs (b, (j + r_w) mod S + 1) for j = 0 … S − 1 (sector
//   j sits at spoke (j + r_w) mod S, so code − 1 is the spoke and `wheelHues[w][code − 1]` its hue), then (rest, 0) for
//   the handle (free) or the teeth (geared); the fixed wheel has neither, so its rest must be 0 and a free or geared
//   wheel's rest must be at least 1;
// - pins (scale 64): g = the vertex count of `Mesh.revolution(profile: pegProfile, segments: row revolution
//   segments)`; runs (g, i + 1) for pin i = 0 … P − 1 (codes 1 … 60; the level format's 60 pins);
// - belt: `VertexCode.cappedTube` for both bars (2 points, the row's tube sides), the first starting at vertex 0 and
//   the second at (2 + 2)(sides + 1); the mesh must hold exactly the two bars; uv.x is untouched (the belt program
//   reads only uv.y, the arc fraction 0 at the driver end and 1 at the geared end);
// - hub: no copy (nil).
// A total that differs from the mesh's vertex count, a wheel or offset outside the level, a refused mesh builder or
// any `VertexCodeError` is `LockLookError.codes(part: "<kind> <index>")`; ``LockPartCodes/codedParts(_:level:)``
// then keeps that part with uv.x 0 on every vertex and names it in its reason.
//
// Pin uniforms (research D4): from `GradientLocksmithLock.judge` only: per pin held, glow = outer, dim = (inner + δ)
// mod 12 and the packed float held ? glow + 1 : −(dim + 1) (60 entries, 0 beyond P); open = `isOpen`; per wheel its 12
// spoke hues (`GradientLocksmithLock.shown`, padded with 0) and its metal (1 gold for a geared wheel, else 0 silver).
// Nothing here reads time, randomness, GPU state or UIKit.
import GradientLocksmithCore
import VisualCoreMath
import VisualCoreScenes

/// The part codes of wheel and pins meshes and the arc fix of belt meshes (see the file header for the rules).
///
/// Range: parts of a snapshot compiled from the level. Cost: O(vertices) per part plus one reference block or peg.
/// Deterministic.
public enum LockPartCodes {
    /// The code scale of wheel parts: 16 (codes 0 … 12; a power of two, so code ÷ 16 is exact in float).
    public static let wheelScale: Int = 16
    /// The code scale of the pins part: 64 (codes 0 … 60, the level format's 60 pins; exact in float).
    public static let pinScale: Int = 64
    /// The path points of each belt bar: 2.
    static let beltPoints: Int = 2
    /// The bars of each belt part: 2.
    static let beltBars: Int = 2

    /// The vertex count of one block of wheel `wheel` at `detail`'s arc steps: the compiler's own outline call for
    /// sector 0 at offset 0 (every block of a wheel has the same outline size, so the same count).
    ///
    /// - Parameters:
    ///   - level: The checked level.
    ///   - wheel: The wheel, 0 ..< W.
    ///   - detail: The snapshot's detail row.
    /// - Throws: `.codes(part: "wheel <wheel>")` for a wheel outside the level or a refused outline or prism.
    /// - Complexity: O(arc steps). Deterministic.
    public static func blockVertices(level: GradientLocksmithLevel, wheel: Int,
                                     detail: LockSceneDetail) throws(LockLookError) -> Int {
        let name: String = "\(LockPartKind.wheel.rawValue) \(wheel)"
        guard wheel >= 0, wheel < level.wheels.count, level.sectors >= 1 else { throw .codes(part: name) }
        let sectors: Int = level.sectors
        let inner: Double = GradientLocksmithSceneCompiler.innerRadius(wheel: wheel)
        let depth: Double = GradientLocksmithSceneCompiler.height(level.wheels[wheel].kind)
        let sectorAngle: Double = 2 * Double.pi / Double(sectors)
        let blockHalf: Double = GradientLocksmithSceneCompiler.blockShare * sectorAngle / 2
        let phi: Double = GradientLocksmithSceneCompiler.outlineAngle(0, sectors: sectors)
        do throws(MeshError) {
            let outline: [Vec2] = try MeshOutline.annularSector(
                inner: inner, outer: inner + GradientLocksmithSceneCompiler.ringWidth, from: phi - blockHalf,
                to: phi + blockHalf, steps: detail.arcSteps)
            let block: Mesh = try Mesh.flatPrism(outline: outline, depth: depth, centre: Vec3(0, depth / 2, 0))
            return block.positions.count
        } catch {
            throw .codes(part: name)
        }
    }

    /// The vertex count after the S blocks of wheel `wheel` at `detail`: 0 for a fixed wheel, the handle sphere at
    /// the row's sphere segments for a free wheel, S teeth (one `annularSector` step each) for a geared wheel; the
    /// compiler's own calls, so a wheel missing or gaining a vertex is refused rather than coded.
    ///
    /// - Throws: `.codes(part: "wheel <wheel>")` for a wheel outside the level or a refused primitive.
    /// - Complexity: O(sphere segments²) for a free wheel, O(1) otherwise. Deterministic.
    public static func tailVertices(level: GradientLocksmithLevel, wheel: Int,
                                    detail: LockSceneDetail) throws(LockLookError) -> Int {
        let name: String = "\(LockPartKind.wheel.rawValue) \(wheel)"
        guard wheel >= 0, wheel < level.wheels.count, level.sectors >= 1 else { throw .codes(part: name) }
        let sectors: Int = level.sectors
        let inner: Double = GradientLocksmithSceneCompiler.innerRadius(wheel: wheel)
        do throws(MeshError) {
            switch level.wheels[wheel].kind {
            case .fixed:
                return 0
            case .free:
                let sphere: Mesh = try Mesh.sphere(centre: Vec3(0, 0, 0),
                                                   radius: GradientLocksmithSceneCompiler.handleRadius,
                                                   segments: detail.sphereSegments)
                return sphere.positions.count
            case .geared:
                let sectorAngle: Double = 2 * Double.pi / Double(sectors)
                let toothHalf: Double = GradientLocksmithSceneCompiler.toothShare * sectorAngle / 2
                let phi: Double = GradientLocksmithSceneCompiler.outlineAngle(0, sectors: sectors)
                let outline: [Vec2] = try MeshOutline.annularSector(
                    inner: inner + GradientLocksmithSceneCompiler.toothInner,
                    outer: inner + GradientLocksmithSceneCompiler.toothOuter, from: phi - toothHalf,
                    to: phi + toothHalf, steps: 1)
                let tooth: Mesh = try Mesh.flatPrism(outline: outline, depth: GradientLocksmithSceneCompiler.toothDepth,
                                                     centre: Vec3(0, GradientLocksmithSceneCompiler.toothCentre, 0))
                return tooth.positions.count * sectors
            }
        } catch {
            throw .codes(part: name)
        }
    }

    /// The vertex count of one peg at `detail`'s revolution segments: `Mesh.revolution(profile: pegProfile,
    /// segments:)`, the compiler's own call (translation keeps the count).
    ///
    /// - Throws: `.codes(part: "pins 0")` for a refused revolution.
    /// - Complexity: O(revolution segments). Deterministic.
    public static func pegVertices(detail: LockSceneDetail) throws(LockLookError) -> Int {
        do throws(MeshError) {
            let peg: Mesh = try Mesh.revolution(profile: GradientLocksmithSceneCompiler.pegProfile,
                                                segments: detail.revolutionSegments)
            return peg.positions.count
        } catch {
            throw .codes(part: "\(LockPartKind.pins.rawValue) 0")
        }
    }

    /// The drawable copy of `part` (see the file header): a wheel coded by spoke (scale 16), the pins coded by pin
    /// (scale 64), a belt with both bars' cap fans at arc 0 and 1; nil for the hub (drawn from its own mesh).
    ///
    /// - Parameters:
    ///   - part: A part of a snapshot compiled from `level` at `offsets`.
    ///   - level: The checked level.
    ///   - offsets: The snapshot's offsets (`LockSceneSnapshot.offsets`); a wheel part reads its own entry.
    ///   - detail: The snapshot's detail row (`LockSceneDetail.table[snapshot.detailTier]`).
    /// - Throws: `.codes(part: "<kind> <index>")` for a wheel outside the level or the offsets, run totals that differ
    ///   from the vertex count, a belt that is not exactly two capped two-point bars, or a refused `VertexCode` call.
    /// - Complexity: O(part vertices) plus one reference block or peg. Deterministic.
    public static func coded(_ part: LockScenePart, level: GradientLocksmithLevel, offsets: LockOffsets,
                             detail: LockSceneDetail) throws(LockLookError) -> Mesh? {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let runs: [VertexCodeRun]
        let scale: Int
        switch part.kind {
        case .hub:
            return nil
        case .belt:
            return try belt(part.mesh, name: name, sides: detail.tubeSides)
        case .wheel:
            runs = try wheelRuns(part, level: level, offsets: offsets, detail: detail, name: name)
            scale = wheelScale
        case .pins:
            let peg: Int = try pegVertices(detail: detail)
            var pins: [VertexCodeRun] = []
            pins.reserveCapacity(level.pins.count)
            for pin in 0..<level.pins.count {
                pins.append(VertexCodeRun(count: peg, code: pin + 1))
            }
            runs = pins
            scale = pinScale
        }
        do throws(VertexCodeError) {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: name)
        }
    }

    /// Every part of `snapshot` ready to draw: wheels and pins coded and belts arc-fixed (``coded(_:level:offsets:
    /// detail:)`` at the snapshot's offsets and detail row), the hub unchanged.
    ///
    /// A part that cannot be coded keeps its mesh with uv.x = 0 on every vertex (metal on a wheel, no pin on the pins
    /// part) and its "<kind> <index>" is named in `reason` (the names joined by ", "; nil when every part was coded);
    /// every other part is unaffected.
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(Σ part vertices). Deterministic.
    public static func codedParts(_ snapshot: LockSceneSnapshot,
                                  level: GradientLocksmithLevel) -> (parts: [LockScenePart], reason: String?) {
        let row: Int = min(max(snapshot.detailTier, 0), LockSceneDetail.table.count - 1)
        let detail: LockSceneDetail = LockSceneDetail.table[row]
        var parts: [LockScenePart] = []
        var failures: [String] = []
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let mesh: Mesh
            do throws(LockLookError) {
                mesh = try coded(part, level: level, offsets: snapshot.offsets, detail: detail) ?? part.mesh
            } catch {
                mesh = uncoded(part.mesh)
                failures.append("\(part.kind.rawValue) \(part.index)")
            }
            parts.append(LockScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh,
                                       hues: part.hues))
        }
        return (parts, failures.isEmpty ? nil : failures.joined(separator: ", "))
    }

    // MARK: Rules

    /// The runs of wheel part `part`: S blocks coded by spoke + 1 in sector order, then the handle or teeth at 0.
    ///
    /// Cost: O(S) plus one reference block. Deterministic. - Throws: `.codes(part: name)`.
    static func wheelRuns(_ part: LockScenePart, level: GradientLocksmithLevel, offsets: LockOffsets,
                          detail: LockSceneDetail, name: String) throws(LockLookError) -> [VertexCodeRun] {
        let wheel: Int = part.index
        guard wheel >= 0, wheel < level.wheels.count, wheel < offsets.wheels.count else { throw .codes(part: name) }
        let sectors: Int = level.sectors
        let block: Int = try blockVertices(level: level, wheel: wheel, detail: detail)
        let offset: Int = ((offsets.wheels[wheel] % sectors) + sectors) % sectors
        let (blocks, overflow) = block.multipliedReportingOverflow(by: sectors)
        guard !overflow else { throw .codes(part: name) }
        let rest: Int = part.mesh.positions.count - blocks
        guard rest == (try tailVertices(level: level, wheel: wheel, detail: detail)) else {
            throw .codes(part: name)
        }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(sectors + 1)
        for sector in 0..<sectors {
            runs.append(VertexCodeRun(count: block, code: (sector + offset) % sectors + 1))
        }
        if rest > 0 {
            runs.append(VertexCodeRun(count: rest, code: 0))
        }
        return runs
    }

    /// The arc-fixed copy of a belt mesh: both capped two-point bars through `VertexCode.cappedTube`.
    ///
    /// Cost: O(vertices). Deterministic. - Throws: `.codes(part: name)`.
    static func belt(_ mesh: Mesh, name: String, sides: Int) throws(LockLookError) -> Mesh {
        guard sides >= 1 else { throw .codes(part: name) }
        let bar: Int = (beltPoints + 2) * (sides + 1)
        guard mesh.positions.count == beltBars * bar, mesh.uvs.count == mesh.positions.count else {
            throw .codes(part: name)
        }
        do throws(VertexCodeError) {
            var result: Mesh = mesh
            for index in 0..<beltBars {
                result = try VertexCode.cappedTube(result, start: index * bar, points: beltPoints, sides: sides)
            }
            return result
        } catch {
            throw .codes(part: name)
        }
    }

    /// A copy of `mesh` with uv.x = 0 everywhere (code 0); a uv array shorter than the positions is padded with
    /// (0, 0).
    ///
    /// Cost: O(vertices). Deterministic.
    static func uncoded(_ mesh: Mesh) -> Mesh {
        var result: Mesh = mesh
        for index in 0..<result.positions.count {
            if index < result.uvs.count {
                result.uvs[index].x = 0
            } else {
                result.uvs.append(Vec2(0, 0))
            }
        }
        return result
    }
}

/// The pin, hub and wheel uniforms of a level at offsets (research D4): the core's verdicts only.
///
/// Range: `held`, `glow` and `dim` one entry per pin in level order; `packed` exactly 60 floats; `wheelHues` one row of
/// 12 per wheel; `wheelMetals` one entry per wheel. Cost: computed once per offsets change, O(pins + W · S).
/// Deterministic.
public struct LockPinUniforms: Sendable, Equatable {
    /// The number of packed pin entries (`float u_pins[60]`): 60, the level format's most pins.
    public static let pinSlots: Int = 60
    /// The number of hue entries per wheel (`float u_hues[12]`): 12, the most sectors.
    public static let hueSlots: Int = 12

    /// Per pin, whether it holds: `judge(level, offsets:).pins[i].holds`.
    public let held: [Bool]
    /// Per pin, the hue its head ring glows in when held: the outer hue `pins[i].outer.rawValue`, 0 … 11.
    public let glow: [Int]
    /// Per pin, the hue an unheld peg shows (the hue it asks for): (`pins[i].inner.rawValue` + δ_i) mod 12, 0 … 11.
    public let dim: [Int]
    /// The shader's pin array: per pin held ? glow + 1 : −(dim + 1) (1 … 12 held, −12 … −1 dim), 0 beyond the pins;
    /// exactly 60 entries.
    public let packed: [Float]
    /// Whether the lock is open: `judge(level, offsets:).isOpen`.
    public let open: Bool
    /// Per wheel, the hue it shows at spokes 0 … S − 1 (`GradientLocksmithLock.shown(…).rawValue`, equal to the wheel
    /// part's `hues`), padded with 0 to 12 entries.
    public let wheelHues: [[Int]]
    /// Per wheel, its metal (`u_metal`): 1 gold for a geared wheel (teeth), 0 silver otherwise (handle; the fixed
    /// wheel has no metal vertices).
    public let wheelMetals: [Int]

    /// The uniforms of `level` at `offsets` (see the type's documentation and the file header).
    ///
    /// - Parameters:
    ///   - level: The checked level (1 … 60 pins, 3 … 12 sectors).
    ///   - offsets: The offsets drawn (any; offsets of another length judge every pin unheld and the lock closed, and
    ///     a missing wheel entry shows offset 0).
    /// - Complexity: O(pins + W · S). Deterministic; never traps for a checked level.
    public init(level: GradientLocksmithLevel, offsets: LockOffsets) {
        let judgement: LockJudgement = GradientLocksmithLock.judge(level, offsets: offsets)
        var held: [Bool] = []
        var glow: [Int] = []
        var dim: [Int] = []
        var packed: [Float] = Array(repeating: 0, count: LockPinUniforms.pinSlots)
        held.reserveCapacity(judgement.pins.count)
        glow.reserveCapacity(judgement.pins.count)
        dim.reserveCapacity(judgement.pins.count)
        for (index, state) in judgement.pins.enumerated() {
            let delta: Int = index < level.pins.count ? level.pins[index].delta : 0
            let outer: Int = state.outer.rawValue
            let asked: Int = (((state.inner.rawValue + delta) % 12) + 12) % 12
            held.append(state.holds)
            glow.append(outer)
            dim.append(asked)
            if index < LockPinUniforms.pinSlots {
                packed[index] = state.holds ? Float(outer + 1) : -Float(asked + 1)
            }
        }
        var wheelHues: [[Int]] = []
        var wheelMetals: [Int] = []
        wheelHues.reserveCapacity(level.wheels.count)
        wheelMetals.reserveCapacity(level.wheels.count)
        for wheel in 0..<level.wheels.count {
            var row: [Int] = GradientLocksmithSceneCompiler.hues(level, offsets: offsets, wheel: wheel)
            if row.count > LockPinUniforms.hueSlots {
                row.removeLast(row.count - LockPinUniforms.hueSlots)
            }
            while row.count < LockPinUniforms.hueSlots {
                row.append(0)
            }
            wheelHues.append(row)
            wheelMetals.append(level.wheels[wheel].kind == .geared ? 1 : 0)
        }
        self.held = held
        self.glow = glow
        self.dim = dim
        self.packed = packed
        self.open = judgement.isOpen
        self.wheelHues = wheelHues
        self.wheelMetals = wheelMetals
    }
}
