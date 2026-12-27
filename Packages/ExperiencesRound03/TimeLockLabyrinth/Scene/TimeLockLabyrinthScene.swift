// TimeLockLabyrinthScene — feature R03-G20-04 T-R03G2004-016, 019, 026 (FR-R03G2004-001, 008, 011, 012; contract
// specs/r03-g20-04-procedural-geometry-scene-compiler/contracts/scene.md §3; data-model.md §2, §3). The value types of
// a compiled Time-Lock Labyrinth scene: part kinds and colour roles, the path and sentinel records, one world-space
// part with its records text, the tier detail table, the scene errors and the immutable snapshot with its records and
// digests. No mesh code. Every integer list of the records is joined by the shared `CurriculumText.joined`.
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The kind of a scene part, in scene order; the raw value is the kind's word in the records text, the digests and a
/// mesh refusal.
///
/// Range: eleven kinds. Cost: O(1). Deterministic.
public enum LabyrinthPartKind: String, Sendable, CaseIterable {
    /// The bed under the grid (level only).
    case ground
    /// One tile per route cell, a diamond on the entry, a ring around the exit (level only).
    case route
    /// One rail and one glyph badge per sentinel (level only).
    case corridors
    /// One gate's frame at the shown tick, with its panel when the shown slot is closed.
    case door
    /// One gate's loop as a ring of slots with a hub: a sphere when free, a cube when locked.
    case dial
    /// The traveler's run, one echo per tick: a sphere where it moved, a box where it waited.
    case path
    /// One sentinel's run, one glyph prism per tick (level only).
    case sweep
    /// The traveler at the shown tick.
    case traveler
    /// One sentinel at the shown tick with its glyph tag.
    case sentinel
    /// The rail at the shown tick's height and the slot pointer of every dial.
    case cursor
    /// The physical judgement: escape rings or the square contact frame (absent when stranded).
    case verdict
}

/// The colour role of a part, one per kind; the drawing maps each to a linear RGBA colour.
///
/// Range: eleven roles. Cost: O(1). Deterministic.
public enum LabyrinthColorRole: Sendable, Equatable, CaseIterable {
    /// The bed.
    case ground
    /// The route tiles and the exit ring.
    case route
    /// The sentinels' rails and badges.
    case corridor
    /// The gates' frames and panels.
    case door
    /// The gates' loops.
    case dial
    /// The traveler's echoes.
    case path
    /// The sentinels' echoes.
    case sweep
    /// The traveler.
    case traveler
    /// The sentinels.
    case sentinel
    /// The cursor.
    case cursor
    /// The verdict.
    case verdict
}

/// The traveler's whole run as the path part records it.
///
/// Range: horizon + 1 route indices and cells, horizon wait flags. Cost: O(horizon). Deterministic.
public struct LabyrinthPathRecord: Sendable, Equatable {
    /// The route index at every tick 0 … horizon.
    public let indices: [Int]
    /// The cell at every tick 0 … horizon (`route[index]`).
    public let cells: [Int]
    /// Whether the traveler waited during the step into tick t, for ticks 1 … horizon (`LabyrinthTick.waited`; tick 0
    /// has no step into it, so `waited[t − 1]` belongs to tick t).
    public let waited: [Bool]

    /// "i0,i1,…|w1w2…": the route indices joined by "," (`CurriculumText.joined`), "|", the wait flags as 1 and 0 in
    /// tick order. Cost: O(horizon). Deterministic.
    public var text: String {
        CurriculumText.joined(indices) + "|" + waited.map { $0 ? "1" : "0" }.joined()
    }
}

/// One sentinel at the shown tick as its part records it.
///
/// Range: offset −amplitude … amplitude (at most ±4), a cell of its corridor. Cost: O(1). Deterministic.
public struct LabyrinthSentinelRecord: Sendable, Equatable {
    /// The sentinel index, 0 ..< sentinel count.
    public let sentinel: Int
    /// The offset from its pivot along its axis.
    public let offset: Int
    /// The cell it stands on.
    public let cell: Int

    /// "<offset>,<cell>". Cost: O(1). Deterministic.
    public var text: String {
        CurriculumText.joined([offset, cell])
    }
}

/// One part of a scene: a closed, validated world-space mesh with its kind, index, colour role and records text.
///
/// Range: `index` is the gate for doors and dials, the sentinel for sweeps and sentinels, 0 otherwise. Cost: its mesh.
/// Deterministic.
public struct LabyrinthScenePart: Sendable, Equatable {
    /// The part kind.
    public let kind: LabyrinthPartKind
    /// The gate of a door or dial, the sentinel of a sweep or sentinel; 0 for every other kind.
    public let index: Int
    /// The colour role (one per kind).
    public let role: LabyrinthColorRole
    /// The closed, validated world-space mesh.
    public let mesh: Mesh
    /// The part's records text (integers and flags only; data-model.md §3).
    public let records: String
}

