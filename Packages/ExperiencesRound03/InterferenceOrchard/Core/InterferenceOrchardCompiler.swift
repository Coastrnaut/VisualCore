// InterferenceOrchardCompiler — feature R03-G15-03 T-R03G1503-005, 012 and 016 (agent C) (spec clarifications 2 … 5,
// the clarify session Q1 … Q5 of 2026-12-25; research D2 … D5, D8; contract
// specs/r03-g15-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Interference
// Orchard curriculum: the exact level of a recipe, a free cell's intensity through the shared
// `CyclicProfile.weightedSum`, the constructive seeded generator of a band shape from a hidden target, the exact
// screen for a second solving setting, the aimed uniqueness repair, the start draw, the acceptance checks through the
// shared `CurriculumAcceptance.accept`, the geometry key over the 8 rotations and reflections of the grid and every
// translation, the ideas a level uses and the deterministic compilation of a manifest (one band of it, or one
// generated slot of a band) through the shared `CurriculumBandAssembly` and `CurriculumBandFiller.fillOne`. Modelled
// on Surface Sonata's compiler (R03-G14-03); the repair loop, the competitor pick, the start draw, the acceptance
// verdict, the idea gate, the least fingerprint, the band driver and the weighted sum are the shared VisualCore steps,
// never a copy. The spot placement, the threshold draw, the repair rule, the screen and the geometry key are game
// rules and stay here.
//
// Intensity: a free cell (a cell that holds no emitter) has no spot, so the compiler reads its intensity as the field
// does: `CyclicProfile.weightedSum` over ``InterferenceOrchardField/table`` with the powers as weights and the indices
// (k · d + 2 · phase) mod 24, d the `GridPoint.manhattanDistance` from the emitter to the cell (the tests pin equality
// with `InterferenceOrchardField.intensities` on built levels). A cell is scorched above the scorch cap S, lit from
// the light threshold T to S and dark below T. Whether a setting solves the recipe's spots is read through the level
// initializer: the level built at a setting is refused with `startSolved` exactly when `physicalJudge` solves it.
//
// Row order is y ascending, then x ascending, everywhere in this file.
//
// Generation (spec clarification 2 steps 1 … 4; clarify Q2; research D2), every draw from the given `SeededRandom`
// through `int(_:)` in this fixed order: (1) width = `int(sides)`, height = `int(sides)`, P = `int(emitters)`; the
// shape's turnable count m makes emitters 0 ..< m turnable and m ..< P pinned (m below 1 or above P, P outside
// 1 … 4, a side outside 1 … 8 or P above the cell count: "invalidLevel", never for a checked manifest); the emitter
// cells as a Fisher–Yates prefix of the grid's cells in row order (position i swapped with `int(i … cells − 1)`);
// k = `int(waveNumbers)`; (2) per emitter in order its target power `int(1 … 3)` then its target phase `int(0 … 11)`;
// (3) T = the distinct positive free-cell target intensities ascending, `[int(0 … count − 1)]` (none: "dark"), S
// likewise among the distinct free-cell intensities at least T; (4) the first spot from the lit free cells in row
// order, `[int(…)]`; each further spot (up to the shape's spot count) from the remaining free cells, in row order,
// that are lit or, where the shape allows dormant spots, dark, `[int(…)]` (none left: "crowded"); a spot on a lit cell
// is growth and on a dark cell dormant; a scorched cell is never a spot; the spots are then stored in row order. The
// draft has start = target, the shape's slack, no idea and no note.
//
// Screen (research D3): the turnable settings in the solver's entry order (the first turnable emitter's power
// outermost, the last turnable emitter's phase innermost; the value 12 · power + phase ascending, power 0 … 3, phase
// 0 … 11), the pinned emitters at their target, judged on per-emitter intensity tables at the spots
// (tables[i][value][spot] = power · C[(k · d + 2 · phase) mod 24]) plus the pinned sum, the `physicalJudge` rule
// (no spot scorched, every growth spot lit, every dormant spot dark), with an exit at the first failing spot. The
// first solving setting other than the target, or nil.
//
// Repair (spec clarification 2 step 5; clarify Q2): `CurriculumRepair.repaired` with at most 8 rounds. The probe
// requires every turnable target power to be positive ("silent"; a generated draft never has one), the target to
// solve ("targetFails"; a refusal other than `startSolved` is "invalidLevel"), then runs the screen: nil `settled`, a
// setting s `ambiguous(goal: the target's domain indices, solutions: [s's indices])`, domain indices [power, phase]
// per turnable emitter in solver entry order. The repair against the competitor c: while the spots are fewer than the
// shape's most, the first free cell, scanning the free cells in row order from the offset (wrapping), that is not a
// spot, is not scorched at the target, is allowed (a dark cell only where dormant spots are allowed) and has another
// class (lit, dark, scorched) under c than at the target becomes a spot, growth on a lit cell and dormant on a dark
// one, the spots kept in row order; else nil ("ambiguous"). The offset is drawn `int(0 … free cells − 1)` once per
// candidate, after the draft and before the repair loop.
//
// Start (step 6; research D8): after the repair, n = `int(moves)`, then `CurriculumDraw.start` over the turnable
// emitters' target domain indices (sizes [4, 12] per emitter, half widths [the shape's power shift, 6], moves n … n,
// 64 tries); the shared draw takes every index modulo its size, so the distance is the line distance of every wrapped
// power index plus the `RingTurns.distance` of every phase; a draw solves when the level built at it is refused
// (`startSolved`, the level's own `physicalJudge`); nil: "noCandidate". The pinned emitters keep their target.
//
// Acceptance (spec clarification 4): `physicalJudge` solves the target ("targetFails", before any solve);
// `InterferenceOrchardSolver.solve` from the level's start within the 4,000,000 work budget (a thrown
// `OrchardSolverError` is "invalidLevel"); then `CurriculumAcceptance.accept` with kind `solved` and the witness, or
// `trivial`, `unsolvable` or `undecided` without; summary certified, unique, target match, move count, contrast;
// largest budget 60; the replay `InterferenceOrchardReplay.verify` on the level rebuilt with budget moves + slack
// ("unverified" when it is refused). The candidate step adds "turnsMismatch" (moves other than n), "untaught"
// (`CurriculumIdeas.isTaught`) and "duplicate" (the geometry key or the fingerprint of the "io-key" level at budget 60
// already seen). Rejection keys, in the order they can arise: silent, dark, crowded, targetFails, ambiguous,
// noCandidate, invalidLevel, trivial, unsolvable, undecided, uncertified, outOfBand, overBudget, noContrast,
// unverified, turnsMismatch, untaught, duplicate.
//
// Geometry key (clarify Q3; research D4): `CanonicalJSON.leastFingerprint` over 8 texts, one per map (x, y) →
// (±x, ±y) and (±y, ±x) of every emitter and spot cell, each image translated so that the least x and the least y over
// its emitters and spots are 0, of {"emitters": the sorted [pinned 0 or 1, target power, target phase, x, y],
// "spots": the sorted [x, y, growth 0 or 1], "thresholds": [T, S], "wave": k}. Sorting removes the emitter order; the
// grid size, id, budget, slack, start, idea and note are not keyed.
//
// Ideas (spec "Ideas"): `light` always; `wrap` a witness phase turn from 11 by +1 or from 0 by −1 (replayed from the
// level's start); `power` a witness power turn; `pinned` a pinned emitter; `pair` 2 or more turnable emitters;
// `dormant` a dormant spot; `scorch` a contrast judgement listing a scorched spot; `wake` a contrast judgement listing
// a woken spot; `trio` 3 turnable emitters; `crowd` 6 or more spots. Introduced (band indices 0 … 4): `light`, `wrap`;
// `power`, `pinned`; `pair`, `dormant`; `scorch`, `wake`; `trio`, `crowd`.
//
// Compilation (clarifications 3, 5; research D5): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order ("silent" first, then the level, moves 1 … 27, their own slack, the repair loop with
// 0 rounds, so a second solving setting is "ambiguous", then the idea and duplicate checks; refused with
// `recipe(index:reason:)`; never against the band shape), then the 18 generated levels of the shared filler sorted by
// (moves, fingerprint of the "io-key" level). The filler calls the candidate closure for positions in ascending order
// and attempts in ascending order, ending a position at its first accepted attempt, so the closure counts both and
// stamps every accepted candidate with its slot (filler position 2 … 19) and attempt (0-based);
// ``InterferenceOrchardCompiler/compileSlot(_:band:slot:seen:)`` reaches the same slot through the shared
// `CurriculumBandFiller.fillOne`, whose attempt index is the same number. An authored entry's slot is its position 0
// or 1, its attempt 0. Ids io-001 … io-100 (`CurriculumText.levelID`); final budget moves + slack; world
// index / 10 + 1 and tier equal to the world; palette and variety from `LevelVarietyPlanner.planCurriculum` over all
// levels of the manifest (scope "r03-g15"); `compile` joins the bands through `CurriculumBandAssembly.joinBands`,
// which refuses a geometry key repeated across bands. Integers only in the rules; no clock, no system random source,
// no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Interference Orchard level compiler (see the file header for the rules). A namespace without state: every
/// member is pure and deterministic; the costs are given per member.
public enum InterferenceOrchardCompiler {
    typealias Level = InterferenceOrchardLevel
    typealias Field = InterferenceOrchardField

