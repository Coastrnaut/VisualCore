// NeonMosaicRouteLevel — feature R03-G12-01 T-R03G1201-008 (FR-R03G1201-001 … 004; SC-R03G1201-001, 002; spec
// decisions 2, 3, 8, 9; data-model.md; contract
// specs/r03-g12-01-domain-rules-normalized-action-cont/contracts/neon-mosaic-route-core.md). An immutable, checked
// Neon Mosaic Route level: a board of rows × columns squares on the shared `CellGrid`, its walls, the transfer δ, the
// source square, one hue per open square, the pinned squares, the move budget and the `certifiedImpossible` flag of
// negative fixtures.
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 32 characters (`CurriculumText.isSlug`); rows and columns 2 … 6; walls
// sorted, distinct squares of the board, leaving at least 2 open squares that form one orthogonally connected region
// (`CellGrid.isConnected`); δ 1 … 11; the source an open square; one hue 0 … 11 per open square in row-major order of
// the open squares; pinned sorted, distinct, open squares containing the source; budget 1 … 60; at most 1,000,000
// distinct arrangements of the movable tiles (`TileArrangements.count` of their hues); `certifiedImpossible` only when
// at least one swap (two orthogonally adjacent movable squares of different hues) is allowed at the start.
//
// Validation order (plan §Fail-closed paths): version, id, size, wall, delta, source, hue, pinned, budget,
// arrangements, impossibleFlag. The first bad value throws a ``NeonMosaicRouteError`` whose `reasonCode` is
// "r3-g12." + its code.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `columns`, `delta`, `hues`, `id`, `pinned`, `rows`, `source`, `version`,
// `walls`. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON →
// "encoding" ("unreadable"); a version other than 1 → "version"; a missing or mistyped field → "encoding"
// ("unreadable"); the validation order above; bytes that differ from the canonical encoding of the decoded level (an
// unknown key, whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on Sinewave
// Sculptor (R03-G11-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct NeonMosaicRouteError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 11 load-time codes of data-model.md, then `encoding` for bytes that do not decode or are
    /// not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The rows or the columns lie outside 2 … 6.
        case size
        /// The walls are unsorted, repeat, leave the board, leave fewer than 2 open squares or split them.
        case wall
        /// The transfer δ lies outside 1 … 11.
        case delta
        /// The source is not an open square of the board.
        case source
        /// The hue list does not hold exactly one hue per open square, or a hue lies outside 0 … 11.
        case hue
        /// The pinned list is unsorted, repeats, names a square that is not open or misses the source.
        case pinned
        /// The budget lies outside 1 … 60.
        case budget
        /// `certifiedImpossible` on a level where no swap is allowed at the start.
        case impossibleFlag
        /// More than 1,000,000 distinct arrangements of the movable tiles.
        case arrangements
        /// The bytes are unreadable, miss or mistype a field, or are not the canonical encoding (decode only).
        case encoding
    }

    /// The refused rule.
    public let code: Code
    /// A short human-readable account of the refused value (for example "delta 12" or "noncanonical").
    public let detail: String

    /// The error of `code` with `detail`. Cost: O(1).
    public init(_ code: Code, detail: String) {
        self.code = code
        self.detail = detail
    }

    /// The stable reason code "r3-g12." + the code's raw value (for example "r3-g12.wall"). Cost: O(1).
    public var reasonCode: String { "r3-g12." + code.rawValue }
}

