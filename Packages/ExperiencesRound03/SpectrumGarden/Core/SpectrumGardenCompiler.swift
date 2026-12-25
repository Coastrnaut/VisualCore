// SpectrumGardenCompiler — feature R03-G13-03 T-R03G1303-010, 017 and 021 (agent C) (FR-R03G1303-001 … 009, 011,
// 012; SC-R03G1303-001 … 003, 005, 007; spec clarifications 2 … 5 and the clarify session; research D2 … D6; contract
// specs/r03-g13-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Spectrum Garden
// curriculum: the exact level of a recipe, the spine-first seeded generator of a band shape from a hidden target, the
// twin test over the turnable columns, the aimed-stray uniqueness repair, the start draw, the acceptance checks through
// the shared `CurriculumAcceptance.accept`, the geometry key over the exact images of a garden, the ideas a level uses
// and the deterministic compilation of a manifest (or one band of it) through the shared `CurriculumBandAssembly`.
// Modelled on Neon Mosaic Route's compiler (R03-G12-03); the repair loop, the competitor pick, the start draw, the
// acceptance verdict, the idea gate, the least fingerprint, the band driver, the board symmetries
// (`CellGrid.symmetries`, `image(of:under:)`), the transposing maps (`CellGrid.transposedImage(of:under:)`) and the
// modular rank (`ModularRank`) are the shared VisualCore steps, never a copy. Placement, pins, the spine and the aimed
// stray are game rules and stay here.
//
// Algebra (spec clarification 1): with A the 0/1 flower × lamp table (one pane per adjacent pair), the mixes are
// A · h + c (mod 12). A twin (another setting with every mix equal) exists exactly when the turnable columns of A are
// dependent over Z12, decided by `ModularRank.columnsIndependent(_:modulo: 12)` (GF(2) and GF(3) ranks).
//
// Generation (research D2, changes C1 … C9), every draw from the given `SeededRandom` in this fixed order: (1) the
// board size `int(0 … sizes − 1)`; (2) the turnable count m = `int(turnable)`, the pinned count p = `int(pinned)` and
// the flower count F = `int(flowers)` (m below 1, F below 1 or m + p + F above the beds: "isolated"); (3) placement
// (C1): the m + p lamp beds, a partial Fisher–Yates draw of m + p beds (index i swapped with `int(i … beds − 1)`),
// sorted; then, lamps in bed order, a lamp without a flower neighbour gets one flower `int(0 … f − 1)` of its f free
// neighbours (`CellGrid.neighbours(of:)` order; none free or F already placed: "isolated"); then, while fewer than F
// flowers, one flower `int(0 … f − 1)` of the f free beds next to any lamp, ascending (none: "isolated"); (4) pins
// (C4): a Fisher–Yates order of all lamps (`int` draws as in (3)); a lamp joins the pins while fewer than p are pinned
// and every flower keeps an unpinned lamp neighbour; fewer than p: "inert"; (5) one transfer per pane in
// `CellGrid.pairs` order, `int(0 … 11)` when the shape draws transfers, else 0 without a draw; (6) one target hue
// `int(0 … 11)` per lamp, in lamp order (a pinned lamp's start hue is its target hue); (7) a flower with no turnable
// lamp: "inert" (never after (4)); (8) the twin test: "twin" unless ``SpectrumGardenCompiler/isTwinFree(_:)`` holds on
// the turnable columns; (9) the marked count k = min(`int(marked)`, F) and a Fisher–Yates order of the flowers, then
// the spine (C2, ``SpectrumGardenCompiler/spine(_:order:count:)``): nil or longer than the shape's largest marked
// count: "twin"; (10) one bloom per unmarked flower in flower order, v = `int(0 … 10)`, v + 1 when v ≥ its target mix
// (the 11 hues other than its target mix). The draft has start = target, slack the shape's, no idea and no note.
//
// Repair (research D3, C3): `CurriculumRepair.repaired` with at most 8 rounds, a safety net. The probe builds the
// "sg-key" level at budget 60 whose start is the first one-turn neighbour of the target that does not solve (turnable
// lamps in bed order, +1 before −1; a refusal other than `startSolved` is "invalidLevel") and calls
// `SpectrumGardenSolver.solve(level, start: target)`: `trivial` without a certificate "uncertified", with one solving
// setting `settled`, with more `ambiguous(goal: the target's turnable hues, solutions: the certificate's solutions)`
// (domain index = hue); `solved` "targetFails"; `unsolvable` "unsolvable"; `undecided` "undecided"; a thrown solver
// error "invalidLevel". A target whose every one-turn neighbour solves has at least 2 solutions: `ambiguous` with those
// neighbours as the solutions. The repair aims the first unmarked flower, in flower order, not yet aimed, whose
// competitor mix differs from its target mix: its bloom becomes the competitor's mix; nil (so "ambiguous") when none.
//
// Start (C9): after the repair, n = `int(moves)`, then `CurriculumDraw.start` over the turnable target hues (sizes 12,
// half widths 6, moves n … n, 64 tries) with the ring distance sum (`RingTurns.distance`) and `physicalJudge` of the
// probe level as `solves`; nil: "noCandidate".
//
// Acceptance (spec clarification 4): `physicalJudge` solves the target ("targetFails", before any solve);
// `SpectrumGardenSolver.solve` from the level's start within the 4,000,000 work budget (a thrown `GardenSolverError` is
// "invalidLevel"); then `CurriculumAcceptance.accept` with kind `solved` and the witness, or `trivial`, `unsolvable`
// or `undecided` without; summary certified, unique, target match, move count, contrast; largest budget 60; the replay
// `SpectrumGardenReplay.verify` on the level rebuilt with budget moves + slack ("unverified" when it is refused). The
// candidate step adds "isolated", "inert" and "twin" (generate), the repair's reasons, "noCandidate" (start),
// "invalidLevel" (the started level), "turnsMismatch" (moves other than n), "untaught" (`CurriculumIdeas.isTaught`)
// and "duplicate" (the geometry key or the fingerprint of the "sg-key" level at budget 60 already seen).
//
// Geometry key (research D4): `CanonicalJSON.leastFingerprint` over the key texts {rows, columns, lamps, flowers,
// pinned, pattern, excess}, excess per flower = bloom − Σ incoming transfers − Σ target hues of its lamps (mod 12). The
// images: each symmetry of `grid.symmetries` (8 on a square, 4 on a rectangle) through `image(of:under:)`, and on a
// rectangle the 4 row–column swapping symmetries through `transposedImage(of:under:)` into the columns × rows grid; the
// beds mapped and sorted, the excess re-listed in the mapped flower order; each with the excess and its negation: 16
// texts. Board maps, lamp gauges, one-pane flower gauges and negation are exact symmetries (spec clarification 1);
// id, budget, start, version and `certifiedImpossible` are not keyed.
//
// Ideas (spec "Ideas"): `bloom` always; `wrap` a witness turn from hue 11 by +1 or from 0 by −1; `shared` a marked
// flower with 2 or more turnable lamps; `stray` an unmarked flower with a turnable lamp; `pane` a transfer not 0;
// `pinned` a pinned lamp; `triple` a flower with 3 or more turnable lamps; `hub` a pinned lamp with 3 or more panes;
// `aimed` a repair round; `crowd` 5 turnable lamps. Introduced (band indices 0 … 4): `bloom`, `wrap`; `shared`,
// `stray`; `pane`, `pinned`; `triple`, `hub`; `aimed`, `crowd`.
//
// Compilation (clarifications 3, 5): per band `CurriculumBandAssembly.assemble` with the 2 authored recipes first in
// written order (moves 1 … 56, their own slack, the repair loop with exactly 1 round for the idea `aimed` and none
// otherwise ("repair"), then the idea and duplicate checks; refused with `recipe(index:reason:)`; never against the
// band shape), then the 18 generated levels of the shared filler sorted by (moves, fingerprint of the "sg-key" level);
// ids sg-001 … sg-100 (`CurriculumText.levelID`); final budget moves + slack; world index / 10 + 1 and tier equal to
// the world; palette and variety from `LevelVarietyPlanner.planCurriculum` over all levels of the manifest (scope
// "r03-g13"); `compile` joins the bands through `CurriculumBandAssembly.joinBands`, which refuses a geometry key
// repeated across bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Spectrum Garden level compiler (see the file header for the rules). A namespace without state: every member
/// is pure and deterministic; the costs are given per member.
public enum SpectrumGardenCompiler {
    typealias Level = SpectrumGardenLevel
    typealias Light = SpectrumGardenLight

