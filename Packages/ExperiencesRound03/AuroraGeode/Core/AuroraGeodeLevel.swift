// AuroraGeodeLevel — feature R03-G23-01 T-R03G2301-008 (data-model.md; contract
// specs/r03-g23-01-domain-rules-normalized-action-cont/contracts/aurora-geode-core.md). An immutable, checked Aurora
// Geode level: a lattice crystal of width × height (each 4 … 10) with four corner cuts (NE, NW, SW, SE), 1 … 4 light
// sources (a strictly interior point and an aim 0 … 7 on the compass each), the locked sources (they never change),
// the target aurora mask of every facet (8 masks by compass index, bit b = band b), the edit budget (1 … 40) and the
// `certifiedImpossible` flag of negative fixtures; plus ``AuroraGeodeSource``, ``AuroraGeodeSetting`` (the puzzle
// state), ``AuroraGeodeEditKind`` and ``AuroraGeodeEdit`` (the puzzle's move).
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws an
// ``AuroraGeodeError`` whose `reasonCode` is "r3-g23." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "width, height each 4 … 10" (`size`); "cuts 4 entries (NE, NW,
// SW, SE), each 0 … min(W, H) − 2, and every side of positive length: W − NW − NE ≥ 1, W − SW − SE ≥ 1,
// H − NW − SW ≥ 1, H − NE − SE ≥ 1" (`cuts`); "sourceX, sourceY, aims equal lengths, 1 … 4 entries" (`sources`); "each
// aim 0 … 7" (`aims`); "every point strictly inside the crystal" (`positions`); "pairwise distinct points"
// (`collision`); "locked sorted, distinct, every source 0 ..< n, at most n − 1 entries" (`locked`); "targets 8
// entries by compass index, each 0 … 7, 0 on every absent facet, at least one non-zero" (`targets`); "budget 1 … 40"
// (`budget`); "the stored setting not solved" (`startSolved`, judged by ``AuroraGeodeCrystal/physicalJudge(_:_:)``,
// the single source of the judgement). `certifiedImpossible` is not checked at load (the level pipeline certifies
// it, R03-G23-02 … 03).
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `aims`, `budget`, `certifiedImpossible`, `cuts`, `height`, `id`, `locked`, `sourceX`, `sourceY`, `targets`,
// `version`, `width`; every list a flat integer array. The fingerprint is `StableHash.sha256Hex` of exactly those
// bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or
// mistyped field → "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical
// encoding of the decoded level (an unknown key, whitespace, another key order or line ending) → "encoding"
// ("noncanonical"). Modelled on Moire Observatory (R03-G22-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct AuroraGeodeError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 12 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The width or the height lies outside 4 … 10.
        case size
        /// Not 4 cuts, a cut outside 0 … min(W, H) − 2, or a side of length 0 or less.
        case cuts
        /// Source lists of unequal length, no source or more than 4.
        case sources
        /// An aim outside 0 … 7.
        case aims
        /// A source point not strictly inside the crystal (on a facet or outside).
        case positions
        /// Two sources on one point.
        case collision
        /// The locked list is unsorted, repeats, names no source, or locks every source.
        case locked
        /// Not 8 target masks, a mask outside 0 … 7, a mask on an absent facet, or every mask 0.
        case targets
        /// The budget lies outside 1 … 40.
        case budget
        /// The stored setting already solves the crystal.
        case startSolved
        /// The bytes are unreadable, miss or mistype a field, or are not the canonical encoding (decode only).
        case encoding
    }

    /// The refused rule.
    public let code: Code
    /// A short human-readable account of the refused value (for example "budget 41" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g23." + the code's raw value (for example "r3-g23.positions"). Cost: O(1).
    public var reasonCode: String { "r3-g23." + code.rawValue }
}

/// One light source: its lattice point (`x`, `y`) and its aim, a compass index 0 … 7.
///
/// Range (for a level): a strictly interior point and an aim 0 … 7; the initializer does not check, and the crystal
/// never traps on other values (contract §Malformed settings). Encodes as {"aim": …, "x": …, "y": …}. Cost: O(1).
/// Deterministic.
public struct AuroraGeodeSource: Sendable, Hashable, Codable {
    /// The column of the source's point.
    public let x: Int
    /// The row of the source's point.
    public let y: Int
    /// The aim: the compass index of the middle band (0 E, 1 NE, 2 N, 3 NW, 4 W, 5 SW, 6 S, 7 SE).
    public let aim: Int

    /// The source at (`x`, `y`) aimed `aim`, unchecked. Cost: O(1).
    public init(x: Int, y: Int, aim: Int) {
        self.x = x
        self.y = y
        self.aim = aim
    }

