// CrystalQuarryGenerator — feature 532 (R02-G24-02) T-R02G2402-003 (FR-R02G2402-001, 007; clarifications Q1, Q2;
// research R2, R4). Builds each catalog level from its manifest entry, winning plan first: candidate c of entry n
// draws from `SeededRandom(seed: SeedDerivation.derive(plannedSeed, index: c))`, in this order: the seeds (the band's
// count of distinct cells on the band's W × H lattice, in draw order); the bedrock (no draw: the lowest-index seed
// whose chunk holds a bottom-row cell); the cleavage planes (the band's count, distinct, each crossing a non-bedrock
// chunk with both sides non-empty); the plan of the band's length p, action by action: its kind (a split only while
// no lift was drawn and an action is left after it, a lift otherwise; a draw when both are legal), the emphasised
// kind replacing the first (`split chunk` and `select fracture seam` a split, `rotate cleavage` a split on a plane
// whose direction differs from the level's first plane, `expose gem` a lift, `commit path` the drawn kind), then the
// split or lift itself, uniformly among the legal ones in the puzzle contract's order; then the targets and the other
// gem nodes (each a seeded shuffle of the qualifying cells, the first ones taken); then the criticality of each seam
// the plan does not cross and of each other node. The plan's pieces, costs, lifts, exposure and support come from the
// kernel's own rock helpers on the chunk grid (a probe: a level cannot exist without gems). Targets are exposed
// non-bedrock cells below row 0 in pieces the plan keeps; the other nodes are further non-bedrock cells in kept
// pieces; seams join every pair of nodes within Chebyshev distance 1 … 3 in (a, b) order (at most 24); a seam a
// planned split crosses is plain; the energy is the plan's cost plus the band's slack (at least 1). A candidate is
// skipped (`Skip`) when a draw finds no cell, plane or legal action, a chunk is not edge-connected, the lifts leave
// rock unsupported, too few cells qualify or no pair of nodes lies within reach, the level rules refuse it, its rock
// or fingerprint equals the previous level's, the generating plan does not win, the plan without one of its actions
// already wins, the solver's minimal plan is not exactly p actions long within its work bound, or the plan does not
// win through the play; at most `candidateBound` candidates, then `generation(n)`. Integers only; no clock. Modelled
// on `ErosionPainterGenerator` (feature 522).
import VisualCoreSimulation

/// A generated catalog level with its certificate.
public struct CrystalQuarryGeneratedLevel: Sendable, Equatable {
    /// The manifest entry.
    public let entry: CrystalQuarryManifestEntry
    /// The level.
    public let level: CrystalQuarryLevel
    /// The solver's minimal plan and proof.
    public let solution: CrystalQuarrySolution
    /// The difficulty metrics.
    public let difficulty: CrystalQuarryDifficulty
    /// The candidates skipped before this one.
    public let skipped: Int

    /// A generated level of these values.
    public init(entry: CrystalQuarryManifestEntry, level: CrystalQuarryLevel, solution: CrystalQuarrySolution,
                difficulty: CrystalQuarryDifficulty, skipped: Int) {
        self.entry = entry
        self.level = level
        self.solution = solution
        self.difficulty = difficulty
        self.skipped = skipped
    }
}

/// The band profiles of clarification Q2.
public struct CrystalQuarryBandProfile: Sendable, Hashable {
    /// The lattice width W.
    public let width: Int
    /// The lattice height H.
    public let height: Int
    /// The chunk seed count.
    public let seeds: Int
    /// The cleavage plane count.
    public let planes: Int
    /// The plan length p.
    public let plan: Int
    /// The target node count.
    public let targets: Int
    /// The other gem node count.
    public let otherNodes: Int
    /// The energy above the plan's cost.
    public let energySlack: Int
    /// A node outside the lifted pieces (targets apart) is critical with chance 1 in this number.
    public let criticalNodeChance: Int
    /// A seam the plan's splits do not cross is critical with chance 1 in this number.
    public let criticalSeamChance: Int

    /// A profile of these values.
    public init(width: Int, height: Int, seeds: Int, planes: Int, plan: Int, targets: Int, otherNodes: Int,
                energySlack: Int, criticalNodeChance: Int, criticalSeamChance: Int) {
        self.width = width
        self.height = height
        self.seeds = seeds
        self.planes = planes
        self.plan = plan
        self.targets = targets
        self.otherNodes = otherNodes
        self.energySlack = energySlack
        self.criticalNodeChance = criticalNodeChance
        self.criticalSeamChance = criticalSeamChance
    }

