// PendulumTimeglassScene — feature R03-G19-04 T-R03G1904-010 (FR-R03G1904-001, 007, 011; research D3; contract
// specs/r03-g19-04-procedural-geometry-scene-compiler/contracts/scene.md §3). The value types of a compiled
// Pendulum Timeglass scene: part kinds and colour roles, the echo and pendulum records, one world-space part with its
// records text, the tier detail table, the scene errors and the immutable snapshot with its records and digests. No
// mesh code. Every integer list of the records is joined by the shared `CurriculumText.joined` (no private joiner);
// `TimeglassSceneText` keeps the held-flag text only.
import PendulumTimeglassCore
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The kind of a scene part, in scene order; the raw value is the kind's name in the records text, the digests and a
/// mesh refusal.
///
/// Range: nine kinds. Cost: O(1). Deterministic.
public enum TimeglassPartKind: String, Sendable, CaseIterable {
    /// The bed under the line, the echoes and the dials (level only).
    case ground
    /// The beam every pivot hangs from (level only).
    case frame
    /// One glyph badge per pendulum on its mark at the present plane (level only).
    case marks
    /// The rails at the target window's first and last ticks (level only).
    case window
    /// One pendulum's timeline buffer: a ring of loop slots, tall where the slot holds it, and its glyph.
    case dial
    /// One pendulum's motion echoes at ticks 0 … horizon: a sphere where it moved, a box where it was held.
    case echoes
    /// One pendulum at the shown tick: shadow, rod, bob (a cube when locked) and glyph tag.
    case pendulum
    /// The shown tick across the echoes and its slot pointer on every dial.
    case cursor
    /// The physical judgement: synced rings on every mark, or the contact frame (absent when unsynced).
    case verdict
}

/// The colour role of a part, one per kind; the drawing maps each to a linear RGBA colour.
///
/// Range: nine roles. Cost: O(1). Deterministic.
public enum TimeglassColorRole: Sendable, Equatable, CaseIterable {
    /// The bed.
    case ground
    /// The beam.
    case frame
    /// The mark badges.
    case mark
    /// The window rails.
    case window
    /// The dials.
    case dial
    /// The echoes.
    case echo
    /// The pendulums.
    case pendulum
    /// The cursor.
    case cursor
    /// The verdict.
    case verdict
}

/// One pendulum's run as its echoes part records it: the position at every tick 0 … horizon and whether it was held
/// during the step into each tick 1 … horizon (`TimeglassTick.held`, slot (t − 1) mod loop).
///
/// Range: horizon + 1 positions and horizon flags. Cost: O(horizon). Deterministic.
public struct TimeglassEchoRecord: Sendable, Equatable {
    /// The pendulum index, 0 ..< pendulum count.
    public let pendulum: Int
    /// The bob's position at every tick 0 … horizon (horizon + 1 values).
    public let positions: [Int]
    /// The held flag of every tick 1 … horizon (horizon values).
    public let held: [Bool]

    /// "x0,x1,…|h1h2…": the positions joined by "," (`CurriculumText.joined`), "|", each held flag "1" or "0".
    /// Cost: O(horizon). Deterministic.
    public var text: String {
        CurriculumText.joined(positions) + "|" + TimeglassSceneText.flags(held)
    }

    /// A record; values are not checked. Cost: O(1).
    init(pendulum: Int, positions: [Int], held: [Bool]) {
        self.pendulum = pendulum
        self.positions = positions
        self.held = held
    }
}

/// One pendulum at the shown tick as its pendulum part records it.
///
/// Range: integer positions on the line. Cost: O(1). Deterministic.
public struct TimeglassPendulumRecord: Sendable, Equatable {
    /// The pendulum index, 0 ..< pendulum count.
    public let pendulum: Int
    /// The level's pivot position of the pendulum.
    public let pivot: Int
    /// The bob's position at the shown tick.
    public let position: Int
    /// Whether the pendulum is in the level's locked list (a cube bob).
    public let locked: Bool
    /// Whether the bob stands on its mark at the shown tick.
    public let onMark: Bool

    /// "<pivot>,<x>", then "l" when locked and "m" when on its mark. Cost: O(1). Deterministic.
    public var text: String {
        "\(pivot),\(position)" + (locked ? "l" : "") + (onMark ? "m" : "")
    }

