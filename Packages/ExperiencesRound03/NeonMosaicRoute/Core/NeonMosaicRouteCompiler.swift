// NeonMosaicRouteCompiler — feature R03-G12-03 T-R03G1203-010, 017 and 021 (agent C) (FR-R03G1203-001 … 009, 011,
// 012; SC-R03G1203-001 … 003, 005, 007; spec clarifications 2 … 5 and the clarify session; research D2 … D6; contract
// specs/r03-g12-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Neon Mosaic Route
// curriculum: the exact level of a recipe, the route-first seeded generator of a band shape from a hidden target, the
// uniqueness pin repair, the start walk, the acceptance checks through the shared `CurriculumAcceptance.accept`, the
// geometry key over the exact images of a level, the ideas a level uses and the deterministic compilation of a
// manifest (or one band of it) through the shared `CurriculumBandAssembly`. Modelled on Sinewave Sculptor's compiler
// (R03-G11-03); the repair loop, the domain-index vector, the competitor pick, the acceptance verdict, the idea gate,
// the least fingerprint, the band driver, the board symmetries (`CellGrid.symmetries`, `image(of:under:)`) and the
// walk (`PuzzleWalk.walk`) are the shared VisualCore steps, never a copy. The route draw and the pin repair are game
// rules (the wave's fork condition and the hue arrangement) and stay here.
//
// Generation (research D2, changes G1 … G4), every draw from the given `SeededRandom` in this fixed order: (1) the
// board size, `int(0 … sizes − 1)`; (2) the wall count w, `int(lo … hi)` with lo the shape's lowest wall count and hi
// its highest, at most rows · columns − 2 (lo above hi: "noRoute" before any later draw); (3) the source square,
// `int(0 … rows · columns − 1)`; (4) δ, `int(0 … deltas − 1)`; (5) the route of rows · columns − w squares,
// ``NeonMosaicRouteCompiler/route(_:source:length:delta:random:)`` (nil: "noRoute"), the squares it misses becoming
// the walls; (6) the start hue h0 = `int(0 … 11)`, the k-th route square getting hue h0 + k · δ mod 12; (7) the movable
// count m = `int(movable)`, the extra pins open − 1 − m inside the shape's extra-pin range (else "movable"); (8) the
// movable region: a first square `int(0 … n − 1)` of the n open non-source squares (ascending), then while it holds
// fewer than m squares one square `int(0 … f − 1)` of its frontier (the f open non-source squares outside it beside
// one inside it, ascending; an empty frontier is "movable"); every other open square is pinned; (9) more distinct
// arrangements of the movable target hues than the shape allows: "space"; (10) the "nm-key" level of the target at
// budget 60 must validate and `physicalJudge` must solve the target ("targetFails"; the route rule guarantees it). The
// draft has start = target, slack the shape's, no idea and no note.
//
// Route (research D2, G1 and G2): a randomized depth-first search from the source over `CellGrid.neighbours(of:)`,
// each square's neighbours shuffled when the square joins the path (Fisher–Yates from the back, index i swapped with
// `int(0 … i)`). Square j (the path index it would take) is refused when it is already on the path or when an earlier
// path square i < j − 1 is beside it with (j − 1 − i) mod p = 0, p = 12 / gcd(δ, 12): then square i would hold the hue
// the wave wants after square j − 1 and, still unlit, would fork the wave there. The search ends at the wanted length,
// or with nil when the search space is exhausted or a further square would exceed 2,000 expansions (the source is the
// first). A route obeying the rule is followed exactly by the wave of its target hues: at path square j − 1 the only
// unlit neighbour of the wanted hue is square j.
//
// Repair (research D3): `CurriculumRepair.repaired` with at most 8 rounds; the probe builds the "nm-key" level of the
// target at budget 60 ("invalidLevel") and solves it from the target within the work budget ("invalidLevel" when the
// solver throws); `trivial` without a certificate is "uncertified", with one solving arrangement `settled`, with more
// `ambiguous(goal: the target's domain-index vector, solutions: the certificate's solutions in entry order)`; `solved`
// (the target does not solve) is "targetFails", `stranded` and `unsolvable` "unsolvable", `undecided` "undecided". The
// repair pins the first movable square (in `NeonMosaicRouteWave.variables` order) whose competitor hue differs from the
// target's; nil, so "ambiguous", when none differs or fewer than the band's movable minimum would remain.
//
// Start (G5): a walk length `int(walk)` after the repair, then ``NeonMosaicRouteCompiler/walked(_:steps:random:)``:
// `PuzzleWalk.walk` from the target over the puzzle of the repaired "nm-key" level and `PuzzleReplay.replayed` of it
// (nil: "walk").
//
// Acceptance (spec clarification 4; clarify Q2): `physicalJudge` solves the target ("targetFails", before any solve);
// `NeonMosaicRouteSolver.solve` from the level's start with the 4,000,000 work budget (a thrown `MosaicSolverError` is
// "invalidLevel"); then `CurriculumAcceptance.accept` with kind `solved` and the witness, or `trivial`, `unsolvable`
// (also for `stranded`, a generator fault) or `undecided` without; summary certified, unique, target match, swap
// count, contrast; largest budget 60; the replay `NeonMosaicRouteReplay.verify` on the level rebuilt with budget swaps
// + slack ("unverified" when the rebuild is refused). The candidate step adds "noRoute", "movable", "space" and
// "targetFails" (generate), "ambiguous", "uncertified", "invalidLevel", "unsolvable" and "undecided" (repair), "walk",
// "invalidLevel" (the walked level), then "untaught" (`CurriculumIdeas.isTaught`) and "duplicate" (the geometry key or
// the fingerprint of the "nm-key" level at budget 60 already seen).
//
// Geometry key (research D4): `CanonicalJSON.leastFingerprint` over the key texts {rows, columns, walls, δ, source,
// hues, pinned} of the images of the level rebuilt with id "nm-key", budget 60 and the target as hues: for each
// symmetry of `grid.symmetries` (8 on a square board, else 4), each hue shift c = 0 … 11 and each of (plain, negated
// with δ → 12 − δ), the walls, source and pins mapped through `CellGrid.image(of:under:)` and sorted, and the hues
// re-listed in the row-major order of the mapped open squares as (±h + c) mod 12. At most 192 images; the key level
// itself first. Every map keeps adjacency, so the set of solving arrangements maps onto itself (spec clarification,
// exact symmetries). Id, budget, start, version and `certifiedImpossible` are not part of the key.
//
// Ideas (spec "Ideas"): `swap` by every level; `pin` a pinned square other than the source; `wall` at least one wall;
// `stride` δ other than 1 and 11; `echo` a hue on two or more open squares; `backward` δ above 6; `bigBoard` 16 or more
// open squares; `crowd` 7 or more movable squares; `maze` 3 or more walls; never `practice`. Introduced (band indices
// 0 … 4): band 0 `swap`, `pin`; band 1 `wall`, `stride`; band 2 `echo`, `backward`; band 3 `bigBoard`, `crowd`; band 4
// `maze`, `practice`.
//
// Compilation (clarifications 3, 5): per band `CurriculumBandAssembly.assemble` with the 2 authored recipes first in
// written order (checked with moves 1 … 60 and their own slack, never repaired and never against the band shape, then
// the idea and duplicate checks; refused with `recipe(index:reason:)`), then the 18 generated levels of the shared
// filler (seeds from the manifest seed by the global level index, then by the attempt; sorted by (swaps, fingerprint of
// the "nm-key" level)); ids nm-001 … nm-100 (`CurriculumText.levelID`); final budget swaps + slack; world index / 10 +
// 1 and tier equal to the world; palette and variety from `LevelVarietyPlanner.planCurriculum` over all levels of the
// manifest, so `compileBand` depends only on the manifest and the band index; `compile` joins the bands through
// `CurriculumBandAssembly.joinBands`, which refuses a geometry key repeated across bands. Integers only in the rules;
// no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Neon Mosaic Route level compiler (see the file header for the rules). Pure and deterministic.
public enum NeonMosaicRouteCompiler {
    typealias Level = NeonMosaicRouteLevel
    typealias Wave = NeonMosaicRouteWave