    /// The solver work budget per acceptance solve: 4,000,000 visited search nodes
    /// (`InterferenceOrchardSolver.defaultBudget`). Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds (added spots) per generated candidate: 8.
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The start draws per candidate: 64.
    static let startTries: Int = 64
    /// The largest offset of a phase from its target in a start draw: 6.
    static let phaseHalfWidth: Int = 6
    /// The id of the solve and key levels: "io-key" (``OrchardCurriculumManifest/keyID``).
    static let keyID: String = OrchardCurriculumManifest.keyID
    /// The id prefix of catalog levels.
    static let idPrefix: String = "io"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget;
    /// ``OrchardCurriculumManifest/keyBudget``).
    static let solveBudget: Int = OrchardCurriculumManifest.keyBudget
    /// The move range authored recipes are checked against: 1 … 27.
    static let authoredMoves: ClosedRange<Int> = 1...27
    /// The phases of the phase ring: 12.
    static let phaseCount: Int = InterferenceOrchardLevel.phaseSteps
    /// The powers of the power line: 4 (0 … 3).
    static let powerCount: Int = InterferenceOrchardLevel.powerStops
    /// The steps of the cosine table: 24.
    static let tableSteps: Int = InterferenceOrchardLevel.tableSteps
    /// The values of one turnable emitter in the field's form 12 · power + phase: 48.
    static let domainSize: Int = InterferenceOrchardField.domainSize
    /// The target powers a generated emitter draws: 1 … 3 (a turnable power 0 would be "silent").
    static let targetPowers: ClosedRange<Int> = 1...3
    /// The fewest spots that make a level `crowd`: 6.
    static let crowdSpots: Int = 6

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its grid, wave number, thresholds, emitter cells, pins,
    /// spots and growth flags as given and its start as the powers and phases. The target is not read
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation and one judgement
    /// of the start, O(emitters² + spots · (spots + emitters)).
    /// - Throws: the first ``InterferenceOrchardError`` of the level initializer.
    public static func level(from recipe: OrchardRecipe, id: String,
                             budget: Int) throws(InterferenceOrchardError) -> InterferenceOrchardLevel {
        try build(recipe, setting: recipe.start, id: id, budget: budget)
    }

    /// The level of `recipe` whose start is `setting` (instead of the recipe's start), with `id` and `budget`.
    static func build(_ recipe: OrchardRecipe, setting: OrchardSetting, id: String,
                      budget: Int) throws(InterferenceOrchardError) -> InterferenceOrchardLevel {
        try InterferenceOrchardLevel(id: id, width: recipe.width, height: recipe.height,
                                     emitterCells: recipe.emitterCells, powers: setting.powers,
                                     phases: setting.phases, pinned: recipe.pinned, spotCells: recipe.spotCells,
                                     growth: recipe.growth, waveNumber: recipe.waveNumber,
                                     lightThreshold: recipe.lightThreshold, scorchCap: recipe.scorchCap,
                                     budget: budget)
    }

