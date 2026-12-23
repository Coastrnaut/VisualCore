// MoireObservatoryLevel — feature R03-G22-01 T-R03G2201-005 (data-model.md; contract
// specs/r03-g22-01-domain-rules-normalized-action-cont/contracts/moire-observatory-core.md). An immutable, checked
// Moire Observatory level: a sky of width × height points (each 2 … 12), 2 … 4 line-lattice layers (each a period of
// 2 … 6, a rotation 0 … 7 on the normal ring and an offset 0 … period − 1), the locked layers (their dials never
// change), 1 … 8 target points, 0 … 8 forbidden points, the stray allowance (0 … 8), the edit budget (1 … 40) and the
// `certifiedImpossible` flag of negative fixtures; plus ``MoirePoint``, ``MoireSetting`` (the puzzle state),
// ``MoireDial`` and ``MoireDialEdit`` (the puzzle's move).
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws a
// ``MoireObservatoryError`` whose `reasonCode` is "r3-g22." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "width, height each 2 … 12" (`sky`); "periods 2 … 4 entries,
// rotations and offsets of the same length" (`layers`); "each period 2 … 6" (`periods`); "each rotation 0 … 7"
// (`rotations`); "each offset 0 … period − 1" (`offsets`); "locked sorted, distinct, every layer 0 ..< n, at most
// n − 1 entries" (`locked`); "targetX, targetY equal lengths, 1 … 8 points inside the sky, row-major sorted,
// distinct" (`targets`); "forbiddenX, forbiddenY 0 … 8 points, the target rules, none a target" (`forbidden`);
// "allowance 0 … 8" (`allowance`); "budget 1 … 40" (`budget`); "the stored setting not solved" (`startSolved`, judged
// by ``MoireObservatorySky/physicalJudge(_:_:)``, the single source of the judgement). `certifiedImpossible` is not
// checked at load (the level pipeline certifies it, R03-G22-02 … 03).
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `allowance`, `budget`, `certifiedImpossible`, `forbiddenX`, `forbiddenY`, `height`, `id`, `locked`, `offsets`,
// `periods`, `rotations`, `targetX`, `targetY`, `version`, `width`; every list a flat integer array. The fingerprint is
// `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version
// other than 1 → "version"; a missing or mistyped field → "encoding" ("unreadable"); the validation order above; bytes
// that differ from the canonical encoding of the decoded level (an unknown key, whitespace, another key order or line
// ending) → "encoding" ("noncanonical"). Modelled on Phase Garden (R03-G21-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct MoireObservatoryError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 13 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The width or the height lies outside 2 … 12.
        case sky
        /// Fewer than 2 or more than 4 layers, or rotation and offset lists of another length than the periods.
        case layers
        /// A period outside 2 … 6.
        case periods
        /// A rotation outside 0 … 7.
        case rotations
        /// An offset outside 0 … period − 1.
        case offsets
        /// The locked list is unsorted, repeats, names no layer, or locks every layer.
        case locked
        /// Target lists of unequal length, no target or more than 8, a target outside the sky, targets not in
        /// strictly increasing row-major order.
        case targets
        /// Forbidden lists of unequal length, more than 8, a point outside the sky, points not in strictly increasing
        /// row-major order, or a forbidden point that is a target.
        case forbidden
        /// The allowance lies outside 0 … 8.
        case allowance
        /// The budget lies outside 1 … 40.
        case budget
        /// The stored setting already solves the sky.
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

    /// The stable reason code "r3-g22." + the code's raw value (for example "r3-g22.locked"). Cost: O(1).
    public var reasonCode: String { "r3-g22." + code.rawValue }
}

/// A point of the sky: column `x` and row `y`.
///
/// Range (for a level): 0 ≤ x < width, 0 ≤ y < height; the initializer does not check. Ordered row-major (by `y`, then
/// by `x`). Encodes as {"x": …, "y": …}. Cost: O(1). Deterministic.
public struct MoirePoint: Sendable, Hashable, Codable, Comparable {
    /// The column.
    public let x: Int
    /// The row.
    public let y: Int

    /// The point (`x`, `y`), unchecked. Cost: O(1).
    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    /// The canonical text "<x>.<y>" (for example "5.2"). Cost: O(1). Deterministic.
    public var text: String {
        String(x) + "." + String(y)
    }

    /// Row-major order: the smaller row first, then the smaller column. Cost: O(1).
    public static func < (lhs: MoirePoint, rhs: MoirePoint) -> Bool {
        if lhs.y != rhs.y { return lhs.y < rhs.y }
        return lhs.x < rhs.x
    }
}

