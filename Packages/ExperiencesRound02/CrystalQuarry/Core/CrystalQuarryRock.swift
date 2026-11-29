// CrystalQuarryRock — feature 531 (R02-G24-01) T-R02G2401-002 (FR-R02G2401-001 … 005, 013, 014; clarifications
// Q1 … Q3, Q5; research R2 … R10). The exact lattice, chunks, cleavage planes, splits and their costs, piece names,
// seam crossing, exposure, support and the commit judge of Crystal Quarry. Cells are (column, row) from (0, 0) at the
// top left, ordered by (row, column); four neighbours numbered clockwise from north, 0 N … 3 W. Every value is a whole
// number or an exact predicate.
//
// Chunks: a cell belongs to the seed of least squared distance Δc² + Δr², ties to the lower seed index. Planes:
// horizontal r < k (k 1 … H − 1), vertical c < k (1 … W − 1), rising c + r < k (1 … W + H − 2), falling c − r < k
// (−(H − 2) … W − 1); planes run between cell centres, so every cell lies on exactly one side. Pieces are named by
// their first cell in (row, column) order. A split divides the piece holding its cell into its cells on each side of
// the plane; both sides non-empty; cost = edge-adjacent pairs of the piece separated. A seam is crossed when both its
// nodes lie in the split piece on different sides. Exposure: north of row 0 is off the face, or any neighbour lies in
// a lifted piece; the sides and the bed are walls, never open. Support: a remaining piece that holds a row H − 1 cell
// or shares an edge with a supported piece not lifted (the least fixed point).
//
// The commit (data-model.md): splits in plan order (`energy` when cost > energy left, a cost equal to it allowed;
// `gem` when a critical seam is crossed), lifts in ascending piece-name order (`gem` when a lifted piece holds a
// critical node), then `collapse` (the first unsupported remaining piece by name), then `buried` (the first target node
// not exposed in (row, column) order), otherwise won. The report is exact, computed after every action and never
// decides by itself; it holds ordered arrays only, never dictionaries, so its iteration order is fixed on every
// device. The report judges any plan; the play admits only legal ones (a split off the lattice or with an empty side
// divides nothing and costs nothing in the report).

/// A cell of the lattice, named (column, row) from (0, 0) at the top left; ordered by (row, column).
public struct CrystalQuarryCell: Sendable, Hashable, Codable, Comparable {
    /// The column, 0 … width − 1.
    public let column: Int
    /// The row, 0 … height − 1, increasing downward (row 0 lies under the open face).
    public let row: Int

    /// The cell at `column`, `row`.
    public init(column: Int, row: Int) {
        self.column = column
        self.row = row
    }

    /// Orders cells by row, then column.
    public static func < (a: CrystalQuarryCell, b: CrystalQuarryCell) -> Bool {
        (a.row, a.column) < (b.row, b.column)
    }

    /// The neighbouring cell one step in `direction` (it may lie off the lattice).
    public func moved(_ direction: CrystalQuarryDirection) -> CrystalQuarryCell {
        let o = direction.offset
        return CrystalQuarryCell(column: column + o.column, row: row + o.row)
    }

    /// The cell in words, "(4, 2)".
    public var words: String { "(\(column), \(row))" }
}

/// One of the four neighbour directions, numbered clockwise from north: 0 … 3 (N, E, S, W).
public enum CrystalQuarryDirection: Int, Sendable, Codable, CaseIterable, Comparable {
    case north, east, south, west

    /// The column and row change of one step: (0,−1), (1,0), (0,1), (−1,0).
    public var offset: (column: Int, row: Int) {
        switch self {
        case .north: (0, -1)
        case .east: (1, 0)
        case .south: (0, 1)
        case .west: (-1, 0)
        }
    }

    /// The compass name, "east".
    public var words: String {
        switch self {
        case .north: "north"
        case .east: "east"
        case .south: "south"
        case .west: "west"
        }
    }