    /// The solver work budget per solve: 4,000,000 search nodes plus discovered arrangements
    /// (`NeonMosaicRouteSolver.defaultBudget`).
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds (pins) per candidate: 8.
    static let maxRepairs: Int = 8
    /// The most route expansions (squares joining the search path, the source included) per route: 2,000.
    static let routeSteps: Int = 2_000
    /// The id of the solve and key levels: "nm-key".
    static let keyID: String = "nm-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "nm"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget).
    static let solveBudget: Int = 60
    /// The hues of the ring: 12.
    static let hueCount: Int = 12

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its size, walls, δ, source, pins and start hues as given.
    /// The target is not read (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation,
    /// O(squares log squares).
    /// - Throws: the first ``NeonMosaicRouteError`` of the level initializer.
    public static func level(from recipe: MosaicRecipe, id: String,
                             budget: Int) throws(NeonMosaicRouteError) -> NeonMosaicRouteLevel {
        try NeonMosaicRouteLevel(id: id, rows: recipe.rows, columns: recipe.columns, walls: recipe.walls,
                                 delta: recipe.delta, source: recipe.source, hues: recipe.start.hues,
                                 pinned: recipe.pinned, budget: budget)
    }

    /// The "nm-key" level of `recipe` at budget 60 with the target as its hues (the probe, walk and key level).
    static func keyLevel(_ recipe: MosaicRecipe) throws(NeonMosaicRouteError) -> NeonMosaicRouteLevel {
        try NeonMosaicRouteLevel(id: keyID, rows: recipe.rows, columns: recipe.columns, walls: recipe.walls,
                                 delta: recipe.delta, source: recipe.source, hues: recipe.target.hues,
                                 pinned: recipe.pinned, budget: solveBudget)
    }

