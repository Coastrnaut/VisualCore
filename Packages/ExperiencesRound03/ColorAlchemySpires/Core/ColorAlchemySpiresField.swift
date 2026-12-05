// ColorAlchemySpiresField — feature R03-G05-01 T-R03G0501-010 (FR-R03G0501-004 … 007, 010, 011; SC-R03G0501-004,
// 007; clarifications 1 … 5; research D1, D3 … D5; contract
// specs/r03-g05-01-domain-rules-normalized-action-cont/contracts/color-alchemy-spires-core.md). The exact light field
// of a level at a stacking: the tray left, the puzzle moves and their application, every beam's trace, the same-height
// exclusion, the judgement, the trace hash and the judgement digest. CPU integer truth on the shared hue ring
// (`HueStep`) and cell grid (`CellGrid`); the renderer only portrays it.
//
// Trace: a beam crosses the cells of its line in travel order (`CellGrid.rowCells` west to east, `columnCells` north to
// south). On each cell that is not a rock and whose stack reaches the beam's height, the hue becomes
// `hue.adding(turn)` of the disc kind at that height; otherwise it is unchanged. Beams never mix. Exclusion: for every
// pair of `CellGrid.pairs` (row-major, east before south) and every height 0 … heights − 1 in ascending order, the two
// cells conflict when neither is a rock and both stacks hold the same disc kind at that height (transfers are distinct,
// so the same kind is the same δ). Judgement: arrivals (the last hue of each trace), matches, conflicts, and the one
// reason of a non-solving board: the first beam whose arrival differs from its target, else the first conflict.
//
// Tray: the tray left of kind k is its count minus the discs of kind k on plinths; fixed spires never draw on it.
// Moves (the puzzle contract): for each plinth in row-major order, `place` of every kind in kind order, then `lift`.
// `apply` returns nil for a cell that is not an in-board plinth, an unknown kind, a kind with none left, a full stack,
// a lift from an empty stack, or stacks of another board size.
//
// Trace hash: `StableHash.sha256Hex` of one byte per hue (its raw value 0 … 11): beams in beam order, the hue after
// each cell in travel order. Judgement digest: breadth-first from the start stacks over the puzzle moves (move order,
// each new board once), nil as soon as more than 4,096 boards are reached; otherwise `StableHash.sha256Hex` of the
// UTF-8 text of one LF-terminated line per board in visiting order:
// `<stacks>|<arrivals>|<conflicts>|<reason>`, stacks as cells joined by ";" with each stack's kinds comma-separated
// (an empty stack is empty text), arrivals comma-separated raw hues, conflicts `<first>-<second>.<height>` joined by
// ";", the reason `hue.<beam>`, `conflict.<first>-<second>.<height>` or `-` when solved.
//
// Constraint evaluators — feature R03-G05-02 T-R03G0502-006 (FR-R03G0502-002, 007; research D4; contract
// specs/r03-g05-02-deterministic-solver-proof-and-repl/contracts/color-alchemy-spires-solver.md), added without
// editing any line above: `trayHolds` reads `trayLeft`, `beamHolds` the judge's arrival (the last hue of `trace`, or
// the source of a beam with an empty line), and `pairHolds` the same `disc` test as `conflicts` for one pair at every
// height. A board of the level is solved by the judge exactly when every tray kind, beam and pair holds; the solver and
// the certificate checker judge constraints only through them, so the judge, the trace hash and the judgement digest
// are unchanged.

import Foundation
import VisualCoreMath

/// Every cell's stack of disc kind indices, bottom (height 0) to top, in row-major cell order.
///
/// This is the puzzle state: plinths as built, rocks empty, fixed spires as stored. Stacks are never sorted. Ranges
/// (for boards of a level): one entry per cell, at most `heights` kinds each, each an index into the tray; the field
/// never traps on other values. Cost: O(cells). Deterministic.
public struct SpireStacks: Sendable, Hashable, Codable {
    /// The stack of every cell, bottom to top.
    public var cells: [[Int]]

    /// The stacks `cells`, unchecked. Cost: O(cells).
    public init(cells: [[Int]]) {
        self.cells = cells
    }
}

/// One same-height conflict: the neighbour cells of `pair` hold the same disc kind at `height`.
///
/// Ranges: `pair` from `CellGrid.pairs` (first < second), `height` 0 … heights − 1. Cost: O(1). Deterministic.
public struct SpireConflict: Sendable, Hashable {
    /// The two orthogonally neighbouring cells.
    public let pair: CellPair
    /// The height both discs sit at.
    public let height: Int