/// The dials of every layer, the puzzle state: `rotations[i]` (0 … 7) and `offsets[i]` (0 … period − 1) of layer i.
///
/// Range (for a level): exactly one rotation and one offset per layer; a locked layer keeps its stored values. The
/// initializer does not check its values; the sky never traps on other values (contract §Malformed settings). Encodes
/// as {"offsets": […], "rotations": […]}. Cost: O(layers). Deterministic.
public struct MoireSetting: Sendable, Hashable, Codable {
    /// The rotation of every layer: an index into the normal ring.
    public let rotations: [Int]
    /// The offset of every layer.
    public let offsets: [Int]

    /// The setting of `rotations` and `offsets`, unchecked. Cost: O(1).
    public init(rotations: [Int], offsets: [Int]) {
        self.rotations = rotations
        self.offsets = offsets
    }

    /// The canonical text line: per layer "<rotation>/<offset>" joined by "," (for example "2/1,7/0,5/3"); pairs up to
    /// the shorter of the two lists, "" for none. Cost: O(layers). Deterministic.
    public var line: String {
        var text: String = ""
        for layer in 0..<min(rotations.count, offsets.count) {
            if layer > 0 { text += "," }
            text += String(rotations[layer]) + "/" + String(offsets[layer])
        }
        return text
    }
}

/// The two dials of a layer: its rotation on the normal ring or its offset.
///
/// Encodes as its raw value ("rotation" or "offset"). Cost: O(1). Deterministic.
public enum MoireDial: String, Sendable, Hashable, Codable {
    /// The rotation, 0 … 7: the index of the layer's normal on the ring.
    case rotation
    /// The offset, 0 … period − 1: the residue class the layer lights.
    case offset
}

/// One move of the puzzle: dial `dial` of layer `layer` is set to `value`.
///
/// Synthesized `Codable` ({"dial": …, "layer": …, "value": …}). Cost: O(1). Deterministic.
public struct MoireDialEdit: Sendable, Hashable, Codable {
    /// The layer index, 0 … n − 1.
    public let layer: Int
    /// The dial that changes.
    public let dial: MoireDial
    /// The new value: 0 … 7 for a rotation, 0 … period − 1 for an offset.
    public let value: Int

    /// The edit of `dial` of `layer` to `value`, unchecked. Cost: O(1).
    public init(layer: Int, dial: MoireDial, value: Int) {
        self.layer = layer
        self.dial = dial
        self.value = value
    }
}