    /// Orders directions by number.
    public static func < (a: CrystalQuarryDirection, b: CrystalQuarryDirection) -> Bool {
        a.rawValue < b.rawValue
    }
}

/// A cleavage direction, in rotate order: horizontal → vertical → rising → falling → horizontal.
public enum CrystalQuarryCleavage: Int, Sendable, Codable, CaseIterable, Comparable {
    case horizontal, vertical, rising, falling

    /// The direction in words, "rising".
    public var words: String {
        switch self {
        case .horizontal: "horizontal"
        case .vertical: "vertical"
        case .rising: "rising"
        case .falling: "falling"
        }
    }

    /// Orders cleavage directions by number (rotate order).
    public static func < (a: CrystalQuarryCleavage, b: CrystalQuarryCleavage) -> Bool {
        a.rawValue < b.rawValue
    }

    /// The side value of `cell` for this direction: r, c, c + r or c − r.
    func sideValue(_ cell: CrystalQuarryCell) -> Int {
        switch self {
        case .horizontal: cell.row
        case .vertical: cell.column
        case .rising: cell.column + cell.row
        case .falling: cell.column - cell.row
        }
    }

    /// The offsets of this direction on a W × H lattice: horizontal 1 … H − 1, vertical 1 … W − 1, rising
    /// 1 … W + H − 2, falling −(H − 2) … W − 1; each puts at least one cell on each side.
    func offsets(width: Int, height: Int) -> ClosedRange<Int> {
        switch self {
        case .horizontal: 1...(height - 1)
        case .vertical: 1...(width - 1)
        case .rising: 1...(width + height - 2)
        case .falling: (2 - height)...(width - 1)
        }
    }

    /// The next direction in rotate order.
    var next: CrystalQuarryCleavage {
        CrystalQuarryCleavage(rawValue: (rawValue + 1) % 4) ?? .horizontal
    }
}

/// A cleavage plane: a direction and an offset; the low side holds the cells whose side value lies below the offset.
public struct CrystalQuarryPlane: Sendable, Hashable, Codable, Comparable {
    /// The cleavage direction.
    public let direction: CrystalQuarryCleavage
    /// The offset k: the plane runs between side values k − 1 and k.
    public let offset: Int

    /// The plane of `direction` at `offset`.
    public init(direction: CrystalQuarryCleavage, offset: Int) {
        self.direction = direction
        self.offset = offset
    }

    /// Orders planes by direction, then offset.
    public static func < (a: CrystalQuarryPlane, b: CrystalQuarryPlane) -> Bool {
        (a.direction.rawValue, a.offset) < (b.direction.rawValue, b.offset)
    }

    /// Whether `cell` lies on the low side: r, c, c + r or c − r below the offset.
    public func isLow(_ cell: CrystalQuarryCell) -> Bool {
        direction.sideValue(cell) < offset
    }

    /// The plane in words, "falling plane 3" (a negative offset reads "falling plane −1").
    public var words: String { "\(direction.words) plane \(crystalQuarryNumber(offset))" }
}

/// A gem node: a cell of the gem network and its kind.
public struct CrystalQuarryNode: Sendable, Hashable, Codable {
    /// The node's cell.
    public let cell: CrystalQuarryCell
    /// The node's kind.
    public let kind: Kind

    /// A node of `kind` at `cell`.
    public init(cell: CrystalQuarryCell, kind: Kind) {
        self.cell = cell
        self.kind = kind
    }

    /// What a node is: plain, critical (must not be cleaved or lifted away) or target (critical and must be exposed).
    public enum Kind: String, Sendable, Codable, CaseIterable {
        case plain, critical, target

        /// The kind in words: "gem", "critical gem" or "target gem".
        public var words: String {
            switch self {
            case .plain: "gem"
            case .critical: "critical gem"
            case .target: "target gem"
            }
        }
    }

    /// Whether the node is critical: a critical or a target node.
    public var isCritical: Bool { kind != .plain }
}

