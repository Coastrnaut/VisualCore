// ArchipelagoInterference — feature R03-G04-05 T-R03G0405-015, 017 (agent C) (FR-R03G0405-003, 004, 010; data-model.md
// §ArchipelagoInterference, §ArchipelagoMembraneStates; research D5, D6, D7; spec clarifications 1, 2; contract
// specs/r03-g04-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of the field: the
// exact interference lift of every walkway sample, the level's lift scale, the membrane and island meshes with the
// shading flags written into uv.x, and the held or ghost state of every membrane. Pure CPU integer truth from
// `HarmonicArchipelagoField`; drawing never feeds back into the rules.
//
// Lift (research D5, clarification 1): for sample k (0 … M) of bridge P → Q at the setting and tick, lift_k =
// samples[k].z − roundedQuotient(p.z · (M − k) + q.z · k, M) in grid units, exactly the field's chord rounding
// (`GridPoint.roundedQuotient`), so it is 0 at both anchors. Scale (clarification 2): the largest |lift| over every
// bridge and the ticks 0 … 6 at the setting, at least 4,096 grid units (0.25 world units). Value: lift ÷ scale clamped
// to −1 … 1.
//
// Membrane mesh (R03-G04-04 `Mesh.strip` with caps, verified from `MeshShapes+Strip.swift`): for m = M + 1 rings and
// n sides, body ring i holds the n + 1 vertices i · (n + 1) … i · (n + 1) + n (the seam duplicated); then the start
// cap's centre and its n ring vertices (m · (n + 1) …), then the end cap's centre and its n ring vertices
// ((m + 1) · (n + 1) …), so (m + 2) · (n + 1) vertices in all. The coloured copy writes uv.x = (value + 1) ÷ 2 of the
// vertex's ring (body: index ÷ (n + 1); start cap: ring 0; end cap: ring M) and keeps uv.y, positions, normals and
// indices. Any other vertex or uv count is refused (`.interference(bridge:)`).
//
// Island mesh (research D6): the merged rock and crown; uv.x = 1 for every vertex whose world y lies above the
// anchor's world y + 0.02 (the crown's lower face is 0.04 above the rock's top pole, which is the anchor), else 0.
//
// Membrane states (research D7): held[b] = `bridgeHolds(b)` ∧ `clearanceHolds` of every pair containing b; each pair is
// judged once. Nothing here reads time, randomness, GPU state or UIKit.
import Foundation
import HarmonicArchipelagoCore
import VisualCoreMath
import VisualCoreScenes

/// The interference values of the membranes and the shading flags of the island and membrane meshes (see the file
/// header for the formulas).
///
/// Range: a checked level, a setting (reduced by the field as `HarmonicArchipelagoField.samples` does) and ticks ≥ 0.
/// Cost: see each function. Deterministic: exact integers, then one division per value.
public enum ArchipelagoInterference {
    /// The smallest lift scale in grid units: 4,096 (0.25 world units), so a quiet level never divides by zero.
    public static let scaleFloor: Int = 4_096
    /// The height above the anchor's world y beyond which an island vertex belongs to the crown: 0.02 world units
    /// (half the 0.04 gap between the rock's top pole and the crown's lower face).
    public static let crownClearance: Double = 0.02

