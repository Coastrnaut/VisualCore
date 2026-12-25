// NeonMosaicRouteCompilerTests — feature R03-G12-03 T-R03G1203-009, 016, 021 (unit part) and 024 (agent C)
// (FR-R03G1203-001 … 009, 012; SC-R03G1203-001 … 003, 005, 007; spec §Counterexamples, research D2 … D6). The
// compiler's exact level of a recipe and its refusals; the fork-aware route on 3 × 4 and 4 × 4 boards for every
// standard δ; generation from every standard band shape with every rule restated and checked independently, and its
// determinism; the walk; every acceptance verdict a real level reaches; the four spec counterexamples with the spec's
// numbers (CX1 the δ-6 snake, CX2 the two-solution target one pin repairs, CX3 the half-turned and negated copy, CX4
// the walk longer than the distance); every image of three levels against the solver; the repair and its limits; the
// geometry key; the ideas and their introduction; and the compilation of a small five-band manifest (the catalog
// equals the concatenation of its bands, ids, budgets, worlds, brute-force uniqueness) with its authored and
// cross-band refusals.
//
// The expectations are restated from the rules, not from the compiler: board symmetries from row and column
// arithmetic (the contract's formulas), hue maps as (±h + c) mod 12, routes checked by their own adjacency and period
// arithmetic, uniqueness by brute force over every arrangement (`MosaicFixtures.plainArrangements`) with
// `physicalJudge`. The small manifest's authored recipes are 2 × 3 boards with δ 1 whose two movable squares are
// consecutive route squares a, a + 1 with a ≥ 1: their exchange needs route squares a − 1 and a + 1, two squares of
// one colour of the board's chessboard colouring, to be neighbours, which they never are, so the target is the only
// solving arrangement of the two, one swap away, and that swap is the contrast. Its generated bands differ in a
// key-invariant feature (movable count, δ pair {1, 11} or {5, 7}, wall count), so no key repeats across them. Seeds
// derive from one fixed constant (`SeedDerivation`); no clock, no system random source. Loops, not nested literals,
// build the expectations. Search work is printed, never asserted beyond a decrease.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

@Suite struct NeonMosaicRouteCompilerTests {
    typealias Compiler = NeonMosaicRouteCompiler
    typealias Level = NeonMosaicRouteLevel
    typealias Wave = NeonMosaicRouteWave
    typealias Manifest = MosaicCurriculumManifest

    /// The seed every draw of this suite derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x4E4D_434F_4D50_494C, label: "nm-compiler-tests")

    // MARK: Building blocks

    /// The swap of squares `first` < `second`.
    static func pair(_ first: Int, _ second: Int) -> CellPair { CellPair(first: first, second: second) }

    /// A recipe of the given parts (start defaults to the target), slack 4.
    static func recipe(rows: Int, columns: Int, walls: [Int] = [], delta: Int, source: Int, target: [Int],
                       pinned: [Int], start: [Int]? = nil, slack: Int = 4, idea: MosaicIdea? = nil,
                       note: String? = nil) -> MosaicRecipe {
        MosaicRecipe(rows: rows, columns: columns, walls: walls, delta: delta, source: source,
                     target: MosaicArrangement(hues: target), pinned: pinned,
                     start: MosaicArrangement(hues: start ?? target), slack: slack, idea: idea, note: note)
    }

    /// The hues, in row-major order of the open squares (the route's squares), of hue `first` + k · δ on the k-th
    /// square of `path` on a board of `count` squares.
    static func routeHues(_ path: [Int], count: Int, delta: Int, first: Int) -> [Int] {
        var board: [Int?] = Array(repeating: nil, count: count)
        for index in 0..<path.count { board[path[index]] = (first + index * delta) % 12 }
        var hues: [Int] = []
        for value in board {
            if let value { hues.append(value) }
        }
        return hues
    }

    /// The 2 × 3 recipe of route `path` (δ 1, hues `first` + k), movable squares path[a] and path[a + 1] (every other
    /// square pinned), the start the target with those two hues exchanged.
    static func strip(_ path: [Int], swapAt a: Int, first: Int, idea: MosaicIdea? = nil,
                      note: String? = nil) -> MosaicRecipe {
        let target: [Int] = routeHues(path, count: 6, delta: 1, first: first)
        var start: [Int] = target
        start.swapAt(path[a], path[a + 1])
        var pinned: [Int] = []
        for square in 0..<6 where square != path[a] && square != path[a + 1] { pinned.append(square) }
        return recipe(rows: 2, columns: 3, delta: 1, source: path[0], target: target, pinned: pinned, start: start,
                      idea: idea, note: note)
    }

    /// The four route classes of the 2 × 3 board used by the authored recipes.
    static let pathA: [Int] = [0, 1, 2, 5, 4, 3]
    static let pathB: [Int] = [0, 3, 4, 1, 2, 5]
    static let pathC: [Int] = [0, 3, 4, 5, 2, 1]
    static let pathD: [Int] = [1, 0, 3, 4, 5, 2]

    /// A shape (defaults: band 1 of the small manifest).
    static func shape(name: String = "small", sizes: [MosaicBoardSize] = [MosaicBoardSize(rows: 3, columns: 3)],
                      walls: ClosedRange<Int> = 0...0, deltas: [Int] = [1], movable: ClosedRange<Int> = 3...3,
                      extraPins: ClosedRange<Int> = 5...5, arrangements: Int = 24, walk: ClosedRange<Int> = 1...3,
                      moves: ClosedRange<Int> = 1...3, slack: Int = 4, ideas: Set<MosaicIdea> = [.swap, .pin],
                      attempts: Int = 200) -> MosaicBandShape {
        MosaicBandShape(name: name, sizes: sizes, walls: walls, deltas: deltas, movable: movable,
                        extraPins: extraPins, arrangements: arrangements, walk: walk, moves: moves, slack: slack,
                        ideas: ideas, attempts: attempts)
    }

    // MARK: Fixed recipes of the spec

    /// Counterexample 2: 3 × 3, δ 11, source 6, target hues 2 1 8 / 3 0 9 / 4 11 10, pins 2 and 6; 2 solving
    /// arrangements.
    static let cx2Hues: [Int] = [2, 1, 8, 3, 0, 9, 4, 11, 10]
    static let cx2Competitor: [Int] = [10, 9, 8, 11, 0, 1, 4, 3, 2]
    static var cx2: MosaicRecipe {
        recipe(rows: 3, columns: 3, delta: 11, source: 6, target: cx2Hues, pinned: [2, 6])
    }

    /// Counterexample 2 with its start one swap (squares 0 and 1) from the target: still two solving arrangements.
    static var cx2Walked: MosaicRecipe {
        var start: [Int] = cx2Hues
        start.swapAt(0, 1)
        return recipe(rows: 3, columns: 3, delta: 11, source: 6, target: cx2Hues, pinned: [2, 6], start: start)
    }

