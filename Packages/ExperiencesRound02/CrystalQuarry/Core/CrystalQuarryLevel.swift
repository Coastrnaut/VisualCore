// CrystalQuarryLevel — feature 531 (R02-G24-01) T-R02G2401-002 (FR-R02G2401-001, 002, 009, 011, 013, 014;
// clarifications Q1 … Q5; research R3, R4, R8, R14, R16). An immutable, checked Crystal Quarry level: the W × H lattice
// cross-section of the rock, the chunk seeds (kept in level order, since the index breaks ties) and the bedrock seeds
// whose chunks are the quarry floor, the gem nodes with their kinds, the seams joining them, the cleavage planes, the
// energy, the action budget and the tutorial flag. Ranges: difficulty 1 … 5, width W 4 … 12, height H 4 … 10, seeds
// 3 … 12 at distinct cells, bedrock 0 … 3 seed indices whose chunks hold a row H − 1 cell, planes 2 … 16 distinct,
// nodes 2 … 16 at distinct non-bedrock cells with kind plain, critical or target (targets 1 … 8), seams 1 … 24 joining
// nodes within Chebyshev distance 1 … 3 (a < b), energy 1 … 99, budget 1 … 24. A level is refused `r02-g24.level` when
// a value is out of range, a cell is off the lattice or listed twice, a chunk is not edge-connected, a bedrock chunk
// holds no row H − 1 cell, every chunk is bedrock (nothing liftable), no plane crosses a non-bedrock chunk with both
// sides non-empty, a node lies in a bedrock chunk, or every target node is exposed at load. Lists are stored in
// canonical order: nodes ascending (row, column) with the seam indices remapped, seams by (a, b), planes ascending,
// bedrock ascending. Its fingerprint is the SHA-256 hex of its canonical JSON (schema 1, sorted keys, fingerprint
// excluded); decode re-checks every rule in the order: broken JSON → `malformed`; schema > 1 → `newer-schema`; schema
// below 1 or a missing field → `malformed`; a value the initializer refuses → `level`; a fingerprint mismatch →
// `malformed`. Cells, chunks, pieces, nodes, seams, planes, energies, failures and progress are named in words
// (FR-R02G2401-013). Modelled on `ErosionPainterLevel` (feature 521).

import Foundation
import VisualCoreMath

/// A checked Crystal Quarry level.
public struct CrystalQuarryLevel: Sendable, Equatable {
    /// The stored-form schema.
    public static let schema = 1
    /// The difficulty range.
    public static let difficulties = 1...5
    /// The lattice width range W.
    public static let widths = 4...12
    /// The lattice height range H.
    public static let heights = 4...10
    /// The chunk seed count range.
    public static let seedCounts = 3...12
    /// The bedrock seed count range.
    public static let bedrockCounts = 0...3
    /// The cleavage plane count range.
    public static let planeCounts = 2...16
    /// The gem node count range.
    public static let nodeCounts = 2...16
    /// The target node count range.
    public static let targetCounts = 1...8
    /// The seam count range.
    public static let seamCounts = 1...24
    /// The Chebyshev distance range between the cells of a seam's nodes.
    public static let seamReach = 1...3
    /// The energy range.
    public static let energies = 1...99
    /// The action budget range.
    public static let budgets = 1...24

    /// The level's slug.
    public let id: String
    /// The level's seed.
    public let seed: UInt64
    /// The difficulty, 1 … 5.
    public let difficulty: Int
    /// The lattice width W, 4 … 12.
    public let width: Int
    /// The lattice height H, 4 … 10.
    public let height: Int
    /// The chunk seeds, 3 … 12 distinct cells in level order (the lower index wins a tie).
    public let seeds: [CrystalQuarryCell]
    /// The bedrock seed indices, 0 … 3, ascending: their chunks are the quarry floor.
    public let bedrock: [Int]
    /// The gem nodes, 2 … 16, in ascending (row, column).
    public let nodes: [CrystalQuarryNode]
    /// The seams, 1 … 24, ascending by (a, b).
    public let seams: [CrystalQuarrySeam]
    /// The cleavage set, 2 … 16 distinct planes, ascending.
    public let planes: [CrystalQuarryPlane]
    /// The energy, 1 … 99.
    public let energy: Int
    /// The action budget, 1 … 24.
    public let budget: Int
    /// Whether a tutorial precedes play.
    public let tutorial: Bool
    /// The SHA-256 hex of the canonical JSON content.
    public let fingerprint: String

