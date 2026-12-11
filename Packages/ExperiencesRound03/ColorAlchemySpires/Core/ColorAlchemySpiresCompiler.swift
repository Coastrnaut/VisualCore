// ColorAlchemySpiresCompiler — feature R03-G05-03 T-R03G0503-011 (agent B) (FR-R03G0503-001 … 009, 011, 012;
// SC-R03G0503-001 … 003, 005 … 007; clarifications 2 … 4; research D2, D3, D4, D8; contract
// specs/r03-g05-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Color Alchemy
// Spires curriculum: the exact level of a recipe, the arrival of a beam on the recipe's hidden target, the
// constructive seeded generator of a band shape, the uniqueness repair, the acceptance checks, the geometry key, the
// ideas a level uses and the deterministic compilation of a manifest (or one band of it) into levels through the
// shared `CurriculumBandAssembly`. Modelled on Harmonic Archipelago's compiler (R03-G04-03).
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order; a partial Fisher–Yates over
// n values draws `random.int(i ... n − 1)` for position i and swaps. (1) Cells: a full Fisher–Yates over the cells
// 0 ..< rows · columns, then the rock count (shape range), then the fixed count (shape range); the first `rocks` cells
// of the shuffle are rocks, the next `fixed` fixed spires, the rest plinths (no plinth left: nil). (2) Kinds: the
// first `kinds` of a partial Fisher–Yates over the transfers 1 … 11, sorted ascending. (3) Target: for each non-rock
// cell in row-major order up to 8 tries, each a height (fixed spires 1 … heights, plinths 0 … heights) and then that
// many kind indices (uniform, bottom first); the first stack holding no kind of an already drawn neighbour (west,
// north; rocks excluded) at the same height is kept; a fixed spire without one: nil; a plinth without one stays empty;
// no disc on any plinth: nil. (4) Beams: the candidate lines are (height, axis, index) for heights ascending, rows
// then columns (rows only for a rows-only shape), whose cells hold a target plinth disc at that height; the beam count
// (shape range) is drawn and the first that many of a partial Fisher–Yates over the candidates are chosen. Then every
// target plinth disc (cells in order, heights ascending) not on a chosen line of its height adds its row line at that
// height, or (both axes) its column line when the row line is chosen already (never needed: a chosen row line covers
// the disc). A final count outside the shape's range or above 12: nil. The lines are sorted by (height, rows before
// columns, index); per line in that order the source is drawn in 0 … 11 and the target is the arrival of the target's
// trace (`arrival(_:beam:)`, the field's integer rule). (5) Tray: per kind in order the spare (shape range); count =
// max(1, target use + spare), target use counting plinth discs only; above 9: nil. (6) Start: up to 64 tries, each an
// edit count in 1 … moves.upperBound and per edit a plinth (uniform over the plinths in cell order), then, when its
// stack is not empty, a coin 0 … 1 (0: lift its top disc); otherwise (empty stack or coin 1), when the stack is not
// full, a kind (uniform) placed only when the tray has one left; the first start whose move distance (Σ
// `BoundedStacks.distance` to the target over the plinths) lies in the shape's moves and that differs from the target
// is kept; else nil. Slack is the shape's; idea and note nil.
//
// Repair (research D3): at most `maxRepairs` rounds, each a solve of the level (id "cas-key", budget 50, work budget
// 1,000,000); while it reports more than one solving stacking and a certificate, the certificate's first solution in
// odometer order (ranks decoded with `BoundedStacks.stack(at:)`, rocks empty, fixed spires as stored) other than the
// recipe's target is the competitor, and `repair(_:competitor:)` applies the first fitting change: (1) tray: the first
// kind the competitor uses more often than the target, whose count is above both the target's and the start's use
// and whose lowered count max(target use, start use, 1) is below the competitor's use (so the competitor breaks; an
// equal count would change nothing): that count; (2) rock: the first plinth (cell order) where the competitor holds a
// disc and the target and the start are empty becomes a rock; (3) beam: the first (plinth, height), plinths in cell
// order and heights ascending, where the competitor's stack differs from the target's and the target has a disc at
// that height: its row line at that height, else its column line, when no beam is on that line at that height, fewer
// than 12 beams exist and the competitor's trace on the line (source 0) arrives at a hue other than the target's; the
// beam gets source 0 and the target's arrival, and the beams are sorted again. No fitting change: the recipe as it
// stands (then rejected as "ambiguous").
//
// Acceptance order (plan §Architecture): the target is a board of the level and the judge solves it ("targetFails");
// `ColorAlchemySpiresSolver.solve` with the 1,000,000 work budget gives "trivial", "unsolvable" or "undecided" unless
// solved; no certificate → "uncertified"; a solving count other than 1 → "ambiguous"; moves outside the range →
// "outOfBand"; moves + slack above 50 → "overBudget"; no contrast → "noContrast"; `ColorAlchemySpiresReplay.verify`
// on the level rebuilt with budget min(50, moves + slack) false → "unverified". The generator adds "noCandidate" and
// "invalidLevel" (a refused level or key level), the candidate step "untaught" (an idea introduced after the band) and
// "duplicate" (fingerprint or geometry key already seen). The level refuses a start that already solves, so "trivial"
// cannot follow; since the target is judged first, "unsolvable" cannot follow; a unique level always has a contrast
// (lifting a target disc or placing on an empty plinth leaves the one solving stacking, and a level without any
// accepted move from its target would have its start solved); all three stay as fail-closed keys.
//
// Ideas (spec "Ideas", data model): introduced in band 0 `oneBeam`, `liftFirst`; band 1 `crossing`, `rock`; band 2
// `fixedSpire`, `scarceTray`; band 3 `stacking`, `deepStack`; band 4 `wideBoard` and the tag `practice` (never used by
// a level). A generated level of band b using an idea introduced after band b is rejected "untaught".
//
// Compilation (clarifications 3, 4; research D4, D8): per band the 2 authored recipes first in written order (checked
// at budget 50 with moves 1 … 50 and their own slack; refused with `recipe(index:reason:)`), then the 18 generated
// levels of `CurriculumBandFiller.fill` inside `CurriculumBandAssembly.assemble`, which also guards the band and the
// authored count (level seed derive(seed, i) for global index i, attempt k seeded with derive(levelSeed, k); sorted by
// (moves, fingerprint of the "cas-key" level at budget 50)); ids cas-001 … cas-100 from the global index
// (`CurriculumText.levelID`); final budget min(50, moves + slack); variety from `LevelVarietyPlanner.planCurriculum`
// over all levels of the manifest, so `compileBand` depends only on the manifest and the band index and `compile`
// equals the concatenation of its bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Color Alchemy Spires level compiler (see the file header for the rules). Pure and deterministic.
public enum ColorAlchemySpiresCompiler {
    /// The solver work budget per solve: 1,000,000 visited search nodes.
    public static let workBudget: Int = 1_000_000
    /// The most repair rounds per candidate (research D3): 3.
    public static let maxRepairs: Int = 3