    /// Counterexample 3: 3 × 4, wall 0, δ 1, source 1, start hues 0 1 2 / 7 10 9 3 / 8 6 5 4, pins 1 2 3 7 9 10 11.
    /// Its one solution (the route 1 2 3 7 11 10 9 8 4 5 6) holds 8 9 10 on squares 4 5 6 and 7 on square 8.
    static let cx3Start: [Int] = [0, 1, 2, 7, 10, 9, 3, 8, 6, 5, 4]
    static let cx3Target: [Int] = [0, 1, 2, 8, 9, 10, 3, 7, 6, 5, 4]
    static var cx3: MosaicRecipe {
        recipe(rows: 3, columns: 4, walls: [0], delta: 1, source: 1, target: cx3Target,
               pinned: [1, 2, 3, 7, 9, 10, 11], start: cx3Start)
    }

    /// Counterexample 4: 3 × 4, δ 1, source 2, target hues 6 7 10 11 / 5 8 9 0 / 4 3 2 1, pins 2 3 4 6 7 10 11, and
    /// the spec's 4-swap walk.
    static let cx4Target: [Int] = [6, 7, 10, 11, 5, 8, 9, 0, 4, 3, 2, 1]
    static var cx4: MosaicRecipe {
        recipe(rows: 3, columns: 4, delta: 1, source: 2, target: cx4Target, pinned: [2, 3, 4, 6, 7, 10, 11])
    }
    static let cx4Walk: [CellPair] = [pair(1, 5), pair(8, 9), pair(0, 1), pair(8, 9)]

    // MARK: Independent symmetries and hue maps

    /// The image of `cell` of a `rows` × `columns` board under `symmetry` (contract formulas, row-major).
    static func mappedCell(_ cell: Int, rows: Int, columns: Int, _ symmetry: GridSymmetry) -> Int {
        let r: Int = cell / columns
        let c: Int = cell % columns
        switch symmetry {
        case .identity: return r * columns + c
        case .quarterTurn: return c * columns + (rows - 1 - r)
        case .halfTurn: return (rows - 1 - r) * columns + (columns - 1 - c)
        case .threeQuarterTurn: return (columns - 1 - c) * columns + r
        case .mirrorRows: return (rows - 1 - r) * columns + c
        case .mirrorColumns: return r * columns + (columns - 1 - c)
        case .transpose: return c * columns + r
        case .antiTranspose: return (columns - 1 - c) * columns + (rows - 1 - r)
        }
    }

    /// `hues` (one per open square of `level`) carried to the image: the hue h of square s on square
    /// `mappedCell(s)` as (±h + shift) mod 12, listed in row-major order of the image's open squares.
    static func mappedHues(_ level: Level, _ hues: [Int], _ symmetry: GridSymmetry, shift: Int,
                           negated: Bool) -> [Int] {
        let count: Int = level.rows * level.columns
        var board: [Int?] = Array(repeating: nil, count: count)
        var next: Int = 0
        for square in 0..<count where !level.walls.contains(square) {
            let hue: Int = negated ? -hues[next] : hues[next]
            board[mappedCell(square, rows: level.rows, columns: level.columns, symmetry)] = (hue + shift + 24) % 12
            next += 1
        }
        var result: [Int] = []
        for value in board {
            if let value { result.append(value) }
        }
        return result
    }

    /// The level of `level`'s board under `symmetry`, hue shift and negation, with `hues` (one per open square of
    /// `level`) mapped as hues, id `id` and budget `budget`.
    static func mappedLevel(_ level: Level, hues: [Int], _ symmetry: GridSymmetry, shift: Int, negated: Bool,
                            id: String = NeonMosaicRouteCompiler.keyID, budget: Int = 60) throws -> Level {
        var walls: [Int] = []
        for wall in level.walls { walls.append(mappedCell(wall, rows: level.rows, columns: level.columns, symmetry)) }
        var pinned: [Int] = []
        for square in level.pinned {
            pinned.append(mappedCell(square, rows: level.rows, columns: level.columns, symmetry))
        }
        return try Level(id: id, rows: level.rows, columns: level.columns, walls: walls.sorted(),
                         delta: negated ? 12 - level.delta : level.delta,
                         source: mappedCell(level.source, rows: level.rows, columns: level.columns, symmetry),
                         hues: mappedHues(level, hues, symmetry, shift: shift, negated: negated),
                         pinned: pinned.sorted(), budget: budget)
    }

    /// `recipe` carried to the image under `symmetry`, hue shift and negation (target and start mapped alike).
    static func mappedRecipe(_ recipe: MosaicRecipe, _ symmetry: GridSymmetry, shift: Int, negated: Bool,
                             idea: MosaicIdea?, note: String?) throws -> MosaicRecipe {
        let level: Level = try Compiler.level(from: recipe, id: "nm-test", budget: 60)
        let image: Level = try mappedLevel(level, hues: recipe.start.hues, symmetry, shift: shift, negated: negated)
        let target: [Int] = mappedHues(level, recipe.target.hues, symmetry, shift: shift, negated: negated)
        return MosaicRecipe(rows: image.rows, columns: image.columns, walls: image.walls, delta: image.delta,
                            source: image.source, target: MosaicArrangement(hues: target), pinned: image.pinned,
                            start: MosaicArrangement(hues: image.hues), slack: recipe.slack, idea: idea, note: note)
    }

    // MARK: Helpers

