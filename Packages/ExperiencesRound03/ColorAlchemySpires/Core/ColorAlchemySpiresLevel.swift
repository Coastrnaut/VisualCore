// ColorAlchemySpiresLevel — feature R03-G05-01 T-R03G0501-008 (FR-R03G0501-001 … 004; SC-R03G0501-001, 002;
// clarifications 1 … 3; research D1, D3, D4; contract
// specs/r03-g05-01-domain-rules-normalized-action-cont/contracts/color-alchemy-spires-core.md). An immutable, checked
// Color Alchemy Spires level: a rectangular board of plinths, rocks and fixed spires on the shared `CellGrid`, 1 … 3
// heights, a tray of 1 … 6 disc kinds, 1 … 12 beams along rows (west to east) and columns (north to south), the move
// budget and the hold length (7).
//
// Ranges: id a lowercase slug [a-z0-9-] of 1 … 64 characters; rows 2 … 6, columns 2 … 6, heights 1 … 3; cells
// rows · columns entries in row-major order (row 0 north), each a plinth (its starting stack, 0 … heights discs), a
// rock (no disc) or a fixed spire (1 … heights discs), every disc a kind index into the tray, stacks bottom to top;
// tray 1 … 6 kinds, transfer 1 … 11 strictly ascending (so distinct), count 1 … 9, each count at least the discs of
// that kind on plinths at the start (fixed spires never draw on the tray); beams 1 … 12, axis row or column, index
// within the board, height 0 … heights − 1, source and target 0 … 11, at most one beam per line per height; no two
// fixed spires already in conflict; budget 1 … 50; hold 7; the start must not already satisfy the win predicate.
//
// Validation order (plan §Fail-closed): schema, id, rows, columns, heights, tray (the kind count, then per kind its
// transfer, count, repeat and order), cells (the count, then per cell its kind, stack height and disc kinds), the stock
// (tray counts against the starting plinth stacks), beams (the count, then per beam axis, index, height, hues and
// duplicate), fixed conflicts (pair order, then height), budget, hold, and the start not already solved. The first bad
// value throws a ``ColorAlchemySpiresError`` whose `reasonCode` is "r3-g05." + its field.
//
// Stored form: JSON schema 1 (`JSONEncoder` with `.sortedKeys`, no whitespace) plus one LF. Keys `beams`, `budget`,
// `cells`, `certifiedImpossible`, `columns`, `heights`, `hold`, `id`, `rows`, `schema`, `tray`; a beam is {axis,
// height, index, source, target} with the axis's raw name and plain integer hues, a cell {kind, stack} with the kind's
// raw name, a disc kind {count, transfer}. The fingerprint is `StableHash.sha256Hex` of exactly those bytes. Decode
// order: unreadable JSON → `encoding("unreadable")`; schema other than 1 → `schema(n)`; a missing or mistyped field →
// `encoding("unreadable")`; then the validation order above, where an unknown cell kind is `cell(index, "kind")`, an
// unknown axis `beam(index, "axis")` and a hue outside 0 … 11 `beam(index, "hue")`; bytes that differ from the
// canonical encoding of the decoded level → `encoding("noncanonical")`. Modelled on Prism Symphony (R03-G03-01) and
// Harmonic Archipelago (R03-G04-01).

import Foundation
import VisualCoreMath

/// The kind of one board cell: a buildable plinth, a rock (no spire; beams pass unchanged) or a fixed spire.
///
/// Stored by its raw name. Cost: O(1). Deterministic.
public enum SpireCellKind: String, Sendable, Codable, CaseIterable {
    /// A buildable plinth; its stored stack is the starting stack.
    case plinth
    /// A rock: holds no disc, never turns a beam and never takes part in the exclusion.
    case rock
    /// A fixed spire: its 1 … heights discs are part of the level and cannot be changed.
    case fixed
}

/// One board cell: its kind and its stack of disc kind indices, bottom (height 0) to top.
///
/// Ranges (checked by the level): a rock has no disc, a fixed spire 1 … heights discs, a plinth 0 … heights discs (its
/// starting stack); every disc is an index into the tray. Stacks are never sorted. Cost: O(1). Deterministic.
public struct SpireCell: Sendable, Equatable, Codable {
    /// The cell's kind.
    public let kind: SpireCellKind
    /// The disc kind indices from height 0 upward.
    public let stack: [Int]

