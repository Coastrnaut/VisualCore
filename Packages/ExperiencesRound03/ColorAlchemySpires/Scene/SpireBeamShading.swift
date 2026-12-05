// SpireBeamShading — feature R03-G05-05 T-R03G0505-016, 018 (agent C) (FR-R03G0505-002 … 004, 010; data-model.md
// §SpireDiscCodes, §SpireBeamUniforms; research D4, D5, D6; spec clarifications 1, 2; plan §Analysis amendments A1;
// contract specs/r03-g05-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of the
// field: the disc code of every plinth, fixed-spire and tray vertex, the beam meshes with their part flags and the
// segment of every tube vertex, and per beam its segment hues, target, cell count and held or dim state. Pure CPU
// truth from `ColorAlchemySpiresField` and the R03-G05-04 world layout; drawing never feeds back into the rules.
//
// Disc codes (research D4, clarification 1): a coded copy writes uv.x = code ÷ 8 and keeps uv.y, positions, normals and
// indices; the encode and decode are the shared `VertexCode` of VisualCoreScenes at scale 8 (R03-G06-05). Plinth and
// fixed parts (base, its discs bottom first, then for a fixed spire the tip): a vertex whose y lies within 0.08 + 1e-9
// of the slot centre 0.20 + 0.20 i of a disc i of the cell's stack takes that disc's tray kind + 1 (1 … 6); a vertex
// with y in −1e-9 … 0.10 + 1e-9 is the base (0); on a fixed spire a vertex above the top disc's top + 0.01 and at most
// 0.02 + 0.30 + 1e-9 above that top is the tip (7). Tray part: the slot k is the one whose centre x_k = (k − (K − 1) ÷
// 2) · 0.90 lies nearest; y in −1e-9 … 0.04 + 1e-9 is its pad (0); y from 0.06 − 1e-9 up to the top of its last disc,
// 0.11 + 0.07 (left[k] − 1) + 1e-9 with left = `ColorAlchemySpiresField.trayLeft`, is a disc of kind k (k + 1). Any
// other vertex is refused (`.codes(part: "<kind> <index>")`): a coded part shows exactly the stacks and the tray. Rocks
// and beams carry no disc codes.
//
// Beam flags (research D5, clarification 2; R03-G05-04 `Mesh.tube` with caps, verified from `MeshShapes.swift`): for a
// line of n cells the path has n + 2 points, so the tube holds (n + 2) · (sides + 1) ring vertices (ring i the vertices
// i · (sides + 1) …, uv = (k ÷ sides, arc fraction)), then two cap fans of sides + 1 vertices (centre then rim), (n +
// 4) · (sides + 1) in all; the merged emitter and receiver spheres follow, equal in count (one segment row for both;
// analysis A1). The flagged copy keeps uv.y on the rings and writes uv.x 0; the first cap fan (0, 0), the second (0, 1)
// (uv.y by the shared `VertexCode.cappedTube`, R03-G06-05); the emitter's vertices (0.5, 0) and the receiver's (1, 1).
// A remainder after the tube that is odd or zero, or a uv count other than the vertex count, is refused. Segment of arc
// fraction s: 0 when s · (n + 0.5) < 0.75 − 1e-4, else min(n, ⌊s · (n + 0.5) − 0.75 + 1e-4⌋ + 1) — ring 0 (the emitter
// end) is segment 0, ring i ≥ 1 sits at cell i's centre and takes segment min(i, n); the same expression runs in GLSL.
//
// Beam uniforms (research D6): per beam its 7 hues (the source, then `trace`, padded with the last), target, cell
// count and held = `beamHolds`. Nothing here reads time, randomness, GPU state or UIKit.
import ColorAlchemySpiresCore
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// The disc codes of plinth, fixed-spire and tray meshes (see the file header for the rules).
///
/// Range: parts of a snapshot compiled from the level at the stacks. Cost: O(vertices) per part. Deterministic.
public enum SpireDiscCodes {
    /// The tolerance of every height comparison: 1e-9 world units.
    static let tolerance: Double = 1e-9
    /// The clearance above the top disc's top beyond which a fixed-spire vertex belongs to the tip: 0.01 world units
    /// (half the 0.02 gap between the top disc and the tip's base).
    static let tipClearance: Double = 0.01
    /// The number of disc codes, the `VertexCode` scale: 8 (codes 0 … 7; uv.x = code ÷ 8 is exact in Float).
    static let scale: Int = 8