/// A checked Moire Observatory level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Layers and points are indexed in stored order (points row-major). `Codable`: encoding writes the stored form of the
/// file header; decoding re-checks every rule and throws a ``MoireObservatoryError``. ``decode(_:)`` additionally
/// accepts only canonical bytes.
public struct MoireObservatoryLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The shortest side of the sky: 2 points.
    public static let minSide: Int = 2
    /// The longest side of the sky: 12 points.
    public static let maxSide: Int = 12
    /// The fewest layers: 2.
    public static let minLayers: Int = 2
    /// The most layers: 4.
    public static let maxLayers: Int = 4
    /// The shortest period: 2.
    public static let minPeriod: Int = 2
    /// The longest period: 6.
    public static let maxPeriod: Int = 6
    /// The positions of the normal ring: 8 (rotations 0 … 7).
    public static let rotationCount: Int = 8
    /// The most targets: 8.
    public static let maxTargets: Int = 8
    /// The most forbidden points: 8.
    public static let maxForbidden: Int = 8
    /// The largest stray allowance: 8.
    public static let maxAllowance: Int = 8
    /// The largest edit budget: 40.
    public static let maxBudget: Int = 40
    /// The most settings the judgement digest walks: 4,096.
    public static let digestLimit: Int = 4_096
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The width of the sky, 2 … 12 points.
    public let width: Int
    /// The height of the sky, 2 … 12 points.
    public let height: Int
    /// The period of every layer, 2 … 6; 2 … 4 layers.
    public let periods: [Int]
    /// The stored rotation of every layer, 0 … 7.
    public let rotations: [Int]
    /// The stored offset of every layer, 0 … period − 1.
    public let offsets: [Int]
    /// The locked layers, sorted and distinct, at most n − 1; their dials stay the stored ones.
    public let locked: [Int]
    /// The column of every target (targets row-major sorted).
    public let targetX: [Int]
    /// The row of every target.
    public let targetY: [Int]
    /// The column of every forbidden point (row-major sorted).
    public let forbiddenX: [Int]
    /// The row of every forbidden point.
    public let forbiddenY: [Int]
    /// The stray allowance, 0 … 8: the most stars that are not targets a solved sky may show.
    public let allowance: Int
    /// The edit budget, 1 … 40: one edit per changed dial.
    public let budget: Int
    /// True only in negative fixtures: no setting solves the sky, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(layers + targets² + forbidden²) for the checks (at most 4 layers, 8 targets and 8 forbidden points)
    /// plus one physical judgement of the start (at most 4 layers over 144 points). Deterministic.
    /// - Throws: the first ``MoireObservatoryError`` in that order.
    public init(version: Int = MoireObservatoryLevel.schemaVersion, id: String, width: Int, height: Int,
                periods: [Int], rotations: [Int], offsets: [Int], locked: [Int] = [], targetX: [Int],
                targetY: [Int], forbiddenX: [Int] = [], forbiddenY: [Int] = [], allowance: Int, budget: Int,
                certifiedImpossible: Bool = false) throws(MoireObservatoryError) {
        guard version == Self.schemaVersion else {
            throw MoireObservatoryError(.version, detail: "version \(version)")
        }
        guard CurriculumText.isSlug(id, maxLength: Self.maxIDLength) else {
            throw MoireObservatoryError(.id, detail: "id \(id)")
        }
        guard width >= Self.minSide, width <= Self.maxSide, height >= Self.minSide, height <= Self.maxSide else {
            throw MoireObservatoryError(.sky, detail: "sky \(width)x\(height)")
        }
        try Self.checkLayers(periods: periods, rotations: rotations, offsets: offsets)
        try Self.checkLocked(locked, layers: periods.count)
        let targetPoints: [MoirePoint] = try Self.checkPoints(.targets, xs: targetX, ys: targetY, width: width,
                                                              height: height, minimum: 1, maximum: Self.maxTargets)
        let forbiddenPoints: [MoirePoint] = try Self.checkPoints(.forbidden, xs: forbiddenX, ys: forbiddenY,
                                                                 width: width, height: height, minimum: 0,
                                                                 maximum: Self.maxForbidden)
        for point in forbiddenPoints where targetPoints.contains(point) {
            throw MoireObservatoryError(.forbidden, detail: "forbidden \(point.text) is a target")
        }
        guard allowance >= 0, allowance <= Self.maxAllowance else {
            throw MoireObservatoryError(.allowance, detail: "allowance \(allowance)")
        }
        guard budget >= 1, budget <= Self.maxBudget else {
            throw MoireObservatoryError(.budget, detail: "budget \(budget)")
        }
        self.version = version
        self.id = id
        self.width = width
        self.height = height
        self.periods = periods
        self.rotations = rotations
        self.offsets = offsets
        self.locked = locked
        self.targetX = targetX
        self.targetY = targetY
        self.forbiddenX = forbiddenX
        self.forbiddenY = forbiddenY
        self.allowance = allowance
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        let start: MoireSetting = startSetting
        if case let .solved(strays) = MoireObservatorySky.physicalJudge(self, start) {
            throw MoireObservatoryError(.startSolved, detail: "start " + start.line + " solved:\(strays)")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, width, height, periods, rotations, offsets, locked, targetX, targetY, forbiddenX,
             forbiddenY, allowance, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``MoireObservatoryError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw MoireObservatoryError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      width: try container.decode(Int.self, forKey: .width),
                      height: try container.decode(Int.self, forKey: .height),
                      periods: try container.decode([Int].self, forKey: .periods),
                      rotations: try container.decode([Int].self, forKey: .rotations),
                      offsets: try container.decode([Int].self, forKey: .offsets),
                      locked: try container.decode([Int].self, forKey: .locked),
                      targetX: try container.decode([Int].self, forKey: .targetX),
                      targetY: try container.decode([Int].self, forKey: .targetY),
                      forbiddenX: try container.decode([Int].self, forKey: .forbiddenX),
                      forbiddenY: try container.decode([Int].self, forKey: .forbiddenY),
                      allowance: try container.decode(Int.self, forKey: .allowance),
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
    /// - Throws: a ``MoireObservatoryError`` with reason code "r3-g22.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g22.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(MoireObservatoryError) -> MoireObservatoryLevel {
        let level: MoireObservatoryLevel
        do {
            level = try JSONDecoder().decode(MoireObservatoryLevel.self, from: data)
        } catch {
            if let refusal = error as? MoireObservatoryError { throw refusal }
            throw MoireObservatoryError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw MoireObservatoryError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The number of layers n, 2 … 4 for a checked level. Cost: O(1).
    public var layerCount: Int {
        periods.count
    }

    /// The free layers: layers that are not locked, ascending (1 … 4 of them for a checked level).
    /// Cost: O(layers · locked). Deterministic.
    public var freeLayers: [Int] {
        var result: [Int] = []
        for layer in 0..<layerCount where !locked.contains(layer) { result.append(layer) }
        return result
    }

    /// The targets as points, row-major as stored (1 … 8 for a checked level). Cost: O(targets).
    public var targets: [MoirePoint] {
        var result: [MoirePoint] = []
        for index in 0..<min(targetX.count, targetY.count) {
            result.append(MoirePoint(x: targetX[index], y: targetY[index]))
        }
        return result
    }

    /// The forbidden points, row-major as stored (0 … 8 for a checked level). Cost: O(forbidden points).
    public var forbidden: [MoirePoint] {
        var result: [MoirePoint] = []
        for index in 0..<min(forbiddenX.count, forbiddenY.count) {
            result.append(MoirePoint(x: forbiddenX[index], y: forbiddenY[index]))
        }
        return result
    }

    /// The start setting: the stored ``rotations`` and ``offsets``. Cost: O(layers).
    public var startSetting: MoireSetting {
        MoireSetting(rotations: rotations, offsets: offsets)
    }

    // MARK: Validation

    /// Refuses the layer count and list lengths ("layers"), every period ("periods"), every rotation ("rotations")
    /// and every offset ("offsets"), in that order.
    private static func checkLayers(periods: [Int], rotations: [Int],
                                    offsets: [Int]) throws(MoireObservatoryError) {
        let count: Int = periods.count
        guard count >= minLayers, count <= maxLayers else {
            throw MoireObservatoryError(.layers, detail: "layers \(count)")
        }
        guard rotations.count == count, offsets.count == count else {
            let lengths: String = "\(rotations.count)/\(offsets.count)"
            throw MoireObservatoryError(.layers, detail: "dials " + lengths + " for layers \(count)")
        }
        for layer in 0..<count where periods[layer] < minPeriod || periods[layer] > maxPeriod {
            throw MoireObservatoryError(.periods, detail: "l\(layer) period \(periods[layer])")
        }
        for layer in 0..<count where rotations[layer] < 0 || rotations[layer] >= rotationCount {
            throw MoireObservatoryError(.rotations, detail: "l\(layer) rotation \(rotations[layer])")
        }
        for layer in 0..<count where offsets[layer] < 0 || offsets[layer] >= periods[layer] {
            throw MoireObservatoryError(.offsets,
                                        detail: "l\(layer) offset \(offsets[layer]) for period \(periods[layer])")
        }
    }

    /// Refuses the locked list ("locked"): an entry not after the one before, an entry that names no layer, every
    /// layer locked.
    private static func checkLocked(_ locked: [Int], layers: Int) throws(MoireObservatoryError) {
        for position in 1..<max(locked.count, 1) where locked[position] <= locked[position - 1] {
            throw MoireObservatoryError(.locked, detail: "locked order")
        }
        for layer in locked where layer < 0 || layer >= layers {
            throw MoireObservatoryError(.locked, detail: "locked \(layer) is not a layer")
        }
        guard locked.count < layers else { throw MoireObservatoryError(.locked, detail: "every layer locked") }
    }

    /// Refuses a point list with `code` ("targets" or "forbidden"): lists of unequal length, fewer than `minimum` or
    /// more than `maximum` points, a point outside the sky, a point not after the one before in row-major order.
    /// Returns the points.
    private static func checkPoints(_ code: MoireObservatoryError.Code, xs: [Int], ys: [Int], width: Int,
                                    height: Int, minimum: Int,
                                    maximum: Int) throws(MoireObservatoryError) -> [MoirePoint] {
        let name: String = code.rawValue
        guard xs.count == ys.count else {
            throw MoireObservatoryError(code, detail: "\(name) lists \(xs.count)/\(ys.count)")
        }
        guard xs.count >= minimum, xs.count <= maximum else {
            throw MoireObservatoryError(code, detail: "\(name) \(xs.count)")
        }
        var points: [MoirePoint] = []
        for index in 0..<xs.count {
            let point: MoirePoint = MoirePoint(x: xs[index], y: ys[index])
            guard point.x >= 0, point.x < width, point.y >= 0, point.y < height else {
                throw MoireObservatoryError(code, detail: "\(name) \(point.text) outside the sky")
            }
            if let previous = points.last, !(previous < point) {
                throw MoireObservatoryError(code, detail: "\(name) order at \(index)")
            }
            points.append(point)
        }
        return points
    }
}
