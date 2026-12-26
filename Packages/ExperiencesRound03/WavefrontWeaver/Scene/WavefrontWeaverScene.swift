// WavefrontWeaverScene — feature R03-G18-04 T-R03G1804-012 (FR-R03G1804-001, 007, 011; research D3; contract
// specs/r03-g18-04-procedural-geometry-scene-compiler/contracts/scene.md §3). The value types of a compiled
// Wavefront Weaver scene: part kinds and colour roles, the source and shell records, one world-space part with its
// records text, the tier detail table, the scene errors and the immutable snapshot with its records and digests. The
// field line of the records joins the intensities with the shared `CurriculumText.joined` (no private joiner).
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
import WavefrontWeaverCore

/// The kind of a scene part; the raw value is the kind's name in the records text, the digests and a mesh refusal.
///
/// Range: the six cases in part order. Cost: O(1). Deterministic.
public enum WavefrontPartKind: String, Sendable, CaseIterable {
    /// The bed under the lattice (level only).
    case ground
    /// One bevelled block per rock (level and detail row only; absent without rocks).
    case rocks
    /// One round ring per target and one square frame per forbidden cell (level and detail row only).
    case marks
    /// One source: body, oscillator ring and hand.
    case source
    /// One source's crest shells: one slab per octant facet of every crest radius (absent without a facet).
    case shells
    /// One bead per node cell (absent without a node).
    case nodes
}

/// The flat colour role a part is drawn with: one per part kind.
///
/// Range: the six cases. Cost: O(1). Deterministic.
public enum WavefrontColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of the ground part.
    case ground
    /// The colour of the rocks part.
    case rock
    /// The colour of the marks part.
    case mark
    /// The colour of every source part.
    case source
    /// The colour of every shells part.
    case shell
    /// The colour of the nodes part.
    case node
}

/// One source's record: its cell, phase and the level's anchored and locked flags.
///
/// Range: `source` 0 ..< sources; `phase` 0 … 11. Cost: O(1). Deterministic.
public struct WavefrontSourceRecord: Sendable, Equatable {
    /// The source index.
    public let source: Int
    /// The source's cell at the state.
    public let cell: GridPoint
    /// The source's phase at the state, 0 … 11.
    public let phase: Int
    /// Whether the level anchors the source (it never moves).
    public let anchored: Bool
    /// Whether the level locks the source's dial (it never turns).
    public let locked: Bool

    /// The record text "<x>,<y>,<z>p<phase>[a][l]": the readout hash's source text without its index. Cost: O(1).
    public var text: String {
        var result: String = "\(cell.x),\(cell.y),\(cell.z)p\(phase)"
        if anchored { result += "a" }
        if locked { result += "l" }
        return result
    }

    /// A record; values are not checked. Cost: O(1).
    init(source: Int, cell: GridPoint, phase: Int, anchored: Bool, locked: Bool) {
        self.source = source
        self.cell = cell
        self.phase = phase
        self.anchored = anchored
        self.locked = locked
    }
}

/// One shells part's record: the wave number and, per drawn crest radius, its numerator and facet count.
///
/// Range: `waveNumber` 1 … 6; `radii` ascending numerators 12 m − φ > 0 (radius = numerator ÷ waveNumber), at most
/// 6; `facets` 1 … 8 per radius, at most 28 in all. Cost: O(radii). Deterministic.
public struct WavefrontShellRecord: Sendable, Equatable {
    /// The source index.
    public let source: Int
    /// The wave number k = 12 ÷ λ.
    public let waveNumber: Int
    /// The numerators 12 m − φ of the drawn crest radii, ascending.
    public let radii: [Int]
    /// The kept facets per drawn radius.
    public let facets: [Int]

    /// The record text "k<k>:<numerator>f<facets>" per radius joined by ",". Cost: O(radii).
    public var text: String {
        var pieces: [String] = []
        for index in 0..<radii.count { pieces.append("\(radii[index])f\(facets[index])") }
        return "k\(waveNumber):" + pieces.joined(separator: ",")
    }

    /// A record; values are not checked. Cost: O(1).
    init(source: Int, waveNumber: Int, radii: [Int], facets: [Int]) {
        self.source = source
        self.waveNumber = waveNumber
        self.radii = radii
        self.facets = facets
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index, colour role and records text.
///
/// Range: `index` is the source for source and shells parts, 0 otherwise. Cost: its mesh. Deterministic.
public struct WavefrontScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: WavefrontPartKind
    /// The source (source and shells parts) or 0.
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: WavefrontColorRole
    /// The mesh in world coordinates (identity model matrix).
    public let mesh: Mesh
    /// The part's records text, integers only.
    public let records: String

    /// A part; values are not checked. Cost: O(1).
    init(kind: WavefrontPartKind, index: Int, role: WavefrontColorRole, mesh: Mesh, records: String) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
        self.records = records
    }
}

/// One row of the tier detail table: the tessellation of a quality tier. Shell facets, the bed and the square frames
/// are never reduced; no part, shape, facet or bead is ever dropped.
///
/// Range: `tier` 0 … 3. Cost: O(1). Deterministic.
public struct WavefrontSceneDetail: Sendable, Equatable {
    /// The quality tier of this row, 0 (highest) … 3.
    public let tier: Int
    /// Bevel steps of rocks, anchored bodies and locked hands (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Hemisphere arc steps of movable bodies, turnable hands and node beads (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Sides around every oscillator tube (10, 8, 6, 4).
    public let tubeSides: Int
    /// Samples N of every oscillator ring (24, 18, 12, 8).
    public let oscillatorSamples: Int
    /// Segments of every target ring (24, 18, 12, 8).
    public let ringSegments: Int