    /// The id of the solve and geometry-key levels.
    static let keyID: String = "cas-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "cas"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 50
    /// The tries per target stack.
    static let stackTries: Int = 8
    /// The draws for a start whose move distance lies in the shape's moves.
    static let startTries: Int = 64
    /// The hue steps of a source, 0 … 11.
    static let hues: ClosedRange<Int> = 0...11

    /// One beam line: a row or column at a height.
    struct Line: Sendable, Equatable {
        let height: Int
        let axis: BeamAxis
        let index: Int
    }

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: plinths hold the recipe's start stacks, rocks nothing and
    /// fixed spires their target stacks; tray and beams as given. The target is not read for plinths
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation.
    /// - Throws: ``ColorAlchemySpiresError/cell(index:reason:)`` ("count", with the stack count found) when the target
    ///   or the start does not hold one stack per cell kind; else the first ``ColorAlchemySpiresError`` of the level
    ///   initializer.
    public static func level(from recipe: SpireRecipe, id: String,
                             budget: Int) throws(ColorAlchemySpiresError) -> ColorAlchemySpiresLevel {
        let count: Int = recipe.kinds.count
        guard recipe.target.cells.count == count else {
            throw .cell(index: recipe.target.cells.count, reason: "count")
        }
        guard recipe.start.cells.count == count else { throw .cell(index: recipe.start.cells.count, reason: "count") }
        var cells: [SpireCell] = []
        cells.reserveCapacity(count)
        for index in 0..<count {
            switch recipe.kinds[index] {
            case .plinth: cells.append(SpireCell(kind: .plinth, stack: recipe.start.cells[index]))
            case .rock: cells.append(SpireCell(kind: .rock, stack: []))
            case .fixed: cells.append(SpireCell(kind: .fixed, stack: recipe.target.cells[index]))
            }
        }
        return try ColorAlchemySpiresLevel(id: id, rows: recipe.rows, columns: recipe.columns,
                                           heights: recipe.heights, cells: cells, tray: recipe.tray,
                                           beams: recipe.beams, budget: budget)
    }