    /// The solver work budget per solve: 4,000,000 visited search nodes (`SpectrumGardenSolver.defaultBudget`).
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds (aimed strays) per candidate: 8.
    static let maxRepairs: Int = 8
    /// The start draws per candidate: 64.
    static let startTries: Int = 64
    /// The largest offset of a lamp from its target hue in a start draw: 6.
    static let halfWidth: Int = 6
    /// The id of the solve and key levels: "sg-key".
    static let keyID: String = "sg-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "sg"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget).
    static let solveBudget: Int = 60
    /// The move range authored recipes are checked against: 1 … 56.
    static let authoredMoves: ClosedRange<Int> = 1...56
    /// The hues of the ring: 12.
    static let hueCount: Int = 12
    /// The four symmetries that swap rows and columns (the transposing maps on a rectangle).
    static let swapping: [GridSymmetry] = [.quarterTurn, .threeQuarterTurn, .transpose, .antiTranspose]

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its size, lamps, flowers, pins, transfers and pattern as
    /// given, the start as lamp hues and `recipe.blooms()` as blooms. The target is read only through the marked
    /// blooms (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation and one judgement
    /// of the start, O(beds²).
    /// - Throws: the first ``SpectrumGardenError`` of the level initializer.
    public static func level(from recipe: GardenRecipe, id: String,
                             budget: Int) throws(SpectrumGardenError) -> SpectrumGardenLevel {
        try build(recipe, hues: recipe.start.hues, id: id, budget: budget)
    }

    /// The level of `recipe` with lamp hues `hues` (instead of its start), `id` and `budget`.
    static func build(_ recipe: GardenRecipe, hues: [Int], id: String,
                      budget: Int) throws(SpectrumGardenError) -> SpectrumGardenLevel {
        try SpectrumGardenLevel(id: id, rows: recipe.rows, columns: recipe.columns, lamps: recipe.lamps,
                                flowers: recipe.flowers, lampHues: hues, pinned: recipe.pinned,
                                blooms: recipe.blooms(), pattern: recipe.pattern, panes: recipe.panes, budget: budget)
    }

