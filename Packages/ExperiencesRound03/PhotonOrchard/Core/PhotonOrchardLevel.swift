// PhotonOrchardLevel — feature R03-G17-01 T-R03G1701-009 (FR-R03G1701-001 … 003; SC-R03G1701-001, 002;
// data-model.md; contract specs/r03-g17-01-domain-rules-normalized-action-cont/contracts/photon-orchard-core.md). An
// immutable, checked Photon Orchard level: a box-shaped lattice of cells (each side 1 … 5, 2 … 64 cells), the emitters
// (a cell, an axis direction and a hue each), the prisms (a cell, a hue shift and a start direction each), the pinned
// prisms, the fruits (a cell and a target hue each), the leaves (a cell each), the move budget and the
// `certifiedImpossible` flag of negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); size 3 entries, each 1 … 5,
// product 2 … 64; 1 … 4 emitters, their cell, direction and hue lists of one length, directions 0 … 5 (the raw values
// of `LatticeAxis`: +x, +y, +z, −x, −y, −z), hues 0 … 11; 1 … 8 prisms, their cell, shift and direction lists of one
// length, shifts 0 … 11, directions 0 … 5; pinned sorted, distinct prism indices leaving 1 … 4 prisms turnable;
// 1 … 6 fruits, their cell and hue lists of one length, hues 0 … 11; 0 … 16 leaves; every cell 3 coordinates inside
// the lattice and no two objects in one cell; budget 1 … 60; the start setting does not solve.
//
// Validation order (data-model.md): version, id, size, emitters, prisms, pinned, fruits, leaves, cells, budget,
// startSolved. The first bad value throws a ``PhotonOrchardError`` whose `reasonCode` is "r3-g17." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `emitterCells`, `emitterDirections`, `emitterHues`, `fruitCells`, `fruitHues`,
// `id`, `leafCells`, `pinned`, `prismCells`, `prismDirections`, `prismShifts`, `size`, `version`; every cell is an
// array of three integers [x, y, z] and every other list a flat integer array. The fingerprint is
// `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON → "encoding" ("unreadable"); a version
// other than 1 → "version"; a missing or mistyped field → "encoding" ("unreadable"); the validation order above; bytes
// that differ from the canonical encoding of the decoded level (an unknown key, whitespace, another key order or line
// ending) → "encoding" ("noncanonical"). Modelled on Color Vaults (R03-G16-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct PhotonOrchardError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 11 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The size has not 3 entries, a side lies outside 1 … 5, or the lattice holds fewer than 2 or more than 64
        /// cells.
        case size
        /// Fewer than 1 or more than 4 emitters, emitter lists of unequal length, a direction outside 0 … 5 or a hue
        /// outside 0 … 11.
        case emitters
        /// Fewer than 1 or more than 8 prisms, prism lists of unequal length, a shift outside 0 … 11 or a direction
        /// outside 0 … 5.
        case prisms
        /// The pinned list is unsorted, repeats or names no prism, or leaves no or more than 4 prisms turnable.
        case pinned
        /// Fewer than 1 or more than 6 fruits, fruit lists of unequal length, or a hue outside 0 … 11.
        case fruits
        /// More than 16 leaves.
        case leaves
        /// A cell without exactly 3 coordinates, a cell outside the lattice, or two objects in one cell.
        case cells
        /// The budget lies outside 1 … 60.
        case budget
        /// The start setting already solves the level.
        case startSolved
        /// The bytes are unreadable, miss or mistype a field, or are not the canonical encoding (decode only).
        case encoding
    }

    /// The refused rule.
    public let code: Code
    /// A short human-readable account of the refused value (for example "budget 61" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g17." + the code's raw value (for example "r3-g17.cells"). Cost: O(1).
    public var reasonCode: String { "r3-g17." + code.rawValue }
}

/// The object that fills a cell of the orchard, with its index in its list.
///
/// Cost: O(1) per member. Deterministic.
public enum PhotonObject: Sendable, Hashable {
    /// Emitter `index` (0 … 3): it sends one beam; a beam reaching it is lost.
    case emitter(Int)
    /// Prism `index` (0 … 7): it shifts the hue of every beam entering it and sends it along its direction.
    case prism(Int)
    /// Fruit `index` (0 … 5): it absorbs every beam reaching it.
    case fruit(Int)
    /// Leaf `index` (0 … 15): opaque foliage; a beam reaching it is lost.
    case leaf(Int)
}