    /// The hue `beam` arrives with on the recipe's target: its source turned, cell by cell of its line in travel order
    /// (rows west to east, columns north to south), by the transfer of the target disc at the beam's height on every
    /// non-rock cell that has one (the field's integer rule; see ``ColorAlchemySpiresField/trace(_:stacks:beam:)``).
    ///
    /// Range: any recipe and beam; a line outside the board, missing stacks or kind indices outside the tray are
    /// skipped (never traps). Deterministic. Cost: O(line length), at most 6 cells.
    public static func arrival(_ recipe: SpireRecipe, beam: SpireBeam) -> HueStep {
        var transfers: [Int] = []
        for kind in recipe.tray { transfers.append(kind.transfer) }
        return traceArrival(rows: recipe.rows, columns: recipe.columns, kinds: recipe.kinds,
                            stacks: recipe.target.cells, transfers: transfers,
                            line: Line(height: beam.height, axis: beam.axis, index: beam.index), source: beam.source)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2; see the file header), drawing only from `random` in a fixed order;
    /// nil when no candidate fits (a shape outside the level ranges, a fixed spire without a conflict-free stack, a
    /// target without a plinth disc, a beam count outside the shape, a tray count above 9 or no start in the shape's
    /// moves within 64 draws).
    ///
    /// The target has no neighbouring conflict, does not overdraw the tray, puts every plinth disc under a beam of its
    /// height and meets every beam (each beam's target is its own arrival), so the judge solves it
    /// (``accept(_:target:moves:slack:)`` checks it again). Deterministic: the same shape and generator state give the
    /// same recipe and leave the same state. Cost: O(cells · (8 · heights + cells) + lines + 64 · edits · cells)
    /// integer steps, a few thousand at the limits.
    public static func generate(_ shape: SpireBandShape, random: inout SeededRandom) -> SpireRecipe? {
        guard fits(shape) else { return nil }
        let rows: Int = shape.rows
        let columns: Int = shape.columns
        let heights: Int = shape.heights
        let count: Int = rows * columns
        // (1) Cells.
        let order: [Int] = partialShuffle(Array(0..<count), count: count, random: &random)
        let rockCount: Int = random.int(shape.rocks)
        let fixedCount: Int = random.int(shape.fixed)
        guard rockCount >= 0, fixedCount >= 0, rockCount + fixedCount < count else { return nil }
        var kinds: [SpireCellKind] = Array(repeating: .plinth, count: count)
        for position in 0..<rockCount { kinds[order[position]] = .rock }
        for position in rockCount..<(rockCount + fixedCount) { kinds[order[position]] = .fixed }
        // (2) Kinds.
        let transfers: [Int] = partialShuffle(Array(ColorAlchemySpiresLevel.transferRange), count: shape.kinds,
                                              random: &random).sorted()
        // (3) Target.
        var stacks: [[Int]] = Array(repeating: [], count: count)
        for cell in 0..<count where kinds[cell] != .rock {
            let low: Int = kinds[cell] == .fixed ? 1 : 0
            var kept: [Int]? = nil
            for _ in 0..<stackTries {
                let height: Int = random.int(low...heights)
                var stack: [Int] = []
                for _ in 0..<height { stack.append(random.int(0...(shape.kinds - 1))) }
                if !conflictsWithDrawn(cell, stack: stack, stacks: stacks, kinds: kinds, columns: columns) {
                    kept = stack
                    break
                }
            }
            if let stack = kept {
                stacks[cell] = stack
            } else if kinds[cell] == .fixed {
                return nil
            }
        }
        var discs: Int = 0
        for cell in 0..<count where kinds[cell] == .plinth { discs += stacks[cell].count }
        guard discs > 0 else { return nil }
        // (4) Beams.
        var candidates: [Line] = []
        for height in 0..<heights {
            for row in 0..<rows {
                let line: Line = Line(height: height, axis: .row, index: row)
                if holdsPlinthDisc(line, kinds: kinds, stacks: stacks, rows: rows, columns: columns) {
                    candidates.append(line)
                }
            }
            if shape.rowsOnly { continue }
            for column in 0..<columns {
                let line: Line = Line(height: height, axis: .column, index: column)
                if holdsPlinthDisc(line, kinds: kinds, stacks: stacks, rows: rows, columns: columns) {
                    candidates.append(line)
                }
            }
        }
        let beamCount: Int = random.int(shape.beams)
        var chosen: [Line] = partialShuffle(candidates, count: beamCount, random: &random)
        for cell in 0..<count where kinds[cell] == .plinth {
            for height in 0..<stacks[cell].count {
                let rowLine: Line = Line(height: height, axis: .row, index: cell / columns)
                let columnLine: Line = Line(height: height, axis: .column, index: cell % columns)
                if chosen.contains(rowLine) || chosen.contains(columnLine) { continue }
                if !chosen.contains(rowLine) {
                    chosen.append(rowLine)
                } else if !shape.rowsOnly {
                    chosen.append(columnLine)
                }
            }
        }
        guard shape.beams.contains(chosen.count),
              chosen.count <= ColorAlchemySpiresLevel.beamRange.upperBound else { return nil }
        chosen.sort(by: lineOrder)
        var beams: [SpireBeam] = []
        for line in chosen {
            let source: HueStep = HueStep(wrapping: random.int(hues))
            let target: HueStep = traceArrival(rows: rows, columns: columns, kinds: kinds, stacks: stacks,
                                               transfers: transfers, line: line, source: source)
            beams.append(SpireBeam(axis: line.axis, index: line.index, height: line.height, source: source,
                                   target: target))
        }
        // (5) Tray.
        let use: [Int] = plinthUse(stacks, kinds: kinds, kindCount: shape.kinds)
        var tray: [DiscKind] = []
        for kind in 0..<shape.kinds {
            let total: Int = max(1, use[kind] + random.int(shape.spare))
            guard total <= ColorAlchemySpiresLevel.countRange.upperBound else { return nil }
            tray.append(DiscKind(transfer: transfers[kind], count: total))
        }
        // (6) Start.
        guard let start = drawStart(shape, kinds: kinds, target: stacks, tray: tray, random: &random) else {
            return nil
        }
        return SpireRecipe(rows: rows, columns: columns, heights: heights, kinds: kinds,
                           target: SpireStacks(cells: stacks), start: SpireStacks(cells: start), tray: tray,
                           beams: beams, slack: shape.slack, idea: nil, note: nil)
    }

    // MARK: Repair