    /// A copy of `part` with uv.x = code ÷ 8 per vertex for a plinth, fixed or tray part; any other part's mesh
    /// unchanged (research D4).
    ///
    /// - Parameters:
    ///   - part: A part of a snapshot compiled from `level` at `stacks`.
    ///   - level: The checked level.
    ///   - stacks: The snapshot's stacks (one stack per cell; disc kinds are tray indices).
    /// - Throws: `.codes(part: "<kind> <index>")` for a vertex no rule places, a cell index outside the level or the
    ///   stacks, a disc kind outside 0 … 5, or a uv count other than the vertex count.
    /// - Complexity: O(vertices · heights). Deterministic.
    public static func coded(_ part: SpireScenePart, level: ColorAlchemySpiresLevel,
                             stacks: SpireStacks) throws(SpireLookError) -> Mesh {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        switch part.kind {
        case .plinth, .fixed:
            guard part.index >= 0, part.index < level.cells.count, part.index < stacks.cells.count else {
                throw .codes(part: name)
            }
            return try cell(part.mesh, name: name, stack: stacks.cells[part.index], tip: part.kind == .fixed)
        case .tray:
            return try tray(part.mesh, name: name, kinds: level.tray.count,
                            left: ColorAlchemySpiresField.trayLeft(level, stacks: stacks))
        case .rock, .beam:
            return part.mesh
        }
    }

    /// The code of a vertex from its uv.x: Int((uvx · 8).rounded()) clamped to 0 … 7; a non-finite uv.x gives 0.
    /// The shared decode `VertexCode.code(uvx:scale:)` at scale 8 (R03-G06-05).
    ///
    /// Range: 0 stone, 1 … 6 glass of tray kind code − 1, 7 tip (``SpirePartClass/init(code:)``). Cost: O(1).
    /// Deterministic.
    public static func code(uvx: Double) -> Int {
        VertexCode.code(uvx: uvx, scale: scale)
    }

    /// The drawable mesh of one part (the rule of ``codedParts(_:level:)`` for a single part, so that a drawing can
    /// recode only the parts whose mesh changed): plinth, fixed and tray parts disc-coded
    /// (``coded(_:level:stacks:)``), a beam part flagged with its line length and `sides` tube sides, a rock unchanged.
    ///
    /// - Throws: `.codes(part:)` for a beam index outside `level.beams` or a part that cannot be coded.
    /// Range: `sides` the tube sides of the part's detail row. Cost: O(part vertices · heights). Deterministic.
    public static func codedMesh(_ part: SpireScenePart, level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                                 sides: Int) throws(SpireLookError) -> Mesh {
        switch part.kind {
        case .beam:
            guard part.index >= 0, part.index < level.beams.count else {
                throw .codes(part: "\(part.kind.rawValue) \(part.index)")
            }
            return try SpireBeamShading.coded(part, cells: SpireBeamShading.cells(level, beam: part.index),
                                              sides: sides)
        case .rock:
            return part.mesh
        case .plinth, .fixed, .tray:
            return try coded(part, level: level, stacks: stacks)
        }
    }

