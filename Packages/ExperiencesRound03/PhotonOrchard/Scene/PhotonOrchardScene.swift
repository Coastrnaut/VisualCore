// PhotonOrchardScene — feature R03-G17-04 T-R03G1704-010 (agent B) (FR-R03G1704-001, 011; data-model.md; research D3,
// D6; contract specs/r03-g17-04-procedural-geometry-scene-compiler/contracts/scene.md §3). The value types of a
// compiled Photon Orchard scene: the part kinds and colour roles, the beam, prism and fruit records, one world-space
// part with its records text, the tier detail table, the scene errors and the immutable scene snapshot with its
// bounding sphere, records text, records digest and scene digest.
//
// A snapshot is a pure value: the parts of one (level, setting, tier) in the order ground 0, foliage 0 (only when the
// level has leaves), emitters 0, prism 0 … P − 1, fruits 0, beam 0 … E − 1, flares 0 (only when a fruit is reached);
// each mesh already in world coordinates (identity model matrix); per beam its cells entered, end, final hue and the
// prisms its drawn chain bends at; per prism its cell, direction, shift, pin and entries; per fruit its target, state
// and arriving hues; the judgement text (`PhotonOrchardField.judge(level, setting).canonicalText`); the detail row
// actually used (at least the requested tier); the batch plan's vertex and draw-call counts; the bounding sphere of
// every part position (`MeshBounds.sphere(enclosing:)`); and the records digest and scene digest of research D3,
// computed when read. Nothing here reads time, randomness, GPU state or UIKit.
import PhotonOrchardCore
import VisualCoreMath
import VisualCoreScenes

/// The kind of a scene part; the raw value is the kind's name in the records text, the scene digest and a mesh
/// refusal ("ground" … "flares").
///
/// Range: the seven cases in part order: ground, foliage (only when the level has leaves), emitters, prisms 0 … P − 1,
/// fruits, beams 0 … E − 1, flares (only when a fruit is reached). Cost: O(1). Deterministic.
public enum PhotonPartKind: String, Sendable, CaseIterable {
    /// The ground slab under the lattice (depends on the level only).
    case ground
    /// One leaf tuft per leaf, merged (depends on the level only).
    case foliage
    /// One lantern, hue badge and mark row per emitter, merged (depends on the level and detail row only).
    case emitters
    /// One prism's glass body and its direction pointer, merged.
    case prism
    /// One crystal, target badge and mark row per fruit, merged (depends on the level and detail row only).
    case fruits
    /// One beam's tube along its drawn chain.
    case beam
    /// One crown per reached fruit (full when ripe, broken when bruised), merged.
    case flares
}

/// The flat colour role a part is drawn with: one per part kind (the drawing owns the colours, research D8).
///
/// Range: the seven cases below; a prism part (body and pointer) carries `prism`. Cost: O(1). Deterministic.
public enum PhotonColorRole: Sendable, Equatable, CaseIterable {
    /// The colour of the ground part.
    case ground
    /// The colour of the foliage part.
    case foliage
    /// The colour of the emitters part.
    case emitter
    /// The colour of every prism part.
    case prism
    /// The colour of the fruits part.
    case fruit
    /// The colour of every beam part.
    case beam
    /// The colour of the flares part.
    case flare
}

/// What the scene records of one beam: `PhotonOrchardField.trace(level, setting, emitter:)` and its drawn chain.
///
/// Range: `emitter` 0 ..< emitters; `cells` the number of cells the beam enters (the trace's path length, ≥ 0);
/// `finalHue` 0 … 11; `bends` the prisms the drawn chain bends at, in order, at most 8, each at most once.
/// Cost: O(1). Deterministic.
public struct PhotonBeamRecord: Sendable, Equatable {
    /// The emitter the beam comes from, 0 ..< emitters.
    public let emitter: Int
    /// The number of cells the beam enters (`trace(...).path.count`).
    public let cells: Int
    /// How the beam ends (`trace(...).end`).
    public let end: BeamEnd
    /// The beam's hue when it ends, 0 … 11 (`readout(...).beams[e].finalHue.rawValue`).
    public let finalHue: Int
    /// The prisms the drawn chain bends at, in order (research D4).
    public let bends: [Int]

    /// The record text "<cells>><end text>h<finalHue>:<bends joined by ,>" (research D3). Cost: O(bends).
    /// Deterministic.
    public var text: String {
        "\(cells)>\(end.text)h\(finalHue):" + PhotonSceneText.joined(bends, separator: ",")
    }

    /// A record; values are not checked (the compiler builds every record from the field). Cost: O(1).
    init(emitter: Int, cells: Int, end: BeamEnd, finalHue: Int, bends: [Int]) {
        self.emitter = emitter
        self.cells = cells
        self.end = end
        self.finalHue = finalHue
        self.bends = bends
    }
}

