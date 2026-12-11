// PhasePrismScene — feature R03-G08-04 T-R03G0804-003 (agent A) (FR-R03G0804-001, 006 … 008, 011, 012; data-model.md;
// research D3 … D5; contract specs/r03-g08-04-procedural-geometry-scene-compiler/contracts/scene.md). The value types
// of a compiled Phase Prism scene: the part kinds and colour roles, one world-space part, the chamber, light, ring and
// cage records, the tier detail table, the scene errors and the immutable scene snapshot with its bounding sphere.
//
// A snapshot is a pure value: the parts of one (level, setting, tier) in the order frame 0, chamber 0 … C − 1,
// source 0 … P − 1, light 0 … P − 1, rings 0, cages 0 (only when the level has a trap); each mesh already in world
// coordinates (identity model matrix); per chamber its dial and the phase every packet sees there
// (`PhasePrismCrystal.seenPhase`); per packet its harmonic and every numerator of its readout (`readout`); per target
// bead its numerator and whether it is full (numerator = 4^layer); per trap whether a packet lights it and the first
// such packet; the judgement text (`judge(level, setting).canonicalText`); the detail row actually used (at least the
// requested tier); the batch plan's vertex and draw-call counts; the bounding sphere of every part position
// (`MeshBounds.sphere(enclosing:)`); and the scene digest of research D4, computed when read. Nothing here reads
// time, randomness, GPU state or UIKit.
import PhasePrismCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the scene digest and in a mesh refusal.
///
/// Range: the six cases; parts are ordered frame, chambers, sources, lights, rings, cages (only when the level has a
/// trap). Cost: O(1). Deterministic.
public enum PrismPartKind: String, Sendable, CaseIterable {
    /// The crystal frame: one light guide per lane on the back plane, merged.
    case frame
    /// One chamber: its body, arm marks, hub (adjustable) or lock (fixed) and dial pointer, merged.
    case chamber
    /// One packet's source: its emitter, harmonic marks and, when its harmonic may change, a collar, merged.
    case source
    /// One packet's light: one bead per lit facet at the packet's depth, merged.
    case light
    /// Every target bead's ring, merged.
    case rings
    /// Every trap's four-bar cage, merged.
    case cages
}

/// The flat colour role a part is drawn with: one per part kind (spec clarification 5; the drawing owns the colours).
///
/// Range: the six cases below. Cost: O(1). Deterministic.
public enum PrismColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of the frame part.
    case frame
    /// The colour of every chamber part.
    case chamber
    /// The colour of every source part.
    case source
    /// The colour of every light part.
    case light
    /// The colour of the rings part.
    case rings
    /// The colour of the cages part.
    case cages
}

/// What the scene records of one chamber: its dial and the phase each packet sees there.
///
/// Range: `chamber` the level index 0 ..< chambers; `dial` 0 … 3, equal to `setting.phases[chamber]`; `seen` one
/// entry per packet in packet order, `seen[p] == PhasePrismCrystal.seenPhase(level, setting, chamber:, packet: p)`
/// in 0 … 3. Cost: O(1) to read. Deterministic.
public struct PrismChamberRecord: Sendable, Equatable {
    /// The chamber's level index.
    public let chamber: Int
    /// The chamber's phase dial at the scene's setting, 0 … 3.
    public let dial: Int
    /// The phase each packet sees in the chamber, packet order, 0 … 3.
    public let seen: [Int]

    /// A record; values are not checked (the compiler builds every record from the crystal). Cost: O(packets).
    init(chamber: Int, dial: Int, seen: [Int]) {
        self.chamber = chamber
        self.dial = dial
        self.seen = seen
    }
}

/// What the scene records of one packet's light: its harmonic and its exact numerator on every facet.
///
/// Range: `packet` 0 ..< packets; `harmonic` 1 … 4, equal to `setting.harmonics[packet]`; `numerators` layers × lanes
/// entries, row-major, `numerators[(k − 1) · lanes + l] == readout(level, setting, packet:).numerator(layer: k,
/// lane: l)` in 0 … 4^k, each row summing to 4^k. Cost: O(1) to read. Deterministic.
public struct PrismLightRecord: Sendable, Equatable {
    /// The packet index.
    public let packet: Int
    /// The packet's harmonic at the scene's setting, 1 … 4.
    public let harmonic: Int
    /// Every facet's intensity numerator over 4^layer, layers 1 … L by rows, lanes 0 … lanes − 1 within a row.
    public let numerators: [Int]

