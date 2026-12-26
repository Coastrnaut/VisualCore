// PhaseGardenSceneTypes — feature R03-G21-04 T-R03G2104-018, 021, 028 (FR-R03G2104-001, 008, 011, 012; research D3,
// D5, D6; contract specs/r03-g21-04-procedural-geometry-scene-compiler/contracts/scene.md §3, §4). The value types of
// a compiled Phase Garden scene: part kinds and colour roles, the trail and flower records, one world-space part with
// its records text, the tier detail table, the scene errors, the immutable snapshot with its records and digests, and
// the part key of the drawing. No mesh code. Every integer list of the records is joined by the shared
// `CurriculumText.joined` (no private joiner).
import PhaseGardenCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The kind of a scene part, in scene order; the raw value is the kind's name in the records text, the digests and a
/// mesh refusal.
///
/// Range: seven kinds. Cost: O(1). Deterministic.
public enum BloomPartKind: String, Sendable, CaseIterable {
    /// The round bed under the garden (level only).
    case ground
    /// The gust dial at the centre: one sector, one glyph when it gusts and one mark per loop slot.
    case loop
    /// One arc per pollen link with `nudge` beads near its target (level only; absent without links).
    case pollen
    /// One flower at the shown tick: stem, petals, glyph tag, corolla when it bloomed and stamina pips.
    case flower
    /// One flower's phases at ticks 0 … horizon along its spoke: a sphere, a badge or a box per tick.
    case trail
    /// The ring of the shown tick across every trail and the pointer at its loop slot.
    case cursor
    /// The physical judgement: the sync and hold rings, or the square wilt frame (absent when unsynced).
    case verdict
}

/// The colour role of a part, one per kind; the drawing maps each to a linear RGBA colour.
///
/// Range: seven roles. Cost: O(1). Deterministic.
public enum BloomColorRole: Sendable, Equatable, CaseIterable {
    /// The bed.
    case ground
    /// The gust dial.
    case loop
    /// The pollen arcs.
    case pollen
    /// The flowers.
    case flower
    /// The trails.
    case trail
    /// The cursor.
    case cursor
    /// The verdict.
    case verdict
}

/// One flower's run as its trail part records it: the phase after every tick 0 … horizon and how it bloomed into it.
///
/// Range: horizon + 1 phases and horizon + 1 bloom codes. Cost: O(horizon). Deterministic.
public struct BloomTrailRecord: Sendable, Equatable {
    /// The flower index, 0 ..< flower count.
    public let flower: Int
    /// The phase after every tick 0 … horizon (0 on a tick the flower bloomed into).
    public let phases: [Int]
    /// The bloom code of every tick 0 … horizon: "." no bloom (always at tick 0), "c" every flower bloomed into the
    /// tick, "l" this flower bloomed while some flower did not.
    public let blooms: [Character]

    /// "p0,p1,…|b0b1…": the phases joined by "," (`CurriculumText.joined`), "|", the bloom codes in tick order.
    /// Cost: O(horizon). Deterministic.
    public var text: String {
        CurriculumText.joined(phases) + "|" + String(blooms)
    }

    /// A record; values are not checked. Cost: O(1). Deterministic.
    init(flower: Int, phases: [Int], blooms: [Character]) {
        self.flower = flower
        self.phases = phases
        self.blooms = blooms
    }
}

/// One flower at the shown tick as its flower part records it.
///
/// Range: phase 0 … 11, lone 0 … 120, stamina 0 … 6. Cost: O(1). Deterministic.
public struct BloomFlowerRecord: Sendable, Equatable {
    /// The flower index, 0 ..< flower count.
    public let flower: Int
    /// The phase after the shown tick, 0 ..< period.
    public let phase: Int
    /// The lone blooms so far; it passes the stamina from the wilt on.
    public let lone: Int
    /// The level's stamina of the flower.
    public let stamina: Int
    /// "c" when every flower bloomed into the shown tick, "l" when this one bloomed while some flower did not; nil
    /// when it did not bloom.
    public let bloom: Character?

    /// "<phase>,<lone>/<stamina>", then the bloom code when there is one. Cost: O(1). Deterministic.
    public var text: String {
        let code: String = bloom.map { String($0) } ?? ""
        return "\(phase),\(lone)/\(stamina)" + code
    }