    /// `recipe` with one change that its target keeps and `competitor` breaks (research D3; see the file header): a
    /// lowered tray count, a rock on an unused plinth or an added beam, tried in that order; nil when none applies or
    /// when `competitor` or the recipe's stacks do not hold one stack per cell.
    ///
    /// The target still solves the changed recipe (a lowered count stays at or above its use, a rock replaces a plinth
    /// that is empty in the target and the start, an added beam's target is the target's own arrival) and the start
    /// stays a board of it; the judge checks both again in ``accept(_:target:moves:slack:)``. Deterministic (no
    /// random source). Cost: O(cells · heights · (beams + line length) + kinds).
    public static func repair(_ recipe: SpireRecipe, competitor: SpireStacks) -> SpireRecipe? {
        let count: Int = recipe.kinds.count
        guard competitor.cells.count == count, recipe.target.cells.count == count,
              recipe.start.cells.count == count else { return nil }
        let kindCount: Int = recipe.tray.count
        let targetUse: [Int] = plinthUse(recipe.target.cells, kinds: recipe.kinds, kindCount: kindCount)
        let startUse: [Int] = plinthUse(recipe.start.cells, kinds: recipe.kinds, kindCount: kindCount)
        let rivalUse: [Int] = plinthUse(competitor.cells, kinds: recipe.kinds, kindCount: kindCount)
        // (1) Tray.
        for kind in 0..<kindCount where rivalUse[kind] > targetUse[kind] {
            let current: Int = recipe.tray[kind].count
            let lowered: Int = max(targetUse[kind], startUse[kind], 1)
            guard current > targetUse[kind], current > startUse[kind], lowered < rivalUse[kind] else { continue }
            var tray: [DiscKind] = recipe.tray
            tray[kind] = DiscKind(transfer: recipe.tray[kind].transfer, count: lowered)
            return replacing(recipe, kinds: recipe.kinds, tray: tray, beams: recipe.beams)
        }
        // (2) Rock.
        for cell in 0..<count where recipe.kinds[cell] == .plinth && !competitor.cells[cell].isEmpty
            && recipe.target.cells[cell].isEmpty && recipe.start.cells[cell].isEmpty {
            var kinds: [SpireCellKind] = recipe.kinds
            kinds[cell] = .rock
            return replacing(recipe, kinds: kinds, tray: recipe.tray, beams: recipe.beams)
        }
        // (3) Beam.
        guard recipe.beams.count < ColorAlchemySpiresLevel.beamRange.upperBound else { return nil }
        var transfers: [Int] = []
        for kind in recipe.tray { transfers.append(kind.transfer) }
        let origin: HueStep = HueStep(wrapping: 0)
        for cell in 0..<count where recipe.kinds[cell] == .plinth
            && competitor.cells[cell] != recipe.target.cells[cell] {
            for height in 0..<recipe.target.cells[cell].count {
                let options: [Line] = [Line(height: height, axis: .row, index: cell / recipe.columns),
                                       Line(height: height, axis: .column, index: cell % recipe.columns)]
                for line in options where !hasBeam(recipe.beams, on: line) {
                    let mine: HueStep = traceArrival(rows: recipe.rows, columns: recipe.columns, kinds: recipe.kinds,
                                                     stacks: recipe.target.cells, transfers: transfers, line: line,
                                                     source: origin)
                    let theirs: HueStep = traceArrival(rows: recipe.rows, columns: recipe.columns,
                                                       kinds: recipe.kinds, stacks: competitor.cells,
                                                       transfers: transfers, line: line, source: origin)
                    guard mine != theirs else { continue }
                    var beams: [SpireBeam] = recipe.beams
                    beams.append(SpireBeam(axis: line.axis, index: line.index, height: line.height, source: origin,
                                           target: mine))
                    beams.sort { (a: SpireBeam, b: SpireBeam) -> Bool in
                        Self.lineOrder(Line(height: a.height, axis: a.axis, index: a.index),
                                       Line(height: b.height, axis: b.axis, index: b.index))
                    }
                    return replacing(recipe, kinds: recipe.kinds, tray: recipe.tray, beams: beams)
                }
            }
        }
        return nil
    }

    /// `recipe` after at most ``maxRepairs`` rounds of ``repair(_:competitor:)`` (research D3): each round solves the
    /// "cas-key" level at budget 50 and, while it is solved with more than one solving stacking and a certificate,
    /// repairs against the certificate's first solution other than the target. Returns the recipe as it stands when
    /// its level is refused, unsolved, undecided, unique, uncertified, or when no change applies.
    ///
    /// Deterministic. Cost: at most ``maxRepairs`` level validations and solves within ``workBudget`` plus one pass
    /// over each certificate's solutions.
    static func repairRounds(_ recipe: SpireRecipe) -> SpireRecipe {
        var current: SpireRecipe = recipe
        for _ in 0..<maxRepairs {
            guard let competitor = competitor(current), let next = repair(current, competitor: competitor) else {
                return current
            }
            current = next
        }
        return current
    }