/// A seam: a glowing edge joining two gem nodes (0-based indices into the level's nodes, a < b).
public struct CrystalQuarrySeam: Sendable, Hashable, Codable {
    /// The lower node index.
    public let a: Int
    /// The higher node index.
    public let b: Int
    /// Whether a split may not cross it.
    public let critical: Bool

    /// A seam joining nodes `a` and `b`.
    public init(a: Int, b: Int, critical: Bool) {
        self.a = a
        self.b = b
        self.critical = critical
    }
}

/// A planned split: the piece holding `piece` (its name when planned by the play) divided by `plane`.
public struct CrystalQuarrySplit: Sendable, Hashable, Codable {
    /// The cell naming the piece.
    public let piece: CrystalQuarryCell
    /// The cleavage plane.
    public let plane: CrystalQuarryPlane

    /// A split of the piece holding `piece` by `plane`.
    public init(piece: CrystalQuarryCell, plane: CrystalQuarryPlane) {
        self.piece = piece
        self.plane = plane
    }
}

/// What the player plans: splits in plan order and lifts of pieces named after the splits.
public struct CrystalQuarryPlan: Sendable, Hashable, Codable {
    /// The splits, in plan order.
    public let splits: [CrystalQuarrySplit]
    /// The lifted piece names, ascending and distinct.
    public let lifts: [CrystalQuarryCell]

    /// A plan of these splits (kept in order) and lifts (canonical: de-duplicated and sorted).
    public init(splits: [CrystalQuarrySplit], lifts: [CrystalQuarryCell]) {
        self.splits = splits
        self.lifts = Set(lifts).sorted()
    }

    private enum Keys: String, CodingKey { case splits, lifts }

    /// Decodes a plan through the canonical initializer.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        self.init(splits: try c.decode([CrystalQuarrySplit].self, forKey: .splits),
                  lifts: try c.decode([CrystalQuarryCell].self, forKey: .lifts))
    }

    /// Encodes the splits and lifts.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(splits, forKey: .splits)
        try c.encode(lifts, forKey: .lifts)
    }
}

/// Why a commit failed; steps, seams and nodes are 0-based (numbered from 1 in words).
public enum CrystalQuarryFailure: Sendable, Hashable, Codable {
    /// Split `step` by `plane` across `piece` costs `cost`, above the energy left before it.
    case energy(step: Int, plane: CrystalQuarryPlane, piece: CrystalQuarryCell, cost: Int, energyLeft: Int)
    /// Split `step` crosses critical seam `seam` (the first such seam by index).
    case cleaved(step: Int, seam: Int)
    /// Lifted piece `piece` holds critical node `node` (the first such node by index).
    case carried(piece: CrystalQuarryCell, node: Int)
    /// Remaining piece `piece` (the first by name) is unsupported after the lifts.
    case collapse(piece: CrystalQuarryCell)
    /// Target node `node` (the first in (row, column) order) is not exposed.
    case buried(node: Int)

    /// The failure code: energy, gem (cleaved and carried), collapse or buried.
    public var code: String {
        switch self {
        case .energy: "energy"
        case .cleaved, .carried: "gem"
        case .collapse: "collapse"
        case .buried: "buried"
        }
    }
}

/// One planned split of the report.
public struct CrystalQuarryStep: Sendable, Equatable {
    /// The 0-based step in plan order.
    public let index: Int
    /// The split as planned.
    public let split: CrystalQuarrySplit
    /// The energy cost: the separated edge-adjacent pairs of the piece (0 when the split divides nothing).
    public let cost: Int
    /// The energy left before the split.
    public let energyBefore: Int
    /// The seams the split crosses (both nodes in the piece on different sides), ascending.
    public let crossedSeams: [Int]

    /// A step of these values.
    public init(index: Int, split: CrystalQuarrySplit, cost: Int, energyBefore: Int, crossedSeams: [Int]) {
        self.index = index
        self.split = split
        self.cost = cost
        self.energyBefore = energyBefore
        self.crossedSeams = crossedSeams
    }
}