    /// A record; values are not checked. Cost: O(1). Deterministic.
    init(flower: Int, phase: Int, lone: Int, stamina: Int, bloom: Character?) {
        self.flower = flower
        self.phase = phase
        self.lone = lone
        self.stamina = stamina
        self.bloom = bloom
    }
}

/// One part of a scene: a closed, validated world-space mesh with its kind, index, records text and colour role.
///
/// Range: `index` is the flower for flower and trail parts and 0 otherwise. Cost: its mesh. Deterministic.
public struct BloomScenePart: Sendable, Equatable {
    /// The part kind.
    public let kind: BloomPartKind
    /// The flower index for flower and trail parts; 0 for every other kind.
    public let index: Int
    /// The closed, validated world-space mesh.
    public let mesh: Mesh
    /// The part's records text (integers and bloom codes only; contract §4).
    public let records: String
    /// The colour role (one per kind).
    public let role: BloomColorRole

    /// A part; values are not checked. Cost: O(1). Deterministic.
    init(kind: BloomPartKind, index: Int, mesh: Mesh, records: String, role: BloomColorRole) {
        self.kind = kind
        self.index = index
        self.mesh = mesh
        self.records = records
        self.role = role
    }
}

/// The geometric detail of one detail row (research D6).
///
/// Range: rows 0 … 3, finest first. Cost: O(1). Deterministic.
public struct BloomSceneDetail: Sendable, Equatable {
    /// The row, 0 … 3.
    public let tier: Int
    /// Bevel segments of the locked slot marks (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Sphere segments of the free slot marks, the pollen beads and the pointer (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Arc steps per hemisphere of the stems and the pollen arcs (3, 3, 2, 2).
    public let capsuleSegments: Int
    /// Segments of the corollas and the tick, sync and hold rings (24, 24, 12, 12): multiples of 12, so a ring has a
    /// corner on every spoke of 2, 3 and 4 flowers.
    public let ringSegments: Int
    /// Arc steps per sector of the dial, the petals and the pips (6, 4, 3, 2).
    public let arcSteps: Int
    /// Sphere segments of the trail beads (3, 3, 2, 2).
    public let beadSegments: Int

    /// The four rows, tiers 0 … 3 in order: (bevel, sphere, capsule, ring, arc, bead) = (3, 6, 3, 24, 6, 3),
    /// (2, 5, 3, 24, 4, 3), (2, 4, 2, 12, 3, 2), (1, 3, 2, 12, 2, 2). Cost: O(1). Deterministic.
    public static let table: [BloomSceneDetail] = [
        BloomSceneDetail(tier: 0, bevelSegments: 3, sphereSegments: 6, capsuleSegments: 3, ringSegments: 24,
                         arcSteps: 6, beadSegments: 3),
        BloomSceneDetail(tier: 1, bevelSegments: 2, sphereSegments: 5, capsuleSegments: 3, ringSegments: 24,
                         arcSteps: 4, beadSegments: 3),
        BloomSceneDetail(tier: 2, bevelSegments: 2, sphereSegments: 4, capsuleSegments: 2, ringSegments: 12,
                         arcSteps: 3, beadSegments: 2),
        BloomSceneDetail(tier: 3, bevelSegments: 1, sphereSegments: 3, capsuleSegments: 2, ringSegments: 12,
                         arcSteps: 2, beadSegments: 2),
    ]

