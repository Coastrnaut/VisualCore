// WavefrontWeaverLevel — feature R03-G18-01 T-R03G1801-008 (FR-R03G1801-001 … 003; SC-R03G1801-001, 002;
// data-model.md; contract specs/r03-g18-01-domain-rules-normalized-action-cont/contracts/wavefront-weaver-core.md). An
// immutable, checked Wavefront Weaver level: a box-shaped lattice of cells (each side 1 … 4, 2 … 64 cells), one
// wavelength, the wave sources (a start cell and a start phase each), the anchored sources (never move) and locked
// sources (their phase dial never turns), the rocks, the target contour, the forbidden cells, the step budget and the
// `certifiedImpossible` flag of negative fixtures; plus ``WeaveState``, every source's cell and phase.
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws a
// ``WavefrontWeaverError`` whose `reasonCode` is "r3-g18." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "size 3 entries, each 1 … 4, product 2 … 64" (`size`);
// "wavelength one of 2, 3, 4, 6, 12" (`wavelength`); "sources 1 … 4 entries each, one length, phases 0 … 11"
// (`sources`); "anchored sorted, distinct source indices" (`anchored`); "locked sorted, distinct source indices, some
// source in at most one of anchored and locked" (`locked`); "rocks 0 … 16" (`rocks`); "targets 1 … 8" (`targets`);
// "forbidden 0 … 8" (`forbidden`); "every cell 3 entries, inside, distinct within each list, no source, target or
// forbidden cell on a rock, no cell both a target and forbidden" (`cells`, checked after every list's length is known,
// lists in the order sources, rocks, targets, forbidden); "budget 1 … 60" (`budget`); "the start does not weave"
// (`startSolved`, judged by ``WavefrontWeaverField/physicalJudge(_:_:)``, the single source of the node rule).
// `certifiedImpossible` is not checked at load (the solver proves it, R03-G18-02).
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `anchored`, `budget`, `certifiedImpossible`, `forbiddenCells`, `id`, `locked`, `rockCells`, `size`,
// `sourceCells`, `sourcePhases`, `targetCells`, `version`, `wavelength`; every cell is an array of three integers
// [x, y, z] and every other list a flat integer array. The fingerprint is `StableHash.sha256Hex` of exactly those
// bytes.
// Decode order: unreadable JSON → "encoding" ("unreadable"); a version other than 1 → "version"; a missing or
// mistyped field → "encoding" ("unreadable"); the validation order above; bytes that differ from the canonical
// encoding of the decoded level (an unknown key, whitespace, another key order or line ending) → "encoding"
// ("noncanonical"). Modelled on Photon Orchard (R03-G17-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct WavefrontWeaverError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 13 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The size has not 3 entries, a side lies outside 1 … 4, or the lattice holds fewer than 2 or more than 64
        /// cells.
        case size
        /// The wavelength is not one of 2, 3, 4, 6 and 12.
        case wavelength
        /// Fewer than 1 or more than 4 sources, source lists of unequal length, or a phase outside 0 … 11.
        case sources
        /// The anchored list is unsorted, repeats or names no source.
        case anchored
        /// The locked list is unsorted, repeats or names no source, or every source is both anchored and locked.
        case locked
        /// More than 16 rocks.
        case rocks
        /// Fewer than 1 or more than 8 target cells.
        case targets
        /// More than 8 forbidden cells.
        case forbidden
        /// A cell without exactly 3 coordinates, a cell outside the lattice, a cell repeated within its list, a
        /// source, target or forbidden cell on a rock, or a cell both a target and forbidden.
        case cells
        /// The budget lies outside 1 … 60.
        case budget
        /// The start state already weaves the contour.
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

    /// The stable reason code "r3-g18." + the code's raw value (for example "r3-g18.cells"). Cost: O(1).
    public var reasonCode: String { "r3-g18." + code.rawValue }
}