/// The commit report of a plan: the rock it leaves, its energy, lifts, support, exposure and the judge.
public struct CrystalQuarryReport: Sendable, Equatable {
    /// Every cell's chunk (0-based seed index), [row][column].
    public let chunks: [[Int]]
    /// Every cell's piece name after the planned splits, [row][column].
    public let pieces: [[CrystalQuarryCell]]
    /// Every piece name after the splits, ascending.
    public let pieceNames: [CrystalQuarryCell]
    /// The planned splits, in plan order.
    public let steps: [CrystalQuarryStep]
    /// Σ step costs.
    public let energySpent: Int
    /// The level's energy − energy spent (negative only when a step failed `energy`).
    public let energyLeft: Int
    /// The lifted piece names, ascending.
    public let lifted: [CrystalQuarryCell]
    /// The supported remaining piece names, ascending.
    public let supported: [CrystalQuarryCell]
    /// The edge adjacency of the remaining pieces: pairs [a, b] with a < b, ascending by (a, b).
    public let supportGraph: [[CrystalQuarryCell]]
    /// The exposed node indices (nodes in lifted pieces are removed and excluded), ascending.
    public let exposedNodes: [Int]
    /// The seams with both nodes exposed, ascending.
    public let exposedSeams: [Int]
    /// The first failure, or nil when the commit wins.
    public let failure: CrystalQuarryFailure?

    /// A report of these values.
    public init(chunks: [[Int]], pieces: [[CrystalQuarryCell]], pieceNames: [CrystalQuarryCell],
                steps: [CrystalQuarryStep], energySpent: Int, energyLeft: Int, lifted: [CrystalQuarryCell],
                supported: [CrystalQuarryCell], supportGraph: [[CrystalQuarryCell]], exposedNodes: [Int],
                exposedSeams: [Int], failure: CrystalQuarryFailure?) {
        self.chunks = chunks
        self.pieces = pieces
        self.pieceNames = pieceNames
        self.steps = steps
        self.energySpent = energySpent
        self.energyLeft = energyLeft
        self.lifted = lifted
        self.supported = supported
        self.supportGraph = supportGraph
        self.exposedNodes = exposedNodes
        self.exposedSeams = exposedSeams
        self.failure = failure
    }

    /// Whether the commit wins.
    public var wins: Bool { failure == nil }
}

/// The lattice, chunks, planes, splits, exposure, support and judge of Crystal Quarry.
public enum CrystalQuarryRock {
    /// Every cell's chunk, [row][column]: the seed of least squared distance, ties to the lower seed index.
    public static func chunks(_ level: CrystalQuarryLevel) -> [[Int]] {
        chunks(width: level.width, height: level.height, seeds: level.seeds)
    }

    /// Every cell's piece name after `splits` in order, [row][column]. A split off the lattice or with an empty side
    /// divides nothing.
    public static func pieces(_ level: CrystalQuarryLevel, splits: [CrystalQuarrySplit]) -> [[CrystalQuarryCell]] {
        var pieces = startPieces(chunks(level))
        for split in splits where level.contains(split.piece) {
            let name = pieces[split.piece.row][split.piece.column]
            divide(split.plane, piece: name, pieces: &pieces)
        }
        return pieces
    }

    /// The cells of the piece holding `piece` on the low and the high side of `plane`, each in (row, column) order
    /// (both empty when `piece` is off the grid).
    public static func sides(_ plane: CrystalQuarryPlane, piece: CrystalQuarryCell,
                             pieces: [[CrystalQuarryCell]]) -> (low: [CrystalQuarryCell], high: [CrystalQuarryCell]) {
        guard let name = name(of: piece, in: pieces) else { return ([], []) }
        var low: [CrystalQuarryCell] = []
        var high: [CrystalQuarryCell] = []
        for row in 0..<pieces.count {
            for column in 0..<pieces[row].count where pieces[row][column] == name {
                let cell = CrystalQuarryCell(column: column, row: row)
                if plane.isLow(cell) { low.append(cell) } else { high.append(cell) }
            }
        }
        return (low, high)
    }

