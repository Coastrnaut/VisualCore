// ColorVaultsScene — feature R03-G16-04 T-R03G1604-009 (agent B) (FR-R03G1604-001, 011; data-model.md; research D3,
// D4; contract specs/r03-g16-04-procedural-geometry-scene-compiler/contracts/scene.md §3). The value types of a
// compiled Color Vaults scene: the part kinds and colour roles, the chamber, gate and target records, one world-space
// part with its records text, the tier detail table, the scene errors and the immutable scene snapshot with its
// bounding sphere, records digest and scene digest.
//
// A snapshot is a pure value: the parts of one (level, setting, tier) in the order vault 0, gate 1 … n − 1, lights 0
// (only when an inner chamber is lit), targets 0, clashes 0 (only when a wall clashes); each mesh already in world
// coordinates (identity model matrix); per chamber its parent, depth, hue and light; per gate its shift, filter, pin
// and whether it blocks; the lit inner chambers; per targeted inner chamber its stored target and whether it holds;
// the clashing walls of the judgement; the judgement text (`ColorVaultsField.judge(level, setting).canonicalText`);
// the detail row actually used (at least the requested tier); the batch plan's vertex and draw-call counts; the
// bounding sphere of every part position (`MeshBounds.sphere(enclosing:)`); and the records digest and scene digest of
// research D3, computed when read. Nothing here reads time, randomness, GPU state or UIKit.
import ColorVaultsCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the five cases; parts are ordered vault, gates 1 … n − 1, lights (only when an inner chamber is lit),
/// targets, clashes (only when a wall clashes). Cost: O(1). Deterministic.
public enum VaultPartKind: String, Sendable, CaseIterable {
    /// Every chamber's hexagonal floor prism, merged (depends on the level and detail row only).
    case vault
    /// One gate's wheel of 12 hue tiles and its pointer, merged.
    case gate
    /// One spline light tube per lit inner chamber, merged.
    case lights
    /// One beacon per targeted inner chamber, merged (depends on the level and detail row only).
    case targets
    /// One bar per clashing wall of the judgement, merged.
    case clashes
}

/// The flat colour role a part is drawn with: one per part kind (spec clarification 5; the drawing owns the colours).
///
/// Range: the five cases below. Cost: O(1). Deterministic.
public enum VaultColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of the vault part.
    case vault
    /// The colour of every gate part.
    case gate
    /// The colour of the lights part.
    case light
    /// The colour of the targets part.
    case target
    /// The colour of the clashes part.
    case clash
}

/// What the scene records of one chamber: `ColorVaultsField.readout(level, setting).chambers[chamber]`.
///
/// Range: `chamber` 0 ..< n; `parent` nil for chamber 0, else an earlier chamber; `depth` 0 … 3; `hue` the readout
/// hue's raw value 0 … 11; `lit` the readout's light. Cost: O(1). Deterministic.
public struct VaultChamberRecord: Sendable, Equatable {
    /// The chamber index, 0 ..< n.
    public let chamber: Int
    /// The chamber's parent; nil for the outer vault (chamber 0).
    public let parent: Int?
    /// The number of walls between the chamber and the outer vault, 0 … 3.
    public let depth: Int
    /// The hue the chamber shows at the setting, 0 … 11.
    public let hue: Int
    /// Whether light reaches the chamber at the setting.
    public let lit: Bool

    /// The record text "<chamber>:<parent or ->:<depth>:<hue>:<l|d>" (research D3). Cost: O(1). Deterministic.
    public var text: String {
        let parentText: String = parent.map { (value: Int) -> String in String(value) } ?? "-"
        return "\(chamber):\(parentText):\(depth):\(hue):" + (lit ? "l" : "d")
    }

    /// A record; values are not checked (the compiler builds every record from the readout). Cost: O(1).
    init(chamber: Int, parent: Int?, depth: Int, hue: Int, lit: Bool) {
        self.chamber = chamber
        self.parent = parent
        self.depth = depth
        self.hue = hue
        self.lit = lit
    }
}