/// The geometric detail of one detail row.
///
/// Range: rows 0 … 3, finest first. Cost: O(1). Deterministic.
public struct LabyrinthSceneDetail: Sendable, Equatable {
    /// The row, 0 … 3.
    public let tier: Int
    /// Bevel segments of the doors, the locked hubs and the sentinels (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Sphere segments of the traveler (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Arc steps per hemisphere of the cursor's capsule (3, 3, 2, 2).
    public let capsuleSegments: Int
    /// Segments of the exit ring and the escape rings (24, 18, 12, 8).
    public let ringSegments: Int
    /// Arc steps per dial sector (6, 4, 3, 2).
    public let arcSteps: Int
    /// Sphere segments of the path echoes, the free hubs and the pointers (3, 3, 2, 2).
    public let echoSegments: Int

    /// The four rows, tiers 0 … 3 in order: (bevel, sphere, capsule, ring, arc, echo) = (3, 6, 3, 24, 6, 3),
    /// (2, 5, 3, 18, 4, 3), (2, 4, 2, 12, 3, 2), (1, 3, 2, 8, 2, 2). Cost: O(1). Deterministic.
    public static let table: [LabyrinthSceneDetail] = [
        LabyrinthSceneDetail(tier: 0, bevelSegments: 3, sphereSegments: 6, capsuleSegments: 3, ringSegments: 24,
                             arcSteps: 6, echoSegments: 3),
        LabyrinthSceneDetail(tier: 1, bevelSegments: 2, sphereSegments: 5, capsuleSegments: 3, ringSegments: 18,
                             arcSteps: 4, echoSegments: 3),
        LabyrinthSceneDetail(tier: 2, bevelSegments: 2, sphereSegments: 4, capsuleSegments: 2, ringSegments: 12,
                             arcSteps: 3, echoSegments: 2),
        LabyrinthSceneDetail(tier: 3, bevelSegments: 1, sphereSegments: 3, capsuleSegments: 2, ringSegments: 8,
                             arcSteps: 2, echoSegments: 2),
    ]
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g20.scene".
///
/// Range: five cases; the first bad input wins (tier, then tick, then the board checks of `isBoard` split by reason).
/// Cost: O(1). Deterministic.
public enum TimeLockLabyrinthSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (also a detail row outside 0 … 3 for the probe's seams).
    case tier(Int)
    /// The tick is outside 0 … horizon.
    case tick(Int)
    /// The patterns are not a board: "gates", then per gate "gate <k>", then per locked gate "locked <k>".
    case patterns(reason: String)
    /// Even row 3 exceeds the requested tier's budget: the tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not closed: "<kind> <index>" or "scene", and the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g20.scene". Cost: O(1). Deterministic.
    public var reasonCode: String { "r3-g20.scene" }
}

/// The compiled scene of one level at one pattern set, tick and tier: an immutable value.
///
/// Range: 10 … 25 parts in the order ground, route, corridors, doors, dials, path, sweeps, traveler, sentinels,
/// cursor, verdict (when the physical judgement is escaped or caught). Cost: its meshes. Deterministic: equal inputs
/// give equal snapshots.
public struct LabyrinthSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (64 hex characters).
    public let levelFingerprint: String
    /// The patterns compiled (a board of the level).
    public let patterns: LabyrinthPatterns
    /// The shown tick, 0 … horizon.
    public let tick: Int
    /// The requested tier, 0 … 3.
    public let tier: Int
    /// The detail row used, tier … 3 (larger than `tier` after a step-down).
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [LabyrinthScenePart]
    /// The traveler's whole run.
    public let path: LabyrinthPathRecord
    /// One record per sentinel at the shown tick, in sentinel order.
    public let sentinels: [LabyrinthSentinelRecord]
    /// The verdict part's records ("escaped:<a>+<hold>", "caught:<t>:<j>@<cell>" or, for a swap,
    /// "caught:<t>:<j>s@<traveler cell>,<sentinel cell>"); nil when stranded.
    public let verdict: String?
    /// `TimeLockLabyrinthRun.readoutHash`: 64 hex characters.
    public let readout: String
    /// `TimeLockLabyrinthRun.judge`'s canonical text ("impossible" on a certified level).
    public let judgement: String
    /// The vertices of the batch plan of the row used.
    public let vertexCount: Int
    /// The draw calls of the batch plan of the row used (one per part).
    public let drawCalls: Int
    /// The centre of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsCentre: Vec3
    /// The radius of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsRadius: Double

    /// SHA-256 hex of the records text (no mesh and no float): equal on every tier and platform. Cost: O(records).
    /// Deterministic.
    public var recordsDigest: String {
        StableHash.sha256Hex(Array(recordsText.utf8))
    }

    /// SHA-256 hex of the scene text: "tl-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest>
    /// <records>\n", then "readout <hex>\n" and "judgement <text>\n". Cost: O(vertices). Deterministic.
    public var digest: String {
        var text: String = "tl-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        return StableHash.sha256Hex(Array((text + closingLines).utf8))
    }
}

extension LabyrinthSceneSnapshot {
    /// The records text: per part "<kind> <index> <records>\n", then "readout <hex>\n" and "judgement <text>\n".
    /// Cost: O(records). Deterministic.
    var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n" }
        return text + closingLines
    }

    /// The two lines that close the records and the scene text. Cost: O(1). Deterministic.
    var closingLines: String {
        "readout \(readout)\njudgement \(judgement)\n"
    }
}