    /// The energy cost of splitting the piece holding `piece` by `plane`: the number of its edge-adjacent cell pairs
    /// lying on different sides (0 when `piece` is off the grid).
    public static func cost(_ plane: CrystalQuarryPlane, piece: CrystalQuarryCell,
                            pieces: [[CrystalQuarryCell]]) -> Int {
        guard let name = name(of: piece, in: pieces) else { return 0 }
        var count = 0
        for row in 0..<pieces.count {
            for column in 0..<pieces[row].count where pieces[row][column] == name {
                let cell = CrystalQuarryCell(column: column, row: row)
                let low: Bool = plane.isLow(cell)
                if column + 1 < pieces[row].count && pieces[row][column + 1] == name
                    && plane.isLow(CrystalQuarryCell(column: column + 1, row: row)) != low {
                    count += 1
                }
                if row + 1 < pieces.count && pieces[row + 1][column] == name
                    && plane.isLow(CrystalQuarryCell(column: column, row: row + 1)) != low {
                    count += 1
                }
            }
        }
        return count
    }

    /// The commit report of `plan`: splits in plan order (`energy`, then `gem` across a critical seam), lifts in
    /// ascending piece-name order (`gem` carrying a critical node), then `collapse`, then `buried`; otherwise won.
    public static func report(_ level: CrystalQuarryLevel, plan: CrystalQuarryPlan) -> CrystalQuarryReport {
        let width: Int = level.width
        let height: Int = level.height
        let chunkGrid: [[Int]] = chunks(level)
        var pieces: [[CrystalQuarryCell]] = startPieces(chunkGrid)
        var steps: [CrystalQuarryStep] = []
        var energyLeft: Int = level.energy
        var spent = 0
        var failure: CrystalQuarryFailure?

        // Splits in plan order.
        for index in 0..<plan.splits.count {
            let split = plan.splits[index]
            let before: Int = energyLeft
            var cost = 0
            var crossed: [Int] = []
            if level.contains(split.piece) {
                let name = pieces[split.piece.row][split.piece.column]
                let parts = sides(split.plane, piece: name, pieces: pieces)
                if !parts.low.isEmpty && !parts.high.isEmpty {
                    cost = Self.cost(split.plane, piece: name, pieces: pieces)
                    crossed = crossedSeams(level, plane: split.plane, piece: name, pieces: pieces)
                    divide(split.plane, piece: name, pieces: &pieces)
                }
            }
            if failure == nil {
                if cost > energyLeft {
                    failure = .energy(step: index, plane: split.plane, piece: split.piece, cost: cost,
                                      energyLeft: energyLeft)
                } else {
                    for seam in crossed where level.seams[seam].critical {
                        failure = .cleaved(step: index, seam: seam)
                        break
                    }
                }
            }
            energyLeft -= cost
            spent += cost
            steps.append(CrystalQuarryStep(index: index, split: split, cost: cost, energyBefore: before,
                                           crossedSeams: crossed))
        }

        // Piece names and lifts.
        var nameSet: Set<CrystalQuarryCell> = []
        for line in pieces {
            for name in line { nameSet.insert(name) }
        }
        let pieceNames: [CrystalQuarryCell] = nameSet.sorted()
        var liftedSet: Set<CrystalQuarryCell> = []
        for cell in plan.lifts where level.contains(cell) { liftedSet.insert(pieces[cell.row][cell.column]) }
        let lifted: [CrystalQuarryCell] = liftedSet.sorted()
        if failure == nil {
            outer: for name in lifted {
                for index in 0..<level.nodes.count {
                    let node = level.nodes[index]
                    if node.isCritical && pieces[node.cell.row][node.cell.column] == name {
                        failure = .carried(piece: name, node: index)
                        break outer
                    }
                }
            }
        }

        // Support among the remaining pieces.
        let graph: [[CrystalQuarryCell]] = adjacency(pieces, lifted: liftedSet)
        var supportedSet: Set<CrystalQuarryCell> = []
        for column in 0..<width {
            let name = pieces[height - 1][column]
            if !liftedSet.contains(name) { supportedSet.insert(name) }
        }
        var changed = true
        while changed {
            changed = false
            for edge in graph {
                let a: Bool = supportedSet.contains(edge[0])
                let b: Bool = supportedSet.contains(edge[1])
                if a != b {
                    supportedSet.insert(a ? edge[1] : edge[0])
                    changed = true
                }
            }
        }
        var supported: [CrystalQuarryCell] = []
        for name in pieceNames where !liftedSet.contains(name) && supportedSet.contains(name) {
            supported.append(name)
        }
        if failure == nil {
            for name in pieceNames where !liftedSet.contains(name) && !supportedSet.contains(name) {
                failure = .collapse(piece: name)
                break
            }
        }

        // Exposure.
        let open: [[Bool]] = exposure(pieces, lifted: liftedSet)
        var exposedNodes: [Int] = []
        var exposedNodeSet: Set<Int> = []
        for index in 0..<level.nodes.count {
            let cell = level.nodes[index].cell
            if !liftedSet.contains(pieces[cell.row][cell.column]) && open[cell.row][cell.column] {
                exposedNodes.append(index)
                exposedNodeSet.insert(index)
            }
        }
        var exposedSeams: [Int] = []
        for index in 0..<level.seams.count {
            let seam = level.seams[index]
            if exposedNodeSet.contains(seam.a) && exposedNodeSet.contains(seam.b) { exposedSeams.append(index) }
        }
        if failure == nil {
            for index in 0..<level.nodes.count where level.nodes[index].kind == .target {
                if !exposedNodeSet.contains(index) {
                    failure = .buried(node: index)
                    break
                }
            }
        }
        return CrystalQuarryReport(chunks: chunkGrid, pieces: pieces, pieceNames: pieceNames, steps: steps,
                                   energySpent: spent, energyLeft: energyLeft, lifted: lifted, supported: supported,
                                   supportGraph: graph, exposedNodes: exposedNodes, exposedSeams: exposedSeams,
                                   failure: failure)
    }