    /// The cell of `kind` holding `stack` (bottom to top), unchecked (levels check it). Cost: O(stack).
    public init(kind: SpireCellKind, stack: [Int]) {
        self.kind = kind
        self.stack = stack
    }
}

/// One disc kind of the tray: the transfer it turns light by and the number of its discs.
///
/// Ranges (checked by the level): `transfer` 1 … 11 hue steps (11 is a turn of −1), `count` 1 … 9 discs, counting the
/// discs of the kind on plinths and in the tray (fixed spires excluded). Cost: O(1). Deterministic.
public struct DiscKind: Sendable, Equatable, Codable {
    /// The transfer δ in hue steps, 1 … 11.
    public let transfer: Int
    /// The number of discs of this kind, 1 … 9.
    public let count: Int

    /// The kind turning by `transfer` with `count` discs, unchecked (levels check it). Cost: O(1).
    public init(transfer: Int, count: Int) {
        self.transfer = transfer
        self.count = count
    }

    /// The transfer as a step of the shared hue ring: `HueStep(wrapping: transfer)`. Cost: O(1). Deterministic.
    public var turn: HueStep { HueStep(wrapping: transfer) }
}

/// The direction of a beam: along a row (west to east) or down a column (north to south).
///
/// Stored by its raw name. Cost: O(1). Deterministic.
public enum BeamAxis: String, Sendable, Codable, CaseIterable {
    /// Along row `index`, from the west edge to the east edge.
    case row
    /// Down column `index`, from the north edge to the south edge.
    case column
}

/// One beam of light: it crosses every cell of its line in travel order at one height and is turned only by the disc
/// at that height on each cell.
///
/// Ranges (checked by the level): `index` 0 … rows − 1 for a row beam, 0 … columns − 1 for a column beam; `height`
/// 0 … heights − 1; hues are `HueStep` values 0 … 11 (stored as plain integers). Cost: O(1). Deterministic.
public struct SpireBeam: Sendable, Equatable, Codable {
    /// The beam's line direction.
    public let axis: BeamAxis
    /// The row or column index of its line.
    public let index: Int
    /// The height it travels at, 0 … heights − 1.
    public let height: Int
    /// The hue it leaves its source with.
    public let source: HueStep
    /// The hue its receiver needs.
    public let target: HueStep

    /// The beam along `axis` line `index` at `height` from `source` to `target`, unchecked (levels check it).
    /// Cost: O(1).
    public init(axis: BeamAxis, index: Int, height: Int, source: HueStep, target: HueStep) {
        self.axis = axis
        self.index = index
        self.height = height
        self.source = source
        self.target = target
    }
}

/// Why a level was refused: the first bad value in the validation order, with a stable reason code.
public enum ColorAlchemySpiresError: Error, Sendable, Equatable {
    /// The schema is not 1 (the value found).
    case schema(Int)
    /// The id is not a lowercase slug [a-z0-9-] of 1 … 64 characters (the id found).
    case id(String)
    /// The row count is outside 2 … 6 (the value found).
    case rows(Int)
    /// The column count is outside 2 … 6 (the value found).
    case columns(Int)
    /// The height count is outside 1 … 3 (the value found).
    case heights(Int)
    /// A tray kind is refused: `index` (the kind count itself for "kinds") and "kinds" (not 1 … 6 kinds), "transfer"
    /// (outside 1 … 11), "count" (outside 1 … 9), "repeat" (the transfer of the previous kind again) or "order" (below
    /// the previous kind's transfer).
    case tray(index: Int, reason: String)
    /// A cell is refused: `index` (the cell count itself for "count") and "count" (not rows · columns cells), "kind"
    /// (an unknown stored kind), "rock" (a rock with discs), "fixed" (a fixed spire without a disc), "height" (more
    /// discs than heights) or "disc" (a kind index outside the tray).
    case cell(index: Int, reason: String)
    /// The starting plinth stacks use more discs of tray kind `kind` than its count.
    case stock(kind: Int)
    /// A beam is refused: `index` (the beam count itself for "count") and "count" (not 1 … 12 beams), "axis" (an
    /// unknown stored axis), "index" (outside the board), "height" (outside the heights), "hue" (a source or target
    /// outside 0 … 11) or "duplicate" (a second beam on one line at one height).
    case beam(index: Int, reason: String)
    /// Two fixed spires, the neighbour cells `first` < `second`, hold one disc kind at `height` (an unwinnable board).
    case fixedConflict(first: Int, second: Int, height: Int)
    /// The budget is outside 1 … 50 (the value found).
    case budget(Int)
    /// The hold is not 7 (the value found).
    case hold(Int)
    /// The start already satisfies the win predicate (nothing to do).
    case startSolved
    /// The stored bytes are unreadable ("unreadable") or not canonical ("noncanonical").
    case encoding(String)