    /// A row; values are not checked. Cost: O(1). Deterministic.
    init(tier: Int, bevelSegments: Int, sphereSegments: Int, capsuleSegments: Int, ringSegments: Int, arcSteps: Int,
         beadSegments: Int) {
        self.tier = tier
        self.bevelSegments = bevelSegments
        self.sphereSegments = sphereSegments
        self.capsuleSegments = capsuleSegments
        self.ringSegments = ringSegments
        self.arcSteps = arcSteps
        self.beadSegments = beadSegments
    }
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g21.scene".
///
/// Range: five cases; the first bad input wins (tier, then tick, then the board checks of `isBoard` split by reason).
/// Cost: O(1). Deterministic.
public enum PhaseGardenSceneError: ReasonCodedError, SceneBudgetFailure, Sendable, Equatable {
    /// The tier is outside 0 … 3 (also a detail row outside 0 … 3 for the probe's seams).
    case tier(Int)
    /// The tick is outside 0 … horizon.
    case tick(Int)
    /// The gust loop is not a board: "slots", then per slot "slot <s>", then per locked slot "locked <s>".
    case gusts(reason: String)
    /// Even row 3 exceeds the requested tier's budget: the tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not closed: "<kind> <index>" or "scene", and the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g21.scene". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g21.scene" }
}

/// The compiled scene of one level at one gust loop, tick and tier: an immutable value.
///
/// Range: 7 … 13 parts in the order ground, loop, pollen (with links), flowers, trails, cursor, verdict (when the
/// physical judgement is synced or wilted). Cost: its meshes. Deterministic: equal inputs give equal snapshots.
public struct BloomSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (64 hex characters).
    public let fingerprint: String
    /// The gust loop compiled (a board of the level).
    public let gusts: GustLoop
    /// The shown tick, 0 … horizon.
    public let tick: Int
    /// The requested tier, 0 … 3.
    public let tier: Int
    /// The detail row used, tier … 3 (larger than `tier` after a step-down).
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [BloomScenePart]
    /// One trail record per flower, in flower order.
    public let trails: [BloomTrailRecord]
    /// One flower record per flower at the shown tick, in flower order.
    public let flowers: [BloomFlowerRecord]
    /// The verdict part's records ("synced:<T>+<hold>" or "wilted:<t>:<f>"); nil when unsynced.
    public let verdict: String?
    /// `PhaseGardenRun.readoutHash(level, gusts)`: 64 hex characters.
    public let readout: String
    /// `PhaseGardenRun.judge(level, gusts).canonicalText` ("impossible" on a certified level).
    public let judgement: String
    /// The vertices of the batch plan of the row used.
    public let vertexCount: Int
    /// The draw calls of the batch plan of the row used (one per part).
    public let drawCalls: Int
    /// The centre of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsCentre: Vec3
    /// The radius of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsRadius: Double

    /// The records text: per part "<kind> <index> <records>\n", then "readout <hex>\n" and "judgement <text>\n" (no
    /// mesh and no float). Cost: O(records). Deterministic.
    public var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n" }
        return text + closingLines
    }

    /// SHA-256 hex of `recordsText`: equal on every tier and platform. Cost: O(records). Deterministic.
    public var recordsDigest: String {
        StableHash.sha256Hex(Array(recordsText.utf8))
    }

    /// SHA-256 hex of the scene text: "pg-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest>
    /// <records>\n", then "readout <hex>\n" and "judgement <text>\n". Cost: O(vertices). Deterministic.
    public var digest: String {
        var text: String = "pg-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        return StableHash.sha256Hex(Array((text + closingLines).utf8))
    }

    /// The two lines that close the records and the scene text. Cost: O(1). Deterministic.
    var closingLines: String {
        "readout \(readout)\njudgement \(judgement)\n"
    }

    /// A snapshot; values are not checked (the scene cache builds them). Cost: O(1). Deterministic.
    init(fingerprint: String, gusts: GustLoop, tick: Int, tier: Int, detailTier: Int, parts: [BloomScenePart],
         trails: [BloomTrailRecord], flowers: [BloomFlowerRecord], verdict: String?, readout: String,
         judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.fingerprint = fingerprint
        self.gusts = gusts
        self.tick = tick
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.trails = trails
        self.flowers = flowers
        self.verdict = verdict
        self.readout = readout
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}

/// A part's identity across snapshots of one level: its kind and index (the key of the shared part drawing).
///
/// Range: unique within a snapshot. Cost: O(1). Deterministic.
public struct BloomPartKey: Hashable, Sendable {
    /// The part's kind.
    public let kind: BloomPartKind
    /// The part's index: the flower for flower and trail parts, 0 otherwise.
    public let index: Int

    /// The key of the part of `kind` at `index`; values are not checked. Cost: O(1). Deterministic.
    public init(kind: BloomPartKind, index: Int) {
        self.kind = kind
        self.index = index
    }
}