    // MARK: Internal helpers (also used by the level, the play and the puzzle)

    /// Every cell's chunk on a `width` × `height` lattice, [row][column]: the seed of least Δc² + Δr², ties to the
    /// lower seed index.
    static func chunks(width: Int, height: Int, seeds: [CrystalQuarryCell]) -> [[Int]] {
        var grid: [[Int]] = []
        for row in 0..<height {
            var line: [Int] = []
            for column in 0..<width {
                var best = 0
                var bestDistance = Int.max
                for index in 0..<seeds.count {
                    let dc: Int = column - seeds[index].column
                    let dr: Int = row - seeds[index].row
                    let distance: Int = dc * dc + dr * dr
                    if distance < bestDistance {
                        bestDistance = distance
                        best = index
                    }
                }
                line.append(best)
            }
            grid.append(line)
        }
        return grid
    }

    /// The starting pieces of a chunk grid: every chunk named by its first cell in (row, column) order.
    static func startPieces(_ chunks: [[Int]]) -> [[CrystalQuarryCell]] {
        var largest = 0
        for line in chunks {
            for chunk in line { largest = max(largest, chunk) }
        }
        var firsts: [CrystalQuarryCell?] = Array(repeating: nil, count: largest + 1)
        var pieces: [[CrystalQuarryCell]] = []
        for row in 0..<chunks.count {
            var line: [CrystalQuarryCell] = []
            for column in 0..<chunks[row].count {
                let chunk: Int = chunks[row][column]
                if let first = firsts[chunk] {
                    line.append(first)
                } else {
                    let cell = CrystalQuarryCell(column: column, row: row)
                    firsts[chunk] = cell
                    line.append(cell)
                }
            }
            pieces.append(line)
        }
        return pieces
    }