    /// The "nm-key" level of `recipe` at budget 60 (its start hues).
    static func build(_ recipe: MosaicRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: Compiler.keyID, budget: Compiler.solveBudget)
    }

    /// The witness of a `solved` or `trivial` result; nil otherwise.
    static func witness(_ result: MosaicSolverResult) -> MosaicWitness? {
        switch result {
        case .solved(let found), .trivial(let found): found
        default: nil
        }
    }

    /// The number of arrangements of `level` that `physicalJudge` solves, by brute force.
    static func bruteCount(_ level: Level) -> Int {
        var count: Int = 0
        for hues in MosaicFixtures.plainArrangements(level)
            where Wave.physicalJudge(level, MosaicArrangement(hues: hues)) == .solved {
            count += 1
        }
        return count
    }

    /// The rejection key of `result`, or "accepted".
    static func outcome(_ result: Result<MosaicWitness, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The rejection key of a repair, or "settled".
    static func outcome(_ result: Result<MosaicRecipe, CurriculumRejection>) -> String {
        switch result {
        case .success: "settled"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The hue period 12 / gcd(δ, 12), restated.
    static func period(_ delta: Int) -> Int {
        for candidate in 1...12 where (candidate * delta) % 12 == 0 { return candidate }
        return 12
    }

    /// Whether squares `a` and `b` of a `columns`-wide board are orthogonal neighbours.
    static func beside(_ a: Int, _ b: Int, columns: Int) -> Bool {
        let rowGap: Int = abs(a / columns - b / columns)
        let columnGap: Int = abs(a % columns - b % columns)
        return rowGap + columnGap == 1
    }

    /// Checks a route independently: distinct squares, `source` first, consecutive neighbours, the fork rule, and
    /// that the wave of its δ-stepped hues (every square pinned, the rest walls) follows it exactly.
    static func confirmRoute(_ path: [Int], rows: Int, columns: Int, source: Int, length: Int,
                             delta: Int) throws {
        #expect(path.count == length && path.first == source)
        #expect(Set(path).count == path.count)
        let cycle: Int = period(delta)
        for j in 1..<path.count {
            #expect(beside(path[j - 1], path[j], columns: columns), "step \(j) of \(path)")
            for i in 0..<max(0, j - 1) where beside(path[i], path[j], columns: columns) {
                #expect((j - 1 - i) % cycle != 0, "fork rule at \(j) of \(path) for δ \(delta)")
            }
        }
        var walls: [Int] = []
        for square in 0..<(rows * columns) where !path.contains(square) { walls.append(square) }
        let hues: [Int] = routeHues(path, count: rows * columns, delta: delta, first: 3)
        let level: Level = try Level(id: "nm-route-test", rows: rows, columns: columns, walls: walls, delta: delta,
                                     source: source, hues: hues, pinned: path.sorted(), budget: 60)
        let shown: MosaicWave = Wave.wave(level, MosaicArrangement(hues: hues))
        #expect(shown.route == path && shown.ending == .complete, "wave of \(path) for δ \(delta)")
    }

    /// The small manifest's five shapes (attempts 200): 3 × 3 boards; δ 1 with 3 movable, δ 1 with 4, δ 5 with 3,
    /// δ 5 with 4, and δ 1 with one wall and 3 … 4 movable; cumulative ideas without `practice`.
    static var smallShapes: [MosaicBandShape] {
        let added: [[MosaicIdea]] = [[.swap, .pin], [.wall, .stride], [.echo, .backward], [.bigBoard, .crowd], [.maze]]
        let deltas: [Int] = [1, 1, 5, 5, 1]
        let movable: [ClosedRange<Int>] = [3...3, 4...4, 3...3, 4...4, 3...4]
        let extraPins: [ClosedRange<Int>] = [5...5, 4...4, 5...5, 4...4, 3...4]
        let walls: [ClosedRange<Int>] = [0...0, 0...0, 0...0, 0...0, 1...1]
        var ideas: Set<MosaicIdea> = []
        var result: [MosaicBandShape] = []
        for band in 0..<5 {
            for idea in added[band] { ideas.insert(idea) }
            result.append(shape(name: "small-\(band + 1)", walls: walls[band], deltas: [deltas[band]],
                                movable: movable[band], extraPins: extraPins[band], ideas: ideas))
        }
        return result
    }

    /// The ten authored recipes of the small manifest: 2 × 3 strips of four route classes, each (route, a) once.
    static var smallAuthored: [MosaicRecipe] {
        let tags: [MosaicIdea] = [.swap, .pin, .wall, .stride, .echo, .backward, .bigBoard, .crowd, .maze, .practice]
        let paths: [[Int]] = [pathA, pathA, pathA, pathA, pathB, pathB, pathB, pathB, pathC, pathD]
        let positions: [Int] = [1, 2, 3, 4, 1, 2, 3, 4, 1, 1]
        let firsts: [Int] = [0, 3, 6, 9, 0, 2, 4, 6, 1, 5]
        var result: [MosaicRecipe] = []
        for index in 0..<10 {
            result.append(strip(paths[index], swapAt: positions[index], first: firsts[index], idea: tags[index],
                                note: "Small authored \(index)."))
        }
        return result
    }

    /// The small manifest with `authored` (default: ``smallAuthored``).
    static func smallManifest(authored: [MosaicRecipe]? = nil) throws -> Manifest {
        try Manifest(id: "nm-small-test", seed: seed, shapes: smallShapes, authored: authored ?? smallAuthored)
    }

    // MARK: Level of a recipe (T-R03G1203-009)

    @Test func levelOfARecipeIsExactAndIgnoresTheTarget() throws {
        let fx: Level = try MosaicFixtures.fxSmall()
        let fxRecipe: MosaicRecipe = Self.recipe(rows: 3, columns: 3, delta: 5, source: 0,
                                                 target: MosaicFixtures.fxSolution.hues, pinned: fx.pinned,
                                                 start: fx.hues)
        let recipes: [MosaicRecipe] = [Self.strip(Self.pathA, swapAt: 2, first: 0), Self.cx2Walked, Self.cx3,
                                       Self.cx4, fxRecipe, Self.smallAuthored[9]]
        for recipe in recipes {
            let level: Level = try Compiler.level(from: recipe, id: "nm-test", budget: 9)
            #expect(level.id == "nm-test" && level.budget == 9 && level.version == 1)
            #expect(level.rows == recipe.rows && level.columns == recipe.columns && level.walls == recipe.walls)
            #expect(level.delta == recipe.delta && level.source == recipe.source && level.pinned == recipe.pinned)
            #expect(level.hues == recipe.start.hues && !level.certifiedImpossible)
            var other: [Int] = recipe.target.hues
            other.reverse()
            let moved: MosaicRecipe = MosaicRecipe(
                rows: recipe.rows, columns: recipe.columns, walls: recipe.walls, delta: recipe.delta,
                source: recipe.source, target: MosaicArrangement(hues: other), pinned: recipe.pinned,
                start: recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
            #expect(try Compiler.level(from: moved, id: "nm-test", budget: 9) == level, "the target is not read")
        }
    }

    @Test func levelRefusalsPassThrough() {
        let good: MosaicRecipe = Self.strip(Self.pathA, swapAt: 1, first: 0)
        let unpinnedSource: MosaicRecipe = Self.recipe(rows: 2, columns: 3, delta: 1, source: 0,
                                                       target: good.target.hues, pinned: [3, 4, 5],
                                                       start: good.start.hues)
        do {
            _ = try Compiler.level(from: unpinnedSource, id: "nm-test", budget: 9)
            Issue.record("a pinned list without the source was accepted")
        } catch {
            #expect(error.code == .pinned && error.reasonCode == "r3-g12.pinned")
        }
        do {
            _ = try Compiler.level(from: good, id: "nm-test", budget: 61)
            Issue.record("budget 61 was accepted")
        } catch {
            #expect(error.code == .budget)
        }
    }

    // MARK: Route (T-R03G1203-009)

    @Test(arguments: [1, 4, 5, 7, 8, 11]) func routesObeyTheForkRule(delta: Int) throws {
        let boards: [MosaicBoardSize] = [MosaicBoardSize(rows: 3, columns: 4), MosaicBoardSize(rows: 4, columns: 4)]
        var found: Int = 0
        for size in boards {
            let grid: CellGrid = try #require(CellGrid(rows: size.rows, columns: size.columns))
            for draw in 0..<20 {
                let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(delta * 100 + draw))
                let source: Int = draw % grid.count
                let length: Int = grid.count - draw % 3
                var random: SeededRandom = SeededRandom(seed: drawSeed)
                let path: [Int]? = Compiler.route(grid, source: source, length: length, delta: delta,
                                                  random: &random)
                var again: SeededRandom = SeededRandom(seed: drawSeed)
                #expect(Compiler.route(grid, source: source, length: length, delta: delta, random: &again) == path)
                #expect(again == random, "the same draws")
                guard let path else { continue }
                found += 1
                try Self.confirmRoute(path, rows: size.rows, columns: size.columns, source: source,
                                      length: length, delta: delta)
            }
        }
        print("PROBE compiler-route delta \(delta) routes \(found) of 40")
        if delta == 1 || delta == 11 { #expect(found > 0) }
    }

    @Test func routeRefusesBadInputsWithoutADraw() throws {
        let grid: CellGrid = try #require(CellGrid(rows: 3, columns: 3))
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let before: SeededRandom = random
        #expect(Compiler.route(grid, source: 9, length: 3, delta: 1, random: &random) == nil)
        #expect(Compiler.route(grid, source: 0, length: 10, delta: 1, random: &random) == nil)
        #expect(Compiler.route(grid, source: 0, length: 0, delta: 1, random: &random) == nil)
        #expect(Compiler.route(grid, source: 0, length: 3, delta: 12, random: &random) == nil)
        #expect(Compiler.route(grid, source: 4, length: 1, delta: 1, random: &random) == [4])
        #expect(random == before)
        // An edge square of 3 × 3 starts no route through all 9 squares (chessboard colouring).
        #expect(Compiler.route(grid, source: 1, length: 9, delta: 1, random: &random) == nil)
        #expect(Compiler.period(1) == 12 && Compiler.period(4) == 3 && Compiler.period(6) == 2)
        #expect(Compiler.period(8) == 3 && Compiler.period(9) == 4 && Compiler.period(10) == 6)
    }

    // MARK: Generation (T-R03G1203-009)

    @Test(arguments: 0..<5) func generationFromAStandardBand(band: Int) throws {
        let shape: MosaicBandShape = Manifest.standard.shapes[band]
        let allowed: Set<String> = ["noRoute", "movable", "space", "targetFails"]
        var accepted: Int = 0
        var reasons: [String: Int] = [:]
        for draw in 0..<20 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(1_000 * band + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            let result: Result<MosaicRecipe, CurriculumRejection> = Compiler.generate(shape, random: &random)
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            #expect(Compiler.generate(shape, random: &again) == result, "same seed, same recipe")
            #expect(again == random)
            switch result {
            case .failure(let rejection):
                #expect(allowed.contains(rejection.reason), "\(rejection.reason)")
                reasons[rejection.reason, default: 0] += 1
            case .success(let recipe):
                accepted += 1
                try Self.confirmShape(recipe, shape: shape)
            }
        }
        print("PROBE compiler-generate band \(band + 1) accepted \(accepted) of 20 rejections \(reasons)")
        #expect(accepted >= 1)
    }

    /// Every rule of a generated draft, restated.
    static func confirmShape(_ recipe: MosaicRecipe, shape: MosaicBandShape) throws {
        #expect(shape.sizes.contains(MosaicBoardSize(rows: recipe.rows, columns: recipe.columns)))
        #expect(shape.walls.contains(recipe.walls.count) && recipe.walls == Array(Set(recipe.walls)).sorted())
        #expect(shape.deltas.contains(recipe.delta))
        #expect(recipe.start == recipe.target && recipe.slack == shape.slack)
        #expect(recipe.idea == nil && recipe.note == nil)
        var open: [Int] = []
        for square in 0..<(recipe.rows * recipe.columns) where !recipe.walls.contains(square) { open.append(square) }
        #expect(recipe.pinned == Array(Set(recipe.pinned)).sorted() && recipe.pinned.contains(recipe.source))
        var movable: [Int] = []
        var movableHues: [Int] = []
        for index in 0..<open.count where !recipe.pinned.contains(open[index]) {
            movable.append(open[index])
            movableHues.append(recipe.target.hues[index])
        }
        #expect(shape.movable.contains(movable.count))
        #expect(shape.extraPins.contains(recipe.pinned.count - 1))
        #expect(TileArrangements.count(of: movableHues, limit: shape.arrangements) != nil)
        let grid: CellGrid = try #require(CellGrid(rows: recipe.rows, columns: recipe.columns))
        #expect(grid.isConnected(Set(movable)) && !movable.contains(recipe.source), "one movable region")
        let level: Level = try Self.build(recipe)
        let shown: MosaicWave = Wave.wave(level, recipe.target)
        #expect(Wave.physicalJudge(level, recipe.target) == .solved)
        try Self.confirmRoute(shown.route, rows: recipe.rows, columns: recipe.columns, source: recipe.source,
                              length: open.count, delta: recipe.delta)
        for index in 1..<shown.route.count {
            let previous: Int = try #require(open.firstIndex(of: shown.route[index - 1]))
            let current: Int = try #require(open.firstIndex(of: shown.route[index]))
            let before: Int = recipe.target.hues[previous]
            let after: Int = recipe.target.hues[current]
            #expect(after == (before + recipe.delta) % 12, "hues step by δ")
        }
    }

    // MARK: Walk (T-R03G1203-009)

    @Test func walkKeepsPinsAndTheMovableMultiset() throws {
        let base: MosaicRecipe = Self.cx4
        let level: Level = try Self.build(base)
        var moved: Int = 0
        for draw in 0..<10 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(500 + draw)))
            let walked: MosaicRecipe = try #require(Compiler.walked(base, steps: 4, random: &random))
            #expect(walked.target == base.target && walked.pinned == base.pinned && walked.slack == base.slack)
            let open: [Int] = level.openSquares
            var startMovable: [Int] = []
            var targetMovable: [Int] = []
            for index in 0..<open.count {
                if base.pinned.contains(open[index]) {
                    #expect(walked.start.hues[index] == base.target.hues[index], "pinned hue kept")
                } else {
                    startMovable.append(walked.start.hues[index])
                    targetMovable.append(base.target.hues[index])
                }
            }
            #expect(startMovable.sorted() == targetMovable.sorted())
            if walked.start != walked.target { moved += 1 }
        }
        #expect(moved > 0)
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        #expect(Compiler.walked(base, steps: 0, random: &random)?.start == base.target)
        #expect(Compiler.walked(base, steps: -1, random: &random) == nil)
        // Movable squares 1 and 5 of the strip are not neighbours: no swap at all, so the walk is nil.
        let target: [Int] = Self.routeHues(Self.pathA, count: 6, delta: 1, first: 0)
        let stuck: MosaicRecipe = Self.recipe(rows: 2, columns: 3, delta: 1, source: 0, target: target,
                                              pinned: [0, 2, 3, 4])
        #expect(Compiler.walked(stuck, steps: 1, random: &random) == nil)
        // Two movable squares: the second step could only undo the first.
        #expect(Compiler.walked(Self.strip(Self.pathA, swapAt: 1, first: 0), steps: 2, random: &random) == nil)
    }

    // MARK: Acceptance (T-R03G1203-009)

    @Test func everyAcceptanceVerdictFromARealLevel() throws {
        let strip: MosaicRecipe = Self.strip(Self.pathA, swapAt: 2, first: 0)
        let level: Level = try Self.build(strip)
        let accepted: Result<MosaicWitness, CurriculumRejection> =
            Compiler.accept(level, target: strip.target, moves: 1...3, slack: 4)
        let witness: MosaicWitness = try accepted.get()
        #expect(witness.target == strip.target && witness.swaps == [Self.pair(2, 5)] && witness.isUnique)
        #expect(witness.contrast?.swap == Self.pair(2, 5) && witness.certificate != nil)
        let final: Level = try #require(Compiler.rebudgeted(level, budget: witness.swapCount + 4))
        #expect(NeonMosaicRouteReplay.verify(final, witness: witness))

        #expect(Self.outcome(Compiler.accept(level, target: strip.start, moves: 1...3, slack: 4)) == "targetFails")
        let solvedStart: Level = try Self.build(Self.recipe(rows: 2, columns: 3, delta: 1, source: 0,
                                                            target: strip.target.hues, pinned: strip.pinned))
        #expect(Self.outcome(Compiler.accept(solvedStart, target: strip.target, moves: 1...3, slack: 4)) == "trivial")
        #expect(Self.outcome(Compiler.accept(level, target: strip.target, moves: 2...3, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: strip.target, moves: 1...60, slack: 60)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: strip.target, moves: 1...3, slack: -1)) == "unverified")
        #expect(Self.outcome(Compiler.accept(level, target: strip.target, moves: 1...3, slack: 4,
                                             budget: 0)) == "invalidLevel")
        #expect(Self.outcome(Compiler.accept(level, target: strip.target, moves: 1...3, slack: 4,
                                             budget: 1)) == "undecided")

        // Hue 2 is missing from the board: no arrangement solves, although the target (not a board) does.
        var missing: [Int] = strip.target.hues
        missing[2] = 1
        missing[5] = 3
        let hopeless: Level = try Self.build(Self.recipe(rows: 2, columns: 3, delta: 1, source: 0,
                                                         target: strip.target.hues, pinned: strip.pinned,
                                                         start: missing))
        #expect(Self.outcome(Compiler.accept(hopeless, target: strip.target, moves: 1...3, slack: 4)) == "unsolvable")
        // Movable squares 1 and 5 are not neighbours: the target exists but no swap reaches it (stranded).
        var apart: [Int] = strip.target.hues
        apart.swapAt(1, 5)
        let stranded: Level = try Self.build(Self.recipe(rows: 2, columns: 3, delta: 1, source: 0,
                                                         target: strip.target.hues, pinned: [0, 2, 3, 4],
                                                         start: apart))
        #expect(Self.outcome(Compiler.accept(stranded, target: strip.target, moves: 1...3, slack: 4)) == "unsolvable")
        // Two solving arrangements (counterexample 2), one swap from the start.
        let twin: Level = try Self.build(Self.cx2Walked)
        #expect(Self.outcome(Compiler.accept(twin, target: Self.cx2Walked.target, moves: 1...60,
                                             slack: 4)) == "ambiguous")
        // "noContrast" needs a unique level with no failing swap from its target; a start other than the target
        // reachable by swaps always leaves one, so no real candidate reaches it. "uncertified": see the repair tests.
    }

    // MARK: The spec counterexamples (T-R03G1203-016)

    @Test func cx1TheDeltaSixSnakeForksAndTheRouteRuleRefusesIt() throws {
        let snake: [Int] = [0, 1, 2, 5, 4, 3, 6, 7, 8]
        let hues: [Int] = Self.routeHues(snake, count: 9, delta: 6, first: 0)
        #expect(hues == [0, 6, 0, 6, 0, 6, 0, 6, 0])
        let level: Level = try Level(id: "nm-cx1", rows: 3, columns: 3, delta: 6, source: 0, hues: hues,
                                     pinned: Array(0..<9), budget: 60)
        #expect(Wave.physicalJudge(level, level.startArrangement) == .forked(at: 0, squares: [1, 3]))
        let grid: CellGrid = level.grid
        // Route index 5 (square 3) is beside route index 0 with (5 − 1 − 0) mod 2 = 0: the fork at square 0.
        #expect(Compiler.refuses(grid, path: Array(snake[0..<5]), square: 3, period: 2))
        // The rule already refuses route index 4 (square 4, beside index 1): the snake forks at square 1 too.
        #expect(Compiler.refuses(grid, path: Array(snake[0..<4]), square: 4, period: 2))
        #expect(!Compiler.refuses(grid, path: Array(snake[0..<3]), square: 5, period: 2))
        #expect(!Compiler.refuses(grid, path: Array(snake[0..<5]), square: 3, period: 12), "no fork with δ 1")
        var found: Int = 0
        for draw in 0..<40 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(700 + draw)))
            let length: Int = 2 + draw % 8
            guard let path = Compiler.route(grid, source: draw % 9, length: length, delta: 6,
                                            random: &random) else { continue }
            found += 1
            try Self.confirmRoute(path, rows: 3, columns: 3, source: draw % 9, length: length, delta: 6)
        }
        print("PROBE compiler-cx1 delta-6 routes \(found) of 40")
    }

    @Test func cx2OnePinSettlesTwoSolutions() throws {
        let level: Level = try Self.build(Self.cx2)
        #expect(Self.bruteCount(level) == 2)
        let before: MosaicWitness = try #require(Self.witness(try NeonMosaicRouteSolver.solve(level)))
        #expect(before.solutionCount == 2 && before.swapCount == 0)
        let certificate: ProductRefutation = try #require(before.certificate)
        #expect(certificate.solutions.count == 2)
        let goal: [Int] = try #require(Compiler.domainVector(level, Self.cx2.target))
        let vector: [Int] = try #require(CurriculumDraw.competitor(goal: goal, solutions: certificate.solutions))
        let rival: MosaicArrangement = try #require(Wave.arrangement(level, values: vector))
        #expect(rival.hues == Self.cx2Competitor)
        #expect(Wave.physicalJudge(level, rival) == .solved)
        let fixed: MosaicRecipe = try #require(Compiler.repair(Self.cx2, competitor: rival, minimumMovable: 3))
        #expect(fixed.pinned == [0, 2, 6] && fixed.target == Self.cx2.target && fixed.start == Self.cx2.start)
        let repairedLevel: Level = try Self.build(fixed)
        #expect(Self.bruteCount(repairedLevel) == 1)
        let after: MosaicWitness = try #require(Self.witness(try NeonMosaicRouteSolver.solve(repairedLevel)))
        #expect(after.solutionCount == 1 && after.certificate != nil)
        print("PROBE compiler-cx2 search work \(before.searchWork) -> \(after.searchWork) (spec 30,745 -> 3,847)")
        #expect(after.searchWork < before.searchWork)
        let shape: MosaicBandShape = Self.shape(movable: 3...8)
        #expect(try Compiler.repaired(Self.cx2, shape: shape).get() == fixed)
    }

    @Test func cx3HalfTurnedNegatedCopySharesTheKey() throws {
        let original: Level = try Compiler.level(from: Self.cx3, id: "nm-cx3", budget: 10)
        let copy: Level = try Self.mappedLevel(original, hues: Self.cx3Start, .halfTurn, shift: 7, negated: true,
                                               id: "nm-cx3", budget: 10)
        #expect(copy.walls == [11] && copy.source == 10 && copy.delta == 11)
        #expect(copy.pinned == [0, 1, 2, 4, 8, 9, 10] && copy.hues == [3, 2, 1, 11, 4, 10, 9, 0, 5, 6, 7])
        #expect(original.fingerprint != copy.fingerprint)
        let first: MosaicWitness = try #require(Self.witness(try NeonMosaicRouteSolver.solve(original)))
        let second: MosaicWitness = try #require(Self.witness(try NeonMosaicRouteSolver.solve(copy)))
        #expect(first.target.hues == Self.cx3Target && first.solutionCount == 1 && first.swapCount == 2)
        #expect(second.solutionCount == 1 && second.swapCount == 2)
        let mappedTarget: [Int] = Self.mappedHues(original, Self.cx3Target, .halfTurn, shift: 7, negated: true)
        #expect(second.target.hues == mappedTarget)
        #expect(Compiler.geometryKey(original, target: first.target) ==
                Compiler.geometryKey(copy, target: second.target))
    }

    @Test func cx4TheWalkIsLongerThanTheDistance() throws {
        let key: Level = try Self.build(Self.cx4)
        #expect(Wave.physicalJudge(key, Self.cx4.target) == .solved)
        let puzzle: NeonMosaicRoutePuzzle = NeonMosaicRoutePuzzle(level: key)
        let start: MosaicArrangement = try #require(PuzzleReplay.replayed(puzzle, moves: Self.cx4Walk,
                                                                          from: Self.cx4.target))
        let level: Level = try Level(id: "nm-cx4", rows: 3, columns: 4, delta: 1, source: 2, hues: start.hues,
                                     pinned: Self.cx4.pinned, budget: 20)
        let witness: MosaicWitness = try #require(Self.witness(try NeonMosaicRouteSolver.solve(level)))
        #expect(witness.target == Self.cx4.target && witness.solutionCount == 1)
        #expect(witness.swaps == [Self.pair(0, 1), Self.pair(1, 5)] && witness.swapCount < Self.cx4Walk.count)
    }

    // MARK: Images (T-R03G1203-016)

    @Test(arguments: 0..<3) func everyImageHasTheSameSolutionsAndSwaps(index: Int) throws {
        let level: Level
        let target: MosaicArrangement
        switch index {
        case 0:
            level = try MosaicFixtures.fxSmall()
            target = MosaicFixtures.fxSolution
        case 1:
            level = try Compiler.level(from: Self.cx3, id: "nm-cx3", budget: 10)
            target = MosaicArrangement(hues: Self.cx3Target)
        default:
            let key: Level = try Self.build(Self.cx4)
            let start: MosaicArrangement = try #require(PuzzleReplay.replayed(
                NeonMosaicRoutePuzzle(level: key), moves: Self.cx4Walk, from: Self.cx4.target))
            level = try Level(id: "nm-cx4", rows: 3, columns: 4, delta: 1, source: 2, hues: start.hues,
                              pinned: Self.cx4.pinned, budget: 20)
            target = Self.cx4.target
        }
        let base: MosaicWitness = try #require(Self.witness(try NeonMosaicRouteSolver.solve(level)))
        let images: [Level] = Compiler.images(level, target: target)
        let symmetries: [GridSymmetry] = level.grid.symmetries
        #expect(images.count == symmetries.count * 24 && images.count <= 192)
        #expect(images.first == Compiler.keyLevel(level, target: target))
        let baseKey: String = Compiler.geometryKey(level, target: target)
        for s in 0..<symmetries.count {
            for shift in 0..<12 {
                for negated in [false, true] {
                    let k: Int = (s * 12 + shift) * 2 + (negated ? 1 : 0)
                    let expected: Level = try Self.mappedLevel(level, hues: target.hues, symmetries[s], shift: shift,
                                                               negated: negated)
                    #expect(images[k] == expected, "image \(k)")
                    let moved: Level = try Self.mappedLevel(level, hues: level.hues, symmetries[s], shift: shift,
                                                            negated: negated, id: "nm-image", budget: level.budget)
                    let found: MosaicWitness = try #require(Self.witness(try NeonMosaicRouteSolver.solve(moved)))
                    #expect(found.solutionCount == base.solutionCount && found.swapCount == base.swapCount,
                            "image \(k)")
                    #expect(found.target.hues == expected.hues, "image \(k) target")
                    if k % 8 == 0 {
                        #expect(Compiler.geometryKey(moved, target: found.target) == baseKey, "image \(k) key")
                    }
                }
            }
        }
    }

    // MARK: Repair (T-R03G1203-016)

    @Test func repairStopsAtItsLimits() throws {
        let rival: MosaicArrangement = MosaicArrangement(hues: Self.cx2Competitor)
        #expect(Compiler.repair(Self.cx2, competitor: rival, minimumMovable: 7) == nil, "6 movable would remain")
        #expect(Compiler.repair(Self.cx2, competitor: rival, minimumMovable: 6)?.pinned == [0, 2, 6])
        #expect(Compiler.repair(Self.cx2, competitor: Self.cx2.target, minimumMovable: 1) == nil, "nothing differs")
        #expect(Compiler.repair(Self.cx2, competitor: MosaicArrangement(hues: [1, 2]), minimumMovable: 1) == nil)
        #expect(Self.outcome(Compiler.repaired(Self.cx2, shape: Self.shape(movable: 7...8))) == "ambiguous")
        #expect(Self.outcome(Compiler.repaired(Self.cx2, shape: Self.shape(movable: 3...8),
                                               maxRounds: 0)) == "ambiguous")
        #expect(Self.outcome(Compiler.repaired(Self.cx2, shape: Self.shape(movable: 3...8))) == "settled")
        let unique: MosaicRecipe = Self.strip(Self.pathA, swapAt: 1, first: 0)
        #expect(try Compiler.repaired(unique, shape: Self.shape()).get() == unique, "a unique target is settled")
    }

    @Test func probeReadsEverySolverAnswer() throws {
        let level: Level = try Self.build(Self.cx2)
        let target: MosaicArrangement = Self.cx2.target
        let empty: ProductRefutation = ProductRefutation(domainSizes: [], entries: [])
        func trivial(_ count: Int, _ certificate: ProductRefutation?) -> MosaicSolverResult {
            .trivial(MosaicWitness(target: target, swaps: [], solutionCount: count, searchWork: 1, states: 1,
                                   contrast: nil, certificate: certificate, contradictsFlag: false))
        }
        let uncertified: Result<CurriculumProbe, CurriculumRejection> =
            .failure(CurriculumRejection(reason: "uncertified"))
        #expect(Compiler.probeAnswer(trivial(2, nil), level: level, target: target) == uncertified)
        #expect(Compiler.probeAnswer(trivial(1, nil), level: level, target: target) == uncertified)
        #expect(Compiler.probeAnswer(trivial(1, empty), level: level, target: target) == .success(.settled))
        let solved: MosaicSolverResult = .solved(MosaicWitness(
            target: target, swaps: [Self.pair(0, 1)], solutionCount: 1, searchWork: 1, states: 2, contrast: nil,
            certificate: empty, contradictsFlag: false))
        #expect(Compiler.probeAnswer(solved, level: level, target: target) ==
                .failure(CurriculumRejection(reason: "targetFails")))
        #expect(Compiler.probeAnswer(.unsolvable(work: 3, certificate: nil), level: level, target: target) ==
                .failure(CurriculumRejection(reason: "unsolvable")))
        #expect(Compiler.probeAnswer(.stranded(solutionCount: 1, reachable: 2, work: 3, certificate: nil),
                                     level: level, target: target) ==
                .failure(CurriculumRejection(reason: "unsolvable")))
        #expect(Compiler.probeAnswer(.undecided(work: 5), level: level, target: target) ==
                .failure(CurriculumRejection(reason: "undecided")))
        let answer: Result<CurriculumProbe, CurriculumRejection> = Compiler.probe(Self.cx2)
        let goal: [Int] = try #require(Compiler.domainVector(level, target))
        guard case .success(.ambiguous(let found, let solutions)) = answer else {
            Issue.record("counterexample 2 is not ambiguous: \(answer)")
            return
        }
        #expect(found == goal && solutions.count == 2 && solutions.contains(goal))
    }

    // MARK: Geometry key (T-R03G1203-016)

    @Test func geometryKeyUnderTheExactSymmetries() throws {
        let fixed: MosaicRecipe = Self.recipe(rows: 3, columns: 3, delta: 11, source: 6, target: Self.cx2Hues,
                                              pinned: [0, 2, 6])
        let level: Level = try Compiler.level(from: fixed, id: "nm-cx2", budget: 10)
        let key: String = Compiler.geometryKey(level, target: fixed.target)
        #expect(key.count == 64)
        let maps: [(GridSymmetry, Int, Bool)] = [(.quarterTurn, 0, false), (.halfTurn, 0, false),
                                                 (.mirrorRows, 0, false), (.transpose, 0, false),
                                                 (.identity, 5, false), (.identity, 0, true), (.antiTranspose, 9, true)]
        for (symmetry, shift, negated) in maps {
            let image: Level = try Self.mappedLevel(level, hues: Self.cx2Hues, symmetry, shift: shift,
                                                    negated: negated, id: "nm-copy", budget: 30)
            let target: [Int] = Self.mappedHues(level, Self.cx2Hues, symmetry, shift: shift, negated: negated)
            #expect(Compiler.geometryKey(image, target: MosaicArrangement(hues: target)) == key,
                    "\(symmetry) shift \(shift) negated \(negated)")
        }
        var start: [Int] = Self.cx2Hues
        start.swapAt(1, 4)
        let other: Level = try Level(id: "nm-other", rows: 3, columns: 3, delta: 11, source: 6, hues: start,
                                     pinned: [0, 2, 6], budget: 7)
        #expect(Compiler.geometryKey(other, target: fixed.target) == key, "id, budget and start are not keyed")
        let movedPin: Level = try Level(id: "nm-cx2", rows: 3, columns: 3, delta: 11, source: 6, hues: Self.cx2Hues,
                                        pinned: [1, 2, 6], budget: 10)
        #expect(Compiler.geometryKey(movedPin, target: fixed.target) != key, "a moved pin")
        let cornerWall: [Int] = Self.routeHues([0, 1, 2, 5, 4, 3, 6, 7], count: 9, delta: 1, first: 0)
        let walled: Level = try Level(id: "nm-wall", rows: 3, columns: 3, walls: [8], delta: 1, source: 0,
                                      hues: cornerWall, pinned: [0, 4, 7], budget: 10)
        let sideWall: [Int] = Self.routeHues([0, 1, 2, 5, 8, 7, 4, 3], count: 9, delta: 1, first: 0)
        let moved: Level = try Level(id: "nm-wall", rows: 3, columns: 3, walls: [6], delta: 1, source: 0,
                                     hues: sideWall, pinned: [0, 4, 7], budget: 10)
        #expect(Compiler.geometryKey(walled, target: walled.startArrangement) !=
                Compiler.geometryKey(moved, target: moved.startArrangement), "a moved wall")
        #expect(Compiler.images(level, target: MosaicArrangement(hues: [1, 2])).isEmpty)
    }

    // MARK: Ideas (T-R03G1203-021)

    @Test func ideasPerLevelAndTheirIntroduction() throws {
        #expect(Compiler.ideas(try MosaicFixtures.fxSmall()) == [.swap, .pin, .stride])
        #expect(Compiler.ideas(try MosaicFixtures.ring()) == [.swap, .pin, .wall])
        #expect(Compiler.ideas(try MosaicFixtures.triad()) == [.swap, .stride, .echo, .crowd])
        let snake: Level = try MosaicFixtures.snake()
        #expect(Compiler.ideas(snake) == [.swap, .pin, .backward, .echo, .bigBoard, .crowd])
        #expect(Compiler.ideas(try MosaicFixtures.big()) == [.swap, .pin, .wall, .echo, .bigBoard, .maze])
        var every: Set<MosaicIdea> = Set(MosaicIdea.allCases)
        every.remove(.practice)
        #expect(Compiler.ideas(try MosaicFixtures.cross()) == every)
        let target: [Int] = Self.routeHues(Self.pathA, count: 6, delta: 1, first: 0)
        let lone: Level = try Level(id: "nm-lone", rows: 2, columns: 3, delta: 1, source: 0, hues: target,
                                    pinned: [0], budget: 10)
        #expect(Compiler.ideas(lone) == [.swap], "only the source pinned")
        // A 4 × 4 board without walls has 16 open squares: bigBoard, untaught in band 3 (index 2).
        #expect(!Compiler.isTaught(Compiler.ideas(snake), band: 2) && Compiler.isTaught(Compiler.ideas(snake), band: 3))
        let bands: [MosaicIdea: Int] = [.swap: 0, .pin: 0, .wall: 1, .stride: 1, .echo: 2, .backward: 2,
                                        .bigBoard: 3, .crowd: 3, .maze: 4, .practice: 4]
        for idea in MosaicIdea.allCases { #expect(Compiler.introduction(of: idea) == bands[idea], "\(idea)") }
    }

    // MARK: Compilation (T-R03G1203-009, 016, 024)

    @Test func smallManifestCompilesBandByBand() throws {
        let manifest: Manifest = try Self.smallManifest()
        var entries: [MosaicCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part = try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == 20, "band \(band)")
            #expect(try Compiler.compileBand(manifest, band: band) == part.entries, "band \(band)")
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { rejections[reason, default: 0] += count }
        }
        let catalog: NeonMosaicRouteCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries && catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        let palettes: Set<String> = Set(Compiler.varietySpec.palettes)
        var keys: Set<String> = []
        for index in 0..<entries.count {
            let entry: MosaicCurriculumEntry = entries[index]
            #expect(entry.index == index && entry.band == index / 20)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "nm", index: index))
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
            #expect(entry.authored == (index % 20 < 2))
            #expect(entry.swapCount == entry.swaps.count && entry.solutionCount == 1)
            #expect(entry.level.budget == entry.swapCount + 4 && entry.level.budget <= 60)
            #expect(palettes.contains(entry.palette))
            #expect(Compiler.isTaught(Compiler.ideas(entry.level), band: entry.band))
            #expect(Self.bruteCount(entry.level) == 1, "brute force agrees with the solver, \(entry.level.id)")
            if entry.authored {
                let authored: MosaicRecipe = Self.smallAuthored[entry.band * 2 + index % 20]
                #expect(entry.idea == authored.idea && entry.note == authored.note)
                #expect(entry.level.hues == authored.start.hues && entry.swapCount == 1)
            } else {
                #expect(entry.idea == nil && entry.note == nil)
                #expect(manifest.shapes[entry.band].moves.contains(entry.swapCount))
            }
            if index % 20 >= 3 { #expect(entries[index - 1].swapCount <= entry.swapCount, "generated order") }
            let witness: MosaicWitness = MosaicWitness(
                target: entry.target, swaps: entry.swaps, solutionCount: entry.solutionCount, searchWork: entry.work,
                states: entry.states, contrast: entry.contrast, certificate: nil, contradictsFlag: false)
            #expect(NeonMosaicRouteReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
            keys.insert(Compiler.geometryKey(entry.level, target: entry.target))
        }
        #expect(keys.count == 100)
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    @Test func authoredRecipesAreRefusedWithTheirReason() throws {
        var ambiguous: [MosaicRecipe] = Self.smallAuthored
        let twin: MosaicRecipe = Self.cx2Walked
        ambiguous[2] = MosaicRecipe(rows: twin.rows, columns: twin.columns, walls: twin.walls, delta: twin.delta,
                                    source: twin.source, target: twin.target, pinned: twin.pinned, start: twin.start,
                                    slack: 4, idea: .wall, note: "Two solutions.")
        let first: Manifest = try Self.smallManifest(authored: ambiguous)
        #expect(throws: MosaicCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }
        #expect(throws: MosaicCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }

        // A wall in band 1 (index 0) is untaught: 2 × 3, wall 5, route 2 1 0 3 4, squares 1 and 0 movable.
        let walled: MosaicRecipe = Self.recipe(rows: 2, columns: 3, walls: [5], delta: 1, source: 2,
                                               target: [2, 1, 0, 3, 4], pinned: [2, 3, 4], start: [1, 2, 0, 3, 4],
                                               idea: .swap, note: "A wall too early.")
        var seen: Set<String> = []
        #expect(throws: MosaicCurriculumError.recipe(index: 0, reason: "untaught")) {
            _ = try Compiler.checkAuthored(walled, index: 0, band: 0, seen: &seen)
        }
        #expect(seen.isEmpty)
        try Compiler.checkAuthored(walled, index: 2, band: 1, seen: &seen)
        #expect(seen.count == 2)

        let checked = try Compiler.checkAuthored(Self.smallAuthored[0], index: 0, band: 0, seen: &seen)
        #expect(checked.witness.swapCount == 1 && seen.count == 4)
        #expect(throws: MosaicCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(Self.smallAuthored[0], index: 1, band: 0, seen: &seen)
        }
        let unpinned: MosaicRecipe = Self.recipe(rows: 2, columns: 3, delta: 1, source: 0,
                                                 target: Self.smallAuthored[0].target.hues, pinned: [3, 4, 5],
                                                 start: Self.smallAuthored[0].start.hues, idea: .swap,
                                                 note: "No source.")
        #expect(throws: MosaicCurriculumError.recipe(index: 3, reason: "r3-g12.pinned")) {
            _ = try Compiler.checkAuthored(unpinned, index: 3, band: 0, seen: &seen)
        }
        let solvedStart: MosaicRecipe = Self.recipe(rows: 2, columns: 3, delta: 1, source: 0,
                                                    target: Self.smallAuthored[0].target.hues,
                                                    pinned: Self.smallAuthored[0].pinned, idea: .swap, note: "Done.")
        #expect(throws: MosaicCurriculumError.recipe(index: 4, reason: "trivial")) {
            _ = try Compiler.checkAuthored(solvedStart, index: 4, band: 0, seen: &seen)
        }
    }

    @Test func imageAcrossBandsIsADuplicate() throws {
        let source: MosaicRecipe = Self.smallAuthored[6]
        let copy: MosaicRecipe = try Self.mappedRecipe(source, .halfTurn, shift: 5, negated: false, idea: .maze,
                                                       note: "Its image.")
        let copyLevel: Level = try Self.build(copy)
        #expect(Self.bruteCount(copyLevel) == 1 && Wave.physicalJudge(copyLevel, copy.target) == .solved)
        #expect(Compiler.geometryKey(copyLevel, target: copy.target) ==
                Compiler.geometryKey(try Self.build(source), target: source.target), "the image is the same puzzle")
        var authored: [MosaicRecipe] = Self.smallAuthored
        authored[8] = copy
        let manifest: Manifest = try Self.smallManifest(authored: authored)
        #expect(throws: MosaicCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }
}
