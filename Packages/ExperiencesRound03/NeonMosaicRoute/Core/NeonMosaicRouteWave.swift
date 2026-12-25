// NeonMosaicRouteWave — feature R03-G12-01 T-R03G1201-010 (FR-R03G1201-004 … 007, 011; SC-R03G1201-004, 008; spec
// decisions 1 … 6, 8; research S4, S5; contract
// specs/r03-g12-01-domain-rules-normalized-action-cont/contracts/neon-mosaic-route-core.md). The exact colour wave of
// a level at an arrangement: the deterministic chain over the shared `CellGrid` neighbours with the shared
// `HueStep.adding`, the readout with the shared `HueGlyph`, the judgement with one reported reason, its sound prefix
// form for `ProductSearch` and `RefutationChecker`, the search variables and domains, the allowed swaps as shared
// `CellPair`s, the square ids, the readout hash, the judgement digest (`ReachableDigest`) and short text descriptions.
// CPU integer truth only; the renderer portrays it.
//
// Wave (decisions 1, 2, 5): the route starts on the source. From the current square of hue h the candidates are its
// open, unlit neighbours (in `CellGrid.neighbours(of:)` order: east, south, west, north) of hue `HueStep(wrapping:
// h).adding(δ)`. Two or more candidates: the wave forks (ending forked with the candidates). None: it stops, complete
// when every open square is lit, otherwise stalled. One: it is lit and becomes the current square. A lit square is
// never a candidate, so the wave takes at most (open squares − 1) steps of at most 4 neighbour tests. An arrangement
// shorter than the open squares reads the level's start hue for every missing entry; extra entries are ignored; a hue
// outside 0 … 11 steps from its value mod 12 and matches no candidate hue it does not equal.
//
// Judgement (decision 6; research S5): `impossible` on a `certifiedImpossible` level, before the wave is read;
// otherwise forked(at: the square where the wave forked, squares: the candidates), stalled(at: the square where it
// stopped, covered: the squares lit) or solved. `physicalJudge` ignores the flag.
//
// Prefix form (FR-R03G1201-007; plan §Fail-closed paths; research S4): the variables are the movable squares in
// row-major order, each domain the sorted distinct movable start hues; `prefix[i]` indexes the domain of variable i.
// Entries past the variable count are ignored and an entry outside the domain leaves its variable undecided. Pinned
// squares are always decided. Constraint 0 (multiset): some hue is decided on more movable squares than the movable
// tiles hold it. Constraint 1 (wave refuted while decided): the wave is followed from the source while every unlit
// open neighbour of the current square is decided; it refutes the prefix when it forks or stops with squares unlit,
// and stops judging (no refutation) at the first current square with an undecided unlit neighbour. Each decision it
// makes reads only decided squares, so every completion repeats it: no prefix that can still be completed into a
// solution is refuted (sound). On a full prefix within the multiset the wave is fully decided, so `firstViolation` is
// nil exactly when the arrangement solves. `certifiedImpossible` is not a constraint.
//
// Swaps (decisions 3, 4): a swap is the shared `CellPair` (first < second) of two orthogonally adjacent open squares,
// neither pinned, holding different hues; `swaps` lists them in `CellGrid.pairs` order.
//
// Square ids: "r<row>c<column>", both canonical decimals (no sign, no leading zero; `CurriculumText.canonicalInteger`);
// walls and squares outside the board have none.
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "board <rows>x<columns> delta <δ> source <source>" + LF +
// "squares " + every square in row-major order joined by ";" + LF + "route " + the route joined by "," + LF +
// "ending " + the ending's canonical text + LF. A wall square reads "<square>:#"; an open square
// "<square>:<hue><p if pinned><s if source>:<route index or ->" (the glyph follows from the hue). Example (the
// fixture's start): "board 3x3 delta 5 source 0\nsquares 0:0ps:0;1:5p:1;2:3:-;…;8:11:-\nroute 0,1\nending stalled\n".
//
// Digest: `ReachableDigest` from the start arrangement, successors the ``NeonMosaicRouteWave/swaps(_:_:)`` applied in
// order, one line per arrangement "<line> <judge canonicalText>" + LF, nil above 4,096 arrangements.

