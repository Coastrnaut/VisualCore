// BesselFountainCompiler — feature R03-G07-03 T-R03G0703-011 (agent B) (FR-R03G0703-001 … 009, 011, 012;
// SC-R03G0703-001 … 003, 005 … 007; clarifications 2 … 4 and second-pass clarifications 1, 2, 5; research D2, D3,
// D4, D8; plan analysis amendment A2; contract specs/r03-g07-03-procedural-level-compiler-and-autho/contracts/
// curriculum.md). The compiler of the Bessel Fountain curriculum: the exact level of a recipe, the constructive seeded
// generator of a band shape, the uniqueness repair, the acceptance checks, the geometry key, the ideas a level uses
// and the deterministic compilation of a manifest (or one band of it) through the shared `CurriculumBandAssembly`.
// Modelled on Gradient Locksmith's compiler (R03-G06-03).
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order. (1) The ring count R (one of
// the shape's), the slot count, the fixed count (adjustable = slots − fixed must lie in the shape's adjustable range
// and be at least 1, else nil), the full count (min(draw, adjustable), inside the shape's full range, else nil) and
// the limit L; then a full Fisher–Yates (`SeededRandom.partialShuffle`) of the kinds (full, then amplitude, then
// fixed, by count) over the slots. (2) A full Fisher–Yates of the mode pool 1 … 5; slot by slot, a fixed slot draws
// one mode in 1 … 5, an adjustable slot takes the next modes of the pool without reuse (a full slot draws its count
// from the shape's mode range, an amplitude slot takes 1; a short pool gives nil), sorted; then the slot's target term:
// a mode drawn from its list and a level in −L … L, a level 0 of a full or fixed slot replaced by +1 or −1 (a draw of
// 0 … 1: 0 gives +1). The adjustable lists are thus pairwise disjoint and every full and fixed target level nonzero
// (no profile twin, spec clarification 2). No adjustable slot at a level other than 0: nil. (3) Pump: with
// free = Σ L over the adjustable slots + Σ |level| of the fixed slots and used = the target's Σ |level| over every
// slot, a shape that does not bind takes free; a binding one (bands 4–5) draws in max(1, used) … free − 1 (empty:
// nil). Outside 1 … 12: nil. (4) Crowns: the count, then a partial Fisher–Yates of that many rings among the rings
// 0 … R − 1 whose target height h is not 0 (and positive when the shape does not bind), sorted; each window
// h − w … h + w with w = 32 · a draw from the shape's half-width range, clipped to ±12,288. Too few rings: nil.
// (5) Lids: the count; each a first ring in 0 … R − 1, a length drawn in 0 … 2 more rings (clipped at R − 1) and a
// ceiling the target's highest height over the span + 32 · a draw in 2 … 8, clipped to 12,288; a lid equal to an
// earlier one gives nil; sorted by (first, last). (6) Start: at most 64 draws; each moves every adjustable slot in
// slot order from its target term by a mode offset drawn in −⌊|modes| / 2⌋ … ⌊|modes| / 2⌋ over its list (no draw for
// an amplitude slot) and a level drawn in −L … L; a draw over the pump, equal to the target, refused by the level
// initializer (one that already rises) or whose `BesselFountainSolver.stepCount` to the target lies outside the shape's
// moves is skipped; the first other draw is the start. None: nil. Slack is the shape's; idea and note nil.
//
// Repair (research D3, second-pass clarification 1): while the solver reports more than one raising setting (at most
// `maxRepairs` rounds), the first solution of the certificate (odometer order) other than the target's domain-index
// vector, mapped to terms with `BesselFountainBasin.domain`, is the competitor; `repair(_:competitor:shape:)` sets a
// crown at the first ring 0 … R − 1 where the two `DrumModes.profile`s differ, window h_t ± min(32 · the shape's
// largest half-width step, |h_c − h_t| − 1) clipped to ±12,288, replacing the crown on that ring or added (sorted by
// ring) while the crowns stay below the shape's maximum. No differing ring, the maximum reached or the round limit
// reached: `ambiguous`; no certificate: `uncertified`.
//
// Acceptance order (contract §Compiler): the target is a board of the level that the judgement raises ("targetFails");
// `BesselFountainSolver.solve` with the 2,000,000 work budget gives "trivial", "unsolvable" or "undecided" unless
// solved (a thrown `FountainSolverError` is "invalidLevel", analysis A2); no certificate → "uncertified"; a raising
// count other than 1 → "ambiguous"; a witness target other than the given target → "targetFails"; steps outside the
// range → "outOfBand"; steps + slack above 60 → "overBudget"; no contrast → "noContrast"; `BesselFountainReplay.verify`
// on the level rebuilt with budget min(60, steps + slack) false → "unverified" (all after the solve through the shared
// `CurriculumAcceptance.verdict`). The candidate step adds "noCandidate" (a generate nil), "invalidLevel" (a refused
// level), "ambiguous" and "uncertified" from the repair, then "untaught" (an idea introduced after the band) and
// "duplicate" (the fingerprint or the geometry key already in the filler's seen set; analysis A2). The level refuses a
// start that already rises, so "trivial" cannot follow; since the target is judged first, "unsolvable" cannot follow; a
// unique level always has a contrast (a level step from the one raising setting is always accepted and reaches a
// setting that does not rise); all three stay as fail-closed keys.
//
// Geometry key (spec clarification 4): `CanonicalJSON.fingerprint` of {rings, limit, pump, slots: [{kind, modes,
// mode, level}] sorted by (kind raw name, modes, mode, level), crowns, lids}; id, budget, hold, schema and
// `certifiedImpossible` are left out, so two levels that list the same slots in another order share it.
//
// Ideas (spec "Ideas", contract): `oneCrown` always; `lower` a witness level step of direction −1; `twoSlots` at least
// 2 adjustable slots; `lid` at least one lid; `modeDial` a full slot; `fixedSlot` a fixed slot; `pumpBinds` a pump
// below Σ L over the adjustable slots + Σ |level| of the fixed slots; `trough` a crown whose high is below 0;
// `wideBasin` 16 rings or 4 slots; never `practice`. Introduced (band indices 0 … 4 = spec bands 1 … 5): band 0
// `oneCrown`, `lower`; band 1 `twoSlots`, `lid`; band 2 `modeDial`, `fixedSlot`; band 3 `pumpBinds`, `trough`; band 4
// `wideBasin`, `practice`.
//
// Compilation (clarifications 3, 4; research D1, D4, D8): per band `CurriculumBandAssembly.assemble` with the 2
// authored recipes first in written order (checked at budget 60 with steps 1 … 60 and their own slack, then the idea
// and duplicate checks; refused with `recipe(index:reason:)`), then the 18 generated levels of the shared filler
// (level seed derive(seed, i) for global index i, attempt k seeded with derive(levelSeed, k); sorted by (steps,
// fingerprint of the "bf-key" level at budget 60)); ids bf-001 … bf-100 from the global index
// (`CurriculumText.levelID`); final budget min(60, steps + slack); variety from `LevelVarietyPlanner.planCurriculum`
// over all levels of the manifest, so `compileBand` depends only on the manifest and the band index and `compile`
// equals the concatenation of its bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Bessel Fountain level compiler (see the file header for the rules). Pure and deterministic.
public enum BesselFountainCompiler {
    /// The solver work budget per solve: 2,000,000 visited search nodes (`BesselFountainSolver.defaultBudget`; every
    /// level of the band table holds at most 1,372 settings).
    public static let workBudget: Int = 2_000_000

    /// The most repair rounds per candidate: 17, the most crowns a level holds (R + 1 for R = 16).
    static let maxRepairs: Int = 17
    /// The id of the solve and key levels.
    static let keyID: String = "bf-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "bf"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 60
    /// The draws for a start whose step count lies in the shape's moves.
    static let startTries: Int = 64
    /// The height unit of crown half-widths and lid gaps: 32.
    static let heightStep: Int = 32
    /// The range of a lid's gap above the target, in height steps: 2 … 8 (64 … 256).
    static let lidGap: ClosedRange<Int> = 2...8
    /// The most rings a lid spans beyond its first: 2 (spans of 1 … 3 rings).
    static let lidSpan: Int = 2

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: slot s of kind `kinds[s]` with `modes[s]` and start
    /// `start[s]`; the rings, limit, pump, crowns and lids as given. The target is not read
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation (with one judgement
    /// of the start).
    /// - Throws: ``BesselFountainError/slots(_:)`` with the slot count when the kinds are not 1 … 4, or with the
    ///   length of the first of modes and start whose count differs from the kinds'; else the first
    ///   ``BesselFountainError`` of the level initializer.
    public static func level(from recipe: FountainRecipe, id: String,
                             budget: Int) throws(BesselFountainError) -> BesselFountainLevel {
        let count: Int = recipe.kinds.count
        guard BesselFountainLevel.slotRange.contains(count) else { throw .slots(count) }
        guard recipe.modes.count == count else { throw .slots(recipe.modes.count) }
        guard recipe.start.count == count else { throw .slots(recipe.start.count) }
        var slots: [FountainSlot] = []
        slots.reserveCapacity(count)
        for index in 0..<count {
            slots.append(FountainSlot(kind: recipe.kinds[index], modes: recipe.modes[index],
                                      mode: recipe.start[index].mode, level: recipe.start[index].level))
        }
        return try BesselFountainLevel(id: id, rings: recipe.rings, limit: recipe.limit, pump: recipe.pump,
                                       slots: slots, crowns: recipe.crowns, lids: recipe.lids, budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2; see the file header), drawing only from `random` in a fixed order;
    /// nil when no candidate fits (a shape outside the level ranges, an adjustable or full count outside the shape, a
    /// short mode pool, no adjustable target level other than 0, a pump outside its rule or 1 … 12, too few crown
    /// rings, a repeated lid or no start within the shape's moves after 64 draws). A shape outside the level ranges
    /// returns nil before any draw.
    ///
    /// `band` (0 … 4) names the band the recipe is drawn for; the rules read it only through `shape.binds` (the pump
    /// rule, and crowns at positive target heights when the pump does not bind), as the contract states. Every crown
    /// window holds the target height and every lid sits above the target, so the judgement raises the target, and
    /// the target and start are boards of the level (``accept(_:target:moves:slack:)`` checks both again).
    /// Deterministic: the same shape and generator state give the same recipe and leave the same state. Cost:
    /// O(slots · 5 + R · (slots + crowns) + lids · 3) integer steps plus at most 64 level validations and step counts.
    public static func generate(_ shape: FountainBandShape, band _: Int,
                                random: inout SeededRandom) -> FountainRecipe? {
        guard fits(shape) else { return nil }
        // (1) Ring count, slot kinds and limit.
        let rings: Int = shape.rings[random.int(0...(shape.rings.count - 1))]
        let slotCount: Int = random.int(shape.slots)
        let fixedCount: Int = random.int(shape.fixed)
        let adjustable: Int = slotCount - fixedCount
        guard adjustable >= 1, shape.adjustable.contains(adjustable) else { return nil }
        let fullCount: Int = min(random.int(shape.full), adjustable)
        guard shape.full.contains(fullCount) else { return nil }
        let limit: Int = random.int(shape.limit)
        var pool: [SlotKind] = Array(repeating: .full, count: fullCount)
        pool.append(contentsOf: Array(repeating: SlotKind.amplitude, count: adjustable - fullCount))
        pool.append(contentsOf: Array(repeating: SlotKind.fixed, count: fixedCount))
        let kinds: [SlotKind] = random.partialShuffle(pool, count: pool.count)
        // (2) Modes and the hidden target.
        var modePool: [Int] = random.partialShuffle(Array(DrumModes.modeRange), count: DrumModes.modeRange.count)
        var modes: [[Int]] = []
        var target: [DrumTerm] = []
        for kind in kinds {
            let list: [Int]
            if kind == .fixed {
                list = [random.int(DrumModes.modeRange)]
            } else {
                let count: Int = kind == .full ? random.int(shape.modes) : 1
                guard count >= 1, modePool.count >= count else { return nil }
                list = Array(modePool.prefix(count)).sorted()
                modePool.removeFirst(count)
            }
            modes.append(list)
            let mode: Int = list[random.int(0...(list.count - 1))]
            var level: Int = random.int((-limit)...limit)
            if kind != .amplitude && level == 0 { level = random.int(0...1) == 0 ? 1 : -1 }
            target.append(DrumTerm(mode: mode, level: level))
        }
        var free: Int = 0
        var used: Int = 0
        var raised: Bool = false
        for index in 0..<kinds.count {
            used += abs(target[index].level)
            if kinds[index] == .fixed {
                free += abs(target[index].level)
            } else {
                free += limit
                if target[index].level != 0 { raised = true }
            }
        }
        guard raised else { return nil }
        // (3) Pump.
        let pump: Int
        if shape.binds {
            let lowest: Int = max(1, used)
            guard free - 1 >= lowest else { return nil }
            pump = random.int(lowest...(free - 1))
        } else {
            pump = free
        }
        guard BesselFountainLevel.pumpRange.contains(pump) else { return nil }
        // (4) Crowns.
        guard let heights = DrumModes.profile(rings: rings, terms: target) else { return nil }
        var places: [Int] = []
        for ring in 0..<rings where heights[ring] != 0 && (shape.binds || heights[ring] > 0) { places.append(ring) }
        let crownCount: Int = random.int(shape.crowns)
        guard crownCount >= 1, places.count >= crownCount else { return nil }
        let chosen: [Int] = random.partialShuffle(places, count: crownCount).sorted()
        var crowns: [FountainCrown] = []
        for ring in chosen {
            let half: Int = heightStep * random.int(shape.halfWidth)
            crowns.append(window(ring: ring, centre: heights[ring], half: half))
        }
        // (5) Lids.
        var lids: [FountainLid] = []
        let lidCount: Int = random.int(shape.lids)
        for _ in 0..<lidCount {
            let first: Int = random.int(0...(rings - 1))
            let last: Int = min(first + random.int(0...lidSpan), rings - 1)
            var top: Int = heights[first]
            for ring in first...last { top = max(top, heights[ring]) }
            let ceiling: Int = min(top + heightStep * random.int(lidGap), BesselFountainLevel.heightBound)
            let lid: FountainLid = FountainLid(first: first, last: last, ceiling: ceiling)
            if lids.contains(lid) { return nil }
            lids.append(lid)
        }
        lids.sort(by: lidOrder)
        // (6) Start.
        let draft: FountainRecipe = FountainRecipe(
            rings: rings, limit: limit, pump: pump, kinds: kinds, modes: modes, target: target, start: target,
            crowns: crowns, lids: lids, slack: shape.slack, idea: nil, note: nil)
        guard let start = drawStart(draft, moves: shape.moves, random: &random) else { return nil }
        return replacing(draft, start: start)
    }

    // MARK: Repair

    /// `recipe` with one crown that its target passes and `competitor` misses (research D3; see the file header): at
    /// the first ring 0 … R − 1 where the two `DrumModes.profile`s differ, the window h_t ± min(32 · the shape's
    /// largest half-width step, |h_c − h_t| − 1), clipped to ±12,288, replacing the crown on that ring or added
    /// (sorted by ring) when the crowns are below the shape's maximum (and R + 1). Nil when `competitor` does not
    /// hold one term per slot or equals the target, a profile cannot be formed (a ring count or mode outside the
    /// table), no ring 0 … R − 1 differs, or the crowns are at the maximum and the ring carries none.
    ///
    /// The level is not built here: the candidate step rebuilds it and rejects a refused one as "invalidLevel".
    /// Deterministic (no random source). Cost: O(R · slots).
    public static func repair(_ recipe: FountainRecipe, competitor: [DrumTerm],
                              shape: FountainBandShape) -> FountainRecipe? {
        guard competitor.count == recipe.target.count, competitor != recipe.target else { return nil }
        guard let want = DrumModes.profile(rings: recipe.rings, terms: recipe.target),
              let got = DrumModes.profile(rings: recipe.rings, terms: competitor) else { return nil }
        var place: Int? = nil
        for ring in 0..<recipe.rings where want[ring] != got[ring] {
            place = ring
            break
        }
        guard let ring = place else { return nil }
        let widest: Int = heightStep * max(0, shape.halfWidth.upperBound)
        let half: Int = min(widest, abs(want[ring] - got[ring]) - 1)
        let crown: FountainCrown = window(ring: ring, centre: want[ring], half: half)
        var crowns: [FountainCrown] = recipe.crowns
        if let existing = crowns.firstIndex(where: { (other: FountainCrown) -> Bool in other.ring == ring }) {
            crowns[existing] = crown
        } else {
            guard crowns.count < min(shape.crowns.upperBound, recipe.rings + 1) else { return nil }
            crowns.append(crown)
            crowns.sort { (a: FountainCrown, b: FountainCrown) -> Bool in a.ring < b.ring }
        }
        return replacing(recipe, crowns: crowns)
    }

    /// `recipe` after the repair rounds of the candidate step (research D3): each round builds the "bf-key" level at
    /// budget 60 and solves it; while it is solved with more than one raising setting, the certificate's first
    /// solution other than the target's domain-index vector is the competitor and ``repair(_:competitor:shape:)``
    /// changes one crown. The recipe as it stands when the level is unique, not solved (acceptance reports why) or
    /// its target is not a board; "invalidLevel" for a refused level or solve; "uncertified" for a solve with more
    /// than one raising setting and no certificate; "ambiguous" when no competitor, no repair or no round is left.
    ///
    /// Deterministic. Cost: at most ``maxRepairs`` + 1 level validations and solves within ``workBudget``.
    static func repaired(_ recipe: FountainRecipe,
                         shape: FountainBandShape) -> Result<FountainRecipe, CurriculumRejection> {
        var current: FountainRecipe = recipe
        var rounds: Int = 0
        while true {
            let level: BesselFountainLevel
            do {
                level = try Self.level(from: current, id: keyID, budget: solveBudget)
            } catch {
                return .failure(CurriculumRejection(reason: "invalidLevel"))
            }
            let result: FountainSolverResult
            do {
                result = try BesselFountainSolver.solve(level, start: nil, budget: workBudget)
            } catch {
                return .failure(CurriculumRejection(reason: "invalidLevel"))
            }
            guard case .solved(let witness) = result, witness.raisingSettings > 1 else { return .success(current) }
            guard let certificate = witness.certificate else {
                return .failure(CurriculumRejection(reason: "uncertified"))
            }
            guard let goal = domainVector(level, terms: current.target) else { return .success(current) }
            guard rounds < maxRepairs,
                  let rival = competitor(level, target: current.target, goal: goal, solutions: certificate.solutions),
                  let next = repair(current, competitor: rival, shape: shape) else {
                return .failure(CurriculumRejection(reason: "ambiguous"))
            }
            current = next
            rounds += 1
        }
    }

    /// The domain-index vector of `terms` over the adjustable slots of `level` (slot order); nil when a term is not in
    /// its slot's domain or `terms` does not hold one term per slot.
    static func domainVector(_ level: BesselFountainLevel, terms: [DrumTerm]) -> [Int]? {
        guard terms.count == level.slots.count else { return nil }
        var vector: [Int] = []
        for slot in level.adjustableSlots {
            guard let index = BesselFountainBasin.domain(level, slot: slot).firstIndex(of: terms[slot]) else {
                return nil
            }
            vector.append(index)
        }
        return vector
    }

    /// The first of `solutions` (odometer order) other than `goal`, as terms: `target` with every adjustable slot set
    /// to its domain entry; nil when every solution is `goal` or one holds an index outside its domain.
    static func competitor(_ level: BesselFountainLevel, target: [DrumTerm], goal: [Int],
                           solutions: [[Int]]) -> [DrumTerm]? {
        let adjustable: [Int] = level.adjustableSlots
        for solution in solutions where solution != goal {
            guard solution.count == adjustable.count else { return nil }
            var terms: [DrumTerm] = target
            for position in 0..<adjustable.count {
                let domain: [DrumTerm] = BesselFountainBasin.domain(level, slot: adjustable[position])
                let index: Int = solution[position]
                guard index >= 0, index < domain.count else { return nil }
                terms[adjustable[position]] = domain[index]
            }
            return terms
        }
        return nil
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The checks after the solve are the shared
    /// `CurriculumAcceptance.verdict` with every check (certificate and witness target included) and the rebudgeted
    /// replay as its last one. The idea and duplicate checks need the band and the compilation's history and are made
    /// by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (not a board of the level, or not raised, is "targetFails");
    /// `moves` any range; `slack` any integer. Deterministic. Cost: one judgement, one solve within ``workBudget``
    /// (with its contrast judgements), one level validation and one replay.
    public static func accept(_ level: BesselFountainLevel, target: FountainSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<FountainWitness, CurriculumRejection> {
        let puzzle: BesselFountainPuzzle = BesselFountainPuzzle(level: level)
        guard puzzle.isBoard(target), BesselFountainBasin.judge(level, setting: target).rises else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: FountainSolverResult
        do {
            result = try BesselFountainSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let kind: CurriculumSolveKind
        let found: FountainWitness?
        switch result {
        case .trivial: kind = .trivial; found = nil
        case .unsolvable: kind = .unsolvable; found = nil
        case .undecided: kind = .undecided; found = nil
        case .solved(let solved): kind = .solved; found = solved
        }
        // The verdict reads no field but `kind` unless the kind is `solved`, so the neutral values of an unsolved
        // result are never judged.
        let summary: CurriculumSolveSummary = CurriculumSolveSummary(
            kind: kind, certified: found.map { $0.certificate != nil }, unique: found?.raisingSettings == 1,
            targetMatches: found.map { $0.target == target }, moveCount: found?.stepCount ?? 0,
            hasContrast: found?.contrast != nil)
        let rejection: CurriculumRejection? = CurriculumAcceptance.verdict(
            summary, moves: moves, slack: slack, largestBudget: solveBudget,
            replays: {
                guard let witness = found,
                      let finalLevel = rebudgeted(level, budget: min(solveBudget, witness.stepCount + slack)) else {
                    return false
                }
                return BesselFountainReplay.verify(finalLevel, witness: witness)
            })
        if let rejection { return .failure(rejection) }
        // Unreachable: the verdict accepts only a solved summary, which has a witness; fail closed all the same.
        guard let witness = found else { return .failure(CurriculumRejection(reason: "undecided")) }
        return .success(witness)
    }

    // MARK: Geometry key

    /// The geometry key of `level` (spec clarification 4; see the file header): the `CanonicalJSON.fingerprint` of its
    /// rings, limit, pump, slots sorted by (kind raw name, modes, mode, level), crowns and lids. Levels that differ
    /// only in id, budget, hold, schema or flag, or that list the same slots in another order, share it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: O(slots log slots) plus one encoding and hash of at most 4
    /// slots, 17 crowns and 8 lids.
    public static func geometryKey(_ level: BesselFountainLevel) -> String {
        var slots: [KeySlot] = []
        for slot in level.slots {
            slots.append(KeySlot(kind: slot.kind.rawValue, modes: slot.modes, mode: slot.mode, level: slot.level))
        }
        slots.sort(by: keySlotOrder)
        return CanonicalJSON.fingerprint(KeyBasin(rings: level.rings, limit: level.limit, pump: level.pump,
                                                  slots: slots, crowns: level.crowns, lids: level.lids))
    }

    /// A slot of the geometry key: kind (raw name), modes, mode and level.
    struct KeySlot: Encodable {
        let kind: String
        let modes: [Int]
        let mode: Int
        let level: Int
    }

    /// The basin of the geometry key: rings, limit, pump, sorted slots, crowns and lids.
    struct KeyBasin: Encodable {
        let rings: Int
        let limit: Int
        let pump: Int
        let slots: [KeySlot]
        let crowns: [FountainCrown]
        let lids: [FountainLid]
    }

    /// The order of key slots: kind raw name, then modes (lexicographic), then mode, then level.
    static func keySlotOrder(_ a: KeySlot, _ b: KeySlot) -> Bool {
        if a.kind != b.kind { return a.kind < b.kind }
        if a.modes != b.modes { return a.modes.lexicographicallyPrecedes(b.modes) }
        if a.mode != b.mode { return a.mode < b.mode }
        return a.level < b.level
    }

    // MARK: Ideas

    /// The ideas a level and its witness use (spec "Ideas"; see the file header): `oneCrown` always; `lower`,
    /// `twoSlots`, `lid`, `modeDial`, `fixedSlot`, `pumpBinds`, `trough` and `wideBasin` by their rules; never
    /// `practice`.
    ///
    /// Deterministic. Cost: O(slots + crowns + steps).
    public static func ideas(_ level: BesselFountainLevel, witness: FountainWitness) -> Set<FountainIdea> {
        var result: Set<FountainIdea> = [.oneCrown]
        for move in witness.steps where move.dial == .level && move.direction == -1 { result.insert(.lower) }
        if level.adjustableSlots.count >= 2 { result.insert(.twoSlots) }
        if !level.lids.isEmpty { result.insert(.lid) }
        var free: Int = 0
        for slot in level.slots {
            switch slot.kind {
            case .full:
                result.insert(.modeDial)
                free += level.limit
            case .amplitude:
                free += level.limit
            case .fixed:
                result.insert(.fixedSlot)
                free += abs(slot.level)
            }
        }
        if level.pump < free { result.insert(.pumpBinds) }
        for crown in level.crowns where crown.high < 0 { result.insert(.trough) }
        if level.rings == 16 || level.slots.count == 4 { result.insert(.wideBasin) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `oneCrown`, `lower`; band 1
    /// `twoSlots`, `lid`; band 2 `modeDial`, `fixedSlot`; band 3 `pumpBinds`, `trough`; band 4 `wideBasin`,
    /// `practice`. Deterministic. Cost: O(1).
    static func introduction(of idea: FountainIdea) -> Int {
        switch idea {
        case .oneCrown, .lower: 0
        case .twoSlots, .lid: 1
        case .modeDial, .fixedSlot: 2
        case .pumpBinds, .trough: 3
        case .wideBasin, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier.
    static func isTaught(_ ideas: Set<FountainIdea>, band: Int) -> Bool {
        for idea in ideas where introduction(of: idea) > band { return false }
        return true
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: FountainRecipe
        let witness: FountainWitness
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``FountainCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: FountainCurriculumManifest) throws(FountainCurriculumError)
        -> FountainCurriculum {
        var entries: [FountainCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<manifest.shapes.count {
            let part: (entries: [FountainCurriculumEntry], rejections: [String: Int]) =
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
        return FountainCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (steps,
    /// fingerprint), with global indices, ids, final budgets and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation (at most 64 start validations), up to ``maxRepairs``
    /// + 2 level builds and solves and one acceptance, plus the authored checks, the final builds and one variety
    /// plan of the manifest.
    /// - Throws: ``FountainCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the
    ///   shared filler's shape refusal; ``FountainCurriculumError/manifest(_:)`` ("authored") when the band has fewer
    ///   than 2 authored recipes; ``FountainCurriculumError/recipe(index:reason:)`` for an authored recipe the level
    ///   refuses (its refused field's reason code), that fails acceptance (the rejection key), that uses an idea
    ///   introduced after its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``FountainCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts (the shared filler's refusal, same values).
    public static func compileBand(_ manifest: FountainCurriculumManifest,
                                   band: Int) throws(FountainCurriculumError) -> [FountainCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: FountainCurriculumManifest, band: Int
    ) throws(FountainCurriculumError) -> (entries: [FountainCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: FountainBandShape = manifest.shapes[band]
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: FountainCurriculumManifest.perBand,
            authored: FountainCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: shape.attempts, seed: manifest.seed, as: FountainCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(FountainCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let entries: [FountainCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 60 with steps 1 … 60 and its own slack, then its ideas against `band`,
    /// and records its key and fingerprint.
    static func checkAuthored(_ recipe: FountainRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(FountainCurriculumError) -> Accepted {
        let level: BesselFountainLevel
        do throws(BesselFountainError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: FountainWitness
        switch accept(level, target: FountainSetting(slots: recipe.target), moves: 1...solveBudget,
                      slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return Accepted(recipe: recipe, witness: witness)
    }

    /// One generation attempt for band `band`: generate, build, repair, rebuild, accept, the idea check and the
    /// duplicate check; the candidate (order = steps, fingerprint and key of the "bf-key" level at budget 60) or the
    /// rejection key.
    static func candidate(_ shape: FountainBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, band: band, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let fixed: FountainRecipe
        switch repaired(recipe, shape: shape) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: BesselFountainLevel
        do {
            level = try Self.level(from: fixed, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: FountainWitness
        switch accept(level, target: FountainSetting(slots: fixed.target), moves: shape.moves, slack: fixed.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            return .failure(CurriculumRejection(reason: "untaught"))
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: fixed, witness: witness),
                                            order: witness.stepCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids bf-001 …, final budgets, witness fields and variety.
    private static func finalEntries(_ manifest: FountainCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(FountainCurriculumError) -> [FountainCurriculumEntry] {
        let perBand: Int = FountainCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [FountainCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: FountainRecipe = ordered[position].recipe
            let witness: FountainWitness = ordered[position].witness
            let budget: Int = min(solveBudget, witness.stepCount + recipe.slack)
            let level: BesselFountainLevel
            do throws(BesselFountainError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            entries.append(FountainCurriculumEntry(
                index: index, band: band, level: level, target: witness.target, steps: witness.steps,
                stepCount: witness.stepCount, changedSlots: witness.changedSlots,
                raisingSettings: witness.raisingSettings, contrast: witness.contrast, idea: recipe.idea,
                note: recipe.note, palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D8): scope "r03-g07", palettes spring, lagoon, ember,
    /// moonwell and aurora, glow 0.6 … 1.0, swell 0.85 … 1.15, rippleSpeed 0.8 … 1.2.
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g07", palettes: ["spring", "lagoon", "ember", "moonwell", "aurora"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "swell", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "rippleSpeed", lower: 0.8, upper: 1.2)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Level helpers

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: BesselFountainLevel, budget: Int) -> BesselFountainLevel? {
        try? BesselFountainLevel(id: level.id, rings: level.rings, limit: level.limit, pump: level.pump,
                                 slots: level.slots, crowns: level.crowns, lids: level.lids, budget: budget,
                                 certifiedImpossible: level.certifiedImpossible)
    }

    /// `recipe` with `crowns` in place of its own.
    private static func replacing(_ recipe: FountainRecipe, crowns: [FountainCrown]) -> FountainRecipe {
        FountainRecipe(rings: recipe.rings, limit: recipe.limit, pump: recipe.pump, kinds: recipe.kinds,
                       modes: recipe.modes, target: recipe.target, start: recipe.start, crowns: crowns,
                       lids: recipe.lids, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with `start` in place of its own.
    private static func replacing(_ recipe: FountainRecipe, start: [DrumTerm]) -> FountainRecipe {
        FountainRecipe(rings: recipe.rings, limit: recipe.limit, pump: recipe.pump, kinds: recipe.kinds,
                       modes: recipe.modes, target: recipe.target, start: start, crowns: recipe.crowns,
                       lids: recipe.lids, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The crown over `ring` with the window `centre` ± `half`, clipped to ±12,288.
    static func window(ring: Int, centre: Int, half: Int) -> FountainCrown {
        let bound: Int = BesselFountainLevel.heightBound
        return FountainCrown(ring: ring, low: max(centre - half, -bound), high: min(centre + half, bound))
    }

    /// The order of lids: first, then last.
    static func lidOrder(_ a: FountainLid, _ b: FountainLid) -> Bool {
        a.first != b.first ? a.first < b.first : a.last < b.last
    }

    // MARK: Generation helpers

    /// Whether `shape` can give a checked level at all: rings non-empty and each 8, 12 or 16; slots, adjustable and
    /// limit inside the level ranges with non-negative full and fixed counts; full-slot mode counts within 1 … 5;
    /// crowns at least 1; half-widths at least 1 step; lids within 0 … 8; moves at least 1.
    static func fits(_ shape: FountainBandShape) -> Bool {
        guard !shape.rings.isEmpty else { return false }
        for rings in shape.rings where !DrumModes.ringCounts.contains(rings) { return false }
        return CurriculumText.isWithin(shape.slots, BesselFountainLevel.slotRange)
            && CurriculumText.isWithin(shape.adjustable, BesselFountainLevel.slotRange)
            && shape.full.lowerBound >= 0 && shape.fixed.lowerBound >= 0
            && CurriculumText.isWithin(shape.modes, DrumModes.modeRange)
            && CurriculumText.isWithin(shape.limit, BesselFountainLevel.limitRange)
            && shape.crowns.lowerBound >= 1 && shape.halfWidth.lowerBound >= 1
            && CurriculumText.isWithin(shape.lids, 0...BesselFountainLevel.lidLimit)
            && shape.moves.lowerBound >= 1
    }

    /// Up to 64 start draws (step 6 of the file header): the first draw moved from the target that keeps the pump,
    /// differs from the target, gives a level (does not already rise) and whose step count to the target lies in
    /// `moves`; nil otherwise.
    private static func drawStart(_ draft: FountainRecipe, moves: ClosedRange<Int>,
                                  random: inout SeededRandom) -> [DrumTerm]? {
        let goal: FountainSetting = FountainSetting(slots: draft.target)
        for _ in 0..<startTries {
            var start: [DrumTerm] = draft.target
            var drawn: Int = 0
            for index in 0..<draft.kinds.count {
                if draft.kinds[index] != .fixed {
                    let list: [Int] = draft.modes[index]
                    let position: Int = list.firstIndex(of: draft.target[index].mode) ?? 0
                    var mode: Int = draft.target[index].mode
                    if draft.kinds[index] == .full {
                        let half: Int = list.count / 2
                        let shift: Int = random.int((-half)...half)
                        mode = list[((position + shift) % list.count + list.count) % list.count]
                    }
                    start[index] = DrumTerm(mode: mode, level: random.int((-draft.limit)...draft.limit))
                }
                drawn += abs(start[index].level)
            }
            guard drawn <= draft.pump, start != draft.target else { continue }
            let level: BesselFountainLevel
            do {
                level = try Self.level(from: replacing(draft, start: start), id: keyID, budget: solveBudget)
            } catch {
                continue
            }
            guard let steps = BesselFountainSolver.stepCount(level, from: FountainSetting(slots: start), to: goal),
                  moves.contains(steps) else { continue }
            return start
        }
        return nil
    }
}