    /// A level of the given values, checked; nodes are sorted by (row, column) with the seam indices remapped, seams
    /// stored with a < b and sorted, planes and bedrock sorted.
    ///
    /// - Throws: `.level(name)` naming the first value outside its range or rule.
    public init(id: String, seed: UInt64, difficulty: Int, width: Int, height: Int, seeds: [CrystalQuarryCell],
                bedrock: [Int], nodes: [CrystalQuarryNode], seams: [CrystalQuarrySeam], planes: [CrystalQuarryPlane],
                energy: Int, budget: Int, tutorial: Bool) throws(CrystalQuarryError) {
        try self.init(id: id, seed: seed, difficulty: difficulty, width: width, height: height, seeds: seeds,
                      bedrock: bedrock, nodes: nodes, seams: seams, planes: planes, energy: energy, budget: budget,
                      tutorial: tutorial, refusingExposed: true)
    }

    /// A level of the given values, checked; the "targets exposed" rule only when `refusingExposed` (a probe that only
    /// reads reports passes false).
    init(id: String, seed: UInt64, difficulty: Int, width: Int, height: Int, seeds: [CrystalQuarryCell],
         bedrock: [Int], nodes: [CrystalQuarryNode], seams: [CrystalQuarrySeam], planes: [CrystalQuarryPlane],
         energy: Int, budget: Int, tutorial: Bool, refusingExposed: Bool) throws(CrystalQuarryError) {
        guard Self.isSlug(id) else { throw .level("id") }
        guard Self.difficulties.contains(difficulty) else { throw .level("difficulty") }
        guard Self.widths.contains(width) else { throw .level("width") }
        guard Self.heights.contains(height) else { throw .level("height") }
        guard Self.energies.contains(energy) else { throw .level("energy") }
        guard Self.budgets.contains(budget) else { throw .level("budget") }
        func onLattice(_ c: CrystalQuarryCell) -> Bool {
            (0..<width).contains(c.column) && (0..<height).contains(c.row)
        }
        // Seeds and bedrock.
        guard Self.seedCounts.contains(seeds.count) else { throw .level("seed count") }
        guard seeds.allSatisfy(onLattice), Set(seeds).count == seeds.count else { throw .level("seed") }
        guard Self.bedrockCounts.contains(bedrock.count) else { throw .level("bedrock count") }
        guard bedrock.allSatisfy({ (0..<seeds.count).contains($0) }), Set(bedrock).count == bedrock.count else {
            throw .level("bedrock")
        }
        let sortedBedrock: [Int] = bedrock.sorted()
        // Planes.
        guard Self.planeCounts.contains(planes.count) else { throw .level("plane count") }
        for plane in planes where !plane.direction.offsets(width: width, height: height).contains(plane.offset) {
            throw .level("plane")
        }
        guard Set(planes).count == planes.count else { throw .level("plane") }
        let sortedPlanes: [CrystalQuarryPlane] = planes.sorted()
        // Nodes, sorted by cell with the seam indices remapped.
        guard Self.nodeCounts.contains(nodes.count) else { throw .level("node count") }
        var nodeCells: [CrystalQuarryCell] = []
        for node in nodes { nodeCells.append(node.cell) }
        guard nodeCells.allSatisfy(onLattice), Set(nodeCells).count == nodeCells.count else {
            throw .level("node")
        }
        var targets = 0
        for node in nodes where node.kind == .target { targets += 1 }
        guard Self.targetCounts.contains(targets) else { throw .level("target count") }
        var order: [Int] = Array(0..<nodes.count)
        order.sort { nodes[$0].cell < nodes[$1].cell }
        var sortedNodes: [CrystalQuarryNode] = []
        var newIndex: [Int] = Array(repeating: 0, count: nodes.count)
        for position in 0..<order.count {
            sortedNodes.append(nodes[order[position]])
            newIndex[order[position]] = position
        }
        // Seams.
        guard Self.seamCounts.contains(seams.count) else { throw .level("seam count") }
        var remapped: [CrystalQuarrySeam] = []
        for seam in seams {
            guard (0..<nodes.count).contains(seam.a), (0..<nodes.count).contains(seam.b), seam.a != seam.b else {
                throw .level("seam")
            }
            let p = nodes[seam.a].cell
            let q = nodes[seam.b].cell
            let reach: Int = max(abs(p.column - q.column), abs(p.row - q.row))
            guard Self.seamReach.contains(reach) else { throw .level("seam reach") }
            let a: Int = newIndex[seam.a]
            let b: Int = newIndex[seam.b]
            remapped.append(CrystalQuarrySeam(a: min(a, b), b: max(a, b), critical: seam.critical))
        }
        remapped.sort { ($0.a, $0.b) < ($1.a, $1.b) }
        for index in 1..<max(1, remapped.count)
        where remapped[index].a == remapped[index - 1].a && remapped[index].b == remapped[index - 1].b {
            throw .level("seam repeated")
        }
        // The rock: chunks connected, bedrock on the bed, something liftable, some plane crossing, nodes off bedrock.
        let chunks: [[Int]] = CrystalQuarryRock.chunks(width: width, height: height, seeds: seeds)
        for index in 0..<seeds.count where !Self.isConnected(chunks, chunk: index) {
            throw .level("chunk connected")
        }
        for index in sortedBedrock where !chunks[height - 1].contains(index) { throw .level("bedrock bed") }
        guard sortedBedrock.count < seeds.count else { throw .level("nothing liftable") }
        let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.startPieces(chunks)
        var crossing = false
        search: for index in 0..<seeds.count where !sortedBedrock.contains(index) {
            let name = pieces[seeds[index].row][seeds[index].column]
            for plane in sortedPlanes {
                let parts = CrystalQuarryRock.sides(plane, piece: name, pieces: pieces)
                if !parts.low.isEmpty && !parts.high.isEmpty {
                    crossing = true
                    break search
                }
            }
        }
        guard crossing else { throw .level("no cleavage") }
        for node in sortedNodes where sortedBedrock.contains(chunks[node.cell.row][node.cell.column]) {
            throw .level("node on bedrock")
        }
        let content = Content(schema: Self.schema, id: id, seed: seed, difficulty: difficulty, width: width,
                              height: height, seeds: seeds, bedrock: sortedBedrock, nodes: sortedNodes,
                              seams: remapped, planes: sortedPlanes, energy: energy, budget: budget,
                              tutorial: tutorial)
        guard let data = try? Self.encoder.encode(content) else { throw .malformed("encode") }
        self.id = id
        self.seed = seed
        self.difficulty = difficulty
        self.width = width
        self.height = height
        self.seeds = seeds
        self.bedrock = sortedBedrock
        self.nodes = sortedNodes
        self.seams = remapped
        self.planes = sortedPlanes
        self.energy = energy
        self.budget = budget
        self.tutorial = tutorial
        self.fingerprint = StableHash.sha256Hex(Array(data))
        if refusingExposed {
            guard !CrystalQuarryRock.report(self, plan: start).wins else { throw .level("targets exposed") }
        }
    }