/// What the scene records of one prism at a setting.
///
/// Range: `prism` 0 ..< prisms; `cell` the level's prism cell; `direction` the setting's direction 0 … 5 (a raw
/// `LatticeAxis`); `shift` 0 … 11; `pinned` iff the prism is in `level.pinned`; `entries` the number of beam path
/// cells equal to `cell` over all beams (the prism entries, a looping entry included). Cost: O(1). Deterministic.
public struct PhotonPrismRecord: Sendable, Equatable {
    /// The prism index, 0 ..< prisms.
    public let prism: Int
    /// The prism's lattice cell.
    public let cell: GridPoint
    /// The prism's direction at the setting, 0 … 5.
    public let direction: Int
    /// The prism's hue shift, 0 … 11.
    public let shift: Int
    /// Whether the prism is pinned (never turns).
    public let pinned: Bool
    /// The number of beam entries into the prism at the setting, over all beams.
    public let entries: Int

    /// The record text "<x>,<y>,<z>:d<direction>s<shift>[#]:<entries>" ("#" when pinned; research D3).
    /// Cost: O(1). Deterministic.
    public var text: String {
        "\(cell.x),\(cell.y),\(cell.z):d\(direction)s\(shift)" + (pinned ? "#" : "") + ":\(entries)"
    }

    /// A record; values are not checked (the compiler builds every record from the field). Cost: O(1).
    init(prism: Int, cell: GridPoint, direction: Int, shift: Int, pinned: Bool, entries: Int) {
        self.prism = prism
        self.cell = cell
        self.direction = direction
        self.shift = shift
        self.pinned = pinned
        self.entries = entries
    }
}

/// What the scene records of one fruit: `PhotonOrchardField.readout(level, setting).fruits[fruit]`.
///
/// Range: `fruit` 0 ..< fruits; `target` 0 … 11; `arrivals` the arriving hues 0 … 11 in emitter order (empty for a
/// dark fruit). Cost: O(1). Deterministic.
public struct PhotonFruitRecord: Sendable, Equatable {
    /// The fruit index, 0 ..< fruits.
    public let fruit: Int
    /// The fruit's target hue, 0 … 11.
    public let target: Int
    /// The fruit's state at the setting: ripe, dark or bruised.
    public let state: FruitState
    /// The hues of the arriving beams, in emitter order.
    public let arrivals: [Int]

    /// The record text "<fruit>:h<target><r|d|b>[<arrivals joined by ,>]", the fruit text of the readout hash
    /// (PhotonOrchardField.swift:41–47; research D3). Cost: O(arrivals). Deterministic.
    public var text: String {
        "\(fruit):h\(target)" + PhotonSceneText.letter(state) + "[" + PhotonSceneText.joined(arrivals, separator: ",")
            + "]"
    }

    /// A record; values are not checked (the compiler builds every record from the readout). Cost: O(1).
    init(fruit: Int, target: Int, state: FruitState, arrivals: [Int]) {
        self.fruit = fruit
        self.target = target
        self.state = state
        self.arrivals = arrivals
    }
}

/// One part of a scene: a closed world-space mesh with its kind, index, colour role and records text.
///
/// Range: `index` is the prism for a prism part, the emitter for a beam part and 0 for every other kind; the mesh
/// validates closed; `records` is the part's record text of research D3 (ground "<s_x>,<s_y>,<s_z>"; foliage the leaf
/// cells joined by ";"; emitters "<e>:<x>,<y>,<z>:d<direction>h<hue>" joined by ";"; prism its prism record; fruits
/// the fruit records joined by ";"; beam its beam record; flares "<i><r|b>" per reached fruit joined by ",").
/// Cost: holding a part costs its mesh's arrays. Deterministic: equal inputs give bit-equal parts.
public struct PhotonScenePart: Sendable, Equatable {
    /// What the part shows.
    public let kind: PhotonPartKind
    /// The prism (prism part), the emitter (beam part) or 0 (every other kind).
    public let index: Int
    /// The flat colour role the part is drawn with.
    public let role: PhotonColorRole
    /// The mesh in world coordinates, drawn with the identity model matrix.
    public let mesh: Mesh
    /// The part's records text (research D3), integers only.
    public let records: String

    /// A part; values are not checked (the compiler builds and validates every part). Cost: O(1).
    init(kind: PhotonPartKind, index: Int, role: PhotonColorRole, mesh: Mesh, records: String) {
        self.kind = kind
        self.index = index
        self.role = role
        self.mesh = mesh
        self.records = records
    }
}