/// A checked Neon Mosaic Route level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Squares are the row-major cells of ``grid`` (square = row · columns + column, row 0 north). `Codable`: encoding
/// writes the stored form of the file header; decoding re-checks every rule and throws a ``NeonMosaicRouteError``.
/// ``decode(_:)`` additionally accepts only canonical bytes.
public struct NeonMosaicRouteLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The smallest number of rows or columns: 2.
    public static let minSide: Int = 2
    /// The largest number of rows or columns: 6 (at most 36 squares).
    public static let maxSide: Int = 6
    /// The largest move budget: 60.
    public static let maxBudget: Int = 60
    /// The most distinct arrangements of the movable tiles a level may have: 1,000,000 (inside
    /// `FairnessBudget.maxNodes`; decision 9).
    public static let maxArrangements: Int = 1_000_000
    /// The longest id: 32 characters.
    public static let maxIDLength: Int = 32
    /// The fewest open squares: 2.
    public static let minOpenSquares: Int = 2
    /// The transfer range: 1 … 11.
    public static let deltaRange: ClosedRange<Int> = 1...11
    /// The hue range: 0 … 11 (`HueStep`).
    public static let hueRange: ClosedRange<Int> = 0...11
    /// The budget range in moves: 1 … 60.
    public static let budgetRange: ClosedRange<Int> = 1...60

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The number of rows, 2 … 6.
    public let rows: Int
    /// The number of columns, 2 … 6.
    public let columns: Int
    /// The wall squares, sorted and distinct; every other square of the board is open.
    public let walls: [Int]
    /// The transfer δ, 1 … 11: the wave steps from hue h to hue h + δ (mod 12).
    public let delta: Int
    /// The open square the wave starts on (always pinned).
    public let source: Int
    /// The start hue of every open square, 0 … 11, in row-major order of the open squares.
    public let hues: [Int]
    /// The pinned open squares, sorted and distinct, containing the source; their tiles never move.
    public let pinned: [Int]
    /// The move budget, 1 … 60.
    public let budget: Int
    /// True only in negative fixtures: every arrangement was refuted, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(squares log squares). Deterministic.
    /// - Throws: the first ``NeonMosaicRouteError`` in that order.
    public init(version: Int = 1, id: String, rows: Int, columns: Int, walls: [Int] = [], delta: Int, source: Int,
                hues: [Int], pinned: [Int], budget: Int,
                certifiedImpossible: Bool = false) throws(NeonMosaicRouteError) {
        try Self.check(version: version, id: id, rows: rows, columns: columns, walls: walls, delta: delta,
                       source: source, hues: hues, pinned: pinned, budget: budget,
                       certifiedImpossible: certifiedImpossible)
        self.version = version
        self.id = id
        self.rows = rows
        self.columns = columns
        self.walls = walls
        self.delta = delta
        self.source = source
        self.hues = hues
        self.pinned = pinned
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, rows, columns, walls, delta, source, hues, pinned, budget, certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``NeonMosaicRouteError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw NeonMosaicRouteError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      rows: try container.decode(Int.self, forKey: .rows),
                      columns: try container.decode(Int.self, forKey: .columns),
                      walls: try container.decode([Int].self, forKey: .walls),
                      delta: try container.decode(Int.self, forKey: .delta),
                      source: try container.decode(Int.self, forKey: .source),
                      hues: try container.decode([Int].self, forKey: .hues),
                      pinned: try container.decode([Int].self, forKey: .pinned),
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
    /// - Throws: a ``NeonMosaicRouteError`` with reason code "r3-g12.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g12.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(NeonMosaicRouteError) -> NeonMosaicRouteLevel {
        let level: NeonMosaicRouteLevel
        do {
            level = try JSONDecoder().decode(NeonMosaicRouteLevel.self, from: data)
        } catch {
            if let refusal = error as? NeonMosaicRouteError { throw refusal }
            throw NeonMosaicRouteError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw NeonMosaicRouteError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The board: rows × columns squares, row-major, neighbours east, south, west, north. Cost: O(1).
    public var grid: CellGrid {
        guard let board = CellGrid(rows: rows, columns: columns) else {
            preconditionFailure("a checked level has 2 … 6 rows and columns")
        }
        return board
    }

    /// The open squares (every square that is not a wall), ascending (row-major). 2 … 36 entries; entry i holds hue
    /// `hues[i]` at the start. Cost: O(squares). Deterministic.
    public var openSquares: [Int] {
        Self.openSquares(rows: rows, columns: columns, walls: walls)
    }

    /// The movable squares: the open squares that are not pinned, ascending (row-major). These are the search
    /// variables. Cost: O(squares). Deterministic.
    public var movableSquares: [Int] {
        var result: [Int] = []
        for square in openSquares where !pinned.contains(square) { result.append(square) }
        return result
    }

    /// The start arrangement: ``hues`` as given (a hue per open square, open-square order). Cost: O(squares).
    public var startArrangement: MosaicArrangement {
        MosaicArrangement(hues: hues)
    }

    /// The number of distinct arrangements of the movable tiles: `TileArrangements.count` of their start hues (the
    /// multinomial n! / Π kᵢ!), 1 … 1,000,000 for a checked level. Cost: O(squares log squares). Deterministic.
    public var arrangementCount: Int {
        TileArrangements.count(of: movableHues, limit: Self.maxArrangements) ?? Self.maxArrangements + 1
    }

    /// The start hues of the movable squares, in ``movableSquares`` order.
    var movableHues: [Int] {
        var result: [Int] = []
        let open: [Int] = openSquares
        for index in 0..<open.count where !pinned.contains(open[index]) { result.append(hues[index]) }
        return result
    }

    /// The position of `square` in ``openSquares`` (the index of its hue in an arrangement): `square` minus the walls
    /// below it; nil for a wall or a square outside the board. Cost: O(walls). Deterministic.
    func openIndex(of square: Int) -> Int? {
        guard square >= 0, square < rows * columns else { return nil }
        var below: Int = 0
        for wall in walls {
            if wall == square { return nil }
            if wall < square { below += 1 }
        }
        return square - below
    }

    // MARK: Validation

    /// Every rule of the file header's order.
    private static func check(version: Int, id: String, rows: Int, columns: Int, walls: [Int], delta: Int,
                              source: Int, hues: [Int], pinned: [Int], budget: Int,
                              certifiedImpossible: Bool) throws(NeonMosaicRouteError) {
        guard version == schemaVersion else { throw NeonMosaicRouteError(.version, detail: "version \(version)") }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw NeonMosaicRouteError(.id, detail: "id \(id)")
        }
        guard (minSide...maxSide).contains(rows), (minSide...maxSide).contains(columns),
              let board = CellGrid(rows: rows, columns: columns) else {
            throw NeonMosaicRouteError(.size, detail: "size \(rows)x\(columns)")
        }
        try checkWalls(walls, board: board)
        let open: [Int] = openSquares(rows: rows, columns: columns, walls: walls)
        guard deltaRange.contains(delta) else { throw NeonMosaicRouteError(.delta, detail: "delta \(delta)") }
        guard open.contains(source) else { throw NeonMosaicRouteError(.source, detail: "source \(source)") }
        guard hues.count == open.count else {
            throw NeonMosaicRouteError(.hue, detail: "hues \(hues.count) for \(open.count) open squares")
        }
        for index in 0..<hues.count where !hueRange.contains(hues[index]) {
            throw NeonMosaicRouteError(.hue, detail: "square \(open[index]) hue \(hues[index])")
        }
        guard isStrictlyIncreasing(pinned) else { throw NeonMosaicRouteError(.pinned, detail: "pinned order") }
        for square in pinned where !open.contains(square) {
            throw NeonMosaicRouteError(.pinned, detail: "pinned \(square) is not open")
        }
        guard pinned.contains(source) else {
            throw NeonMosaicRouteError(.pinned, detail: "source \(source) not pinned")
        }
        guard budgetRange.contains(budget) else { throw NeonMosaicRouteError(.budget, detail: "budget \(budget)") }
        var movable: [Int] = []
        for index in 0..<open.count where !pinned.contains(open[index]) { movable.append(hues[index]) }
        guard TileArrangements.count(of: movable, limit: maxArrangements) != nil else {
            throw NeonMosaicRouteError(.arrangements, detail: "more than \(maxArrangements) arrangements")
        }
        if certifiedImpossible {
            guard hasStartSwap(board: board, open: open, hues: hues, pinned: pinned) else {
                throw NeonMosaicRouteError(.impossibleFlag, detail: "no swap at the start")
            }
        }
    }

    /// Refuses ("wall") walls that are unsorted or repeated, lie outside the board, leave fewer than 2 open squares,
    /// or leave open squares that are not one 4-connected region.
    private static func checkWalls(_ walls: [Int], board: CellGrid) throws(NeonMosaicRouteError) {
        guard isStrictlyIncreasing(walls) else { throw NeonMosaicRouteError(.wall, detail: "walls order") }
        for wall in walls where !board.contains(wall) {
            throw NeonMosaicRouteError(.wall, detail: "wall \(wall) outside the board")
        }
        let open: [Int] = openSquares(rows: board.rows, columns: board.columns, walls: walls)
        guard open.count >= minOpenSquares else {
            throw NeonMosaicRouteError(.wall, detail: "open squares \(open.count)")
        }
        guard board.isConnected(Set(open)) else {
            throw NeonMosaicRouteError(.wall, detail: "open squares not connected")
        }
    }

    /// Whether two orthogonally adjacent open squares, neither pinned, hold different start hues.
    private static func hasStartSwap(board: CellGrid, open: [Int], hues: [Int], pinned: [Int]) -> Bool {
        for pair in board.pairs {
            guard let first = open.firstIndex(of: pair.first), let second = open.firstIndex(of: pair.second),
                  !pinned.contains(pair.first), !pinned.contains(pair.second) else { continue }
            if hues[first] != hues[second] { return true }
        }
        return false
    }

    /// The squares 0 ..< rows · columns that are not in `walls`, ascending.
    private static func openSquares(rows: Int, columns: Int, walls: [Int]) -> [Int] {
        let blocked: Set<Int> = Set(walls)
        var result: [Int] = []
        for square in 0..<max(rows * columns, 0) where !blocked.contains(square) { result.append(square) }
        return result
    }

    /// Whether `values` is strictly increasing (so sorted and distinct); true for zero or one value.
    private static func isStrictlyIncreasing(_ values: [Int]) -> Bool {
        for position in 1..<max(values.count, 1) where values[position] <= values[position - 1] { return false }
        return true
    }
}