/// What the scene records of one gate: `ColorVaultsField.readout(level, setting).gates` of its chamber, and whether it
/// blocks the light.
///
/// Range: `gate` 1 ..< n; `shift` 0 … 11; `filterStart` 0 … 11; `filterWidth` 0 … 6; `blocked` iff the parent is lit
/// and the chamber's hue lies on the filter arc (`HueStep.isOnArc(from:width:)`). Cost: O(1). Deterministic.
public struct VaultGateRecord: Sendable, Equatable {
    /// The gate, named by the chamber it leads into, 1 ..< n.
    public let gate: Int
    /// The gate's shift at the setting, 0 … 11.
    public let shift: Int
    /// The start of the gate's filter arc, 0 … 11.
    public let filterStart: Int
    /// The width of the gate's filter arc, 0 … 6 (0 is clear glass).
    public let filterWidth: Int
    /// Whether the gate is pinned (never turns).
    public let pinned: Bool
    /// Whether the gate stops light: its parent is lit and its chamber's hue lies on the filter arc.
    public let blocked: Bool

    /// The record text "<shift>,<start>,<width>,<pinned 0|1>,<blocked 0|1>" (research D3). Cost: O(1).
    /// Deterministic.
    public var text: String {
        "\(shift),\(filterStart),\(filterWidth),\(pinned ? 1 : 0),\(blocked ? 1 : 0)"
    }

    /// A record; values are not checked (the compiler builds every record from the readout). Cost: O(1).
    init(gate: Int, shift: Int, filterStart: Int, filterWidth: Int, pinned: Bool, blocked: Bool) {
        self.gate = gate
        self.shift = shift
        self.filterStart = filterStart
        self.filterWidth = filterWidth
        self.pinned = pinned
        self.blocked = blocked
    }
}

/// What the scene records of one targeted inner chamber: its stored target and whether it holds.
///
/// Range: `chamber` 1 ..< n with a target; `target` the stored value 0 … 11 (a hue) or 12 (dark); `holds` iff
/// `readout.chambers[chamber].targetHolds == true`. Cost: O(1). Deterministic.
public struct VaultTargetRecord: Sendable, Equatable {
    /// The targeted chamber, 1 ..< n.
    public let chamber: Int
    /// The stored target: 0 … 11 a hue, 12 dark.
    public let target: Int
    /// Whether the target holds at the setting.
    public let holds: Bool

    /// The record text "<chamber>:<target>:<holds 0|1>" (research D3). Cost: O(1). Deterministic.
    public var text: String {
        "\(chamber):\(target):\(holds ? 1 : 0)"
    }

    /// A record; values are not checked (the compiler builds every record from the readout). Cost: O(1).
    init(chamber: Int, target: Int, holds: Bool) {
        self.chamber = chamber
        self.target = target
        self.holds = holds
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index, colour role and records text.
///
/// Range: `index` is the chamber for a gate part and 0 for every other kind; the mesh validates closed; `records` is
/// the part's record text of research D3 (vault: the chamber records joined by ";"; gate: its gate record; lights:
/// the lit inner chambers joined by ","; targets: the target records joined by ";"; clashes: "<a>-<b>" joined by
/// ","). Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal parts.
public struct VaultScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: VaultPartKind
    /// The chamber (gate) or 0 (vault, lights, targets, clashes).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: VaultColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh
    /// The part's records text (research D3), integers only.
    public let records: String

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: VaultPartKind, index: Int, role: VaultColorRole, mesh: Mesh, records: String) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
        self.records = records
    }
}