    /// The M + 1 exact lifts of `bridge` at `settings` and `tick` in grid units: samples[k].z minus the field's
    /// rounded chord z of sample k.
    ///
    /// Range: `bridge` an index of `level.bridges` (a precondition of the field), `tick` ≥ 0; the first and last lift
    /// are 0. Cost: one `HarmonicArchipelagoField.samples` call (M + 1 samples). Deterministic: exact integers.
    public static func lifts(_ level: HarmonicArchipelagoLevel, bridge: Int, settings: ArchipelagoSettings,
                             tick: Int) -> [Int] {
        let shape: ArchipelagoBridge = level.bridges[bridge]
        let m: Int = shape.segments
        let p: GridPoint = level.islands[shape.from].anchor
        let q: GridPoint = level.islands[shape.to].anchor
        let samples: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: bridge, settings: settings,
                                                                    tick: tick)
        var result: [Int] = []
        result.reserveCapacity(samples.count)
        for (k, sample) in samples.enumerated() {
            let chord: Int64 = GridPoint.roundedQuotient(Int64(p.z * (m - k) + q.z * k), Int64(m))
            result.append(sample.z - Int(chord))
        }
        return result
    }

    /// The lifts of every bridge at every membrane tick 0 … 6: `[tick][bridge][sample]`.
    ///
    /// Cost: 7 · bridges `samples` calls. Deterministic.
    static func allLifts(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> [[[Int]]] {
        (0..<HarmonicArchipelagoLevel.hold).map { (tick: Int) -> [[Int]] in
            level.bridges.indices.map { (bridge: Int) -> [Int] in
                lifts(level, bridge: bridge, settings: settings, tick: tick)
            }
        }
    }

    /// The largest |lift| of `lifts` over every tick, bridge and sample (`[tick][bridge][sample]`), at least
    /// `scaleFloor`.
    ///
    /// Cost: O(values). Deterministic.
    static func scale(of lifts: [[[Int]]]) -> Int {
        var largest: Int = scaleFloor
        for tick in lifts {
            for bridge in tick {
                for lift in bridge where lift.magnitude > largest.magnitude {
                    largest = Int(lift.magnitude)
                }
            }
        }
        return largest
    }

    /// The level's lift scale at `settings` in grid units (clarification 2): the largest |lift| over every bridge and
    /// the ticks 0 … 6, at least 4,096.
    ///
    /// Range: ≥ 4,096. Cost: 7 · bridges `samples` calls (at most 7 · 8 · 33 samples); compute it once per setting.
    /// Deterministic: exact integers.
    public static func scale(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> Int {
        scale(of: allLifts(level, settings: settings))
    }

    /// The interference values of `bridge` at `settings` and `tick`: each lift ÷ `scale`, clamped to −1 … 1.
    ///
    /// Range: M + 1 values in −1 … 1, the first and last 0; a `scale` below 1 counts as 1. Cost: one `lifts` call.
    /// Deterministic.
    public static func values(_ level: HarmonicArchipelagoLevel, bridge: Int, settings: ArchipelagoSettings, tick: Int,
                              scale: Int) -> [Double] {
        values(lifts: lifts(level, bridge: bridge, settings: settings, tick: tick), scale: scale)
    }

    /// The values of precomputed `lifts`: each ÷ max(`scale`, 1), clamped to −1 … 1.
    ///
    /// Cost: O(lifts). Deterministic.
    static func values(lifts: [Int], scale: Int) -> [Double] {
        let divisor: Double = Double(max(scale, 1))
        return lifts.map { (lift: Int) -> Double in min(max(Double(lift) / divisor, -1), 1) }
    }

    /// A copy of membrane part `part` with uv.x = (value + 1) ÷ 2 of each vertex's ring (see the file header).
    ///
    /// - Parameters:
    ///   - part: A membrane part of a snapshot (its index is the bridge).
    ///   - values: The bridge's M + 1 interference values (non-finite counts as 0; clamped to −1 … 1).
    ///   - sides: The strip sides of the snapshot's detail row (`ArchipelagoSceneDetail.table[detailTier]
    ///     .stripSides`).
    /// - Throws: `.interference(bridge: part.index)` for a part that is not a membrane, fewer than 2 values, sides
    ///   below 1, or a vertex or uv count other than (M + 3) · (sides + 1).
    /// - Complexity: O(vertices). Deterministic.
    public static func membrane(_ part: ArchipelagoScenePart, values: [Double],
                                sides: Int) throws(ArchipelagoLookError) -> Mesh {
        guard part.kind == .membrane else { throw .interference(bridge: part.index) }
        return try membrane(part.mesh, bridge: part.index, values: values, sides: sides)
    }

    /// A copy of membrane mesh `mesh` of bridge `bridge` with uv.x = (value + 1) ÷ 2 of each vertex's ring (see the
    /// file header); uv.y, positions, normals and indices are kept.
    ///
    /// - Throws: `.interference(bridge:)` for fewer than 2 values, sides below 1, or a vertex or uv count other than
    ///   (values.count + 2) · (sides + 1).
    /// - Complexity: O(vertices). Deterministic.
    public static func membrane(_ mesh: Mesh, bridge: Int, values: [Double],
                                sides: Int) throws(ArchipelagoLookError) -> Mesh {
        let rings: Int = values.count
        guard rings >= 2, sides >= 1 else { throw .interference(bridge: bridge) }
        let width: Int = sides + 1
        let (body, overflow) = rings.multipliedReportingOverflow(by: width)
        guard !overflow, mesh.positions.count == body + 2 * width, mesh.uvs.count == mesh.positions.count else {
            throw .interference(bridge: bridge)
        }
        let flags: [Double] = values.map { (value: Double) -> Double in
            let v: Double = value.isFinite ? min(max(value, -1), 1) : 0
            return (v + 1) / 2
        }
        var result: Mesh = mesh
        for index in 0..<result.uvs.count {
            let ring: Int
            if index < body {
                ring = index / width
            } else if index < body + width {
                ring = 0
            } else {
                ring = rings - 1
            }
            result.uvs[index].x = flags[ring]
        }
        return result
    }

    /// A copy of island mesh `mesh` with uv.x = 1 for every vertex whose y lies above `anchor.y` + 0.02 (the crown)
    /// and 0 otherwise (the rock); uv.y, positions, normals and indices are kept.
    ///
    /// Range: any mesh (a uv array shorter than the positions is padded with (flag, 0)); `anchor` the island anchor in
    /// world coordinates (`HarmonicArchipelagoSceneCompiler.world`). Cost: O(vertices). Deterministic.
    public static func island(_ mesh: Mesh, anchor: Vec3) -> Mesh {
        var result: Mesh = mesh
        let limit: Double = anchor.y + crownClearance
        for index in 0..<result.positions.count {
            let flag: Double = result.positions[index].y > limit ? 1 : 0
            if index < result.uvs.count {
                result.uvs[index].x = flag
            } else {
                result.uvs.append(Vec2(flag, 0))
            }
        }
        return result
    }

    /// A copy of the scene's every part with the shading flags written (see
    /// ``colored(_:level:scale:)``), its lift scale computed from the snapshot's setting.
    ///
    /// Range: `snapshot` compiled from `level`. Cost: 7 · bridges `samples` calls for the scale (the snapshot tick's
    /// lifts are taken from them) plus O(island and membrane vertices). Deterministic.
    public static func colored(_ snapshot: ArchipelagoSceneSnapshot,
                               level: HarmonicArchipelagoLevel) -> ArchipelagoColoredScene {
        let all: [[[Int]]] = allLifts(level, settings: snapshot.settings)
        let tick: Int = min(max(snapshot.tick, 0), all.count - 1)
        return colored(snapshot, level: level, scale: scale(of: all), lifts: all[tick])
    }

    /// A copy of the scene's every part with the shading flags written, with a lift scale computed once per setting
    /// (``scale(_:settings:)``): island parts through ``island(_:anchor:)`` at their anchor, membrane parts through
    /// ``membrane(_:values:sides:)`` with the values at the snapshot's tick, stone and storm parts unchanged.
    ///
    /// A membrane that cannot be coloured (a wrong mesh, or a bridge the level does not have) keeps its mesh with
    /// uv.x = 0.5 everywhere (interference 0) and records its reason; every other part is unaffected.
    ///
    /// Range: `snapshot` compiled from `level`; `scale` ≥ 1. Cost: bridges `samples` calls plus O(island and membrane
    /// vertices). Deterministic.
    public static func colored(_ snapshot: ArchipelagoSceneSnapshot, level: HarmonicArchipelagoLevel,
                               scale: Int) -> ArchipelagoColoredScene {
        let lifts: [[Int]] = level.bridges.indices.map { (bridge: Int) -> [Int] in
            self.lifts(level, bridge: bridge, settings: snapshot.settings, tick: max(snapshot.tick, 0))
        }
        return colored(snapshot, level: level, scale: scale, lifts: lifts)
    }

    /// The colouring of ``colored(_:level:scale:)`` from the snapshot tick's lifts per bridge.
    ///
    /// Cost: O(island and membrane vertices + bridges · samples). Deterministic.
    static func colored(_ snapshot: ArchipelagoSceneSnapshot, level: HarmonicArchipelagoLevel, scale: Int,
                        lifts: [[Int]]) -> ArchipelagoColoredScene {
        let detail: Int = min(max(snapshot.detailTier, 0), ArchipelagoSceneDetail.table.count - 1)
        let sides: Int = ArchipelagoSceneDetail.table[detail].stripSides
        let values: [[Double]] = lifts.map { (row: [Int]) -> [Double] in self.values(lifts: row, scale: scale) }
        var reasons: [String?] = Array(repeating: nil, count: level.bridges.count)
        var parts: [ArchipelagoScenePart] = []
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            switch part.kind {
            case .island:
                guard part.index >= 0, part.index < level.islands.count else {
                    parts.append(part)
                    continue
                }
                let anchor: Vec3 = HarmonicArchipelagoSceneCompiler.world(level.islands[part.index].anchor)
                parts.append(ArchipelagoScenePart(kind: part.kind, index: part.index, role: part.role,
                                                  mesh: island(part.mesh, anchor: anchor)))
            case .membrane:
                let mesh: Mesh
                if part.index >= 0, part.index < values.count {
                    do throws(ArchipelagoLookError) {
                        mesh = try membrane(part, values: values[part.index], sides: sides)
                    } catch {
                        mesh = neutral(part.mesh)
                        reasons[part.index] = "membrane \(part.index): \(part.mesh.positions.count) vertices, "
                            + "expected \((values[part.index].count + 2) * (sides + 1)) "
                            + "(\(values[part.index].count) rings of \(sides + 1)) [\(error.reasonCode)]"
                    }
                } else {
                    mesh = neutral(part.mesh)
                }
                parts.append(ArchipelagoScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh))
            case .stones, .storm:
                parts.append(part)
            }
        }
        return ArchipelagoColoredScene(tick: snapshot.tick, detailTier: snapshot.detailTier, scale: max(scale, 1),
                                       parts: parts, values: values, reasons: reasons)
    }

    /// A copy of `mesh` with uv.x = 0.5 everywhere (interference value 0); a uv array shorter than the positions is
    /// padded with (0.5, 0).
    ///
    /// Cost: O(vertices). Deterministic.
    static func neutral(_ mesh: Mesh) -> Mesh {
        var result: Mesh = mesh
        for index in 0..<result.positions.count {
            if index < result.uvs.count {
                result.uvs[index].x = 0.5
            } else {
                result.uvs.append(Vec2(0.5, 0))
            }
        }
        return result
    }
}