    /// The four rows, tiers 0 … 3 in order (spec clarification 4). Cost: O(1). Deterministic.
    public static let table: [WavefrontSceneDetail] = [
        WavefrontSceneDetail(tier: 0, bevelSegments: 3, sphereSegments: 6, tubeSides: 10, oscillatorSamples: 24,
                             ringSegments: 24),
        WavefrontSceneDetail(tier: 1, bevelSegments: 2, sphereSegments: 5, tubeSides: 8, oscillatorSamples: 18,
                             ringSegments: 18),
        WavefrontSceneDetail(tier: 2, bevelSegments: 2, sphereSegments: 4, tubeSides: 6, oscillatorSamples: 12,
                             ringSegments: 12),
        WavefrontSceneDetail(tier: 3, bevelSegments: 1, sphereSegments: 3, tubeSides: 4, oscillatorSamples: 8,
                             ringSegments: 8),
    ]

    /// A row; values are not checked. Cost: O(1).
    init(tier: Int, bevelSegments: Int, sphereSegments: Int, tubeSides: Int, oscillatorSamples: Int,
         ringSegments: Int) {
        self.tier = tier
        self.bevelSegments = bevelSegments
        self.sphereSegments = sphereSegments
        self.tubeSides = tubeSides
        self.oscillatorSamples = oscillatorSamples
        self.ringSegments = ringSegments
    }
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g18.scene".
///
/// Range: four cases; the first bad input wins (tier, then the board checks of `isBoard` split by reason). Cost:
/// O(1). Deterministic.
public enum WavefrontWeaverSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (also a detail row outside 0 … 3 for the probe's seams).
    case tier(Int)
    /// The state is not a board: "lists count", then per source "cell <k>", "shared <k>", "phase <k>",
    /// "anchored <k>", "locked <k>".
    case state(reason: String)
    /// Even row 3 exceeds the requested tier's budget: the tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not closed: "<kind> <index>" or "scene", and the reason's first line.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g18.scene". Cost: O(1).
    public var reasonCode: String {
        "r3-g18.scene"
    }
}

/// The compiled scene of one level at one weave state and tier: an immutable value.
///
/// Range: 3 … 12 parts in the order ground, rocks, marks, sources, shells, nodes. Cost: its meshes. Deterministic.
public struct WavefrontSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint.
    public let levelFingerprint: String
    /// The state the scene shows: a board of the level.
    public let state: WeaveState
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row used, `tier` … 3.
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [WavefrontScenePart]
    /// One record per source in source order.
    public let sources: [WavefrontSourceRecord]
    /// One record per source that has a facet, in source order.
    public let shells: [WavefrontShellRecord]
    /// Every target, lit or dark (the readout's).
    public let targets: [WeaveMarkState]
    /// Every forbidden cell, burning or quiet (the readout's).
    public let forbidden: [WeaveMarkState]
    /// The node cells in cells order (`WavefrontReadout.nodes`).
    public let nodes: [GridPoint]
    /// Every cell's intensity in cells order.
    public let intensities: [Int]
    /// `WavefrontWeaverField.judge(level, state).canonicalText`.
    public let judgement: String
    /// The batch plan's vertices.
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the bounding sphere of every part position.
    public let boundsCentre: Vec3
    /// The radius of that sphere.
    public let boundsRadius: Double

    /// SHA-256 hex of `recordsText`; equal to the independent model's records digest. Cost: O(records).
    public var recordsDigest: String {
        StableHash.sha256Hex(Array(recordsText.utf8))
    }

    /// SHA-256 hex of "ww-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest> <records>\n",
    /// "field <intensities>\n" and "judgement <text>\n". Cost: O(Σ vertices). Deterministic.
    public var digest: String {
        var text: String = "ww-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        text += "field " + CurriculumText.joined(intensities) + "\n"
        text += "judgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// A snapshot; values are not checked. Cost: O(1).
    init(levelFingerprint: String, state: WeaveState, tier: Int, detailTier: Int, parts: [WavefrontScenePart],
         sources: [WavefrontSourceRecord], shells: [WavefrontShellRecord], targets: [WeaveMarkState],
         forbidden: [WeaveMarkState], nodes: [GridPoint], intensities: [Int], judgement: String, vertexCount: Int,
         drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.state = state
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.sources = sources
        self.shells = shells
        self.targets = targets
        self.forbidden = forbidden
        self.nodes = nodes
        self.intensities = intensities
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}

extension WavefrontSceneSnapshot {
    /// The records text: "<kind> <index> <records>\n" per part, "field <intensities>\n", "judgement <text>\n".
    /// Cost: O(records). Deterministic.
    var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n" }
        text += "field " + CurriculumText.joined(intensities) + "\n"
        text += "judgement \(judgement)\n"
        return text
    }
}

/// The cell text of the records (as `PhotonSceneText.cell`; a one-line interpolation recorded for a later text lift,
/// research D0). A namespace; no state.
enum WavefrontSceneText {
    /// A lattice cell as "<x>,<y>,<z>". Cost: O(1). Deterministic.
    static func cell(_ point: GridPoint) -> String {
        "\(point.x),\(point.y),\(point.z)"
    }
}
