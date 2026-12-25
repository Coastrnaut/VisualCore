// SpectrumGardenCompilerTests — feature R03-G13-03 T-R03G1303-009, 016, 021 (unit part) and 024 (agent C)
// (FR-R03G1303-001 … 009, 012; SC-R03G1303-001 … 003, 005, 007; spec §Counterexamples, research D2 … D4). The
// compiler's exact level of a recipe and its refusals; generation from every standard band shape with every rule
// restated and checked independently (placement, pins, transfers, spine ranks modulo 2 and 3, marked-bloom uniqueness
// by brute force, blooms) and its determinism; the twin test against the shared `CurriculumIdeas.firstTwin` walk; the
// three spec counterexamples with the spec's numbers (CX1 the twin draft, CX2 the rotated, gauged and negated copy of
// authored level 5, CX3 the aimed stray that makes no progress); every image of three levels against the solver; the
// geometry key under gauges, negation and the transposing maps; the repair probe; every acceptance verdict a real
// level reaches; the ideas and their introduction; the authored checks with their repair rounds; and the compilation
// of a small five-band manifest (the catalog equals the concatenation of its bands, ids, budgets, worlds, brute-force
// uniqueness) with its authored and cross-band refusals.
//
// The expectations are restated from the rules, not from the compiler: board maps from row and column arithmetic
// (the contract formulas, transposing maps into the columns × rows grid), panes by their own row-major east-then-south
// walk, mixes as (Σ hue + transfer) % 12, ranks through the shared `ModularRank` on independently built rows,
// uniqueness by brute force over every setting with `physicalJudge` (or the plain marked-bloom sums for the spine).
// The fixed recipes are the specify-time model's (g1303 report §7 and §8; every number was reproduced on that model
// before this file was written). The small manifest's five shapes differ in a key-invariant count (turnable, pinned,
// flowers), so no geometry key repeats across its bands. Seeds derive from one fixed constant (`SeedDerivation`); no
// clock, no system random source. Loops, not nested literals, build the expectations. Search work is printed, never
// asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SpectrumGardenCore

@Suite struct SpectrumGardenCompilerTests {
    typealias Compiler = SpectrumGardenCompiler
    typealias Level = SpectrumGardenLevel
    typealias Light = SpectrumGardenLight
    typealias Manifest = GardenCurriculumManifest

    /// The seed every draw of this suite derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x5347_434F_4D50_494C, label: "sg-compiler-tests")

    // MARK: Building blocks

    /// A recipe of the given parts (start defaults to the target), slack 4.
    static func recipe(_ rows: Int, _ columns: Int, lamps: [Int], flowers: [Int], pinned: [Int], panes: [Int],
                       target: [Int], unmarked: [Int], pattern: [Int], start: [Int]? = nil, slack: Int = 4,
                       idea: GardenIdea? = nil, note: String? = nil) -> GardenRecipe {
        GardenRecipe(rows: rows, columns: columns, lamps: lamps, flowers: flowers, pinned: pinned, panes: panes,
                     target: GardenSetting(hues: target), unmarkedBlooms: unmarked, pattern: pattern,
                     start: GardenSetting(hues: start ?? target), slack: slack, idea: idea, note: note)
    }

    /// `recipe` with another idea, note and/or start.
    static func retagged(_ recipe: GardenRecipe, idea: GardenIdea?, note: String?,
                         start: [Int]? = nil) -> GardenRecipe {
        GardenRecipe(rows: recipe.rows, columns: recipe.columns, lamps: recipe.lamps, flowers: recipe.flowers,
                     pinned: recipe.pinned, panes: recipe.panes, target: recipe.target,
                     unmarkedBlooms: recipe.unmarkedBlooms, pattern: recipe.pattern,
                     start: start.map { (hues: [Int]) -> GardenSetting in GardenSetting(hues: hues) } ?? recipe.start,
                     slack: recipe.slack, idea: idea, note: note)
    }

    /// The level with the given fields replaced.
    static func remade(_ level: Level, id: String? = nil, lampHues: [Int]? = nil, pinned: [Int]? = nil,
                       blooms: [Int]? = nil, panes: [Int]? = nil, budget: Int? = nil) throws -> Level {
        try Level(id: id ?? level.id, rows: level.rows, columns: level.columns, lamps: level.lamps,
                  flowers: level.flowers, lampHues: lampHues ?? level.lampHues, pinned: pinned ?? level.pinned,
                  blooms: blooms ?? level.blooms, pattern: level.pattern, panes: panes ?? level.panes,
                  budget: budget ?? level.budget)
    }

    /// The witness of a `solved` or `trivial` result; nil otherwise.
    static func witness(_ result: GardenSolverResult) -> GardenWitness? {
        switch result {
        case .solved(let found), .trivial(let found): found
        default: nil
        }
    }

    /// The rejection key of an acceptance, or "accepted".
    static func outcome(_ result: Result<GardenWitness, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The hue vector of every setting of the turnable lamps of `level` that `physicalJudge` solves, in odometer
    /// order (first lamp slowest), by brute force over all 12^m settings.
    static func bruteSolutions(_ level: Level) -> [[Int]] {
        let count: Int = level.turnableLamps.count
        var total: Int = 1
        for _ in 0..<count { total *= 12 }
        var values: [Int] = Array(repeating: 0, count: count)
        var found: [[Int]] = []
        for _ in 0..<total {
            if let setting = Light.setting(level, values: values), Light.physicalJudge(level, setting) == .solved {
                found.append(values)
            }
            var position: Int = count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < 12 { break }
                values[position] = 0
                position -= 1
            }
        }
        return found
    }