/// A checked Photon Orchard level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Emitters, prisms, fruits and leaves are indexed in stored order. `Codable`: encoding writes the stored form of the
/// file header; decoding re-checks every rule and throws a ``PhotonOrchardError``. ``decode(_:)`` additionally accepts
/// only canonical bytes.
public struct PhotonOrchardLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The longest side of the lattice: 5 cells.
    public static let maxSide: Int = 5
    /// The fewest cells a lattice may have: 2 (no valid level fits fewer than 3; see data-model.md).
    public static let minCells: Int = 2
    /// The most cells a lattice may have: 64.
    public static let maxCells: Int = 64
    /// The most emitters a level may have: 4.
    public static let maxEmitters: Int = 4
    /// The most prisms a level may have: 8.
    public static let maxPrisms: Int = 8
    /// The most turnable (unpinned) prisms a level may have: 4 (6⁴ = 1,296 settings).
    public static let maxTurnable: Int = 4
    /// The most fruits a level may have: 6.
    public static let maxFruits: Int = 6
    /// The most leaves a level may have: 16.
    public static let maxLeaves: Int = 16
    /// The largest move budget: 60.
    public static let maxBudget: Int = 60
    /// The most settings the judgement digest walks: 4,096 (every valid level has at most 1,296).
    public static let digestLimit: Int = 4_096
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32
    /// The number of hue steps (and prism shifts): 12.
    static let hueSteps: Int = 12
    /// The number of axis directions: 6.
    static let directionCount: Int = 6

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The sides of the lattice [x, y, z], each 1 … 5, 2 … 64 cells in all.
    public let size: [Int]
    /// The cell [x, y, z] of every emitter, 1 … 4 emitters.
    public let emitterCells: [[Int]]
    /// The direction 0 … 5 of every emitter's beam (`LatticeAxis` raw values).
    public let emitterDirections: [Int]
    /// The hue 0 … 11 of every emitter's beam.
    public let emitterHues: [Int]
    /// The cell [x, y, z] of every prism, 1 … 8 prisms.
    public let prismCells: [[Int]]
    /// The hue shift 0 … 11 every prism adds to each beam entering it.
    public let prismShifts: [Int]
    /// The start direction 0 … 5 of every prism (`LatticeAxis` raw values).
    public let prismDirections: [Int]
    /// The pinned prisms, sorted and distinct prism indices; they never turn.
    public let pinned: [Int]
    /// The cell [x, y, z] of every fruit, 1 … 6 fruits.
    public let fruitCells: [[Int]]
    /// The target hue 0 … 11 of every fruit.
    public let fruitHues: [Int]
    /// The cell [x, y, z] of every leaf, 0 … 16 leaves.
    public let leafCells: [[Int]]
    /// The move budget, 1 … 60: one move per prism step.
    public let budget: Int
    /// True only in negative fixtures: every setting was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(objects²) for the checks (at most 34 objects) plus one judgement of the start (at most 4 beams of
    /// 2,885 cells each). Deterministic.
    /// - Throws: the first ``PhotonOrchardError`` in that order.
    public init(version: Int = 1, id: String, size: [Int], emitterCells: [[Int]], emitterDirections: [Int],
                emitterHues: [Int], prismCells: [[Int]], prismShifts: [Int], prismDirections: [Int],
                pinned: [Int] = [], fruitCells: [[Int]], fruitHues: [Int], leafCells: [[Int]] = [], budget: Int,
                certifiedImpossible: Bool = false) throws(PhotonOrchardError) {
        try Self.check(version: version, id: id, size: size, emitterCells: emitterCells,
                       emitterDirections: emitterDirections, emitterHues: emitterHues, prismCells: prismCells,
                       prismShifts: prismShifts, prismDirections: prismDirections, pinned: pinned,
                       fruitCells: fruitCells, fruitHues: fruitHues, leafCells: leafCells, budget: budget)
        self.version = version
        self.id = id
        self.size = size
        self.emitterCells = emitterCells
        self.emitterDirections = emitterDirections
        self.emitterHues = emitterHues
        self.prismCells = prismCells
        self.prismShifts = prismShifts
        self.prismDirections = prismDirections
        self.pinned = pinned
        self.fruitCells = fruitCells
        self.fruitHues = fruitHues
        self.leafCells = leafCells
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        guard PhotonOrchardField.physicalJudge(self, startSetting) != .solved else {
            throw PhotonOrchardError(.startSolved, detail: "start \(startSetting.line) solves")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, size, emitterCells, emitterDirections, emitterHues, prismCells, prismShifts,
             prismDirections, pinned, fruitCells, fruitHues, leafCells, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``PhotonOrchardError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw PhotonOrchardError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      size: try container.decode([Int].self, forKey: .size),
                      emitterCells: try container.decode([[Int]].self, forKey: .emitterCells),
                      emitterDirections: try container.decode([Int].self, forKey: .emitterDirections),
                      emitterHues: try container.decode([Int].self, forKey: .emitterHues),
                      prismCells: try container.decode([[Int]].self, forKey: .prismCells),
                      prismShifts: try container.decode([Int].self, forKey: .prismShifts),
                      prismDirections: try container.decode([Int].self, forKey: .prismDirections),
                      pinned: try container.decode([Int].self, forKey: .pinned),
                      fruitCells: try container.decode([[Int]].self, forKey: .fruitCells),
                      fruitHues: try container.decode([Int].self, forKey: .fruitHues),
                      leafCells: try container.decode([[Int]].self, forKey: .leafCells),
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
    /// - Throws: a ``PhotonOrchardError`` with reason code "r3-g17.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g17.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(PhotonOrchardError) -> PhotonOrchardLevel {
        let level: PhotonOrchardLevel
        do {
            level = try JSONDecoder().decode(PhotonOrchardLevel.self, from: data)
        } catch {
            if let refusal = error as? PhotonOrchardError { throw refusal }
            throw PhotonOrchardError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw PhotonOrchardError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The lattice sides as a `GridPoint` (x, y, z), each 1 … 5 for a checked level; the box of
    /// `GridPoint.isInside(size:)`. Cost: O(1).
    public var latticeSize: GridPoint {
        Self.point(size)
    }

    /// The turnable prisms: prism indices that are not pinned, ascending; 1 … 4 for a checked level. These are the
    /// search variables and the prisms a player turns. Cost: O(prisms · pinned). Deterministic.
    public var turnablePrisms: [Int] {
        var result: [Int] = []
        for prism in 0..<prismCells.count where !pinned.contains(prism) { result.append(prism) }
        return result
    }

    /// The start setting: ``prismDirections`` as given. Cost: O(prisms).
    public var startSetting: PhotonSetting {
        PhotonSetting(directions: prismDirections)
    }

    /// The number of settings of the turnable prisms: 6^(turnable prisms), 6 … 1,296 for a checked level. Every one
    /// is reachable by dial steps. Cost: O(prisms · pinned). Deterministic.
    public var settingCount: Int {
        var count: Int = 1
        for _ in turnablePrisms { count *= PhotonOrchardField.domainSize }
        return count
    }

    /// The object in `cell`, or nil for an empty cell or a cell outside the lattice. On a checked level at most one
    /// object fills a cell; the lists are searched in the order emitters, prisms, fruits, leaves.
    ///
    /// Cost: O(objects), at most 34. Deterministic; never traps.
    public func object(at cell: GridPoint) -> PhotonObject? {
        for index in 0..<emitterCells.count where Self.point(emitterCells[index]) == cell { return .emitter(index) }
        for index in 0..<prismCells.count where Self.point(prismCells[index]) == cell { return .prism(index) }
        for index in 0..<fruitCells.count where Self.point(fruitCells[index]) == cell { return .fruit(index) }
        for index in 0..<leafCells.count where Self.point(leafCells[index]) == cell { return .leaf(index) }
        return nil
    }

    /// Every object by its cell (the map ``object(at:)`` searches; the first object listed wins a shared cell, which
    /// a checked level never has). Cost: O(objects). Deterministic.
    func objectMap() -> [GridPoint: PhotonObject] {
        var result: [GridPoint: PhotonObject] = [:]
        for index in (0..<leafCells.count).reversed() { result[Self.point(leafCells[index])] = .leaf(index) }
        for index in (0..<fruitCells.count).reversed() { result[Self.point(fruitCells[index])] = .fruit(index) }
        for index in (0..<prismCells.count).reversed() { result[Self.point(prismCells[index])] = .prism(index) }
        for index in (0..<emitterCells.count).reversed() {
            result[Self.point(emitterCells[index])] = .emitter(index)
        }
        return result
    }

    /// The point of a stored cell [x, y, z]; (−1, −1, −1), outside every lattice, for a list of another length.
    static func point(_ cell: [Int]) -> GridPoint {
        guard cell.count == 3 else { return GridPoint(x: -1, y: -1, z: -1) }
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    // MARK: Validation

    /// Every rule of the file header's order except `startSolved`, which needs the built level.
    private static func check(version: Int, id: String, size: [Int], emitterCells: [[Int]], emitterDirections: [Int],
                              emitterHues: [Int], prismCells: [[Int]], prismShifts: [Int], prismDirections: [Int],
                              pinned: [Int], fruitCells: [[Int]], fruitHues: [Int], leafCells: [[Int]],
                              budget: Int) throws(PhotonOrchardError) {
        guard version == schemaVersion else { throw PhotonOrchardError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw PhotonOrchardError(.id, detail: "id \(id)")
        }
        try checkSize(size)
        try checkEmitters(cells: emitterCells, directions: emitterDirections, hues: emitterHues)
        try checkPrisms(cells: prismCells, shifts: prismShifts, directions: prismDirections)
        try checkPinned(pinned, count: prismCells.count)
        try checkFruits(cells: fruitCells, hues: fruitHues)
        guard leafCells.count <= maxLeaves else {
            throw PhotonOrchardError(.leaves, detail: "leaves \(leafCells.count)")
        }
        try checkCells(size: point(size), emitters: emitterCells, prisms: prismCells, fruits: fruitCells,
                       leaves: leafCells)
        guard budget >= 1, budget <= maxBudget else { throw PhotonOrchardError(.budget, detail: "budget \(budget)") }
    }

    /// Refuses ("size") a size without exactly 3 entries, a side outside 1 … 5, or fewer than 2 or more than 64
    /// cells. The product is formed only after every side is known to lie in 1 … 5, so it never overflows.
    private static func checkSize(_ size: [Int]) throws(PhotonOrchardError) {
        guard size.count == 3 else { throw PhotonOrchardError(.size, detail: "size entries \(size.count)") }
        for side in size where side < 1 || side > maxSide {
            throw PhotonOrchardError(.size, detail: "size " + CurriculumText.joined(size))
        }
        let cells: Int = size[0] * size[1] * size[2]
        guard cells >= minCells, cells <= maxCells else {
            throw PhotonOrchardError(.size, detail: "size " + CurriculumText.joined(size) + " holds \(cells) cells")
        }
    }

    /// Refuses ("emitters") fewer than 1 or more than 4 emitters, emitter lists of unequal length, a direction
    /// outside 0 … 5 or a hue outside 0 … 11.
    private static func checkEmitters(cells: [[Int]], directions: [Int], hues: [Int]) throws(PhotonOrchardError) {
        let count: Int = cells.count
        guard count >= 1, count <= maxEmitters else { throw PhotonOrchardError(.emitters, detail: "emitters \(count)") }
        guard directions.count == count, hues.count == count else {
            let lengths: String = CurriculumText.joined([directions.count, hues.count])
            throw PhotonOrchardError(.emitters, detail: "emitter lists \(count)/" + lengths)
        }
        for index in 0..<count where directions[index] < 0 || directions[index] >= directionCount {
            throw PhotonOrchardError(.emitters, detail: "emitter \(index) direction \(directions[index])")
        }
        for index in 0..<count where hues[index] < 0 || hues[index] >= hueSteps {
            throw PhotonOrchardError(.emitters, detail: "emitter \(index) hue \(hues[index])")
        }
    }

    /// Refuses ("prisms") fewer than 1 or more than 8 prisms, prism lists of unequal length, a shift outside 0 … 11
    /// or a direction outside 0 … 5.
    private static func checkPrisms(cells: [[Int]], shifts: [Int], directions: [Int]) throws(PhotonOrchardError) {
        let count: Int = cells.count
        guard count >= 1, count <= maxPrisms else { throw PhotonOrchardError(.prisms, detail: "prisms \(count)") }
        guard shifts.count == count, directions.count == count else {
            let lengths: String = CurriculumText.joined([shifts.count, directions.count])
            throw PhotonOrchardError(.prisms, detail: "prism lists \(count)/" + lengths)
        }
        for index in 0..<count where shifts[index] < 0 || shifts[index] >= hueSteps {
            throw PhotonOrchardError(.prisms, detail: "prism \(index) shift \(shifts[index])")
        }
        for index in 0..<count where directions[index] < 0 || directions[index] >= directionCount {
            throw PhotonOrchardError(.prisms, detail: "prism \(index) direction \(directions[index])")
        }
    }

    /// Refuses ("pinned") a pinned list that is unsorted, repeated or names no prism (0 … n − 1), or that leaves no
    /// or more than 4 prisms turnable.
    private static func checkPinned(_ pinned: [Int], count: Int) throws(PhotonOrchardError) {
        for position in 1..<max(pinned.count, 1) where pinned[position] <= pinned[position - 1] {
            throw PhotonOrchardError(.pinned, detail: "pinned order")
        }
        for prism in pinned where prism < 0 || prism >= count {
            throw PhotonOrchardError(.pinned, detail: "pinned \(prism) is not a prism")
        }
        let turnable: Int = count - pinned.count
        guard turnable >= 1, turnable <= maxTurnable else {
            throw PhotonOrchardError(.pinned, detail: "turnable prisms \(turnable)")
        }
    }

    /// Refuses ("fruits") fewer than 1 or more than 6 fruits, fruit lists of unequal length, or a hue outside 0 … 11.
    private static func checkFruits(cells: [[Int]], hues: [Int]) throws(PhotonOrchardError) {
        let count: Int = cells.count
        guard count >= 1, count <= maxFruits else { throw PhotonOrchardError(.fruits, detail: "fruits \(count)") }
        guard hues.count == count else {
            throw PhotonOrchardError(.fruits, detail: "fruit lists \(count)/\(hues.count)")
        }
        for index in 0..<count where hues[index] < 0 || hues[index] >= hueSteps {
            throw PhotonOrchardError(.fruits, detail: "fruit \(index) hue \(hues[index])")
        }
    }

    /// Refuses ("cells") a cell without exactly 3 coordinates, a cell outside the lattice (`GridPoint.isInside`), or
    /// a cell already holding an object. Objects are checked in the order emitters, prisms, fruits, leaves.
    private static func checkCells(size: GridPoint, emitters: [[Int]], prisms: [[Int]], fruits: [[Int]],
                                   leaves: [[Int]]) throws(PhotonOrchardError) {
        let groups: [(name: String, cells: [[Int]])] = [("emitter", emitters), ("prism", prisms), ("fruit", fruits),
                                                        ("leaf", leaves)]
        var taken: Set<GridPoint> = []
        for group in groups {
            for index in 0..<group.cells.count {
                let cell: [Int] = group.cells[index]
                let name: String = group.name + " \(index) cell"
                guard cell.count == 3 else {
                    throw PhotonOrchardError(.cells, detail: name + " has \(cell.count) coordinates")
                }
                let place: GridPoint = point(cell)
                guard place.isInside(size: size) else {
                    throw PhotonOrchardError(.cells, detail: name + " " + CurriculumText.joined(cell) + " is outside")
                }
                guard !taken.contains(place) else {
                    throw PhotonOrchardError(.cells, detail: name + " " + CurriculumText.joined(cell) + " is taken")
                }
                taken.insert(place)
            }
        }
    }
}