    /// The profile of `band` (1 … 5; others read as band 5).
    public static func band(_ band: Int) -> CrystalQuarryBandProfile {
        switch band {
        case 1:
            CrystalQuarryBandProfile(width: 5, height: 4, seeds: 4, planes: 3, plan: 2, targets: 1, otherNodes: 3,
                                     energySlack: 2, criticalNodeChance: 2, criticalSeamChance: 2)
        case 2:
            CrystalQuarryBandProfile(width: 6, height: 5, seeds: 4, planes: 3, plan: 2, targets: 2, otherNodes: 3,
                                     energySlack: 2, criticalNodeChance: 2, criticalSeamChance: 2)
        case 3:
            CrystalQuarryBandProfile(width: 6, height: 5, seeds: 5, planes: 4, plan: 3, targets: 2, otherNodes: 4,
                                     energySlack: 1, criticalNodeChance: 2, criticalSeamChance: 2)
        case 4:
            CrystalQuarryBandProfile(width: 7, height: 6, seeds: 5, planes: 4, plan: 3, targets: 3, otherNodes: 4,
                                     energySlack: 1, criticalNodeChance: 2, criticalSeamChance: 2)
        default:
            CrystalQuarryBandProfile(width: 8, height: 6, seeds: 6, planes: 4, plan: 4, targets: 3, otherNodes: 5,
                                     energySlack: 0, criticalNodeChance: 2, criticalSeamChance: 2)
        }
    }
}

/// The seeded generator of catalog levels.
public enum CrystalQuarryGenerator {
    /// The candidates tried per entry before `generation(n)`.
    public static let candidateBound = 1_024
    /// The tries per drawn seed or plane before the candidate is skipped.
    static let drawTries = 64

    /// Why a candidate was skipped.
    enum Skip: String, Error, CaseIterable {
        /// A draw found no free seed cell, no new crossing plane or no legal plan action.
        case draw
        /// A chunk is not edge-connected.
        case chunks
        /// The plan's lifts leave a remaining piece unsupported.
        case unsupported
        /// Fewer cells qualify than the band's targets or other nodes, or no pair of nodes lies within reach.
        case cells
        /// The level rules refused the level.
        case refused
        /// The rock (lattice, seeds, bedrock, planes) or the fingerprint equals the previous level's.
        case sameRock
        /// The generating plan does not win its own commit.
        case plan
        /// The plan without one of its actions already wins, so the minimal plan is shorter than p (the solver would
        /// find it; this check only answers sooner).
        case shorter
        /// The solver found no plan of exactly p actions within the work bound.
        case notMinimal
        /// The plan does not win through the play.
        case replay
    }

    /// The level of `entry`, certified, or `generation(number)`.
    public static func generate(_ entry: CrystalQuarryManifestEntry, previous: CrystalQuarryLevel?)
        throws(CrystalQuarryError) -> CrystalQuarryGeneratedLevel {
        try generate(entry, previous: previous, profile: nil)
    }

    /// The level of `entry` built with `profile` in place of the band's (nil: the band's), or `generation(number)`.
    static func generate(_ entry: CrystalQuarryManifestEntry, previous: CrystalQuarryLevel?,
                         profile: CrystalQuarryBandProfile?) throws(CrystalQuarryError)
        -> CrystalQuarryGeneratedLevel {
        for index in 0..<candidateBound {
            if case .success(let generated) = attempt(entry, index: index, previous: previous, profile: profile) {
                return generated
            }
        }
        throw .generation(entry.number)
    }

    /// The level id of manifest number `number`: "crystal-quarry-NNN".
    static func id(_ number: Int) -> String {
        var digits: String = String(number)
        while digits.count < 3 { digits = "0" + digits }
        return "crystal-quarry-" + digits
    }

    /// Whether two levels share their rock: lattice, seeds, bedrock and cleavage set (FR-R02G2402-007).
    static func sameRock(_ a: CrystalQuarryLevel, _ b: CrystalQuarryLevel) -> Bool {
        a.width == b.width && a.height == b.height && a.seeds == b.seeds && a.bedrock == b.bedrock
            && a.planes == b.planes
    }