/// One row of the tier detail table (research D4): the tessellation used for a quality tier. Chambers, tiles,
/// pointers, tubes, beacons, marks, bars and parts are never dropped; hexagon and glyph outlines are never reduced;
/// only the tessellation changes.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared builders' ranges (annular steps ≥ 1, sphere and
/// capsule segments ≥ 2, bevel segments 1 … 16, tube sides 3 … 256). Cost: O(1). Deterministic: the table is
/// constant.
public struct VaultSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Arc steps of every gate tile's annular sector (4, 3, 2, 1).
    public let arcSteps: Int
    /// Hemisphere arc steps of every sphere: turnable pointers and beacon marks (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Hemisphere arc steps of every clash bar's capsule (4, 3, 3, 2).
    public let capsuleSegments: Int
    /// Bevel steps of every pinned pointer's bevelled cube (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Sides around every light tube (10, 8, 6, 4).
    public let tubeSides: Int
    /// Path samples Q of every light tube: the tube runs through Q + 1 points (16, 12, 8, 6).
    public let pathSamples: Int

    /// The four rows, tiers 0 … 3 in order (research D4; spec clarification 3). Cost: O(1). Deterministic.
    public static let table: [VaultSceneDetail] = [
        VaultSceneDetail(tier: 0, arcSteps: 4, sphereSegments: 6, capsuleSegments: 4, bevelSegments: 3, tubeSides: 10,
                         pathSamples: 16),
        VaultSceneDetail(tier: 1, arcSteps: 3, sphereSegments: 5, capsuleSegments: 3, bevelSegments: 2, tubeSides: 8,
                         pathSamples: 12),
        VaultSceneDetail(tier: 2, arcSteps: 2, sphereSegments: 4, capsuleSegments: 3, bevelSegments: 2, tubeSides: 6,
                         pathSamples: 8),
        VaultSceneDetail(tier: 3, arcSteps: 1, sphereSegments: 3, capsuleSegments: 2, bevelSegments: 1, tubeSides: 4,
                         pathSamples: 6),
    ]

    /// A row; values are not checked (only the table builds rows). Cost: O(1).
    init(tier: Int, arcSteps: Int, sphereSegments: Int, capsuleSegments: Int, bevelSegments: Int, tubeSides: Int,
         pathSamples: Int) {
        self.tier = tier
        self.arcSteps = arcSteps
        self.sphereSegments = sphereSegments
        self.capsuleSegments = capsuleSegments
        self.bevelSegments = bevelSegments
        self.tubeSides = tubeSides
        self.pathSamples = pathSamples
    }
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g16.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D5 (tier, then the board
/// test with the first failing reason). Cost: O(1). Deterministic: equal inputs give equal errors. Its
/// `mesh(part:reason:)` and `budget(tier:vertices:)` cases witness `SceneBudgetFailure`, so the shared
/// `SceneMeshBuild` and `SceneRowPlan` report in it.
public enum ColorVaultsSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The setting is not a board of the level (`ColorVaultsPuzzle.isBoard` false); the reason is the first failing
    /// check: "shifts count", "shift 0" (the outer shift is not 0), then per chamber in index order "shift <k>"
    /// (outside 0 … 11), then per pinned gate in order "pinned <k>" (moved from its level shift).
    case setting(reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g16.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g16.scene"
    }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: `parts` ordered vault 0, gates 1 … n − 1, lights 0 (only when an inner chamber is lit), targets 0, clashes 0
/// (only when a wall clashes); `chambers` one record per chamber, `gates` one per gate 1 … n − 1, `targets` one per
/// targeted inner chamber, all in chamber order; `detailTier` in `tier` … 3; `vertexCount` and `drawCalls` within the
/// requested tier's "Chromatic logic" budget; `boundsRadius` ≥ 0. Cost: holding a snapshot costs its meshes.
/// Deterministic: equal inputs give equal snapshots on every platform.
public struct VaultSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`ColorVaultsLevel.fingerprint`).
    public let levelFingerprint: String
    /// The setting the scene shows: a board of the level.
    public let setting: VaultSetting
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: vault, gates, lights (when present), targets, clashes (when present).
    public let parts: [VaultScenePart]
    /// One record per chamber in chamber order.
    public let chambers: [VaultChamberRecord]
    /// One record per gate 1 … n − 1 in order.
    public let gates: [VaultGateRecord]
    /// The lit inner chambers in chamber order (`ColorVaultsField.lit`).
    public let lights: [Int]
    /// One record per targeted inner chamber in chamber order.
    public let targets: [VaultTargetRecord]
    /// The judgement's clashing walls [a, b], a < b, in its order (the physical judgement's on a certified level).
    public let clashes: [[Int]]
    /// The judgement text, `ColorVaultsField.judge(level, setting).canonicalText`.
    public let judgement: String
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The records digest (research D3): SHA-256 hex of the UTF-8 text of one line per part "<kind> <index>
    /// <records>\n", then "judgement <text>\n"; equal to the independent model's `records_digest`.
    ///
    /// Cost: computed on each read, O(records). Deterministic: equal records give equal digests on every platform.
    public var recordsDigest: String {
        var text: String = ""
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n"
        }
        text += "judgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The scene digest (research D3): SHA-256 hex of the UTF-8 text "cv-scene 1\n<tier> <detailTier>\n", one line
    /// per part "<kind> <index> <mesh digest> <records>\n", then "judgement <text>\n".
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts and records give equal digests on every platform.
    public var digest: String {
        var text: String = "cv-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        text += "judgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, setting: VaultSetting, tier: Int, detailTier: Int, parts: [VaultScenePart],
         chambers: [VaultChamberRecord], gates: [VaultGateRecord], lights: [Int], targets: [VaultTargetRecord],
         clashes: [[Int]], judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3,
         boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.chambers = chambers
        self.gates = gates
        self.lights = lights
        self.targets = targets
        self.clashes = clashes
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}