/// A scene snapshot's parts with the shading flags written into uv.x (``ArchipelagoInterference/colored(_:level:)``).
///
/// Range: `parts` in the snapshot's order and count; `values` and `reasons` one entry per bridge of the level.
/// Cost: holding it costs the copied meshes. Deterministic: equal inputs give equal values.
public struct ArchipelagoColoredScene: Sendable, Equatable {
    /// The snapshot's membrane tick, 0 … 6.
    public let tick: Int
    /// The snapshot's detail row (its strip sides gave the membrane ring width).
    public let detailTier: Int
    /// The lift scale in grid units, ≥ 4,096 when computed by ``ArchipelagoInterference/scale(_:settings:)``.
    public let scale: Int
    /// The parts: islands with the crown flag, membranes with (value + 1) ÷ 2 (or 0.5 when refused), stone and storm
    /// parts unchanged.
    public let parts: [ArchipelagoScenePart]
    /// The interference values per bridge at the tick, M + 1 each, in −1 … 1.
    public let values: [[Double]]
    /// Per bridge, why its membrane could not be coloured, or nil.
    public let reasons: [String?]

    /// The first membrane refusal in bridge order, or nil when every membrane was coloured. Cost: O(bridges).
    /// Deterministic.
    public var firstReason: String? {
        for reason in reasons {
            if let reason { return reason }
        }
        return nil
    }