    /// `recipe` with other unmarked blooms and/or another start.
    static func copy(_ recipe: GardenRecipe, unmarkedBlooms: [Int]? = nil,
                     start: GardenSetting? = nil) -> GardenRecipe {
        GardenRecipe(rows: recipe.rows, columns: recipe.columns, lamps: recipe.lamps, flowers: recipe.flowers,
                     pinned: recipe.pinned, panes: recipe.panes, target: recipe.target,
                     unmarkedBlooms: unmarkedBlooms ?? recipe.unmarkedBlooms, pattern: recipe.pattern,
                     start: start ?? recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    // MARK: Draft algebra (construction only; the judgement stays `SpectrumGardenLight`'s)

    /// Each pane's lamp index and flower index of `lamps` and `flowers` on `grid`, in `CellGrid.pairs` order.
    static func ends(_ grid: CellGrid, lamps: [Int], flowers: [Int]) -> [(lamp: Int, flower: Int)] {
        let lampSet: Set<Int> = Set(lamps)
        var result: [(lamp: Int, flower: Int)] = []
        for pair in grid.pairs(between: lampSet, and: Set(flowers)) {
            let lamp: Int = lampSet.contains(pair.first) ? pair.first : pair.second
            let flower: Int = lamp == pair.first ? pair.second : pair.first
            if let lampIndex = lamps.firstIndex(of: lamp), let flowerIndex = flowers.firstIndex(of: flower) {
                result.append((lamp: lampIndex, flower: flowerIndex))
            }
        }
        return result
    }

    /// Every flower's mix at lamp hues `hues` (lamp order): the ring sum of hue + transfer over its panes; nil when
    /// the counts do not match the panes and lamps.
    static func mixes(_ grid: CellGrid, lamps: [Int], flowers: [Int], panes: [Int], hues: [Int]) -> [Int]? {
        let pairs: [(lamp: Int, flower: Int)] = ends(grid, lamps: lamps, flowers: flowers)
        guard pairs.count == panes.count, hues.count == lamps.count else { return nil }
        var sums: [Int] = Array(repeating: 0, count: flowers.count)
        for index in 0..<pairs.count { sums[pairs[index].flower] += hues[pairs[index].lamp] + panes[index] }
        var result: [Int] = []
        for sum in sums { result.append(RingTurns.wrapped(sum, count: hueCount)) }
        return result
    }

    /// The mixes of `recipe` at lamp hues `hues`; nil for a board outside the grid or mismatched counts.
    static func mixes(_ recipe: GardenRecipe, hues: [Int]) -> [Int]? {
        guard let grid = CellGrid(rows: recipe.rows, columns: recipe.columns) else { return nil }
        return mixes(grid, lamps: recipe.lamps, flowers: recipe.flowers, panes: recipe.panes, hues: hues)
    }

    /// The 0/1 incidence of `flowers` (rows, flower order) and the lamps of `turnable` (columns, given order) on
    /// `grid`: 1 when the flower and the lamp share a pane.
    static func incidence(_ grid: CellGrid, lamps: [Int], flowers: [Int], turnable: [Int]) -> [[Int]] {
        var rows: [[Int]] = Array(repeating: Array(repeating: 0, count: turnable.count), count: flowers.count)
        for pair in ends(grid, lamps: lamps, flowers: flowers) {
            if let column = turnable.firstIndex(of: lamps[pair.lamp]) { rows[pair.flower][column] = 1 }
        }
        return rows
    }

    /// The incidence of `level`'s flowers and its turnable lamps.
    static func incidence(_ level: SpectrumGardenLevel) -> [[Int]] {
        incidence(level.grid, lamps: level.lamps, flowers: level.flowers, turnable: level.turnableLamps)
    }

    /// The lamp indices of `recipe` that are not pinned, in lamp order.
    static func turnableIndices(_ recipe: GardenRecipe) -> [Int] {
        var result: [Int] = []
        for index in 0..<recipe.lamps.count where !recipe.pinned.contains(recipe.lamps[index]) { result.append(index) }
        return result
    }

    /// `recipe`'s target with the turnable lamps at `values` (turnable lamp order); nil on a count mismatch.
    static func setting(_ recipe: GardenRecipe, turnableValues values: [Int]) -> GardenSetting? {
        let turnable: [Int] = turnableIndices(recipe)
        guard values.count == turnable.count, recipe.target.hues.count == recipe.lamps.count else { return nil }
        var hues: [Int] = recipe.target.hues
        for position in 0..<turnable.count { hues[turnable[position]] = values[position] }
        return GardenSetting(hues: hues)
    }

    /// The target's hues of the turnable lamps (the goal as domain indices); nil on a count mismatch.
    static func goal(_ recipe: GardenRecipe) -> [Int]? {
        guard recipe.target.hues.count == recipe.lamps.count else { return nil }
        var result: [Int] = []
        for index in turnableIndices(recipe) { result.append(recipe.target.hues[index]) }
        return result
    }

    // MARK: Twin test and spine

    /// Whether `level` has no twin: its turnable columns of the flower × lamp incidence are independent over Z12
    /// (`ModularRank.columnsIndependent(_:modulo: 12)`), so no two settings give the same mix at every flower.
    ///
    /// Range: any checked level. Deterministic. Cost: O(flowers · m²) for m turnable lamps (two ranks), plus
    /// O(beds) for the panes.
    public static func isTwinFree(_ level: SpectrumGardenLevel) -> Bool {
        ModularRank.columnsIndependent(incidence(level), modulo: hueCount) ?? false
    }

    /// The spine pattern of `level` (research D2, C2): walking `order` (flower beds), a flower is kept while it raises
    /// the rank modulo 2 or modulo 3 of the kept rows of the turnable incidence, until both ranks equal the turnable
    /// count m; then the next flowers of `order` not kept are added until `count` flowers are marked. The marked
    /// flowers, sorted; nil when `order` names a bed that is not a flower of the level or the ranks never reach m (the
    /// turnable columns are dependent: a twin). The result is longer than `count` when the spine needs more flowers.
    ///
    /// With a spine pattern exactly one setting meets every marked bloom equal to its target mix: the target.
    /// Range: any checked level, any order and count. Deterministic (no random source). Cost: O(|order| · flowers ·
    /// m²).
    public static func spine(_ level: SpectrumGardenLevel, order: [Int], count: Int) -> [Int]? {
        let rows: [[Int]] = incidence(level)
        var byFlower: [Int: [Int]] = [:]
        for index in 0..<level.flowers.count { byFlower[level.flowers[index]] = rows[index] }
        return spine(byFlower, order: order, count: count, width: level.turnableLamps.count)
    }

    /// The spine of ``spine(_:order:count:)`` over the incidence rows `rows` by flower bed, `width` turnable lamps.
    static func spine(_ rows: [Int: [Int]], order: [Int], count: Int, width: Int) -> [Int]? {
        var chosen: [Int] = []
        var kept: [[Int]] = []
        var rankTwo: Int = 0
        var rankThree: Int = 0
        for flower in order {
            if rankTwo == width && rankThree == width { break }
            guard let row = rows[flower] else { return nil }
            if chosen.contains(flower) { continue }
            let trial: [[Int]] = kept + [row]
            let two: Int = ModularRank.rank(trial, modulo: 2) ?? 0
            let three: Int = ModularRank.rank(trial, modulo: 3) ?? 0
            if two > rankTwo || three > rankThree {
                chosen.append(flower)
                kept = trial
                rankTwo = two
                rankThree = three
            }
        }
        guard rankTwo == width, rankThree == width else { return nil }
        var pattern: [Int] = chosen
        for flower in order where pattern.count < count && !pattern.contains(flower) {
            guard rows[flower] != nil else { return nil }
            pattern.append(flower)
        }
        return pattern.sorted()
    }

    // MARK: Generation

    /// A random draft within `shape` (research D2; see the file header), drawing only from `random` in a fixed order:
    /// the recipe with start = target, slack the shape's, no idea and no note, or the first rejection ("isolated",
    /// "inert" or "twin").
    ///
    /// Every lamp and flower lies in a pane, every flower has a turnable lamp, the pins are at most the shape's and
    /// keep every flower lit by a turnable lamp, the turnable columns are independent over Z12, the pattern is a spine
    /// (so the target is the only setting meeting every marked bloom), the marked blooms are the target mixes and each
    /// unmarked bloom differs from its target mix. Range: any shape (a size outside 2 … 6 or counts that do not fit
    /// the board are "isolated"). Deterministic: the same shape and generator state give the same result and leave
    /// the same state. Cost: O(beds²) for placement and pins, O(flowers² · m²) for the ranks.
    public static func generate(_ shape: GardenBandShape,
                                random: inout SeededRandom) -> Result<GardenRecipe, CurriculumRejection> {
        guard !shape.sizes.isEmpty else { return .failure(reject("isolated")) }
        // (1) Size; (2) counts.
        let size: GardenBoardSize = shape.sizes[random.int(0...(shape.sizes.count - 1))]
        guard let grid = CellGrid(rows: size.rows, columns: size.columns) else { return .failure(reject("isolated")) }
        let turnableCount: Int = random.int(shape.turnable)
        let pinnedCount: Int = random.int(shape.pinned)
        let flowerCount: Int = random.int(shape.flowers)
        let lampCount: Int = turnableCount + pinnedCount
        guard turnableCount >= 1, pinnedCount >= 0, flowerCount >= 1, lampCount + flowerCount <= grid.count else {
            return .failure(reject("isolated"))
        }
        // (3) Placement.
        guard let beds = place(grid, lampCount: lampCount, flowerCount: flowerCount, random: &random) else {
            return .failure(reject("isolated"))
        }
        let lamps: [Int] = beds.lamps
        let flowers: [Int] = beds.flowers
        // (4) Pins.
        guard let pinned = pin(grid, lamps: lamps, flowers: flowers, count: pinnedCount, random: &random) else {
            return .failure(reject("inert"))
        }
        let pairs: [(lamp: Int, flower: Int)] = ends(grid, lamps: lamps, flowers: flowers)
        var lampLit: [Bool] = Array(repeating: false, count: lamps.count)
        var flowerLit: [Bool] = Array(repeating: false, count: flowers.count)
        for pair in pairs {
            lampLit[pair.lamp] = true
            flowerLit[pair.flower] = true
        }
        guard !lampLit.contains(false), !flowerLit.contains(false) else { return .failure(reject("isolated")) }
        // (5) Transfers; (6) target.
        var panes: [Int] = []
        for _ in 0..<pairs.count { panes.append(shape.drawsTransfers ? random.int(0...(hueCount - 1)) : 0) }
        var hues: [Int] = []
        for _ in 0..<lamps.count { hues.append(random.int(0...(hueCount - 1))) }
        // (7) Inert; (8) twin.
        var turnable: [Int] = []
        for lamp in lamps where !pinned.contains(lamp) { turnable.append(lamp) }
        let rows: [[Int]] = incidence(grid, lamps: lamps, flowers: flowers, turnable: turnable)
        for row in rows where !row.contains(1) { return .failure(reject("inert")) }
        guard ModularRank.columnsIndependent(rows, modulo: hueCount) == true else { return .failure(reject("twin")) }
        // (9) Marked count, flower order, spine.
        let marked: Int = min(random.int(shape.marked), flowerCount)
        let order: [Int] = pick(flowers, count: flowers.count, random: &random)
        var byFlower: [Int: [Int]] = [:]
        for index in 0..<flowers.count { byFlower[flowers[index]] = rows[index] }
        guard let pattern = spine(byFlower, order: order, count: marked, width: turnable.count),
              pattern.count <= shape.marked.upperBound else {
            return .failure(reject("twin"))
        }
        // (10) Unmarked blooms.
        guard let targetMixes = mixes(grid, lamps: lamps, flowers: flowers, panes: panes, hues: hues) else {
            return .failure(reject("isolated"))
        }
        var unmarked: [Int] = []
        for index in 0..<flowers.count where !pattern.contains(flowers[index]) {
            let drawn: Int = random.int(0...(hueCount - 2))
            unmarked.append(drawn >= targetMixes[index] ? drawn + 1 : drawn)
        }
        let target: GardenSetting = GardenSetting(hues: hues)
        return .success(GardenRecipe(rows: size.rows, columns: size.columns, lamps: lamps, flowers: flowers,
                                     pinned: pinned, panes: panes, target: target, unmarkedBlooms: unmarked,
                                     pattern: pattern, start: target, slack: shape.slack, idea: nil, note: nil))
    }

    /// `count` distinct items of `items` in draw order: a partial Fisher–Yates draw, position i swapped with
    /// `int(i … items.count − 1)`. Empty for a count outside 1 … items.count.
    static func pick(_ items: [Int], count: Int, random: inout SeededRandom) -> [Int] {
        guard count >= 1, count <= items.count else { return [] }
        var pool: [Int] = items
        for index in 0..<count { pool.swapAt(index, random.int(index...(pool.count - 1))) }
        return Array(pool[0..<count])
    }

    /// Step 3 of the file header (C1): the sorted lamp and flower beds, or nil ("isolated").
    static func place(_ grid: CellGrid, lampCount: Int, flowerCount: Int,
                      random: inout SeededRandom) -> (lamps: [Int], flowers: [Int])? {
        var all: [Int] = []
        for bed in 0..<grid.count { all.append(bed) }
        let lamps: [Int] = pick(all, count: lampCount, random: &random).sorted()
        guard lamps.count == lampCount else { return nil }
        let isLamp: Set<Int> = Set(lamps)
        var flowers: Set<Int> = []
        for lamp in lamps {
            let around: [Int] = grid.neighbours(of: lamp)
            var lit: Bool = false
            for bed in around where flowers.contains(bed) { lit = true }
            if lit { continue }
            var free: [Int] = []
            for bed in around where !isLamp.contains(bed) && !flowers.contains(bed) { free.append(bed) }
            guard !free.isEmpty, flowers.count < flowerCount else { return nil }
            flowers.insert(free[random.int(0...(free.count - 1))])
        }
        while flowers.count < flowerCount {
            var front: Set<Int> = []
            for lamp in lamps {
                for bed in grid.neighbours(of: lamp) where !isLamp.contains(bed) && !flowers.contains(bed) {
                    front.insert(bed)
                }
            }
            let sorted: [Int] = front.sorted()
            guard !sorted.isEmpty else { return nil }
            flowers.insert(sorted[random.int(0...(sorted.count - 1))])
        }
        return (lamps: lamps, flowers: flowers.sorted())
    }

    /// Step 4 of the file header (C4): `count` pinned lamps (sorted) that leave every flower an unpinned lamp
    /// neighbour, visited in a drawn order of all lamps; nil ("inert") when fewer than `count` can be pinned.
    static func pin(_ grid: CellGrid, lamps: [Int], flowers: [Int], count: Int,
                    random: inout SeededRandom) -> [Int]? {
        let order: [Int] = pick(lamps, count: lamps.count, random: &random)
        let isLamp: Set<Int> = Set(lamps)
        var around: [[Int]] = []
        for flower in flowers {
            var near: [Int] = []
            for bed in grid.neighbours(of: flower) where isLamp.contains(bed) { near.append(bed) }
            around.append(near)
        }
        var pinned: Set<Int> = []
        for lamp in order {
            if pinned.count >= count { break }
            var trial: Set<Int> = pinned
            trial.insert(lamp)
            var lit: Bool = true
            for near in around {
                var kept: Bool = false
                for bed in near where !trial.contains(bed) { kept = true }
                if !kept { lit = false }
            }
            if lit { pinned = trial }
        }
        guard pinned.count == count else { return nil }
        return pinned.sorted()
    }

    // MARK: Repair

    /// `recipe` with one more aimed stray that separates its target from `competitor` (research D3): the first
    /// unmarked flower, in flower order, not in `aimed` (flower beds), whose mix at `competitor` differs from its
    /// target mix gets the competitor's mix as its bloom. Nil when `competitor` does not hold one hue per lamp, the
    /// counts of the recipe do not match its panes, or no such flower exists. The start and target are kept.
    ///
    /// The new bloom differs from the flower's target mix, so the target still solves; the competitor no longer
    /// does. Range: any recipe and setting. Deterministic (no random source). Cost: O(beds + panes).
    public static func repair(_ recipe: GardenRecipe, competitor: GardenSetting,
                              aimed: Set<Int>) -> GardenRecipe? {
        aim(recipe, competitor: competitor, aimed: aimed)?.recipe
    }

    /// ``repair(_:competitor:aimed:)`` with the aimed flower bed.
    static func aim(_ recipe: GardenRecipe, competitor: GardenSetting,
                    aimed: Set<Int>) -> (recipe: GardenRecipe, flower: Int)? {
        guard competitor.hues.count == recipe.lamps.count,
              let rival = mixes(recipe, hues: competitor.hues),
              let wanted = mixes(recipe, hues: recipe.target.hues) else { return nil }
        var position: Int = 0
        for index in 0..<recipe.flowers.count {
            let flower: Int = recipe.flowers[index]
            if recipe.pattern.contains(flower) { continue }
            if !aimed.contains(flower) && rival[index] != wanted[index] && position < recipe.unmarkedBlooms.count {
                var blooms: [Int] = recipe.unmarkedBlooms
                blooms[position] = rival[index]
                return (recipe: copy(recipe, unmarkedBlooms: blooms), flower: flower)
            }
            position += 1
        }
        return nil
    }

    /// A recipe after the repair loop and the number of rounds it took.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: GardenRecipe
        /// The repair rounds made, 0 … ``maxRepairs``.
        let rounds: Int
    }

    /// `recipe` after the repair rounds (research D3; see the file header) through the shared
    /// `CurriculumRepair.repaired` with `maxRounds` rounds (default ``maxRepairs``), and the rounds made.
    ///
    /// Deterministic. Cost: at most `maxRounds` + 1 probes (each up to 10 level validations and one solve within
    /// ``workBudget``).
    static func repaired(_ recipe: GardenRecipe,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var aimed: Set<Int> = []
        var rounds: Int = 0
        let settled: Result<GardenRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: GardenRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: GardenRecipe, competitor: [Int]) -> GardenRecipe? in
                guard let rival = Self.setting(current, turnableValues: competitor),
                      let found = Self.aim(current, competitor: rival, aimed: aimed) else { return nil }
                aimed.insert(found.flower)
                rounds += 1
                return found.recipe
            })
        switch settled {
        case .success(let found): return .success(Repaired(recipe: found, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    /// The probe level of `recipe` (research D3): the "sg-key" level at budget 60 whose start is the first one-turn
    /// neighbour of the target that does not solve (turnable lamps in bed order, +1 before −1). Success(nil) when
    /// every neighbour solves; "invalidLevel" for a target of another length or a refusal other than `startSolved`.
    static func probeLevel(_ recipe: GardenRecipe) -> Result<SpectrumGardenLevel?, CurriculumRejection> {
        guard recipe.target.hues.count == recipe.lamps.count else { return .failure(reject("invalidLevel")) }
        for index in turnableIndices(recipe) {
            for direction in [1, -1] {
                var hues: [Int] = recipe.target.hues
                hues[index] = RingTurns.wrapped(hues[index] + direction, count: hueCount)
                do throws(SpectrumGardenError) {
                    return .success(try build(recipe, hues: hues, id: keyID, budget: solveBudget))
                } catch {
                    if error.code != .startSolved { return .failure(reject("invalidLevel")) }
                }
            }
        }
        return .success(nil)
    }

    /// The solving one-turn neighbours of the target as turnable hue vectors (used when every neighbour solves).
    static func neighbourSolutions(_ recipe: GardenRecipe) -> [[Int]] {
        guard let center = goal(recipe) else { return [] }
        var result: [[Int]] = []
        for position in 0..<center.count {
            for direction in [1, -1] {
                var values: [Int] = center
                values[position] = RingTurns.wrapped(values[position] + direction, count: hueCount)
                result.append(values)
            }
        }
        return result
    }

    /// One repair round's probe (research D3; see the file header).
    static func probe(_ recipe: GardenRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        guard let center = goal(recipe) else { return .failure(reject("invalidLevel")) }
        let found: SpectrumGardenLevel?
        switch probeLevel(recipe) {
        case .success(let level): found = level
        case .failure(let rejection): return .failure(rejection)
        }
        guard let level = found else {
            return .success(.ambiguous(goal: center, solutions: neighbourSolutions(recipe)))
        }
        let result: GardenSolverResult
        do {
            result = try SpectrumGardenSolver.solve(level, start: recipe.target, budget: workBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        return probeAnswer(result, goal: center)
    }

    /// The probe's reading of a solve from the target (see the file header): `trivial` without a certificate
    /// "uncertified", with one solving setting `settled`, with more `ambiguous(goal:solutions:)` with the
    /// certificate's solutions; `solved` "targetFails"; `unsolvable` "unsolvable"; `undecided` "undecided".
    static func probeAnswer(_ result: GardenSolverResult,
                            goal: [Int]) -> Result<CurriculumProbe, CurriculumRejection> {
        switch result {
        case .trivial(let witness):
            guard let certificate = witness.certificate else { return .failure(reject("uncertified")) }
            guard witness.solutionCount > 1 else { return .success(.settled) }
            return .success(.ambiguous(goal: goal, solutions: certificate.solutions))
        case .solved:
            return .failure(reject("targetFails"))
        case .unsolvable:
            return .failure(reject("unsolvable"))
        case .undecided:
            return .failure(reject("undecided"))
        }
    }

    // MARK: Start

    /// `recipe` with its start drawn `moves` turns from the target (C9; see the file header): `CurriculumDraw.start`
    /// over the turnable target hues with sizes 12, half widths 6, moves `moves` … `moves` and 64 tries, the ring
    /// distance sum and `physicalJudge` of the probe level; pinned lamps keep their target hue. Nil when the probe
    /// level cannot be built (every neighbour solves) or no try gives a start.
    ///
    /// Deterministic: 64 · m `int` draws at most. Cost: at most 64 judgements plus the probe level's validations.
    static func started(_ recipe: GardenRecipe, moves: Int, random: inout SeededRandom) -> GardenRecipe? {
        guard let center = goal(recipe), case .success(let found) = probeLevel(recipe), let judge = found else {
            return nil
        }
        let sizes: [Int] = Array(repeating: hueCount, count: center.count)
        let widths: [Int] = Array(repeating: halfWidth, count: center.count)
        let drawn: [Int]? = CurriculumDraw.start(
            target: center, sizes: sizes, halfWidths: widths, moves: moves...moves, tries: startTries,
            random: &random,
            distance: { (draw: [Int]) -> Int? in
                guard draw.count == center.count else { return nil }
                var total: Int = 0
                for index in 0..<draw.count {
                    total += RingTurns.distance(from: draw[index], to: center[index], count: hueCount)
                }
                return total
            },
            solves: { (draw: [Int]) -> Bool in
                guard let setting = Light.setting(judge, values: draw) else { return true }
                return Light.physicalJudge(judge, setting) == .solved
            })
        guard let values = drawn, let start = setting(recipe, turnableValues: values) else { return nil }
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
    /// (with its contrast judgements), at most one level validation and one replay.
    public static func accept(_ level: SpectrumGardenLevel, target: GardenSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<GardenWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: SpectrumGardenLevel, target: GardenSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<GardenWitness, CurriculumRejection> {
        guard Light.physicalJudge(level, target) == .solved else { return .failure(reject("targetFails")) }
        let result: GardenSolverResult
        do {
            result = try SpectrumGardenSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: GardenWitness?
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
            summary: { (found: GardenWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: GardenWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return SpectrumGardenReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// The excess of every flower of `level` from `target` (research D4), in flower order: its bloom minus its
    /// incoming transfers minus the target hues of its lamps, mod 12. A target shorter than the lamps reads the
    /// level's hue for each missing lamp.
    ///
    /// 0 exactly for the flowers whose mix at `target` is their bloom: for a recipe level, 0 on every marked flower
    /// and non-zero on every unmarked one. Unchanged by a lamp gauge (a lamp's hue + c, its panes − c) and by a
    /// one-pane flower gauge (a pane + c, its flower's bloom + c); negated by a global negation. Range: any checked
    /// level. Deterministic. Cost: O(panes · lamps).
    public static func excess(_ level: SpectrumGardenLevel, target: GardenSetting) -> [Int] {
        var totals: [Int] = level.blooms
        let pairs: [(lamp: Int, flower: Int)] = Light.paneEnds(level)
        for index in 0..<pairs.count {
            let lamp: Int = pairs[index].lamp
            let hue: Int = lamp < target.hues.count ? target.hues[lamp] : level.lampHues[lamp]
            totals[pairs[index].flower] -= hue + level.panes[index]
        }
        var result: [Int] = []
        for total in totals { result.append(RingTurns.wrapped(total, count: hueCount)) }
        return result
    }

    /// The geometry key of `level` with hidden target `target` (research D4; see the file header): the smallest (as
    /// strings) of the `CanonicalJSON` fingerprints of its 16 key texts {rows, columns, lamps, flowers, pinned,
    /// pattern, excess}. Levels that differ only in id, budget, start or a gauge share it, and so do a board map
    /// (transposing maps of a rectangle included) and a negation of a level; a moved lamp, flower, pin or marked
    /// flower or a changed excess changes it.
    ///
    /// Range: any checked level and setting (a short target reads the level's hues). Deterministic (64 lowercase hex
    /// characters). Cost: 16 images, each O(beds log beds) plus one encoding and one SHA-256 of at most 36 beds.
    public static func geometryKey(_ level: SpectrumGardenLevel, target: GardenSetting) -> String {
        let texts: [KeyText] = keyTexts(level, target: target)
        let plain: KeyText = KeyText(rows: level.rows, columns: level.columns, lamps: level.lamps,
                                     flowers: level.flowers, pinned: level.pinned, pattern: level.pattern,
                                     excess: excess(level, target: target))
        return CanonicalJSON.leastFingerprint(texts) ?? CanonicalJSON.fingerprint(plain)
    }

    /// The key texts of ``geometryKey(_:target:)``: for each symmetry of `grid.symmetries` in order, then on a
    /// rectangle each of ``swapping`` (into the columns × rows grid), the plain image followed by the negated one.
    /// The first text is the level's own. 16 texts for a checked level.
    static func keyTexts(_ level: SpectrumGardenLevel, target: GardenSetting) -> [KeyText] {
        let grid: CellGrid = level.grid
        let base: [Int] = excess(level, target: target)
        var negated: [Int] = []
        for value in base { negated.append(RingTurns.wrapped(-value, count: hueCount)) }
        var result: [KeyText] = []
        for symmetry in grid.symmetries {
            for values in [base, negated] {
                let text: KeyText? = keyText(level, excess: values, rows: level.rows, columns: level.columns,
                                             map: { (bed: Int) -> Int? in grid.image(of: bed, under: symmetry) })
                if let text { result.append(text) }
            }
        }
        if level.rows != level.columns {
            for symmetry in swapping {
                for values in [base, negated] {
                    let text: KeyText? = keyText(
                        level, excess: values, rows: level.columns, columns: level.rows,
                        map: { (bed: Int) -> Int? in grid.transposedImage(of: bed, under: symmetry) })
                    if let text { result.append(text) }
                }
            }
        }
        return result
    }

    /// One key text: `level`'s beds under `map` on a `rows` × `columns` grid, sorted, with `excess` re-listed in the
    /// mapped flower order; nil when `map` refuses a bed.
    static func keyText(_ level: SpectrumGardenLevel, excess: [Int], rows: Int, columns: Int,
                        map: (Int) -> Int?) -> KeyText? {
        guard excess.count == level.flowers.count else { return nil }
        var lamps: [Int] = []
        for lamp in level.lamps {
            guard let moved = map(lamp) else { return nil }
            lamps.append(moved)
        }
        var pinned: [Int] = []
        for lamp in level.pinned {
            guard let moved = map(lamp) else { return nil }
            pinned.append(moved)
        }
        var pattern: [Int] = []
        for flower in level.pattern {
            guard let moved = map(flower) else { return nil }
            pattern.append(moved)
        }
        var flowers: [(bed: Int, excess: Int)] = []
        for index in 0..<level.flowers.count {
            guard let moved = map(level.flowers[index]) else { return nil }
            flowers.append((bed: moved, excess: excess[index]))
        }
        flowers.sort { (left: (bed: Int, excess: Int), right: (bed: Int, excess: Int)) -> Bool in
            left.bed < right.bed
        }
        var beds: [Int] = []
        var values: [Int] = []
        for flower in flowers {
            beds.append(flower.bed)
            values.append(flower.excess)
        }
        return KeyText(rows: rows, columns: columns, lamps: lamps.sorted(), flowers: beds, pinned: pinned.sorted(),
                       pattern: pattern.sorted(), excess: values)
    }

    /// The key text of the geometry key: the board, beds, pins, pattern and excess, without id, budget, hues,
    /// transfers, version or flag.
    struct KeyText: Encodable, Equatable {
        let rows: Int
        let columns: Int
        let lamps: [Int]
        let flowers: [Int]
        let pinned: [Int]
        let pattern: [Int]
        let excess: [Int]
    }

    // MARK: Ideas

    /// The ideas a level uses (spec "Ideas"; see the file header): `bloom` always, then `wrap` (from `witness`'s
    /// turns replayed from the level's start), `shared`, `stray`, `pane`, `pinned`, `triple`, `hub` and `crowd` by
    /// their rules, and `aimed` exactly when `repaired`.
    ///
    /// Range: any checked level and any witness (turns of other lamps are skipped). Deterministic. Cost:
    /// O(panes · lamps + moves · lamps).
    public static func ideas(_ level: SpectrumGardenLevel, witness: GardenWitness,
                             repaired: Bool) -> Set<GardenIdea> {
        var result: Set<GardenIdea> = [.bloom]
        var hues: [Int] = level.lampHues
        for move in witness.moves {
            guard let index = level.lamps.firstIndex(of: move.control) else { continue }
            let hue: Int = hues[index]
            if (hue == hueCount - 1 && move.direction == 1) || (hue == 0 && move.direction == -1) {
                result.insert(.wrap)
            }
            hues[index] = RingTurns.stepped(hue, direction: move.direction, count: hueCount)
        }
        let turnable: Set<Int> = Set(level.turnableLamps)
        var lit: [Int] = Array(repeating: 0, count: level.flowers.count)
        var paneCount: [Int] = Array(repeating: 0, count: level.lamps.count)
        for pair in Light.paneEnds(level) {
            paneCount[pair.lamp] += 1
            if turnable.contains(level.lamps[pair.lamp]) { lit[pair.flower] += 1 }
        }
        for index in 0..<level.flowers.count {
            let marked: Bool = level.pattern.contains(level.flowers[index])
            if marked && lit[index] >= 2 { result.insert(.shared) }
            if !marked && lit[index] >= 1 { result.insert(.stray) }
            if lit[index] >= 3 { result.insert(.triple) }
        }
        for transfer in level.panes where transfer != 0 { result.insert(.pane) }
        if !level.pinned.isEmpty { result.insert(.pinned) }
        for index in 0..<level.lamps.count where level.pinned.contains(level.lamps[index]) && paneCount[index] >= 3 {
            result.insert(.hub)
        }
        if repaired { result.insert(.aimed) }
        if turnable.count >= 5 { result.insert(.crowd) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `bloom`, `wrap`; band 1
    /// `shared`, `stray`; band 2 `pane`, `pinned`; band 3 `triple`, `hub`; band 4 `aimed`, `crowd`.
    /// Deterministic. Cost: O(1).
    static func introduction(of idea: GardenIdea) -> Int {
        switch idea {
        case .bloom, .wrap: 0
        case .shared, .stray: 1
        case .pane, .pinned: 2
        case .triple, .hub: 3
        case .aimed, .crowd: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<GardenIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: GardenIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its settled recipe (with its drawn start) and witness.
    struct Accepted: Sendable {
        let recipe: GardenRecipe
        let witness: GardenWitness
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest (no clock, no system random
    /// source, no file input). Cost: the sum of the band compilations plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``GardenCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: GardenCurriculumManifest)
        throws(GardenCurriculumError) -> SpectrumGardenCurriculum {
        let joined: (entries: [GardenCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: GardenCurriculumError.self,
                band: { (band: Int) throws(GardenCurriculumError)
                    -> (entries: [GardenCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: GardenCurriculumEntry) -> String in
                    Self.geometryKey(entry.level, target: entry.target)
                },
                position: { (entry: GardenCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return SpectrumGardenCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                        rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier, palette and variety exactly as in
    /// ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on
    /// the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation, up to ``maxRepairs`` + 1 probe solves, one start
    /// draw, one acceptance solve and one geometry key (16 images), plus the authored checks, the final builds and one
    /// variety plan of the manifest.
    /// - Throws: ``GardenCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``GardenCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``GardenCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses
    ///   (its refused field's reason code), whose repair fails (the rejection key) or takes another number of rounds
    ///   than its idea allows ("repair"), that fails acceptance (the rejection key), that uses an idea introduced
    ///   after its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``GardenCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: GardenCurriculumManifest,
                                   band: Int) throws(GardenCurriculumError) -> [GardenCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: GardenCurriculumManifest, band: Int
    ) throws(GardenCurriculumError) -> (entries: [GardenCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: GardenBandShape = manifest.shapes[band]
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: GardenCurriculumManifest.perBand,
            authored: GardenCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: shape.attempts, seed: manifest.seed, as: GardenCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(GardenCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let entries: [GardenCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe (see the file header): the "sg-key" level at budget 60 (its reason code), the repair
    /// loop with exactly 1 round for the idea `aimed` and none otherwise ("repair"; a failed loop its rejection key),
    /// the repaired level, acceptance with moves 1 … 56 and its own slack, its ideas against `band` ("untaught"), and
    /// records its geometry key and fingerprint in `seen` (a known one: "duplicate"). The band shape is never
    /// consulted. Returns the repaired recipe and its witness.
    @discardableResult
    static func checkAuthored(_ recipe: GardenRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(GardenCurriculumError) -> Accepted {
        do throws(SpectrumGardenError) {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let fixed: Repaired
        switch repaired(recipe) {
        case .success(let found): fixed = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let rounds: Int = recipe.idea == .aimed ? 1 : 0
        guard fixed.rounds == rounds else { throw .recipe(index: index, reason: "repair") }
        let level: SpectrumGardenLevel
        do throws(SpectrumGardenError) {
            level = try Self.level(from: fixed.recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: GardenWitness
        switch accept(level, target: recipe.target, moves: authoredMoves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level, witness: witness, repaired: fixed.rounds > 0), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(level, target: recipe.target)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return Accepted(recipe: fixed.recipe, witness: witness)
    }

    /// One generation attempt for band `band` (see the file header): generate, repair, start, build, accept, the
    /// move-count check, the idea check and the duplicate check; the candidate (order = moves, fingerprint of the
    /// "sg-key" level at budget 60, key the geometry key) or the rejection key.
    static func candidate(_ shape: GardenBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: GardenRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(draft) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let drawn: Int = random.int(shape.moves)
        guard let recipe = started(fixed.recipe, moves: drawn, random: &random) else {
            return .failure(reject("noCandidate"))
        }
        let level: SpectrumGardenLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: GardenWitness
        switch accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard witness.moveCount == drawn else { return .failure(reject("turnsMismatch")) }
        guard isTaught(ideas(level, witness: witness, repaired: fixed.rounds > 0), band: band) else {
            return .failure(reject("untaught"))
        }
        let key: String = geometryKey(level, target: recipe.target)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        return .success(CurriculumCandidate(value: Accepted(recipe: recipe, witness: witness),
                                            order: witness.moveCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids sg-001 …, final budgets moves + slack, world, tier,
    /// witness fields, palette and variety. The witness found on the "sg-key" level is the witness of the final level:
    /// the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: GardenCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(GardenCurriculumError) -> [GardenCurriculumEntry] {
        let perBand: Int = GardenCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [GardenCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: GardenRecipe = ordered[position].recipe
            let witness: GardenWitness = ordered[position].witness
            let level: SpectrumGardenLevel
            do throws(SpectrumGardenError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: witness.moveCount + recipe.slack)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            let world: Int = index / 10 + 1
            entries.append(GardenCurriculumEntry(
                index: index, band: band, world: world, tier: world,
                authored: position < GardenCurriculumManifest.authoredPerBand, level: level, target: witness.target,
                turns: witness.moves, moveCount: witness.moveCount, solutionCount: witness.solutionCount,
                work: witness.work, contrast: witness.contrast, idea: recipe.idea, note: recipe.note,
                palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// `level` with another budget (nil when the budget is refused).
    static func rebudgeted(_ level: SpectrumGardenLevel, budget: Int) -> SpectrumGardenLevel? {
        try? SpectrumGardenLevel(version: level.version, id: level.id, rows: level.rows, columns: level.columns,
                                 lamps: level.lamps, flowers: level.flowers, lampHues: level.lampHues,
                                 pinned: level.pinned, blooms: level.blooms, pattern: level.pattern,
                                 panes: level.panes, budget: budget, certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g13", palettes meadow, dawn, dusk, aurora and
    /// moonlight; petalGlow 0.8 … 1.2 (bloom glow), paneTint 0.85 … 1.15 (glass tint strength), lightPace 0.9 … 1.1
    /// (light tube pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g13", palettes: ["meadow", "dawn", "dusk", "aurora", "moonlight"],
                                   ranges: [VarietyRange(name: "petalGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "paneTint", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "lightPace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