    /// A record; values are not checked. Cost: O(1).
    init(pendulum: Int, pivot: Int, position: Int, locked: Bool, onMark: Bool) {
        self.pendulum = pendulum
        self.pivot = pivot
        self.position = position
        self.locked = locked
        self.onMark = onMark
    }
}

/// One part of a scene: a closed, validated world-space mesh with its kind, index, colour role and records text.
///
/// Range: `index` is the pendulum for dial, echoes and pendulum parts and 0 otherwise. Cost: its mesh.
/// Deterministic.
public struct TimeglassScenePart: Sendable, Equatable {
    /// The part kind.
    public let kind: TimeglassPartKind
    /// The pendulum index for dial, echoes and pendulum parts; 0 for every other kind.
    public let index: Int
    /// The colour role (one per kind).
    public let role: TimeglassColorRole
    /// The closed, validated world-space mesh.
    public let mesh: Mesh
    /// The part's records text (integers and flags only; data-model.md, records per kind).
    public let records: String

    /// A part; values are not checked. Cost: O(1).
    init(kind: TimeglassPartKind, index: Int, role: TimeglassColorRole, mesh: Mesh, records: String) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
        self.records = records
    }
}

/// The geometric detail of one detail row (research D6).
///
/// Range: rows 0 … 3, finest first. Cost: O(1). Deterministic.
public struct TimeglassSceneDetail: Sendable, Equatable {
    /// The row, 0 … 3.
    public let tier: Int
    /// Bevel segments of the beam, the rails and the locked bobs (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Sphere segments of the free bobs (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Arc steps per hemisphere of the rods and the cursor (3, 3, 2, 2).
    public let capsuleSegments: Int
    /// Segments of the shadow discs and the synced rings (24, 18, 12, 8).
    public let ringSegments: Int
    /// Arc steps per dial sector (6, 4, 3, 2).
    public let arcSteps: Int
    /// Sphere segments of the moving echoes and the dial pointers (3, 3, 2, 2).
    public let echoSegments: Int

    /// The four rows, tiers 0 … 3 in order: (bevel, sphere, capsule, ring, arc, echo) = (3, 6, 3, 24, 6, 3),
    /// (2, 5, 3, 18, 4, 3), (2, 4, 2, 12, 3, 2), (1, 3, 2, 8, 2, 2). Cost: O(1). Deterministic.
    public static let table: [TimeglassSceneDetail] = [
        TimeglassSceneDetail(tier: 0, bevelSegments: 3, sphereSegments: 6, capsuleSegments: 3, ringSegments: 24,
                             arcSteps: 6, echoSegments: 3),
        TimeglassSceneDetail(tier: 1, bevelSegments: 2, sphereSegments: 5, capsuleSegments: 3, ringSegments: 18,
                             arcSteps: 4, echoSegments: 3),
        TimeglassSceneDetail(tier: 2, bevelSegments: 2, sphereSegments: 4, capsuleSegments: 2, ringSegments: 12,
                             arcSteps: 3, echoSegments: 2),
        TimeglassSceneDetail(tier: 3, bevelSegments: 1, sphereSegments: 3, capsuleSegments: 2, ringSegments: 8,
                             arcSteps: 2, echoSegments: 2),
    ]