    /// Every full setting of `level` (pinned lamps at their level hue), the turnable lamps in odometer order.
    static func allSettings(_ level: Level) -> [GardenSetting] {
        let count: Int = level.turnableLamps.count
        var total: Int = 1
        for _ in 0..<count { total *= 12 }
        var values: [Int] = Array(repeating: 0, count: count)
        var result: [GardenSetting] = []
        for _ in 0..<total {
            if let setting = Light.setting(level, values: values) { result.append(setting) }
            var position: Int = count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < 12 { break }
                values[position] = 0
                position -= 1
            }
        }
        return result
    }

    // MARK: Plain evaluation (own arithmetic, no CellGrid)

    /// The panes of a garden by row-major arithmetic: every bed, its east partner before its south partner, kept when
    /// one is a lamp and the other a flower; (lamp bed, flower bed) in pane order.
    static func plainPairs(rows: Int, columns: Int, lamps: [Int], flowers: [Int]) -> [(lamp: Int, flower: Int)] {
        var result: [(lamp: Int, flower: Int)] = []
        for bed in 0..<(rows * columns) {
            var partners: [Int] = []
            if bed % columns + 1 < columns { partners.append(bed + 1) }
            if bed / columns + 1 < rows { partners.append(bed + columns) }
            for other in partners {
                if lamps.contains(bed) && flowers.contains(other) { result.append((lamp: bed, flower: other)) }
                if flowers.contains(bed) && lamps.contains(other) { result.append((lamp: other, flower: bed)) }
            }
        }
        return result
    }

    /// The plain mix of every flower of `recipe` at lamp hues `hues` (lamp order): (Σ hue + transfer) % 12.
    static func plainMixes(_ recipe: GardenRecipe, _ hues: [Int]) -> [Int] {
        let pairs: [(lamp: Int, flower: Int)] = plainPairs(rows: recipe.rows, columns: recipe.columns,
                                                           lamps: recipe.lamps, flowers: recipe.flowers)
        var result: [Int] = []
        for flower in recipe.flowers {
            var sum: Int = 0
            for index in 0..<pairs.count where pairs[index].flower == flower {
                if let lamp = recipe.lamps.firstIndex(of: pairs[index].lamp) {
                    sum += hues[lamp] + recipe.panes[index]
                }
            }
            result.append(sum % 12)
        }
        return result
    }

    /// The 0/1 rows of `flowers` over the turnable lamps of `recipe` (plain pairs).
    static func plainRows(_ recipe: GardenRecipe, flowers: [Int]) -> [[Int]] {
        let pairs: [(lamp: Int, flower: Int)] = plainPairs(rows: recipe.rows, columns: recipe.columns,
                                                           lamps: recipe.lamps, flowers: recipe.flowers)
        var turnable: [Int] = []
        for lamp in recipe.lamps where !recipe.pinned.contains(lamp) { turnable.append(lamp) }
        var rows: [[Int]] = []
        for flower in flowers {
            var row: [Int] = Array(repeating: 0, count: turnable.count)
            for pair in pairs where pair.flower == flower {
                if let column = turnable.firstIndex(of: pair.lamp) { row[column] = 1 }
            }
            rows.append(row)
        }
        return rows
    }

    /// The number of turnable settings of `recipe` at which every marked flower's plain mix equals its target mix.
    static func markedSolutionCount(_ recipe: GardenRecipe) -> Int {
        let pairs: [(lamp: Int, flower: Int)] = plainPairs(rows: recipe.rows, columns: recipe.columns,
                                                           lamps: recipe.lamps, flowers: recipe.flowers)
        let wanted: [Int] = plainMixes(recipe, recipe.target.hues)
        var turnable: [Int] = []
        for lamp in recipe.lamps where !recipe.pinned.contains(lamp) { turnable.append(lamp) }
        var constants: [Int] = []
        var columns: [[Int]] = []
        var goals: [Int] = []
        for index in 0..<recipe.flowers.count where recipe.pattern.contains(recipe.flowers[index]) {
            var constant: Int = 0
            var used: [Int] = []
            for pane in 0..<pairs.count where pairs[pane].flower == recipe.flowers[index] {
                constant += recipe.panes[pane]
                if let column = turnable.firstIndex(of: pairs[pane].lamp) {
                    used.append(column)
                } else if let lamp = recipe.lamps.firstIndex(of: pairs[pane].lamp) {
                    constant += recipe.target.hues[lamp]
                }
            }
            constants.append(constant)
            columns.append(used)
            goals.append(wanted[index])
        }
        var total: Int = 1
        for _ in turnable { total *= 12 }
        var values: [Int] = Array(repeating: 0, count: turnable.count)
        var count: Int = 0
        for _ in 0..<total {
            var meets: Bool = true
            for row in 0..<goals.count where meets {
                var sum: Int = constants[row]
                for column in columns[row] { sum += values[column] }
                if sum % 12 != goals[row] { meets = false }
            }
            if meets { count += 1 }
            var position: Int = turnable.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < 12 { break }
                values[position] = 0
                position -= 1
            }
        }
        return count
    }

    // MARK: Independent board maps

    /// Whether `symmetry` swaps rows and columns.
    static func swaps(_ symmetry: GridSymmetry) -> Bool {
        symmetry == .quarterTurn || symmetry == .threeQuarterTurn || symmetry == .transpose ||
            symmetry == .antiTranspose
    }

    /// The image of `cell` of a `rows` × `columns` board under `symmetry` (contract formulas), on the image grid:
    /// columns × rows for a swapping symmetry, else rows × columns; row-major.
    static func mappedCell(_ cell: Int, rows: Int, columns: Int, _ symmetry: GridSymmetry) -> Int {
        let r: Int = cell / columns
        let c: Int = cell % columns
        let width: Int = swaps(symmetry) ? rows : columns
        let place: (row: Int, column: Int)
        switch symmetry {
        case .identity: place = (row: r, column: c)
        case .quarterTurn: place = (row: c, column: rows - 1 - r)
        case .halfTurn: place = (row: rows - 1 - r, column: columns - 1 - c)
        case .threeQuarterTurn: place = (row: columns - 1 - c, column: r)
        case .mirrorRows: place = (row: rows - 1 - r, column: c)
        case .mirrorColumns: place = (row: r, column: columns - 1 - c)
        case .transpose: place = (row: c, column: r)
        case .antiTranspose: place = (row: columns - 1 - c, column: rows - 1 - r)
        }
        return place.row * width + place.column
    }

    /// `hues` (one per lamp of `level`) carried to the image: re-listed in the image's lamp order, negated when asked.
    static func mappedHues(_ level: Level, _ hues: [Int], _ symmetry: GridSymmetry, negated: Bool) -> [Int] {
        var placed: [(bed: Int, hue: Int)] = []
        for index in 0..<level.lamps.count {
            let hue: Int = negated ? (12 - hues[index]) % 12 : hues[index]
            placed.append((bed: mappedCell(level.lamps[index], rows: level.rows, columns: level.columns, symmetry),
                           hue: hue))
        }
        placed.sort { (left: (bed: Int, hue: Int), right: (bed: Int, hue: Int)) -> Bool in left.bed < right.bed }
        var result: [Int] = []
        for item in placed { result.append(item.hue) }
        return result
    }

    /// The image of `level` under `symmetry` (and the negation of every hue, transfer and bloom when `negated`), with
    /// its start hues mapped as hues, id `id` and budget `budget`.
    static func mappedLevel(_ level: Level, _ symmetry: GridSymmetry, negated: Bool, id: String = "sg-image",
                            budget: Int = 60) throws -> Level {
        let rows: Int = swaps(symmetry) ? level.columns : level.rows
        let columns: Int = swaps(symmetry) ? level.rows : level.columns
        func move(_ bed: Int) -> Int { mappedCell(bed, rows: level.rows, columns: level.columns, symmetry) }
        func sign(_ value: Int) -> Int { negated ? (12 - value) % 12 : value }
        var lamps: [Int] = []
        for lamp in level.lamps { lamps.append(move(lamp)) }
        var pinned: [Int] = []
        for lamp in level.pinned { pinned.append(move(lamp)) }
        var pattern: [Int] = []
        for flower in level.pattern { pattern.append(move(flower)) }
        var flowerBlooms: [(bed: Int, bloom: Int)] = []
        for index in 0..<level.flowers.count {
            flowerBlooms.append((bed: move(level.flowers[index]), bloom: sign(level.blooms[index])))
        }
        flowerBlooms.sort { (left: (bed: Int, bloom: Int), right: (bed: Int, bloom: Int)) -> Bool in
            left.bed < right.bed
        }
        var flowers: [Int] = []
        var blooms: [Int] = []
        for item in flowerBlooms {
            flowers.append(item.bed)
            blooms.append(item.bloom)
        }
        let original: [(lamp: Int, flower: Int)] = plainPairs(rows: level.rows, columns: level.columns,
                                                              lamps: level.lamps, flowers: level.flowers)
        var transfer: [String: Int] = [:]
        for index in 0..<original.count {
            transfer["\(move(original[index].lamp))-\(move(original[index].flower))"] = sign(level.panes[index])
        }
        var panes: [Int] = []
        for pair in plainPairs(rows: rows, columns: columns, lamps: lamps, flowers: flowers) {
            panes.append(transfer["\(pair.lamp)-\(pair.flower)"] ?? -1)
        }
        return try Level(id: id, rows: rows, columns: columns, lamps: lamps.sorted(), flowers: flowers,
                         lampHues: mappedHues(level, level.lampHues, symmetry, negated: negated),
                         pinned: pinned.sorted(), blooms: blooms, pattern: pattern.sorted(), panes: panes,
                         budget: budget)
    }

    /// `recipe` carried to its image under `symmetry` (target and start mapped alike, unmarked blooms in the image's
    /// flower order).
    static func mappedRecipe(_ recipe: GardenRecipe, _ symmetry: GridSymmetry, idea: GardenIdea?,
                             note: String?) throws -> GardenRecipe {
        let level: Level = try Compiler.level(from: recipe, id: "sg-test", budget: 60)
        let image: Level = try mappedLevel(level, symmetry, negated: false)
        var unmarked: [Int] = []
        for index in 0..<image.flowers.count where !image.pattern.contains(image.flowers[index]) {
            unmarked.append(image.blooms[index])
        }
        return GardenRecipe(rows: image.rows, columns: image.columns, lamps: image.lamps, flowers: image.flowers,
                            pinned: image.pinned, panes: image.panes,
                            target: GardenSetting(hues: mappedHues(level, recipe.target.hues, symmetry,
                                                                   negated: false)),
                            unmarkedBlooms: unmarked, pattern: image.pattern,
                            start: GardenSetting(hues: image.lampHues), slack: recipe.slack, idea: idea, note: note)
    }

    // MARK: Fixed recipes (g1303 report §7, §8)

    /// Authored level 1 of the model (band 1, bloom): 3 × 3, one lamp, 3 turns.
    static var a01: GardenRecipe {
        recipe(3, 3, lamps: [0], flowers: [1, 3], pinned: [], panes: [0, 0], target: [5], unmarked: [],
               pattern: [1, 3], start: [2])
    }

    /// Authored level 3 of the model (band 2, shared): 3 × 4, 7 turns.
    static var a03: GardenRecipe {
        recipe(3, 4, lamps: [1, 6], flowers: [0, 2, 7], pinned: [], panes: [0, 0, 0, 0], target: [3, 9],
               unmarked: [], pattern: [0, 2, 7], start: [0, 5])
    }

    /// Authored level 5 of the model (band 3, pane): 4 × 4, 10 turns; counterexample 2's original.
    static var a05: GardenRecipe {
        recipe(4, 4, lamps: [0, 6, 10, 13], flowers: [1, 2, 9, 14], pinned: [10], panes: [4, 7, 2, 9, 5, 3],
               target: [3, 8, 4, 5], unmarked: [0], pattern: [1, 2, 9], start: [0, 5, 4, 1], idea: .pane,
               note: "A pane shifts the colour.")
    }

    /// Counterexample 2's copy: a05 quarter-turned, lamp-gauged (+5, +7), flower-gauged (+4) and negated.
    static var a05Copy: GardenRecipe {
        recipe(4, 4, lamps: [3, 4, 9, 10], flowers: [5, 7, 8, 11], pinned: [9], panes: [1, 3, 5, 5, 2, 5],
               target: [4, 7, 1, 4], unmarked: [8], pattern: [5, 7, 11], start: [7, 11, 1, 7], idea: .pinned,
               note: "The same garden again.")
    }

    /// Authored level 7 of the model (band 4, triple): 4 × 5, 15 turns.
    static var a07: GardenRecipe {
        recipe(4, 5, lamps: [2, 6, 8, 12, 16], flowers: [1, 3, 7, 11, 17], pinned: [12],
               panes: [5, 11, 3, 8, 1, 2, 4, 6, 9, 7, 2, 5, 10], target: [7, 1, 10, 6, 4], unmarked: [8],
               pattern: [1, 3, 7, 17], start: [2, 4, 6, 6, 1], slack: 3)
    }

    /// Authored level 9 of the model before its repair round (band 5, aimed): flower 7 at bloom 0, two solutions.
    static func a09(idea: GardenIdea) -> GardenRecipe {
        recipe(5, 5, lamps: [0, 2, 8, 10, 12, 14, 16], flowers: [1, 3, 5, 7, 11, 13], pinned: [14, 16],
               panes: [2, 9, 7, 5, 1, 4, 11, 6, 3, 8, 0, 10, 5, 2, 7], target: [4, 9, 1, 7, 3, 6, 10], unmarked: [0],
               pattern: [1, 3, 5, 11, 13], start: [0, 5, 4, 11, 0, 6, 10], slack: 2, idea: idea,
               note: "An aimed stray rules out the twin.")
    }

    /// Authored level 10 of the model (band 5, crowd): 6 × 6, five turnable lamps, 18 turns.
    static var a10: GardenRecipe {
        recipe(6, 6, lamps: [3, 7, 10, 14, 21, 25, 28, 33], flowers: [8, 9, 13, 15, 20, 26, 27, 34],
               pinned: [3, 21, 33], panes: [3, 9, 10, 8, 4, 0, 8, 6, 4, 8, 10, 9, 3, 7, 11, 2],
               target: [5, 2, 9, 6, 3, 11, 7, 8], unmarked: [4, 10, 0], pattern: [8, 9, 15, 26, 27],
               start: [5, 9, 4, 2, 3, 8, 6, 8], slack: 2)
    }

    /// Counterexample 3: 3 × 3, lamps 4 and 7, flowers 1, 5 and 8 (8 unmarked, bloom 8), target [2, 10].
    static var cx3: GardenRecipe {
        recipe(3, 3, lamps: [4, 7], flowers: [1, 5, 8], pinned: [], panes: [0, 0, 0], target: [2, 10],
               unmarked: [8], pattern: [1, 5], start: [5, 1], idea: .stray, note: "No aim can settle this.")
    }

    /// Counterexample 1: the twin draft as a level (both lamps light flowers 0 and 4).
    static func cx1(blooms: [Int] = [1, 8], pattern: [Int] = [0, 4]) throws -> Level {
        try Level(id: "sg-twin", rows: 3, columns: 3, lamps: [1, 3], flowers: [0, 4], lampHues: [2, 7], pinned: [],
                  blooms: blooms, pattern: pattern, panes: [3, 8, 5, 1], budget: 8)
    }

    // MARK: The small manifest

    /// The small manifest's ten authored 3 × 3 recipes (each unique, reproduced on the model): band 0 one and two
    /// lamps; band 1 two lamps and three flowers; band 2 one turnable and one pinned lamp; band 3 two turnable and one
    /// pinned lamp with three flowers; band 4 two pinned lamps.
    static var smallAuthored: [GardenRecipe] {
        var result: [GardenRecipe] = []
        result.append(recipe(3, 3, lamps: [0], flowers: [1, 3], pinned: [], panes: [0, 0], target: [5],
                             unmarked: [], pattern: [1, 3], start: [2], idea: .bloom, note: "Small authored 0."))
        result.append(recipe(3, 3, lamps: [0, 8], flowers: [1, 7], pinned: [], panes: [0, 0], target: [11, 1],
                             unmarked: [], pattern: [1, 7], start: [1, 2], idea: .wrap, note: "Small authored 1."))
        result.append(recipe(3, 3, lamps: [0, 8], flowers: [1, 5, 7], pinned: [], panes: [0, 0, 0],
                             target: [3, 4], unmarked: [9], pattern: [1, 7], start: [0, 9], idea: .stray,
                             note: "Small authored 2."))
        result.append(recipe(3, 3, lamps: [1, 3], flowers: [0, 2, 4], pinned: [], panes: [0, 0, 0, 0, 0],
                             target: [2, 7], unmarked: [], pattern: [0, 2, 4], start: [0, 0], idea: .shared,
                             note: "Small authored 3."))
        result.append(recipe(3, 3, lamps: [0, 2], flowers: [1, 3], pinned: [2], panes: [0, 0, 0], target: [4, 6],
                             unmarked: [], pattern: [1, 3], start: [1, 6], idea: .pinned, note: "Small authored 4."))
        result.append(recipe(3, 3, lamps: [4, 8], flowers: [5, 7], pinned: [8], panes: [3, 0, 0, 5],
                             target: [2, 9], unmarked: [], pattern: [5, 7], start: [7, 9], idea: .pane,
                             note: "Small authored 5."))
        result.append(recipe(3, 3, lamps: [0, 4, 8], flowers: [1, 3, 5], pinned: [4], panes: [0, 0, 0, 0, 0, 0],
                             target: [1, 5, 10], unmarked: [0], pattern: [1, 5], start: [7, 5, 10], idea: .hub,
                             note: "Small authored 6."))
        result.append(recipe(3, 3, lamps: [1, 3, 5], flowers: [0, 2, 4], pinned: [5],
                             panes: [0, 0, 0, 0, 0, 0, 0], target: [4, 9, 2], unmarked: [8], pattern: [0, 2],
                             start: [4, 3, 2], idea: .triple, note: "Small authored 7."))
        result.append(recipe(3, 3, lamps: [0, 2, 4], flowers: [1, 3], pinned: [2, 4], panes: [0, 0, 0, 0, 0],
                             target: [5, 3, 7], unmarked: [], pattern: [1, 3], start: [9, 3, 7], idea: .crowd,
                             note: "Small authored 8."))
        result.append(recipe(3, 3, lamps: [0, 2, 6, 8], flowers: [1, 7], pinned: [2, 6], panes: [0, 0, 0, 0],
                             target: [8, 1, 2, 11], unmarked: [], pattern: [1, 7], start: [11, 1, 2, 0],
                             idea: .crowd, note: "Small authored 9."))
        return result
    }

    /// The model's turns for ``smallAuthored`` in order.
    static let smallTurns: [Int] = [3, 3, 8, 7, 3, 5, 6, 6, 4, 4]

    /// The small manifest's five 3 × 3 shapes (attempts 200, moves 1 … 6, slack 4), each a distinct (turnable,
    /// pinned, flowers) class so that no key repeats across bands; transfers drawn from band 2 on; cumulative ideas.
    static var smallShapes: [GardenBandShape] {
        let turnable: [ClosedRange<Int>] = [1...2, 2...2, 1...1, 2...2, 1...2]
        let pinned: [ClosedRange<Int>] = [0...0, 0...0, 1...1, 1...1, 2...2]
        let flowers: [ClosedRange<Int>] = [2...2, 3...3, 2...3, 3...3, 2...3]
        let marked: [ClosedRange<Int>] = [2...2, 2...3, 1...2, 2...3, 1...3]
        let added: [[GardenIdea]] = [[.bloom, .wrap], [.shared, .stray], [.pane, .pinned], [.triple, .hub],
                                     [.aimed, .crowd]]
        var ideas: Set<GardenIdea> = []
        var result: [GardenBandShape] = []
        for band in 0..<5 {
            for idea in added[band] { ideas.insert(idea) }
            result.append(GardenBandShape(name: "small-\(band + 1)", sizes: [GardenBoardSize(rows: 3, columns: 3)],
                                          turnable: turnable[band], pinned: pinned[band], flowers: flowers[band],
                                          marked: marked[band], drawsTransfers: band >= 2, moves: 1...6, slack: 4,
                                          ideas: ideas, attempts: 200))
        }
        return result
    }

    /// The small manifest with `authored` (default: ``smallAuthored``).
    static func smallManifest(authored: [GardenRecipe]? = nil) throws -> Manifest {
        try Manifest(id: "sg-small-test", seed: seed, shapes: smallShapes, authored: authored ?? smallAuthored)
    }

    // MARK: Level of a recipe (T-R03G1303-009)

    @Test func levelOfARecipeIsExact() throws {
        let recipes: [GardenRecipe] = [Self.a01, Self.a03, Self.a05, Self.a07, Self.a10]
        let expectedBlooms: [[Int]] = [[5, 5], [3, 0, 9], [7, 3, 8, 0], [0, 9, 1, 8, 1], [1, 9, 4, 9, 10, 8, 2, 0]]
        for index in 0..<recipes.count {
            let recipe: GardenRecipe = recipes[index]
            let level: Level = try Compiler.level(from: recipe, id: "sg-test", budget: 59)
            #expect(level.id == "sg-test" && level.budget == 59 && level.version == 1 && !level.certifiedImpossible)
            #expect(level.rows == recipe.rows && level.columns == recipe.columns)
            #expect(level.lamps == recipe.lamps && level.flowers == recipe.flowers && level.pinned == recipe.pinned)
            #expect(level.pattern == recipe.pattern && level.panes == recipe.panes)
            #expect(level.lampHues == recipe.start.hues && level.lampHues != recipe.target.hues, "start, not target")
            #expect(level.blooms == recipe.blooms() && level.blooms == expectedBlooms[index], "recipe \(index)")
            #expect(level.blooms == Self.plainMarkedBlooms(recipe), "marked blooms are the plain target mixes")
        }
    }

    /// The blooms restated: marked flowers at their plain target mix, unmarked ones as stored, flower order.
    static func plainMarkedBlooms(_ recipe: GardenRecipe) -> [Int] {
        let mixes: [Int] = plainMixes(recipe, recipe.target.hues)
        var result: [Int] = []
        var next: Int = 0
        for index in 0..<recipe.flowers.count {
            if recipe.pattern.contains(recipe.flowers[index]) {
                result.append(mixes[index])
            } else {
                result.append(recipe.unmarkedBlooms[next])
                next += 1
            }
        }
        return result
    }

    @Test func levelRefusalsPassThrough() {
        let isolated: GardenRecipe = Self.recipe(3, 3, lamps: [0, 8], flowers: [1, 3], pinned: [], panes: [0, 0],
                                                 target: [5, 0], unmarked: [], pattern: [1, 3], start: [2, 0])
        do {
            _ = try Compiler.level(from: isolated, id: "sg-test", budget: 9)
            Issue.record("a lamp without a flower was accepted")
        } catch {
            #expect(error.code == .isolated && error.reasonCode == "r3-g13.isolated")
        }
        do {
            _ = try Compiler.level(from: Self.a01, id: "sg-test", budget: 61)
            Issue.record("budget 61 was accepted")
        } catch {
            #expect(error.code == .budget)
        }
    }

    // MARK: Generation (T-R03G1303-009)

    @Test(arguments: 0..<5) func generationStaysInsideEveryStandardShape(band: Int) throws {
        let shape: GardenBandShape = Manifest.standard.shapes[band]
        var accepted: Int = 0
        var proven: Int = 0
        var reasons: [String: Int] = [:]
        let allowed: Set<String> = ["isolated", "inert", "twin"]
        for draw in 0..<20 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(band * 1_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            let result: Result<GardenRecipe, CurriculumRejection> = Compiler.generate(shape, random: &random)
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            #expect(Compiler.generate(shape, random: &again) == result && again == random, "determinism \(draw)")
            let draft: GardenRecipe
            switch result {
            case .success(let found): draft = found
            case .failure(let rejection):
                #expect(allowed.contains(rejection.reason), "band \(band) draw \(draw): \(rejection.reason)")
                reasons[rejection.reason, default: 0] += 1
                continue
            }
            accepted += 1
            try Self.confirmDraft(draft, shape: shape)
            // The spine: the target is the only setting meeting every marked bloom (brute force, bounded per band).
            if draft.lamps.count - draft.pinned.count <= 4 || proven < 3 {
                #expect(Self.markedSolutionCount(draft) == 1, "band \(band) draw \(draw) spine")
                proven += 1
            }
        }
        print("PROBE compiler-generate band \(band + 1) drafts \(accepted) of 20 rejections \(reasons)")
        #expect(accepted >= 1)
    }

    /// Checks a generated draft against `shape` and the rules, restated independently.
    static func confirmDraft(_ draft: GardenRecipe, shape: GardenBandShape) throws {
        var sizes: Set<GardenBoardSize> = []
        for size in shape.sizes { sizes.insert(size) }
        #expect(sizes.contains(GardenBoardSize(rows: draft.rows, columns: draft.columns)))
        let turnableCount: Int = draft.lamps.count - draft.pinned.count
        #expect(shape.turnable.contains(turnableCount) && shape.pinned.contains(draft.pinned.count))
        #expect(shape.flowers.contains(draft.flowers.count))
        #expect(draft.pattern.count <= shape.marked.upperBound && draft.pattern.count >= turnableCount)
        #expect(draft.pattern.count >= min(shape.marked.lowerBound, draft.flowers.count))
        #expect(draft.start == draft.target && draft.slack == shape.slack && draft.idea == nil && draft.note == nil)
        #expect(draft.target.hues.count == draft.lamps.count)
        for hue in draft.target.hues { #expect(hue >= 0 && hue < 12) }
        #expect(draft.lamps == draft.lamps.sorted() && draft.flowers == draft.flowers.sorted())
        for pin in draft.pinned { #expect(draft.lamps.contains(pin)) }
        let pairs: [(lamp: Int, flower: Int)] = plainPairs(rows: draft.rows, columns: draft.columns,
                                                           lamps: draft.lamps, flowers: draft.flowers)
        #expect(pairs.count == draft.panes.count)
        if !shape.drawsTransfers {
            for transfer in draft.panes { #expect(transfer == 0) }
        }
        for lamp in draft.lamps {
            var lit: Bool = false
            for pair in pairs where pair.lamp == lamp { lit = true }
            #expect(lit, "lamp \(lamp) in a pane")
        }
        for flower in draft.flowers {
            var turnable: Bool = false
            for pair in pairs where pair.flower == flower && !draft.pinned.contains(pair.lamp) { turnable = true }
            #expect(turnable, "flower \(flower) lit by a turnable lamp (no inert flower)")
        }
        let marked: [[Int]] = plainRows(draft, flowers: draft.pattern)
        #expect(ModularRank.rank(marked, modulo: 2) == turnableCount, "spine rank modulo 2")
        #expect(ModularRank.rank(marked, modulo: 3) == turnableCount, "spine rank modulo 3")
        let mixes: [Int] = plainMixes(draft, draft.target.hues)
        #expect(draft.blooms() == plainMarkedBlooms(draft))
        var next: Int = 0
        for index in 0..<draft.flowers.count where !draft.pattern.contains(draft.flowers[index]) {
            #expect(draft.unmarkedBlooms[next] != mixes[index] && draft.unmarkedBlooms[next] < 12)
            next += 1
        }
        #expect(next == draft.unmarkedBlooms.count)
        let probe: Level? = try Compiler.probeLevel(draft).get()
        let level: Level = try #require(probe, "a unique draft has a non-solving neighbour")
        #expect(Compiler.isTwinFree(level))
    }

    // MARK: Twin test (T-R03G1303-016)

    @Test func isTwinFreeAgreesWithTheFirstTwinWalk() throws {
        var compared: Int = 0
        var twins: Int = 0
        var draw: Int = 0
        while compared < 50 && draw < 600 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(5_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            draw += 1
            guard let level = Self.randomLevel(random: &random) else { continue }
            let start: GardenSetting = level.startSetting
            let twin: GardenSetting? = CurriculumIdeas.firstTwin(
                Self.allSettings(level), target: start,
                key: { (setting: GardenSetting) -> [Int] in Light.mixes(level, setting) })
            #expect(Compiler.isTwinFree(level) == (twin == nil), "\(level.lamps) \(level.flowers) \(level.pinned)")
            compared += 1
            if twin != nil { twins += 1 }
        }
        print("PROBE compiler-twin-oracle compared \(compared) twins \(twins) draws \(draw)")
        #expect(compared == 50 && twins > 0 && twins < compared)
    }

    /// A random level on a 3 × 3 or 3 × 4 board: 2 … 3 turnable lamps and 0 … 1 pinned lamp on drawn beds, each
    /// non-lamp neighbour of a lamp a flower unless drawn away, random hues, blooms and transfers, the first flower
    /// marked; nil when the level rules refuse it.
    static func randomLevel(random: inout SeededRandom) -> Level? {
        let columns: Int = random.int(3...4)
        let count: Int = 3 * columns
        let lampCount: Int = random.int(2...4)
        var beds: [Int] = []
        for bed in 0..<count { beds.append(bed) }
        var lamps: [Int] = []
        for index in 0..<lampCount {
            beds.swapAt(index, random.int(index...(count - 1)))
            lamps.append(beds[index])
        }
        lamps.sort()
        var flowers: [Int] = []
        for bed in 0..<count where !lamps.contains(bed) {
            var near: Bool = false
            for lamp in lamps where abs(lamp / columns - bed / columns) + abs(lamp % columns - bed % columns) == 1 {
                near = true
            }
            if near && random.int(0...3) != 0 { flowers.append(bed) }
        }
        guard !flowers.isEmpty else { return nil }
        let pinned: [Int] = lampCount == 4 ? [lamps[random.int(0...3)]] : []
        var hues: [Int] = []
        for _ in lamps { hues.append(random.int(0...11)) }
        var blooms: [Int] = []
        for _ in flowers { blooms.append(random.int(0...11)) }
        var panes: [Int] = []
        for _ in plainPairs(rows: 3, columns: columns, lamps: lamps, flowers: flowers) {
            panes.append(random.int(0...11))
        }
        return try? Level(id: "sg-random", rows: 3, columns: columns, lamps: lamps, flowers: flowers,
                          lampHues: hues, pinned: pinned, blooms: blooms, pattern: [flowers[0]], panes: panes,
                          budget: 60)
    }

    // MARK: The spec counterexamples (T-R03G1303-016)

    @Test func cx1TheTwinDraftHasTwelveSolutionsWhateverTheBlooms() throws {
        let level: Level = try Self.cx1()
        #expect(!Compiler.isTwinFree(level))
        #expect(Compiler.spine(level, order: [0, 4], count: 2) == nil, "no spine on dependent columns")
        #expect(Light.physicalJudge(level, GardenSetting(hues: [5, 9])) == .solved, "the hidden target solves")
        let found: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(level)))
        #expect(found.solutionCount == 12 && found.target.hues == [2, 0] && found.moveCount == 5)
        let entries: Int = found.certificate?.entries.count ?? -1
        print("PROBE compiler-cx1 work \(found.work) certificate \(entries) (model 157, 144)")
        #expect(Self.outcome(Compiler.accept(level, target: GardenSetting(hues: [5, 9]), moves: 1...56,
                                             slack: 2)) == "ambiguous")
        var valid: Int = 0
        var none: Int = 0
        var twelve: Int = 0
        let patterns: [[Int]] = [[0], [4], [0, 4]]
        for first in 0..<12 {
            for second in 0..<12 {
                for pattern in patterns {
                    guard let candidate = try? Self.cx1(blooms: [first, second], pattern: pattern) else { continue }
                    valid += 1
                    let count: Int = Self.bruteSolutions(candidate).count
                    if count == 0 { none += 1 }
                    if count == 12 { twelve += 1 }
                }
            }
        }
        #expect(valid == 409 && none == 156 && twelve == 253, "valid \(valid), 0: \(none), 12: \(twelve)")
    }

    @Test func cx2TheRotatedGaugedNegatedCopySharesTheKey() throws {
        let original: Level = try Compiler.level(from: Self.a05, id: "r03-g13-a05", budget: 13)
        let copy: Level = try Compiler.level(from: Self.a05Copy, id: "r03-g13-a05", budget: 13)
        #expect(original.blooms == [7, 3, 8, 0] && copy.blooms == [4, 5, 8, 9])
        #expect(original.fingerprint != copy.fingerprint)
        let first: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(original)))
        let second: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(copy)))
        #expect(first.solutionCount == 1 && first.moveCount == 10 && first.target.hues == [3, 8, 4, 5])
        #expect(second.solutionCount == 1 && second.moveCount == 10 && second.target.hues == [4, 7, 1, 4])
        #expect(Compiler.geometryKey(original, target: first.target) ==
                Compiler.geometryKey(copy, target: second.target))
        // The raw board images of the original never equal the copy's fields: only the gauged key catches it.
        for symmetry in original.grid.symmetries {
            let image: Level = try Self.mappedLevel(original, symmetry, negated: false, id: copy.id, budget: 13)
            #expect(image != copy, "\(symmetry)")
        }
        var seen: Set<String> = []
        try Compiler.checkAuthored(Self.a05, index: 4, band: 2, seen: &seen)
        #expect(throws: GardenCurriculumError.recipe(index: 5, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(Self.a05Copy, index: 5, band: 2, seen: &seen)
        }
    }

    @Test func cx3TheAimedStrayMakesNoProgress() throws {
        let before: Level = try Compiler.level(from: Self.cx3, id: "sg-cx3", budget: 10)
        let solutions: [[Int]] = Self.bruteSolutions(before)
        #expect(solutions.count == 11 && !solutions.contains([2, 8]) && solutions.contains([2, 0]))
        guard case .success(.ambiguous(let goal, let listed)) = Compiler.probe(Self.cx3) else {
            Issue.record("counterexample 3 is not ambiguous")
            return
        }
        #expect(goal == [2, 10] && listed.count == 11)
        #expect(CurriculumDraw.competitor(goal: goal, solutions: listed) == [2, 0])
        let aimed: GardenRecipe = try #require(Compiler.repair(Self.cx3, competitor: GardenSetting(hues: [2, 0]),
                                                               aimed: []))
        #expect(aimed.unmarkedBlooms == [0] && aimed.target == Self.cx3.target && aimed.start == Self.cx3.start)
        let after: Level = try Compiler.level(from: aimed, id: "sg-cx3", budget: 10)
        let remaining: [[Int]] = Self.bruteSolutions(after)
        #expect(remaining.count == 11 && remaining.contains([2, 8]) && !remaining.contains([2, 0]), "re-admitted")
        guard case .success(.ambiguous(_, let still)) = Compiler.probe(aimed) else {
            Issue.record("the aimed recipe is not ambiguous")
            return
        }
        #expect(still.count == 11 && CurriculumDraw.competitor(goal: goal, solutions: still) == [2, 1])
        #expect(Compiler.repair(aimed, competitor: GardenSetting(hues: [2, 1]), aimed: [8]) == nil)
        switch Compiler.repaired(Self.cx3) {
        case .success: Issue.record("counterexample 3 was settled")
        case .failure(let rejection): #expect(rejection.reason == "ambiguous")
        }
        let found: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(after)))
        #expect(found.solutionCount == 11 && found.moveCount == 3 && found.target.hues == [2, 1])
        #expect(Self.outcome(Compiler.accept(after, target: Self.cx3.target, moves: 1...56, slack: 4)) == "ambiguous")
    }

    // MARK: Images and the geometry key (T-R03G1303-016)

    @Test(arguments: 0..<3) func everyImageKeepsTheSolutionsAndTurns(index: Int) throws {
        let level: Level
        switch index {
        case 0: level = try GardenFixtures.fxSmall()
        case 1: level = try Compiler.level(from: Self.a07, id: "r03-g13-a07", budget: 18)
        default: level = try GardenFixtures.tall()
        }
        let base: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(level)))
        let key: String = Compiler.geometryKey(level, target: base.target)
        #expect(key.count == 64 && Compiler.keyTexts(level, target: base.target).count == 16)
        for symmetry in GridSymmetry.allCases {
            for negated in [false, true] {
                let image: Level = try Self.mappedLevel(level, symmetry, negated: negated)
                let found: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(image)))
                #expect(found.solutionCount == base.solutionCount && found.moveCount == base.moveCount,
                        "\(symmetry) negated \(negated)")
                let target: GardenSetting = GardenSetting(hues: Self.mappedHues(level, base.target.hues, symmetry,
                                                                                negated: negated))
                #expect(Light.physicalJudge(image, target) == .solved)
                #expect(Compiler.geometryKey(image, target: target) == key, "\(symmetry) negated \(negated) key")
            }
        }
        print("PROBE compiler-images level \(index) solutions \(base.solutionCount) turns \(base.moveCount)")
    }

    @Test func geometryKeyUnderGaugesAndChanges() throws {
        let level: Level = try Compiler.level(from: Self.a07, id: "r03-g13-a07", budget: 18)
        let target: [Int] = Self.a07.target.hues
        let key: String = Compiler.geometryKey(level, target: Self.a07.target)
        #expect(Compiler.excess(level, target: Self.a07.target) == [0, 0, 0, 8, 0], "marked 0, unmarked 8 − 0")
        // Lamp gauges: a turnable lamp (index 0) by +5 and the pinned lamp 12 (index 3) by +7.
        for (lamp, shift) in [(0, 5), (3, 7)] {
            var hues: [Int] = level.lampHues
            hues[lamp] = (hues[lamp] + shift) % 12
            var moved: [Int] = target
            moved[lamp] = (moved[lamp] + shift) % 12
            var panes: [Int] = level.panes
            let pairs: [(lamp: Int, flower: Int)] = Self.plainPairs(rows: 4, columns: 5, lamps: level.lamps,
                                                                    flowers: level.flowers)
            for index in 0..<pairs.count where pairs[index].lamp == level.lamps[lamp] {
                panes[index] = (panes[index] + 12 - shift) % 12
            }
            let gauged: Level = try Self.remade(level, lampHues: hues, panes: panes)
            #expect(Compiler.geometryKey(gauged, target: GardenSetting(hues: moved)) == key, "lamp gauge \(lamp)")
        }
        // One-pane flower gauge on flower 7 (index 2) by +4.
        let pairs: [(lamp: Int, flower: Int)] = Self.plainPairs(rows: 4, columns: 5, lamps: level.lamps,
                                                                flowers: level.flowers)
        var panes: [Int] = level.panes
        var blooms: [Int] = level.blooms
        var shifted: Bool = false
        for index in 0..<pairs.count where pairs[index].flower == 7 && !shifted {
            panes[index] = (panes[index] + 4) % 12
            shifted = true
        }
        blooms[2] = (blooms[2] + 4) % 12
        let flowerGauged: Level = try Self.remade(level, blooms: blooms, panes: panes)
        #expect(Compiler.geometryKey(flowerGauged, target: Self.a07.target) == key, "flower gauge")
        // Negation, and id, budget and start.
        let negated: Level = try Self.mappedLevel(level, .identity, negated: true)
        var negatedTarget: [Int] = []
        for hue in target { negatedTarget.append((12 - hue) % 12) }
        #expect(Compiler.geometryKey(negated, target: GardenSetting(hues: negatedTarget)) == key, "negation")
        var start: [Int] = target
        start[0] = (start[0] + 1) % 12
        let restarted: Level = try Self.remade(level, id: "sg-other", lampHues: start, budget: 30)
        #expect(Compiler.geometryKey(restarted, target: Self.a07.target) == key, "id, budget and start")
        // A moved pin, a changed unmarked excess and a moved lamp change the key.
        let movedPin: Level = try Self.remade(level, pinned: [8])
        #expect(Compiler.geometryKey(movedPin, target: Self.a07.target) != key, "a moved pin")
        let mix: Int = try #require(Light.mix(level, Self.a07.target, flower: 11))
        var other: [Int] = level.blooms
        other[3] = (mix + 2) % 12 == other[3] ? (mix + 3) % 12 : (mix + 2) % 12
        let changed: Level = try Self.remade(level, blooms: other)
        #expect(Compiler.geometryKey(changed, target: Self.a07.target) != key, "a changed unmarked excess")
        let corner: Level = try Compiler.level(from: Self.a01, id: "sg-a", budget: 9)
        let centre: Level = try Level(id: "sg-a", rows: 3, columns: 3, lamps: [4], flowers: [1, 3], lampHues: [2],
                                      pinned: [], blooms: [5, 5], pattern: [1, 3], panes: [0, 0], budget: 9)
        #expect(Compiler.geometryKey(corner, target: GardenSetting(hues: [5])) !=
                Compiler.geometryKey(centre, target: GardenSetting(hues: [5])), "a moved lamp")
    }

    // MARK: Repair probe (T-R03G1303-016)

    @Test func probeUsesTheFirstNonSolvingNeighbour() throws {
        // Lamp 0 lights only unmarked flower 1 (bloom 5, target mix 3): both of its turns still solve.
        let loose: GardenRecipe = Self.recipe(3, 3, lamps: [0, 8], flowers: [1, 7], pinned: [], panes: [0, 0],
                                              target: [3, 6], unmarked: [5], pattern: [7], start: [3, 7])
        let probe: Level? = try Compiler.probeLevel(loose).get()
        let level: Level = try #require(probe)
        #expect(level.lampHues == [3, 7] && level.id == "sg-key" && level.budget == 60, "lamp 8 +1 is the first")
        guard case .success(.ambiguous(let goal, let solutions)) = Compiler.probe(loose) else {
            Issue.record("the loose recipe is not ambiguous")
            return
        }
        #expect(goal == [3, 6] && solutions.count == 11)
        // With lamp 8 pinned every one-turn neighbour solves: ambiguous with those neighbours.
        let pinned: GardenRecipe = Self.recipe(3, 3, lamps: [0, 8], flowers: [1, 7], pinned: [8], panes: [0, 0],
                                               target: [3, 6], unmarked: [5], pattern: [7], start: [3, 6])
        #expect(try Compiler.probeLevel(pinned).get() == nil)
        #expect(Compiler.probe(pinned) == .success(.ambiguous(goal: [3], solutions: [[4], [2]])))
        // The probe's reading of every solver answer.
        let empty: ProductRefutation = ProductRefutation(domainSizes: [], entries: [])
        func trivial(_ count: Int, _ certificate: ProductRefutation?) -> GardenSolverResult {
            .trivial(GardenWitness(target: GardenSetting(hues: [3, 6]), moves: [], changedVariables: 0,
                                   solutionCount: count, work: 1, contrast: nil, certificate: certificate,
                                   contradictsFlag: false))
        }
        let uncertified: Result<CurriculumProbe, CurriculumRejection> =
            .failure(CurriculumRejection(reason: "uncertified"))
        #expect(Compiler.probeAnswer(trivial(2, nil), goal: [3, 6]) == uncertified)
        #expect(Compiler.probeAnswer(trivial(1, nil), goal: [3, 6]) == uncertified)
        #expect(Compiler.probeAnswer(trivial(1, empty), goal: [3, 6]) == .success(.settled))
        #expect(Compiler.probeAnswer(trivial(2, empty), goal: [3, 6]) ==
                .success(.ambiguous(goal: [3, 6], solutions: [])))
        let turn: DialTurn = try #require(DialTurn(control: 0, direction: 1))
        let solved: GardenSolverResult = .solved(GardenWitness(
            target: GardenSetting(hues: [3, 6]), moves: [turn], changedVariables: 1, solutionCount: 1, work: 1,
            contrast: nil, certificate: empty, contradictsFlag: false))
        #expect(Compiler.probeAnswer(solved, goal: [3, 6]) == .failure(CurriculumRejection(reason: "targetFails")))
        #expect(Compiler.probeAnswer(.unsolvable(work: 3, certificate: nil), goal: [3, 6]) ==
                .failure(CurriculumRejection(reason: "unsolvable")))
        #expect(Compiler.probeAnswer(.undecided(work: 5), goal: [3, 6]) ==
                .failure(CurriculumRejection(reason: "undecided")))
        var bad: [Int] = Self.a01.target.hues
        bad.append(4)
        let short: GardenRecipe = Self.recipe(3, 3, lamps: [0], flowers: [1, 3], pinned: [], panes: [0, 0],
                                              target: bad, unmarked: [], pattern: [1, 3], start: [2])
        #expect(Compiler.probe(short) == .failure(CurriculumRejection(reason: "invalidLevel")))
    }

    // MARK: Acceptance (T-R03G1303-009)

    @Test func everyAcceptanceVerdictFromARealLevel() throws {
        let level: Level = try Compiler.level(from: Self.a03, id: "sg-key", budget: 60)
        let target: GardenSetting = Self.a03.target
        let witness: GardenWitness = try Compiler.accept(level, target: target, moves: 4...8, slack: 4).get()
        #expect(witness.target == target && witness.moveCount == 7 && witness.isUnique)
        #expect(witness.contrast != nil && witness.certificate != nil)
        let final: Level = try #require(Compiler.rebudgeted(level, budget: witness.moveCount + 4))
        #expect(final.budget == 11 && SpectrumGardenReplay.verify(final, witness: witness))
        #expect(Self.outcome(Compiler.accept(level, target: Self.a03.start, moves: 4...8, slack: 4)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...6, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: 60)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: -7)) == "unverified")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 4...8, slack: 4, budget: 0)) ==
                "invalidLevel")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 4...8, slack: 4, budget: 1)) ==
                "undecided")
        let twin: Level = try Compiler.level(from: Self.cx3, id: "sg-key", budget: 60)
        #expect(Self.outcome(Compiler.accept(twin, target: Self.cx3.target, moves: 1...56, slack: 4)) == "ambiguous")
        // "trivial" and "unsolvable" need a level whose start solves or whose target does not: the level refuses the
        // first and the pre-solve "targetFails" check catches the second, so no real candidate reaches them.
    }

    // MARK: Ideas (T-R03G1303-021)

    @Test func ideasPerLevelAndTheirIntroduction() throws {
        let small: [GardenRecipe] = Self.smallAuthored
        var recipes: [GardenRecipe] = []
        var taught: [GardenIdea] = []
        recipes.append(Self.a01)
        taught.append(.bloom)
        recipes.append(small[1])
        taught.append(.wrap)
        recipes.append(Self.a03)
        taught.append(.shared)
        recipes.append(small[2])
        taught.append(.stray)
        recipes.append(Self.a05)
        taught.append(.pane)
        recipes.append(small[4])
        taught.append(.pinned)
        recipes.append(Self.a07)
        taught.append(.triple)
        recipes.append(small[6])
        taught.append(.hub)
        recipes.append(Self.a10)
        taught.append(.crowd)
        var found: [Set<GardenIdea>] = []
        for index in 0..<recipes.count {
            let level: Level = try Compiler.level(from: recipes[index], id: "sg-key", budget: 60)
            let witness: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(level)))
            let ideas: Set<GardenIdea> = Compiler.ideas(level, witness: witness, repaired: false)
            #expect(ideas.contains(taught[index]) && ideas.contains(.bloom) && !ideas.contains(.aimed),
                    "\(taught[index])")
            found.append(ideas)
        }
        #expect(found[0] == [.bloom])
        #expect(found[1] == [.bloom, .wrap])
        #expect(found[3] == [.bloom, .stray])
        #expect(found[5] == [.bloom, .pinned])
        #expect(found[7] == [.bloom, .wrap, .stray, .pinned, .hub])
        #expect(!Compiler.isTaught(found[7], band: 2) && Compiler.isTaught(found[7], band: 3), "hub in band 4")
        // Aimed: only a repaired construction (authored level 9 after its round).
        let level: Level = try Compiler.level(from: Self.a01, id: "sg-key", budget: 60)
        let witness: GardenWitness = try #require(Self.witness(try SpectrumGardenSolver.solve(level)))
        #expect(Compiler.ideas(level, witness: witness, repaired: true) == [.bloom, .aimed])
        let bands: [GardenIdea: Int] = [.bloom: 0, .wrap: 0, .shared: 1, .stray: 1, .pane: 2, .pinned: 2,
                                        .triple: 3, .hub: 3, .aimed: 4, .crowd: 4]
        for idea in GardenIdea.allCases { #expect(Compiler.introduction(of: idea) == bands[idea], "\(idea)") }
    }

    // MARK: Authored checks and repair rounds (T-R03G1303-021, 024)

    @Test func authoredChecksCountTheRepairRounds() throws {
        var seen: Set<String> = []
        let aimed: SpectrumGardenCompiler.Accepted = try Compiler.checkAuthored(Self.a09(idea: .aimed), index: 8,
                                                                                band: 4, seen: &seen)
        #expect(aimed.recipe.unmarkedBlooms == [5], "flower 7 aimed at the competitor's mix")
        #expect(aimed.witness.moveCount == 18 && aimed.witness.target.hues == [4, 9, 1, 7, 3, 6, 10])
        #expect(seen.count == 2)
        switch Compiler.repaired(Self.a09(idea: .aimed)) {
        case .success(let fixed): #expect(fixed.rounds == 1 && fixed.recipe == aimed.recipe)
        case .failure(let rejection): Issue.record("level 9 was not repaired: \(rejection.reason)")
        }
        var other: Set<String> = []
        #expect(throws: GardenCurriculumError.recipe(index: 8, reason: "repair")) {
            _ = try Compiler.checkAuthored(Self.a09(idea: .crowd), index: 8, band: 4, seen: &other)
        }
        let early: GardenRecipe = Self.retagged(Self.a01, idea: .aimed, note: "Not aimed at all.")
        #expect(throws: GardenCurriculumError.recipe(index: 0, reason: "repair")) {
            _ = try Compiler.checkAuthored(early, index: 0, band: 4, seen: &other)
        }
        #expect(throws: GardenCurriculumError.recipe(index: 0, reason: "untaught")) {
            _ = try Compiler.checkAuthored(Self.smallAuthored[3], index: 0, band: 0, seen: &other)
        }
        #expect(other.isEmpty)
        try Compiler.checkAuthored(Self.smallAuthored[0], index: 0, band: 0, seen: &other)
        #expect(throws: GardenCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(Self.smallAuthored[0], index: 1, band: 0, seen: &other)
        }
        let isolated: GardenRecipe = Self.recipe(3, 3, lamps: [0, 8], flowers: [1, 3], pinned: [], panes: [0, 0],
                                                 target: [5, 0], unmarked: [], pattern: [1, 3], start: [2, 0],
                                                 idea: .bloom, note: "Isolated.")
        #expect(throws: GardenCurriculumError.recipe(index: 1, reason: "r3-g13.isolated")) {
            _ = try Compiler.checkAuthored(isolated, index: 1, band: 0, seen: &other)
        }
        let small: [GardenRecipe] = Self.smallAuthored
        for index in 0..<small.count {
            var fresh: Set<String> = []
            let checked: SpectrumGardenCompiler.Accepted = try Compiler.checkAuthored(small[index], index: index,
                                                                                      band: index / 2, seen: &fresh)
            #expect(checked.witness.moveCount == Self.smallTurns[index], "small authored \(index)")
        }
    }

    // MARK: Compilation (T-R03G1303-009, 024)

    @Test func smallManifestCompilesBandByBand() throws {
        let manifest: Manifest = try Self.smallManifest()
        var entries: [GardenCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part: (entries: [GardenCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == 20, "band \(band)")
            #expect(try Compiler.compileBand(manifest, band: band) == part.entries, "band \(band)")
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { rejections[reason, default: 0] += count }
        }
        let catalog: SpectrumGardenCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries && catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        let palettes: Set<String> = Set(Compiler.varietySpec.palettes)
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(Compiler.varietySpec, seed: manifest.seed,
                                                                           bands: 5, perBand: 20)
        var keys: Set<String> = []
        for index in 0..<entries.count {
            let entry: GardenCurriculumEntry = entries[index]
            #expect(entry.index == index && entry.band == index / 20)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "sg", index: index))
            #expect(entry.level.id == "sg-" + String(format: "%03d", index + 1))
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
            #expect(entry.authored == (index % 20 < 2))
            #expect(entry.moveCount == entry.turns.count && entry.solutionCount == 1)
            #expect(entry.level.budget == entry.moveCount + 4 && entry.level.budget <= 60)
            #expect(palettes.contains(entry.palette))
            #expect(entry.palette == varieties[index].paletteID && entry.variety == varieties[index].values)
            #expect(Self.bruteSolutions(entry.level) == [Self.turnableHues(entry.level, entry.target)],
                    "brute force agrees with the solver, \(entry.level.id)")
            if entry.authored {
                let authored: GardenRecipe = Self.smallAuthored[entry.band * 2 + index % 20]
                #expect(entry.idea == authored.idea && entry.note == authored.note)
                #expect(entry.level.lampHues == authored.start.hues && entry.target == authored.target)
                #expect(entry.moveCount == Self.smallTurns[entry.band * 2 + index % 20])
            } else {
                #expect(entry.idea == nil && entry.note == nil)
                #expect(manifest.shapes[entry.band].moves.contains(entry.moveCount))
                let generated: GardenRecipe = GardenRecipe(
                    rows: 3, columns: 3, lamps: entry.level.lamps, flowers: entry.level.flowers,
                    pinned: entry.level.pinned, panes: entry.level.panes, target: entry.target,
                    unmarkedBlooms: [], pattern: entry.level.pattern, start: entry.target, slack: 4, idea: nil,
                    note: nil)
                #expect(Self.markedSolutionCount(generated) == 1, "spine of \(entry.level.id)")
            }
            if index % 20 >= 3 { #expect(entries[index - 1].moveCount <= entry.moveCount, "generated order") }
            let witness: GardenWitness = GardenWitness(
                target: entry.target, moves: entry.turns, changedVariables: 0, solutionCount: entry.solutionCount,
                work: entry.work, contrast: entry.contrast, certificate: nil, contradictsFlag: false)
            #expect(SpectrumGardenReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
            #expect(Compiler.isTaught(Compiler.ideas(entry.level, witness: witness, repaired: false),
                                      band: entry.band))
            keys.insert(Compiler.geometryKey(entry.level, target: entry.target))
        }
        #expect(keys.count == 100)
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    /// The hues of the turnable lamps of `level` in `setting`, in lamp order.
    static func turnableHues(_ level: Level, _ setting: GardenSetting) -> [Int] {
        var result: [Int] = []
        for index in 0..<level.lamps.count where !level.pinned.contains(level.lamps[index]) {
            result.append(setting.hues[index])
        }
        return result
    }

    @Test func authoredFailureAndTheCrossBandDuplicate() throws {
        var failing: [GardenRecipe] = Self.smallAuthored
        failing[2] = Self.cx3
        let first: Manifest = try Self.smallManifest(authored: failing)
        #expect(throws: GardenCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }
        #expect(throws: GardenCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }
        // A quarter-turned copy of band 1's first authored recipe opens band 4: the same garden twice.
        let source: GardenRecipe = Self.smallAuthored[2]
        let copy: GardenRecipe = try Self.mappedRecipe(source, .quarterTurn, idea: .crowd, note: "Its image.")
        #expect(copy.lamps == [2, 6] && copy.flowers == [3, 5, 7] && copy.pattern == [3, 5])
        let copyLevel: Level = try Compiler.level(from: copy, id: "sg-key", budget: 60)
        let sourceLevel: Level = try Compiler.level(from: source, id: "sg-key", budget: 60)
        #expect(copyLevel.fingerprint != sourceLevel.fingerprint)
        #expect(Compiler.geometryKey(copyLevel, target: copy.target) ==
                Compiler.geometryKey(sourceLevel, target: source.target), "the image is the same garden")
        var authored: [GardenRecipe] = Self.smallAuthored
        authored[8] = copy
        let manifest: Manifest = try Self.smallManifest(authored: authored)
        #expect(throws: GardenCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }
}