    /// The membrane refusals keyed by bridge index (empty when every membrane was coloured). Cost: O(bridges).
    /// Deterministic.
    public var membraneFailures: [Int: String] {
        var result: [Int: String] = [:]
        for (bridge, reason) in reasons.enumerated() {
            if let reason { result[bridge] = reason }
        }
        return result
    }
}

/// Held or ghost per membrane at a setting (research D7): a membrane is held when its bridge constraint and every
/// clearance constraint it takes part in hold over the ticks 0 … 6.
///
/// Range: `held` has one entry per bridge in level order. Cost: computed once per setting, O(bridges + pairs) field
/// verdicts (at most 8 bridge and 28 pair verdicts of 7 ticks each). Deterministic: the field's verdicts only.
public struct ArchipelagoMembraneStates: Sendable, Equatable {
    /// Per bridge in level order, true when held.
    public let held: [Bool]

    /// The states of `level` at `settings`: held[b] = `bridgeHolds(b)` ∧ `clearanceHolds(min(b, c), max(b, c))` for
    /// every other bridge c (a level with one bridge needs no pair; clearance 0 never makes a bridge unheld).
    ///
    /// Cost: bridges + bridges · (bridges − 1) ÷ 2 field verdicts. Deterministic.
    public init(level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) {
        let count: Int = level.bridges.count
        var held: [Bool] = (0..<count).map { (bridge: Int) -> Bool in
            HarmonicArchipelagoField.bridgeHolds(level, bridge: bridge, settings: settings)
        }
        if count > 1 {
            for first in 0..<(count - 1) {
                for second in (first + 1)..<count
                where !HarmonicArchipelagoField.clearanceHolds(level, first: first, second: second,
                                                               settings: settings) {
                    held[first] = false
                    held[second] = false
                }
            }
        }
        self.held = held
    }

    /// True when every membrane is held (at every curriculum target the judge is solved, so all are). Cost:
    /// O(bridges). Deterministic.
    public var allHeld: Bool {
        held.allSatisfy { (value: Bool) -> Bool in value }
    }
}
