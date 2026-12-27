// SnowflakeFoundryCompiler — feature R03-G24-03 T-R03G2403-019, 021, 024, 025 (agent D) (FR-R03G2403-001, -002, -004,
// -005, -007, -008, -009, -011, -012; research D2 … D5, D12; contract
// specs/r03-g24-03-procedural-level-compiler-and-autho/contracts/compiler.md). The compiler of the Snowflake Foundry
// curriculum: the seeded draft of a mould and a hidden rule, the exact counter of solving rules on the committed growth
// (`SnowflakeFoundryMould.growthJudgement`, one lattice per draft), the lock repair, the walked start, the acceptance
// after the R03-G24-02 solver, the ideas, the geometry key over the twelve lattice symmetries (`HexSymmetry`) and the
// deterministic compilation of a manifest, a band or one slot. Every game-free step is the shared VisualCore one
// (`CurriculumRepair`, `PuzzleWalk`, `PuzzleReplay`, `CurriculumAcceptance`, `CurriculumIdeas`, `CanonicalJSON`,
// `CurriculumBandAssembly`, `CurriculumBandFiller`, `LevelVarietyPlanner`), never a copy.
//
// One attempt (normative order; every draw is `SeededRandom.int(_:)` over an inclusive range, also for one value):
// 1 the bounds (a regular band draws one bound for all six facets, another band bound 0 … 5); 2 without a draw, every
// facet must touch a mould cell (`mould`); 3 the seed count, then per seed an index into the mould cells not yet chosen
// in row-major order; the seeds are then sorted; 4 the ticks; 5 the six hidden dials, dial 0 first; 6 without a draw,
// the hidden growth is the target and must hold the growth floor beyond the seeds (`bare`); 7 without a draw, the
// solving rules with the band's prelocked dials, then the repair: while more than one rule solves, lock at its hidden
// value the dial where the first other solution differs whose lock leaves the fewest solutions, the lowest on a tie
// (`ambiguous` at the band's most locks); 8 the walk length and one draw per step from the hidden rule on the carrier
// level "sf-walk", whose target is the seeds alone, so its start never solves (`walk`); 9 without a draw, the "sf-key"
// level (`invalidLevel`, a walk back to the hidden rule), the edit distance (`outOfBand`), the solve and the shared
// acceptance, the idea gate (`untaught`) and the seen keys (`duplicate`).
//
// Seeds: level derive(S, 20 · band + position), attempt derive(levelSeed, k), authored recipe i derive(derive(S,
// 1000 + i), k). A band is its two authored levels, then its 18 generated ones sorted by (moves, "sf-key" fingerprint).
// Integers only in the rules; no clock, no system random source, no file input; sets serve membership only.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// One drawn mould with its hidden rule and the form that rule grows (steps 1 … 6 of the file header).
struct SnowflakeFoundryDraft: Sendable, Equatable {
    /// The six facet bounds d0 … d5.
    let bounds: [Int]
    /// The seeds, row-major.
    let seeds: [HexCell]
    /// The growth ticks.
    let ticks: Int
    /// The hidden rule: six dial values 0 … 2.
    let hidden: [Int]
    /// The final ice of the hidden rule, row-major.
    let target: [HexCell]
}

/// One lattice image of a level for the geometry key: everything that decides which rules solve it.
struct SnowflakeFoundryKeyImage: Encodable, Equatable, Sendable {
    /// The image's facet bounds, normals in ring order.
    let bounds: [Int]
    /// The image's seeds, row-major.
    let seeds: [HexCell]
    /// The growth ticks.
    let ticks: Int
    /// The image's target cells, row-major.
    let target: [HexCell]
    /// [dial, value] per locked dial, ascending.
    let locked: [[Int]]
}

/// The Snowflake Foundry level compiler (see the file header for the rules).
///
/// A namespace without state: every member is pure and deterministic; ranges and costs are given per member.
public enum SnowflakeFoundryCompiler {
    typealias Manifest = SnowflakeFoundryCurriculumManifest

    /// The base index of the authored search seeds: recipe i searches derive(derive(S, 1000 + i), k).
    static let authoredSeedBase: UInt64 = 1_000
    /// The tick count from which a level uses `long`: 6.
    static let longTicks: Int = 6
    /// The bound from which a level uses `wide`: 5.
    static let wideBound: Int = 5

    // MARK: Compilation