    /// The conflict of `pair` at `height`, unchecked. Cost: O(1).
    public init(pair: CellPair, height: Int) {
        self.pair = pair
        self.height = height
    }
}

/// The one reason a board is not solved: the first wrong beam, else the first same-height conflict.
///
/// Cost: O(1). Deterministic.
public enum SpireBlock: Sendable, Hashable {
    /// Beam `beam` (an index in beam order) arrives with a hue other than its target.
    case wrongHue(beam: Int)
    /// Every beam matches, but this neighbour pair conflicts (the first pair in grid order, at its lowest height).
    case conflict(SpireConflict)
}

/// The full judgement of one board: every beam's arrival and match, every conflict and the reported reason.
///
/// Ranges: `arrivals` and `matches` one entry per beam in beam order; `conflicts` in `CellGrid.pairs` order, heights
/// ascending within a pair. Cost: O(1) per property. Deterministic.
public struct SpireJudgement: Sendable, Equatable {
    /// The hue each beam arrives with, in beam order.
    public let arrivals: [HueStep]
    /// Whether each beam arrives with its target, in beam order.
    public let matches: [Bool]
    /// Every same-height conflict, in pair order, then height.
    public let conflicts: [SpireConflict]
    /// The reported reason, or nil when the board is solved.
    public let reason: SpireBlock?

    /// The judgement of the given parts, unchecked. Cost: O(1).
    public init(arrivals: [HueStep], matches: [Bool], conflicts: [SpireConflict], reason: SpireBlock?) {
        self.arrivals = arrivals
        self.matches = matches
        self.conflicts = conflicts
        self.reason = reason
    }

    /// True when every beam matches and no pair conflicts (no reason). Cost: O(1). Deterministic.
    public var isSolved: Bool { reason == nil }
}

/// One puzzle move: place a disc of tray kind `kind` on top of `cell`, or lift the top disc of `cell` into the tray.
///
/// Ranges: any integers (``ColorAlchemySpiresField/apply(_:to:in:)`` refuses the ones a level does not allow).
/// Cost: O(1). Deterministic.
public enum SpireMove: Sendable, Hashable, Codable {
    /// Place one disc of `kind` on top of the stack of `cell`.
    case place(cell: Int, kind: Int)
    /// Lift the top disc of `cell` back into the tray.
    case lift(cell: Int)
}

/// The exact light field of a Color Alchemy Spires level: pure functions of the level and a board's stacks.
public enum ColorAlchemySpiresField {
    /// The largest number of boards ``judgementDigest(_:)`` visits: 4,096.
    public static let digestLimit: Int = 4_096

    /// The discs of each tray kind not on a plinth: count minus the discs of that kind on the plinths of `stacks`;
    /// fixed spires and rocks never count. One entry per kind; negative when a board overdraws a kind.
    ///
    /// Cost: O(cells · heights + kinds). Deterministic; never traps.
    public static func trayLeft(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> [Int] {
        var left: [Int] = []
        left.reserveCapacity(level.tray.count)
        for kind in level.tray { left.append(kind.count) }
        let shared: Int = min(level.cells.count, stacks.cells.count)
        for cell in 0..<shared where level.cells[cell].kind == .plinth {
            for disc in stacks.cells[cell] where disc >= 0 && disc < left.count { left[disc] -= 1 }
        }
        return left
    }

    /// The puzzle moves of `level`, in a fixed order: for each plinth in row-major order, a place of every kind in
    /// kind order, then a lift. At most 36 · 7 moves.
    ///
    /// Cost: O(cells · kinds). Deterministic.
    public static func moves(_ level: ColorAlchemySpiresLevel) -> [SpireMove] {
        var result: [SpireMove] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) {
            for kind in 0..<level.tray.count { result.append(.place(cell: cell, kind: kind)) }
            result.append(.lift(cell: cell))
        }
        return result
    }