    /// The "nm-key" level of `level` at budget 60 with `target` as its hues; nil when the level rules refuse it.
    static func keyLevel(_ level: NeonMosaicRouteLevel, target: MosaicArrangement) -> NeonMosaicRouteLevel? {
        try? NeonMosaicRouteLevel(id: keyID, rows: level.rows, columns: level.columns, walls: level.walls,
                                  delta: level.delta, source: level.source, hues: target.hues, pinned: level.pinned,
                                  budget: solveBudget)
    }

    // MARK: Route

    /// A route of `length` squares from `source` that the wave of its δ-stepped hues follows (research D2; see the
    /// file header): consecutive squares orthogonal neighbours, squares distinct, no square j beside an earlier route
    /// square i < j − 1 with (j − 1 − i) mod p = 0 for p = 12 / gcd(δ, 12). Nil when the depth-first search is
    /// exhausted or would exceed ``routeSteps`` expansions, or for a source outside the grid, a length outside
    /// 1 … squares or δ outside 1 … 11 (those before any draw). A length of 1 gives `[source]` without a draw.
    ///
    /// Deterministic: the same grid, arguments and generator state give the same route and leave the same state; the
    /// neighbours of a square are shuffled (one `int` draw per neighbour but the first) when it joins the path. Cost:
    /// at most 2,000 expansions, each O(length · 4) for the fork rule.
    public static func route(_ grid: CellGrid, source: Int, length: Int, delta: Int,
                             random: inout SeededRandom) -> [Int]? {
        guard grid.contains(source), length >= 1, length <= grid.count,
              Level.deltaRange.contains(delta) else { return nil }
        if length == 1 { return [source] }
        let cycle: Int = period(delta)
        var path: [Int] = [source]
        var onPath: [Bool] = Array(repeating: false, count: grid.count)
        onPath[source] = true
        var options: [[Int]] = [shuffledNeighbours(grid, source, random: &random)]
        var next: [Int] = [0]
        var expansions: Int = 1
        while !path.isEmpty {
            let depth: Int = path.count - 1
            guard next[depth] < options[depth].count else {
                onPath[path[depth]] = false
                path.removeLast()
                options.removeLast()
                next.removeLast()
                continue
            }
            let square: Int = options[depth][next[depth]]
            next[depth] += 1
            if onPath[square] || refuses(grid, path: path, square: square, period: cycle) { continue }
            guard expansions < routeSteps else { return nil }
            expansions += 1
            path.append(square)
            onPath[square] = true
            if path.count == length { return path }
            options.append(shuffledNeighbours(grid, square, random: &random))
            next.append(0)
        }
        return nil
    }

    /// The hue period of δ: 12 / gcd(δ, 12) (12 for δ 1, 5, 7, 11; 6, 4, 3, 2 for δ sharing 2, 3, 4, 6 with 12).
    /// Range: δ 1 … 11 (any other value is reduced mod 12; 0 gives 1). Deterministic. Cost: O(log 12).
    static func period(_ delta: Int) -> Int {
        var a: Int = ((delta % hueCount) + hueCount) % hueCount
        var b: Int = hueCount
        while a != 0 {
            let rest: Int = b % a
            b = a
            a = rest
        }
        return hueCount / b
    }

    /// Whether the fork rule refuses `square` as the next square of `path` (path index j = `path.count`): some earlier
    /// path square i < j − 1 is beside it with (j − 1 − i) mod `period` = 0. Cost: O(j · 4).
    static func refuses(_ grid: CellGrid, path: [Int], square: Int, period: Int) -> Bool {
        let index: Int = path.count
        guard index >= 2, period >= 1 else { return false }
        let around: [Int] = grid.neighbours(of: square)
        for earlier in 0..<(index - 1) where (index - 1 - earlier) % period == 0 && around.contains(path[earlier]) {
            return true
        }
        return false
    }

    /// The neighbours of `square` (`CellGrid.neighbours(of:)`, east, south, west, north) shuffled by Fisher–Yates
    /// from the back: index i (from the last down to 1) swapped with `int(0 … i)`.
    static func shuffledNeighbours(_ grid: CellGrid, _ square: Int, random: inout SeededRandom) -> [Int] {
        var items: [Int] = grid.neighbours(of: square)
        var index: Int = items.count - 1
        while index > 0 {
            items.swapAt(index, random.int(0...index))
            index -= 1
        }
        return items
    }

    // MARK: Generation