import VisualCoreMath
import VisualCoreSimulation

/// An arrangement of the mosaic: the hue on every open square, in row-major order of the open squares (pinned squares
/// at their level hue).
///
/// Range (for arrangements of a level): one hue 0 … 11 per open square, the movable hues a permutation of the level's.
/// The wave never traps on other values. Encodes as {"hues": […]}. Cost: O(squares). Deterministic.
public struct MosaicArrangement: Sendable, Hashable, Codable {
    /// One hue per open square, in row-major order of the open squares.
    public var hues: [Int]

    /// The arrangement of `hues`, unchecked. Cost: O(squares).
    public init(hues: [Int]) {
        self.hues = hues
    }

    /// The canonical text line for digests: the hues joined by "," (for example "0,5,3,1,8,4,10,6,11").
    /// Cost: O(squares). Deterministic.
    public var line: String {
        CurriculumText.joined(hues)
    }
}

/// How the wave ended.
///
/// Cost: O(1). Deterministic.
public enum MosaicWaveEnding: Sendable, Hashable {
    /// Every open square is lit.
    case complete
    /// No unlit neighbour of the last square carries the next hue, and squares are left unlit.
    case stalled
    /// Two or more unlit neighbours of the last square carry the next hue; `candidates` in `CellGrid` neighbour order
    /// (east, south, west, north).
    case forked(candidates: [Int])

    /// The stable text: "complete", "stalled" or "forked:" + the candidates joined by "," (for example "forked:1,3").
    /// Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .complete: return "complete"
        case .stalled: return "stalled"
        case let .forked(candidates): return "forked:" + CurriculumText.joined(candidates)
        }
    }
}

/// The colour wave of an arrangement: the squares in the order lit (starting with the source) and how it ended.
///
/// Range: 1 … 36 route squares, distinct. Cost: O(1) per member. Deterministic.
public struct MosaicWave: Sendable, Hashable {
    /// The lit squares in the order lit; the first is the source.
    public let route: [Int]
    /// How the wave ended.
    public let ending: MosaicWaveEnding

    /// The wave of `route` ending with `ending`, unchecked. Cost: O(1).
    public init(route: [Int], ending: MosaicWaveEnding) {
        self.route = route
        self.ending = ending
    }
}

/// What one square of the board shows.
///
/// Cost: O(1) per member. Deterministic.
public struct MosaicSquareReadout: Sendable, Hashable {
    /// The square (row-major index of the board).
    public let square: Int
    /// Whether the square is a wall (no tile).
    public let isWall: Bool
    /// The tile's hue, 0 … 11 for arrangements of the level; nil for a wall.
    public let hue: Int?
    /// The colour-free glyph of the hue (`HueStep.glyph`); nil for a wall or a hue outside 0 … 11.
    public let glyph: HueGlyph?
    /// Whether the tile is pinned (never moves). False for a wall.
    public let isPinned: Bool
    /// Whether the square is the source. False for a wall.
    public let isSource: Bool
    /// The square's position in the wave's route (0 for the source); nil when unlit or a wall.
    public let routeIndex: Int?

    /// The readout of `square`, unchecked. Cost: O(1).
    public init(square: Int, isWall: Bool, hue: Int?, glyph: HueGlyph?, isPinned: Bool, isSource: Bool,
                routeIndex: Int?) {
        self.square = square
        self.isWall = isWall
        self.hue = hue
        self.glyph = glyph
        self.isPinned = isPinned
        self.isSource = isSource
        self.routeIndex = routeIndex
    }
}

/// What the mosaic shows at an arrangement: every square of the board and the wave.
///
/// Cost: O(1) per member. Deterministic.
public struct MosaicReadout: Sendable, Equatable {
    /// Every square of the board (walls included), in row-major order: rows · columns entries.
    public let squares: [MosaicSquareReadout]
    /// The wave of the arrangement.
    public let wave: MosaicWave