    /// Compiles `manifest` into its catalog: every band of ``compileBand(_:band:)`` in order, the rejection counts
    /// summed, a geometry key repeated across the catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest. Cost: the sum of the band
    /// compilations (for the standard manifest about 207,000 growths, about 33 s in a debug host build).
    /// - Throws: the first band's error; `exhausted` with `["duplicate": 1]` for a key repeated across bands. No
    ///   partial catalog is returned.
    public static func compile(_ manifest: SnowflakeFoundryCurriculumManifest)
        throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculum {
        let joined: (entries: [SnowflakeFoundryCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: SnowflakeFoundryCurriculumError.self,
                band: { (band: Int) throws(SnowflakeFoundryCurriculumError)
                    -> (entries: [SnowflakeFoundryCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileBand(manifest, band: band)
                },
                key: { (entry: SnowflakeFoundryCurriculumEntry) -> String in Self.geometryKey(entry.level) },
                position: { (entry: SnowflakeFoundryCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return SnowflakeFoundryCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                          rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its two authored levels, then its 18 generated ones sorted by (moves,
    /// "sf-key" fingerprint), exactly as in ``compile(_:)``, with the rejection counts of the generated attempts.
    ///
    /// Range: any checked manifest; `band` any integer (outside the manifest refused). Deterministic. Cost: 2 authored
    /// attempts and at most 18 · attempts generated ones, each one draft and at most 729 growths.
    /// - Throws: `shape(band:reason: "band")` for a band outside the manifest; `recipe(index:reason:)` for a refused
    ///   authored level; `exhausted(band:level:rejections:)` for a generated level without an accepted attempt.
    public static func compileBand(_ manifest: SnowflakeFoundryCurriculumManifest, band: Int)
        throws(SnowflakeFoundryCurriculumError)
        -> (entries: [SnowflakeFoundryCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index; the shape is read only after this check.
        guard band >= 0, band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: SnowflakeFoundryBandShape = manifest.shapes[band]
        // The filler ends a slot at its first accepted attempt and visits slots and attempts in ascending order, so the
        // closure counts both and stamps every accepted value.
        var slot: Int = Manifest.authoredPerBand
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: Manifest.authoredPerBand, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: SnowflakeFoundryCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(SnowflakeFoundryCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, manifest: manifest, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, seen: Set<String>)
                -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> in
                switch Self.candidate(shape, band: band, random: &random, seen: seen) {
                case .success(let found):
                    let stamped: Accepted = found.value.placed(slot: slot, attempt: attempt)
                    slot += 1
                    attempt = 0
                    return .success(CurriculumCandidate(value: stamped, order: found.order,
                                                        fingerprint: found.fingerprint, key: found.key))
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [SnowflakeFoundryCurriculumEntry] = []
        entries.reserveCapacity(assembled.values.count)
        for position in 0..<assembled.values.count {
            var recipe: SnowflakeFoundryRecipe? = nil
            if position < Manifest.authoredPerBand {
                recipe = manifest.authored[band * Manifest.authoredPerBand + position]
            }
            entries.append(try entry(index: band * Manifest.perBand + position, accepted: assembled.values[position],
                                     recipe: recipe, plan: plan))
        }
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` of band `band` given `seen`: the keys and "sf-key" fingerprints of the
    /// band's authored levels and of its generated levels of lower slots.
    ///
    /// The entry stands at the filler index 20 · band + slot (id, world, tier, palette and variety of that index),
    /// because its catalog index depends on the sort of the whole band. Range: slot 2 … 19 of a band of the manifest,
    /// others refused. Deterministic. Cost: at most the shape's attempts, each one draft and at most 729 growths.
    /// - Throws: `shape(band:reason:)` with "band" or "position"; `exhausted(band:level:rejections:)` when no attempt
    ///   is accepted.
    public static func compileSlot(_ manifest: SnowflakeFoundryCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(SnowflakeFoundryCurriculumError)
        -> SnowflakeFoundryCurriculumEntry {
        guard band >= 0, band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        guard slot >= Manifest.authoredPerBand, slot < Manifest.perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: SnowflakeFoundryBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: Manifest.perBand, position: slot, attempts: shape.attempts, seed: manifest.seed,
            seen: seen, as: SnowflakeFoundryCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>)
                -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        return try entry(manifest, index: band * Manifest.perBand + slot,
                         accepted: filled.candidate.value.placed(slot: slot, attempt: filled.attempt), recipe: nil)
    }

    // MARK: Acceptance

    /// The acceptance checks of `level` in order: the R03-G24-02 solver from the level's start, then the shared
    /// `CurriculumAcceptance.accept` (trivial, unsolvable, undecided, uncertified, ambiguous, targetFails, outOfBand,
    /// overBudget, noContrast, unverified) with largest budget 40 and the replay `SnowflakeFoundryReplay.verify` on the
    /// level with budget moves + `slack`; the witness when all pass.
    ///
    /// Range: any checked level and target; any move range; any slack (a budget outside 1 … 40 does not replay). The
    /// certificate is re-verified and must prove the witness's solution count; a missing one skips that check.
    /// Deterministic. Cost: one solve of at most 1,093 nodes, one certificate check and one replay.
    public static func accept(_ level: SnowflakeFoundryLevel, target: SnowflakeFoundryRule, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SnowflakeFoundryWitness, CurriculumRejection> {
        let result: SnowflakeFoundrySolverResult
        do {
            result = try SnowflakeFoundrySolver.solve(level)
        } catch {
            // The default budget is in range and a checked level's start is a board: never expected.
            return .failure(reject("undecided"))
        }
        let witness: SnowflakeFoundryWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial:
            witness = nil
            kind = .trivial
        case .unsolvable:
            witness = nil
            kind = .unsolvable
        case .undecided:
            witness = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: SnowflakeFoundryWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: Self.certified(level, witness: found),
                                       unique: found.isUnique, targetMatches: found.target == target,
                                       moveCount: found.moveCount, hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: Manifest.keyBudget,
            replays: { (found: SnowflakeFoundryWitness) -> Bool in
                guard let stored = Self.rebuilt(level, id: level.id, budget: found.moveCount + slack) else {
                    return false
                }
                return SnowflakeFoundryReplay.verify(stored, witness: found)
            })
    }

    /// Whether the witness's certificate proves its solution count on `level`; nil without a certificate.
    /// Cost: one certificate check of at most 729 entries. Deterministic.
    private static func certified(_ level: SnowflakeFoundryLevel, witness: SnowflakeFoundryWitness) -> Bool? {
        guard let certificate = witness.certificate else { return nil }
        do {
            return try SnowflakeFoundryReplay.verifyCertificate(level, certificate) == witness.solutionCount
        } catch {
            return false
        }
    }

    // MARK: Geometry key and ideas

    /// The geometry key of `level`: the least `CanonicalJSON` fingerprint over its twelve canonical lattice images.
    ///
    /// Levels that differ only by a turn, a mirror or a translation of the lattice, by the start values of their free
    /// dials, or by id, budget or flag share it; another bound, seed, tick count, target cell, locked dial or locked
    /// value changes it. Range: any checked level; 64 lowercase hex characters. Deterministic. Cost: 12 images, each
    /// 169 translations, one encoding and one SHA-256.
    public static func geometryKey(_ level: SnowflakeFoundryLevel) -> String {
        // Twelve images always exist, so the fallback is never taken.
        CanonicalJSON.leastFingerprint(keyImages(level)) ?? level.fingerprint
    }

    /// The ideas `level` uses with `witness`: `lock` a locked dial; `freeze` a witness edit to 1; `twin` 2 or more
    /// seeds; `thaw` a cell that thaws while the witness's target grows (seeds never do); `facet` bounds not all equal;
    /// `crowd` dial 3 or 4 free; `long` 6 or more ticks; `trio` 3 seeds; `wide` a bound of 5 or more; `hexad` dial 5
    /// free.
    ///
    /// Range: any checked level and any witness. Deterministic. Cost: one growth of at most 8 ticks over 127 cells.
    public static func ideas(_ level: SnowflakeFoundryLevel,
                             witness: SnowflakeFoundryWitness) -> Set<SnowflakeFoundryIdea> {
        var used: Set<SnowflakeFoundryIdea> = []
        let free: [Int] = level.freeDials
        let seeds: Int = level.seedQ.count
        if !level.locked.isEmpty { used.insert(.lock) }
        for move in witness.moves where move.value == 1 { used.insert(.freeze) }
        if seeds >= 2 { used.insert(.twin) }
        if thaws(level, rule: witness.target) { used.insert(.thaw) }
        for bound in level.mould where bound != level.mould[0] { used.insert(.facet) }
        if free.contains(3) || free.contains(4) { used.insert(.crowd) }
        if level.ticks >= longTicks { used.insert(.long) }
        if seeds >= 3 { used.insert(.trio) }
        for bound in level.mould where bound >= wideBound { used.insert(.wide) }
        if free.contains(5) { used.insert(.hexad) }
        return used
    }

    /// Whether some ice cell is empty one tick later while `rule` grows on `level`. Cost: one growth. Deterministic.
    private static func thaws(_ level: SnowflakeFoundryLevel, rule: SnowflakeFoundryRule) -> Bool {
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: level.mould)
        let frames: [[Bool]] = SnowflakeFoundryMould.growth(lattice, seeds: level.seeds, ticks: level.ticks,
                                                            dials: rule.dials)
        for tick in 1..<max(frames.count, 1) {
            for cell in 0..<lattice.cells.count where frames[tick - 1][cell] && !frames[tick][cell] { return true }
        }
        return false
    }
}

// MARK: - One attempt

extension SnowflakeFoundryCompiler {
    /// The locks of a repaired draft.
    struct Repaired: Sendable, Equatable {
        /// The locked dials, sorted: the prelocked ones and one per round.
        let locked: [Int]
        /// The repair rounds made, 0 … 5.
        let rounds: Int
    }

    /// One accepted level before its band is ordered.
    struct Accepted: Sendable {
        /// The "sf-key" level (budget 40, walked start); the solver reads neither id nor budget.
        let level: SnowflakeFoundryLevel
        /// The slack added to the moves for the stored budget.
        let slack: Int
        /// The acceptance witness.
        let witness: SnowflakeFoundryWitness
        /// The ideas the level uses.
        let ideas: Set<SnowflakeFoundryIdea>
        /// The repair rounds made, 0 … 5.
        let repairs: Int
        /// The authored position 0 or 1, or the filler position 2 … 19.
        let slot: Int
        /// The accepted attempt, or the authored recipe's search index.
        let attempt: Int

        /// This value at another slot and attempt. Cost: O(1).
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(level: level, slack: slack, witness: witness, ideas: ideas, repairs: repairs, slot: slot,
                     attempt: attempt)
        }
    }

    /// Draws one draft (steps 1 … 6 of the file header): 9 + n draws for a regular band with n seeds, 14 + n for
    /// another; 1 or 6 when a facet touches no mould cell ("mould"). A target without the growth floor is "bare".
    ///
    /// Deterministic. Cost: one lattice and one growth.
    static func draft(_ shape: SnowflakeFoundryBandShape,
                      random: inout SeededRandom) -> Result<SnowflakeFoundryDraft, CurriculumRejection> {
        let facets: Int = SnowflakeFoundryLevel.dialCount
        var bounds: [Int] = []
        if shape.regular {
            bounds = Array(repeating: random.int(shape.bounds), count: facets)
        } else {
            for _ in 0..<facets { bounds.append(random.int(shape.bounds)) }
        }
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: bounds)
        guard everyFacetTouches(lattice, bounds: bounds) else { return .failure(reject("mould")) }
        let count: Int = random.int(shape.seeds)
        // Every mould holds 7 or more cells (bounds of 1 or more), so at most 3 seeds always find one.
        var left: [HexCell] = lattice.cells
        var seeds: [HexCell] = []
        for _ in 0..<count { seeds.append(left.remove(at: random.int(0...(left.count - 1)))) }
        seeds.sort()
        let ticks: Int = random.int(shape.ticks)
        var hidden: [Int] = []
        for _ in 0..<facets { hidden.append(random.int(0...(SnowflakeFoundryLevel.dialValues - 1))) }
        let frames: [[Bool]] = SnowflakeFoundryMould.growth(lattice, seeds: seeds, ticks: ticks, dials: hidden)
        let target: [HexCell] = lattice.iced(frames.last ?? [])
        guard target.count >= count + shape.growth else { return .failure(reject("bare")) }
        return .success(SnowflakeFoundryDraft(bounds: bounds, seeds: seeds, ticks: ticks, hidden: hidden,
                                              target: target))
    }

    /// Whether every facet touches a mould cell (the level's own `mould` rule). Cost: O(6 · cells).
    private static func everyFacetTouches(_ lattice: SnowflakeFoundryLattice, bounds: [Int]) -> Bool {
        for index in 0..<bounds.count {
            let normal: (a: Int, b: Int) = SnowflakeFoundryMould.normals[index]
            var touches: Bool = false
            for cell in lattice.cells where normal.a * cell.q + normal.b * cell.r == bounds[index] {
                touches = true
                break
            }
            if !touches { return false }
        }
        return true
    }

    /// The exact counter: every rule that grows the draft's target with the dials of `locked` at their hidden values,
    /// the free dials in odometer order (the lowest free dial most significant).
    ///
    /// Range: `locked` dials 0 … 5. Deterministic. Cost: one lattice and 3^free (at most 729) growths.
    static func solvingRules(_ draft: SnowflakeFoundryDraft, locked: [Int]) -> [[Int]] {
        let lattice: SnowflakeFoundryLattice = SnowflakeFoundryLattice(bounds: draft.bounds)
        let free: [Int] = freeDials(locked: locked)
        var rule: [Int] = draft.hidden
        for dial in free { rule[dial] = 0 }
        var solving: [[Int]] = []
        while true {
            let judgement: SnowflakeFoundryJudgement = SnowflakeFoundryMould.growthJudgement(
                lattice, seeds: draft.seeds, ticks: draft.ticks, dials: rule, target: draft.target)
            if judgement == .solved { solving.append(rule) }
            // The next rule: the last free dial below its largest value steps, the ones after it return to 0.
            var place: Int = free.count - 1
            while place >= 0, rule[free[place]] == SnowflakeFoundryLevel.dialValues - 1 {
                rule[free[place]] = 0
                place -= 1
            }
            guard place >= 0 else { return solving }
            rule[free[place]] += 1
        }
    }

    /// The dials 0 … 5 not in `locked`, ascending. Cost: O(6 · locked).
    private static func freeDials(locked: [Int]) -> [Int] {
        var free: [Int] = []
        for dial in 0..<SnowflakeFoundryLevel.dialCount where !locked.contains(dial) { free.append(dial) }
        return free
    }

    /// The draft's locks once one rule solves (step 7 of the file header), through the shared
    /// `CurriculumRepair.repaired` from the band's prelocked dials; "ambiguous" when the band's most locks are reached
    /// first.
    ///
    /// The solving rules are counted once and filtered by the current locks; the shared vectors hold the values of the
    /// dials free after the prelocks, ascending. Deterministic. Cost: one counter.
    static func repaired(_ draft: SnowflakeFoundryDraft,
                         shape: SnowflakeFoundryBandShape) -> Result<Repaired, CurriculumRejection> {
        let hidden: [Int] = draft.hidden
        let solving: [[Int]] = solvingRules(draft, locked: shape.prelocked)
        let variables: [Int] = freeDials(locked: shape.prelocked)
        let goal: [Int] = values(hidden, at: variables)
        var rounds: Int = 0
        let result: Result<[Int], CurriculumRejection> = CurriculumRepair.repaired(
            shape.prelocked, maxRounds: Manifest.maxRepairs,
            probe: { (locks: [Int]) -> Result<CurriculumProbe, CurriculumRejection> in
                let left: [[Int]] = Self.consistent(solving, hidden: hidden, locks: locks)
                if left.count <= 1 { return .success(.settled) }
                var solutions: [[Int]] = []
                for rule in left { solutions.append(Self.values(rule, at: variables)) }
                return .success(.ambiguous(goal: goal, solutions: solutions))
            },
            repair: { (locks: [Int], competitor: [Int]) -> [Int]? in
                guard locks.count < shape.mostLocked else { return nil }
                var best: (left: Int, dial: Int)? = nil
                for place in 0..<variables.count where competitor[place] != goal[place] {
                    let left: Int = Self.consistent(solving, hidden: hidden, locks: locks + [variables[place]]).count
                    if let current = best, current.left <= left { continue }
                    best = (left: left, dial: variables[place])
                }
                guard let best else { return nil }
                rounds += 1
                return (locks + [best.dial]).sorted()
            })
        switch result {
        case .success(let locked): return .success(Repaired(locked: locked, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    /// The values of `rule` at the dials `dials`, in their order. Cost: O(dials).
    private static func values(_ rule: [Int], at dials: [Int]) -> [Int] {
        var result: [Int] = []
        for dial in dials { result.append(rule[dial]) }
        return result
    }

    /// The rules of `rules` that hold the hidden value at every dial of `locks`, order kept. Cost: O(rules · locks).
    private static func consistent(_ rules: [[Int]], hidden: [Int], locks: [Int]) -> [[Int]] {
        var kept: [[Int]] = []
        for rule in rules {
            var agrees: Bool = true
            for dial in locks where rule[dial] != hidden[dial] { agrees = false }
            if agrees { kept.append(rule) }
        }
        return kept
    }

    /// The carrier of the walk, "sf-walk": the draft with `locked`, the hidden rule as start, the seeds alone as target
    /// and budget 40. Its moves equal the stored level's (they read only the locks). Nil when the level is refused:
    /// never for a draft with a growth floor of 1 or more, whose hidden rule grows beyond the seeds.
    ///
    /// Deterministic. Cost: one level validation.
    static func walkLevel(_ draft: SnowflakeFoundryDraft, locked: [Int]) -> SnowflakeFoundryLevel? {
        level(draft, id: Manifest.walkID, dials: draft.hidden, locked: locked, target: draft.seeds)
    }

    /// The walked start: one draw of the length in the shape's walk range, then one draw per step of the shared
    /// `PuzzleWalk.walk` on the carrier level from the hidden rule, replayed by `PuzzleReplay.replayed`; "walk" when
    /// the carrier or the walk fails (never for a level with a free dial).
    ///
    /// Deterministic: 1 + length draws. Cost: one level validation and at most 12 moves per step.
    static func started(_ draft: SnowflakeFoundryDraft, locked: [Int], shape: SnowflakeFoundryBandShape,
                        random: inout SeededRandom) -> Result<SnowflakeFoundryRule, CurriculumRejection> {
        let steps: Int = random.int(shape.walk)
        guard let carrier = walkLevel(draft, locked: locked) else { return .failure(reject("walk")) }
        let puzzle: SnowflakeFoundryPuzzle = SnowflakeFoundryPuzzle(level: carrier)
        guard let moves = PuzzleWalk.walk(puzzle, from: carrier.startRule, steps: steps, random: &random),
              let reached = PuzzleReplay.replayed(puzzle, moves: moves, from: carrier.startRule) else {
            return .failure(reject("walk"))
        }
        return .success(reached)
    }

    /// The "sf-key" level: the draft with `locked`, `start`, its target and budget 40; "invalidLevel" when the level
    /// refuses it (a start that already grows the target).
    ///
    /// Deterministic. Cost: one level validation.
    static func keyLevel(_ draft: SnowflakeFoundryDraft, locked: [Int],
                         start: SnowflakeFoundryRule) -> Result<SnowflakeFoundryLevel, CurriculumRejection> {
        guard let level = level(draft, id: Manifest.keyID, dials: start.dials, locked: locked,
                                target: draft.target) else { return .failure(reject("invalidLevel")) }
        return .success(level)
    }

    /// The level of a draft with budget 40, or nil when refused. Cost: one level validation.
    private static func level(_ draft: SnowflakeFoundryDraft, id: String, dials: [Int], locked: [Int],
                              target: [HexCell]) -> SnowflakeFoundryLevel? {
        var seedQ: [Int] = []
        var seedR: [Int] = []
        for cell in draft.seeds {
            seedQ.append(cell.q)
            seedR.append(cell.r)
        }
        var targetQ: [Int] = []
        var targetR: [Int] = []
        for cell in target {
            targetQ.append(cell.q)
            targetR.append(cell.r)
        }
        do {
            return try SnowflakeFoundryLevel(id: id, mould: draft.bounds, seedQ: seedQ, seedR: seedR,
                                             ticks: draft.ticks, dials: dials, locked: locked, targetQ: targetQ,
                                             targetR: targetR, budget: Manifest.keyBudget)
        } catch {
            return nil
        }
    }

    /// The stages after the "sf-key" level: the number of free dials where start and `target` differ outside the
    /// shape's moves ("outOfBand"), ``accept(_:target:moves:slack:)``, an idea not yet introduced in band `band`
    /// ("untaught"), the key or fingerprint in `seen` ("duplicate"); the witness when every stage passes.
    ///
    /// Range: `level` with id "sf-key" and budget 40. Deterministic. Cost: one acceptance, one growth and one key.
    static func finish(_ level: SnowflakeFoundryLevel, target: SnowflakeFoundryRule,
                       shape: SnowflakeFoundryBandShape, band: Int,
                       seen: Set<String>) -> Result<SnowflakeFoundryWitness, CurriculumRejection> {
        var distance: Int = 0
        for dial in level.freeDials where dial >= target.dials.count || level.dials[dial] != target.dials[dial] {
            distance += 1
        }
        guard shape.moves.contains(distance) else { return .failure(reject("outOfBand")) }
        let witness: SnowflakeFoundryWitness
        switch accept(level, target: target, moves: shape.moves, slack: shape.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let taught: Bool = CurriculumIdeas.isTaught(
            ideas(level, witness: witness), band: band,
            introduction: { (idea: SnowflakeFoundryIdea) -> Int in Self.introduction(of: idea) })
        guard taught else { return .failure(reject("untaught")) }
        let keys: (key: String, fingerprint: String) = seenKeys(of: level)
        if seen.contains(keys.key) || seen.contains(keys.fingerprint) { return .failure(reject("duplicate")) }
        return .success(witness)
    }

    /// One attempt for band `band` in the order of the file header: the accepted candidate (order the move count,
    /// fingerprint the "sf-key" level's, key the geometry key, slot and attempt 0) or the first rejection.
    ///
    /// Deterministic: draws only from `random`. Cost: one draft, one counter of at most 729 growths and one
    /// ``finish(_:target:shape:band:seen:)``.
    static func candidate(_ shape: SnowflakeFoundryBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let drafted: SnowflakeFoundryDraft
        switch draft(shape, random: &random) {
        case .success(let found): drafted = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(drafted, shape: shape) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let start: SnowflakeFoundryRule
        switch started(drafted, locked: fixed.locked, shape: shape, random: &random) {
        case .success(let found): start = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: SnowflakeFoundryLevel
        switch keyLevel(drafted, locked: fixed.locked, start: start) {
        case .success(let found): level = found
        case .failure(let rejection): return .failure(rejection)
        }
        let witness: SnowflakeFoundryWitness
        let target: SnowflakeFoundryRule = SnowflakeFoundryRule(dials: drafted.hidden)
        switch finish(level, target: target, shape: shape, band: band, seen: seen) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let accepted: Accepted = Accepted(level: level, slack: shape.slack, witness: witness,
                                          ideas: ideas(level, witness: witness), repairs: fixed.rounds, slot: 0,
                                          attempt: 0)
        let keys: (key: String, fingerprint: String) = seenKeys(of: level)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: keys.fingerprint,
                                            key: keys.key))
    }

    /// The band index 0 … 4 that introduces `idea`: lock and freeze 0, twin and thaw 1, facet and crowd 2, long and
    /// trio 3, wide and hexad 4. Cost: O(1). Deterministic.
    static func introduction(of idea: SnowflakeFoundryIdea) -> Int {
        switch idea {
        case .lock, .freeze: return 0
        case .twin, .thaw: return 1
        case .facet, .crowd: return 2
        case .long, .trio: return 3
        case .wide, .hexad: return 4
        }
    }
}

// MARK: - Keys

extension SnowflakeFoundryCompiler {
    /// The twelve key images of `level`, one per `HexSymmetry.all` in order. Each image stands at its canonical
    /// translation: of the translations that keep every bound within 1 … 6, the one with the lexicographically least
    /// bounds (the bounds fix the translation). Two levels are lattice copies exactly when their image sets are equal.
    ///
    /// Range: any checked level. Deterministic. Cost: 12 · (169 translations + cells log cells).
    static func keyImages(_ level: SnowflakeFoundryLevel) -> [SnowflakeFoundryKeyImage] {
        let seeds: [HexCell] = level.seeds
        let target: [HexCell] = level.target
        var locked: [[Int]] = []
        for dial in level.locked { locked.append([dial, level.dials[dial]]) }
        var images: [SnowflakeFoundryKeyImage] = []
        images.reserveCapacity(HexSymmetry.all.count)
        for symmetry in HexSymmetry.all {
            let turned: [Int] = imageBounds(level.mould, under: symmetry)
            let place: (bounds: [Int], shift: HexCell) = canonicalPlace(turned)
            images.append(SnowflakeFoundryKeyImage(
                bounds: place.bounds, seeds: imageCells(seeds, under: symmetry, shift: place.shift),
                ticks: level.ticks, target: imageCells(target, under: symmetry, shift: place.shift), locked: locked))
        }
        return images
    }

    /// The bounds of the image of a mould: the bound of facet i moves to the facet whose normal is the image of normal
    /// i (`HexSymmetry.formImage`). Cost: O(36). Deterministic.
    private static func imageBounds(_ bounds: [Int], under symmetry: HexSymmetry) -> [Int] {
        let normals: [(a: Int, b: Int)] = SnowflakeFoundryMould.normals
        var result: [Int] = bounds
        for index in 0..<normals.count {
            let image: (a: Int, b: Int) = symmetry.formImage(a: normals[index].a, b: normals[index].b)
            for place in 0..<normals.count where normals[place] == image { result[place] = bounds[index] }
        }
        return result
    }

    /// The least bounds of `bounds` translated by (tq, tr), each −6 … 6, with every bound within 1 … 6, and that
    /// translation; the bounds themselves are one of them. Cost: O(169 · 6). Deterministic.
    private static func canonicalPlace(_ bounds: [Int]) -> (bounds: [Int], shift: HexCell) {
        let normals: [(a: Int, b: Int)] = SnowflakeFoundryMould.normals
        let reach: Int = SnowflakeFoundryLevel.maxBound
        var best: (bounds: [Int], shift: HexCell) = (bounds: bounds, shift: HexCell.origin)
        for tq in -reach...reach {
            for tr in -reach...reach {
                var moved: [Int] = []
                for index in 0..<normals.count {
                    let bound: Int = bounds[index] + normals[index].a * tq + normals[index].b * tr
                    guard bound >= 1, bound <= reach else { break }
                    moved.append(bound)
                }
                guard moved.count == normals.count, moved.lexicographicallyPrecedes(best.bounds) else { continue }
                best = (bounds: moved, shift: HexCell(q: tq, r: tr))
            }
        }
        return best
    }

    /// The images of `cells` under `symmetry`, then moved by `shift`, row-major. Cost: O(cells log cells).
    private static func imageCells(_ cells: [HexCell], under symmetry: HexSymmetry, shift: HexCell) -> [HexCell] {
        var images: [HexCell] = []
        images.reserveCapacity(cells.count)
        for cell in cells {
            let turned: HexCell = symmetry.apply(cell)
            images.append(HexCell(q: turned.q + shift.q, r: turned.r + shift.r))
        }
        return images.sorted()
    }

    /// The two strings a level adds to the seen set: its geometry key and the fingerprint of its "sf-key" form (id
    /// "sf-key", budget 40). Cost: one geometry key, one level validation and one fingerprint. Deterministic.
    static func seenKeys(of level: SnowflakeFoundryLevel) -> (key: String, fingerprint: String) {
        // Another id and budget never make a checked level invalid, so the fallback is never taken.
        let keyed: SnowflakeFoundryLevel = rebuilt(level, id: Manifest.keyID, budget: Manifest.keyBudget) ?? level
        return (key: geometryKey(level), fingerprint: keyed.fingerprint)
    }
}

// MARK: - Entries

extension SnowflakeFoundryCompiler {
    /// Checks authored recipe `index` (i = 2 · band + position): one ``candidate(_:band:random:seen:)`` of its band at
    /// the seed derive(derive(S, 1000 + i), search); the recipe's idea must be used and, at position 0, the idea of the
    /// band's position-1 recipe must not. Records key and fingerprint in `seen`; returns the accepted level with slot =
    /// position and attempt = search.
    ///
    /// Deterministic. Cost: one attempt.
    /// - Throws: `recipe(index:reason:)` with the candidate's rejection reason, "idea", or "band" for a band outside
    ///   the manifest (never for a checked manifest).
    @discardableResult
    static func checkAuthored(_ recipe: SnowflakeFoundryRecipe, index: Int,
                              manifest: SnowflakeFoundryCurriculumManifest,
                              seen: inout Set<String>) throws(SnowflakeFoundryCurriculumError) -> Accepted {
        guard recipe.band >= 0, recipe.band < manifest.shapes.count, index >= 0, recipe.search >= 0 else {
            throw .recipe(index: index, reason: "band")
        }
        let base: UInt64 = SeedDerivation.derive(manifest.seed, index: authoredSeedBase + UInt64(index))
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(base, index: UInt64(recipe.search)))
        let found: CurriculumCandidate<Accepted>
        switch candidate(manifest.shapes[recipe.band], band: recipe.band, random: &random, seen: seen) {
        case .success(let accepted): found = accepted
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard found.value.ideas.contains(recipe.idea) else { throw .recipe(index: index, reason: "idea") }
        let second: Int = recipe.band * Manifest.authoredPerBand + 1
        if recipe.position == 0, second < manifest.authored.count,
           found.value.ideas.contains(manifest.authored[second].idea) {
            throw .recipe(index: index, reason: "idea")
        }
        seen.insert(found.key)
        seen.insert(found.fingerprint)
        return found.value.placed(slot: recipe.position, attempt: recipe.search)
    }

    /// The catalog entry of authored recipe `index` (0 … 9) at its search index, given the band's `seen` set (which is
    /// not changed); it stands at catalog index 20 · band + position. Deterministic. Cost: one attempt.
    /// - Throws: as ``checkAuthored(_:index:manifest:seen:)``; `recipe(index:reason: "band")` for an index outside the
    ///   manifest's recipes.
    static func authoredEntry(_ manifest: SnowflakeFoundryCurriculumManifest, index: Int, seen: Set<String>)
        throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculumEntry {
        guard index >= 0, index < manifest.authored.count else { throw .recipe(index: index, reason: "band") }
        let recipe: SnowflakeFoundryRecipe = manifest.authored[index]
        var known: Set<String> = seen
        let accepted: Accepted = try checkAuthored(recipe, index: index, manifest: manifest, seen: &known)
        return try entry(manifest, index: recipe.band * Manifest.perBand + recipe.position, accepted: accepted,
                         recipe: recipe)
    }

    /// The entry of `accepted` at catalog index `index`, with the idea and note of `recipe` (nil for a generated
    /// level). Deterministic. Cost: one variety plan and one level validation.
    /// - Throws: `manifest("variety")` for an index outside the plan; `recipe(index:reason:)` with "invalidLevel" or
    ///   "noContrast" (never for an accepted level).
    static func entry(_ manifest: SnowflakeFoundryCurriculumManifest, index: Int, accepted: Accepted,
                      recipe: SnowflakeFoundryRecipe?) throws(SnowflakeFoundryCurriculumError)
        -> SnowflakeFoundryCurriculumEntry {
        try entry(index: index, accepted: accepted, recipe: recipe, plan: varieties(manifest))
    }

    /// ``entry(_:index:accepted:recipe:)`` with the variety plan of the whole catalog given.
    private static func entry(index: Int, accepted: Accepted, recipe: SnowflakeFoundryRecipe?,
                              plan: [LevelVariety]) throws(SnowflakeFoundryCurriculumError)
        -> SnowflakeFoundryCurriculumEntry {
        guard index >= 0, index < plan.count else { throw .manifest("variety") }
        let witness: SnowflakeFoundryWitness = accepted.witness
        let id: String = CurriculumText.levelID(prefix: SnowflakeFoundryCurriculum.idPrefix, index: index)
        guard let level = rebuilt(accepted.level, id: id, budget: witness.moveCount + accepted.slack) else {
            throw .recipe(index: index, reason: "invalidLevel")
        }
        guard let contrast = witness.contrast else { throw .recipe(index: index, reason: "noContrast") }
        let world: Int = SnowflakeFoundryCurriculum.world(of: index)
        return SnowflakeFoundryCurriculumEntry(
            index: index, band: index / Manifest.perBand, world: world, tier: world, slot: accepted.slot,
            attempt: accepted.attempt, authored: recipe != nil, idea: recipe?.idea, note: recipe?.note, level: level,
            target: witness.target, moves: witness.moves, ideas: accepted.ideas, contrast: contrast,
            repairs: accepted.repairs, solutionCount: witness.solutionCount, work: witness.work,
            palette: plan[index].paletteID, variety: plan[index].values)
    }

    /// `level` with another id and budget, every other field and the flag kept; nil when refused (a bad id or budget).
    /// Deterministic. Cost: one level validation.
    static func rebuilt(_ level: SnowflakeFoundryLevel, id: String, budget: Int) -> SnowflakeFoundryLevel? {
        do {
            return try SnowflakeFoundryLevel(
                version: level.version, id: id, mould: level.mould, seedQ: level.seedQ, seedR: level.seedR,
                ticks: level.ticks, dials: level.dials, locked: level.locked, targetQ: level.targetQ,
                targetR: level.targetR, budget: budget, certifiedImpossible: level.certifiedImpossible)
        } catch {
            return nil
        }
    }

    /// `entry` moved to catalog index `index` of its band: id, world, tier, palette and variety of `index`, every other
    /// field kept. Deterministic. Cost: one variety plan and one level validation.
    /// - Throws: `shape(band:reason: "position")` for an index outside the entry's band; `manifest("variety")` for one
    ///   outside the plan; `recipe(index:reason: "invalidLevel")` for a refused level (never for a compiled entry).
    static func placed(_ entry: SnowflakeFoundryCurriculumEntry, manifest: SnowflakeFoundryCurriculumManifest,
                       index: Int) throws(SnowflakeFoundryCurriculumError) -> SnowflakeFoundryCurriculumEntry {
        guard index >= 0, index / Manifest.perBand == entry.band else {
            throw .shape(band: entry.band, reason: "position")
        }
        let plan: [LevelVariety] = varieties(manifest)
        guard index < plan.count else { throw .manifest("variety") }
        let id: String = CurriculumText.levelID(prefix: SnowflakeFoundryCurriculum.idPrefix, index: index)
        guard let level = rebuilt(entry.level, id: id, budget: entry.level.budget) else {
            throw .recipe(index: index, reason: "invalidLevel")
        }
        let world: Int = SnowflakeFoundryCurriculum.world(of: index)
        return SnowflakeFoundryCurriculumEntry(
            index: index, band: entry.band, world: world, tier: world, slot: entry.slot, attempt: entry.attempt,
            authored: entry.authored, idea: entry.idea, note: entry.note, level: level, target: entry.target,
            moves: entry.moves, ideas: entry.ideas, contrast: entry.contrast, repairs: entry.repairs,
            solutionCount: entry.solutionCount, work: entry.work, palette: plan[index].paletteID,
            variety: plan[index].values)
    }

    /// The variety plan of the catalog: 20 levels per band from the manifest's seed. Cost: O(100). Deterministic.
    static func varieties(_ manifest: SnowflakeFoundryCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }

    /// The variety specification: scope "r03-g24", palettes hoarfrost, glacier, aurora-ice, dawn-rime and polar-night;
    /// dendriteGlow 0.8 … 1.2, facetSheen 0.85 … 1.15, growthPace 0.9 … 1.1.
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(
                scope: "r03-g24", palettes: ["hoarfrost", "glacier", "aurora-ice", "dawn-rime", "polar-night"],
                ranges: [VarietyRange(name: "dendriteGlow", lower: 0.8, upper: 1.2),
                         VarietyRange(name: "facetSheen", lower: 0.85, upper: 1.15),
                         VarietyRange(name: "growthPace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`. Cost: O(1).
    private static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