/// A weave state: the cell and the phase of every source, in source order (anchored sources keep their start cell,
/// locked sources their start phase).
///
/// Range (for states of a level): one cell inside the lattice and one phase 0 … 11 per source. The initializer does
/// not check its values; the field never traps on other values (contract §Malformed states). Encodes as
/// {"phases": […], "positions": [{"x": …, "y": …, "z": …}, …]}. Cost: O(sources). Deterministic.
public struct WeaveState: Sendable, Hashable, Codable {
    /// The cell of every source, in source order.
    public let positions: [GridPoint]
    /// The phase of every source in twelfths of a turn, 0 … 11, in source order.
    public let phases: [Int]

    /// The state of `positions` and `phases`, unchecked. Cost: O(sources).
    public init(positions: [GridPoint], phases: [Int]) {
        self.positions = positions
        self.phases = phases
    }

    /// The canonical text line for digests: per source "<x>,<y>,<z>p<φ>" joined by ";" (for example
    /// "0,0,1p4;2,0,0p10"); pairs are formed up to the shorter of the two lists, "" for none.
    /// Cost: O(sources). Deterministic.
    public var line: String {
        var parts: [String] = []
        for index in 0..<min(positions.count, phases.count) {
            let cell: GridPoint = positions[index]
            parts.append("\(cell.x),\(cell.y),\(cell.z)p\(phases[index])")
        }
        return parts.joined(separator: ";")
    }
}