    /// The starting plan: no splits, no lifts.
    public var start: CrystalQuarryPlan { CrystalQuarryPlan(splits: [], lifts: []) }

    /// The commit report of the starting plan.
    public var startReport: CrystalQuarryReport { CrystalQuarryRock.report(self, plan: start) }

    /// Whether `cell` is on the lattice.
    public func contains(_ cell: CrystalQuarryCell) -> Bool {
        (0..<width).contains(cell.column) && (0..<height).contains(cell.row)
    }

    /// Whether seed `index`'s chunk is bedrock.
    public func isBedrock(chunk index: Int) -> Bool { bedrock.contains(index) }

    // MARK: Words (FR-R02G2401-013, 014)

    /// A cell in words with `plan` and its `report`: its chunk (numbered from 1), bedrock, its piece, its gem node and
    /// that node's seams (critical partners named "critical"), then "lifted", or exposed or buried and supported or
    /// unsupported: "(5, 3): chunk 4, piece (4, 2), target gem, seams to (3, 2) and (6, 5), exposed, supported".
    public func cellDescription(_ cell: CrystalQuarryCell, plan: CrystalQuarryPlan,
                                report: CrystalQuarryReport) -> String {
        guard contains(cell) else { return "\(cell.words): off the lattice" }
        let chunk: Int = report.chunks[cell.row][cell.column]
        let piece = report.pieces[cell.row][cell.column]
        var parts: [String] = ["chunk \(chunk + 1)"]
        if isBedrock(chunk: chunk) { parts.append("bedrock") }
        parts.append("piece \(piece.words)")
        for index in 0..<nodes.count where nodes[index].cell == cell {
            parts.append(nodes[index].kind.words)
            var partners: [String] = []
            for seam in seams where seam.a == index || seam.b == index {
                let other = nodes[seam.a == index ? seam.b : seam.a].cell
                partners.append((seam.critical ? "critical " : "") + other.words)
            }
            if !partners.isEmpty {
                parts.append((partners.count == 1 ? "seam to " : "seams to ") + Self.list(partners))
            }
        }
        if report.lifted.contains(piece) {
            parts.append("lifted")
        } else {
            let open: [[Bool]] = CrystalQuarryRock.exposure(report.pieces, lifted: Set(report.lifted))
            parts.append(open[cell.row][cell.column] ? "exposed" : "buried")
            parts.append(report.supported.contains(piece) ? "supported" : "unsupported")
        }
        return "\(cell.words): " + parts.joined(separator: ", ")
    }