    /// `recipe` with other spots and/or another start.
    static func copy(_ recipe: OrchardRecipe, spotCells: [[Int]]? = nil, growth: [Bool]? = nil,
                     start: OrchardSetting? = nil) -> OrchardRecipe {
        OrchardRecipe(width: recipe.width, height: recipe.height, waveNumber: recipe.waveNumber,
                      lightThreshold: recipe.lightThreshold, scorchCap: recipe.scorchCap,
                      emitterCells: recipe.emitterCells, pinned: recipe.pinned, target: recipe.target,
                      spotCells: spotCells ?? recipe.spotCells, growth: growth ?? recipe.growth,
                      start: start ?? recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The recipe of a catalog entry: the level's grid, wave number, thresholds, emitters, pins, spots and start, the
    /// entry's target, the slack budget − moves, its idea and note. Its geometry key and "io-key" level are those the
    /// compilation saw.
    static func recipe(of entry: OrchardCurriculumEntry) -> OrchardRecipe {
        let level: InterferenceOrchardLevel = entry.level
        return OrchardRecipe(width: level.width, height: level.height, waveNumber: level.waveNumber,
                             lightThreshold: level.lightThreshold, scorchCap: level.scorchCap,
                             emitterCells: level.emitterCells, pinned: level.pinned, target: entry.target,
                             spotCells: level.spotCells, growth: level.growth, start: level.startSetting,
                             slack: level.budget - entry.moveCount, idea: entry.idea, note: entry.note)
    }

    // MARK: Settings and domain indices

    /// The emitters of `recipe` that are not pinned, ascending (the solver's variables).
    static func turnable(_ recipe: OrchardRecipe) -> [Int] {
        var result: [Int] = []
        for emitter in 0..<recipe.emitterCells.count where !recipe.pinned.contains(emitter) { result.append(emitter) }
        return result
    }

    /// Whether `setting` holds one power and one phase per emitter of `recipe`.
    static func fits(_ recipe: OrchardRecipe, _ setting: OrchardSetting) -> Bool {
        setting.powers.count == recipe.emitterCells.count && setting.phases.count == recipe.emitterCells.count
    }

    /// The domain indices of `setting` in solver entry order: [power, phase] per turnable emitter of `recipe`; nil when
    /// the setting does not fit the recipe.
    static func indices(_ recipe: OrchardRecipe, _ setting: OrchardSetting) -> [Int]? {
        guard fits(recipe, setting) else { return nil }
        var result: [Int] = []
        for emitter in turnable(recipe) {
            result.append(setting.powers[emitter])
            result.append(setting.phases[emitter])
        }
        return result
    }

    /// The target's domain indices (the goal of the repair and the start draw); nil on a count mismatch.
    static func goal(_ recipe: OrchardRecipe) -> [Int]? {
        indices(recipe, recipe.target)
    }

    /// `recipe`'s target with the turnable emitters at domain indices `values` (solver entry order); nil on a count
    /// mismatch or an index outside 0 ..< 4 (power) or 0 ..< 12 (phase).
    static func setting(_ recipe: OrchardRecipe, indices values: [Int]) -> OrchardSetting? {
        let emitters: [Int] = turnable(recipe)
        guard values.count == 2 * emitters.count, fits(recipe, recipe.target) else { return nil }
        var result: OrchardSetting = recipe.target
        for position in 0..<emitters.count {
            let power: Int = values[2 * position]
            let phase: Int = values[2 * position + 1]
            guard power >= 0, power < powerCount, phase >= 0, phase < phaseCount else { return nil }
            result.powers[emitters[position]] = power
            result.phases[emitters[position]] = phase
        }
        return result
    }

    // MARK: Cells and intensities

    /// Every cell of `recipe`'s grid that holds no emitter, in row order (y, then x); [] for a grid side below 1.
    static func freeCells(_ recipe: OrchardRecipe) -> [[Int]] {
        var result: [[Int]] = []
        guard recipe.width >= 1, recipe.height >= 1 else { return result }
        for y in 0..<recipe.height {
            for x in 0..<recipe.width where !recipe.emitterCells.contains([x, y]) { result.append([x, y]) }
        }
        return result
    }

    /// Whether cell `left` precedes cell `right` in row order (y, then x); pairs only.
    static func precedes(_ left: [Int], _ right: [Int]) -> Bool {
        guard left.count == 2, right.count == 2 else { return false }
        return left[1] != right[1] ? left[1] < right[1] : left[0] < right[0]
    }

    /// The table index (k · d + 2 · phase) mod 24 of an emitter at Manhattan distance `distance` with `phase`; nil
    /// when a product or the sum overflows.
    static func tableIndex(wave: Int, distance: Int, phase: Int) -> Int? {
        let delay: (partialValue: Int, overflow: Bool) = wave.multipliedReportingOverflow(by: distance)
        let doubled: (partialValue: Int, overflow: Bool) = phase.multipliedReportingOverflow(by: 2)
        guard !delay.overflow, !doubled.overflow else { return nil }
        let sum: (partialValue: Int, overflow: Bool) = delay.partialValue.addingReportingOverflow(doubled.partialValue)
        return sum.overflow ? nil : RingTurns.wrapped(sum.partialValue, count: tableSteps)
    }

    /// The Manhattan distance (`GridPoint.manhattanDistance`) between two cells; nil when one is not a pair or the
    /// distance overflows.
    static func distance(_ from: [Int], _ to: [Int]) -> Int? {
        guard from.count == 2, to.count == 2 else { return nil }
        return GridPoint(x: from[0], y: from[1], z: 0).manhattanDistance(to: GridPoint(x: to[0], y: to[1], z: 0))
    }

    /// The intensity of `recipe`'s field at `setting` on `cell`: `CyclicProfile.weightedSum(table:
    /// InterferenceOrchardField.table, weights: powers, indices: (k · d + 2 · phase) mod 24 per emitter)` with d the
    /// Manhattan distance from the emitter's cell to `cell` (the field's formula, so equal to
    /// `InterferenceOrchardField.intensities` at every spot of a level of the recipe built at `setting`).
    ///
    /// Range: any recipe, setting and cell; 0 when the setting does not hold one power and one phase per emitter, a
    /// cell is not a pair, or a distance, index or sum overflows. For checked values −192 … 192. Deterministic.
    /// Cost: O(emitters).
    public static func intensity(_ recipe: OrchardRecipe, _ setting: OrchardSetting, at cell: [Int]) -> Int {
        guard fits(recipe, setting) else { return 0 }
        var indices: [Int] = []
        for emitter in 0..<recipe.emitterCells.count {
            guard let travelled = distance(recipe.emitterCells[emitter], cell),
                  let index = tableIndex(wave: recipe.waveNumber, distance: travelled,
                                         phase: setting.phases[emitter]) else { return 0 }
            indices.append(index)
        }
        return CyclicProfile.weightedSum(table: Field.table, weights: setting.powers, indices: indices) ?? 0
    }

    /// The class of `value` under `recipe`'s thresholds: scorched above the scorch cap, lit from the light threshold
    /// to the cap, dark below the threshold.
    static func classify(_ recipe: OrchardRecipe, _ value: Int) -> OrchardSpotState {
        classify(value, threshold: recipe.lightThreshold, cap: recipe.scorchCap)
    }

    /// The class of `value` under the light threshold `threshold` and the scorch cap `cap`.
    static func classify(_ value: Int, threshold: Int, cap: Int) -> OrchardSpotState {
        if value > cap { return .scorched }
        if value >= threshold { return .lit }
        return .dark
    }

    // MARK: Generation

    /// A random draft within `shape` (spec clarify Q2; see the file header), drawing only from `random` in the fixed
    /// order of the contract: the recipe with start = target, the shape's slack, no idea and no note, or the first
    /// rejection ("dark", "crowded"; "invalidLevel" for a shape outside the level ranges; "silent" never, since every
    /// target power is drawn from 1 … 3).
    ///
    /// The pinned emitters are m ..< P, T ≤ S are free-cell target intensities, every spot is unscorched at the
    /// target, growth spots are lit and dormant spots dark there (dormant only where the shape allows), and the spots
    /// are in row order. Range: any shape. Deterministic: the same shape and generator state give the same result and
    /// leave the same state. Cost: O(cells · emitters) for the intensities plus O(spots · cells) for the spot draws.
    public static func generate(_ shape: OrchardBandShape,
                                random: inout SeededRandom) -> Result<OrchardRecipe, CurriculumRejection> {
        // (1) Shape: grid, emitter count and cells, wave number.
        let width: Int = random.int(shape.sides)
        let height: Int = random.int(shape.sides)
        let emitterCount: Int = random.int(shape.emitters)
        let turnableCount: Int = shape.turnable
        let maxSide: Int = InterferenceOrchardLevel.maxSide
        guard width >= 1, width <= maxSide, height >= 1, height <= maxSide, turnableCount >= 1,
              turnableCount <= emitterCount, turnableCount <= InterferenceOrchardLevel.maxTurnable,
              emitterCount <= InterferenceOrchardLevel.maxEmitters, emitterCount <= width * height else {
            return .failure(reject("invalidLevel"))
        }
        var cells: [[Int]] = []
        for y in 0..<height {
            for x in 0..<width { cells.append([x, y]) }
        }
        for index in 0..<emitterCount { cells.swapAt(index, random.int(index...(cells.count - 1))) }
        let emitterCells: [[Int]] = Array(cells[0..<emitterCount])
        let wave: Int = random.int(shape.waveNumbers)
        // (2) Target.
        var powers: [Int] = []
        var phases: [Int] = []
        for _ in 0..<emitterCount {
            powers.append(random.int(targetPowers))
            phases.append(random.int(InterferenceOrchardLevel.phaseRange))
        }
        let target: OrchardSetting = OrchardSetting(powers: powers, phases: phases)
        let pinned: [Int] = Array(turnableCount..<emitterCount)
        let bare: OrchardRecipe = OrchardRecipe(
            width: width, height: height, waveNumber: wave, lightThreshold: 1, scorchCap: 1,
            emitterCells: emitterCells, pinned: pinned, target: target, spotCells: [], growth: [], start: target,
            slack: shape.slack, idea: nil, note: nil)
        // (3) Thresholds from the target's own free-cell intensities.
        let free: [[Int]] = freeCells(bare)
        var values: [Int] = []
        for cell in free { values.append(intensity(bare, target, at: cell)) }
        var positive: [Int] = []
        for value in Set(values) where value > 0 { positive.append(value) }
        positive.sort()
        guard !positive.isEmpty else { return .failure(reject("dark")) }
        let threshold: Int = positive[random.int(0...(positive.count - 1))]
        var above: [Int] = []
        for value in Set(values) where value >= threshold { above.append(value) }
        above.sort()
        let cap: Int = above[random.int(0...(above.count - 1))]
        // (4) Spots: the first lit, then lit or (allowed) dark, never scorched.
        var classes: [OrchardSpotState] = []
        for value in values { classes.append(classify(value, threshold: threshold, cap: cap)) }
        var chosen: [Int] = []
        for draw in 0..<max(1, shape.spots) {
            var eligible: [Int] = []
            for position in 0..<free.count where !chosen.contains(position) {
                let state: OrchardSpotState = classes[position]
                if state == .lit || (draw > 0 && shape.dormant && state == .dark) { eligible.append(position) }
            }
            guard !eligible.isEmpty else { return .failure(reject("crowded")) }
            chosen.append(eligible[random.int(0...(eligible.count - 1))])
        }
        chosen.sort()
        var spotCells: [[Int]] = []
        var growth: [Bool] = []
        for position in chosen {
            spotCells.append(free[position])
            growth.append(classes[position] == .lit)
        }
        return .success(OrchardRecipe(
            width: width, height: height, waveNumber: wave, lightThreshold: threshold, scorchCap: cap,
            emitterCells: emitterCells, pinned: pinned, target: target, spotCells: spotCells, growth: growth,
            start: target, slack: shape.slack, idea: nil, note: nil))
    }

    // MARK: Screen

    /// The first setting other than the target, in the solver's entry order, that solves `recipe`'s spots (research
    /// D3; see the file header), or nil when the target is the only one (or the recipe is malformed: a target that
    /// does not fit, a cell that is not a pair, unequal spot lists, a power outside 0 … 3 or phase outside 0 … 11, or
    /// no or more than 3 turnable emitters).
    ///
    /// Judged exactly as `physicalJudge`: no spot scorched, every growth spot lit, every dormant spot dark; the target
    /// itself is not judged. Range: any recipe. Deterministic (no random source). Cost: 48 · m tables of one value
    /// per spot, then at most 48^m settings (at most 110,592); prefix sums of the pinned and outer turnable emitters
    /// are recomputed only from the lowest changed position, so a setting costs one addition per spot (k per spot when
    /// k positions changed) and the judgement exits at the first failing spot.
    public static func screen(_ recipe: OrchardRecipe) -> OrchardSetting? {
        let emitterCount: Int = recipe.emitterCells.count
        let spotCount: Int = recipe.spotCells.count
        guard fits(recipe, recipe.target), recipe.growth.count == spotCount, spotCount >= 1 else { return nil }
        for emitter in 0..<emitterCount {
            guard InterferenceOrchardLevel.powerRange.contains(recipe.target.powers[emitter]),
                  InterferenceOrchardLevel.phaseRange.contains(recipe.target.phases[emitter]) else { return nil }
        }
        let free: [Int] = turnable(recipe)
        guard !free.isEmpty, free.count <= InterferenceOrchardLevel.maxTurnable else { return nil }
        // The distances from every emitter to every spot.
        var distances: [[Int]] = []
        for emitter in 0..<emitterCount {
            var row: [Int] = []
            for spot in 0..<spotCount {
                guard let travelled = distance(recipe.emitterCells[emitter], recipe.spotCells[spot]) else { return nil }
                row.append(travelled)
            }
            distances.append(row)
        }
        // The pinned sum at the target.
        var base: [Int] = Array(repeating: 0, count: spotCount)
        for emitter in 0..<emitterCount where recipe.pinned.contains(emitter) {
            for spot in 0..<spotCount {
                guard let term = term(recipe, power: recipe.target.powers[emitter],
                                      phase: recipe.target.phases[emitter],
                                      distance: distances[emitter][spot]) else { return nil }
                base[spot] += term
            }
        }
        // One table per turnable emitter: tables[i][value][spot] is that emitter's contribution at the spot at value
        // 12 · power + phase.
        var tables: [[[Int]]] = []
        for emitter in free {
            var rows: [[Int]] = []
            for value in 0..<domainSize {
                var row: [Int] = []
                for spot in 0..<spotCount {
                    guard let term = term(recipe, power: value / phaseCount, phase: value % phaseCount,
                                          distance: distances[emitter][spot]) else { return nil }
                    row.append(term)
                }
                rows.append(row)
            }
            tables.append(rows)
        }
        var center: [Int] = []
        for emitter in free {
            center.append(phaseCount * recipe.target.powers[emitter] + recipe.target.phases[emitter])
        }
        var total: Int = 1
        for _ in free { total *= domainSize }
        // partials[k] = the pinned sum plus the first k turnable emitters at their current values, so a step of the
        // odometer recomputes only the partial sums from the lowest changed position on.
        var values: [Int] = Array(repeating: 0, count: free.count)
        var partials: [[Int]] = Array(repeating: base, count: free.count + 1)
        var changed: Int = 0
        for _ in 0..<total {
            for position in changed..<free.count {
                let row: [Int] = tables[position][values[position]]
                for spot in 0..<spotCount { partials[position + 1][spot] = partials[position][spot] + row[spot] }
            }
            if values != center && solves(partials[free.count], recipe) {
                var found: OrchardSetting = recipe.target
                for position in 0..<free.count {
                    found.powers[free[position]] = values[position] / phaseCount
                    found.phases[free[position]] = values[position] % phaseCount
                }
                return found
            }
            var position: Int = free.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < domainSize { break }
                values[position] = 0
                position -= 1
            }
            changed = max(position, 0)
        }
        return nil
    }

    /// One emitter's contribution power · C[(k · d + 2 · phase) mod 24] (a one-term `CyclicProfile.weightedSum`); nil
    /// on an overflow.
    static func term(_ recipe: OrchardRecipe, power: Int, phase: Int, distance: Int) -> Int? {
        guard let index = tableIndex(wave: recipe.waveNumber, distance: distance, phase: phase) else { return nil }
        return CyclicProfile.weightedSum(table: Field.table, weights: [power], indices: [index])
    }

    /// Whether `intensities` (one per spot) solve `recipe`'s spots: none scorched, every growth spot lit, every dormant
    /// spot dark (the `physicalJudge` rule), stopping at the first failing spot.
    static func solves(_ intensities: [Int], _ recipe: OrchardRecipe) -> Bool {
        for spot in 0..<intensities.count {
            let state: OrchardSpotState = classify(recipe, intensities[spot])
            if state == .scorched { return false }
            if recipe.growth[spot] != (state == .lit) { return false }
        }
        return true
    }

    // MARK: Repair

    /// `recipe` with one spot added so that `competitor` no longer solves it while the target still does (spec
    /// clarification 2 step 5; see the file header): the first free cell, scanning the free cells in row order from
    /// `offset` (wrapped onto them), that is not a spot, is not scorched at the target, is allowed (a dark cell only
    /// when `dormant`) and whose class differs under `competitor`; growth on a lit cell, dormant on a dark one, the
    /// spots kept in row order. Nil when the spots already number `mostSpots` or more, no cell separates, or a setting
    /// does not fit the recipe. Grid, emitters, thresholds, start, target, slack, idea and note are kept.
    ///
    /// Range: any recipe and setting; `mostSpots` any `Int` (at most 12 for a checked shape); `offset` any `Int`.
    /// Deterministic (no random source). Cost: two intensities per free cell, O(cells · emitters), plus O(spots).
    public static func repair(_ recipe: OrchardRecipe, competitor: OrchardSetting, mostSpots: Int,
                              dormant: Bool, offset: Int) -> OrchardRecipe? {
        guard fits(recipe, recipe.target), fits(recipe, competitor), recipe.growth.count == recipe.spotCells.count,
              recipe.spotCells.count < mostSpots else { return nil }
        let free: [[Int]] = freeCells(recipe)
        guard !free.isEmpty else { return nil }
        let first: Int = RingTurns.wrapped(offset, count: free.count)
        for step in 0..<free.count {
            let cell: [Int] = free[(first + step) % free.count]
            guard !recipe.spotCells.contains(cell) else { continue }
            let wanted: OrchardSpotState = classify(recipe, intensity(recipe, recipe.target, at: cell))
            guard wanted == .lit || (wanted == .dark && dormant) else { continue }
            guard classify(recipe, intensity(recipe, competitor, at: cell)) != wanted else { continue }
            var position: Int = recipe.spotCells.count
            for index in 0..<recipe.spotCells.count where precedes(cell, recipe.spotCells[index]) {
                position = index
                break
            }
            var spots: [[Int]] = recipe.spotCells
            var growth: [Bool] = recipe.growth
            spots.insert(cell, at: position)
            growth.insert(wanted == .lit, at: position)
            return copy(recipe, spotCells: spots, growth: growth)
        }
        return nil
    }

    /// A recipe after the repair loop and the number of rounds it took.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: OrchardRecipe
        /// The repair rounds made, 0 … the loop's limit.
        let rounds: Int
    }