    /// Every part of `snapshot` ready to draw: plinth, fixed and tray parts disc-coded (``coded(_:level:stacks:)``),
    /// beam parts flagged (``SpireBeamShading/coded(_:cells:sides:)`` with the line length of the beam and the tube
    /// sides of the snapshot's detail row), rocks unchanged.
    ///
    /// A part that cannot be coded keeps its mesh with uv.x = 0 on every vertex (stone, or the beam tube) and its
    /// "<kind> <index>" is appended to `failures`; every other part is unaffected.
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(Σ part vertices · heights). Deterministic.
    public static func codedParts(_ snapshot: SpireSceneSnapshot,
                                  level: ColorAlchemySpiresLevel) -> (parts: [SpireScenePart], failures: [String]) {
        let row: Int = min(max(snapshot.detailTier, 0), SpireSceneDetail.table.count - 1)
        let sides: Int = SpireSceneDetail.table[row].tubeSides
        var parts: [SpireScenePart] = []
        var failures: [String] = []
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let mesh: Mesh
            do throws(SpireLookError) {
                mesh = try codedMesh(part, level: level, stacks: snapshot.stacks, sides: sides)
            } catch {
                mesh = flagged(part.mesh, uvx: 0)
                failures.append("\(part.kind.rawValue) \(part.index)")
            }
            parts.append(SpireScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh,
                                        hues: part.hues))
        }
        return (parts, failures)
    }

    // MARK: Rules

    /// The coded copy of a plinth or fixed mesh (base, discs of `stack` bottom first, and the tip when `tip`).
    ///
    /// Cost: O(vertices · stack). Deterministic. - Throws: `.codes(part: name)`.
    static func cell(_ mesh: Mesh, name: String, stack: [Int], tip: Bool) throws(SpireLookError) -> Mesh {
        guard mesh.uvs.count == mesh.positions.count else { throw .codes(part: name) }
        for kind in stack where kind < 0 || kind > 5 {
            throw .codes(part: name)
        }
        let half: Double = ColorAlchemySpiresSceneCompiler.discDepth / 2
        let baseTop: Double = ColorAlchemySpiresSceneCompiler.baseDepth
        let top: Double = stack.isEmpty ? baseTop : ColorAlchemySpiresSceneCompiler.slotCentre(stack.count - 1) + half
        let tipHeight: Double = ColorAlchemySpiresSceneCompiler.tipProfile.map(\.y).max() ?? 0
        let tipTop: Double = top + ColorAlchemySpiresSceneCompiler.tipGap + tipHeight + tolerance
        var result: Mesh = mesh
        for index in 0..<result.positions.count {
            let y: Double = result.positions[index].y
            var code: Int? = nil
            for slot in 0..<stack.count
            where abs(y - ColorAlchemySpiresSceneCompiler.slotCentre(slot)) <= half + tolerance {
                code = stack[slot] + 1
                break
            }
            if code == nil, y >= -tolerance, y <= baseTop + tolerance {
                code = 0
            }
            if code == nil, tip, y > top + tipClearance, y <= tipTop {
                code = 7
            }
            guard let code else { throw .codes(part: name) }
            result.uvs[index].x = VertexCode.value(code: code, scale: scale)
        }
        return result
    }

    /// The coded copy of the tray mesh: per vertex the nearest slot's pad (0) or disc of that kind (kind + 1).
    ///
    /// Cost: O(vertices). Deterministic. - Throws: `.codes(part: name)`.
    static func tray(_ mesh: Mesh, name: String, kinds: Int, left: [Int]) throws(SpireLookError) -> Mesh {
        guard mesh.uvs.count == mesh.positions.count, kinds >= 1, kinds <= 6, left.count == kinds else {
            throw .codes(part: name)
        }
        let spacing: Double = ColorAlchemySpiresSceneCompiler.traySpacing
        let padTop: Double = ColorAlchemySpiresSceneCompiler.padDepth
        let discBottom: Double = ColorAlchemySpiresSceneCompiler.trayDiscBase
            - ColorAlchemySpiresSceneCompiler.trayDiscDepth / 2
        let discTop: Double = ColorAlchemySpiresSceneCompiler.trayDiscBase
            + ColorAlchemySpiresSceneCompiler.trayDiscDepth / 2
        let step: Double = ColorAlchemySpiresSceneCompiler.trayDiscStep
        let offset: Double = Double(kinds - 1) / 2
        var result: Mesh = mesh
        for index in 0..<result.positions.count {
            let position: Vec3 = result.positions[index]
            guard position.x.isFinite, position.y.isFinite else { throw .codes(part: name) }
            let slot: Int = min(max(Int((position.x / spacing + offset).rounded()), 0), kinds - 1)
            let y: Double = position.y
            let code: Int
            if y >= -tolerance, y <= padTop + tolerance {
                code = 0
            } else if left[slot] >= 1, y >= discBottom - tolerance,
                      y <= discTop + step * Double(left[slot] - 1) + tolerance {
                code = slot + 1
            } else {
                throw .codes(part: name)
            }
            result.uvs[index].x = VertexCode.value(code: code, scale: scale)
        }
        return result
    }

    /// A copy of `mesh` with uv.x = `uvx` everywhere; a uv array shorter than the positions is padded with (uvx, 0).
    ///
    /// Cost: O(vertices). Deterministic.
    static func flagged(_ mesh: Mesh, uvx: Double) -> Mesh {
        var result: Mesh = mesh
        for index in 0..<result.positions.count {
            if index < result.uvs.count {
                result.uvs[index].x = uvx
            } else {
                result.uvs.append(Vec2(uvx, 0))
            }
        }
        return result
    }
}