    /// A record; values are not checked (the compiler builds every record from the crystal). Cost: O(facets).
    init(packet: Int, harmonic: Int, numerators: [Int]) {
        self.packet = packet
        self.harmonic = harmonic
        self.numerators = numerators
    }
}

/// What the scene records of one target bead: its packet, facet, numerator and whether it is full.
///
/// Range: `packet` 0 ..< packets; `layer` 1 … layers; `lane` 0 ..< lanes; `numerator` 0 … 4^layer, the packet's
/// readout there; `full` iff `numerator == 4^layer`. Records are in packet order, then bead order. Cost: O(1).
/// Deterministic.
public struct PrismRingRecord: Sendable, Equatable {
    /// The packet whose bead this is.
    public let packet: Int
    /// The bead's layer, 1 … layers.
    public let layer: Int
    /// The bead's lane, 0 … lanes − 1.
    public let lane: Int
    /// The packet's intensity numerator on the bead's facet, over 4^layer.
    public let numerator: Int
    /// Whether the bead is lit at full intensity (numerator = 4^layer).
    public let full: Bool

    /// A record; values are not checked (the compiler builds every record from the crystal). Cost: O(1).
    init(packet: Int, layer: Int, lane: Int, numerator: Int, full: Bool) {
        self.packet = packet
        self.layer = layer
        self.lane = lane
        self.numerator = numerator
        self.full = full
    }
}

/// What the scene records of one trap: its facet, whether any packet lights it and the first such packet.
///
/// Range: `trap` the level index 0 ..< traps; `layer` 1 … layers; `lane` 0 ..< lanes; `lit` iff some packet's
/// numerator there is above 0; `packet` the lowest such packet index, −1 when the trap is dark. Records are in trap
/// order. Cost: O(1). Deterministic.
public struct PrismCageRecord: Sendable, Equatable {
    /// The trap's level index.
    public let trap: Int
    /// The trap's layer, 1 … layers.
    public let layer: Int
    /// The trap's lane, 0 … lanes − 1.
    public let lane: Int
    /// Whether any packet lights the trap's facet at the scene's setting.
    public let lit: Bool
    /// The lowest packet index lighting the trap, −1 when it is dark.
    public let packet: Int

    /// A record; values are not checked (the compiler builds every record from the crystal). Cost: O(1).
    init(trap: Int, layer: Int, lane: Int, lit: Bool, packet: Int) {
        self.trap = trap
        self.layer = layer
        self.lane = lane
        self.lit = lit
        self.packet = packet
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index and colour role.
///
/// Range: `index` is the chamber index for a chamber part, the packet index for a source or light part and 0 for
/// every other kind; the mesh validates closed. Cost: holding a part costs its mesh's arrays. Deterministic: equal
/// inputs give bit-equal parts.
public struct PrismScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: PrismPartKind
    /// The chamber (chamber), the packet (source, light) or 0 (frame, rings, cages).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: PrismColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: PrismPartKind, index: Int, role: PrismColorRole, mesh: Mesh) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
    }
}