    /// The stable reason code: "r3-g05.schema", "r3-g05.id", "r3-g05.rows", "r3-g05.columns", "r3-g05.heights",
    /// "r3-g05.tray", "r3-g05.cell", "r3-g05.stock", "r3-g05.beam", "r3-g05.fixed", "r3-g05.budget", "r3-g05.hold",
    /// "r3-g05.start" or "r3-g05.encoding". Cost: O(1). Deterministic.
    public var reasonCode: String {
        switch self {
        case .schema: "r3-g05.schema"
        case .id: "r3-g05.id"
        case .rows: "r3-g05.rows"
        case .columns: "r3-g05.columns"
        case .heights: "r3-g05.heights"
        case .tray: "r3-g05.tray"
        case .cell: "r3-g05.cell"
        case .stock: "r3-g05.stock"
        case .beam: "r3-g05.beam"
        case .fixedConflict: "r3-g05.fixed"
        case .budget: "r3-g05.budget"
        case .hold: "r3-g05.hold"
        case .startSolved: "r3-g05.start"
        case .encoding: "r3-g05.encoding"
        }
    }
}

/// A checked Color Alchemy Spires level: integer-only, versioned, with a canonical encoding and fingerprint.
public struct ColorAlchemySpiresLevel: Sendable, Equatable {
    /// The stored-form schema: 1.
    public static let schema: Int = 1
    /// The glow length in ticks a solved board is shown for: 7 (reported, never waited for).
    public static let hold: Int = 7
    /// The longest id: 64 characters.
    public static let maxIDLength: Int = 64
    /// The row count range: 2 … 6.
    public static let rowRange: ClosedRange<Int> = 2...6
    /// The column count range: 2 … 6.
    public static let columnRange: ClosedRange<Int> = 2...6
    /// The height count range: 1 … 3.
    public static let heightRange: ClosedRange<Int> = 1...3
    /// The tray kind count range: 1 … 6.
    public static let kindRange: ClosedRange<Int> = 1...6
    /// The transfer range in hue steps: 1 … 11.
    public static let transferRange: ClosedRange<Int> = 1...11
    /// The disc count range of one kind: 1 … 9.
    public static let countRange: ClosedRange<Int> = 1...9
    /// The beam count range: 1 … 12.
    public static let beamRange: ClosedRange<Int> = 1...12
    /// The budget range in moves: 1 … 50.
    public static let budgetRange: ClosedRange<Int> = 1...50

    /// The stored-form schema of this level: always 1.
    public let schema: Int
    /// The lowercase slug id, 1 … 64 characters of [a-z0-9-].
    public let id: String
    /// The row count, 2 … 6 (row 0 is the north edge).
    public let rows: Int
    /// The column count, 2 … 6.
    public let columns: Int
    /// The height count, 1 … 3.
    public let heights: Int
    /// Every cell in row-major order (rows · columns entries).
    public let cells: [SpireCell]
    /// The disc kinds, 1 … 6, transfers strictly ascending; a kind is its list index.
    public let tray: [DiscKind]
    /// The beams, 1 … 12, in beam order (the order of the reported reason).
    public let beams: [SpireBeam]
    /// The move budget, 1 … 50.
    public let budget: Int
    /// The hold length: always 7.
    public let hold: Int
    /// True only in negative fixtures: a solver proved that no stacking solves the level.
    public let certifiedImpossible: Bool
    /// The board's shared cell grid (rows × columns, row-major, row 0 north).
    public let grid: CellGrid