    /// A gem node in words with `report`: "target (5, 3) exposed", "critical gem (2, 1) buried" or "gem (1, 0) lifted
    /// away".
    public func nodeDescription(_ index: Int, report: CrystalQuarryReport) -> String {
        guard (0..<nodes.count).contains(index) else { return "node \(index + 1): not in this level" }
        let node = nodes[index]
        let name: String = node.kind == .target ? "target" : node.kind.words
        let piece = report.pieces[node.cell.row][node.cell.column]
        let state: String = report.lifted.contains(piece) ? "lifted away"
            : (report.exposedNodes.contains(index) ? "exposed" : "buried")
        return "\(name) \(node.cell.words) \(state)"
    }

    /// A seam in words: "seam (3, 2) to (4, 2)", "critical seam (3, 2) to (4, 2)".
    public func seamDescription(_ index: Int) -> String {
        guard (0..<seams.count).contains(index) else { return "seam \(index + 1): not in this level" }
        let seam = seams[index]
        return (seam.critical ? "critical seam " : "seam ") + "\(nodes[seam.a].cell.words) to \(nodes[seam.b].cell.words)"
    }

    /// A planned split in words: "split 2: falling plane 3 across piece (2, 1), cost 4 of 9 energy left".
    public func stepDescription(_ step: CrystalQuarryStep) -> String {
        "split \(step.index + 1): \(step.split.plane.words) across piece \(step.split.piece.words), cost "
            + "\(crystalQuarryNumber(step.cost)) of \(crystalQuarryNumber(step.energyBefore)) energy left"
    }

    /// A failure in words: "split 2: falling plane 3 across piece (2, 1) costs 12, above the 9 energy left",
    /// "split 1 crosses critical seam (3, 2) to (4, 2)", "lifting piece (2, 1) carries critical gem (3, 2) away",
    /// "piece (0, 4) unsupported", "target (5, 3) buried".
    public func failureDescription(_ failure: CrystalQuarryFailure) -> String {
        switch failure {
        case let .energy(step, plane, piece, cost, energyLeft):
            return "split \(step + 1): \(plane.words) across piece \(piece.words) costs \(crystalQuarryNumber(cost)), "
                + "above the \(crystalQuarryNumber(energyLeft)) energy left"
        case let .cleaved(step, seam):
            return "split \(step + 1) crosses \(seamDescription(seam))"
        case let .carried(piece, node):
            let words: String = (0..<nodes.count).contains(node)
                ? "\(nodes[node].kind.words) \(nodes[node].cell.words)" : "node \(node + 1)"
            return "lifting piece \(piece.words) carries \(words) away"
        case let .collapse(piece):
            return "piece \(piece.words) unsupported"
        case let .buried(node):
            let words: String = (0..<nodes.count).contains(node) ? nodes[node].cell.words : "\(node + 1)"
            return "target \(words) buried"
        }
    }