    /// The stacks after `move`, or nil when the move is refused: a cell that is not an in-board plinth, stacks of
    /// another size, an unknown kind, a kind with no disc left, a full stack, or a lift from an empty stack.
    ///
    /// Cost: O(cells · heights). Deterministic; never traps; the budget is not part of the puzzle.
    public static func apply(_ move: SpireMove, to stacks: SpireStacks,
                             in level: ColorAlchemySpiresLevel) -> SpireStacks? {
        guard stacks.cells.count == level.cells.count else { return nil }
        switch move {
        case let .place(cell, kind):
            guard level.isBuildable(cell), kind >= 0, kind < level.tray.count else { return nil }
            guard stacks.cells[cell].count < level.heights else { return nil }
            var used: Int = 0
            for index in 0..<level.cells.count where level.cells[index].kind == .plinth {
                for disc in stacks.cells[index] where disc == kind { used += 1 }
            }
            guard used < level.tray[kind].count else { return nil }
            var next: SpireStacks = stacks
            next.cells[cell].append(kind)
            return next
        case let .lift(cell):
            guard level.isBuildable(cell), !stacks.cells[cell].isEmpty else { return nil }
            var next: SpireStacks = stacks
            next.cells[cell].removeLast()
            return next
        }
    }

    /// The hue of beam `beam` after each cell of its line, in travel order (row beams west to east, column beams
    /// north to south): `columns` or `rows` hues. Empty for a beam index outside the level.
    ///
    /// Cost: O(line length). Deterministic and exact; never traps.
    public static func trace(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks, beam: Int) -> [HueStep] {
        guard beam >= 0, beam < level.beams.count else { return [] }
        let light: SpireBeam = level.beams[beam]
        let line: [Int] = light.axis == .row ? level.grid.rowCells(light.index) : level.grid.columnCells(light.index)
        var hue: HueStep = light.source
        var result: [HueStep] = []
        result.reserveCapacity(line.count)
        for cell in line {
            if let kind = disc(level, stacks: stacks, cell: cell, height: light.height) {
                hue = hue.adding(level.tray[kind].turn.rawValue)
            }
            result.append(hue)
        }
        return result
    }