/// One row of the tier detail table (research D5): the tessellation used for a quality tier. Guides, chamber marks,
/// sources, light beads, rings and cages are never dropped; only their tessellation changes.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared primitives' ranges. Cost: O(1).
/// Deterministic: the table is constant.
public struct PrismSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Hemisphere arc steps of every sphere: arm marks, hubs, emitters, harmonic marks, light beads (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Steps around the axis of every band: collars and rings (48, 36, 24, 16).
    public let bandSegments: Int
    /// Hemisphere arc steps of every capsule: dial pointers and cage bars (4, 3, 3, 2).
    public let capsuleSegments: Int
    /// Bevel steps of every bevelled box: guides, chamber bodies and locks (3, 2, 2, 1).
    public let bevelSegments: Int

    /// The four rows, tiers 0 … 3 in order (research D5; spec clarification 3). Cost: O(1). Deterministic.
    public static let table: [PrismSceneDetail] = [
        PrismSceneDetail(tier: 0, sphereSegments: 6, bandSegments: 48, capsuleSegments: 4, bevelSegments: 3),
        PrismSceneDetail(tier: 1, sphereSegments: 5, bandSegments: 36, capsuleSegments: 3, bevelSegments: 2),
        PrismSceneDetail(tier: 2, sphereSegments: 4, bandSegments: 24, capsuleSegments: 3, bevelSegments: 2),
        PrismSceneDetail(tier: 3, sphereSegments: 3, bandSegments: 16, capsuleSegments: 2, bevelSegments: 1),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g08.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D6 (tier, then the board
/// test with the first failing reason). Cost: O(1). Deterministic: equal inputs give equal errors. Its
/// `mesh(part:reason:)` and `budget(tier:vertices:)` cases witness `SceneBudgetFailure`, so the shared
/// `SceneMeshBuild` and `SceneRowPlan` report in it.
public enum PhasePrismSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (the value found).
    case tier(Int)
    /// The setting is not a board of the level (`PhasePrismPuzzle.isBoard` false); the reason is the first failing
    /// check: "phase count", "harmonic count", "fixed chamber <i>", "dial <i>" or "harmonic <p>".
    case setting(reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh: the part ("<kind> <index>", or "scene" for a
    /// batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g08.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g08.scene"
    }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: `parts` ordered frame, chambers 0 … C − 1, sources 0 … P − 1, lights 0 … P − 1, rings, cages (only when the
/// level has a trap); `chambers` one record per chamber, `lights` one per packet, `rings` one per target bead (packet,
/// then bead order), `cages` one per trap, all in level order; `detailTier` in `tier` … 3; `vertexCount` and
/// `drawCalls` within the requested tier's "Wave mathematics" budget; `boundsRadius` ≥ 0. Cost: holding a snapshot
/// costs its meshes. Deterministic: equal inputs give equal snapshots on every platform.
public struct PrismSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`PhasePrismLevel.fingerprint`).
    public let levelFingerprint: String
    /// The setting the scene shows: a board of the level.
    public let setting: PrismSetting
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: frame, chambers, sources, lights, rings, then cages (when present).
    public let parts: [PrismScenePart]
    /// One record per chamber in level order.
    public let chambers: [PrismChamberRecord]
    /// One record per packet in level order.
    public let lights: [PrismLightRecord]
    /// One record per target bead, packet order then bead order.
    public let rings: [PrismRingRecord]
    /// One record per trap in level order (empty when the level has no trap).
    public let cages: [PrismCageRecord]
    /// The judgement text, `PhasePrismCrystal.judge(level, setting).canonicalText`.
    public let judgement: String
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The scene digest (research D4): SHA-256 hex of the UTF-8 text "pp-scene 1\n<tier> <detailTier>\n", one line
    /// per part "<kind> <index> <mesh digest> <records>\n" (records decimal integers joined by ","; booleans 0/1; the
    /// frame has none), then "judgement <text>\n". Records per part: chamber i "i,dial,seen…"; source p "p,harmonic";
    /// light p "p,harmonic,numerators…"; rings "packet,layer,lane,numerator,full" per ring in order; cages
    /// "trap,layer,lane,lit,packet" per cage in order.
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts and records give equal digests on every platform.
    public var digest: String {
        PhasePrismSceneCompiler.digest(tier: tier, detailTier: detailTier, parts: parts, setting: setting,
                                       chambers: chambers, lights: lights, rings: rings, cages: cages,
                                       judgement: judgement)
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, setting: PrismSetting, tier: Int, detailTier: Int, parts: [PrismScenePart],
         chambers: [PrismChamberRecord], lights: [PrismLightRecord], rings: [PrismRingRecord],
         cages: [PrismCageRecord], judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3,
         boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.chambers = chambers
        self.lights = lights
        self.rings = rings
        self.cages = cages
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}