    /// A random draft within `shape` (research D2; see the file header), drawing only from `random` in a fixed order:
    /// the recipe with start = target, slack the shape's, no idea and no note, or the first rejection ("noRoute",
    /// "movable", "space" or "targetFails").
    ///
    /// The open squares are the route's (connected, the route Hamiltonian over them), the target's hues step by δ
    /// along the route and `physicalJudge` solves it, the movable squares form one connected region without the
    /// source, the pins (sorted) hold the source and every other open square, and the movable target hues have at
    /// most the shape's arrangement count. Deterministic: the same shape and generator state give the same result
    /// and leave the same state. Cost: one route search (at most 2,000 expansions), O(squares²) for the region, one
    /// level validation and one wave.
    public static func generate(_ shape: MosaicBandShape,
                                random: inout SeededRandom) -> Result<MosaicRecipe, CurriculumRejection> {
        guard !shape.sizes.isEmpty, !shape.deltas.isEmpty else { return .failure(reject("noRoute")) }
        // (1) Size; (2) wall count; (3) source; (4) δ.
        let size: MosaicBoardSize = shape.sizes[random.int(0...(shape.sizes.count - 1))]
        guard let grid = CellGrid(rows: size.rows, columns: size.columns) else { return .failure(reject("noRoute")) }
        let lowest: Int = max(0, shape.walls.lowerBound)
        let highest: Int = min(shape.walls.upperBound, grid.count - Level.minOpenSquares)
        guard lowest <= highest else { return .failure(reject("noRoute")) }
        let wallCount: Int = random.int(lowest...highest)
        let source: Int = random.int(0...(grid.count - 1))
        let delta: Int = shape.deltas[random.int(0...(shape.deltas.count - 1))]
        // (5) Route; walls the squares it misses.
        guard let path = route(grid, source: source, length: grid.count - wallCount, delta: delta,
                               random: &random) else { return .failure(reject("noRoute")) }
        let open: [Int] = path.sorted()
        let onRoute: Set<Int> = Set(path)
        var walls: [Int] = []
        for square in 0..<grid.count where !onRoute.contains(square) { walls.append(square) }
        // (6) Target hues along the route.
        let first: Int = random.int(0...(hueCount - 1))
        var board: [Int] = Array(repeating: 0, count: grid.count)
        for index in 0..<path.count { board[path[index]] = (first + index * delta) % hueCount }
        var hues: [Int] = []
        for square in open { hues.append(board[square]) }
        let target: MosaicArrangement = MosaicArrangement(hues: hues)
        // (7) Movable count and extra pins.
        let movableCount: Int = random.int(shape.movable)
        let extra: Int = open.count - 1 - movableCount
        guard movableCount >= 1, extra >= 0, shape.extraPins.contains(extra) else {
            return .failure(reject("movable"))
        }
        // (8) The connected movable region.
        guard let region = drawRegion(grid, open: open, source: source, count: movableCount, random: &random) else {
            return .failure(reject("movable"))
        }
        var pinned: [Int] = []
        var movableHues: [Int] = []
        for square in open {
            if region.contains(square) {
                movableHues.append(board[square])
            } else {
                pinned.append(square)
            }
        }
        // (9) Space.
        guard shape.arrangements >= 1,
              TileArrangements.count(of: movableHues, limit: shape.arrangements) != nil else {
            return .failure(reject("space"))
        }
        // (10) The target solves.
        let recipe: MosaicRecipe = MosaicRecipe(rows: size.rows, columns: size.columns, walls: walls, delta: delta,
                                                source: source, target: target, pinned: pinned, start: target,
                                                slack: shape.slack, idea: nil, note: nil)
        guard let level = try? keyLevel(recipe), Wave.physicalJudge(level, target) == .solved else {
            return .failure(reject("targetFails"))
        }
        return .success(recipe)
    }

    /// Step 8 of the file header: `count` open non-source squares forming one connected region, grown from a drawn
    /// first square by drawn frontier squares (both lists ascending); nil when there are too few squares or the
    /// frontier runs out.
    static func drawRegion(_ grid: CellGrid, open: [Int], source: Int, count: Int,
                           random: inout SeededRandom) -> Set<Int>? {
        var candidates: [Int] = []
        for square in open where square != source { candidates.append(square) }
        guard count >= 1, count <= candidates.count else { return nil }
        var region: Set<Int> = [candidates[random.int(0...(candidates.count - 1))]]
        while region.count < count {
            var frontier: [Int] = []
            for square in candidates where !region.contains(square) {
                for neighbour in grid.neighbours(of: square) where region.contains(neighbour) {
                    frontier.append(square)
                    break
                }
            }
            guard !frontier.isEmpty else { return nil }
            region.insert(frontier[random.int(0...(frontier.count - 1))])
        }
        return region
    }

    // MARK: Repair