/// One row of the tier detail table (research D6): the tessellation used for a quality tier. Lanterns, badges, marks,
/// prisms, pointers, crystals, tubes, bends, crowns and parts are never dropped; glyph, leaf, prism and ground
/// outlines are never reduced and fruit crystals keep 3 sphere segments on every row; only the tessellation changes.
///
/// Range: `tier` 0 … 3; every count is positive and within the shared builders' ranges (bevel segments 1 … 16, sphere
/// segments ≥ 2, tube sides 3 … 256, elbow samples ≥ 1, annular steps ≥ 1). Cost: O(1). Deterministic: the table is
/// constant.
public struct PhotonSceneDetail: Sendable, Equatable {
    /// The quality tier this row belongs to, 0 (highest) … 3 (lowest).
    public let tier: Int
    /// Bevel steps of every lantern and pinned pointer's bevelled cube (3, 2, 2, 1).
    public let bevelSegments: Int
    /// Hemisphere arc steps of every turnable pointer and glyph mark sphere (6, 5, 4, 3).
    public let sphereSegments: Int
    /// Sides around every beam tube (10, 8, 6, 4).
    public let tubeSides: Int
    /// Bézier segments K of every bend's elbow: a bend adds K + 1 tube points (8, 6, 4, 2).
    public let elbowSamples: Int
    /// Arc steps of every crown sector (3, 2, 2, 1).
    public let crownSteps: Int

    /// The four rows, tiers 0 … 3 in order (research D6; spec clarification 3). Cost: O(1). Deterministic.
    public static let table: [PhotonSceneDetail] = [
        PhotonSceneDetail(tier: 0, bevelSegments: 3, sphereSegments: 6, tubeSides: 10, elbowSamples: 8, crownSteps: 3),
        PhotonSceneDetail(tier: 1, bevelSegments: 2, sphereSegments: 5, tubeSides: 8, elbowSamples: 6, crownSteps: 2),
        PhotonSceneDetail(tier: 2, bevelSegments: 2, sphereSegments: 4, tubeSides: 6, elbowSamples: 4, crownSteps: 2),
        PhotonSceneDetail(tier: 3, bevelSegments: 1, sphereSegments: 3, tubeSides: 4, elbowSamples: 2, crownSteps: 1),
    ]

    /// A row; values are not checked (only the table builds rows). Cost: O(1).
    init(tier: Int, bevelSegments: Int, sphereSegments: Int, tubeSides: Int, elbowSamples: Int, crownSteps: Int) {
        self.tier = tier
        self.bevelSegments = bevelSegments
        self.sphereSegments = sphereSegments
        self.tubeSides = tubeSides
        self.elbowSamples = elbowSamples
        self.crownSteps = crownSteps
    }
}

/// Why a scene could not be compiled. Every case carries the reason code "r3-g17.scene".
///
/// Range: the four cases below; the first bad input is reported in the order of research D5 (tier, then the board
/// test with the first failing reason). Cost: O(1). Deterministic: equal inputs give equal errors. Its
/// `mesh(part:reason:)` and `budget(tier:vertices:)` cases witness `SceneBudgetFailure`, so the shared
/// `SceneMeshBuild` and `SceneRowPlan` report in it.
public enum PhotonOrchardSceneError: Error, Sendable, Equatable, SceneBudgetFailure {
    /// The tier is outside 0 … 3 (the value found; a detail row outside 0 … 3 for the probe's pieces).
    case tier(Int)
    /// The setting is not a board of the level (`PhotonOrchardPuzzle.isBoard` false); the reason is the first failing
    /// check: "directions count", then per prism in index order "direction <k>" (outside 0 … 5), then per pinned
    /// prism in the level's order "pinned <k>" (moved from its level direction).
    case setting(reason: String)
    /// Even tier 3's detail exceeds the requested tier's budget: the requested tier and the vertices of that attempt.
    case budget(tier: Int, vertices: Int)
    /// A part's mesh could not be built or is not a valid closed mesh, or a beam's path disagrees with the level: the
    /// part ("<kind> <index>", or "scene" for a batch-plan failure) and the first line of the reason.
    case mesh(part: String, reason: String)

    /// The stable reason code of every case: "r3-g17.scene". Cost: O(1). Deterministic.
    public var reasonCode: String {
        "r3-g17.scene"
    }
}