    /// Creates a checked level in the validation order of the file header; the first bad value throws.
    ///
    /// Cost: O(cells · heights + kinds + beams² + pairs · heights) plus one judgement of the start. Deterministic.
    /// - Throws: the first ``ColorAlchemySpiresError`` in that order.
    public init(id: String, rows: Int, columns: Int, heights: Int, cells: [SpireCell], tray: [DiscKind],
                beams: [SpireBeam], budget: Int, hold: Int = 7, certifiedImpossible: Bool = false,
                schema: Int = 1) throws(ColorAlchemySpiresError) {
        var rawCells: [StoredCell] = []
        for cell in cells { rawCells.append(StoredCell(cell)) }
        var rawBeams: [StoredBeam] = []
        for beam in beams { rawBeams.append(StoredBeam(beam)) }
        let grid: CellGrid = try Self.check(schema: schema, id: id, rows: rows, columns: columns, heights: heights,
                                            cells: rawCells, tray: tray, beams: rawBeams, budget: budget, hold: hold)
        self.schema = schema
        self.id = id
        self.rows = rows
        self.columns = columns
        self.heights = heights
        self.cells = cells
        self.tray = tray
        self.beams = beams
        self.budget = budget
        self.hold = hold
        self.certifiedImpossible = certifiedImpossible
        self.grid = grid
        if ColorAlchemySpiresField.judge(self, stacks: startStacks).isSolved { throw .startSolved }
    }

    /// Every cell's stack at the start: plinths their starting stacks, rocks empty, fixed spires as stored.
    ///
    /// Cost: O(cells · heights). Deterministic.
    public var startStacks: SpireStacks {
        var result: [[Int]] = []
        result.reserveCapacity(cells.count)
        for cell in cells { result.append(cell.stack) }
        return SpireStacks(cells: result)
    }

    /// Whether the player may build on `cell`: true for an in-board plinth, false for a rock, a fixed spire or any
    /// index outside the board. Range: any integer. Cost: O(1). Deterministic; never traps.
    public func isBuildable(_ cell: Int) -> Bool {
        grid.contains(cell) && cell < cells.count && cells[cell].kind == .plinth
    }