    /// The piece names of `pieces`, ascending.
    static func names(_ pieces: [[CrystalQuarryCell]]) -> [CrystalQuarryCell] {
        var set: Set<CrystalQuarryCell> = []
        for line in pieces {
            for name in line { set.insert(name) }
        }
        return set.sorted()
    }

    /// Shuffles `cells` in place with `random` (Fisher–Yates from the last position down).
    static func shuffle(_ cells: inout [CrystalQuarryCell], _ random: inout SeededRandom) {
        guard cells.count > 1 else { return }
        for i in stride(from: cells.count - 1, to: 0, by: -1) {
            let j: Int = random.int(0...i)
            if i != j { cells.swapAt(i, j) }
        }
    }

    /// Candidate `index` of `entry`: the certified level, or why it was skipped.
    /// `profile` replaces the band's profile (tests of the skip rules and of `generation(n)`).
    static func attempt(_ entry: CrystalQuarryManifestEntry, index: Int, previous: CrystalQuarryLevel?,
                        profile given: CrystalQuarryBandProfile? = nil) -> Result<CrystalQuarryGeneratedLevel, Skip> {
        let profile: CrystalQuarryBandProfile = given ?? CrystalQuarryBandProfile.band(entry.band)
        let seed: UInt64 = SeedDerivation.derive(entry.plannedSeed, index: UInt64(index))
        var random = SeededRandom(seed: seed)
        let width: Int = profile.width
        let height: Int = profile.height
        // The seeds, distinct cells in draw order.
        var seeds: [CrystalQuarryCell] = []
        for _ in 0..<profile.seeds {
            var drawn: CrystalQuarryCell?
            for _ in 0..<drawTries {
                let cell = CrystalQuarryCell(column: random.int(0...(width - 1)), row: random.int(0...(height - 1)))
                if !seeds.contains(cell) {
                    drawn = cell
                    break
                }
            }
            guard let drawn else { return .failure(.draw) }
            seeds.append(drawn)
        }
        let chunks: [[Int]] = CrystalQuarryRock.chunks(width: width, height: height, seeds: seeds)
        for chunk in 0..<seeds.count where !CrystalQuarryLevel.isConnected(chunks, chunk: chunk) {
            return .failure(.chunks)
        }
        // The bedrock: the lowest-index seed whose chunk holds a bottom-row cell.
        var bedrock: Int = Int.max
        for column in 0..<width { bedrock = min(bedrock, chunks[height - 1][column]) }
        let startPieces: [[CrystalQuarryCell]] = CrystalQuarryRock.startPieces(chunks)
        func onBedrock(_ cell: CrystalQuarryCell) -> Bool { chunks[cell.row][cell.column] == bedrock }
        // The cleavage planes, each crossing a non-bedrock chunk with both sides non-empty.
        let startNames: [CrystalQuarryCell] = names(startPieces)
        var planes: [CrystalQuarryPlane] = []
        for _ in 0..<profile.planes {
            var drawn: CrystalQuarryPlane?
            for _ in 0..<drawTries {
                let direction: CrystalQuarryCleavage =
                    CrystalQuarryCleavage(rawValue: random.int(0...3)) ?? .horizontal
                let plane = CrystalQuarryPlane(direction: direction,
                                               offset: random.int(direction.offsets(width: width, height: height)))
                if planes.contains(plane) { continue }
                var crossing: Bool = false
                for name in startNames where !onBedrock(name) {
                    let parts = CrystalQuarryRock.sides(plane, piece: name, pieces: startPieces)
                    if !parts.low.isEmpty && !parts.high.isEmpty {
                        crossing = true
                        break
                    }
                }
                if crossing {
                    drawn = plane
                    break
                }
            }
            guard let drawn else { return .failure(.draw) }
            planes.append(drawn)
        }
        let sortedPlanes: [CrystalQuarryPlane] = planes.sorted()
        // The plan: splits, then lifts (at least one), the emphasised kind replacing the first kind draw.
        var pieces: [[CrystalQuarryCell]] = startPieces
        var splits: [CrystalQuarrySplit] = []
        var lifted: Set<CrystalQuarryCell> = []
        var cost: Int = 0
        var lifting: Bool = false
        for step in 0..<profile.plan {
            let current: [CrystalQuarryCell] = names(pieces)
            var legalSplits: [CrystalQuarrySplit] = []
            if !lifting && step < profile.plan - 1 {
                for plane in sortedPlanes {
                    for name in current where !onBedrock(name) {
                        let split = CrystalQuarrySplit(piece: name, plane: plane)
                        if splits.contains(split) { continue }
                        let parts = CrystalQuarryRock.sides(plane, piece: name, pieces: pieces)
                        if !parts.low.isEmpty && !parts.high.isEmpty { legalSplits.append(split) }
                    }
                }
            }
            var legalLifts: [CrystalQuarryCell] = []
            for name in current where !onBedrock(name) && !lifted.contains(name) { legalLifts.append(name) }
            var splitting: Bool
            if !legalSplits.isEmpty && !legalLifts.isEmpty {
                splitting = random.int(0...1) == 0
            } else if !legalSplits.isEmpty {
                splitting = true
            } else if !legalLifts.isEmpty {
                splitting = false
            } else {
                return .failure(.draw)
            }
            if step == 0 {
                switch entry.emphasis {
                case "split chunk", "select fracture seam", "rotate cleavage":
                    if !legalSplits.isEmpty { splitting = true }
                case "expose gem":
                    if !legalLifts.isEmpty { splitting = false }
                default:
                    break
                }
                if entry.emphasis == "rotate cleavage" {
                    var turned: [CrystalQuarrySplit] = []
                    for split in legalSplits where split.plane.direction != sortedPlanes[0].direction {
                        turned.append(split)
                    }
                    guard !turned.isEmpty else { return .failure(.draw) }
                    legalSplits = turned
                }
            }
            if splitting {
                let split: CrystalQuarrySplit = legalSplits[random.int(0...(legalSplits.count - 1))]
                cost += CrystalQuarryRock.cost(split.plane, piece: split.piece, pieces: pieces)
                CrystalQuarryRock.divide(split.plane, piece: split.piece, pieces: &pieces)
                splits.append(split)
            } else {
                lifted.insert(legalLifts[random.int(0...(legalLifts.count - 1))])
                lifting = true
            }
        }
        let plan = CrystalQuarryPlan(splits: splits, lifts: Array(lifted))
        // Support of the remaining pieces (the kernel's rule): a bottom-row piece, or an edge to a supported one.
        let graph: [[CrystalQuarryCell]] = CrystalQuarryRock.adjacency(pieces, lifted: lifted)
        var supported: Set<CrystalQuarryCell> = []
        for column in 0..<width where !lifted.contains(pieces[height - 1][column]) {
            supported.insert(pieces[height - 1][column])
        }
        var changed: Bool = true
        while changed {
            changed = false
            for edge in graph where supported.contains(edge[0]) != supported.contains(edge[1]) {
                supported.insert(supported.contains(edge[0]) ? edge[1] : edge[0])
                changed = true
            }
        }
        for name in names(pieces) where !lifted.contains(name) && !supported.contains(name) {
            return .failure(.unsupported)
        }
        // The targets: exposed non-bedrock cells below row 0 in kept pieces; the other nodes: the rest of the
        // non-bedrock cells in kept pieces.
        let open: [[Bool]] = CrystalQuarryRock.exposure(pieces, lifted: lifted)
        var exposedCells: [CrystalQuarryCell] = []
        for row in 1..<height {
            for column in 0..<width {
                let cell = CrystalQuarryCell(column: column, row: row)
                if open[row][column] && !onBedrock(cell) && !lifted.contains(pieces[row][column]) {
                    exposedCells.append(cell)
                }
            }
        }
        guard exposedCells.count >= profile.targets else { return .failure(.cells) }
        shuffle(&exposedCells, &random)
        let targetCells: [CrystalQuarryCell] = Array(exposedCells.prefix(profile.targets)).sorted()
        var keptCells: [CrystalQuarryCell] = []
        for row in 0..<height {
            for column in 0..<width {
                let cell = CrystalQuarryCell(column: column, row: row)
                if !onBedrock(cell) && !lifted.contains(pieces[row][column]) && !targetCells.contains(cell) {
                    keptCells.append(cell)
                }
            }
        }
        guard keptCells.count >= profile.otherNodes else { return .failure(.cells) }
        shuffle(&keptCells, &random)
        let otherCells: [CrystalQuarryCell] = Array(keptCells.prefix(profile.otherNodes)).sorted()
        let nodeCells: [CrystalQuarryCell] = (targetCells + otherCells).sorted()
        // The seams: every pair within reach 1 … 3 in (a, b) order, at most 24; crossed by a planned split → plain.
        var pairs: [(a: Int, b: Int)] = []
        for a in 0..<nodeCells.count {
            for b in (a + 1)..<max(a + 1, nodeCells.count) {
                let p: CrystalQuarryCell = nodeCells[a]
                let q: CrystalQuarryCell = nodeCells[b]
                let reach: Int = max(abs(p.column - q.column), abs(p.row - q.row))
                let room: Bool = pairs.count < CrystalQuarryLevel.seamCounts.upperBound
                if CrystalQuarryLevel.seamReach.contains(reach) && room {
                    pairs.append((a, b))
                }
            }
        }
        guard !pairs.isEmpty else { return .failure(.cells) }
        var crossed: Set<Int> = []
        var replayed: [[CrystalQuarryCell]] = startPieces
        for split in splits {
            for index in 0..<pairs.count {
                let p: CrystalQuarryCell = nodeCells[pairs[index].a]
                let q: CrystalQuarryCell = nodeCells[pairs[index].b]
                if replayed[p.row][p.column] == split.piece && replayed[q.row][q.column] == split.piece
                    && split.plane.isLow(p) != split.plane.isLow(q) {
                    crossed.insert(index)
                }
            }
            CrystalQuarryRock.divide(split.plane, piece: split.piece, pieces: &replayed)
        }
        var seams: [CrystalQuarrySeam] = []
        for index in 0..<pairs.count {
            var critical: Bool = false
            if !crossed.contains(index) { critical = random.int(0...(profile.criticalSeamChance - 1)) == 0 }
            seams.append(CrystalQuarrySeam(a: pairs[index].a, b: pairs[index].b, critical: critical))
        }
        var nodes: [CrystalQuarryNode] = []
        for cell in nodeCells {
            if targetCells.contains(cell) {
                nodes.append(CrystalQuarryNode(cell: cell, kind: .target))
            } else {
                let critical: Bool = random.int(0...(profile.criticalNodeChance - 1)) == 0
                nodes.append(CrystalQuarryNode(cell: cell, kind: critical ? .critical : .plain))
            }
        }
        // The level rules.
        let level: CrystalQuarryLevel
        do {
            level = try CrystalQuarryLevel(id: id(entry.number), seed: seed, difficulty: entry.band, width: width,
                                           height: height, seeds: seeds, bedrock: [bedrock], nodes: nodes,
                                           seams: seams, planes: planes, energy: max(1, cost + profile.energySlack),
                                           budget: entry.budget, tutorial: entry.number <= 3)
        } catch {
            return .failure(.refused)
        }
        if let previous, sameRock(previous, level) || previous.fingerprint == level.fingerprint {
            return .failure(.sameRock)
        }
        guard CrystalQuarryRock.report(level, plan: plan).wins else { return .failure(.plan) }
        // The plan without one of its actions (through the play's rules) must not win.
        if profile.plan > 1 {
            var actions: [(action: CrystalQuarryAction, plane: CrystalQuarryPlane)] = []
            for split in splits { actions.append((.split(split.piece), split.plane)) }
            for name in plan.lifts { actions.append((.lift(name), sortedPlanes[0])) }
            for dropped in 0..<actions.count {
                var shorter: CrystalQuarryPlan? = level.start
                for position in 0..<actions.count where position != dropped {
                    guard let current = shorter else { break }
                    shorter = try? CrystalQuarryPlay.changed(level, plan: current, selected: actions[position].plane,
                                                             by: actions[position].action).plan
                }
                if let shorter, CrystalQuarryRock.report(level, plan: shorter).wins { return .failure(.shorter) }
            }
        }
        guard let solution = CrystalQuarrySolver.solve(level, maxDepth: profile.plan),
              solution.length == profile.plan else { return .failure(.notMinimal) }
        guard CrystalQuarrySolver.replay(level, solution.actions) != nil else { return .failure(.replay) }
        return .success(CrystalQuarryGeneratedLevel(entry: entry, level: level, solution: solution,
                                                    difficulty: CrystalQuarryDifficulty(level: level,
                                                                                        solution: solution),
                                                    skipped: index))
    }
}