    /// The certificate's first solution (odometer order) other than the recipe's target, as full stacks; nil when the
    /// level is refused, not solved with more than one solving stacking, or without a certificate.
    static func competitor(_ recipe: SpireRecipe) -> SpireStacks? {
        let level: ColorAlchemySpiresLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return nil
        }
        let result: SpireSolverResult
        do {
            result = try ColorAlchemySpiresSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return nil
        }
        let witness: SpireWitness
        switch result {
        case .solved(let found), .trivial(let found): witness = found
        case .unsolvable, .undecided: return nil
        }
        guard witness.solvingStackings > 1, let certificate = witness.certificate else { return nil }
        return firstOtherSolution(level, certificate: certificate, target: recipe.target)
    }

    /// The certificate's first solution (odometer order) whose stacks (plinths decoded from their ranks, rocks empty,
    /// fixed spires as stored) differ from `target`; nil when none does.
    static func firstOtherSolution(_ level: ColorAlchemySpiresLevel, certificate: ProductRefutation,
                                   target: SpireStacks) -> SpireStacks? {
        var plinths: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { plinths.append(cell) }
        var base: [[Int]] = []
        for cell in level.cells { base.append(cell.kind == .fixed ? cell.stack : []) }
        for solution in certificate.solutions where solution.count == plinths.count {
            var cells: [[Int]] = base
            var decoded: Bool = true
            for position in 0..<plinths.count {
                guard let stack = BoundedStacks.stack(at: solution[position], alphabet: level.tray.count,
                                                      maxHeight: level.heights) else {
                    decoded = false
                    break
                }
                cells[plinths[position]] = stack
            }
            guard decoded else { continue }
            let stacks: SpireStacks = SpireStacks(cells: cells)
            if stacks != target { return stacks }
        }
        return nil
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "trivial", "unsolvable", "undecided", "uncertified", "ambiguous",
    /// "outOfBand", "overBudget", "noContrast" or "unverified"). The idea and duplicate checks need the band and the
    /// compilation's history and are made by the band filler's candidate step.
    ///
    /// The checks after the solve are the shared `CurriculumAcceptance.verdict(_:moves:slack:largestBudget:replays:)`
    /// (no target comparison: `targetMatches` nil; largest budget `solveBudget`; the replay on the level rebuilt with
    /// budget min(`solveBudget`, count + `slack`)), in the same order as before.
    ///
    /// Range: any checked level; `target` any stacks (not a board of the level, or not solved, is "targetFails");
    /// `moves` any range; `slack` any integer. Deterministic. Cost: one judgement, one solve within ``workBudget``
    /// (with its contrast judgements), one level validation and one replay.
    public static func accept(_ level: ColorAlchemySpiresLevel, target: SpireStacks, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SpireWitness, CurriculumRejection> {
        guard ColorAlchemySpiresPuzzle(level: level).isSolved(target) else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: SpireSolverResult
        do {
            result = try ColorAlchemySpiresSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "undecided"))
        }
        let kind: CurriculumSolveKind
        let solved: SpireWitness?
        switch result {
        case .trivial: kind = .trivial; solved = nil
        case .unsolvable: kind = .unsolvable; solved = nil
        case .undecided: kind = .undecided; solved = nil
        case .solved(let found): kind = .solved; solved = found
        }
        let summary: CurriculumSolveSummary = CurriculumSolveSummary(
            kind: kind, certified: solved.map { $0.certificate != nil }, unique: solved?.solvingStackings == 1,
            targetMatches: nil, moveCount: solved?.moveCount ?? 0, hasContrast: solved?.contrast != nil)
        let rejection: CurriculumRejection? = CurriculumAcceptance.verdict(
            summary, moves: moves, slack: slack, largestBudget: solveBudget,
            replays: {
                guard let witness = solved,
                      let finalLevel = rebudgeted(level, budget: min(solveBudget, witness.moveCount + slack)) else {
                    return false
                }
                return ColorAlchemySpiresReplay.verify(finalLevel, witness: witness)
            })
        if let rejection { return .failure(rejection) }
        // Unreachable: the verdict rejects every kind but `solved`, which always carries its witness.
        guard let witness = solved else { return .failure(CurriculumRejection(reason: "undecided")) }
        return .success(witness)
    }

    /// The geometry key: the fingerprint of `level` rebuilt with id "cas-key", budget 50 and every plinth's start stack
    /// empty (same board, rocks, fixed spires, tray, beams and flag), so levels differing only in id, budget and plinth
    /// starts share it; "" when that key level is refused (its empty board already solves, which no catalog level
    /// allows: its one solution holds a disc under every beam's line).
    ///
    /// Deterministic (64 lowercase hex characters or ""). Cost: one level validation with one judgement and one
    /// encoding.
    public static func geometryKey(_ level: ColorAlchemySpiresLevel) -> String {
        keyFingerprint(level) ?? ""
    }

    /// The fingerprint of the key level of `level` (see ``geometryKey(_:)``), or nil when it is refused.
    static func keyFingerprint(_ level: ColorAlchemySpiresLevel) -> String? {
        var cells: [SpireCell] = []
        for cell in level.cells { cells.append(cell.kind == .plinth ? SpireCell(kind: .plinth, stack: []) : cell) }
        do {
            let keyed: ColorAlchemySpiresLevel = try ColorAlchemySpiresLevel(
                id: keyID, rows: level.rows, columns: level.columns, heights: level.heights, cells: cells,
                tray: level.tray, beams: level.beams, budget: solveBudget,
                certifiedImpossible: level.certifiedImpossible)
            return keyed.fingerprint
        } catch {
            return nil
        }
    }

    /// The ideas a level and its witness use (spec "Ideas", data model): `oneBeam` always; `liftFirst` when a witness
    /// move is a lift; `crossing` with a plinth on a row beam and a column beam of one height; `rock` with a rock on a
    /// beam's line; `fixedSpire` with a fixed spire; `scarceTray` with a kind whose tray left at the witness target is
    /// 0; `stacking` with a beam at height 1; `deepStack` with a witness-target plinth stack of at least 2 discs on a
    /// beam's line at height 0 and on a beam's line at height 1; `wideBoard` with at least 4 rows and 4 columns; never
    /// `practice`.
    ///
    /// Deterministic. Cost: O(cells · heights · beams + moves).
    public static func ideas(_ level: ColorAlchemySpiresLevel, witness: SpireWitness) -> Set<SpireIdea> {
        var result: Set<SpireIdea> = [.oneBeam]
        for move in witness.moves {
            if case .lift = move { result.insert(.liftFirst) }
        }
        let columns: Int = level.columns
        for cell in 0..<level.cells.count where level.cells[cell].kind == .plinth {
            for height in 0..<level.heights
            where hasBeam(level.beams, on: Line(height: height, axis: .row, index: cell / columns))
                && hasBeam(level.beams, on: Line(height: height, axis: .column, index: cell % columns)) {
                result.insert(.crossing)
            }
            if cell < witness.target.cells.count, witness.target.cells[cell].count >= 2,
               covers(level.beams, cell: cell, height: 0, columns: columns),
               covers(level.beams, cell: cell, height: 1, columns: columns) {
                result.insert(.deepStack)
            }
        }
        for beam in level.beams {
            let line: [Int] = beam.axis == .row ? level.grid.rowCells(beam.index) : level.grid.columnCells(beam.index)
            for cell in line where cell < level.cells.count && level.cells[cell].kind == .rock {
                result.insert(.rock)
            }
            if beam.height == 1 { result.insert(.stacking) }
        }
        for cell in level.cells where cell.kind == .fixed { result.insert(.fixedSpire) }
        if witness.target.cells.count == level.cells.count {
            for left in ColorAlchemySpiresField.trayLeft(level, stacks: witness.target) where left == 0 {
                result.insert(.scarceTray)
            }
        }
        if level.rows >= 4 && level.columns >= 4 { result.insert(.wideBoard) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `oneBeam`, `liftFirst`; band 1
    /// `crossing`, `rock`; band 2 `fixedSpire`, `scarceTray`; band 3 `stacking`, `deepStack`; band 4 `wideBoard`,
    /// `practice`. Deterministic. Cost: O(1).
    static func introduction(of idea: SpireIdea) -> Int {
        switch idea {
        case .oneBeam, .liftFirst: 0
        case .crossing, .rock: 1
        case .fixedSpire, .scarceTray: 2
        case .stacking, .deepStack: 3
        case .wideBoard, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier.
    static func isTaught(_ ideas: Set<SpireIdea>, band: Int) -> Bool {
        for idea in ideas where introduction(of: idea) > band { return false }
        return true
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: SpireRecipe
        let witness: SpireWitness
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``SpireCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: SpireCurriculumManifest) throws(SpireCurriculumError) -> SpireCurriculum {
        var entries: [SpireCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<manifest.shapes.count {
            let part: (entries: [SpireCurriculumEntry], rejections: [String: Int]) =
                try compileDetailed(manifest, band: band)
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { totals[reason, default: 0] += count }
        }
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(geometryKey(entry.level)).inserted else {
                throw .exhausted(band: entry.band, level: entry.index, rejections: ["duplicate": 1])
            }
        }
        return SpireCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation, up to two level builds, up to ``maxRepairs`` repair
    /// solves and one acceptance, plus the authored checks, the final builds and one variety plan of the manifest.
    /// - Throws: ``SpireCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest;
    ///   ``SpireCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2 authored recipes;
    ///   ``SpireCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses (its refused field's
    ///   reason code), that fails acceptance (the rejection key), whose key level is refused ("invalidLevel") or that
    ///   repeats a key or fingerprint of the band ("duplicate");
    ///   ``SpireCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted attempt,
    ///   with that level's rejection counts (the shared filler's refusal, same values).
    public static func compileBand(_ manifest: SpireCurriculumManifest,
                                   band: Int) throws(SpireCurriculumError) -> [SpireCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: SpireCurriculumManifest, band: Int
    ) throws(SpireCurriculumError) -> (entries: [SpireCurriculumEntry], rejections: [String: Int]) {
        let shapes: [SpireBandShape] = manifest.shapes
        // The band guard is CurriculumBandAssembly's; read attempts only for a band inside the manifest.
        let attempts: Int = band >= 0 && band < shapes.count ? shapes[band].attempts : 1
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: shapes.count, perBand: SpireCurriculumManifest.perBand,
            authored: SpireCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: attempts, seed: manifest.seed, as: SpireCurriculumError.self
        ) { (index: Int, seen: inout Set<String>) throws(SpireCurriculumError) -> Accepted in
            let recipe: SpireRecipe = manifest.authored[index]
            let witness: SpireWitness = try Self.checkAuthored(recipe, index: index, seen: &seen)
            return Accepted(recipe: recipe, witness: witness)
        } candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                  CurriculumRejection> in
            Self.candidate(shapes[band], band: band, random: &random, seen: known)
        }
        let entries: [SpireCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 50 with moves 1 … 50 and its own slack, and records its key and
    /// fingerprint.
    private static func checkAuthored(_ recipe: SpireRecipe, index: Int,
                                      seen: inout Set<String>) throws(SpireCurriculumError) -> SpireWitness {
        let level: ColorAlchemySpiresLevel
        do throws(ColorAlchemySpiresError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: SpireWitness
        switch accept(level, target: recipe.target, moves: 1...solveBudget, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard let key = keyFingerprint(level) else { throw .recipe(index: index, reason: "invalidLevel") }
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return witness
    }

    /// One generation attempt for band `band`: generate, build, repair, rebuild, accept, the idea check and the
    /// duplicate check; the candidate (order = moves, fingerprint and key of the "cas-key" level at budget 50) or the
    /// rejection key.
    static func candidate(_ shape: SpireBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let repaired: SpireRecipe = repairRounds(recipe)
        let level: ColorAlchemySpiresLevel
        do {
            level = try Self.level(from: repaired, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: SpireWitness
        switch accept(level, target: repaired.target, moves: shape.moves, slack: repaired.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            return .failure(CurriculumRejection(reason: "untaught"))
        }
        guard let key = keyFingerprint(level) else { return .failure(CurriculumRejection(reason: "invalidLevel")) }
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: repaired, witness: witness),
                                            order: witness.moveCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids cas-001 …, final budgets, witness fields and variety.
    private static func finalEntries(_ manifest: SpireCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(SpireCurriculumError) -> [SpireCurriculumEntry] {
        let perBand: Int = SpireCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [SpireCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: SpireRecipe = ordered[position].recipe
            let witness: SpireWitness = ordered[position].witness
            let budget: Int = min(solveBudget, witness.moveCount + recipe.slack)
            let level: ColorAlchemySpiresLevel
            do throws(ColorAlchemySpiresError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            entries.append(SpireCurriculumEntry(
                index: index, band: band, level: level, target: witness.target, moves: witness.moves,
                moveCount: witness.moveCount, changedPlinths: witness.changedPlinths,
                solvingStackings: witness.solvingStackings, contrast: witness.contrast, idea: recipe.idea,
                note: recipe.note, palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D8): scope "r03-g05", palettes prism, dawn, cobalt,
    /// verdant and ember, glow 0.6 … 1.0, hueShift −0.08 … 0.08, spireScale 0.85 … 1.15.
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g05", palettes: ["prism", "dawn", "cobalt", "verdant", "ember"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08),
                                            VarietyRange(name: "spireScale", lower: 0.85, upper: 1.15)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Level helpers

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: ColorAlchemySpiresLevel, budget: Int) -> ColorAlchemySpiresLevel? {
        try? ColorAlchemySpiresLevel(id: level.id, rows: level.rows, columns: level.columns, heights: level.heights,
                                     cells: level.cells, tray: level.tray, beams: level.beams, budget: budget,
                                     certifiedImpossible: level.certifiedImpossible)
    }

    /// `recipe` with `kinds`, `tray` and `beams` in place of its own.
    private static func replacing(_ recipe: SpireRecipe, kinds: [SpireCellKind], tray: [DiscKind],
                                  beams: [SpireBeam]) -> SpireRecipe {
        SpireRecipe(rows: recipe.rows, columns: recipe.columns, heights: recipe.heights, kinds: kinds,
                    target: recipe.target, start: recipe.start, tray: tray, beams: beams, slack: recipe.slack,
                    idea: recipe.idea, note: recipe.note)
    }

    // MARK: Generation helpers

    /// Whether `shape` can give a checked level at all (board, heights, kinds and counts within the level ranges, a
    /// plinth left after the rocks and fixed spires, moves at least 1).
    static func fits(_ shape: SpireBandShape) -> Bool {
        let cells: Int = shape.rows * shape.columns
        guard ColorAlchemySpiresLevel.rowRange.contains(shape.rows),
              ColorAlchemySpiresLevel.columnRange.contains(shape.columns),
              ColorAlchemySpiresLevel.heightRange.contains(shape.heights),
              ColorAlchemySpiresLevel.kindRange.contains(shape.kinds),
              shape.beams.lowerBound >= ColorAlchemySpiresLevel.beamRange.lowerBound,
              shape.beams.upperBound <= ColorAlchemySpiresLevel.beamRange.upperBound,
              shape.rocks.lowerBound >= 0, shape.fixed.lowerBound >= 0,
              shape.rocks.upperBound + shape.fixed.upperBound < cells,
              shape.spare.lowerBound >= 0, shape.moves.lowerBound >= 1 else { return false }
        return true
    }

    /// The first `count` entries of a Fisher–Yates pass from the front of `values`; forwards to the shared
    /// `SeededRandom.partialShuffle(_:count:)` (R03-G05-03).
    static func partialShuffle<T>(_ values: [T], count: Int, random: inout SeededRandom) -> [T] {
        random.partialShuffle(values, count: count)
    }

    /// Whether `stack` on `cell` holds the kind of its west or north neighbour (already drawn, not a rock) at one
    /// height.
    private static func conflictsWithDrawn(_ cell: Int, stack: [Int], stacks: [[Int]], kinds: [SpireCellKind],
                                           columns: Int) -> Bool {
        var neighbours: [Int] = []
        if cell % columns > 0 { neighbours.append(cell - 1) }
        if cell >= columns { neighbours.append(cell - columns) }
        for other in neighbours where kinds[other] != .rock {
            let theirs: [Int] = stacks[other]
            for height in 0..<min(stack.count, theirs.count) where stack[height] == theirs[height] { return true }
        }
        return false
    }

    /// The cells of `line` in travel order (rows west to east, columns north to south); empty outside the board.
    static func lineCells(_ line: Line, rows: Int, columns: Int) -> [Int] {
        var result: [Int] = []
        switch line.axis {
        case .row:
            guard line.index >= 0, line.index < rows else { return [] }
            for column in 0..<columns { result.append(line.index * columns + column) }
        case .column:
            guard line.index >= 0, line.index < columns else { return [] }
            for row in 0..<rows { result.append(row * columns + line.index) }
        }
        return result
    }

    /// Whether a plinth of `line` holds a disc at the line's height in `stacks`.
    private static func holdsPlinthDisc(_ line: Line, kinds: [SpireCellKind], stacks: [[Int]], rows: Int,
                                        columns: Int) -> Bool {
        for cell in lineCells(line, rows: rows, columns: columns)
        where kinds[cell] == .plinth && stacks[cell].count > line.height {
            return true
        }
        return false
    }

    /// The arrival of a beam from `source` along `line` over `stacks`: the hue turned by the transfer of the disc at
    /// the line's height on each non-rock cell that has one, in travel order; cells or kinds out of range are skipped.
    static func traceArrival(rows: Int, columns: Int, kinds: [SpireCellKind], stacks: [[Int]], transfers: [Int],
                             line: Line, source: HueStep) -> HueStep {
        var hue: HueStep = source
        guard line.height >= 0 else { return hue }
        for cell in lineCells(line, rows: rows, columns: columns)
        where cell < kinds.count && cell < stacks.count && kinds[cell] != .rock {
            let stack: [Int] = stacks[cell]
            guard line.height < stack.count else { continue }
            let kind: Int = stack[line.height]
            guard kind >= 0, kind < transfers.count else { continue }
            hue = hue.adding(transfers[kind])
        }
        return hue
    }

    /// The order of beam lines: height, then rows before columns, then index.
    static func lineOrder(_ a: Line, _ b: Line) -> Bool {
        if a.height != b.height { return a.height < b.height }
        if a.axis != b.axis { return a.axis == .row }
        return a.index < b.index
    }

    /// Whether a beam of `beams` lies on `line` (same axis, index and height).
    static func hasBeam(_ beams: [SpireBeam], on line: Line) -> Bool {
        for beam in beams where beam.axis == line.axis && beam.index == line.index && beam.height == line.height {
            return true
        }
        return false
    }

    /// Whether a beam of `beams` at `height` crosses `cell` (its row or its column line).
    private static func covers(_ beams: [SpireBeam], cell: Int, height: Int, columns: Int) -> Bool {
        hasBeam(beams, on: Line(height: height, axis: .row, index: cell / columns))
            || hasBeam(beams, on: Line(height: height, axis: .column, index: cell % columns))
    }

    /// The discs of each kind 0 ..< `kindCount` on the plinths of `stacks` (fixed spires and rocks never count; kinds
    /// out of range skipped).
    static func plinthUse(_ stacks: [[Int]], kinds: [SpireCellKind], kindCount: Int) -> [Int] {
        var use: [Int] = Array(repeating: 0, count: max(0, kindCount))
        for cell in 0..<min(stacks.count, kinds.count) where kinds[cell] == .plinth {
            for disc in stacks[cell] where disc >= 0 && disc < use.count { use[disc] += 1 }
        }
        return use
    }

    /// Up to 64 start draws (step 6 of the file header): the first edited target whose move distance lies in the
    /// shape's moves and that differs from the target; nil otherwise.
    private static func drawStart(_ shape: SpireBandShape, kinds: [SpireCellKind], target: [[Int]], tray: [DiscKind],
                                  random: inout SeededRandom) -> [[Int]]? {
        var plinths: [Int] = []
        for cell in 0..<kinds.count where kinds[cell] == .plinth { plinths.append(cell) }
        guard !plinths.isEmpty else { return nil }
        for _ in 0..<startTries {
            var stacks: [[Int]] = target
            let edits: Int = random.int(1...shape.moves.upperBound)
            for _ in 0..<edits {
                let cell: Int = plinths[random.int(0...(plinths.count - 1))]
                if !stacks[cell].isEmpty && random.int(0...1) == 0 {
                    stacks[cell].removeLast()
                    continue
                }
                guard stacks[cell].count < shape.heights else { continue }
                let kind: Int = random.int(0...(tray.count - 1))
                let used: Int = plinthUse(stacks, kinds: kinds, kindCount: tray.count)[kind]
                if used < tray[kind].count { stacks[cell].append(kind) }
            }
            var distance: Int = 0
            for cell in plinths { distance += BoundedStacks.distance(from: stacks[cell], to: target[cell]) }
            if shape.moves.contains(distance) && stacks != target { return stacks }
        }
        return nil
    }
}
