// TimeLockLabyrinthLevel — feature R03-G20-01 T-R03G2001-005 (FR-R03G2001-001 … 003; SC-R03G2001-001, 002;
// data-model.md; contract specs/r03-g20-01-domain-rules-normalized-action-cont/contracts/time-lock-labyrinth-core.md).
// An immutable, checked Time-Lock Labyrinth level: a grid of 2 … 12 columns and rows (cells row-major as in the shared
// `CellGrid`), a route of 2 … 32 distinct neighbouring cells (entry first, exit last), 1 … 6 gates on route indices
// 1 … last, each with a pattern of `loop` slots (2 … 8; 1 open, 0 closed), the locked gates (their patterns never
// change), 1 … 3 sentinels (each a pivot cell, an axis, an amplitude 1 … 4, a start offset and a start direction), the
// hold (0 … 6), the horizon (1 … 120 ticks), the edit budget (1 … 40) and the `certifiedImpossible` flag of negative
// fixtures; plus ``LabyrinthPatterns`` (the puzzle state: every gate's open slots) and ``LabyrinthToggle`` (the
// puzzle's move).
//
// Ranges and validation order (data-model.md, each rule's code in brackets; the first failure throws a
// ``TimeLockLabyrinthError`` whose `reasonCode` is "r3-g20." + its code): version 1 (`version`); id
// `CurriculumText.isSlug(id, maxLength: 32)` (`id`); "columns 2 … 12" (`columns`); "rows 2 … 12" (`rows`); "route
// 2 … 32 cells, each in the grid" (`route`); "each a neighbour of the one before" (`routeStep`, by
// `CellGrid.neighbours(of:)`); "no cell twice" (`routeRepeat`); "loop 2 … 8" (`loop`); "1 … 6 gate indices, sorted,
// distinct, each 1 … route.count − 1" (`gates`); "one pattern per gate of exactly loop values 0 or 1" (`patterns`);
// "locked sorted, distinct, gate indices, at most gate count − 1" (`locked`); "1 … 3 sentinels, five lists of equal
// length" (`sentinels`); "axis 0 or 1" (`axes`); "amplitude 1 … 4" (`amplitudes`); "pivot and corridor in the grid"
// (`corridors`); "offset −A … +A" (`offsets`); "direction ±1, inward at an end" (`directions`); "corridors disjoint"
// (`overlap`); "hold 0 … 6" (`hold`); "horizon 1 … 120" (`horizon`); "budget 1 … 40" (`budget`); "no start contact"
// (`startContact`, the traveler on the entry and the sentinels at their start offsets by the shared
// `BodyContact.first(previous:current:)`); "the start not escaped" (`startSolved`, judged by
// ``TimeLockLabyrinthRun/physicalJudge(_:_:)``, the single source of the judgement). `certifiedImpossible` is not
// checked at load (the level pipeline certifies it, R03-G20-02 … 03).
//
// A sentinel's corridor is the cells pivot − A … pivot + A along its axis: axis 0 moves the column within the pivot's
// row, axis 1 moves the row within the pivot's column; its cell at offset o is that corridor's cell o.
//
// Stored form: JSON version 1 (`CanonicalJSON.data`: `JSONEncoder` with `.sortedKeys`, no whitespace, then one LF).
// Keys `budget`, `certifiedImpossible`, `columns`, `gateIndices`, `gatePatterns`, `hold`, `horizon`, `id`, `locked`,
// `loop`, `route`, `rows`, `sentinelAmplitudes`, `sentinelAxes`, `sentinelDirections`, `sentinelOffsets`,
// `sentinelPivots`, `version`; every list a flat integer array except `gatePatterns`, an array of one integer array
// per gate. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode order: unreadable JSON →
// "encoding" ("unreadable"); a version other than 1 → "version"; a missing or mistyped field → "encoding"
// ("unreadable"); the validation order above; bytes that differ from the canonical encoding of the decoded level (an
// unknown key, whitespace, another key order or line ending) → "encoding" ("noncanonical"). Modelled on Pendulum
// Timeglass (R03-G19-01).

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public struct TimeLockLabyrinthError: Error, ReasonCodedError, Sendable, Hashable {
    /// The refused rule. The 23 load-time codes of data-model.md in validation order, then `encoding` for bytes that
    /// do not decode or are not canonical.
    public enum Code: String, Sendable, Hashable, CaseIterable {
        /// The stored-form version is not 1.
        case version
        /// The id is not a lowercase slug of 1 … 32 characters.
        case id
        /// The column count lies outside 2 … 12.
        case columns
        /// The row count lies outside 2 … 12.
        case rows
        /// The route has fewer than 2 or more than 32 cells, or a cell outside the grid.
        case route
        /// Two consecutive route cells are not neighbours (Manhattan distance 1).
        case routeStep
        /// A route cell appears twice.
        case routeRepeat
        /// The loop length lies outside 2 … 8.
        case loop
        /// Fewer than 1 or more than 6 gates, gate indices unsorted or repeated, or one outside 1 … route.count − 1.
        case gates
        /// Not one pattern per gate, a pattern not exactly `loop` long, or a value other than 0 and 1.
        case patterns
        /// The locked list is unsorted, repeats, names no gate, or locks every gate.
        case locked
        /// Fewer than 1 or more than 3 sentinels, or the five sentinel lists of unequal length.
        case sentinels
        /// An axis other than 0 (along the row) and 1 (along the column).
        case axes
        /// An amplitude outside 1 … 4.
        case amplitudes
        /// A pivot outside the grid, or a corridor (pivot ± A along the axis) leaving it.
        case corridors
        /// A start offset outside −A … +A.
        case offsets
        /// A start direction other than +1 and −1, or pointing outward at an end (+1 at +A, −1 at −A).
        case directions
        /// Two sentinels' corridors share a cell.
        case overlap
        /// The hold lies outside 0 … 6.
        case hold
        /// The horizon lies outside 1 … 120.
        case horizon
        /// The budget lies outside 1 … 40.
        case budget
        /// The traveler and a sentinel share a cell at tick 0.
        case startContact
        /// The start patterns already let the traveler escape.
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

    /// The stable reason code "r3-g20." + the code's raw value (for example "r3-g20.corridors"). Cost: O(1).
    public var reasonCode: String { "r3-g20." + code.rawValue }
}

/// The gate patterns, the puzzle state: for every gate, one value per loop slot, 1 when the gate is open during every
/// step from tick t to t + 1 with t mod loop equal to that slot, 0 when it is closed.
///
/// Range (for patterns of a level): one list per gate, each exactly `loop` values of 0 or 1; a locked gate's list is
/// the stored one. The initializer does not check its values; the run never traps on other values (contract
/// §Malformed patterns). Encodes as {"gates": [[…], …]}. Cost: O(gates · slots). Deterministic.
public struct LabyrinthPatterns: Sendable, Hashable, Codable {
    /// The slot values of every gate, one list per gate.
    public let gates: [[Int]]

    /// The patterns of `gates`, unchecked. Cost: O(gates).
    public init(gates: [[Int]]) {
        self.gates = gates
    }

    /// Whether `gate` is open during the step from tick `tick` to `tick` + 1 of a level of loop length `loop`: its
    /// value in slot `RingTurns.wrapped(tick, count: loop)` is 1. False when `loop` < 1, the gate or that slot is
    /// missing, or the value is anything but 1; slots past `loop` are never read.
    ///
    /// Cost: O(1). Deterministic; never traps.
    public func isOpen(_ gate: Int, atTick tick: Int, loop: Int) -> Bool {
        guard loop >= 1, gate >= 0, gate < gates.count else { return false }
        let slot: Int = RingTurns.wrapped(tick, count: loop)
        guard slot < gates[gate].count else { return false }
        return gates[gate][slot] == 1
    }

    /// The canonical text line for digests: the gates joined by "|", each its slot values written one after the other
    /// (for example "0001|1000|0010"); "" for no gates. Cost: O(gates · slots). Deterministic.
    public var line: String {
        var parts: [String] = []
        for gate in gates {
            var text: String = ""
            for value in gate { text += String(value) }
            parts.append(text)
        }
        return parts.joined(separator: "|")
    }
}

/// One move of the puzzle: the slot `slot` of gate `gate` is toggled (opened when closed, closed when open).
///
/// Synthesized `Codable` ({"gate": …, "slot": …}). Cost: O(1). Deterministic.
public struct LabyrinthToggle: Sendable, Hashable, Codable {
    /// The gate index.
    public let gate: Int
    /// The loop slot.
    public let slot: Int

    /// The toggle of `slot` of `gate`, unchecked. Cost: O(1).
    public init(gate: Int, slot: Int) {
        self.gate = gate
        self.slot = slot
    }
}

/// A checked Time-Lock Labyrinth level: integer-only, versioned, with a canonical encoding and fingerprint.
///
/// Gates and sentinels are indexed in stored order. `Codable`: encoding writes the stored form of the file header;
/// decoding re-checks every rule and throws a ``TimeLockLabyrinthError``. ``decode(_:)`` additionally accepts only
/// canonical bytes.
public struct TimeLockLabyrinthLevel: Codable, Sendable, Hashable {
    /// The stored-form version: 1.
    public static let schemaVersion: Int = 1
    /// The fewest columns and rows: 2.
    public static let minSide: Int = 2
    /// The most columns and rows: 12.
    public static let maxSide: Int = 12
    /// The shortest route: 2 cells.
    public static let minRoute: Int = 2
    /// The longest route: 32 cells.
    public static let maxRoute: Int = 32
    /// The most gates a level may have: 6.
    public static let maxGates: Int = 6
    /// The shortest loop: 2 slots.
    public static let minLoop: Int = 2
    /// The longest loop: 8 slots.
    public static let maxLoop: Int = 8
    /// The most sentinels a level may have: 3.
    public static let maxSentinels: Int = 3
    /// The largest amplitude: 4 cells either side of the pivot.
    public static let maxAmplitude: Int = 4
    /// The longest hold: 6 ticks.
    public static let maxHold: Int = 6
    /// The longest horizon: 120 ticks.
    public static let maxHorizon: Int = 120
    /// The largest edit budget: 40.
    public static let maxBudget: Int = 40
    /// The most pattern sets the judgement digest walks: 4,096 (the certified fixture has exactly 4,096).
    public static let digestLimit: Int = 4_096
    /// The longest id: 32 characters.
    static let maxIDLength: Int = 32

    /// The stored-form version of this level: always 1.
    public let version: Int
    /// The lowercase slug id, 1 … 32 characters of [a-z0-9-].
    public let id: String
    /// The number of columns, 2 … 12 (column 0 west).
    public let columns: Int
    /// The number of rows, 2 … 12 (row 0 north).
    public let rows: Int
    /// The route: 2 … 32 distinct cells, each a neighbour of the one before; the first is the entry, the last the exit.
    public let route: [Int]
    /// The route index of every gate: 1 … 6 sorted, distinct indices in 1 … route.count − 1.
    public let gateIndices: [Int]
    /// The stored pattern of every gate: exactly `loop` values of 0 or 1 (the start patterns).
    public let gatePatterns: [[Int]]
    /// The loop length, 2 … 8 slots.
    public let loop: Int
    /// The locked gates, sorted and distinct, at most gate count − 1; their patterns stay the stored ones.
    public let locked: [Int]
    /// The pivot cell of every sentinel, 1 … 3 sentinels.
    public let sentinelPivots: [Int]
    /// The axis of every sentinel: 0 along the row (the column changes), 1 along the column (the row changes).
    public let sentinelAxes: [Int]
    /// The amplitude A of every sentinel, 1 … 4.
    public let sentinelAmplitudes: [Int]
    /// The start offset of every sentinel, −A … +A.
    public let sentinelOffsets: [Int]
    /// The start direction of every sentinel, +1 or −1, pointing inward at an end.
    public let sentinelDirections: [Int]
    /// The hold, 0 … 6: the ticks the traveler must stand on the exit after its arrival without a contact.
    public let hold: Int
    /// The horizon, 1 … 120: the run covers ticks 0 … horizon.
    public let horizon: Int
    /// The edit budget, 1 … 40: one edit per toggle.
    public let budget: Int
    /// True only in negative fixtures: no pattern set lets the traveler escape, so a commit reports `impossible`.
    public let certifiedImpossible: Bool

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(route² + gates · loop + corridor cells) for the checks (at most 32 cells, 6 gates, 8 slots and 27
    /// corridor cells) plus one physical judgement of the start (at most 120 traveler moves, 360 shuttle steps and 726
    /// pair tests). Deterministic.
    /// - Throws: the first ``TimeLockLabyrinthError`` in that order.
    public init(version: Int = 1, id: String, columns: Int, rows: Int, route: [Int], gateIndices: [Int],
                gatePatterns: [[Int]], loop: Int, locked: [Int] = [], sentinelPivots: [Int], sentinelAxes: [Int],
                sentinelAmplitudes: [Int], sentinelOffsets: [Int], sentinelDirections: [Int], hold: Int,
                horizon: Int, budget: Int, certifiedImpossible: Bool = false) throws(TimeLockLabyrinthError) {
        let grid: CellGrid = try Self.checkGrid(version: version, id: id, columns: columns, rows: rows)
        try Self.checkRoute(grid, route: route)
        guard loop >= Self.minLoop, loop <= Self.maxLoop else {
            throw TimeLockLabyrinthError(.loop, detail: "loop \(loop)")
        }
        try Self.checkGates(routeCount: route.count, gateIndices: gateIndices, gatePatterns: gatePatterns,
                            loop: loop, locked: locked)
        try Self.checkSentinels(grid, pivots: sentinelPivots, axes: sentinelAxes, amplitudes: sentinelAmplitudes,
                                offsets: sentinelOffsets, directions: sentinelDirections)
        guard hold >= 0, hold <= Self.maxHold else { throw TimeLockLabyrinthError(.hold, detail: "hold \(hold)") }
        guard horizon >= 1, horizon <= Self.maxHorizon else {
            throw TimeLockLabyrinthError(.horizon, detail: "horizon \(horizon)")
        }
        guard budget >= 1, budget <= Self.maxBudget else {
            throw TimeLockLabyrinthError(.budget, detail: "budget \(budget)")
        }
        var bodies: [Int] = [route[0]]
        for sentinel in 0..<sentinelPivots.count {
            let cell: Int? = Self.cell(in: grid, pivot: sentinelPivots[sentinel], axis: sentinelAxes[sentinel],
                                       offset: sentinelOffsets[sentinel])
            bodies.append(cell ?? sentinelPivots[sentinel])
        }
        if let contact = BodyContact.first(previous: nil, current: bodies) {
            let place: Int = bodies[contact.first]
            throw TimeLockLabyrinthError(.startContact, detail: "traveler and s\(contact.second - 1) share cell "
                                            + "\(place) at tick 0")
        }
        self.version = version
        self.id = id
        self.columns = columns
        self.rows = rows
        self.route = route
        self.gateIndices = gateIndices
        self.gatePatterns = gatePatterns
        self.loop = loop
        self.locked = locked
        self.sentinelPivots = sentinelPivots
        self.sentinelAxes = sentinelAxes
        self.sentinelAmplitudes = sentinelAmplitudes
        self.sentinelOffsets = sentinelOffsets
        self.sentinelDirections = sentinelDirections
        self.hold = hold
        self.horizon = horizon
        self.budget = budget
        self.certifiedImpossible = certifiedImpossible
        let start: LabyrinthPatterns = startPatterns
        if case let .escaped(tick) = TimeLockLabyrinthRun.physicalJudge(self, start) {
            throw TimeLockLabyrinthError(.startSolved, detail: "start " + start.line + " escaped at tick \(tick)")
        }
    }

    /// The stored keys, sorted by the canonical encoder.
    private enum CodingKeys: String, CodingKey {
        case version, id, columns, rows, route, gateIndices, gatePatterns, loop, locked, sentinelPivots,
             sentinelAxes, sentinelAmplitudes, sentinelOffsets, sentinelDirections, hold, horizon, budget,
             certifiedImpossible
    }

    /// Decodes and re-checks a level: the version first (a version other than 1 throws "version" before any other
    /// field is read), then every field, then the validation order of the file header.
    ///
    /// Cost: O(size) plus the checks of the initializer. Deterministic.
    /// - Throws: a `DecodingError` for a missing or mistyped field, otherwise the first ``TimeLockLabyrinthError``.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let version: Int = try container.decode(Int.self, forKey: .version)
        guard version == Self.schemaVersion else {
            throw TimeLockLabyrinthError(.version, detail: "version \(version)")
        }
        try self.init(version: version,
                      id: try container.decode(String.self, forKey: .id),
                      columns: try container.decode(Int.self, forKey: .columns),
                      rows: try container.decode(Int.self, forKey: .rows),
                      route: try container.decode([Int].self, forKey: .route),
                      gateIndices: try container.decode([Int].self, forKey: .gateIndices),
                      gatePatterns: try container.decode([[Int]].self, forKey: .gatePatterns),
                      loop: try container.decode(Int.self, forKey: .loop),
                      locked: try container.decode([Int].self, forKey: .locked),
                      sentinelPivots: try container.decode([Int].self, forKey: .sentinelPivots),
                      sentinelAxes: try container.decode([Int].self, forKey: .sentinelAxes),
                      sentinelAmplitudes: try container.decode([Int].self, forKey: .sentinelAmplitudes),
                      sentinelOffsets: try container.decode([Int].self, forKey: .sentinelOffsets),
                      sentinelDirections: try container.decode([Int].self, forKey: .sentinelDirections),
                      hold: try container.decode(Int.self, forKey: .hold),
                      horizon: try container.decode(Int.self, forKey: .horizon),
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
    /// - Throws: a ``TimeLockLabyrinthError`` with reason code "r3-g20.encoding" (detail "unreadable" or
    ///   "noncanonical"), "r3-g20.version" or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        let level: TimeLockLabyrinthLevel
        do {
            level = try JSONDecoder().decode(TimeLockLabyrinthLevel.self, from: data)
        } catch {
            if let refusal = error as? TimeLockLabyrinthError { throw refusal }
            throw TimeLockLabyrinthError(.encoding, detail: "unreadable")
        }
        guard level.canonicalData() == data else {
            throw TimeLockLabyrinthError(.encoding, detail: "noncanonical")
        }
        return level
    }

    // MARK: Derived values

    /// The grid of ``rows`` × ``columns`` cells, numbered row-major (always valid for a checked level).
    /// Cost: O(1). Deterministic.
    public var grid: CellGrid {
        guard let grid = CellGrid(rows: rows, columns: columns) else {
            preconditionFailure("a checked level has 2 … 12 columns and rows")
        }
        return grid
    }

    /// The number of gates, 1 … 6 for a checked level. Cost: O(1).
    public var gateCount: Int {
        gateIndices.count
    }

    /// The number of sentinels, 1 … 3 for a checked level. Cost: O(1).
    public var sentinelCount: Int {
        sentinelPivots.count
    }

    /// The free gates: indices that are not locked, ascending (1 … 6 of them for a checked level).
    /// Cost: O(gates · locked). Deterministic.
    public var freeGates: [Int] {
        var result: [Int] = []
        for gate in 0..<gateCount where !locked.contains(gate) { result.append(gate) }
        return result
    }

    /// The start patterns: the stored ``gatePatterns``. Cost: O(gates).
    public var startPatterns: LabyrinthPatterns {
        LabyrinthPatterns(gates: gatePatterns)
    }

    /// The start shuttle of `sentinel` (its amplitude, start offset and start direction as a shared `ShuttleStep`);
    /// nil outside 0 ..< ``sentinelCount`` (a checked level's values always form a shuttle).
    ///
    /// Cost: O(1). Deterministic; never traps.
    public func startShuttle(_ sentinel: Int) -> ShuttleStep? {
        guard sentinel >= 0, sentinel < sentinelCount else { return nil }
        return ShuttleStep(amplitude: sentinelAmplitudes[sentinel], offset: sentinelOffsets[sentinel],
                           direction: sentinelDirections[sentinel])
    }

    /// The corridor of `sentinel`: its cells from offset −A to +A along its axis (2A + 1 cells); [] outside
    /// 0 ..< ``sentinelCount``.
    ///
    /// Cost: O(A). Deterministic; never traps.
    public func corridor(_ sentinel: Int) -> [Int] {
        guard sentinel >= 0, sentinel < sentinelCount else { return [] }
        return Self.corridorCells(in: grid, pivot: sentinelPivots[sentinel], axis: sentinelAxes[sentinel],
                                  amplitude: sentinelAmplitudes[sentinel])
    }

    /// The cell of `sentinel` at offset `offset` of its corridor (axis 0: the pivot's column + offset in its row; axis
    /// 1: the pivot's row + offset in its column). Nil outside 0 ..< ``sentinelCount`` or for an offset outside
    /// −A … +A.
    ///
    /// Cost: O(1). Deterministic; never traps.
    public func sentinelCell(_ sentinel: Int, offset: Int) -> Int? {
        guard sentinel >= 0, sentinel < sentinelCount else { return nil }
        let amplitude: Int = sentinelAmplitudes[sentinel]
        guard offset >= -amplitude, offset <= amplitude else { return nil }
        return Self.cell(in: grid, pivot: sentinelPivots[sentinel], axis: sentinelAxes[sentinel], offset: offset)
    }

    // MARK: Cell arithmetic (shared with the run)

    /// The cell at `offset` from `pivot` along `axis` (0: the column changes, 1: the row changes) by `CellGrid`
    /// arithmetic; nil when the pivot or the result lies outside the grid, or the axis is neither 0 nor 1.
    static func cell(in grid: CellGrid, pivot: Int, axis: Int, offset: Int) -> Int? {
        guard grid.contains(pivot) else { return nil }
        let row: Int = grid.row(of: pivot)
        let column: Int = grid.column(of: pivot)
        switch axis {
        case 0:
            guard offset >= -grid.columns, offset <= grid.columns else { return nil }
            return grid.index(row: row, column: column + offset)
        case 1:
            guard offset >= -grid.rows, offset <= grid.rows else { return nil }
            return grid.index(row: row + offset, column: column)
        default:
            return nil
        }
    }

    /// The in-grid cells of the corridor pivot − A … pivot + A along `axis`, from offset −A to +A.
    static func corridorCells(in grid: CellGrid, pivot: Int, axis: Int, amplitude: Int) -> [Int] {
        guard amplitude >= 0, amplitude <= maxAmplitude else { return [] }
        var cells: [Int] = []
        for offset in -amplitude...amplitude {
            if let cell = cell(in: grid, pivot: pivot, axis: axis, offset: offset) { cells.append(cell) }
        }
        return cells
    }

    // MARK: Validation

    /// The version, id, column and row rules; returns the level's grid.
    private static func checkGrid(version: Int, id: String, columns: Int,
                                  rows: Int) throws(TimeLockLabyrinthError) -> CellGrid {
        guard version == schemaVersion else {
            throw TimeLockLabyrinthError(.version, detail: "version \(version)")
        }
        guard CurriculumText.isSlug(id, maxLength: maxIDLength) else {
            throw TimeLockLabyrinthError(.id, detail: "id \(id)")
        }
        guard columns >= minSide, columns <= maxSide else {
            throw TimeLockLabyrinthError(.columns, detail: "columns \(columns)")
        }
        guard rows >= minSide, rows <= maxSide, let grid = CellGrid(rows: rows, columns: columns) else {
            throw TimeLockLabyrinthError(.rows, detail: "rows \(rows)")
        }
        return grid
    }

    /// Refuses, rule by rule over the whole route: its length and every cell in the grid ("route"), a step to a cell
    /// that is not a neighbour ("routeStep"), a repeated cell ("routeRepeat").
    private static func checkRoute(_ grid: CellGrid, route: [Int]) throws(TimeLockLabyrinthError) {
        guard route.count >= minRoute, route.count <= maxRoute else {
            throw TimeLockLabyrinthError(.route, detail: "route cells \(route.count)")
        }
        for index in 0..<route.count where !grid.contains(route[index]) {
            throw TimeLockLabyrinthError(.route, detail: "route cell \(route[index]) at index \(index) is off the grid")
        }
        for index in 1..<route.count where !grid.neighbours(of: route[index - 1]).contains(route[index]) {
            throw TimeLockLabyrinthError(.routeStep, detail: "route cells \(route[index - 1]) and \(route[index]) "
                                            + "are not neighbours")
        }
        for index in 1..<route.count {
            for earlier in 0..<index where route[earlier] == route[index] {
                throw TimeLockLabyrinthError(.routeRepeat, detail: "route cell \(route[index]) repeats at index "
                                                + "\(index)")
            }
        }
    }

    /// Refuses the gate indices ("gates"), the patterns ("patterns") and the locked list ("locked"), in that order.
    private static func checkGates(routeCount: Int, gateIndices: [Int], gatePatterns: [[Int]], loop: Int,
                                   locked: [Int]) throws(TimeLockLabyrinthError) {
        let count: Int = gateIndices.count
        guard count >= 1, count <= maxGates else { throw TimeLockLabyrinthError(.gates, detail: "gates \(count)") }
        for position in 1..<count where gateIndices[position] <= gateIndices[position - 1] {
            throw TimeLockLabyrinthError(.gates, detail: "gate order")
        }
        for index in gateIndices where index < 1 || index > routeCount - 1 {
            throw TimeLockLabyrinthError(.gates, detail: "gate at route index \(index) on a route of \(routeCount) "
                                            + "cells")
        }
        guard gatePatterns.count == count else {
            throw TimeLockLabyrinthError(.patterns, detail: "patterns \(gatePatterns.count) for gates \(count)")
        }
        for gate in 0..<count {
            guard gatePatterns[gate].count == loop else {
                throw TimeLockLabyrinthError(.patterns, detail: "g\(gate) pattern length \(gatePatterns[gate].count) "
                                                + "for loop \(loop)")
            }
            for value in gatePatterns[gate] where value != 0 && value != 1 {
                throw TimeLockLabyrinthError(.patterns, detail: "g\(gate) pattern value \(value)")
            }
        }
        for position in 1..<max(locked.count, 1) where locked[position] <= locked[position - 1] {
            throw TimeLockLabyrinthError(.locked, detail: "locked order")
        }
        for gate in locked where gate < 0 || gate >= count {
            throw TimeLockLabyrinthError(.locked, detail: "locked \(gate) is not a gate")
        }
        guard locked.count < count else { throw TimeLockLabyrinthError(.locked, detail: "every gate locked") }
    }

    /// Refuses, rule by rule over every sentinel: the count and list lengths ("sentinels"), an axis other than 0 and 1
    /// ("axes"), an amplitude outside 1 … 4 ("amplitudes"), a pivot or corridor off the grid ("corridors"), an offset
    /// outside −A … +A ("offsets"), a direction other than ±1 or pointing outward at an end ("directions"), two
    /// corridors sharing a cell ("overlap"). Every comparison is formed so that no value overflows.
    private static func checkSentinels(_ grid: CellGrid, pivots: [Int], axes: [Int], amplitudes: [Int],
                                       offsets: [Int], directions: [Int]) throws(TimeLockLabyrinthError) {
        let count: Int = pivots.count
        guard count >= 1, count <= maxSentinels else {
            throw TimeLockLabyrinthError(.sentinels, detail: "sentinels \(count)")
        }
        let lengths: [Int] = [axes.count, amplitudes.count, offsets.count, directions.count]
        for length in lengths where length != count {
            let detail: String = "sentinel lists \(count)/" + CurriculumText.joined(lengths)
            throw TimeLockLabyrinthError(.sentinels, detail: detail)
        }
        for sentinel in 0..<count where axes[sentinel] != 0 && axes[sentinel] != 1 {
            throw TimeLockLabyrinthError(.axes, detail: "s\(sentinel) axis \(axes[sentinel])")
        }
        for sentinel in 0..<count where amplitudes[sentinel] < 1 || amplitudes[sentinel] > maxAmplitude {
            throw TimeLockLabyrinthError(.amplitudes, detail: "s\(sentinel) amplitude \(amplitudes[sentinel])")
        }
        for sentinel in 0..<count {
            let pivot: Int = pivots[sentinel]
            guard grid.contains(pivot) else {
                throw TimeLockLabyrinthError(.corridors, detail: "s\(sentinel) pivot \(pivot) is off the grid")
            }
            let axis: Int = axes[sentinel]
            let amplitude: Int = amplitudes[sentinel]
            let along: Int = axis == 0 ? grid.column(of: pivot) : grid.row(of: pivot)
            let side: Int = axis == 0 ? grid.columns : grid.rows
            guard along >= amplitude, along <= side - 1 - amplitude else {
                throw TimeLockLabyrinthError(.corridors, detail: "s\(sentinel) corridor of pivot \(pivot) axis "
                                                + "\(axis) amplitude \(amplitude) leaves the grid")
            }
        }
        for sentinel in 0..<count where offsets[sentinel] < -amplitudes[sentinel]
            || offsets[sentinel] > amplitudes[sentinel] {
            throw TimeLockLabyrinthError(.offsets, detail: "s\(sentinel) offset \(offsets[sentinel])")
        }
        for sentinel in 0..<count {
            let direction: Int = directions[sentinel]
            let offset: Int = offsets[sentinel]
            let amplitude: Int = amplitudes[sentinel]
            let outward: Bool = (offset == amplitude && direction == 1) || (offset == -amplitude && direction == -1)
            guard direction == 1 || direction == -1, !outward else {
                throw TimeLockLabyrinthError(.directions, detail: "s\(sentinel) direction \(direction) "
                                                + "at offset \(offset)")
            }
        }
        var owners: [Int: Int] = [:]
        for sentinel in 0..<count {
            let cells: [Int] = corridorCells(in: grid, pivot: pivots[sentinel], axis: axes[sentinel],
                                             amplitude: amplitudes[sentinel])
            for cell in cells {
                if let owner = owners[cell] {
                    throw TimeLockLabyrinthError(.overlap, detail: "s\(owner) and s\(sentinel) share corridor cell "
                                                    + "\(cell)")
                }
                owners[cell] = sentinel
            }
        }
    }
}