    /// Every same-height conflict: for each pair of `CellGrid.pairs` (row-major, east before south) and each height
    /// in ascending order, the pairs whose two cells hold the same disc kind there (rocks never conflict).
    ///
    /// Cost: O(pairs · heights), at most 60 · 3 tests. Deterministic; never traps.
    public static func conflicts(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> [SpireConflict] {
        var result: [SpireConflict] = []
        for pair in level.grid.pairs {
            for height in 0..<level.heights {
                guard let a = disc(level, stacks: stacks, cell: pair.first, height: height),
                      let b = disc(level, stacks: stacks, cell: pair.second, height: height),
                      a == b else { continue }
                result.append(SpireConflict(pair: pair, height: height))
            }
        }
        return result
    }

    /// The judgement of `stacks`: every arrival, every match, every conflict and the reported reason (the first wrong
    /// beam in beam order, else the first conflict).
    ///
    /// Cost: O(beams · 6 + pairs · heights), a few hundred integer steps at the limits. Deterministic; depends only
    /// on the level and the stacks.
    public static func judge(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> SpireJudgement {
        var arrivals: [HueStep] = []
        var matches: [Bool] = []
        var reason: SpireBlock? = nil
        for index in 0..<level.beams.count {
            let arrival: HueStep = trace(level, stacks: stacks, beam: index).last ?? level.beams[index].source
            let match: Bool = arrival == level.beams[index].target
            arrivals.append(arrival)
            matches.append(match)
            if !match, reason == nil { reason = .wrongHue(beam: index) }
        }
        let found: [SpireConflict] = conflicts(level, stacks: stacks)
        if reason == nil, let first = found.first { reason = .conflict(first) }
        return SpireJudgement(arrivals: arrivals, matches: matches, conflicts: found, reason: reason)
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of one byte per hue: beams in beam order,
    /// the hue after each cell of the line in travel order.
    ///
    /// Cost: O(beams · 6). Deterministic and identical on every platform.
    public static func traceHash(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks) -> String {
        var bytes: [UInt8] = []
        for beam in 0..<level.beams.count {
            for hue in trace(level, stacks: stacks, beam: beam) { bytes.append(UInt8(hue.rawValue)) }
        }
        return StableHash.sha256Hex(bytes)
    }

    /// The SHA-256 of the canonical text of every board reachable from the start by puzzle moves (breadth-first, in
    /// move order; see the file header for the line format); nil as soon as more than ``digestLimit`` (4,096) boards
    /// are reached.
    ///
    /// Cost: O(boards · moves · cells · heights), at most 4,097 boards. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: ColorAlchemySpiresLevel) -> String? {
        let list: [SpireMove] = moves(level)
        let start: SpireStacks = level.startStacks
        var seen: Set<SpireStacks> = [start]
        var queue: [SpireStacks] = [start]
        var head: Int = 0
        var text: String = ""
        while head < queue.count {
            let board: SpireStacks = queue[head]
            head += 1
            text += digestLine(stacks: board, judgement: judge(level, stacks: board))
            for move in list {
                guard let next = apply(move, to: board, in: level), !seen.contains(next) else { continue }
                seen.insert(next)
                if seen.count > digestLimit { return nil }
                queue.append(next)
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// One LF-terminated digest line of a board and its judgement (see the file header for the format).
    static func digestLine(stacks: SpireStacks, judgement: SpireJudgement) -> String {
        var cellTexts: [String] = []
        for stack in stacks.cells { cellTexts.append(joined(stack)) }
        var hues: [Int] = []
        for arrival in judgement.arrivals { hues.append(arrival.rawValue) }
        var conflictTexts: [String] = []
        for conflict in judgement.conflicts { conflictTexts.append(conflictText(conflict)) }
        let reason: String
        switch judgement.reason {
        case .none: reason = "-"
        case let .wrongHue(beam)?: reason = "hue.\(beam)"
        case let .conflict(conflict)?: reason = "conflict." + conflictText(conflict)
        }
        return cellTexts.joined(separator: ";") + "|" + joined(hues) + "|" + conflictTexts.joined(separator: ";")
            + "|" + reason + "\n"
    }

    /// The digest text of a conflict: `<first>-<second>.<height>`.
    private static func conflictText(_ conflict: SpireConflict) -> String {
        "\(conflict.pair.first)-\(conflict.pair.second).\(conflict.height)"
    }

    /// The comma-separated decimal text of `values`.
    private static func joined(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }

    /// The disc kind at `height` on `cell`, or nil for a rock, a cell outside the level or the stacks, a stack below
    /// that height, or a kind outside the tray.
    private static func disc(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks, cell: Int,
                             height: Int) -> Int? {
        guard cell >= 0, cell < level.cells.count, cell < stacks.cells.count,
              level.cells[cell].kind != .rock, height >= 0 else { return nil }
        let stack: [Int] = stacks.cells[cell]
        guard height < stack.count else { return nil }
        let kind: Int = stack[height]
        guard kind >= 0, kind < level.tray.count else { return nil }
        return kind
    }
}

// MARK: - Constraint evaluators (R03-G05-02)

extension ColorAlchemySpiresField {
    /// Whether tray kind `kind` is not overdrawn by `stacks`: ``trayLeft(_:stacks:)`` of that kind is at least 0
    /// (only plinth discs count). True for a kind outside 0 ..< `level.tray.count`.
    ///
    /// Range: any integer `kind`, any stacks. Cost: O(cells · heights + kinds). Deterministic; never traps.
    public static func trayHolds(_ level: ColorAlchemySpiresLevel, kind: Int, stacks: SpireStacks) -> Bool {
        guard kind >= 0, kind < level.tray.count else { return true }
        return trayLeft(level, stacks: stacks)[kind] >= 0
    }

    /// Whether beam `beam` arrives with its target hue: the judge's arrival, the last hue of
    /// ``trace(_:stacks:beam:)`` (the source when the trace is empty). False for a beam outside 0 ..< beams.
    ///
    /// Range: any integer `beam`, any stacks. Cost: O(line length), at most 6 cells. Deterministic; never traps.
    public static func beamHolds(_ level: ColorAlchemySpiresLevel, beam: Int, stacks: SpireStacks) -> Bool {
        guard beam >= 0, beam < level.beams.count else { return false }
        let arrival: HueStep = trace(level, stacks: stacks, beam: beam).last ?? level.beams[beam].source
        return arrival == level.beams[beam].target
    }

    /// Whether the neighbour pair `level.grid.pairs[pair]` holds no equal disc kind at any height 0 … heights − 1
    /// (the test of ``conflicts(_:stacks:)``; rocks never conflict). True for a pair index outside the grid's pairs.
    ///
    /// Range: any integer `pair`, any stacks. Cost: O(pairs + heights) (the grid's pair list is built once per call,
    /// at most 60 pairs, then at most 3 height tests). Deterministic; never traps.
    public static func pairHolds(_ level: ColorAlchemySpiresLevel, pair: Int, stacks: SpireStacks) -> Bool {
        let pairs: [CellPair] = level.grid.pairs
        guard pair >= 0, pair < pairs.count else { return true }
        let cells: CellPair = pairs[pair]
        for height in 0..<level.heights {
            guard let a = disc(level, stacks: stacks, cell: cells.first, height: height),
                  let b = disc(level, stacks: stacks, cell: cells.second, height: height),
                  a == b else { continue }
            return false
        }
        return true
    }
}