/// The compiled scene of one level at one setting and tier: an immutable value.
///
/// Range: `parts` ordered ground 0, foliage 0 (only when the level has leaves), emitters 0, prism 0 … P − 1, fruits 0,
/// beam 0 … E − 1, flares 0 (only when a fruit is reached), 5 … 17 parts; `beams` one record per emitter, `prisms` one
/// per prism, `fruits` one per fruit, each in index order; `detailTier` in `tier` … 3; `vertexCount` and `drawCalls`
/// within the requested tier's "Chromatic logic" budget; `boundsRadius` ≥ 0. Cost: holding a snapshot costs its
/// meshes. Deterministic: equal inputs give equal snapshots on every platform.
public struct PhotonSceneSnapshot: Sendable, Equatable {
    /// The level's fingerprint (`PhotonOrchardLevel.fingerprint`).
    public let levelFingerprint: String
    /// The setting the scene shows: a board of the level.
    public let setting: PhotonSetting
    /// The requested quality tier, 0 … 3.
    public let tier: Int
    /// The detail row actually used, `tier` … 3 (above `tier` only after a budget fallback).
    public let detailTier: Int
    /// The parts: ground, foliage (when present), emitters, prisms, fruits, beams, flares (when present).
    public let parts: [PhotonScenePart]
    /// One record per beam in emitter order.
    public let beams: [PhotonBeamRecord]
    /// One record per prism in prism order.
    public let prisms: [PhotonPrismRecord]
    /// One record per fruit in fruit order.
    public let fruits: [PhotonFruitRecord]
    /// The judgement text, `PhotonOrchardField.judge(level, setting).canonicalText`.
    public let judgement: String
    /// The batch plan's submitted vertices (Σ mesh vertices, one instance per part).
    public let vertexCount: Int
    /// The batch plan's draw calls (one per part).
    public let drawCalls: Int
    /// The centre of the scene's bounding sphere: the midpoint of the axis-aligned box of every part position.
    public let boundsCentre: Vec3
    /// The radius of the scene's bounding sphere: the largest distance of a part position from `boundsCentre`.
    public let boundsRadius: Double

    /// The records digest (research D3): SHA-256 hex of the UTF-8 of `recordsText` (one line per part "<kind> <index>
    /// <records>\n", then "judgement <text>\n"); equal to the independent model's `records_digest`.
    ///
    /// Cost: computed on each read, O(records). Deterministic: equal records give equal digests on every platform.
    public var recordsDigest: String {
        StableHash.sha256Hex(Array(recordsText.utf8))
    }

    /// The scene digest (research D3): SHA-256 hex of the UTF-8 text "po-scene 1\n<tier> <detailTier>\n", one line
    /// per part "<kind> <index> <mesh digest> <records>\n", then "judgement <text>\n".
    ///
    /// Cost: computed on each read, O(Σ mesh vertices) for the mesh digests (never needed to draw a frame, so a
    /// compile does not pay it). Deterministic: equal parts and records give equal digests on every platform.
    public var digest: String {
        var text: String = "po-scene 1\n\(tier) \(detailTier)\n"
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) \(part.mesh.digest) " + part.records + "\n"
        }
        text += "judgement \(judgement)\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// A snapshot; values are not checked (only the compiler builds snapshots). Cost: O(1).
    init(levelFingerprint: String, setting: PhotonSetting, tier: Int, detailTier: Int, parts: [PhotonScenePart],
         beams: [PhotonBeamRecord], prisms: [PhotonPrismRecord], fruits: [PhotonFruitRecord], judgement: String,
         vertexCount: Int, drawCalls: Int, boundsCentre: Vec3, boundsRadius: Double) {
        self.levelFingerprint = levelFingerprint
        self.setting = setting
        self.tier = tier
        self.detailTier = detailTier
        self.parts = parts
        self.beams = beams
        self.prisms = prisms
        self.fruits = fruits
        self.judgement = judgement
        self.vertexCount = vertexCount
        self.drawCalls = drawCalls
        self.boundsCentre = boundsCentre
        self.boundsRadius = boundsRadius
    }
}

extension PhotonSceneSnapshot {
    /// The records text (research D3): one line per part "<kind> <index> <records>\n", then "judgement <text>\n"; the
    /// model's `records_text`, hashed by `recordsDigest`.
    ///
    /// Cost: computed on each read, O(records). Deterministic.
    var recordsText: String {
        var text: String = ""
        for part in parts {
            text += "\(part.kind.rawValue) \(part.index) " + part.records + "\n"
        }
        text += "judgement \(judgement)\n"
        return text
    }
}

/// The integer texts of the records (research D3). A namespace; no state.
enum PhotonSceneText {
    /// `values` as decimal integers joined by `separator` ("" for no value). Cost: O(count). Deterministic.
    static func joined(_ values: [Int], separator: String) -> String {
        var texts: [String] = []
        texts.reserveCapacity(values.count)
        for value in values { texts.append(String(value)) }
        return texts.joined(separator: separator)
    }

    /// The state letter of the readout hash: "r" ripe, "d" dark, "b" bruised. Cost: O(1). Deterministic.
    static func letter(_ state: FruitState) -> String {
        switch state {
        case .ripe: return "r"
        case .dark: return "d"
        case .bruised: return "b"
        }
    }

    /// A lattice cell as "<x>,<y>,<z>". Cost: O(1). Deterministic.
    static func cell(_ point: GridPoint) -> String {
        "\(point.x),\(point.y),\(point.z)"
    }
}
