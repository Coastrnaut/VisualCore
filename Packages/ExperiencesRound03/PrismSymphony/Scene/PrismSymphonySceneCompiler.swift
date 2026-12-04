// PrismSymphonySceneCompiler — feature R03-G03-04 T-R03G0304-007, 009, 011, 013 (agent C) (FR-R03G0304-001 … 010,
// 012; SC-R03G0304-001 … 005; clarifications 1 … 3; second pass Q1 … Q3, Q5; research D1 … D5; plan §Analysis
// amendments; contract specs/r03-g03-04-procedural-geometry-scene-compiler/contracts/scene.md). The pure scene
// compiler of Prism Symphony and its per-level cache.
//
// Validation order: tier (0 … 3, `.tier`), then the prism setting (one index per prism, then each index in
// 0 … allowed.count − 1, `.settings`); the first bad value throws, so the picture never depends on a reduction the
// play state would not make.
//
// Parts (research D2), each one closed world-space mesh drawn with the identity model matrix, on the layout of
// `PrismSceneLayout` (research D1):
// - voice v (A, B, C; role voiceA … voiceC): a `CatmullRomSpline(closed: false)` through the control points start,
//   wave, prism centre, wave, …, end (a wave point at the midpoint of each two consecutive points, z = +0.3 on an even
//   span and −0.3 on an odd one), sampled per segment s at `position(segment: s, t: q ÷ samples)`, q = 0 … samples − 1,
//   then its last control point; the prism centres are the control points of even index, so each is a tube centre point
//   (within 1e-9); `Mesh.tube` of radius 0.06, the row's voice sides, capped;
// - prism p (role prism): per voice occurrence the keyed n-gon (n = max(3, allowed count)), vertices at angle 2π (m +
//   i) ÷ n (i the setting's index), radius 0.36 for the key vertex m = 0 and 0.28 for the others, extruded by
//   `Mesh.extrusion` with depth 0.3 and caps, every position and normal (a, b, c) mapped to (c, a, b) (a proper
//   rotation, so the extrusion runs along x and winding and outward normals survive exactly), then translated to the
//   occurrence centre; then for each two consecutive occurrences (A–B, B–C, or the one pair) a capped two-point tube of
//   radius 0.03 (thin sides) from 0.1 past the first centre to 0.1 before the second (implement amendment I3: tubes of
//   one part must not touch, since validation welds equal positions); all merged with `Mesh.merged` (occurrences by
//   voice, then the bridges);
// - ring j (role ring): a closed tube through (X_j, 1.4 cos θ, 1.4 sin θ), θ = 2πk ÷ ringSegments, radius 0.05, ring
//   sides;
// - links (index 0, role link): per listed neighbour pair in stored order a capped tube of radius 0.025 (thin sides)
//   between the two positions' segment midpoints, inset 0.06 at both ends, an A–C link through its middle point
//   lifted to z + 0.2 with each end inset along its own segment (amendment I3), merged; no part when the level lists no pair.
// Each part's mesh is validated once, with closure required, when it is built (`.mesh(part: "<kind> <index>",
// reason:)` on a problem); cached parts are never validated again.
//
// Budget (research D3): `BatchPlanner.plan` with one opaque identity-model `DrawItem` per part (the plan of opaque
// items does not depend on the view, so the identity view is used) against the requested tier's "Chromatic logic"
// budget; while the plan exceeds it, the next detail row is used; past row 3 the scene is refused with
// `.budget(tier:vertices:)`. Bounds (second pass Q3): the midpoint of the axis-aligned box of every part position
// and the largest distance from it. Digest (research D4): `StableHash.sha256Hex` of "ps-scene 1\n<tier>
// <detailTier>\n" and one line "<kind> <index> <mesh digest>\n" per part, computed when read. Cache (research D5):
// the layout once per level; voices, rings and links once per detail row; each prism part per (row, prism, setting
// index). `compile` runs a fresh cache and every part comes from the same builders, so a cache snapshot equals
// `compile` bit for bit.
import Foundation
import PrismSymphonyCore
import VisualCoreMath
import VisualCoreScenes