/// The part flags and segments of beam meshes (see the file header for the layout).
///
/// Range: beam parts of a snapshot. Cost: O(vertices) per beam. Deterministic.
public enum SpireBeamShading {
    /// The tolerance of the segment boundaries in units of the cell spacing: 1e-4 (the same in GLSL).
    static let segmentTolerance: Double = 1e-4

    /// The segment of arc-length fraction `arc` on a beam of `cells` cells (research D5): 0 when arc · (n + 0.5) <
    /// 0.75 − 1e-4, else min(n, ⌊arc · (n + 0.5) − 0.75 + 1e-4⌋ + 1). Segment j is drawn in the beam's hue j
    /// (`SpireBeamUniform.hues[j]`: the source for 0, the hue after cell j otherwise).
    ///
    /// Range: 0 … n; a non-finite arc counts as 0; `cells` below 1 gives 0. Cost: O(1). Deterministic.
    public static func segment(arc: Double, cells: Int) -> Int {
        guard cells >= 1 else { return 0 }
        let s: Double = arc.isFinite ? arc : 0
        let x: Double = s * (Double(cells) + 0.5)
        guard x >= 0.75 - segmentTolerance else { return 0 }
        let steps: Double = (x - 0.75 + segmentTolerance).rounded(.down)
        guard steps < Double(cells) else { return cells }
        return min(cells, Int(steps) + 1)
    }

    /// A copy of beam part `part` with the part flags written (see the file header): rings keep uv.y with uv.x 0, the
    /// first cap fan (0, 0), the second (0, 1), the emitter sphere (0.5, 0) and the receiver sphere (1, 1); positions,
    /// normals and indices are kept. The fans' uv.y is the shared `VertexCode.cappedTube` (R03-G06-05).
    ///
    /// - Parameters:
    ///   - part: A beam part of a snapshot.
    ///   - cells: n, the cells of the beam's line (2 … 6 for a level; at least 1).
    ///   - sides: The tube sides of the snapshot's detail row (`SpireSceneDetail.table[detailTier].tubeSides`).
    /// - Throws: `.codes(part: "<kind> <index>")` for a part that is not a beam, cells or sides below 1, a uv count
    ///   other than the vertex count, a vertex count that is not (n + 4) · (sides + 1) plus an even, non-zero
    ///   remainder, or sides outside `VertexCode.cappedTube`'s 3 … 256 (every `Mesh.tube` has 3 … 256).
    /// - Complexity: O(vertices). Deterministic.
    public static func coded(_ part: SpireScenePart, cells: Int, sides: Int) throws(SpireLookError) -> Mesh {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        guard part.kind == .beam, cells >= 1, sides >= 1 else { throw .codes(part: name) }
        let mesh: Mesh = part.mesh
        let width: Int = sides + 1
        let (_, ringOverflow) = (cells + 2).multipliedReportingOverflow(by: width)
        let (tube, tubeOverflow) = (cells + 4).multipliedReportingOverflow(by: width)
        let count: Int = mesh.positions.count
        guard !ringOverflow, !tubeOverflow, mesh.uvs.count == count, count > tube else { throw .codes(part: name) }
        let remainder: Int = count - tube
        guard remainder % 2 == 0 else { throw .codes(part: name) }
        let sphere: Int = remainder / 2
        var result: Mesh
        do throws(VertexCodeError) {
            result = try VertexCode.cappedTube(mesh, start: 0, points: cells + 2, sides: sides)
        } catch {
            throw .codes(part: name)
        }
        for index in 0..<count {
            if index < tube {
                result.uvs[index].x = 0
            } else if index < tube + sphere {
                result.uvs[index] = Vec2(0.5, 0)
            } else {
                result.uvs[index] = Vec2(1, 1)
            }
        }
        return result
    }