    /// A row; values are not checked. Cost: O(1).
    init(tier: Int, bevelSegments: Int, sphereSegments: Int, capsuleSegments: Int, ringSegments: Int, arcSteps: Int,
         echoSegments: Int) {
        self.tier = tier
        self.bevelSegments = bevelSegments
        self.sphereSegments = sphereSegments
        self.capsuleSegments = capsuleSegments
        self.ringSegments = ringSegments
        self.arcSteps = arcSteps
        self.echoSegments = echoSegments
    }
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g19.scene".
///
/// Range: five cases; the first bad input wins (tier, then tick, then the board checks of `isBoard` split by reason).
/// Cost: O(1). Deterministic.
public enum PendulumTimeglassSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (also a detail row outside 0 … 3 for the probe's seams).
    case tier(Int)
    /// The tick is outside 0 … horizon.
    case tick(Int)
    /// The schedule is not a board: "slots", then per slot "slot <s>", then per locked pendulum "locked <k>".
    case schedule(reason: String)
    /// Even row 3 exceeds the requested tier's budget: the tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not closed: "<kind> <index>" or "scene", and the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g19.scene". Cost: O(1).
    public var reasonCode: String {
        "r3-g19.scene"
    }
}

/// The compiled scene of one level at one schedule, tick and tier: an immutable value.
///
/// Range: 8 … 18 parts in the order ground, frame, marks, window, dials, echoes, pendulums, cursor, verdict (when the
/// physical judgement is synced or contact). Cost: its meshes. Deterministic: equal inputs give equal snapshots on
/// every platform.
public struct TimeglassSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (64 hex characters).
    public let levelFingerprint: String
    /// The schedule compiled (a board of the level).
    public let schedule: TimeglassSchedule
    /// The shown tick, 0 … horizon.
    public let tick: Int
    /// The requested tier, 0 … 3.
    public let tier: Int
    /// The detail row used, tier … 3 (larger than `tier` after a step-down).
    public let detailTier: Int
    /// The parts in scene order.
    public let parts: [TimeglassScenePart]
    /// One echo record per pendulum, in pendulum order.
    public let echoes: [TimeglassEchoRecord]
    /// One pendulum record per pendulum at the shown tick, in pendulum order.
    public let pendulums: [TimeglassPendulumRecord]
    /// The verdict part's records ("synced:<t>" or "contact:<t>:<i>,<j>", "s" for a swap, "@<sum>"); nil when
    /// unsynced.
    public let verdict: String?
    /// `PendulumTimeglassRun.readoutHash(level, schedule)`: 16 hex characters.
    public let readout: String
    /// `PendulumTimeglassRun.judge(level, schedule).canonicalText`.
    public let judgement: String
    /// The vertices of the batch plan of the row used.
    public let vertexCount: Int
    /// The draw calls of the batch plan of the row used (one per part).
    public let drawCalls: Int
    /// The centre of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsCentre: Vec3
    /// The radius of `MeshBounds.sphere(enclosing:)` of the part meshes.
    public let boundsRadius: Double

    /// SHA-256 hex of the records text: per part "<kind> <index> <records>\n", then "readout <hex>\n" and
    /// "judgement <text>\n". Cost: O(records). Deterministic.
    public var recordsDigest: String {
        StableHash.sha256Hex(Array(recordsText.utf8))
    }

    /// SHA-256 hex of the scene text: "pt-scene 1\n<tier> <detailTier>\n", per part "<kind> <index> <mesh digest>
    /// <records>\n", then "readout <hex>\n" and "judgement <text>\n". Cost: O(vertices). Deterministic.
    public var digest: String {
        var text: String = "pt-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        text += "readout \(readout)\njudgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// A snapshot; values are not checked (the compiler builds them). Cost: O(1).
    init(levelFingerprint: String, schedule: TimeglassSchedule, tick: Int, tier: Int, detailTier: Int,
         parts: [TimeglassScenePart], echoes: [TimeglassEchoRecord], pendulums: [TimeglassPendulumRecord],
         verdict: String?, readout: String, judgement: String, vertexCount: Int, drawCalls: Int, boundsCentre: Vec3,
         boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.schedule = schedule
        self.tick = tick
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.echoes = echoes
        self.pendulums = pendulums
        self.verdict = verdict
        self.readout = readout
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}

extension TimeglassSceneSnapshot {
    /// The records text: per part "<kind> <index> <records>\n", "readout <hex>\n", "judgement <text>\n" (no mesh
    /// and no float). Cost: O(records). Deterministic.
    var recordsText: String {
        var text: String = ""
        for part in parts { text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n" }
        text += "readout \(readout)\njudgement \(judgement)\n"
        return text
    }
}

/// The records' held-flag text (integer lists use the shared `CurriculumText.joined`). A namespace; no state.
enum TimeglassSceneText {
    /// Each flag as "1" (true) or "0" (false), concatenated; "" for none. Cost: O(n). Deterministic.
    static func flags(_ values: [Bool]) -> String {
        var text: String = ""
        for value in values { text += value ? "1" : "0" }
        return text
    }
}