/// The pure scene compiler of Prism Symphony (see the file header for the rules).
///
/// Deterministic: no time, randomness, GPU state or UIKit; equal inputs give bit-equal snapshots on every platform.
public enum PrismSymphonySceneCompiler {
    /// The family whose Round 3 budgets bound every scene.
    static let family: RenderFamily = .chromaticLogic
    /// The z lift of a voice's wave points, world units (+ on even spans, − on odd spans).
    static let waveLift: Double = 0.3
    /// The voice tube radius, world units.
    static let voiceRadius: Double = 0.06
    /// The circumradius of a prism's n-gon, world units.
    static let prismRadius: Double = 0.28
    /// The radius of a prism outline's key vertex (m = 0), world units: it marks the turn, since a regular n-gon
    /// turned by 2πi ÷ n would map onto itself (implement amendment, keyed outline).
    static let prismKeyRadius: Double = 0.36
    /// The depth of a prism's extrusion (along x after the axis map), world units.
    static let prismDepth: Double = 0.3
    /// The radius of a bridge tube between two occurrences of a shared prism, world units.
    static let bridgeRadius: Double = 0.03
    /// The radius of a chord ring around the lanes, world units.
    static let ringRadius: Double = 1.4
    /// The tube radius of a chord ring, world units.
    static let ringTubeRadius: Double = 0.05
    /// The radius of a neighbour link tube, world units.
    static let linkRadius: Double = 0.025
    /// How far a bridge stops short of each occurrence centre, world units (amendment I3).
    static let bridgeInset: Double = 0.1
    /// How far a link stops short of each segment midpoint, world units: the voice tube radius (amendment I3).
    static let linkInset: Double = 0.06
    /// The z lift of the middle point of a link between lanes two apart (A–C), world units, so it never runs along an
    /// A–B or B–C link through the middle lane (amendment I3).
    static let linkLift: Double = 0.2
    /// The colour roles of voices A, B and C.
    static let voiceRoles: [PrismColorRole] = [.voiceA, .voiceB, .voiceC]
    /// The segment from `a` to `b` shortened by `inset` at both ends, so tubes that share an end point in one merged
    /// part do not weld into non-manifold edges (amendment I3).
    ///
    /// Range: |b − a| > 2 · inset (every caller joins different lanes, at least 1 apart). Cost: O(1). Deterministic.
    static func inset(_ a: Vec3, _ b: Vec3, by inset: Double) -> [Vec3] {
        let direction: Vec3 = (b - a) / (b - a).length
        return [a + direction * inset, b - direction * inset]
    }

    /// The scene of `level` at prism `settings` and quality `tier`.
    ///
    /// Range: `tier` 0 … 3, then one index per prism each within its `allowed` (validated in that order).
    /// Deterministic. Cost: O(voices · path length · samples · voice sides + junctions · ring segments · ring sides +
    /// prisms · (n + bridges · thin sides) + links · thin sides) per detail row tried (at most 4), plus one
    /// validation pass per mesh.
    /// - Throws: `.tier` or `.settings` for refused inputs; `.mesh` for a part that fails to build or validate;
    ///   `.budget` when even tier 3's detail exceeds the tier's budget.
    public static func compile(_ level: PrismSymphonyLevel, settings: PrismSettings,
                               tier: Int) throws(PrismSymphonySceneError) -> PrismSceneSnapshot {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        return try cache.snapshot(settings: settings, tier: tier)
    }