    /// The canonical stored form: `JSONEncoder` with `.sortedKeys` (no whitespace) followed by one LF.
    ///
    /// Deterministic and identical on every platform (integers, booleans and ASCII strings only). Cost: O(size).
    public func canonicalData() -> Data {
        var data: Data
        do {
            data = try Self.encoder.encode(Stored(level: self))
        } catch {
            preconditionFailure("a checked level always encodes: \(error)")
        }
        data.append(0x0A)
        return data
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``canonicalData()``: 64 characters. Cost: O(size).
    public var fingerprint: String {
        StableHash.sha256Hex(Array(canonicalData()))
    }

    /// Decodes and re-checks a stored level, accepting only its canonical bytes. Order: unreadable JSON, schema, a
    /// missing or mistyped field, the validation order of the file header, canonical bytes.
    ///
    /// Cost: O(size) plus one judgement of the start. Deterministic.
    /// - Throws: ``ColorAlchemySpiresError/encoding(_:)`` with "unreadable" or "noncanonical",
    ///   ``ColorAlchemySpiresError/schema(_:)`` or the first refused value of the validation order.
    public static func decode(_ data: Data) throws(ColorAlchemySpiresError) -> ColorAlchemySpiresLevel {
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .encoding("unreadable") }
        guard probe.schema == schema else { throw .schema(probe.schema) }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .encoding("unreadable") }
        _ = try check(schema: stored.schema, id: stored.id, rows: stored.rows, columns: stored.columns,
                      heights: stored.heights, cells: stored.cells, tray: stored.tray, beams: stored.beams,
                      budget: stored.budget, hold: stored.hold)
        var cells: [SpireCell] = []
        for raw in stored.cells {
            guard let kind = SpireCellKind(rawValue: raw.kind) else {
                preconditionFailure("a checked cell kind is always known")
            }
            cells.append(SpireCell(kind: kind, stack: raw.stack))
        }
        var beams: [SpireBeam] = []
        for raw in stored.beams {
            guard let axis = BeamAxis(rawValue: raw.axis), let source = HueStep(raw.source),
                  let target = HueStep(raw.target) else {
                preconditionFailure("a checked beam always has a known axis and hues")
            }
            beams.append(SpireBeam(axis: axis, index: raw.index, height: raw.height, source: source, target: target))
        }
        let level: ColorAlchemySpiresLevel = try ColorAlchemySpiresLevel(
            id: stored.id, rows: stored.rows, columns: stored.columns, heights: stored.heights, cells: cells,
            tray: stored.tray, beams: beams, budget: stored.budget, hold: stored.hold,
            certifiedImpossible: stored.certifiedImpossible, schema: stored.schema)
        guard level.canonicalData() == data else { throw .encoding("noncanonical") }
        return level
    }

    // MARK: Stored form

    /// The canonical encoder: sorted keys, no whitespace.
    static var encoder: JSONEncoder {
        let e: JSONEncoder = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    /// The schema alone, read first.
    private struct Probe: Decodable {
        let schema: Int
    }

    /// A cell in its stored form {kind, stack}, the kind unchecked.
    struct StoredCell: Codable, Equatable {
        let kind: String
        let stack: [Int]

        init(_ cell: SpireCell) {
            kind = cell.kind.rawValue
            stack = cell.stack
        }
    }

    /// A beam in its stored form {axis, height, index, source, target}, the axis and hues unchecked.
    struct StoredBeam: Codable, Equatable {
        let axis: String
        let height: Int
        let index: Int
        let source: Int
        let target: Int

        init(_ beam: SpireBeam) {
            axis = beam.axis.rawValue
            height = beam.height
            index = beam.index
            source = beam.source.rawValue
            target = beam.target.rawValue
        }
    }

    /// Every stored field.
    private struct Stored: Codable {
        let schema: Int
        let id: String
        let rows: Int
        let columns: Int
        let heights: Int
        let cells: [StoredCell]
        let tray: [DiscKind]
        let beams: [StoredBeam]
        let budget: Int
        let hold: Int
        let certifiedImpossible: Bool

        init(level: ColorAlchemySpiresLevel) {
            schema = level.schema
            id = level.id
            rows = level.rows
            columns = level.columns
            heights = level.heights
            var rawCells: [StoredCell] = []
            for cell in level.cells { rawCells.append(StoredCell(cell)) }
            cells = rawCells
            tray = level.tray
            var rawBeams: [StoredBeam] = []
            for beam in level.beams { rawBeams.append(StoredBeam(beam)) }
            beams = rawBeams
            budget = level.budget
            hold = level.hold
            certifiedImpossible = level.certifiedImpossible
        }
    }

    // MARK: Validation

    /// Every rule of the file header's order except the solved start (which needs the built level); returns the
    /// board's grid.
    private static func check(schema: Int, id: String, rows: Int, columns: Int, heights: Int, cells: [StoredCell],
                              tray: [DiscKind], beams: [StoredBeam], budget: Int,
                              hold: Int) throws(ColorAlchemySpiresError) -> CellGrid {
        guard schema == Self.schema else { throw .schema(schema) }
        try checkID(id)
        guard rowRange.contains(rows) else { throw .rows(rows) }
        guard columnRange.contains(columns) else { throw .columns(columns) }
        guard heightRange.contains(heights) else { throw .heights(heights) }
        guard let grid = CellGrid(rows: rows, columns: columns) else { throw .rows(rows) }
        try checkTray(tray)
        try checkCells(cells, count: grid.count, heights: heights, kinds: tray.count)
        try checkStock(cells, tray: tray)
        try checkBeams(beams, rows: rows, columns: columns, heights: heights)
        try checkFixed(cells, grid: grid, heights: heights)
        guard budgetRange.contains(budget) else { throw .budget(budget) }
        guard hold == Self.hold else { throw .hold(hold) }
        return grid
    }

    /// Refuses an id that is not 1 … 64 characters of [a-z0-9-].
    private static func checkID(_ id: String) throws(ColorAlchemySpiresError) {
        let scalars: String.UnicodeScalarView = id.unicodeScalars
        guard scalars.count >= 1, scalars.count <= maxIDLength else { throw .id(id) }
        for scalar in scalars {
            let v: UInt32 = scalar.value
            let lower: Bool = v >= 0x61 && v <= 0x7A
            let digit: Bool = v >= 0x30 && v <= 0x39
            guard lower || digit || v == 0x2D else { throw .id(id) }
        }
    }

    /// Refuses a kind count outside 1 … 6; per kind a transfer outside 1 … 11, a count outside 1 … 9, a transfer
    /// equal to the previous kind's ("repeat") or below it ("order").
    private static func checkTray(_ tray: [DiscKind]) throws(ColorAlchemySpiresError) {
        guard kindRange.contains(tray.count) else { throw .tray(index: tray.count, reason: "kinds") }
        for index in 0..<tray.count {
            let kind: DiscKind = tray[index]
            guard transferRange.contains(kind.transfer) else { throw .tray(index: index, reason: "transfer") }
            guard countRange.contains(kind.count) else { throw .tray(index: index, reason: "count") }
            if index > 0 {
                let previous: Int = tray[index - 1].transfer
                guard kind.transfer != previous else { throw .tray(index: index, reason: "repeat") }
                guard kind.transfer > previous else { throw .tray(index: index, reason: "order") }
            }
        }
    }

    /// Refuses a cell count other than rows · columns; per cell an unknown kind, a rock with discs, a fixed spire
    /// without a disc, more discs than heights, or a disc kind outside the tray.
    private static func checkCells(_ cells: [StoredCell], count: Int, heights: Int,
                                   kinds: Int) throws(ColorAlchemySpiresError) {
        guard cells.count == count else { throw .cell(index: cells.count, reason: "count") }
        for index in 0..<cells.count {
            let cell: StoredCell = cells[index]
            guard let kind = SpireCellKind(rawValue: cell.kind) else { throw .cell(index: index, reason: "kind") }
            if kind == .rock, !cell.stack.isEmpty { throw .cell(index: index, reason: "rock") }
            if kind == .fixed, cell.stack.isEmpty { throw .cell(index: index, reason: "fixed") }
            guard cell.stack.count <= heights else { throw .cell(index: index, reason: "height") }
            for disc in cell.stack where disc < 0 || disc >= kinds { throw .cell(index: index, reason: "disc") }
        }
    }

    /// Refuses starting plinth stacks that use more discs of a kind than its count (fixed spires never count).
    private static func checkStock(_ cells: [StoredCell], tray: [DiscKind]) throws(ColorAlchemySpiresError) {
        var used: [Int] = Array(repeating: 0, count: tray.count)
        for cell in cells where cell.kind == SpireCellKind.plinth.rawValue {
            for disc in cell.stack { used[disc] += 1 }
        }
        for kind in 0..<tray.count where used[kind] > tray[kind].count { throw .stock(kind: kind) }
    }

    /// Refuses a beam count outside 1 … 12; per beam an unknown axis, an index outside the board, a height outside
    /// the heights, a hue outside 0 … 11, or the line and height of an earlier beam.
    private static func checkBeams(_ beams: [StoredBeam], rows: Int, columns: Int,
                                   heights: Int) throws(ColorAlchemySpiresError) {
        guard beamRange.contains(beams.count) else { throw .beam(index: beams.count, reason: "count") }
        for index in 0..<beams.count {
            let beam: StoredBeam = beams[index]
            guard let axis = BeamAxis(rawValue: beam.axis) else { throw .beam(index: index, reason: "axis") }
            let lines: Int = axis == .row ? rows : columns
            guard beam.index >= 0, beam.index < lines else { throw .beam(index: index, reason: "index") }
            guard beam.height >= 0, beam.height < heights else { throw .beam(index: index, reason: "height") }
            guard HueStep(beam.source) != nil, HueStep(beam.target) != nil else {
                throw .beam(index: index, reason: "hue")
            }
            for earlier in 0..<index {
                let other: StoredBeam = beams[earlier]
                if other.axis == beam.axis, other.index == beam.index, other.height == beam.height {
                    throw .beam(index: index, reason: "duplicate")
                }
            }
        }
    }

    /// Refuses two neighbouring fixed spires with one disc kind at one height: the first pair in `CellGrid.pairs`
    /// order, at its lowest such height.
    private static func checkFixed(_ cells: [StoredCell], grid: CellGrid,
                                   heights: Int) throws(ColorAlchemySpiresError) {
        let fixed: String = SpireCellKind.fixed.rawValue
        for pair in grid.pairs where cells[pair.first].kind == fixed && cells[pair.second].kind == fixed {
            let a: [Int] = cells[pair.first].stack
            let b: [Int] = cells[pair.second].stack
            for height in 0..<heights where height < a.count && height < b.count && a[height] == b[height] {
                throw .fixedConflict(first: pair.first, second: pair.second, height: height)
            }
        }
    }
}