    /// The canonical text "<x>.<y>/<aim>" (for example "3.3/2"). Cost: O(1). Deterministic.
    public var text: String {
        String(x) + "." + String(y) + "/" + String(aim)
    }
}

/// Every source of a level, the puzzle state: one ``AuroraGeodeSource`` per source, in source order.
///
/// Range (for a level): exactly one entry per source; a locked source keeps its stored values. The initializer does
/// not check. Encodes as {"sources": […]}. Cost: O(sources). Deterministic.
public struct AuroraGeodeSetting: Sendable, Hashable, Codable {
    /// The sources, in source order.
    public let sources: [AuroraGeodeSource]

    /// The setting of `sources`, unchecked. Cost: O(1).
    public init(sources: [AuroraGeodeSource]) {
        self.sources = sources
    }

    /// The canonical text line: the sources' texts joined by "," (for example "3.3/2,3.1/5"); "" for none.
    /// Cost: O(sources). Deterministic.
    public var line: String {
        var parts: [String] = []
        for source in sources { parts.append(source.text) }
        return parts.joined(separator: ",")
    }
}

/// The two edits of a source: a new aim or one compass step of its point.
///
/// Encodes as its raw value ("turn" or "step"). Cost: O(1). Deterministic.
public enum AuroraGeodeEditKind: String, Sendable, Hashable, Codable {
    /// The source takes a new aim; its point stays.
    case turn
    /// The source moves one compass step to a neighbouring lattice point; its aim stays.
    case step
}

/// One move of the puzzle: source `source` turns to aim `direction` or steps one point along compass `direction`.
///
/// Synthesized `Codable` ({"direction": …, "kind": …, "source": …}). Cost: O(1). Deterministic.
public struct AuroraGeodeEdit: Sendable, Hashable, Codable {
    /// The source index, 0 … n − 1.
    public let source: Int
    /// A turn or a step.
    public let kind: AuroraGeodeEditKind
    /// The new aim (turn) or the compass step (step), 0 … 7.
    public let direction: Int

    /// The edit of `source` of kind `kind` with `direction`, unchecked. Cost: O(1).
    public init(source: Int, kind: AuroraGeodeEditKind, direction: Int) {
        self.source = source
        self.kind = kind
        self.direction = direction
    }
}