    /// The progress in words: "targets exposed 2 of 3; seams exposed 3 of 7; 9 pieces, all supported; energy 5 of 12
    /// left; 4 actions left" (an unsupported piece reads "9 pieces, 7 supported").
    public func progressDescription(report: CrystalQuarryReport, actionsLeft: Int) -> String {
        var targets = 0
        var exposedTargets = 0
        for index in 0..<nodes.count where nodes[index].kind == .target {
            targets += 1
            if report.exposedNodes.contains(index) { exposedTargets += 1 }
        }
        let remaining: Int = report.pieceNames.count - report.lifted.count
        let pieceWords: String = remaining == 1 ? "1 piece" : "\(remaining) pieces"
        let supportWords: String = report.supported.count == remaining ? "all supported"
            : "\(report.supported.count) supported"
        let parts: [String] = [
            "targets exposed \(exposedTargets) of \(targets)",
            "seams exposed \(report.exposedSeams.count) of \(seams.count)",
            "\(pieceWords), \(supportWords)",
            "energy \(crystalQuarryNumber(report.energyLeft)) of \(energy) left",
            actionsLeft == 1 ? "1 action left" : "\(actionsLeft) actions left",
        ]
        return parts.joined(separator: "; ")
    }

    /// Words joined as "a", "a and b" or "a, b and c".
    static func list(_ words: [String]) -> String {
        guard words.count > 1 else { return words.first ?? "" }
        return words.dropLast().joined(separator: ", ") + " and " + (words.last ?? "")
    }

    // MARK: Stored form (FR-R02G2401-009)

    /// The stored form: JSON with sorted keys holding the schema, every field and the fingerprint.
    public func encoded() -> Data {
        do {
            return try Self.encoder.encode(Stored(content: Content(level: self), fingerprint: fingerprint))
        } catch {
            preconditionFailure("a Crystal Quarry level of checked values always encodes: \(error)")
        }
    }