    /// The name of the piece holding `cell`, or nil when `cell` is off the grid.
    static func name(of cell: CrystalQuarryCell, in pieces: [[CrystalQuarryCell]]) -> CrystalQuarryCell? {
        guard cell.row >= 0 && cell.row < pieces.count else { return nil }
        guard cell.column >= 0 && cell.column < pieces[cell.row].count else { return nil }
        return pieces[cell.row][cell.column]
    }

    /// Divides the piece named `piece` by `plane` in place, naming each side by its first cell; nothing changes when a
    /// side would be empty. Returns whether the piece was divided.
    @discardableResult
    static func divide(_ plane: CrystalQuarryPlane, piece: CrystalQuarryCell,
                       pieces: inout [[CrystalQuarryCell]]) -> Bool {
        let parts = sides(plane, piece: piece, pieces: pieces)
        guard let lowName = parts.low.first, let highName = parts.high.first else { return false }
        for cell in parts.low { pieces[cell.row][cell.column] = lowName }
        for cell in parts.high { pieces[cell.row][cell.column] = highName }
        return true
    }

    /// The seams crossed by splitting the piece named `piece` by `plane`: both nodes in the piece on different
    /// sides, ascending.
    static func crossedSeams(_ level: CrystalQuarryLevel, plane: CrystalQuarryPlane, piece: CrystalQuarryCell,
                             pieces: [[CrystalQuarryCell]]) -> [Int] {
        var crossed: [Int] = []
        for index in 0..<level.seams.count {
            let a = level.nodes[level.seams[index].a].cell
            let b = level.nodes[level.seams[index].b].cell
            if pieces[a.row][a.column] == piece && pieces[b.row][b.column] == piece
                && plane.isLow(a) != plane.isLow(b) {
                crossed.append(index)
            }
        }
        return crossed
    }

    /// The edge adjacency of the pieces not in `lifted`: pairs [a, b] with a < b, ascending by (a, b).
    static func adjacency(_ pieces: [[CrystalQuarryCell]], lifted: Set<CrystalQuarryCell>) -> [[CrystalQuarryCell]] {
        var pairs: Set<[CrystalQuarryCell]> = []
        for row in 0..<pieces.count {
            for column in 0..<pieces[row].count {
                let here = pieces[row][column]
                if lifted.contains(here) { continue }
                var others: [CrystalQuarryCell] = []
                if column + 1 < pieces[row].count { others.append(pieces[row][column + 1]) }
                if row + 1 < pieces.count { others.append(pieces[row + 1][column]) }
                for other in others where other != here && !lifted.contains(other) {
                    pairs.insert(here < other ? [here, other] : [other, here])
                }
            }
        }
        return pairs.sorted { x, y in x[0] != y[0] ? x[0] < y[0] : x[1] < y[1] }
    }

    /// Every cell's exposure, [row][column]: in row 0 (open to the face) or beside a cell of a lifted piece; the sides
    /// and the bed are walls.
    static func exposure(_ pieces: [[CrystalQuarryCell]], lifted: Set<CrystalQuarryCell>) -> [[Bool]] {
        var open: [[Bool]] = []
        for row in 0..<pieces.count {
            var line: [Bool] = []
            for column in 0..<pieces[row].count {
                var exposed: Bool = row == 0
                if !exposed {
                    for direction in CrystalQuarryDirection.allCases {
                        let next = CrystalQuarryCell(column: column, row: row).moved(direction)
                        if let name = name(of: next, in: pieces), lifted.contains(name) {
                            exposed = true
                            break
                        }
                    }
                }
                line.append(exposed)
            }
            open.append(line)
        }
        return open
    }
}

/// A whole number in words, with a true minus sign for negatives: "12", "−3".
func crystalQuarryNumber(_ value: Int) -> String {
    value < 0 ? "−\(-value)" : "\(value)"
}