    /// The readout of `squares` and `wave`, unchecked. Cost: O(1).
    public init(squares: [MosaicSquareReadout], wave: MosaicWave) {
        self.squares = squares
        self.wave = wave
    }
}

/// The verdict on an arrangement: solved, the first failure along the wave, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum MosaicJudgement: Sendable, Hashable {
    /// The wave lights every open square exactly once without forking.
    case solved
    /// The wave forked at square `at`: `squares` are the qualifying unlit neighbours in `CellGrid` order.
    case forked(at: Int, squares: [Int])
    /// The wave stopped at square `at` with `covered` squares lit, fewer than the open squares.
    case stalled(at: Int, covered: Int)
    /// The level carries `certifiedImpossible`: no arrangement solves it.
    case impossible

    /// The stable text: "solved", "forked:<at>:" + the squares joined by ",", "stalled:<at>,<covered>" or "impossible"
    /// (for example "forked:0:1,3" or "stalled:1,2"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved: return "solved"
        case let .forked(at, squares): return "forked:\(at):" + CurriculumText.joined(squares)
        case let .stalled(at, covered): return "stalled:\(at),\(covered)"
        case .impossible: return "impossible"
        }
    }
}

/// The exact wave and judgement of a Neon Mosaic Route level at an arrangement (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum NeonMosaicRouteWave {
    /// The most arrangements the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096
    /// The number of constraints of the prefix form: 0 the multiset bound, 1 the wave refuted while decided.
    static let constraints: Int = 2

    /// The hue on `square` at `arrangement`: the arrangement's entry for the open square (the level's start hue when
    /// the arrangement is too short); nil for a wall or a square outside the board. Cost: O(walls). Deterministic.
    public static func hue(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement, square: Int) -> Int? {
        guard let index = level.openIndex(of: square) else { return nil }
        return index < arrangement.hues.count ? arrangement.hues[index] : level.hues[index]
    }

    /// The colour wave of `arrangement` (see the file header): the route from the source and its ending.
    ///
    /// Cost: O(squares · walls), at most 36 steps of at most 4 neighbour tests. Deterministic.
    public static func wave(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> MosaicWave {
        let board: [Int?] = boardHues(level, arrangement)
        let grid: CellGrid = level.grid
        let openCount: Int = level.hues.count
        var lit: Set<Int> = [level.source]
        var route: [Int] = [level.source]
        var current: Int = level.source
        while true {
            let want: Int = next(board[current] ?? 0, level)
            var candidates: [Int] = []
            for neighbour in grid.neighbours(of: current) where !lit.contains(neighbour) && board[neighbour] == want {
                candidates.append(neighbour)
            }
            if candidates.count >= 2 { return MosaicWave(route: route, ending: .forked(candidates: candidates)) }
            guard let step = candidates.first else {
                return MosaicWave(route: route, ending: route.count == openCount ? .complete : .stalled)
            }
            lit.insert(step)
            route.append(step)
            current = step
        }
    }

    /// The readout: every square of the board in row-major order (wall, hue, glyph, pinned, source, route index)
    /// and the ``wave(_:_:)``.
    ///
    /// Cost: O(squares · (walls + route)). Deterministic.
    public static func readout(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> MosaicReadout {
        let shown: MosaicWave = wave(level, arrangement)
        let board: [Int?] = boardHues(level, arrangement)
        var squares: [MosaicSquareReadout] = []
        squares.reserveCapacity(board.count)
        for square in 0..<board.count {
            guard let value = board[square] else {
                squares.append(MosaicSquareReadout(square: square, isWall: true, hue: nil, glyph: nil, isPinned: false,
                                                   isSource: false, routeIndex: nil))
                continue
            }
            squares.append(MosaicSquareReadout(square: square, isWall: false, hue: value,
                                               glyph: HueStep(value)?.glyph,
                                               isPinned: level.pinned.contains(square),
                                               isSource: square == level.source,
                                               routeIndex: shown.route.firstIndex(of: square)))
        }
        return MosaicReadout(squares: squares, wave: shown)
    }

    /// The verdict on `arrangement`: ``MosaicJudgement/impossible`` on a `certifiedImpossible` level (before the wave
    /// is read), otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``wave(_:_:)``. Deterministic.
    public static func judge(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> MosaicJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, arrangement)
    }

    /// The verdict of the wave alone, ignoring `certifiedImpossible`: forked at the last route square with the
    /// candidates, stalled at the last route square with the route length, or solved.
    ///
    /// Cost: as ``wave(_:_:)``. Deterministic.
    public static func physicalJudge(_ level: NeonMosaicRouteLevel,
                                     _ arrangement: MosaicArrangement) -> MosaicJudgement {
        let shown: MosaicWave = wave(level, arrangement)
        let last: Int = shown.route[shown.route.count - 1]
        switch shown.ending {
        case .complete: return .solved
        case .stalled: return .stalled(at: last, covered: shown.route.count)
        case let .forked(candidates): return .forked(at: last, squares: candidates)
        }
    }

    /// The allowed swaps at `arrangement`: every `CellGrid.pairs` pair (first < second, orthogonally adjacent) of two
    /// open squares, neither pinned, holding different hues, in `CellGrid.pairs` order. Empty for an arrangement that
    /// does not hold one hue per open square.
    ///
    /// Cost: O(squares · walls). Deterministic.
    public static func swaps(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> [CellPair] {
        var result: [CellPair] = []
        for pair in level.grid.pairs where isAllowed(level, arrangement, pair) { result.append(pair) }
        return result
    }

    /// `arrangement` with the tiles of `swap` exchanged; nil unless the swap is allowed: `first` < `second`, both on
    /// the board, orthogonally adjacent, both open, neither pinned, different hues, and the arrangement holds one hue
    /// per open square.
    ///
    /// Cost: O(walls). Deterministic; never traps.
    public static func swapped(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement,
                               _ swap: CellPair) -> MosaicArrangement? {
        guard isAllowed(level, arrangement, swap), let first = level.openIndex(of: swap.first),
              let second = level.openIndex(of: swap.second) else { return nil }
        var result: MosaicArrangement = arrangement
        result.hues.swapAt(first, second)
        return result
    }

    /// The number of constraints of the prefix form: 2 (0 the multiset bound, 1 the wave refuted while decided).
    /// Cost: O(1).
    public static func constraintCount(_ level: NeonMosaicRouteLevel) -> Int {
        constraints
    }

    /// The search variables: the movable squares in row-major order (``NeonMosaicRouteLevel/movableSquares``).
    /// Cost: O(squares). Deterministic.
    public static func variables(_ level: NeonMosaicRouteLevel) -> [Int] {
        level.movableSquares
    }

    /// The domain of every variable: the distinct movable start hues, ascending. A prefix entry is an index into this
    /// list. Cost: O(squares log squares). Deterministic.
    public static func domain(_ level: NeonMosaicRouteLevel) -> [Int] {
        Array(Set(level.movableHues)).sorted()
    }

    /// The full arrangement whose i-th variable takes `domain[values[i]]`, pinned squares at their level hue; nil
    /// unless `values` has one entry per variable, each inside the domain, and uses every hue exactly as often as the
    /// movable tiles hold it.
    ///
    /// Cost: O(squares log squares). Deterministic.
    public static func arrangement(_ level: NeonMosaicRouteLevel, values: [Int]) -> MosaicArrangement? {
        let squares: [Int] = variables(level)
        let options: [Int] = domain(level)
        guard values.count == squares.count else { return nil }
        var result: MosaicArrangement = level.startArrangement
        var used: [Int] = []
        for position in 0..<squares.count {
            guard values[position] >= 0, values[position] < options.count,
                  let index = level.openIndex(of: squares[position]) else { return nil }
            result.hues[index] = options[values[position]]
            used.append(options[values[position]])
        }
        guard used.sorted() == level.movableHues.sorted() else { return nil }
        return result
    }

    /// The lowest constraint violated at search prefix `prefix` (see the file header): 0 when some hue is used more
    /// often than the movable tiles hold it, otherwise 1 when the wave is refuted while decided, otherwise nil. On a
    /// full prefix nil exactly when the arrangement solves (`certifiedImpossible` ignored).
    ///
    /// Cost: O(squares · walls). Deterministic; never traps.
    public static func firstViolation(_ level: NeonMosaicRouteLevel, prefix: [Int]) -> Int? {
        firstViolation(MosaicSearchContext(level), prefix: prefix)
    }

    /// ``firstViolation(_:prefix:)`` over a context computed once per level (the solver's search calls this at every
    /// node). Same result for the context of the same level. Cost: O(squares). Deterministic; never traps.
    static func firstViolation(_ context: MosaicSearchContext, prefix: [Int]) -> Int? {
        let partial: [Int?] = partialBoard(context, prefix: prefix)
        if exceedsMultiset(context, partial) { return 0 }
        if waveRefutes(context, partial) { return 1 }
        return nil
    }

    /// Whether constraint `constraint` fails at search prefix `prefix`: 0 the multiset bound, 1 the wave refuted
    /// while decided (see the file header). False for a constraint outside 0 ..< 2. True for every constraint
    /// ``firstViolation(_:prefix:)`` reports.
    ///
    /// Cost: O(squares · walls). Deterministic; never traps.
    public static func violates(_ level: NeonMosaicRouteLevel, prefix: [Int], constraint: Int) -> Bool {
        violates(MosaicSearchContext(level), prefix: prefix, constraint: constraint)
    }

    /// ``violates(_:prefix:constraint:)`` over a context computed once per level (the certificate check calls this
    /// for every entry). Same result for the context of the same level. Cost: O(squares). Deterministic.
    static func violates(_ context: MosaicSearchContext, prefix: [Int], constraint: Int) -> Bool {
        switch constraint {
        case 0: return exceedsMultiset(context, partialBoard(context, prefix: prefix))
        case 1: return waveRefutes(context, partialBoard(context, prefix: prefix))
        default: return false
        }
    }

    /// The id of `square`: "r<row>c<column>" (for example "r0c1"); nil for a wall or a square outside the board.
    /// Cost: O(walls). Deterministic.
    public static func squareID(_ level: NeonMosaicRouteLevel, square: Int) -> String? {
        guard level.openIndex(of: square) != nil else { return nil }
        let grid: CellGrid = level.grid
        return "r\(grid.row(of: square))c\(grid.column(of: square))"
    }

    /// The open square of id `id`: "r" + a canonical row + "c" + a canonical column (no sign, no leading zero, no
    /// other character); nil for any other text, a square outside the board or a wall. Exactly the inverse of
    /// ``squareID(_:square:)``. Cost: O(length of `id` + walls). Deterministic.
    public static func square(_ level: NeonMosaicRouteLevel, id: String) -> Int? {
        guard id.hasPrefix("r"), let separator = id.firstIndex(of: "c") else { return nil }
        let rowText: Substring = id[id.index(after: id.startIndex)..<separator]
        let columnText: Substring = id[id.index(after: separator)...]
        guard let row = CurriculumText.canonicalInteger(rowText),
              let column = CurriculumText.canonicalInteger(columnText),
              let square = level.grid.index(row: row, column: column),
              level.openIndex(of: square) != nil else { return nil }
        return square
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header:
    /// "board <rows>x<columns> delta <δ> source <source>" + LF + "squares " + each square ("<square>:#" for a wall,
    /// "<square>:<hue><p if pinned><s if source>:<route index or ->" otherwise) joined by ";" + LF + "route " + the
    /// route joined by "," + LF + "ending " + the ending's canonical text + LF.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform.
    public static func readoutHash(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> String {
        let shown: MosaicReadout = readout(level, arrangement)
        var parts: [String] = []
        for item in shown.squares {
            guard let value = item.hue else {
                parts.append("\(item.square):#")
                continue
            }
            let flags: String = (item.isPinned ? "p" : "") + (item.isSource ? "s" : "")
            let index: String = item.routeIndex.map { String($0) } ?? "-"
            parts.append("\(item.square):\(value)" + flags + ":" + index)
        }
        let text: String = "board \(level.rows)x\(level.columns) delta \(level.delta) source \(level.source)\n"
            + "squares " + parts.joined(separator: ";") + "\nroute " + CurriculumText.joined(shown.wave.route)
            + "\nending " + shown.wave.ending.canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per arrangement reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``swaps(_:_:)`` applied in order): "<line> <judge canonicalText>" + LF. Nil as soon as more
    /// than 4,096 arrangements are reached.
    ///
    /// Cost: O(arrangements · (swaps + wave)), at most 4,097 arrangements. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: NeonMosaicRouteLevel) -> String? {
        ReachableDigest.sha256(from: level.startArrangement, limit: digestLimit, line: { board in
            board.line + " " + judge(level, board).canonicalText + "\n"
        }, successors: { board in
            var next: [MosaicArrangement] = []
            for pair in swaps(level, board) {
                if let moved = swapped(level, board, pair) { next.append(moved) }
            }
            return next
        })
    }

    /// A short text of `square` at `arrangement`, readable without colour: for an open square "<id>: " + the hue's
    /// `HueStep.name` (for example "hue 5 (triangle, three marks)"; "hue <h>" outside 0 … 11) + ", source" when it is
    /// the source + ", pinned" or ", movable" + ", lit <k> of <open squares>" (k = route index + 1) or ", unlit"; for
    /// a wall "r<row>c<column>: wall"; "" for a square outside the board.
    ///
    /// Cost: as ``wave(_:_:)``. Deterministic.
    public static func describe(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement,
                                square: Int) -> String {
        let grid: CellGrid = level.grid
        guard grid.contains(square) else { return "" }
        guard let id = squareID(level, square: square), let value = hue(level, arrangement, square: square) else {
            return "r\(grid.row(of: square))c\(grid.column(of: square)): wall"
        }
        let name: String = HueStep(value)?.name ?? "hue \(value)"
        let role: String = (square == level.source ? ", source" : "")
            + (level.pinned.contains(square) ? ", pinned" : ", movable")
        let lit: String
        if let index = wave(level, arrangement).route.firstIndex(of: square) {
            lit = ", lit \(index + 1) of \(level.hues.count)"
        } else {
            lit = ", unlit"
        }
        return id + ": " + name + role + lit
    }

    // MARK: Helpers

    /// The hue h + δ (mod 12) of the shared ring for any hue value h.
    private static func next(_ value: Int, _ level: NeonMosaicRouteLevel) -> Int {
        HueStep(wrapping: value).adding(level.delta).rawValue
    }

    /// The hue of every square of the board at `arrangement` (nil for a wall), row-major.
    private static func boardHues(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> [Int?] {
        var board: [Int?] = Array(repeating: nil, count: level.rows * level.columns)
        let open: [Int] = level.openSquares
        for index in 0..<open.count {
            board[open[index]] = index < arrangement.hues.count ? arrangement.hues[index] : level.hues[index]
        }
        return board
    }

    /// Whether `pair` is an allowed swap at `arrangement` (see ``swapped(_:_:_:)``).
    private static func isAllowed(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement,
                                  _ pair: CellPair) -> Bool {
        let grid: CellGrid = level.grid
        guard arrangement.hues.count == level.hues.count, pair.first < pair.second, grid.contains(pair.first),
              grid.contains(pair.second), grid.neighbours(of: pair.first).contains(pair.second),
              let first = level.openIndex(of: pair.first), let second = level.openIndex(of: pair.second),
              !level.pinned.contains(pair.first), !level.pinned.contains(pair.second) else { return false }
        return arrangement.hues[first] != arrangement.hues[second]
    }

    /// The board of a search prefix: pinned squares at their level hue, decided movable squares at their domain hue,
    /// undecided movable squares and walls nil. Walls are told apart by the context's open flags.
    private static func partialBoard(_ context: MosaicSearchContext, prefix: [Int]) -> [Int?] {
        var board: [Int?] = context.base
        let squares: [Int] = context.variables
        let options: [Int] = context.options
        for position in 0..<min(prefix.count, squares.count)
            where prefix[position] >= 0 && prefix[position] < options.count {
            board[squares[position]] = options[prefix[position]]
        }
        return board
    }

    /// Constraint 0: whether a hue is decided on more movable squares than the movable tiles hold it.
    private static func exceedsMultiset(_ context: MosaicSearchContext, _ partial: [Int?]) -> Bool {
        var remaining: [Int] = context.counts
        for square in context.variables {
            guard let value = partial[square], value >= 0, value < remaining.count else { continue }
            remaining[value] -= 1
            if remaining[value] < 0 { return true }
        }
        return false
    }

    /// Constraint 1: whether the wave, followed while every unlit open neighbour of the current square is decided,
    /// forks or stops with squares unlit (see the file header).
    private static func waveRefutes(_ context: MosaicSearchContext, _ partial: [Int?]) -> Bool {
        var lit: [Bool] = Array(repeating: false, count: context.isOpen.count)
        lit[context.source] = true
        var litCount: Int = 1
        var current: Int = context.source
        while true {
            let want: Int = HueStep(wrapping: partial[current] ?? 0).adding(context.delta).rawValue
            var found: Int = -1
            var candidates: Int = 0
            for neighbour in context.neighbours[current] where !lit[neighbour] {
                guard context.isOpen[neighbour] else { continue }
                guard let value = partial[neighbour] else { return false }
                if value == want {
                    candidates += 1
                    if found < 0 { found = neighbour }
                }
            }
            if candidates >= 2 { return true }
            guard found >= 0 else { return litCount < context.openCount }
            lit[found] = true
            litCount += 1
            current = found
        }
    }
}

/// Everything the search constraints read from a level, computed once per level (R03-G12-03: the solver used to
/// recompute the open squares, variables and domain at every search node). Internal; results equal the level's.
struct MosaicSearchContext: Sendable {
    /// The board with the pinned squares at their level hue and every other square nil, row-major.
    let base: [Int?]
    /// Whether each square is open (not a wall), row-major.
    let isOpen: [Bool]
    /// The search variables (``NeonMosaicRouteWave/variables(_:)``).
    let variables: [Int]
    /// The domain (``NeonMosaicRouteWave/domain(_:)``).
    let options: [Int]
    /// How often each hue 0 … 11 is held by the movable tiles.
    let counts: [Int]
    /// The grid neighbours of each square in the grid's order.
    let neighbours: [[Int]]
    /// The source square.
    let source: Int
    /// The hue step δ.
    let delta: Int
    /// The number of open squares.
    let openCount: Int

    /// The context of `level`. Cost: O(squares). Deterministic.
    init(_ level: NeonMosaicRouteLevel) {
        let grid: CellGrid = level.grid
        let open: [Int] = level.openSquares
        var base: [Int?] = Array(repeating: nil, count: level.rows * level.columns)
        var isOpen: [Bool] = Array(repeating: false, count: level.rows * level.columns)
        for index in 0..<open.count {
            isOpen[open[index]] = true
            if level.pinned.contains(open[index]) { base[open[index]] = level.hues[index] }
        }
        var counts: [Int] = Array(repeating: 0, count: 12)
        for value in level.movableHues where value >= 0 && value < 12 { counts[value] += 1 }
        var neighbours: [[Int]] = []
        for square in 0..<(level.rows * level.columns) { neighbours.append(grid.neighbours(of: square)) }
        self.base = base
        self.isOpen = isOpen
        self.variables = NeonMosaicRouteWave.variables(level)
        self.options = NeonMosaicRouteWave.domain(level)
        self.counts = counts
        self.neighbours = neighbours
        self.source = level.source
        self.delta = level.delta
        self.openCount = open.count
    }
}