/// A checked Aurora Geode level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Sources are indexed in stored order; `cuts` are NE, NW, SW, SE; `targets` are indexed by compass (0 E … 7 SE).
/// `Codable`: encoding writes the stored form of the file header; decoding re-checks every rule and throws an
/// ``AuroraGeodeError``. ``decode(_:)`` additionally accepts only canonical bytes.
public struct AuroraGeodeLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The shortest side of the crystal: 4.
    public static let minSide: Int = 4
    /// The longest side of the crystal: 10.
    public static let maxSide: Int = 10
    /// The most sources: 4.
    public static let maxSources: Int = 4
    /// The directions of the compass and the possible facets: 8.
    public static let compassCount: Int = 8
    /// The bands of every source's fan: 3.
    public static let bandCount: Int = 3
    /// The largest edit budget: 40.
    public static let maxBudget: Int = 40
    /// The most settings the judgement digest walks: 8,192.
    public static let digestLimit: Int = 8_192
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32
    /// The number of corner cuts: 4 (NE, NW, SW, SE).
    static let cutCount: Int = 4
    /// The largest target mask: 7 (all three bands).
    static let maxMask: Int = 7

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The width W of the crystal, 4 … 10 (x runs 0 … W).
    public let width: Int
    /// The height H of the crystal, 4 … 10 (y runs 0 … H).
    public let height: Int
    /// The corner cuts NE, NW, SW, SE, each 0 … min(W, H) − 2; a positive cut adds that corner's bevel facet.
    public let cuts: [Int]
    /// The column of every source's stored point.
    public let sourceX: [Int]
    /// The row of every source's stored point.
    public let sourceY: [Int]
    /// The stored aim of every source, 0 … 7.
    public let aims: [Int]
    /// The locked sources, sorted and distinct, at most n − 1; they keep their stored point and aim.
    public let locked: [Int]
    /// The target aurora mask of every facet by compass index (bit b = band b), 0 … 7; 0 on absent facets.
    public let targets: [Int]
    /// The edit budget, 1 … 40: one edit per turn or step.
    public let budget: Int
    /// True only in negative fixtures: no setting solves the crystal, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(sources² + facets · sources) for the checks (at most 4 sources and 8 facets) plus one physical
    /// judgement of the start (at most 12 bands against 8 facets). Deterministic.
    /// - Throws: the first ``AuroraGeodeError`` in that order.
    public init(version: Int = AuroraGeodeLevel.schemaVersion, id: String, width: Int, height: Int, cuts: [Int],
                sourceX: [Int], sourceY: [Int], aims: [Int], locked: [Int] = [], targets: [Int], budget: Int,
                certifiedImpossible: Bool = false) throws(AuroraGeodeError) {
        guard version == Self.schemaVersion else {
            throw AuroraGeodeError(.version, detail: "version \(version)")
        }
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else {
            throw AuroraGeodeError(.id, detail: "id \(id)")
        }
        guard width >= Self.minSide, width <= Self.maxSide, height >= Self.minSide, height <= Self.maxSide else {
            throw AuroraGeodeError(.size, detail: "size \(width)x\(height)")
        }
        try Self.checkCuts(cuts, width: width, height: height)
        let planes: [HalfSpace] = AuroraGeodeCrystal.facetPlanes(width: width, height: height, cuts: cuts).map {
            $0.plane
        }
        try Self.checkSources(sourceX: sourceX, sourceY: sourceY, aims: aims, planes: planes)
        try Self.checkLocked(locked, sources: aims.count)
        try Self.checkTargets(targets, cuts: cuts)
        guard budget >= 1, budget <= Self.maxBudget else {
            throw AuroraGeodeError(.budget, detail: "budget \(budget)")
        }
        self.version = version
        self.id = id
        self.width = width
        self.height = height
        self.cuts = cuts
        self.sourceX = sourceX
        self.sourceY = sourceY
        self.aims = aims
        self.locked = locked
        self.targets = targets
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        let start: AuroraGeodeSetting = startSetting
        if AuroraGeodeCrystal.physicalJudge(self, start) == .solved {
            throw AuroraGeodeError(.startSolved, detail: "start " + start.line + " solved")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, width, height, cuts, sourceX, sourceY, aims, locked, targets, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``AuroraGeodeError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw AuroraGeodeError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      width: try container.decode(Int.self, forKey: .width),
                      height: try container.decode(Int.self, forKey: .height),
                      cuts: try container.decode([Int].self, forKey: .cuts),
                      sourceX: try container.decode([Int].self, forKey: .sourceX),
                      sourceY: try container.decode([Int].self, forKey: .sourceY),
                      aims: try container.decode([Int].self, forKey: .aims),
                      locked: try container.decode([Int].self, forKey: .locked),
                      targets: try container.decode([Int].self, forKey: .targets),
                      budget: try container.decode(Int.self, forKey: .budget),
                      certifiedImpossible: try container.decode(Bool.self, forKey: .certifiedImpossible))
    }

    /// The canonical stored form: `CanonicalJSON.data` (`.sortedKeys`, no whitespace, then one LF).
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        do {
            return try CanonicalJSON.data(self)
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level, accepting only its canonical bytes. Order: unreadable JSON, version, a
    /// missing or mistyped field, the validation order of the file header, canonical bytes.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: an ``AuroraGeodeError`` with reason code "r3-g23.encoding" (detail "unreadable" or "noncanonical"),
    ///   "r3-g23.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(AuroraGeodeError) -> AuroraGeodeLevel {
        let level: AuroraGeodeLevel
        do {
            level = try JSONDecoder().decode(AuroraGeodeLevel.self, from: data)
        } catch {
            if let refusal = error as? AuroraGeodeError { throw refusal }
            throw AuroraGeodeError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw AuroraGeodeError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The number of sources n, 1 … 4 for a checked level. Cost: O(1).
    public var sourceCount: Int {
        aims.count
    }

    /// The free sources: sources that are not locked, ascending (1 … 4 of them for a checked level).
    /// Cost: O(sources · locked). Deterministic.
    public var freeSources: [Int] {
        var result: [Int] = []
        for source in 0..<sourceCount where !locked.contains(source) { result.append(source) }
        return result
    }

    /// The start setting: the stored points and aims, in source order (pairs up to the shortest of the three lists,
    /// which are equal for a checked level). Cost: O(sources).
    public var startSetting: AuroraGeodeSetting {
        var sources: [AuroraGeodeSource] = []
        for index in 0..<min(sourceX.count, sourceY.count, aims.count) {
            sources.append(AuroraGeodeSource(x: sourceX[index], y: sourceY[index], aim: aims[index]))
        }
        return AuroraGeodeSetting(sources: sources)
    }

    // MARK: Validation

    /// Refuses the cut list ("cuts"): not 4 entries, a cut outside 0 … min(W, H) − 2, a side of length below 1.
    private static func checkCuts(_ cuts: [Int], width: Int, height: Int) throws(AuroraGeodeError) {
        guard cuts.count == cutCount else { throw AuroraGeodeError(.cuts, detail: "cuts \(cuts.count)") }
        let largest: Int = min(width, height) - 2
        for index in 0..<cutCount where cuts[index] < 0 || cuts[index] > largest {
            throw AuroraGeodeError(.cuts, detail: "cut \(index) is \(cuts[index])")
        }
        let northEast: Int = cuts[0]
        let northWest: Int = cuts[1]
        let southWest: Int = cuts[2]
        let southEast: Int = cuts[3]
        let sides: [Int] = [width - northWest - northEast, width - southWest - southEast,
                            height - northWest - southWest, height - northEast - southEast]
        for side in sides where side < 1 {
            throw AuroraGeodeError(.cuts, detail: "a side of length \(side)")
        }
    }

    /// Refuses the source lists in order: lengths ("sources"), aims ("aims"), points not strictly inside `planes`
    /// ("positions"), two sources on one point ("collision").
    private static func checkSources(sourceX: [Int], sourceY: [Int], aims: [Int],
                                     planes: [HalfSpace]) throws(AuroraGeodeError) {
        let count: Int = aims.count
        guard sourceX.count == count, sourceY.count == count else {
            throw AuroraGeodeError(.sources, detail: "lists \(sourceX.count)/\(sourceY.count)/\(count)")
        }
        guard count >= 1, count <= maxSources else { throw AuroraGeodeError(.sources, detail: "sources \(count)") }
        for index in 0..<count where aims[index] < 0 || aims[index] >= compassCount {
            throw AuroraGeodeError(.aims, detail: "s\(index) aim \(aims[index])")
        }
        for index in 0..<count {
            let point: GridPoint = GridPoint(x: sourceX[index], y: sourceY[index], z: 0)
            guard HalfSpace.isStrictlyInside(point, planes: planes) else {
                throw AuroraGeodeError(.positions, detail: "s\(index) at \(point.x).\(point.y) not inside")
            }
        }
        for later in 0..<count {
            for earlier in 0..<later
            where sourceX[earlier] == sourceX[later] && sourceY[earlier] == sourceY[later] {
                throw AuroraGeodeError(.collision, detail: "s\(earlier) and s\(later) share a point")
            }
        }
    }

    /// Refuses the locked list ("locked"): an entry not after the one before, an entry that names no source, every
    /// source locked.
    private static func checkLocked(_ locked: [Int], sources: Int) throws(AuroraGeodeError) {
        for position in 1..<max(locked.count, 1) where locked[position] <= locked[position - 1] {
            throw AuroraGeodeError(.locked, detail: "locked order")
        }
        for source in locked where source < 0 || source >= sources {
            throw AuroraGeodeError(.locked, detail: "locked \(source) is not a source")
        }
        guard locked.count < sources else { throw AuroraGeodeError(.locked, detail: "every source locked") }
    }

    /// Refuses the target masks ("targets"): not 8 entries, a mask outside 0 … 7, a non-zero mask on a facet the
    /// cuts leave absent (an uncut corner), every mask 0.
    private static func checkTargets(_ targets: [Int], cuts: [Int]) throws(AuroraGeodeError) {
        guard targets.count == compassCount else {
            throw AuroraGeodeError(.targets, detail: "targets \(targets.count)")
        }
        for index in 0..<compassCount where targets[index] < 0 || targets[index] > maxMask {
            throw AuroraGeodeError(.targets, detail: "facet \(index) mask \(targets[index])")
        }
        for index in 0..<compassCount where targets[index] != 0 && !isPresent(facet: index, cuts: cuts) {
            throw AuroraGeodeError(.targets, detail: "facet \(index) is absent")
        }
        guard targets.contains(where: { $0 != 0 }) else { throw AuroraGeodeError(.targets, detail: "no target") }
    }

    /// Whether facet `facet` (a compass index) is present under `cuts`: the four sides always, a bevel when its cut
    /// (NE 1 → cuts[0], NW 3 → cuts[1], SW 5 → cuts[2], SE 7 → cuts[3]) is positive.
    static func isPresent(facet: Int, cuts: [Int]) -> Bool {
        guard facet >= 0, facet < compassCount else { return false }
        if facet % 2 == 0 { return true }
        let cut: Int = facet / 2
        guard cut < cuts.count else { return false }
        return cuts[cut] > 0
    }
}