    /// The cells of beam `beam`'s line: the columns for a row beam, the rows for a column beam (the field's line).
    ///
    /// Range: `beam` an index of `level.beams` (a precondition). Cost: O(line). Deterministic.
    static func cells(_ level: ColorAlchemySpiresLevel, beam: Int) -> Int {
        let light: SpireBeam = level.beams[beam]
        return light.axis == .row ? level.grid.rowCells(light.index).count : level.grid.columnCells(light.index).count
    }
}

/// The uniforms of one beam (research D6): its segment hues, target, cell count and state.
///
/// Range: `hues` exactly 7 values 0 … 11 (the source, then the hue after each cell, padded with the last); `target`
/// 0 … 11; `cells` 2 … 6 for a level. Cost: O(1). Deterministic.
public struct SpireBeamUniform: Sendable, Equatable {
    /// The number of hue entries of every beam: 7 (the source and at most 6 cells).
    public static let hueCount: Int = 7

    /// The segment hues (`HueStep.rawValue`): the source, then `ColorAlchemySpiresField.trace` in travel order,
    /// padded with the last to 7.
    public let hues: [Int]
    /// The hue the beam's receiver needs (`SpireBeam.target.rawValue`).
    public let target: Int
    /// n, the cells of the beam's line (the trace's count).
    public let cells: Int
    /// True when the beam arrives in its target hue (`ColorAlchemySpiresField.beamHolds`).
    public let held: Bool

    /// A beam's uniforms; values are not checked (``SpireBeamUniforms/init(level:stacks:)`` builds them).
    /// Cost: O(1).
    init(hues: [Int], target: Int, cells: Int, held: Bool) {
        self.hues = hues
        self.target = target
        self.cells = cells
        self.held = held
    }
}

/// The uniforms of every beam of a level at a stacking (research D6), and the disc turns of the tray kinds.
///
/// Range: `beams` one entry per level beam, in level order. Cost: computed once per stacks change, O(beams · line).
/// Deterministic: the field's verdicts only.
public struct SpireBeamUniforms: Sendable, Equatable {
    /// The number of tray kind slots of ``turns(_:)``: 6.
    public static let kindSlots: Int = 6

    /// Per beam in level order, its uniforms.
    public let beams: [SpireBeamUniform]

    /// The uniforms of `level` at `stacks`: per beam hues = [source] + `trace` raw values padded with the last to 7
    /// (cut to 7), target, cells = the trace's count and held = `beamHolds`.
    ///
    /// Range: any stacks (the field reads only what it can). Cost: O(beams · line). Deterministic.
    public init(level: ColorAlchemySpiresLevel, stacks: SpireStacks) {
        var beams: [SpireBeamUniform] = []
        beams.reserveCapacity(level.beams.count)
        for index in 0..<level.beams.count {
            let trace: [HueStep] = ColorAlchemySpiresField.trace(level, stacks: stacks, beam: index)
            var hues: [Int] = [level.beams[index].source.rawValue]
            for hue in trace {
                hues.append(hue.rawValue)
            }
            let last: Int = hues[hues.count - 1]
            while hues.count < SpireBeamUniform.hueCount {
                hues.append(last)
            }
            if hues.count > SpireBeamUniform.hueCount {
                hues = Array(hues.prefix(SpireBeamUniform.hueCount))
            }
            beams.append(SpireBeamUniform(hues: hues, target: level.beams[index].target.rawValue, cells: trace.count,
                                          held: ColorAlchemySpiresField.beamHolds(level, beam: index,
                                                                                  stacks: stacks)))
        }
        self.beams = beams
    }

    /// True when every beam holds (at every curriculum target the judge is solved, so all do). Cost: O(beams).
    /// Deterministic.
    public var allHeld: Bool {
        beams.allSatisfy { (beam: SpireBeamUniform) -> Bool in beam.held }
    }

    /// The hue turn of each tray kind slot 0 … 5: tray kind k's transfer mod 12 (0 … 11), 0 for a kind the level does
    /// not have; the glass of disc code k + 1 is tinted with hue turns[k].
    ///
    /// Range: exactly 6 values 0 … 11. Cost: O(1). Deterministic.
    public static func turns(_ level: ColorAlchemySpiresLevel) -> [Int] {
        var result: [Int] = Array(repeating: 0, count: kindSlots)
        for kind in 0..<min(level.tray.count, kindSlots) {
            let transfer: Int = level.tray[kind].transfer
            result[kind] = ((transfer % 12) + 12) % 12
        }
        return result
    }
}