    /// `recipe` after the repair rounds (see the file header) through the shared `CurriculumRepair.repaired` with
    /// `maxRounds` rounds (default ``maxRepairs``), the probe ``probe(_:)`` and
    /// ``repair(_:competitor:mostSpots:dormant:offset:)`` with `mostSpots`, `dormant` and `offset`; and the rounds
    /// made.
    ///
    /// Deterministic. Cost: at most `maxRounds` + 1 probes (each one level validation and one screen) and `maxRounds`
    /// repairs.
    static func repaired(_ recipe: OrchardRecipe, mostSpots: Int, dormant: Bool, offset: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        let settled: Result<OrchardRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: OrchardRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: OrchardRecipe, competitor: [Int]) -> OrchardRecipe? in
                guard let rival = Self.setting(current, indices: competitor),
                      let fixed = Self.repair(current, competitor: rival, mostSpots: mostSpots, dormant: dormant,
                                              offset: offset) else {
                    return nil
                }
                rounds += 1
                return fixed
            })
        switch settled {
        case .success(let found): return .success(Repaired(recipe: found, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    /// One repair round's probe (clarify Q2, research D3): "invalidLevel" for a target that does not fit; "silent"
    /// for a turnable emitter at target power 0 or below; the level built at the target must be refused with
    /// `startSolved` (built: "targetFails"; another refusal: "invalidLevel"); then ``screen(_:)``: nil `settled`, a
    /// setting `ambiguous(goal:solutions:)` with it as the only solution, both as domain indices.
    static func probe(_ recipe: OrchardRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        guard let center = goal(recipe) else { return .failure(reject("invalidLevel")) }
        if isSilent(recipe) { return .failure(reject("silent")) }
        if let rejection = targetRejection(recipe) { return .failure(rejection) }
        guard let rival = screen(recipe) else { return .success(.settled) }
        guard let values = indices(recipe, rival) else { return .failure(reject("invalidLevel")) }
        return .success(.ambiguous(goal: center, solutions: [values]))
    }

    /// Whether a turnable emitter of `recipe` has a target power of 0 or below (counterexample 1: its 12 phases are
    /// silent twins no spot can separate). False when the target does not fit.
    static func isSilent(_ recipe: OrchardRecipe) -> Bool {
        guard fits(recipe, recipe.target) else { return false }
        for emitter in turnable(recipe) where recipe.target.powers[emitter] <= 0 { return true }
        return false
    }

    /// Nil when `physicalJudge` solves the target of `recipe` (the "io-key" level built at the target is refused with
    /// `startSolved`); "targetFails" when that level is built (its start, the target, does not solve); "invalidLevel"
    /// for any other refusal.
    static func targetRejection(_ recipe: OrchardRecipe) -> CurriculumRejection? {
        do throws(InterferenceOrchardError) {
            _ = try build(recipe, setting: recipe.target, id: keyID, budget: solveBudget)
            return reject("targetFails")
        } catch {
            return error.code == .startSolved ? nil : reject("invalidLevel")
        }
    }

    // MARK: Start

    /// `recipe` with its start drawn around the target (step 6; see the file header): `CurriculumDraw.start` over the
    /// turnable emitters' target domain indices with sizes [4, 12], half widths [`powerShift`, 6], `moves` and 64
    /// tries, the power line distance of the wrapped draw plus the phase ring distance, and "solves" read through the
    /// level initializer (`startSolved`, or any refusal, skips the draw); pinned emitters keep their target. Nil when
    /// no try gives a start or the target does not fit.
    ///
    /// Deterministic: 64 · 2m `int` draws at most. Cost: at most 64 level validations.
    static func started(_ recipe: OrchardRecipe, moves: ClosedRange<Int>, powerShift: Int,
                        random: inout SeededRandom) -> OrchardRecipe? {
        guard let center = goal(recipe) else { return nil }
        var sizes: [Int] = []
        var widths: [Int] = []
        for _ in 0..<(center.count / 2) {
            sizes.append(powerCount)
            widths.append(powerShift)
            sizes.append(phaseCount)
            widths.append(phaseHalfWidth)
        }
        let drawn: [Int]? = CurriculumDraw.start(
            target: center, sizes: sizes, halfWidths: widths, moves: moves, tries: startTries, random: &random,
            distance: { (draw: [Int]) -> Int? in
                guard draw.count == center.count else { return nil }
                var total: Int = 0
                var index: Int = 0
                while index + 1 < draw.count {
                    total += abs(draw[index] - center[index])
                    total += RingTurns.distance(from: draw[index + 1], to: center[index + 1], count: phaseCount)
                    index += 2
                }
                return total
            },
            solves: { (draw: [Int]) -> Bool in
                guard let setting = Self.setting(recipe, indices: draw) else { return true }
                do throws(InterferenceOrchardError) {
                    _ = try Self.build(recipe, setting: setting, id: keyID, budget: solveBudget)
                    return false
                } catch {
                    return true
                }
            })
        guard let values = drawn, let start = setting(recipe, indices: values) else { return nil }
        return copy(recipe, start: start)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The move-count, idea and duplicate checks
    /// need the draw, the band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (one `physicalJudge` does not solve is "targetFails", before
    /// any solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay:
    /// "unverified"). Deterministic. Cost: one judgement, one solve from the level's start within ``workBudget``
    /// (at most 122,357 nodes, with its contrast judgements), at most one level validation and one replay.
    public static func accept(_ level: InterferenceOrchardLevel, target: OrchardSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<OrchardWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: InterferenceOrchardLevel, target: OrchardSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<OrchardWitness, CurriculumRejection> {
        guard Field.physicalJudge(level, target) == .solved else { return .failure(reject("targetFails")) }
        let result: OrchardSolverResult
        do {
            result = try InterferenceOrchardSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: OrchardWitness?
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
            summary: { (found: OrchardWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: OrchardWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return InterferenceOrchardReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// The geometry key of `recipe` (clarify Q3; see the file header): the least `CanonicalJSON` fingerprint over its
    /// 8 key texts, one per rotation and reflection of the grid, each translated to the least x and y 0. Recipes that
    /// differ only in grid size, a translation of all cells, a rotation or reflection, emitter order, start, slack,
    /// idea or note share it; a moved spot or emitter, a changed growth flag, threshold, wave number, pin, target power
    /// or target phase changes it.
    ///
    /// Range: any recipe (lists of unequal length are keyed as far as they go; a cell that is not a pair is keyed as
    /// (0, 0)). Deterministic (64 lowercase hex characters). Cost: 8 texts, each O((emitters + spots) log(emitters +
    /// spots)), one encoding and one SHA-256 each.
    public static func geometryKey(_ recipe: OrchardRecipe) -> String {
        var texts: [KeyText] = []
        for image in 0..<8 { texts.append(keyText(recipe, image: image)) }
        return CanonicalJSON.leastFingerprint(texts) ?? CanonicalJSON.fingerprint(texts[0])
    }

    /// Cell `cell` under image `image` (0 … 7): bit 2 swaps x and y, bit 0 negates the (new) x, bit 1 the (new) y; a
    /// cell that is not a pair is (0, 0).
    static func mapped(_ cell: [Int], image: Int) -> [Int] {
        guard cell.count == 2 else { return [0, 0] }
        var x: Int = cell[0]
        var y: Int = cell[1]
        if image & 4 != 0 { swap(&x, &y) }
        if image & 1 != 0 { x = -x }
        if image & 2 != 0 { y = -y }
        return [x, y]
    }

    /// One key text of `recipe` under image `image` (0 … 7, see ``mapped(_:image:)``): the emitters as [pinned 0 or 1,
    /// target power, target phase, x, y] and the spots as [x, y, growth 0 or 1], translated so that the least x and
    /// the least y over the emitters and spots are 0, each list sorted; the thresholds [T, S] and the wave number.
    static func keyText(_ recipe: OrchardRecipe, image: Int) -> KeyText {
        let emitterCount: Int = min(recipe.emitterCells.count, recipe.target.powers.count,
                                    recipe.target.phases.count)
        let spotCount: Int = min(recipe.spotCells.count, recipe.growth.count)
        var emitterCells: [[Int]] = []
        var spotCells: [[Int]] = []
        for emitter in 0..<emitterCount { emitterCells.append(mapped(recipe.emitterCells[emitter], image: image)) }
        for spot in 0..<spotCount { spotCells.append(mapped(recipe.spotCells[spot], image: image)) }
        var leastX: Int = Int.max
        var leastY: Int = Int.max
        for cell in emitterCells + spotCells {
            leastX = min(leastX, cell[0])
            leastY = min(leastY, cell[1])
        }
        if leastX == Int.max { leastX = 0 }
        if leastY == Int.max { leastY = 0 }
        var emitters: [[Int]] = []
        for emitter in 0..<emitterCount {
            let cell: [Int] = emitterCells[emitter]
            emitters.append([recipe.pinned.contains(emitter) ? 1 : 0, recipe.target.powers[emitter],
                             recipe.target.phases[emitter], cell[0] - leastX, cell[1] - leastY])
        }
        var spots: [[Int]] = []
        for spot in 0..<spotCount {
            let cell: [Int] = spotCells[spot]
            spots.append([cell[0] - leastX, cell[1] - leastY, recipe.growth[spot] ? 1 : 0])
        }
        return KeyText(emitters: sorted(emitters), spots: sorted(spots),
                       thresholds: [recipe.lightThreshold, recipe.scorchCap], wave: recipe.waveNumber)
    }

    /// `rows` sorted lexicographically.
    static func sorted(_ rows: [[Int]]) -> [[Int]] {
        rows.sorted { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
    }

    /// The key text of the geometry key: the emitters at the target and the spots of one image, the thresholds and
    /// the wave number, without grid size, id, budget, start, slack, idea or note.
    struct KeyText: Encodable, Equatable {
        let emitters: [[Int]]
        let spots: [[Int]]
        let thresholds: [Int]
        let wave: Int
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "io-key" level at budget 60 (nil when that level is refused).
    static func seenKeys(of entry: OrchardCurriculumEntry) -> [String] {
        let keyed: OrchardRecipe = Self.recipe(of: entry)
        var result: [String] = [geometryKey(keyed)]
        if let keyLevel = try? Self.level(from: keyed, id: keyID, budget: solveBudget) {
            result.append(keyLevel.fingerprint)
        }
        return result
    }

    // MARK: Ideas

    /// The ideas a level uses (spec "Ideas"; see the file header): `light` always, then `wrap` and `power` from
    /// `witness`'s turns replayed from the level's start, `pinned`, `pair`, `dormant`, `trio` and `crowd` from the
    /// level, and `scorch` and `wake` from the witness's contrast judgement.
    ///
    /// Range: any checked level and any witness (a turn the level refuses is skipped). Deterministic. Cost:
    /// O(moves · emitters + spots).
    public static func ideas(_ level: InterferenceOrchardLevel, witness: OrchardWitness) -> Set<OrchardIdea> {
        var result: Set<OrchardIdea> = [.light]
        var current: OrchardSetting = level.startSetting
        for move in witness.moves {
            let emitter: Int = move.control / 2
            if move.control % 2 == 0 {
                result.insert(.power)
            } else if emitter >= 0, emitter < current.phases.count {
                let phase: Int = current.phases[emitter]
                if (phase == phaseCount - 1 && move.direction == 1) || (phase == 0 && move.direction == -1) {
                    result.insert(.wrap)
                }
            }
            if let next = Field.turned(level, current, move) { current = next }
        }
        let turnableCount: Int = level.turnableEmitters.count
        if !level.pinned.isEmpty { result.insert(.pinned) }
        if turnableCount >= 2 { result.insert(.pair) }
        if level.growth.contains(false) { result.insert(.dormant) }
        if turnableCount >= 3 { result.insert(.trio) }
        if level.spotCells.count >= crowdSpots { result.insert(.crowd) }
        if let contrast = witness.contrast, case .unripe(let scorched, _, let woken) = contrast.reason {
            if !scorched.isEmpty { result.insert(.scorch) }
            if !woken.isEmpty { result.insert(.wake) }
        }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `light`, `wrap`; band 1
    /// `power`, `pinned`; band 2 `pair`, `dormant`; band 3 `scorch`, `wake`; band 4 `trio`, `crowd`.
    /// Deterministic. Cost: O(1).
    static func introduction(of idea: OrchardIdea) -> Int {
        switch idea {
        case .light, .wrap: 0
        case .power, .pinned: 1
        case .pair, .dormant: 2
        case .scorch, .wake: 3
        case .trio, .crowd: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<OrchardIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: OrchardIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its settled recipe (with its drawn start), witness, repair rounds, slot
    /// (filler position, or the authored position) and accepted attempt (0 for authored levels).
    struct Accepted: Sendable {
        let recipe: OrchardRecipe
        let witness: OrchardWitness
        let repairs: Int
        let slot: Int
        let attempt: Int

        /// This value at another slot and attempt.
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(recipe: recipe, witness: witness, repairs: repairs, slot: slot, attempt: attempt)
        }
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest (no clock, no system random
    /// source, no file input). Cost: the sum of the band compilations plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``OrchardCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: OrchardCurriculumManifest)
        throws(OrchardCurriculumError) -> InterferenceOrchardCurriculum {
        let joined: (entries: [OrchardCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: OrchardCurriculumError.self,
                band: { (band: Int) throws(OrchardCurriculumError)
                    -> (entries: [OrchardCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: OrchardCurriculumEntry) -> String in
                    Self.geometryKey(Self.recipe(of: entry))
                },
                position: { (entry: OrchardCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return InterferenceOrchardCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                             rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette and variety
    /// exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on
    /// the manifest and `band` (seeds from global level indices). Cost: at most (perBand − 2) · attempts candidates,
    /// each one generation, up to ``maxRepairs`` + 1 screens (at most 110,592 settings each), one start draw, one
    /// acceptance solve (at most 122,357 nodes) and one geometry key, plus the authored checks, the final builds and
    /// one variety plan of the manifest.
    /// - Throws: ``OrchardCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``OrchardCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``OrchardCurriculumError/recipe(index:reason:)`` for an authored recipe with a turnable
    ///   target power 0 ("silent"), that the level refuses (its refused field's reason code), whose target fails or
    ///   that has a second solving setting (the rejection key, "ambiguous"), that fails acceptance (the rejection
    ///   key), that uses an idea introduced after its band ("untaught") or that repeats a key or fingerprint of the
    ///   band ("duplicate"); ``OrchardCurriculumError/exhausted(band:level:rejections:)`` for a generated level
    ///   without an accepted attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: OrchardCurriculumManifest,
                                   band: Int) throws(OrchardCurriculumError) -> [OrchardCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels (see the file header for how each
    /// generated candidate is stamped with its slot and attempt).
    static func compileDetailed(
        _ manifest: OrchardCurriculumManifest, band: Int
    ) throws(OrchardCurriculumError) -> (entries: [OrchardCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: OrchardBandShape = manifest.shapes[band]
        let authored: Int = OrchardCurriculumManifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: OrchardCurriculumManifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: OrchardCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(OrchardCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                // The filler calls this for positions, then attempts, in ascending order and ends a position at its
                // first accepted attempt, so the two counters name the filler's slot and attempt index.
                switch Self.candidate(shape, band: band, random: &random, seen: known) {
                case .success(let found):
                    let stamped: CurriculumCandidate<Accepted> = CurriculumCandidate(
                        value: found.value.placed(slot: slot, attempt: attempt), order: found.order,
                        fingerprint: found.fingerprint, key: found.key)
                    slot += 1
                    attempt = 0
                    return .success(stamped)
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let entries: [OrchardCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "io-key" fingerprints
    /// plus those of the generated entries of earlier slots, ``seenKeys(of:)``), exactly as the band compilation
    /// fills it (research D5).
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, budget, world, tier, palette and
    /// variety of that index), because its final index depends on the sort of the whole band;
    /// ``placed(_:manifest:index:)`` moves it to the index the stored catalog gives it, after which it equals the
    /// stored entry. Range: any checked manifest, any band and slot (outside refused). Deterministic. Cost: at most
    /// the shape's attempts candidates (see ``compileBand(_:band:)``), one final build and one variety plan.
    /// - Throws: ``OrchardCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest, "position" for
    ///   a slot outside 2 … 19); ``OrchardCurriculumError/exhausted(band:level:rejections:)`` when no attempt is
    ///   accepted, with the slot's global index and own counts; ``OrchardCurriculumError/recipe(index:reason:)`` when
    ///   the final level is refused (never for an accepted candidate).
    public static func compileSlot(_ manifest: OrchardCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(OrchardCurriculumError) -> OrchardCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = OrchardCurriculumManifest.perBand
        guard slot >= OrchardCurriculumManifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: OrchardBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: OrchardCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, authored: false,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id io-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    /// - Throws: ``OrchardCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's band;
    ///   ``OrchardCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled entry);
    ///   ``OrchardCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: OrchardCurriculumEntry, manifest: OrchardCurriculumManifest,
                       index: Int) throws(OrchardCurriculumError) -> OrchardCurriculumEntry {
        let perBand: Int = OrchardCurriculumManifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let accepted: Accepted = Accepted(
            recipe: recipe(of: entry),
            witness: OrchardWitness(target: entry.target, moves: entry.turns, changedEntries: 0,
                                    solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                    certificate: nil, contradictsFlag: false),
            repairs: entry.repairs, slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, authored: entry.authored,
                              varieties: varieties(manifest))
    }

    /// Checks one authored recipe (see the file header): a turnable target power 0 ("silent"), the "io-key" level at
    /// budget 60 (its reason code), the repair loop with 0 rounds (the target must solve: "targetFails"; a second
    /// solving setting: "ambiguous"), acceptance with moves 1 … 27 and its own slack, its ideas against `band`
    /// ("untaught"), and records its geometry key and fingerprint in `seen` (a known one: "duplicate"). The band shape
    /// is never consulted. Returns the recipe and its witness at its own position in the band, attempt 0, 0 repairs.
    @discardableResult
    static func checkAuthored(_ recipe: OrchardRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(OrchardCurriculumError) -> Accepted {
        if isSilent(recipe) { throw .recipe(index: index, reason: "silent") }
        let level: InterferenceOrchardLevel
        do throws(InterferenceOrchardError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        switch repaired(recipe, mostSpots: recipe.spotCells.count, dormant: false, offset: 0, maxRounds: 0) {
        case .success: break
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let witness: OrchardWitness
        switch accept(level, target: recipe.target, moves: authoredMoves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        let position: Int = index - band * OrchardCurriculumManifest.authoredPerBand
        return Accepted(recipe: recipe, witness: witness, repairs: 0, slot: position, attempt: 0)
    }

    /// One generation attempt for band `band` (see the file header): generate, the repair offset, repair, start,
    /// build, accept, the move-count check, the idea check and the duplicate check; the candidate (order = moves,
    /// fingerprint of the "io-key" level at budget 60, key the geometry key; slot and attempt 0, stamped by the
    /// caller) or the rejection key.
    static func candidate(_ shape: OrchardBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: OrchardRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let freeCount: Int = freeCells(draft).count
        guard freeCount >= 1 else { return .failure(reject("crowded")) }
        let offset: Int = random.int(0...(freeCount - 1))
        let fixed: Repaired
        switch repaired(draft, mostSpots: shape.mostSpots, dormant: shape.dormant, offset: offset) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let drawn: Int = random.int(shape.moves)
        guard let recipe = started(fixed.recipe, moves: drawn...drawn, powerShift: shape.powerShift,
                                   random: &random) else {
            return .failure(reject("noCandidate"))
        }
        let level: InterferenceOrchardLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: OrchardWitness
        switch accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard witness.moveCount == drawn else { return .failure(reject("turnsMismatch")) }
        guard isTaught(ideas(level, witness: witness), band: band) else { return .failure(reject("untaught")) }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        let accepted: Accepted = Accepted(recipe: recipe, witness: witness, repairs: fixed.rounds, slot: 0, attempt: 0)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: fingerprint,
                                            key: key))
    }

    /// The entries of `band` in final order: global indices, ids io-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety. The witness found on the "io-key" level is the
    /// witness of the final level: the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: OrchardCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(OrchardCurriculumError) -> [OrchardCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [OrchardCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * OrchardCurriculumManifest.perBand + position
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     authored: position < OrchardCurriculumManifest.authoredPerBand,
                                     varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`.
    static func entry(_ manifest: OrchardCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      authored: Bool, varieties: [LevelVariety]) throws(OrchardCurriculumError)
        -> OrchardCurriculumEntry {
        let recipe: OrchardRecipe = accepted.recipe
        let witness: OrchardWitness = accepted.witness
        let level: InterferenceOrchardLevel
        do throws(InterferenceOrchardError) {
            level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                   budget: witness.moveCount + recipe.slack)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = index / 10 + 1
        return OrchardCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: authored, level: level, target: witness.target, turns: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: witness.contrast, idea: recipe.idea, note: recipe.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    static func varieties(_ manifest: OrchardCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: OrchardCurriculumManifest.perBand)
    }

    /// `level` with another budget (nil when the budget is refused).
    static func rebudgeted(_ level: InterferenceOrchardLevel, budget: Int) -> InterferenceOrchardLevel? {
        try? InterferenceOrchardLevel(version: level.version, id: level.id, width: level.width, height: level.height,
                                      emitterCells: level.emitterCells, powers: level.powers, phases: level.phases,
                                      pinned: level.pinned, spotCells: level.spotCells, growth: level.growth,
                                      waveNumber: level.waveNumber, lightThreshold: level.lightThreshold,
                                      scorchCap: level.scorchCap, budget: budget,
                                      certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g15", palettes dawn, orchard, spectral, dusk and
    /// aurora; beamGlow 0.8 … 1.2 (emissive beam strength), blossomSheen 0.85 … 1.15 (tree spectral-cell highlight),
    /// waveTempo 0.9 … 1.1 (oscillator animation pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g15", palettes: ["dawn", "orchard", "spectral", "dusk", "aurora"],
                                   ranges: [VarietyRange(name: "beamGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "blossomSheen", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "waveTempo", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