    /// Decodes a stored level, re-checking every rule and the fingerprint, in this order: broken JSON, a newer schema,
    /// a schema below 1 or a missing field, a value the initializer refuses, a fingerprint that does not match.
    ///
    /// - Throws: `.malformed("unreadable")`, `.newerSchema(s)`, `.malformed("schema <s>")`, `.level(reason)` or
    ///   `.malformed("fingerprint")`.
    public static func decode(_ data: Data) throws(CrystalQuarryError) -> CrystalQuarryLevel {
        struct Probe: Decodable { let schema: Int }
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .malformed("unreadable") }
        guard probe.schema <= schema else { throw .newerSchema(probe.schema) }
        guard probe.schema >= 1 else { throw .malformed("schema \(probe.schema)") }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .malformed("unreadable") }
        let level: CrystalQuarryLevel
        do {
            level = try stored.content.level()
        } catch {
            if case .level = error { throw error }
            throw .malformed(error.reasonCode)
        }
        guard level.fingerprint == stored.fingerprint else { throw .malformed("fingerprint") }
        return level
    }

    /// JSON with sorted keys.
    static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    /// Whether `id` is a lowercase slug of 1 … 64 characters: a … z, 0 … 9 and single inner hyphens.
    static func isSlug(_ id: String) -> Bool {
        let scalars = Array(id.unicodeScalars)
        guard !scalars.isEmpty, scalars.count <= 64, scalars.first != "-", scalars.last != "-" else { return false }
        var previousHyphen = false
        for s in scalars {
            let hyphen = s == "-"
            guard hyphen || ("a"..."z").contains(s) || ("0"..."9").contains(s) else { return false }
            if hyphen && previousHyphen { return false }
            previousHyphen = hyphen
        }
        return true
    }

    /// Whether the cells of `chunk` in `chunks` ([row][column]) are edge-connected (an empty chunk counts as
    /// connected; seeds are distinct cells, so no chunk is empty).
    static func isConnected(_ chunks: [[Int]], chunk: Int) -> Bool {
        var cells: [CrystalQuarryCell] = []
        for row in 0..<chunks.count {
            for column in 0..<chunks[row].count where chunks[row][column] == chunk {
                cells.append(CrystalQuarryCell(column: column, row: row))
            }
        }
        guard let first = cells.first else { return true }
        var seen: Set<CrystalQuarryCell> = [first]
        var stack: [CrystalQuarryCell] = [first]
        while let cell = stack.popLast() {
            for direction in CrystalQuarryDirection.allCases {
                let next = cell.moved(direction)
                guard next.row >= 0 && next.row < chunks.count else { continue }
                guard next.column >= 0 && next.column < chunks[next.row].count else { continue }
                if chunks[next.row][next.column] == chunk && !seen.contains(next) {
                    seen.insert(next)
                    stack.append(next)
                }
            }
        }
        return seen.count == cells.count
    }

    /// The fingerprinted content: every stored field but the fingerprint, the schema included.
    struct Content: Codable, Equatable {
        let schema: Int
        let id: String
        let seed: UInt64
        let difficulty: Int
        let width: Int
        let height: Int
        let seeds: [CrystalQuarryCell]
        let bedrock: [Int]
        let nodes: [CrystalQuarryNode]
        let seams: [CrystalQuarrySeam]
        let planes: [CrystalQuarryPlane]
        let energy: Int
        let budget: Int
        let tutorial: Bool

        init(schema: Int, id: String, seed: UInt64, difficulty: Int, width: Int, height: Int,
             seeds: [CrystalQuarryCell], bedrock: [Int], nodes: [CrystalQuarryNode], seams: [CrystalQuarrySeam],
             planes: [CrystalQuarryPlane], energy: Int, budget: Int, tutorial: Bool) {
            self.schema = schema
            self.id = id
            self.seed = seed
            self.difficulty = difficulty
            self.width = width
            self.height = height
            self.seeds = seeds
            self.bedrock = bedrock
            self.nodes = nodes
            self.seams = seams
            self.planes = planes
            self.energy = energy
            self.budget = budget
            self.tutorial = tutorial
        }

        init(level: CrystalQuarryLevel) {
            self.init(schema: CrystalQuarryLevel.schema, id: level.id, seed: level.seed, difficulty: level.difficulty,
                      width: level.width, height: level.height, seeds: level.seeds, bedrock: level.bedrock,
                      nodes: level.nodes, seams: level.seams, planes: level.planes, energy: level.energy,
                      budget: level.budget, tutorial: level.tutorial)
        }

        /// The level of this content, re-checked.
        func level() throws(CrystalQuarryError) -> CrystalQuarryLevel {
            try CrystalQuarryLevel(id: id, seed: seed, difficulty: difficulty, width: width, height: height,
                                   seeds: seeds, bedrock: bedrock, nodes: nodes, seams: seams, planes: planes,
                                   energy: energy, budget: budget, tutorial: tutorial)
        }
    }

    /// The stored form: the content flattened with its fingerprint.
    struct Stored: Codable {
        let content: Content
        let fingerprint: String

        init(content: Content, fingerprint: String) {
            self.content = content
            self.fingerprint = fingerprint
        }

        private enum Keys: String, CodingKey { case fingerprint }

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: Keys.self)
            fingerprint = try c.decode(String.self, forKey: .fingerprint)
            content = try Content(from: decoder)
        }

        func encode(to encoder: any Encoder) throws {
            try content.encode(to: encoder)
            var c = encoder.container(keyedBy: Keys.self)
            try c.encode(fingerprint, forKey: .fingerprint)
        }
    }
}

extension CrystalQuarryLevel: Codable {
    /// Decodes a level through ``decode(_:)``'s rules.
    public init(from decoder: any Decoder) throws {
        let stored = try Stored(from: decoder)
        guard stored.content.schema <= Self.schema else {
            let code = CrystalQuarryError.newerSchema(stored.content.schema).reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
        guard stored.content.schema >= 1 else {
            let code = CrystalQuarryError.malformed("schema").reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
        do {
            self = try stored.content.level()
        } catch {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: error.reasonCode))
        }
        guard fingerprint == stored.fingerprint else {
            let code = CrystalQuarryError.malformed("fingerprint").reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
    }

    /// Encodes the stored form.
    public func encode(to encoder: any Encoder) throws {
        try Stored(content: Content(level: self), fingerprint: fingerprint).encode(to: encoder)
    }
}