    /// The scene as `compile(_:settings:tier:)`, planned against an explicit `budget` instead of the tier's own (the
    /// fallback and refusal tests use small synthetic budgets).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    static func compile(_ level: PrismSymphonyLevel, settings: PrismSettings, tier: Int,
                        budget: FamilyBudget) throws(PrismSymphonySceneError) -> PrismSceneSnapshot {
        var cache: PrismSceneCache = PrismSceneCache(level: level)
        return try cache.snapshot(settings: settings, tier: tier, budget: budget)
    }

    /// The authored camera of `snapshot`: `SphereFraming.authoredCamera(centre:radius:)` of its bounding sphere
    /// (yaw 0.6, pitch 0.35, 2.2 radii, field of view π/3).
    ///
    /// Range: any snapshot. Cost: O(1). Deterministic.
    public static func camera(_ snapshot: PrismSceneSnapshot) -> OrbitCamera {
        SphereFraming.authoredCamera(centre: snapshot.boundsCentre, radius: snapshot.boundsRadius)
    }

    // MARK: Validation

    /// Checks the inputs in the order tier, setting count, each setting index.
    ///
    /// Cost: O(prisms). Deterministic. - Throws: the first refused input.
    static func validate(_ level: PrismSymphonyLevel, settings: PrismSettings,
                         tier: Int) throws(PrismSymphonySceneError) {
        guard tier >= 0, tier < PrismSceneDetail.table.count else { throw .tier(tier) }
        let indices: [Int] = settings.indices
        guard indices.count == level.prisms.count else {
            throw .settings("indices has \(indices.count) values but the level has \(level.prisms.count) prisms")
        }
        for index in 0..<indices.count
        where indices[index] < 0 || indices[index] >= level.prisms[index].allowed.count {
            throw .settings("prism index \(index) is \(indices[index]), outside 0 … "
                            + "\(level.prisms[index].allowed.count - 1)")
        }
    }

    // MARK: Parts

    /// The tube centre points of voice `voice`: the fixed samples of its wave spline (second pass Q2).
    ///
    /// Range: `voice` 0 … 2; `samples` ≥ 1. Cost: O(path length · samples). Deterministic.
    /// - Throws: `MeshError` from the spline (never for a valid level's distinct control points).
    static func voicePath(voice: Int, layout: PrismSceneLayout, samples: Int) throws(MeshError) -> [Vec3] {
        let spline: CatmullRomSpline = try CatmullRomSpline(points: layout.controlPoints(voice: voice), closed: false)
        let count: Int = max(samples, 1)
        var path: [Vec3] = []
        path.reserveCapacity(spline.segmentCount * count + 1)
        for segment in 0..<spline.segmentCount {
            for q in 0..<count {
                path.append(spline.position(segment: segment, t: Double(q) / Double(count)))
            }
        }
        path.append(spline.points[spline.points.count - 1])
        return path
    }

    /// The part of voice `voice`: the capped tube of radius 0.06 along its sampled spline.
    ///
    /// Range: `voice` 0 … 2. Cost: O(path length · samples · voice sides). Deterministic.
    /// - Throws: `.mesh(part: "voice <voice>", …)`.
    static func voicePart(voice: Int, layout: PrismSceneLayout,
                          detail: PrismSceneDetail) throws(PrismSymphonySceneError) -> PrismScenePart {
        let name: String = "\(PrismPartKind.voice.rawValue) \(voice)"
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            let path: [Vec3] = try voicePath(voice: voice, layout: layout, samples: detail.samples)
            return try Mesh.tube(path: path, radius: voiceRadius, sides: detail.voiceSides, caps: true,
                                 closed: false)
        }
        return PrismScenePart(kind: .voice, index: voice, role: voiceRoles[voice], mesh: mesh)
    }

    /// One prism polygon at the origin: the keyed `sides`-gon with vertices at 2π (m + `turn`) ÷ `sides`,
    /// radius 0.36 for the key vertex m = 0 and 0.28 for the others, extruded with depth 0.3 and caps, then every
    /// position and normal (a, b, c) mapped to (c, a, b) so the extrusion runs along x (second pass Q1).
    ///
    /// Range: `sides` ≥ 3, `turn` ≥ 0. Cost: O(sides). Deterministic. - Throws: `MeshError` from the extrusion.
    static func turnedPolygon(sides: Int, turn: Int) throws(MeshError) -> Mesh {
        var outline: [Vec2] = []
        outline.reserveCapacity(sides)
        for m in 0..<sides {
            let angle: Double = 2 * Double.pi * Double(m + turn) / Double(sides)
            let radius: Double = m == 0 ? prismKeyRadius : prismRadius
            outline.append(Vec2(radius * cos(angle), radius * sin(angle)))
        }
        var mesh: Mesh = try Mesh.extrusion(outline: outline, depth: prismDepth, caps: true)
        for k in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[k]
            mesh.positions[k] = Vec3(p.z, p.x, p.y)
            let n: Vec3 = mesh.normals[k]
            mesh.normals[k] = Vec3(n.z, n.x, n.y)
        }
        return mesh
    }

    /// The occurrence centres of prism `prism`, by voice (A, B, C), with the voice of each.
    ///
    /// Range: `prism` a level index. Cost: O(voices · path length). Deterministic.
    static func occurrences(prism: Int, level: PrismSymphonyLevel,
                            layout: PrismSceneLayout) -> [(voice: Int, centre: Vec3)] {
        var found: [(voice: Int, centre: Vec3)] = []
        for voice in 0..<level.voices.count {
            if let position = level.voices[voice].path.firstIndex(of: prism) {
                found.append((voice: voice, centre: layout.centres[voice][position]))
            }
        }
        return found
    }

    /// The part of prism `prism` at setting index `turn`: its turned polygon at every voice occurrence and an inset
    /// bridge tube between each two consecutive occurrences (by voice), merged.
    ///
    /// Range: `prism` a level index, `turn` within its allowed list. Cost: O(occurrences · n + bridges · thin sides).
    /// Deterministic. - Throws: `.mesh(part: "prism <prism>", …)`, also for a prism on no voice path.
    static func prismPart(prism: Int, turn: Int, level: PrismSymphonyLevel, layout: PrismSceneLayout,
                          detail: PrismSceneDetail) throws(PrismSymphonySceneError) -> PrismScenePart {
        let name: String = "\(PrismPartKind.prism.rawValue) \(prism)"
        let found: [(voice: Int, centre: Vec3)] = occurrences(prism: prism, level: level, layout: layout)
        guard !found.isEmpty else { throw .mesh(part: name, reason: "the prism lies on no voice path") }
        let sides: Int = max(3, level.prisms[prism].allowed.count)
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            let polygon: Mesh = try turnedPolygon(sides: sides, turn: turn)
            var pieces: [Mesh] = []
            for occurrence in found { pieces.append(polygon.translated(by: occurrence.centre)) }
            for k in 0..<(found.count - 1) {
                let path: [Vec3] = inset(found[k].centre, found[k + 1].centre, by: bridgeInset)
                pieces.append(try Mesh.tube(path: path, radius: bridgeRadius, sides: detail.thinSides, caps: true,
                                            closed: false))
            }
            return try Mesh.merged(pieces)
        }
        return PrismScenePart(kind: .prism, index: prism, role: .prism, mesh: mesh)
    }

    /// The centre line of a chord ring at column `x`: (x, 1.4 cos θ, 1.4 sin θ) at θ = 2πk ÷ `segments`.
    ///
    /// Range: `segments` ≥ 0 (no points for 0). Cost: O(segments). Deterministic.
    static func ringPath(x: Double, segments: Int) -> [Vec3] {
        let count: Int = max(segments, 0)
        var path: [Vec3] = []
        path.reserveCapacity(count)
        for k in 0..<count {
            let angle: Double = 2 * Double.pi * Double(k) / Double(count)
            path.append(Vec3(x, ringRadius * cos(angle), ringRadius * sin(angle)))
        }
        return path
    }

    /// The part of junction `index`: the closed ring tube of radius 0.05 at its column.
    ///
    /// Cost: O(ring segments · ring sides). Deterministic. - Throws: `.mesh(part: "ring <index>", …)`.
    static func ringPart(index: Int, layout: PrismSceneLayout,
                         detail: PrismSceneDetail) throws(PrismSymphonySceneError) -> PrismScenePart {
        let name: String = "\(PrismPartKind.ring.rawValue) \(index)"
        let path: [Vec3] = ringPath(x: layout.columns[index], segments: detail.ringSegments)
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            try Mesh.tube(path: path, radius: ringTubeRadius, sides: detail.ringSides, caps: false, closed: true)
        }
        return PrismScenePart(kind: .ring, index: index, role: .ring, mesh: mesh)
    }

    /// The link part: one capped tube of radius 0.025 per listed neighbour pair (stored order) between the two
    /// positions' segment midpoints, inset 0.06 at both ends, an A–C link bent through its middle lifted to z + 0.2,
    /// merged; nil when the level lists no pair.
    ///
    /// Cost: O(pairs · thin sides). Deterministic. - Throws: `.mesh(part: "links 0", …)`.
    static func linksPart(level: PrismSymphonyLevel, layout: PrismSceneLayout,
                          detail: PrismSceneDetail) throws(PrismSymphonySceneError) -> PrismScenePart? {
        guard !level.neighbours.isEmpty else { return nil }
        let name: String = "\(PrismPartKind.links.rawValue) 0"
        let mesh: Mesh = try built(name) { () throws(MeshError) -> Mesh in
            var pieces: [Mesh] = []
            for pair in level.neighbours {
                let a: Vec3 = layout.midpoint(pair.a)
                let b: Vec3 = layout.midpoint(pair.b)
                var path: [Vec3] = inset(a, b, by: linkInset)
                if abs(pair.a.voice - pair.b.voice) == 2 {
                    let middle: Vec3 = (a + b) * 0.5 + Vec3(0, 0, linkLift)
                    path = [inset(a, middle, by: linkInset)[0], middle, inset(middle, b, by: linkInset)[1]]
                }
                pieces.append(try Mesh.tube(path: path, radius: linkRadius, sides: detail.thinSides, caps: true,
                                            closed: false))
            }
            return try Mesh.merged(pieces)
        }
        return PrismScenePart(kind: .links, index: 0, role: .link, mesh: mesh)
    }

    // MARK: Meshes

    /// Builds a mesh with `make` and validates it closed.
    ///
    /// Cost: the build plus one validation pass. Deterministic.
    /// - Throws: `.mesh(part: name, reason:)` with the build error or the report's first line.
    static func built(_ name: String,
                      _ make: () throws(MeshError) -> Mesh) throws(PrismSymphonySceneError) -> Mesh {
        let mesh: Mesh
        do throws(MeshError) {
            mesh = try make()
        } catch {
            throw .mesh(part: name, reason: describe(error))
        }
        let report: MeshReport = mesh.validate(requireClosed: true)
        guard report.isValid else {
            let line: String = report.description.split(separator: "\n").first.map(String.init) ?? "invalid mesh"
            throw .mesh(part: name, reason: line)
        }
        return mesh
    }

    /// One line describing a mesh error. Cost: O(1). Deterministic.
    static func describe(_ error: MeshError) -> String {
        switch error {
        case let .budget(vertices, indices, _):
            return "mesh budget exceeded: \(vertices) vertices, \(indices) indices"
        case let .invalidInput(text):
            return text
        }
    }

    /// One line describing a batch-plan error. Cost: O(1). Deterministic.
    static func describe(_ error: BatchPlanError) -> String {
        switch error {
        case let .invalidBudget(text):
            return "invalid budget: \(text)"
        case let .unknownBudget(family, tier):
            return "no budget for \(family.rawValue) tier \(tier)"
        case let .invalidItem(item, reason):
            return "draw item \(item): \(reason)"
        case let .cap(cap):
            return "renderer cap \(cap)"
        case let .overBudget(_, tier, quantity, value, limit):
            return "tier \(tier) \(quantity) \(value) above \(limit)"
        }
    }

    // MARK: Bounds and digest

    /// The bounding sphere of every position of `parts` (second pass Q3): the midpoint of their axis-aligned box and
    /// the largest distance from it; the origin and 0 when there is no position.
    ///
    /// Cost: O(Σ mesh vertices). Deterministic.
    static func bounds(_ parts: [PrismScenePart]) -> (centre: Vec3, radius: Double) {
        var lo: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var hi: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        var any: Bool = false
        for part in parts {
            for p in part.mesh.positions {
                any = true
                lo = Vec3(min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z))
                hi = Vec3(max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z))
            }
        }
        guard any else { return (Vec3(0, 0, 0), 0) }
        let centre: Vec3 = Vec3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2)
        var radius: Double = 0
        for part in parts {
            for p in part.mesh.positions { radius = max(radius, (p - centre).length) }
        }
        return (centre, radius)
    }

    /// The scene digest of research D4. Cost: O(Σ mesh vertices) for the mesh digests. Deterministic.
    static func digest(tier: Int, detailTier: Int, parts: [PrismScenePart]) -> String {
        var text: String = "ps-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest)\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

/// A per-level cache of scene parts (research D5): the layout once; the voice, ring and link parts once per detail
/// row; each prism part once per (detail row, prism, setting index), so a setting change rebuilds only the prisms
/// whose index changed.
///
/// Range: one level, fixed at `init`. Cost: memory of at most 4 level part sets and 4 · Σ allowed counts prism parts.
/// Deterministic: every snapshot equals `PrismSymphonySceneCompiler.compile` for the same inputs, bit for bit.
public struct PrismSceneCache: Sendable {
    /// The level-only parts of one detail row.
    struct LevelEntry: Sendable {
        /// The voice parts A, B, C.
        let voices: [PrismScenePart]
        /// The ring parts, by junction.
        let rings: [PrismScenePart]
        /// The link part, nil when the level lists no pair.
        let links: PrismScenePart?
    }

    /// The key of one cached prism part.
    struct PrismKey: Hashable, Sendable {
        /// The detail row, 0 … 3.
        let row: Int
        /// The prism's level index.
        let prism: Int
        /// The setting index the part is turned by.
        let turn: Int
    }

    /// The cached level.
    let level: PrismSymphonyLevel
    /// The cached level's fingerprint.
    let fingerprint: String
    /// The cached level's layout.
    let layout: PrismSceneLayout
    /// The level-only parts per detail row.
    var levelParts: [Int: LevelEntry] = [:]
    /// The prism parts per (row, prism, setting index).
    var prismParts: [PrismKey: PrismScenePart] = [:]

    /// How many times the level-only parts of a detail row were built (once per row used). Cost: O(1).
    public private(set) var levelBuilds: Int = 0
    /// How many prism parts were built (once per (row, prism, setting index) used). Cost: O(1).
    public private(set) var prismBuilds: Int = 0

    /// An empty cache for `level`: its fingerprint and layout. Cost: O(level size). Deterministic.
    public init(level: PrismSymphonyLevel) {
        self.level = level
        self.fingerprint = level.fingerprint
        self.layout = PrismSceneLayout(level: level)
    }

    /// The scene at prism `settings` and quality `tier`, reusing cached parts.
    ///
    /// Range, refusals and determinism as `PrismSymphonySceneCompiler.compile`; the result equals it. Cost: the
    /// prism parts of an index or row not used before, the level parts of a row not used before, the bounds pass
    /// and one batch plan per row tried.
    /// - Throws: as `PrismSymphonySceneCompiler.compile`.
    public mutating func snapshot(settings: PrismSettings,
                                  tier: Int) throws(PrismSymphonySceneError) -> PrismSceneSnapshot {
        try PrismSymphonySceneCompiler.validate(level, settings: settings, tier: tier)
        let budget: FamilyBudget
        do throws(BatchPlanError) {
            budget = try FamilyBudget.round3(PrismSymphonySceneCompiler.family, tier: tier)
        } catch {
            throw .tier(tier)
        }
        return try snapshot(settings: settings, tier: tier, budget: budget)
    }

    /// The scene planned against an explicit `budget` (the fallback and refusal tests).
    ///
    /// Range, cost and determinism as the public overload. - Throws: as the public overload.
    mutating func snapshot(settings: PrismSettings, tier: Int,
                           budget: FamilyBudget) throws(PrismSymphonySceneError) -> PrismSceneSnapshot {
        try PrismSymphonySceneCompiler.validate(level, settings: settings, tier: tier)
        var row: Int = tier
        while true {
            let detail: PrismSceneDetail = PrismSceneDetail.table[row]
            let fixed: LevelEntry = try levelEntry(detail)
            var parts: [PrismScenePart] = fixed.voices
            for prism in 0..<level.prisms.count {
                parts.append(try prismEntry(prism: prism, turn: settings.indices[prism], detail: detail))
            }
            parts += fixed.rings
            if let links = fixed.links { parts.append(links) }
            let items: [DrawItem] = parts.map { (part: PrismScenePart) -> DrawItem in
                DrawItem(mesh: part.mesh, models: [Mat4.identity], translucent: false)
            }
            do throws(BatchPlanError) {
                let plan: BatchPlan = try BatchPlanner.plan(items, view: Mat4.identity, budget: budget)
                let sphere: (centre: Vec3, radius: Double) = PrismSymphonySceneCompiler.bounds(parts)
                return PrismSceneSnapshot(levelFingerprint: fingerprint, settings: settings, tier: tier,
                                          detailTier: row, parts: parts, vertexCount: plan.vertexCount,
                                          drawCalls: plan.drawCalls, boundsCentre: sphere.centre,
                                          boundsRadius: sphere.radius)
            } catch {
                guard case .overBudget = error else {
                    throw PrismSymphonySceneError.mesh(part: "scene",
                                                       reason: PrismSymphonySceneCompiler.describe(error))
                }
                guard row + 1 < PrismSceneDetail.table.count else {
                    var vertices: Int = 0
                    for part in parts { vertices += part.mesh.positions.count }
                    throw PrismSymphonySceneError.budget(tier: tier, vertices: vertices)
                }
                row += 1
            }
        }
    }

    /// The cached or newly built part of prism `prism` turned by `turn` at `detail`'s row.
    ///
    /// Cost: a build only the first time the (row, prism, index) is used. Deterministic.
    /// - Throws: `.mesh` from the prism builder.
    mutating func prismEntry(prism: Int, turn: Int,
                             detail: PrismSceneDetail) throws(PrismSymphonySceneError) -> PrismScenePart {
        let key: PrismKey = PrismKey(row: detail.tier, prism: prism, turn: turn)
        if let part = prismParts[key] { return part }
        let part: PrismScenePart = try PrismSymphonySceneCompiler.prismPart(prism: prism, turn: turn, level: level,
                                                                           layout: layout, detail: detail)
        prismParts[key] = part
        prismBuilds += 1
        return part
    }

    /// The cached or newly built level-only parts of `detail`'s row: voices, rings and the link part.
    ///
    /// Cost: a build only the first time a row is used. Deterministic. - Throws: `.mesh` from the part builders.
    mutating func levelEntry(_ detail: PrismSceneDetail) throws(PrismSymphonySceneError) -> LevelEntry {
        if let entry = levelParts[detail.tier] { return entry }
        var voices: [PrismScenePart] = []
        for voice in 0..<level.voices.count {
            voices.append(try PrismSymphonySceneCompiler.voicePart(voice: voice, layout: layout, detail: detail))
        }
        var rings: [PrismScenePart] = []
        for index in 0..<level.junctions.count {
            rings.append(try PrismSymphonySceneCompiler.ringPart(index: index, layout: layout, detail: detail))
        }
        let links: PrismScenePart? = try PrismSymphonySceneCompiler.linksPart(level: level, layout: layout,
                                                                              detail: detail)
        let entry: LevelEntry = LevelEntry(voices: voices, rings: rings, links: links)
        levelParts[detail.tier] = entry
        levelBuilds += 1
        return entry
    }
}