/// A checked Wavefront Weaver level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Sources, rocks, targets and forbidden cells are indexed in stored order. `Codable`: encoding writes the stored form
/// of the file header; decoding re-checks every rule and throws a ``WavefrontWeaverError``. ``decode(_:)``
/// additionally accepts only canonical bytes.
public struct WavefrontWeaverLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The longest side of the lattice: 4 cells.
    public static let maxSide: Int = 4
    /// The fewest cells a lattice may have: 2 (a source and a target, counterexample 3).
    public static let minCells: Int = 2
    /// The most cells a lattice may have: 64.
    public static let maxCells: Int = 64
    /// The most sources a level may have: 4.
    public static let maxSources: Int = 4
    /// The most rocks a level may have: 16.
    public static let maxRocks: Int = 16
    /// The most target cells a level may have: 8.
    public static let maxTargets: Int = 8
    /// The most forbidden cells a level may have: 8.
    public static let maxForbidden: Int = 8
    /// The largest step budget: 60.
    public static let maxBudget: Int = 60
    /// The most states the judgement digest walks: 4,096 (the certified fixture has 3,264).
    public static let digestLimit: Int = 4_096
    /// The scale of the cosine table: 8 (an arrival at index 0 contributes 8).
    public static let scale: Int = 8
    /// The number of phase steps of a turn (and entries of the cosine table): 12.
    public static let steps: Int = 12
    /// The allowed wavelengths in cells, ascending: 2, 3, 4, 6 and 12 (the divisors of 12 above 1).
    public static let wavelengths: [Int] = [2, 3, 4, 6, 12]
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The sides of the lattice [x, y, z], each 1 … 4, 2 … 64 cells in all.
    public let size: [Int]
    /// The wavelength λ in cells: 2, 3, 4, 6 or 12. A wave advances 12 / λ twelfths of a turn per cell of travel.
    public let wavelength: Int
    /// The start cell [x, y, z] of every source, 1 … 4 sources.
    public let sourceCells: [[Int]]
    /// The start phase 0 … 11 (twelfths of a turn) of every source.
    public let sourcePhases: [Int]
    /// The anchored sources, sorted and distinct source indices; they never move.
    public let anchored: [Int]
    /// The locked sources, sorted and distinct source indices; their phase dial never turns.
    public let locked: [Int]
    /// The cell [x, y, z] of every rock, 0 … 16 rocks; rocks block moves.
    public let rockCells: [[Int]]
    /// The cell [x, y, z] of every target, 1 … 8 targets; each must be a node to weave.
    public let targetCells: [[Int]]
    /// The cell [x, y, z] of every forbidden cell, 0 … 8; none may be a node to weave.
    public let forbiddenCells: [[Int]]
    /// The step budget, 1 … 60: one step per move or turn.
    public let budget: Int
    /// True only in negative fixtures: no placement weaves the contour, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(cells²) for the checks (at most 36 listed cells) plus one physical judgement of the start (at most
    /// 16 cells of 4 sources each). Deterministic.
    /// - Throws: the first ``WavefrontWeaverError`` in that order.
    public init(version: Int = 1, id: String, size: [Int], wavelength: Int, sourceCells: [[Int]],
                sourcePhases: [Int], anchored: [Int] = [], locked: [Int] = [], rockCells: [[Int]] = [],
                targetCells: [[Int]], forbiddenCells: [[Int]] = [], budget: Int,
                certifiedImpossible: Bool = false) throws(WavefrontWeaverError) {
        try Self.check(version: version, id: id, size: size, wavelength: wavelength, sourceCells: sourceCells,
                       sourcePhases: sourcePhases, anchored: anchored, locked: locked, rockCells: rockCells,
                       targetCells: targetCells, forbiddenCells: forbiddenCells, budget: budget)
        self.version = version
        self.id = id
        self.size = size
        self.wavelength = wavelength
        self.sourceCells = sourceCells
        self.sourcePhases = sourcePhases
        self.anchored = anchored
        self.locked = locked
        self.rockCells = rockCells
        self.targetCells = targetCells
        self.forbiddenCells = forbiddenCells
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        let start: WeaveState = startState
        guard WavefrontWeaverField.physicalJudge(self, start) != .woven else {
            throw WavefrontWeaverError(.startSolved, detail: "start \(start.line) weaves")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, size, wavelength, sourceCells, sourcePhases, anchored, locked, rockCells, targetCells,
             forbiddenCells, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``WavefrontWeaverError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw WavefrontWeaverError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      size: try container.decode([Int].self, forKey: .size),
                      wavelength: try container.decode(Int.self, forKey: .wavelength),
                      sourceCells: try container.decode([[Int]].self, forKey: .sourceCells),
                      sourcePhases: try container.decode([Int].self, forKey: .sourcePhases),
                      anchored: try container.decode([Int].self, forKey: .anchored),
                      locked: try container.decode([Int].self, forKey: .locked),
                      rockCells: try container.decode([[Int]].self, forKey: .rockCells),
                      targetCells: try container.decode([[Int]].self, forKey: .targetCells),
                      forbiddenCells: try container.decode([[Int]].self, forKey: .forbiddenCells),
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
    /// - Throws: a ``WavefrontWeaverError`` with reason code "r3-g18.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g18.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        let level: WavefrontWeaverLevel
        do {
            level = try JSONDecoder().decode(WavefrontWeaverLevel.self, from: data)
        } catch {
            if let refusal = error as? WavefrontWeaverError { throw refusal }
            throw WavefrontWeaverError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw WavefrontWeaverError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The lattice sides as a `GridPoint` (x, y, z), each 1 … 4 for a checked level; the box of
    /// `GridPoint.isInside(size:)`. Cost: O(1).
    public var latticeSize: GridPoint {
        Self.point(size)
    }

    /// The wave number 12 / λ: the twelfths of a turn a wave advances per cell of travel (6, 4, 3, 2 or 1 for a
    /// checked level; 0 for a wavelength of 0, which a checked level never has). Cost: O(1).
    public var waveNumber: Int {
        guard wavelength > 0 else { return 0 }
        return Self.steps / wavelength
    }

    /// Every lattice cell, x fastest, then y, then z: cell i is (i mod sx, (i / sx) mod sy, i / (sx · sy)); 2 … 64
    /// cells for a checked level. Cost: O(cells). Deterministic.
    public var cells: [GridPoint] {
        let box: GridPoint = latticeSize
        var result: [GridPoint] = []
        guard box.x > 0, box.y > 0, box.z > 0 else { return result }
        for z in 0..<box.z {
            for y in 0..<box.y {
                for x in 0..<box.x { result.append(GridPoint(x: x, y: y, z: z)) }
            }
        }
        return result
    }

    /// The index of `cell` in ``cells``: x + sx · (y + sy · z); nil for a cell outside the lattice
    /// (`GridPoint.isInside(size:)`). The exact inverse of ``cells``. Cost: O(1). Deterministic; never traps.
    public func cellIndex(_ cell: GridPoint) -> Int? {
        let box: GridPoint = latticeSize
        guard cell.isInside(size: box) else { return nil }
        return cell.x + box.x * (cell.y + box.y * cell.z)
    }

    /// The movable sources: source indices that are not anchored, ascending (0 … 4 of them). Cost: O(sources ·
    /// anchored). Deterministic.
    public var movableSources: [Int] {
        var result: [Int] = []
        for source in 0..<sourceCells.count where !anchored.contains(source) { result.append(source) }
        return result
    }

    /// The tunable sources: source indices that are not locked, ascending (0 … 4 of them). Cost: O(sources · locked).
    /// Deterministic.
    public var tunableSources: [Int] {
        var result: [Int] = []
        for source in 0..<sourceCells.count where !locked.contains(source) { result.append(source) }
        return result
    }

    /// The start state: every source at its stored cell with its stored phase. Cost: O(sources).
    public var startState: WeaveState {
        var positions: [GridPoint] = []
        for cell in sourceCells { positions.append(Self.point(cell)) }
        return WeaveState(positions: positions, phases: sourcePhases)
    }

    /// Whether `cell` holds a rock (false outside the lattice). Cost: O(rocks), at most 16. Deterministic.
    public func isRock(_ cell: GridPoint) -> Bool {
        for rock in rockCells where Self.point(rock) == cell { return true }
        return false
    }

    /// The point of a stored cell [x, y, z]; (−1, −1, −1), outside every lattice, for a list of another length.
    static func point(_ cell: [Int]) -> GridPoint {
        guard cell.count == 3 else { return GridPoint(x: -1, y: -1, z: -1) }
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    // MARK: Validation

    /// Every rule of the file header's order except `startSolved`, which needs the built level.
    private static func check(version: Int, id: String, size: [Int], wavelength: Int, sourceCells: [[Int]],
                              sourcePhases: [Int], anchored: [Int], locked: [Int], rockCells: [[Int]],
                              targetCells: [[Int]], forbiddenCells: [[Int]],
                              budget: Int) throws(WavefrontWeaverError) {
        guard version == schemaVersion else { throw WavefrontWeaverError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw WavefrontWeaverError(.id, detail: "id \(id)")
        }
        try checkSize(size)
        guard wavelengths.contains(wavelength) else {
            throw WavefrontWeaverError(.wavelength, detail: "wavelength \(wavelength)")
        }
        try checkSources(cells: sourceCells, phases: sourcePhases)
        let count: Int = sourceCells.count
        try checkIndices(anchored, count: count, code: .anchored, name: "anchored")
        try checkIndices(locked, count: count, code: .locked, name: "locked")
        var free: Bool = false
        for source in 0..<count where !(anchored.contains(source) && locked.contains(source)) { free = true }
        guard free else { throw WavefrontWeaverError(.locked, detail: "every source anchored and locked") }
        guard rockCells.count <= maxRocks else {
            throw WavefrontWeaverError(.rocks, detail: "rocks \(rockCells.count)")
        }
        guard targetCells.count >= 1, targetCells.count <= maxTargets else {
            throw WavefrontWeaverError(.targets, detail: "targets \(targetCells.count)")
        }
        guard forbiddenCells.count <= maxForbidden else {
            throw WavefrontWeaverError(.forbidden, detail: "forbidden \(forbiddenCells.count)")
        }
        try checkCells(size: point(size), sources: sourceCells, rocks: rockCells, targets: targetCells,
                       forbidden: forbiddenCells)
        guard budget >= 1, budget <= maxBudget else {
            throw WavefrontWeaverError(.budget, detail: "budget \(budget)")
        }
    }

    /// Refuses ("size") a size without exactly 3 entries, a side outside 1 … 4, or fewer than 2 or more than 64
    /// cells. The product is formed only after every side is known to lie in 1 … 4, so it never overflows.
    private static func checkSize(_ size: [Int]) throws(WavefrontWeaverError) {
        guard size.count == 3 else { throw WavefrontWeaverError(.size, detail: "size entries \(size.count)") }
        for side in size where side < 1 || side > maxSide {
            throw WavefrontWeaverError(.size, detail: "size " + CurriculumText.joined(size))
        }
        let cells: Int = size[0] * size[1] * size[2]
        guard cells >= minCells, cells <= maxCells else {
            throw WavefrontWeaverError(.size, detail: "size " + CurriculumText.joined(size) + " holds \(cells) cells")
        }
    }

    /// Refuses ("sources") fewer than 1 or more than 4 sources, source lists of unequal length, or a phase outside
    /// 0 … 11.
    private static func checkSources(cells: [[Int]], phases: [Int]) throws(WavefrontWeaverError) {
        let count: Int = cells.count
        guard count >= 1, count <= maxSources else {
            throw WavefrontWeaverError(.sources, detail: "sources \(count)")
        }
        guard phases.count == count else {
            throw WavefrontWeaverError(.sources, detail: "source lists \(count)/\(phases.count)")
        }
        for index in 0..<count where phases[index] < 0 || phases[index] >= steps {
            throw WavefrontWeaverError(.sources, detail: "source \(index) phase \(phases[index])")
        }
    }

    /// Refuses (`code`) an index list that is not strictly ascending (unsorted or repeated) or names no source
    /// (0 … count − 1).
    private static func checkIndices(_ indices: [Int], count: Int, code: WavefrontWeaverError.Code,
                                     name: String) throws(WavefrontWeaverError) {
        for position in 1..<max(indices.count, 1) where indices[position] <= indices[position - 1] {
            throw WavefrontWeaverError(code, detail: name + " order")
        }
        for source in indices where source < 0 || source >= count {
            throw WavefrontWeaverError(code, detail: name + " \(source) is not a source")
        }
    }

    /// Refuses ("cells"), list by list in the order sources, rocks, targets, forbidden: a cell without exactly 3
    /// coordinates, a cell outside the lattice (`GridPoint.isInside`) or a cell repeated within its list; then a
    /// source, target or forbidden cell on a rock; then a cell both a target and forbidden.
    private static func checkCells(size: GridPoint, sources: [[Int]], rocks: [[Int]], targets: [[Int]],
                                   forbidden: [[Int]]) throws(WavefrontWeaverError) {
        let groups: [(name: String, cells: [[Int]])] = [("source", sources), ("rock", rocks), ("target", targets),
                                                        ("forbidden", forbidden)]
        for group in groups {
            var seen: Set<GridPoint> = []
            for index in 0..<group.cells.count {
                let cell: [Int] = group.cells[index]
                let name: String = group.name + " \(index) cell"
                guard cell.count == 3 else {
                    throw WavefrontWeaverError(.cells, detail: name + " has \(cell.count) coordinates")
                }
                let place: GridPoint = point(cell)
                guard place.isInside(size: size) else {
                    throw WavefrontWeaverError(.cells, detail: name + " " + CurriculumText.joined(cell) + " is outside")
                }
                guard !seen.contains(place) else {
                    throw WavefrontWeaverError(.cells, detail: name + " " + CurriculumText.joined(cell) + " repeats")
                }
                seen.insert(place)
            }
        }
        var stones: Set<GridPoint> = []
        for rock in rocks { stones.insert(point(rock)) }
        let marked: [(name: String, cells: [[Int]])] = [("source", sources), ("target", targets),
                                                        ("forbidden", forbidden)]
        for group in marked {
            for index in 0..<group.cells.count where stones.contains(point(group.cells[index])) {
                let text: String = CurriculumText.joined(group.cells[index])
                throw WavefrontWeaverError(.cells, detail: group.name + " \(index) cell " + text + " is on a rock")
            }
        }
        var goals: Set<GridPoint> = []
        for target in targets { goals.insert(point(target)) }
        for index in 0..<forbidden.count where goals.contains(point(forbidden[index])) {
            let text: String = CurriculumText.joined(forbidden[index])
            throw WavefrontWeaverError(.cells, detail: "forbidden \(index) cell " + text + " is a target")
        }
    }
}