    /// `recipe` with one more pin that separates its target from `competitor` (research D3): the first movable square
    /// in ``NeonMosaicRouteWave/variables(_:)`` order whose competitor hue differs from the target's joins the pins
    /// (sorted), keeping its target hue. Nil when the recipe's "nm-key" level is refused, `competitor` does not hold
    /// one hue per open square, no movable hue differs, or fewer than `minimumMovable` movable squares would remain.
    /// The start is kept; the compiler repairs before the walk, while start = target.
    ///
    /// Range: any recipe and arrangement; `minimumMovable` any integer. Deterministic (no random source). Cost: one
    /// level validation and O(squares · walls).
    public static func repair(_ recipe: MosaicRecipe, competitor: MosaicArrangement,
                              minimumMovable: Int) -> MosaicRecipe? {
        guard let level = try? keyLevel(recipe), competitor.hues.count == recipe.target.hues.count else { return nil }
        let variables: [Int] = Wave.variables(level)
        guard variables.count - 1 >= minimumMovable else { return nil }
        for square in variables {
            guard let index = level.openIndex(of: square) else { return nil }
            if competitor.hues[index] != recipe.target.hues[index] {
                let pinned: [Int] = (recipe.pinned + [square]).sorted()
                return MosaicRecipe(rows: recipe.rows, columns: recipe.columns, walls: recipe.walls,
                                    delta: recipe.delta, source: recipe.source, target: recipe.target, pinned: pinned,
                                    start: recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
            }
        }
        return nil
    }

    /// ``repair(_:competitor:minimumMovable:)`` with the competitor given as a domain-index vector of the recipe's
    /// "nm-key" level (``NeonMosaicRouteWave/arrangement(_:values:)``); nil when the level is refused or the vector is
    /// not one of its arrangements.
    static func repair(_ recipe: MosaicRecipe, vector: [Int], minimumMovable: Int) -> MosaicRecipe? {
        guard let level = try? keyLevel(recipe),
              let rival = Wave.arrangement(level, values: vector) else { return nil }
        return repair(recipe, competitor: rival, minimumMovable: minimumMovable)
    }

    /// `recipe` after the repair rounds of the candidate step (research D3; see the file header) through the shared
    /// `CurriculumRepair.repaired` with `maxRounds` rounds (default ``maxRepairs``) and the shape's movable minimum.
    ///
    /// Deterministic. Cost: at most `maxRounds` + 1 level validations and solves within ``workBudget``.
    static func repaired(_ recipe: MosaicRecipe, shape: MosaicBandShape,
                         maxRounds: Int = maxRepairs) -> Result<MosaicRecipe, CurriculumRejection> {
        let minimum: Int = shape.movable.lowerBound
        return CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: MosaicRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: MosaicRecipe, competitor: [Int]) -> MosaicRecipe? in
                Self.repair(current, vector: competitor, minimumMovable: minimum)
            })
    }

    /// One repair round's probe: the "nm-key" level of the target ("invalidLevel"), its solve from the target within
    /// ``workBudget`` ("invalidLevel" when the solver throws), then ``probeAnswer(_:level:target:)``.
    static func probe(_ recipe: MosaicRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        let level: NeonMosaicRouteLevel
        do {
            level = try keyLevel(recipe)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let result: MosaicSolverResult
        do {
            result = try NeonMosaicRouteSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        return probeAnswer(result, level: level, target: recipe.target)
    }

    /// The probe's reading of a solve of the target-as-start level (see the file header): `trivial` without a
    /// certificate "uncertified", with one solving arrangement `settled`, with more `ambiguous` (the target's
    /// ``domainVector(_:_:)``, "targetFails" when it has none, and the certificate's solutions); `solved`
    /// "targetFails"; `stranded` and `unsolvable` "unsolvable"; `undecided` "undecided".
    static func probeAnswer(_ result: MosaicSolverResult, level: NeonMosaicRouteLevel,
                            target: MosaicArrangement) -> Result<CurriculumProbe, CurriculumRejection> {
        switch result {
        case .trivial(let witness):
            guard let certificate = witness.certificate else { return .failure(reject("uncertified")) }
            guard witness.solutionCount > 1 else { return .success(.settled) }
            guard let goal = domainVector(level, target) else { return .failure(reject("targetFails")) }
            return .success(.ambiguous(goal: goal, solutions: certificate.solutions))
        case .solved:
            return .failure(reject("targetFails"))
        case .stranded, .unsolvable:
            return .failure(reject("unsolvable"))
        case .undecided:
            return .failure(reject("undecided"))
        }
    }

    /// The domain-index vector of `arrangement` over ``NeonMosaicRouteWave/variables(_:)`` (each variable's domain
    /// ``NeonMosaicRouteWave/domain(_:)``) through the shared `CurriculumDraw.indices`; nil when the arrangement does
    /// not hold one hue per open square or a movable hue is not in the domain.
    static func domainVector(_ level: NeonMosaicRouteLevel, _ arrangement: MosaicArrangement) -> [Int]? {
        guard arrangement.hues.count == level.hues.count else { return nil }
        let options: [Int] = Wave.domain(level)
        var values: [Int] = []
        var domains: [[Int]] = []
        for square in Wave.variables(level) {
            guard let index = level.openIndex(of: square) else { return nil }
            values.append(arrangement.hues[index])
            domains.append(options)
        }
        return CurriculumDraw.indices(values: values, domains: domains)
    }

    // MARK: Walk

    /// `recipe` with its start moved from the target by `steps` allowed swaps (G5): `PuzzleWalk.walk` from the
    /// target over `NeonMosaicRoutePuzzle` of the recipe's "nm-key" level (adjacent, unpinned, different-hue swaps,
    /// never straight back), the start the `PuzzleReplay.replayed` state. Nil when the level is refused or the walk
    /// is nil (negative steps, or a step without a swap other than the one undoing the last).
    ///
    /// The start keeps the pinned hues and the movable hue multiset of the target. Deterministic: one `int` draw per
    /// step. Cost: one level validation and O(steps · squares · walls · swaps).
    public static func walked(_ recipe: MosaicRecipe, steps: Int, random: inout SeededRandom) -> MosaicRecipe? {
        guard let level = try? keyLevel(recipe) else { return nil }
        let puzzle: NeonMosaicRoutePuzzle = NeonMosaicRoutePuzzle(level: level)
        guard let moves = PuzzleWalk.walk(puzzle, from: recipe.target, steps: steps, random: &random),
              let end = PuzzleReplay.replayed(puzzle, moves: moves, from: recipe.target) else { return nil }
        return MosaicRecipe(rows: recipe.rows, columns: recipe.columns, walls: recipe.walls, delta: recipe.delta,
                            source: recipe.source, target: recipe.target, pinned: recipe.pinned, start: end,
                            slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The idea and duplicate checks need the
    /// band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any arrangement (one `physicalJudge` does not solve is "targetFails", before
    /// any solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay:
    /// "unverified"). Deterministic. Cost: one wave, one solve from the level's start within ``workBudget`` (with its
    /// contrast judgements), at most one level validation and one replay.
    public static func accept(_ level: NeonMosaicRouteLevel, target: MosaicArrangement, moves: ClosedRange<Int>,
                              slack: Int) -> Result<MosaicWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: NeonMosaicRouteLevel, target: MosaicArrangement, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<MosaicWitness, CurriculumRejection> {
        guard Wave.physicalJudge(level, target) == .solved else { return .failure(reject("targetFails")) }
        let result: MosaicSolverResult
        do {
            result = try NeonMosaicRouteSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: MosaicWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial:
            witness = nil
            kind = .trivial
        case .stranded, .unsolvable:
            witness = nil
            kind = .unsolvable
        case .undecided:
            witness = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: MosaicWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.swapCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: MosaicWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.swapCount + slack) else { return false }
                return NeonMosaicRouteReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// The geometry key of `level` with hidden target `target` (research D4; see the file header): the smallest (as
    /// strings) of the `CanonicalJSON` fingerprints of the key texts {rows, columns, walls, δ, source, hues, pinned}
    /// of its ``images(_:target:)``. Levels that differ only in id, budget or start share it, and so do a board
    /// symmetry, a hue shift and a negation (δ → 12 − δ) of a level; a moved wall, pin or source changes it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: at most 192 images, each one level validation, one encoding
    /// and one SHA-256 of at most 36 squares. When the "nm-key" level of `target` is refused (a target of another
    /// length), the fingerprint of the key text of `level` itself.
    public static func geometryKey(_ level: NeonMosaicRouteLevel, target: MosaicArrangement) -> String {
        var texts: [KeyText] = []
        for image in images(level, target: target) { texts.append(keyText(image)) }
        return CanonicalJSON.leastFingerprint(texts) ?? CanonicalJSON.fingerprint(keyText(level))
    }

    /// The exact images of `level` with hidden target `target` (research D4; see the file header): for each symmetry
    /// of `grid.symmetries` in order, each hue shift c = 0 … 11 and each of (plain, negated), the "nm-key" level at
    /// budget 60 whose walls, source and pins are the mapped squares (sorted) and whose hues, listed in row-major
    /// order of the mapped open squares, are (±h + c) mod 12 of the target hue h, with δ (plain) or 12 − δ (negated).
    /// Image k is (symmetry k / 24, shift (k / 2) mod 12, negated when k is odd); image 0 is the "nm-key" level of the
    /// target itself. Every image is a checked level (each map keeps adjacency, the open region, the pinned source
    /// and the arrangement count).
    ///
    /// Range: any checked level; empty when its "nm-key" level of `target` is refused. Deterministic. Cost: 96 (4
    /// symmetries) or 192 (8) level validations, O(squares log squares) each.
    public static func images(_ level: NeonMosaicRouteLevel,
                              target: MosaicArrangement) -> [NeonMosaicRouteLevel] {
        guard let key = keyLevel(level, target: target) else { return [] }
        var result: [NeonMosaicRouteLevel] = []
        for symmetry in key.grid.symmetries {
            for shift in 0..<hueCount {
                for negated in [false, true] {
                    if let mapped = image(key, symmetry: symmetry, shift: shift, negated: negated) {
                        result.append(mapped)
                    }
                }
            }
        }
        return result
    }

    /// One image of ``images(_:target:)``: `level` (its own hues) under `symmetry`, hue shift `shift` and, when
    /// `negated`, the negation; id, budget and flag kept. Nil when the symmetry is not one of the board's or the level
    /// rules refuse the image (never for a checked level and a listed symmetry).
    static func image(_ level: NeonMosaicRouteLevel, symmetry: GridSymmetry, shift: Int,
                      negated: Bool) -> NeonMosaicRouteLevel? {
        let grid: CellGrid = level.grid
        guard let source = grid.image(of: level.source, under: symmetry) else { return nil }
        var walls: [Int] = []
        for wall in level.walls {
            guard let mapped = grid.image(of: wall, under: symmetry) else { return nil }
            walls.append(mapped)
        }
        var pinned: [Int] = []
        for square in level.pinned {
            guard let mapped = grid.image(of: square, under: symmetry) else { return nil }
            pinned.append(mapped)
        }
        var board: [Int?] = Array(repeating: nil, count: grid.count)
        let open: [Int] = level.openSquares
        for index in 0..<open.count {
            guard let mapped = grid.image(of: open[index], under: symmetry) else { return nil }
            let hue: Int = negated ? -level.hues[index] : level.hues[index]
            board[mapped] = ((hue + shift) % hueCount + hueCount) % hueCount
        }
        var hues: [Int] = []
        for value in board {
            if let value { hues.append(value) }
        }
        return try? NeonMosaicRouteLevel(version: level.version, id: level.id, rows: level.rows,
                                         columns: level.columns, walls: walls.sorted(),
                                         delta: negated ? hueCount - level.delta : level.delta, source: source,
                                         hues: hues, pinned: pinned.sorted(), budget: level.budget,
                                         certifiedImpossible: level.certifiedImpossible)
    }

    /// The key text of the geometry key: the board, δ, source, hues and pins, without id, budget, version or flag.
    struct KeyText: Encodable {
        let rows: Int
        let columns: Int
        let walls: [Int]
        let delta: Int
        let source: Int
        let hues: [Int]
        let pinned: [Int]
    }

    /// The key text of `level`.
    static func keyText(_ level: NeonMosaicRouteLevel) -> KeyText {
        KeyText(rows: level.rows, columns: level.columns, walls: level.walls, delta: level.delta,
                source: level.source, hues: level.hues, pinned: level.pinned)
    }

    // MARK: Ideas

    /// The ideas a level uses (spec "Ideas"; see the file header): `swap` always, then `pin`, `wall`, `stride`,
    /// `echo`, `backward`, `bigBoard`, `crowd` and `maze` by their rules; never `practice`. `echo` reads the level's
    /// hues, whose multiset over the open squares is the target's for every recipe level.
    ///
    /// Range: any checked level. Deterministic. Cost: O(squares log squares).
    public static func ideas(_ level: NeonMosaicRouteLevel) -> Set<MosaicIdea> {
        var result: Set<MosaicIdea> = [.swap]
        if level.pinned.count >= 2 { result.insert(.pin) }
        if !level.walls.isEmpty { result.insert(.wall) }
        if level.delta != 1 && level.delta != 11 { result.insert(.stride) }
        if Set(level.hues).count < level.hues.count { result.insert(.echo) }
        if level.delta > 6 { result.insert(.backward) }
        if level.hues.count >= 16 { result.insert(.bigBoard) }
        if level.hues.count - level.pinned.count >= 7 { result.insert(.crowd) }
        if level.walls.count >= 3 { result.insert(.maze) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"; research D6): band 0 `swap`, `pin`;
    /// band 1 `wall`, `stride`; band 2 `echo`, `backward`; band 3 `bigBoard`, `crowd`; band 4 `maze`, `practice`.
    /// Deterministic. Cost: O(1).
    static func introduction(of idea: MosaicIdea) -> Int {
        switch idea {
        case .swap, .pin: 0
        case .wall, .stride: 1
        case .echo, .backward: 2
        case .bigBoard, .crowd: 3
        case .maze, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<MosaicIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: MosaicIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any pins and its walked start) and witness.
    struct Accepted: Sendable {
        let recipe: MosaicRecipe
        let witness: MosaicWitness
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``MosaicCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: MosaicCurriculumManifest)
        throws(MosaicCurriculumError) -> NeonMosaicRouteCurriculum {
        let joined: (entries: [MosaicCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: MosaicCurriculumError.self,
                band: { (band: Int) throws(MosaicCurriculumError)
                    -> (entries: [MosaicCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: MosaicCurriculumEntry) -> String in
                    Self.geometryKey(entry.level, target: entry.target)
                },
                position: { (entry: MosaicCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return NeonMosaicRouteCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                         rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (swaps,
    /// fingerprint), with global indices, ids, final budgets, world, tier, palette and variety exactly as in
    /// ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation (one route search of at most 2,000 expansions), up to
    /// ``maxRepairs`` + 1 probe solves, one walk, one acceptance solve and one geometry key (at most 192 images), plus
    /// the authored checks, the final builds and one variety plan of the manifest.
    /// - Throws: ``MosaicCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``MosaicCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``MosaicCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses
    ///   (its refused field's reason code), that fails acceptance (the rejection key), that uses an idea introduced
    ///   after its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``MosaicCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: MosaicCurriculumManifest,
                                   band: Int) throws(MosaicCurriculumError) -> [MosaicCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: MosaicCurriculumManifest, band: Int
    ) throws(MosaicCurriculumError) -> (entries: [MosaicCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: MosaicBandShape = manifest.shapes[band]
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: MosaicCurriculumManifest.perBand,
            authored: MosaicCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: shape.attempts, seed: manifest.seed, as: MosaicCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(MosaicCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let entries: [MosaicCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 60 with moves 1 … 60 and its own slack (never repaired; a recipe with more
    /// than one solving arrangement fails as "ambiguous"), then its ideas against `band`, and records its geometry key
    /// and fingerprint in `seen` (a known one: "duplicate"). The band shape is never consulted.
    @discardableResult
    static func checkAuthored(_ recipe: MosaicRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(MosaicCurriculumError) -> Accepted {
        let level: NeonMosaicRouteLevel
        do throws(NeonMosaicRouteError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: MosaicWitness
        switch accept(level, target: recipe.target, moves: 1...solveBudget, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level), band: band) else { throw .recipe(index: index, reason: "untaught") }
        let key: String = geometryKey(level, target: recipe.target)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return Accepted(recipe: recipe, witness: witness)
    }

    /// One generation attempt for band `band` (see the file header): generate, repair, walk, build, accept, the idea
    /// check and the duplicate check; the candidate (order = swaps, fingerprint of the "nm-key" level at budget 60,
    /// key the geometry key) or the rejection key.
    static func candidate(_ shape: MosaicBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: MosaicRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: MosaicRecipe
        switch repaired(draft, shape: shape) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let steps: Int = random.int(shape.walk)
        guard let recipe = walked(fixed, steps: steps, random: &random) else { return .failure(reject("walk")) }
        let level: NeonMosaicRouteLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: MosaicWitness
        switch accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level), band: band) else { return .failure(reject("untaught")) }
        let key: String = geometryKey(level, target: recipe.target)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        return .success(CurriculumCandidate(value: Accepted(recipe: recipe, witness: witness),
                                            order: witness.swapCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids nm-001 …, final budgets swaps + slack, world, tier,
    /// witness fields, palette and variety. The witness found on the "nm-key" level is the witness of the final level:
    /// the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: MosaicCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(MosaicCurriculumError) -> [MosaicCurriculumEntry] {
        let perBand: Int = MosaicCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [MosaicCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: MosaicRecipe = ordered[position].recipe
            let witness: MosaicWitness = ordered[position].witness
            let level: NeonMosaicRouteLevel
            do throws(NeonMosaicRouteError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: witness.swapCount + recipe.slack)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            let world: Int = index / 10 + 1
            entries.append(MosaicCurriculumEntry(
                index: index, band: band, world: world, tier: world,
                authored: position < MosaicCurriculumManifest.authoredPerBand, level: level, target: witness.target,
                swaps: witness.swaps, swapCount: witness.swapCount, solutionCount: witness.solutionCount,
                work: witness.searchWork, states: witness.states, contrast: witness.contrast, idea: recipe.idea,
                note: recipe.note, palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// `level` with another budget (nil when the budget is refused).
    static func rebudgeted(_ level: NeonMosaicRouteLevel, budget: Int) -> NeonMosaicRouteLevel? {
        try? NeonMosaicRouteLevel(version: level.version, id: level.id, rows: level.rows, columns: level.columns,
                                  walls: level.walls, delta: level.delta, source: level.source, hues: level.hues,
                                  pinned: level.pinned, budget: budget,
                                  certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g12", palettes neon, ultraviolet, aurora, ember and
    /// glacier; glassGlow 0.8 … 1.2 (tile glow), tubeWidth 0.85 … 1.15 (light tube width), waveSpeed 0.9 … 1.1 (wave
    /// pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g12", palettes: ["neon", "ultraviolet", "aurora", "ember", "glacier"],
                                   ranges: [VarietyRange(name: "glassGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "tubeWidth", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "waveSpeed", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
