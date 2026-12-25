// StandingWaveGardenCompilerTests — feature R03-G10-03 T-R03G1003-009, 016 and 024 (agent C) (FR-R03G1003-001, 003 …
// 009, 012; SC-R03G1003-001 … 003, 005, 007; research D2 … D6). The compiler's exact level of a recipe and its
// refusals; generation from every standard band shape with every rule restated and checked independently, its
// determinism and its refusal of a shape outside the level ranges; the twin rule, the repair and the counterexamples
// of the spec (CE1 the identical-outcome twin, CE2 the repair rounds of the certified fixture's sockets, CE3 the
// rounding tie that keeps a mirror image from counting); every acceptance rejection; the geometry key and the exact
// mirror; the ideas and their introduction; and the compilation of a small five-band manifest (the catalog equals the
// concatenation of its bands, ids, budgets, worlds, variety) with its authored and cross-band refusals.
//
// Every fixed level's settings, solution count, witness moves, changed variables, contrast and ideas below were
// derived with an independent Python model of the rules (lead scripts, 2026-12-24) and are restated here; the tests
// recompute them from the field (brute force over every setting with `physicalJudge`), never from the compiler.
// Seeds derive from one fixed constant (`SeedDerivation`); no clock, no system random source. Loops, not nested
// literals, build the expectations.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

@Suite struct StandingWaveGardenCompilerTests {
    typealias Compiler = StandingWaveGardenCompiler
    typealias Level = StandingWaveGardenLevel
    typealias Field = StandingWaveGardenField
    typealias Move = StandingWaveGardenPuzzle.Move
    typealias Manifest = GardenCurriculumManifest
    typealias F = GardenFixtures

    /// The seed every draw of this suite derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x5357_4741_5244_4E43, label: "compiler-tests")

    // MARK: Fixtures

    /// One fixed recipe with what the model derived for it (budget 60, moves 1 … 60).
    struct Fixture {
        let name: String
        let recipe: GardenRecipe
        let settings: Int
        let moves: [Move]
        let changed: Int
        let contrast: GardenContrast
        let ideas: Set<GardenIdea>
    }

    /// `times` moves of `dial` by `direction`.
    static func steps(_ dial: GardenDial, _ direction: Int, _ times: Int = 1) -> [Move] {
        var result: [Move] = []
        for _ in 0..<times { result.append(Move(dial: dial, direction: direction)) }
        return result
    }

    /// A recipe of the given parts, slack 3.
    static func recipe(_ width: Int, _ walls: [Level.Wall], _ beds: [Level.Bed], _ seeds: [Level.Seed],
                       _ thorns: [Level.Thorn] = [], target walls2: [Int], _ modes: [Int], slack: Int = 3,
                       idea: GardenIdea? = nil, note: String? = nil) -> GardenRecipe {
        GardenRecipe(width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns,
                     target: GardenSetting(walls: walls2, modes: modes), slack: slack, idea: idea, note: note)
    }

    /// A contrast: `dial` by `direction` earns `reason`.
    static func contrast(_ dial: GardenDial, _ direction: Int, _ reason: GardenJudgement) -> GardenContrast {
        GardenContrast(move: Move(dial: dial, direction: direction), reason: reason)
    }

    static let b1Wall: Fixture = Fixture(
        name: "b1Wall",
        recipe: recipe(19, [F.wall(8, [5, 6, 7, 8])], [F.bed(4, [4], 4), F.bed(1, [1], 3)], [F.seed(4, 54, 57)],
                       target: [6], [4, 1]),
        settings: 4, moves: steps(.wall(index: 0), -1, 2), changed: 1,
        contrast: contrast(.wall(index: 0), 1, .seedOutsideSocket(seed: 0, height: 52)), ideas: [.wallDial])

    static let b1Mode: Fixture = Fixture(
        name: "b1Mode",
        recipe: recipe(22, [F.wall(10, [10])], [F.bed(1, [1, 2, 6], 1), F.bed(2, [2], 1)], [F.seed(1, 12, 16)],
                       target: [10], [6, 2]),
        settings: 3, moves: steps(.mode(bed: 0), -1), changed: 1,
        contrast: contrast(.mode(bed: 0), 1, .seedOutsideSocket(seed: 0, height: 4)), ideas: [.modeDial])

    static let b2Trough: Fixture = Fixture(
        name: "b2Trough",
        recipe: recipe(22, [F.wall(8, [5, 6, 7, 8])], [F.bed(2, [2, 4], 2), F.bed(1, [1], 2)],
                       [F.seed(3, -24, -19), F.seed(4, -31, -27)], target: [5], [2, 1]),
        settings: 8, moves: steps(.wall(index: 0), -1, 3), changed: 1,
        contrast: contrast(.mode(bed: 0), 1, .seedOutsideSocket(seed: 0, height: 30)),
        ideas: [.modeDial, .trough, .wallDial])

    static let b2Thorn: Fixture = Fixture(
        name: "b2Thorn",
        recipe: recipe(32, [F.wall(15, [14, 15, 16, 17])], [F.bed(1, [1, 2, 4, 6], 4), F.bed(5, [5], 3)],
                       [F.seed(13, -60, -49), F.seed(30, 45, 51)], [F.thorn(0, -64, -60)], target: [14], [4, 5]),
        settings: 16, moves: steps(.mode(bed: 0), 1, 2) + steps(.wall(index: 0), -1), changed: 2,
        contrast: contrast(.mode(bed: 0), 1, .thornSnagged(thorn: 0, low: -60, high: 0)),
        ideas: [.modeDial, .thorn, .trough, .wallDial])

    static let b3Rest: Fixture = Fixture(
        name: "b3Rest",
        recipe: recipe(38, [F.wall(13, [13]), F.wall(26, [20, 21, 22, 23, 24, 25, 26])],
                       [F.bed(3, [3], 1), F.bed(1, [1], 3), F.bed(5, [2, 4, 5, 6], 2)],
                       [F.seed(9, 0, 8), F.seed(16, 38, 43), F.seed(27, -29, -25), F.seed(33, -31, -26)],
                       target: [13, 23], [3, 1, 5]),
        settings: 28, moves: steps(.wall(index: 1), -1, 3), changed: 1,
        contrast: contrast(.wall(index: 1), 1, .seedOutsideSocket(seed: 2, height: -8)),
        ideas: [.modeDial, .restingSeed, .trough, .wallDial])

    static let b3TwoWalls: Fixture = Fixture(
        name: "b3TwoWalls",
        recipe: recipe(45, [F.wall(14, [13, 14, 15, 16, 17, 18]), F.wall(31, [31, 32, 33, 34, 35, 36, 37])],
                       [F.bed(5, [5], 3), F.bed(4, [4], 4), F.bed(4, [3, 4, 6], 1)],
                       [F.seed(25, 49, 55), F.seed(38, -18, -14), F.seed(44, -17, -12)], [F.thorn(0, 57, 61)],
                       target: [13, 34], [5, 4, 4]),
        settings: 126, moves: steps(.wall(index: 0), -1) + steps(.wall(index: 1), 1, 3), changed: 2,
        contrast: contrast(.wall(index: 0), 1, .seedOutsideSocket(seed: 0, height: 40)),
        ideas: [.modeDial, .thorn, .trough, .twoWalls, .wallDial])

    static let b4BedChange: Fixture = Fixture(
        name: "b4BedChange",
        recipe: recipe(41, [F.wall(22, [21, 22, 23, 24, 25]), F.wall(33, [29, 30, 31, 32, 33])],
                       [F.bed(3, [3], 1), F.bed(6, [6], 2), F.bed(1, [1, 4, 6], 3)],
                       [F.seed(15, -13, -5), F.seed(16, -6, -3), F.seed(32, 21, 28), F.seed(33, 36, 40),
                        F.seed(36, 43, 53)],
                       target: [25, 30], [3, 6, 1]),
        settings: 75, moves: steps(.wall(index: 0), 1, 3) + steps(.wall(index: 1), -1, 3), changed: 2,
        contrast: contrast(.wall(index: 0), -1, .seedOutsideSocket(seed: 1, height: 0)),
        ideas: [.bedChange, .modeDial, .trough, .twoWalls, .wallDial])

    static let b4TwoModes: Fixture = Fixture(
        name: "b4TwoModes",
        recipe: recipe(36, [F.wall(7, [7]), F.wall(20, [17, 18, 19, 20]), F.wall(29, [29])],
                       [F.bed(2, [1, 2, 3, 4, 6], 1), F.bed(5, [5], 4), F.bed(6, [1, 4, 6], 3), F.bed(3, [3], 2)],
                       [F.seed(4, 14, 16), F.seed(8, 61, 64), F.seed(15, -1, 1), F.seed(19, 21, 25),
                        F.seed(24, 42, 49), F.seed(28, 10, 17)],
                       target: [7, 17, 29], [1, 5, 1, 3]),
        settings: 60,
        moves: steps(.mode(bed: 0), -1) + steps(.wall(index: 1), -1, 3) + steps(.mode(bed: 2), 1), changed: 3,
        contrast: contrast(.mode(bed: 0), 1, .seedOutsideSocket(seed: 0, height: -6)),
        ideas: [.bedChange, .modeDial, .restingSeed, .twoModes, .wallDial])

    static let b5Four: Fixture = Fixture(
        name: "b5Four",
        recipe: recipe(75, [F.wall(25, [25]), F.wall(32, [32, 33, 34, 35, 36, 37, 38, 39]), F.wall(49, [49]),
                            F.wall(65, [65])],
                       [F.bed(1, [1, 2, 4, 5, 6], 4), F.bed(3, [3], 3), F.bed(6, [1, 3, 4, 6], 1), F.bed(6, [6], 1),
                        F.bed(5, [5], 4)],
                       [F.seed(5, 35, 43), F.seed(20, -42, -39), F.seed(36, -3, 3), F.seed(38, 12, 20),
                        F.seed(43, 6, 13), F.seed(50, 12, 17), F.seed(57, -1, 5), F.seed(72, -64, -60)],
                       target: [25, 36, 49, 65], [4, 3, 4, 6, 5]),
        settings: 160,
        moves: steps(.mode(bed: 0), 1, 2) + steps(.wall(index: 1), 1, 4) + steps(.mode(bed: 2), -1), changed: 3,
        contrast: contrast(.mode(bed: 0), 1, .seedOutsideSocket(seed: 0, height: 0)),
        ideas: [.bedChange, .fourWalls, .modeDial, .restingSeed, .trough, .twoModes, .wallDial])

    static let b5Second: Fixture = Fixture(
        name: "b5Second",
        recipe: recipe(87, [F.wall(25, [20, 21, 22, 23, 24, 25]), F.wall(36, [36]), F.wall(48, [48]),
                            F.wall(58, [53, 54, 55, 56, 57, 58, 59])],
                       [F.bed(3, [3], 1), F.bed(3, [3], 3), F.bed(3, [1, 2, 3, 6], 1), F.bed(3, [3], 3),
                        F.bed(6, [6], 1)],
                       [F.seed(9, -9, -5), F.seed(37, 4, 13), F.seed(45, -21, -11), F.seed(65, -11, -4),
                        F.seed(81, 3, 10)],
                       [F.thorn(0, -12, -7), F.thorn(3, -11, -11)], target: [24, 36, 48, 55], [3, 3, 2, 3, 6]),
        settings: 168,
        moves: steps(.wall(index: 0), -1) + steps(.mode(bed: 2), -1) + steps(.wall(index: 3), -1, 3), changed: 3,
        contrast: contrast(.wall(index: 0), 1, .seedOutsideSocket(seed: 0, height: -4)),
        ideas: [.fourWalls, .modeDial, .thorn, .trough, .twoWalls, .wallDial])

    /// All odd modes, tie-free: its exact mirror keeps sockets and thorn bands.
    static let odd: Fixture = Fixture(
        name: "odd",
        recipe: recipe(36, [F.wall(17, [17, 18, 19])], [F.bed(1, [1, 3], 4), F.bed(1, [1], 3)],
                       [F.seed(5, 36, 42), F.seed(30, 40, 44)], [F.thorn(1, 50, 55), F.thorn(0, 55, 60)],
                       target: [19], [3, 1]),
        settings: 6, moves: steps(.mode(bed: 0), 1) + steps(.wall(index: 0), 1, 2), changed: 2,
        contrast: contrast(.mode(bed: 0), 1, .seedOutsideSocket(seed: 0, height: 44)),
        ideas: [.modeDial, .thorn, .wallDial])

    /// All even modes: its exact mirror negates sockets and thorn bands.
    static let even: Fixture = Fixture(
        name: "even",
        recipe: recipe(40, [F.wall(18, [18, 19, 20, 21])], [F.bed(2, [2, 4], 3), F.bed(2, [2, 6], 2)],
                       [F.seed(6, 44, 46), F.seed(33, -2, 2)], [F.thorn(0, 50, 55), F.thorn(1, -30, -25)],
                       target: [19], [2, 6]),
        settings: 16, moves: steps(.wall(index: 0), 1) + steps(.mode(bed: 1), 1), changed: 2,
        contrast: contrast(.mode(bed: 0), 1, .seedOutsideSocket(seed: 0, height: -33)),
        ideas: [.modeDial, .restingSeed, .thorn, .twoModes, .wallDial])

    static let fixtures: [Fixture] = [b1Wall, b1Mode, b2Trough, b2Thorn, b3Rest, b3TwoWalls, b4BedChange, b4TwoModes,
                                      b5Four, b5Second, odd, even]

    /// The hand-made mirror of `odd`: wall 19 of 17 … 19, beds reversed, seeds 6 and 31, thorns on mirrored seeds.
    static let oddMirror: GardenRecipe = recipe(
        36, [F.wall(19, [17, 18, 19])], [F.bed(1, [1], 3), F.bed(1, [1, 3], 4)],
        [F.seed(6, 40, 44), F.seed(31, 36, 42)],
        [F.thorn(0, 50, 55), F.thorn(1, 55, 60)], target: [17], [1, 3])

    /// The hand-made mirror of `even`: wall 22 of 19 … 22, beds reversed, seeds mirrored with negated sockets.
    static let evenMirror: GardenRecipe = recipe(
        40, [F.wall(22, [19, 20, 21, 22])], [F.bed(2, [2, 6], 2), F.bed(2, [2, 4], 3)],
        [F.seed(7, -2, 2), F.seed(34, -46, -44)], [F.thorn(1, -55, -50), F.thorn(0, 25, 30)], target: [21], [6, 2])

    /// CE1a: every one of 5 settings gives heights 8, 8 (bed modes fixed); the start 18 already solves.
    static let ce1a: GardenRecipe = recipe(40, [F.wall(18, [18, 19, 20, 21, 22])], [F.bed(1, [1], 4), F.bed(1, [1], 4)],
                                           [F.seed(1, 8, 8), F.seed(39, 8, 8)], target: [20], [1, 1])

    /// CE1b: modes 1 and 5 of bed 0 give the same heights at wall 6: two solving settings, inseparable.
    static let ce1b: GardenRecipe = recipe(12, [F.wall(5, [5, 6, 7])], [F.bed(3, [1, 3, 5], 4), F.bed(2, [2], 2)],
                                           [F.seed(1, 32, 32), F.seed(9, 0, 0)], target: [6], [1, 2])

    /// CE3: one wall at the rounding tie of a 16-cell bed; its naive mirror solves nowhere.
    static let ce3: GardenRecipe = recipe(34, [F.wall(16, [16, 17, 18])], [F.bed(1, [1, 3], 4), F.bed(1, [1], 4)],
                                          [F.seed(1, 16, 16)], target: [16], [1, 1])

    /// 342 solving settings that need 17 repair rounds (more than the 16 allowed).
    static let slowRepair: GardenRecipe = recipe(
        59, [F.wall(22, [18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28]), F.wall(33, [33])],
        [F.bed(3, [1, 2, 3, 4, 5, 6], 2), F.bed(5, [1, 2, 3, 4, 5, 6], 3), F.bed(6, [6], 4)],
        [F.seed(14, -35, 64), F.seed(25, -30, 64), F.seed(42, -40, 62)], target: [24, 33], [5, 2, 6])

    /// 139,968 settings of which 93,312 solve: more than a certificate holds.
    static let uncertifiable: GardenRecipe = {
        var beds: [Level.Bed] = [F.bed(1, [1], 4)]
        for _ in 0..<4 { beds.append(F.bed(1, [1, 2, 3, 4, 5, 6], 1)) }
        return recipe(96, [F.wall(10, [10, 11, 12]), F.wall(20, [20, 21, 22, 23, 24, 25]),
                           F.wall(40, [40, 41, 42, 43, 44, 45]), F.wall(70, [70])],
                      beds, [F.seed(10, 1, 64)], target: [11, 20, 40, 70], [1, 1, 1, 1, 1])
    }()

    // MARK: Helpers

    /// The "swg-key" level of `recipe` at budget 60.
    static func build(_ recipe: GardenRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: Compiler.keyID, budget: Compiler.solveBudget)
    }

    /// Every setting of `level` that the physical judgement solves, by brute force.
    static func bruteSolutions(_ level: Level) -> [GardenSetting] {
        var result: [GardenSetting] = []
        for setting in Compiler.settings(level) where Field.physicalJudge(level, setting) == .solved {
            result.append(setting)
        }
        return result
    }

    /// The rejection key of `result`, or "accepted".
    static func outcome(_ result: Result<GardenWitness, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The rejection key of a repair, or "settled".
    static func outcome(_ result: Result<GardenRecipe, CurriculumRejection>) -> String {
        switch result {
        case .success: "settled"
        case .failure(let rejection): rejection.reason
        }
    }

    /// Whether `seed`'s sweep from 0 to `height` meets the band `lo` … `hi`.
    static func sweeps(_ height: Int, _ lo: Int, _ hi: Int) -> Bool {
        max(lo, min(0, height)) <= min(hi, max(0, height))
    }

    /// The repair loop by hand: rounds until the brute-force solutions are one (at most `limit` rounds).
    static func handRepair(_ start: GardenRecipe, limit: Int) throws -> (recipe: GardenRecipe, rounds: Int) {
        var current: GardenRecipe = start
        var rounds: Int = 0
        while rounds < limit {
            let level: Level = try build(current)
            let solutions: [GardenSetting] = bruteSolutions(level)
            if solutions.count <= 1 { break }
            var vectors: [[Int]] = []
            for setting in solutions {
                vectors.append(try #require(Compiler.domainVector(level, setting)))
            }
            let goal: [Int] = try #require(Compiler.domainVector(level, current.target))
            let rival: [Int] = try #require(CurriculumDraw.competitor(goal: goal, solutions: vectors))
            current = try #require(Compiler.repair(current, vector: rival))
            rounds += 1
        }
        return (recipe: current, rounds: rounds)
    }

    /// A one-wall shape (defaults: the small manifest's band 1 shape).
    static func shape(name: String = "small", walls: ClosedRange<Int> = 1...1, widths: ClosedRange<Int> = 12...15,
                      dials: ClosedRange<Int> = 1...1, wallDials: Int = 1, modeDials: Int = 1,
                      wallList: ClosedRange<Int> = 2...3, modeList: ClosedRange<Int> = 2...3, maxAmplitude: Int = 4,
                      seeds: ClosedRange<Int> = 1...2, thorns: ClosedRange<Int> = 0...0,
                      halfWidth: ClosedRange<Int> = 0...2, ideas: Set<GardenIdea> = [.wallDial, .modeDial],
                      moves: ClosedRange<Int> = 1...3, slack: Int = 3, attempts: Int = 200) -> GardenBandShape {
        GardenBandShape(name: name, walls: walls, widths: widths, dials: dials, wallDials: wallDials,
                        modeDials: modeDials, wallList: wallList, modeList: modeList, maxAmplitude: maxAmplitude,
                        seeds: seeds, thorns: thorns, halfWidth: halfWidth, ideas: ideas, moves: moves, slack: slack,
                        attempts: attempts)
    }

    /// The five shapes of the small manifest: one wall, widths 12 + 5b … 15 + 5b (distinct per band), cumulative
    /// ideas without `practice`, one dial in band 1, then up to two and up to one thorn.
    static var smallShapes: [GardenBandShape] {
        let added: [[GardenIdea]] = [[.wallDial, .modeDial], [.thorn, .trough], [.restingSeed, .twoWalls],
                                     [.bedChange, .twoModes], [.fourWalls]]
        var ideas: Set<GardenIdea> = []
        var result: [GardenBandShape] = []
        for band in 0..<added.count {
            for idea in added[band] { ideas.insert(idea) }
            let low: Int = 12 + 5 * band
            result.append(shape(name: "small-\(band + 1)", widths: low...(low + 3),
                                dials: band == 0 ? 1...1 : 1...2, thorns: band == 0 ? 0...0 : 0...1, ideas: ideas))
        }
        return result
    }

    /// The ten authored recipes of the small manifest: the band fixtures with their tags and notes.
    static var smallAuthored: [GardenRecipe] {
        let tagged: [Fixture] = [b1Wall, b1Mode, b2Trough, b2Thorn, b3Rest, b3TwoWalls, b4BedChange, b4TwoModes,
                                 b5Four, b5Second]
        let tags: [GardenIdea] = [.wallDial, .modeDial, .trough, .thorn, .restingSeed, .twoWalls, .bedChange,
                                  .twoModes, .fourWalls, .practice]
        var result: [GardenRecipe] = []
        for index in 0..<tagged.count {
            result.append(tagged[index].recipe.tagged(tags[index], note: "Fixture \(tagged[index].name)."))
        }
        return result
    }

    /// The small manifest with `authored` (default: the ten fixtures) and `shapes`.
    static func smallManifest(authored: [GardenRecipe]? = nil,
                              shapes: [GardenBandShape]? = nil) throws -> GardenCurriculumManifest {
        try GardenCurriculumManifest(id: "swg-small-test", seed: seed, shapes: shapes ?? smallShapes,
                                     authored: authored ?? smallAuthored)
    }

    // MARK: Level of a recipe (T-R03G1003-009)

    @Test(arguments: 0..<12) func levelOfAFixtureIsExact(index: Int) throws {
        let fixture: Fixture = Self.fixtures[index]
        let recipe: GardenRecipe = fixture.recipe
        let level: Level = try Compiler.level(from: recipe, id: "swg-007", budget: 9)
        #expect(level.id == "swg-007" && level.budget == 9, "\(fixture.name)")
        #expect(level.width == recipe.width && level.walls == recipe.walls && level.beds == recipe.beds)
        #expect(level.seeds == recipe.seeds && level.thorns == recipe.thorns, "\(fixture.name)")
        #expect(level.startSetting == recipe.start, "\(fixture.name)")
        #expect(level.settingCount == fixture.settings, "\(fixture.name)")
        #expect(!level.certifiedImpossible, "\(fixture.name)")
        let other: GardenRecipe = recipe.retargeted(GardenSetting(walls: [], modes: []))
        #expect(try Compiler.level(from: other, id: "swg-007", budget: 9) == level, "target not read")
    }

    @Test func levelRefusalsPassThrough() {
        let recipe: GardenRecipe = Self.b1Wall.recipe
        let cases: [(id: String, budget: Int, seeds: [Level.Seed], code: String)] = [
            ("Bad Id", 9, recipe.seeds, "r3-g10.id"),
            ("swg-001", 61, recipe.seeds, "r3-g10.budget"),
            ("swg-001", 9, [F.seed(4, 57, 54)], "r3-g10.window"),
        ]
        for item in cases {
            let changed: GardenRecipe = recipe.replacingSeeds(item.seeds)
            do throws(StandingWaveGardenError) {
                _ = try Compiler.level(from: changed, id: item.id, budget: item.budget)
                Issue.record("\(item.code) not refused")
            } catch {
                #expect(error.reasonCode == item.code)
            }
        }
    }

    // MARK: Generation (T-R03G1003-010, 016)

    @Test(arguments: 0..<5) func generationFromAStandardBand(band: Int) throws {
        let shape: GardenBandShape = Manifest.standard.shapes[band]
        let drawLimit: Int = 400
        var recipes: [GardenRecipe] = []
        var draws: Int = 0
        while recipes.count < 20 && draws < drawLimit {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(band * drawLimit + draws))
            draws += 1
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            guard let recipe = Compiler.generate(shape, random: &random) else { continue }
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            #expect(Compiler.generate(shape, random: &again) == recipe, "band \(band) draw \(draws)")
            #expect(again == random, "band \(band) draw \(draws): generator state")
            try Self.confirmShape(recipe, shape: shape, band: band)
            recipes.append(recipe)
        }
        #expect(recipes.count == 20, "band \(band): \(recipes.count) recipes in \(draws) draws")
        print("PROBE compiler-generation band \(band + 1) recipes \(recipes.count) draws \(draws)")
    }

    /// Restates every generation rule of the file header for one recipe of `shape`.
    static func confirmShape(_ recipe: GardenRecipe, shape: GardenBandShape, band: Int) throws {
        let level: Level = try build(recipe)
        let target: GardenSetting = recipe.target
        #expect(shape.walls.contains(level.walls.count) && shape.widths.contains(level.width))
        #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil)
        var wallDials: Int = 0
        for index in 0..<level.walls.count {
            let allowed: [Int] = level.walls[index].allowedPositions
            #expect(allowed.contains(target.walls[index]))
            guard allowed.count > 1 else { continue }
            wallDials += 1
            #expect(shape.wallList.contains(allowed.count))
            for offset in 1..<allowed.count { #expect(allowed[offset] == allowed[offset - 1] + 1, "contiguous") }
        }
        var modeDials: Int = 0
        var bounds: [Int] = [0]
        bounds.append(contentsOf: target.walls)
        bounds.append(level.width)
        for index in 0..<level.beds.count {
            let bed: Level.Bed = level.beds[index]
            #expect(bounds[index + 1] - bounds[index] >= Compiler.minimumBed, "bed \(index) length")
            #expect(bed.amplitude <= shape.maxAmplitude && bed.allowedModes.contains(target.modes[index]))
            guard bed.allowedModes.count > 1 else { continue }
            modeDials += 1
            #expect(shape.modeList.contains(bed.allowedModes.count))
            var inside: Bool = false
            for seed in level.seeds where bounds[index] < seed.position && seed.position < bounds[index + 1] {
                inside = true
            }
            #expect(inside, "a seed inside the turning bed \(index)")
        }
        #expect(wallDials <= shape.wallDials && modeDials <= shape.modeDials)
        #expect(shape.dials.contains(wallDials + modeDials))
        #expect(level.seeds.count <= Level.seedRange.upperBound && level.settingCount <= Compiler.enumerationLimit)
        #expect(StandingWaveGardenPuzzle(level: level).isBoard(target) && Field.judge(level, target) == .solved)
        #expect(Compiler.twin(level, target: target) == nil, "identical-outcome twin")
        let heights: [Int] = Compiler.heights(level, target)
        var thornSeeds: Set<Int> = []
        for thorn in level.thorns { thornSeeds.insert(thorn.seed) }
        for index in 0..<level.seeds.count where !thornSeeds.contains(index) {
            let seed: Level.Seed = level.seeds[index]
            #expect(seed.lo >= heights[index] - shape.halfWidth.upperBound, "socket \(index) below")
            #expect(seed.hi <= heights[index] + shape.halfWidth.upperBound, "socket \(index) above")
        }
        try confirmThorns(level, target: target)
        let start: GardenSetting = recipe.start
        #expect(start != target && Field.judge(level, start) != .solved)
        let distance: Int = try #require(Field.dialSteps(level, from: start, to: target))
        #expect(shape.moves.contains(distance), "start \(distance) dial steps from the target")
        #expect(Compiler.isTaught(Compiler.ideas(level), band: band))
        if band == 0 {
            #expect(Compiler.ideas(level).isDisjoint(with: [.thorn, .trough, .bedChange, .restingSeed]))
        }
    }

    /// Every thorn lies beyond its seed's target rise and snags a setting whose seeds all sit in their sockets;
    /// thorns are sorted by (seed, lo, hi).
    static func confirmThorns(_ level: Level, target: GardenSetting) throws {
        let heights: [Int] = Compiler.heights(level, target)
        let table: [Compiler.HeightRow] = Compiler.heightTable(level)
        for index in 0..<level.thorns.count {
            let thorn: Level.Thorn = level.thorns[index]
            if index > 0 { #expect(Compiler.thornOrder(level.thorns[index - 1], thorn), "sorted thorns") }
            #expect(!sweeps(heights[thorn.seed], thorn.lo, thorn.hi), "thorn \(index) snags the target")
            var refutes: Bool = false
            for row in table where !refutes {
                var seated: Bool = true
                for seed in 0..<level.seeds.count
                where row.heights[seed] < level.seeds[seed].lo || row.heights[seed] > level.seeds[seed].hi {
                    seated = false
                }
                if seated && sweeps(row.heights[thorn.seed], thorn.lo, thorn.hi) { refutes = true }
            }
            #expect(refutes, "thorn \(index) refutes no setting the sockets accept")
        }
    }

    @Test func shapesOutsideTheRangesGiveNilBeforeAnyDraw() {
        let bad: [GardenBandShape] = [
            Self.shape(walls: 0...1), Self.shape(widths: 4...12), Self.shape(dials: 0...1), Self.shape(dials: 1...10),
            Self.shape(wallDials: 2), Self.shape(modeDials: 3), Self.shape(wallList: 1...3),
            Self.shape(modeList: 2...7),
            Self.shape(maxAmplitude: 5), Self.shape(seeds: 0...2), Self.shape(thorns: 0...13),
            Self.shape(halfWidth: 0...17), Self.shape(moves: 0...3), Self.shape(moves: 1...33),
        ]
        for index in 0..<bad.count {
            var random: SeededRandom = SeededRandom(seed: Self.seed)
            let before: SeededRandom = random
            #expect(Compiler.generate(bad[index], random: &random) == nil, "shape \(index)")
            #expect(random == before, "shape \(index) drew")
        }
    }

    @Test func unreachableMovesGiveOneRejectionPerAttempt() throws {
        let far: GardenBandShape = Self.shape(moves: 25...30, attempts: 5)
        for attempt in 0..<5 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(attempt)))
            let result = Compiler.candidate(far, band: 0, random: &random, seen: [])
            guard case .failure(let rejection) = result else {
                Issue.record("attempt \(attempt) accepted")
                continue
            }
            #expect(rejection.reason == "noCandidate")
        }
        var shapes: [GardenBandShape] = Self.smallShapes
        shapes[0] = Self.shape(moves: 25...30, attempts: 5)
        let manifest: GardenCurriculumManifest = try Self.smallManifest(shapes: shapes)
        #expect(throws: GardenCurriculumError.exhausted(band: 0, level: 2, rejections: ["noCandidate": 5])) {
            _ = try Compiler.compileBand(manifest, band: 0)
        }
    }

    // MARK: Twins, repair and the counterexamples (T-R03G1003-009, 016)

    @Test func ce1IdenticalOutcomeTwins() throws {
        let trivial: Level = try Self.build(Self.ce1a)
        #expect(Self.bruteSolutions(trivial).count == 5)
        let twin: GardenSetting? = Compiler.twin(trivial, target: Self.ce1a.target)
        #expect(twin == GardenSetting(walls: [18], modes: [1, 1]))
        #expect(Compiler.repair(Self.ce1a, competitor: GardenSetting(walls: [18], modes: [1, 1])) == nil)
        let outcome: String = Self.outcome(Compiler.accept(trivial, target: Self.ce1a.target, moves: 1...60, slack: 3))
        #expect(outcome == "trivial")

        let pair: Level = try Self.build(Self.ce1b)
        #expect(pair.settingCount == 9)
        let expected: [GardenSetting] = [GardenSetting(walls: [6], modes: [1, 2]),
                                         GardenSetting(walls: [6], modes: [5, 2])]
        #expect(Self.bruteSolutions(pair) == expected)
        #expect(Compiler.twin(pair, target: Self.ce1b.target) == expected[1])
        #expect(Compiler.repair(Self.ce1b, competitor: expected[1]) == nil, "no socket separates a twin")
        #expect(Self.outcome(Compiler.repaired(Self.ce1b)) == "ambiguous")
        #expect(Self.outcome(Compiler.accept(pair, target: Self.ce1b.target, moves: 1...60, slack: 3)) == "ambiguous")
        #expect(Compiler.ideas(pair) == [.modeDial, .restingSeed, .wallDial])
    }

    @Test func ce2RepairRoundsOfTheCertifiedFixture() throws {
        let heights: [Int] = [42, 22, 30, 52]
        var counts: [Int] = []
        for width in 0...17 {
            var seeds: [Level.Seed] = []
            for index in 0..<4 {
                seeds.append(F.seed(F.smallSeeds[index].position, max(-64, heights[index] - width),
                                    min(64, heights[index] + width)))
            }
            let recipe: GardenRecipe = Self.recipe(24, F.smallWalls, F.smallBeds, seeds, target: [9, 17], [3, 1, 2])
            counts.append(Self.bruteSolutions(try Self.build(recipe)).count)
            let manual: (recipe: GardenRecipe, rounds: Int) = try Self.handRepair(recipe, limit: 16)
            guard case .success(let fixed) = Compiler.repaired(recipe) else {
                Issue.record("half width \(width) not repaired")
                continue
            }
            #expect(fixed == manual.recipe, "half width \(width)")
            #expect(fixed.target == F.fxSolution)
            #expect(Self.bruteSolutions(try Self.build(fixed)) == [F.fxSolution], "half width \(width)")
            let rounds: [Int: Int] = [4: 1, 6: 3, 8: 6, 16: 7]
            if let wanted = rounds[width] { #expect(manual.rounds == wanted, "half width \(width)") }
        }
        var expected: [Int] = []
        let runs: [(count: Int, times: Int)] = [(1, 4), (4, 2), (7, 2), (30, 1), (36, 1), (64, 2), (108, 6)]
        for run in runs { expected.append(contentsOf: Array(repeating: run.count, count: run.times)) }
        #expect(counts == expected)
        let sockets: [Int: [(Int, Int)]] = [4: [(40, 46), (18, 26), (26, 34), (48, 56)],
                                             6: [(40, 44), (16, 27), (24, 36), (46, 58)],
                                             8: [(40, 44), (14, 25), (22, 38), (44, 59)],
                                             16: [(40, 44), (6, 25), (14, 46), (36, 59)]]
        for (width, wanted) in sockets {
            var seeds: [Level.Seed] = []
            for index in 0..<4 {
                seeds.append(F.seed(F.smallSeeds[index].position, max(-64, heights[index] - width),
                                    min(64, heights[index] + width)))
            }
            let recipe: GardenRecipe = Self.recipe(24, F.smallWalls, F.smallBeds, seeds, target: [9, 17], [3, 1, 2])
            guard case .success(let fixed) = Compiler.repaired(recipe) else { continue }
            for index in 0..<4 {
                #expect(fixed.seeds[index].lo == wanted[index].0 && fixed.seeds[index].hi == wanted[index].1,
                        "half width \(width) seed \(index)")
            }
        }
    }

    @Test func slowRepairEndsAmbiguousAfterSixteenRounds() throws {
        #expect(Self.bruteSolutions(try Self.build(Self.slowRepair)).count == 342)
        let sixteen: (recipe: GardenRecipe, rounds: Int) = try Self.handRepair(Self.slowRepair, limit: 16)
        #expect(sixteen.rounds == 16)
        #expect(Self.bruteSolutions(try Self.build(sixteen.recipe)).count == 2)
        let seventeen: (recipe: GardenRecipe, rounds: Int) = try Self.handRepair(Self.slowRepair, limit: 17)
        #expect(seventeen.rounds == 17)
        #expect(Self.bruteSolutions(try Self.build(seventeen.recipe)) == [Self.slowRepair.target])
        let sockets: [(Int, Int)] = [(5, 19), (19, 32), (-40, 62)]
        for index in 0..<3 {
            #expect(seventeen.recipe.seeds[index].lo == sockets[index].0)
            #expect(seventeen.recipe.seeds[index].hi == sockets[index].1)
        }
        #expect(Self.outcome(Compiler.repaired(Self.slowRepair)) == "ambiguous")
    }

    @Test func tooManySolutionsAreUncertified() throws {
        let level: Level = try Self.build(Self.uncertifiable)
        #expect(level.settingCount == 139_968)
        let result = Compiler.accept(level, target: Self.uncertifiable.target, moves: 1...60, slack: 3)
        #expect(Self.outcome(result) == "uncertified")
        #expect(Self.outcome(Compiler.repaired(Self.uncertifiable)) == "uncertified")
    }

    @Test func ce3RoundingTieKeepsTheMirrorOut() throws {
        let level: Level = try Self.build(Self.ce3)
        #expect(Self.bruteSolutions(level) == [GardenSetting(walls: [16], modes: [1, 1])])
        let naive: Level = try #require(Compiler.reflected(level, negate: false))
        #expect(Self.bruteSolutions(naive).isEmpty, "the naive mirror solves nowhere")
        #expect(Compiler.mirror(level) == nil)
        #expect(Compiler.geometryKey(level) != Compiler.geometryKey(naive))
        let outcome: String = Self.outcome(Compiler.accept(level, target: Self.ce3.target, moves: 1...60, slack: 3))
        #expect(outcome == "trivial")
    }

    // MARK: Acceptance (T-R03G1003-009)

    @Test(arguments: 0..<12) func fixtureIsAcceptedExactly(index: Int) throws {
        let fixture: Fixture = Self.fixtures[index]
        let level: Level = try Self.build(fixture.recipe)
        #expect(Self.bruteSolutions(level) == [fixture.recipe.target], "\(fixture.name)")
        let result = Compiler.accept(level, target: fixture.recipe.target, moves: 1...60, slack: fixture.recipe.slack)
        guard case .success(let witness) = result else {
            Issue.record("\(fixture.name) refused: \(result)")
            return
        }
        #expect(witness.target == fixture.recipe.target && witness.solutionCount == 1, "\(fixture.name)")
        #expect(witness.moves == fixture.moves, "\(fixture.name)")
        #expect(witness.moveCount == fixture.moves.count && witness.changedVariables == fixture.changed)
        #expect(witness.contrast == fixture.contrast, "\(fixture.name)")
        let certificate: ProductRefutation = try #require(witness.certificate)
        #expect(try StandingWaveGardenReplay.verifyCertificate(level, certificate) == 1, "\(fixture.name)")
        #expect(Compiler.ideas(level) == fixture.ideas, "\(fixture.name)")
        guard case .success(let settled) = Compiler.repaired(fixture.recipe) else {
            Issue.record("\(fixture.name) not settled")
            return
        }
        #expect(settled == fixture.recipe, "\(fixture.name) settled unchanged")
    }

    @Test func everyAcceptanceRejection() throws {
        let recipe: GardenRecipe = Self.b1Wall.recipe
        let level: Level = try Self.build(recipe)
        let target: GardenSetting = recipe.target
        let notBoard: GardenSetting = GardenSetting(walls: [9], modes: [4, 1])
        let unsolved: GardenSetting = GardenSetting(walls: [7], modes: [4, 1])
        #expect(Self.outcome(Compiler.accept(level, target: notBoard, moves: 1...60, slack: 3)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: unsolved, moves: 1...60, slack: 3)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 3...5, slack: 3)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: 59)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: 58)) == "accepted")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...60, slack: -1)) == "unverified")
        let refused = Compiler.accept(level, target: target, moves: 1...60, slack: 3, budget: 0)
        #expect(Self.outcome(refused) == "invalidLevel")
    }

    @Test func seededCandidatesAreKeyedAndRefusedWhenSeenOrUntaught() throws {
        let shape: GardenBandShape = Manifest.standard.shapes[2]
        var accepted: Int = 0
        var untaught: Int = 0
        for attempt in 0..<60 where accepted < 3 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(10_000 + attempt))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            guard case .success(let found) = Compiler.candidate(shape, band: 2, random: &random, seen: []) else {
                continue
            }
            accepted += 1
            let level: Level = try Self.build(found.value.recipe)
            #expect(found.key == Compiler.geometryKey(level) && found.fingerprint == level.fingerprint)
            #expect(found.order == found.value.witness.moveCount)
            for known in [found.key, found.fingerprint] {
                var again: SeededRandom = SeededRandom(seed: drawSeed)
                let repeated = Compiler.candidate(shape, band: 2, random: &again, seen: [known])
                guard case .failure(let rejection) = repeated else {
                    Issue.record("a seen candidate was accepted")
                    continue
                }
                #expect(rejection.reason == "duplicate")
            }
            if !Compiler.isTaught(Compiler.ideas(level), band: 0) {
                var early: SeededRandom = SeededRandom(seed: drawSeed)
                guard case .failure(let rejection) = Compiler.candidate(shape, band: 0, random: &early,
                                                                        seen: []) else {
                    Issue.record("an untaught candidate was accepted")
                    continue
                }
                #expect(rejection.reason == "untaught")
                untaught += 1
            }
        }
        #expect(accepted == 3)
        #expect(untaught >= 1)
    }

    // MARK: Geometry key and mirror (T-R03G1003-017)

    @Test func geometryKeyIgnoresIdBudgetAndThornOrder() throws {
        var keys: Set<String> = []
        for fixture in Self.fixtures {
            let level: Level = try Self.build(fixture.recipe)
            let key: String = Compiler.geometryKey(level)
            #expect(key.count == 64, "\(fixture.name)")
            let renamed: Level = try Compiler.level(from: fixture.recipe, id: "swg-042", budget: 11)
            #expect(Compiler.geometryKey(renamed) == key, "\(fixture.name)")
            if fixture.recipe.thorns.count > 1 {
                let reordered: GardenRecipe = fixture.recipe.replacingThorns(fixture.recipe.thorns.reversed())
                #expect(Compiler.geometryKey(try Self.build(reordered)) == key, "\(fixture.name)")
            }
            var seeds: [Level.Seed] = fixture.recipe.seeds
            let first: Level.Seed = seeds[0]
            seeds[0] = F.seed(first.position, first.lo - 1, first.hi)
            #expect(Compiler.geometryKey(try Self.build(fixture.recipe.replacingSeeds(seeds))) != key)
            keys.insert(key)
        }
        #expect(keys.count == Self.fixtures.count)
        let thorned: GardenRecipe = Self.b2Thorn.recipe
        let moved: GardenRecipe = thorned.replacingThorns([F.thorn(0, -64, -61)])
        #expect(Compiler.geometryKey(try Self.build(moved)) != Compiler.geometryKey(try Self.build(thorned)))
    }

    @Test func exactMirrorsShareTheKey() throws {
        let pairs: [(Fixture, GardenRecipe)] = [(Self.odd, Self.oddMirror), (Self.even, Self.evenMirror)]
        for (fixture, image) in pairs {
            let level: Level = try Self.build(fixture.recipe)
            let hand: Level = try Self.build(image)
            let mirrored: Level = try #require(Compiler.mirror(level), "\(fixture.name)")
            #expect(Compiler.keyGarden(mirrored).thorns == Compiler.keyGarden(hand).thorns)
            #expect(mirrored.width == hand.width && mirrored.walls == hand.walls && mirrored.beds == hand.beds)
            #expect(mirrored.seeds == hand.seeds, "\(fixture.name)")
            #expect(Compiler.geometryKey(hand) == Compiler.geometryKey(level), "\(fixture.name)")
            #expect(Self.bruteSolutions(hand) == [image.target], "\(fixture.name)")
            #expect(Self.outcome(Compiler.accept(hand, target: image.target, moves: 1...60, slack: 3)) == "accepted")
        }
        let mixed: Level = try Self.build(Self.b2Trough.recipe)
        #expect(Compiler.mirror(mixed) == nil, "modes of both parities")
    }

    // MARK: Ideas (T-R03G1003-017)

    @Test func ideasAreIntroducedBandByBand() {
        let bands: [[GardenIdea]] = [[.wallDial, .modeDial], [.thorn, .trough], [.restingSeed, .twoWalls],
                                     [.bedChange, .twoModes], [.fourWalls, .practice]]
        for band in 0..<bands.count {
            for idea in bands[band] {
                #expect(Compiler.introduction(of: idea) == band, "\(idea)")
                #expect(Compiler.isTaught([idea], band: band) && !Compiler.isTaught([idea], band: band - 1))
            }
        }
        #expect(Set(GardenIdea.allCases).count == 10)
        for fixture in Self.fixtures {
            #expect(!fixture.ideas.contains(.practice))
        }
        let spec: VarietySpec = Compiler.varietySpec
        #expect(spec.scope == "r03-g10" && spec.palettes.count == 5)
    }

    // MARK: Compilation (T-R03G1003-021, 024)

    @Test func smallManifestCompilesBandByBand() throws {
        let manifest: GardenCurriculumManifest = try Self.smallManifest()
        var entries: [GardenCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part = try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == 20, "band \(band)")
            entries.append(contentsOf: part.entries)
            for (key, count) in part.rejections { rejections[key, default: 0] += count }
        }
        let catalog: StandingWaveGardenCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries)
        #expect(catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        let palettes: Set<String> = Set(Compiler.varietySpec.palettes)
        var keys: Set<String> = []
        for index in 0..<entries.count {
            let entry: GardenCurriculumEntry = entries[index]
            #expect(entry.index == index && entry.band == index / 20)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "swg", index: index))
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
            #expect(entry.authored == (index % 20 < 2))
            #expect(entry.moveCount == entry.moves.count && entry.solutionCount == 1)
            #expect(entry.level.budget >= entry.moveCount && entry.level.budget <= 60)
            #expect(palettes.contains(entry.palette))
            #expect(Compiler.isTaught(Compiler.ideas(entry.level), band: entry.band))
            if entry.authored {
                #expect(entry.idea == Self.smallAuthored[entry.band * 2 + index % 20].idea)
                #expect(entry.level.budget == entry.moveCount + 3)
            } else {
                #expect(entry.idea == nil && entry.note == nil)
                #expect(manifest.shapes[entry.band].moves.contains(entry.moveCount))
                #expect(entry.level.budget == entry.moveCount + manifest.shapes[entry.band].slack)
            }
            if index % 20 >= 3 && entries[index - 1].authored == false {
                #expect(entries[index - 1].moveCount <= entry.moveCount, "generated order")
            }
            let witness: GardenWitness = GardenWitness(
                target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
                contradictsFlag: false)
            #expect(StandingWaveGardenReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
            keys.insert(Compiler.geometryKey(entry.level))
        }
        #expect(keys.count == 100)
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    @Test func authoredRecipesAreRefusedWithTheirReason() throws {
        var ambiguous: [GardenRecipe] = Self.smallAuthored
        ambiguous[2] = Self.ce1b.tagged(.trough, note: "Twin.")
        let first: GardenCurriculumManifest = try Self.smallManifest(authored: ambiguous)
        #expect(throws: GardenCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }

        var early: [GardenRecipe] = Self.smallAuthored
        early[0] = Self.b5Four.recipe.tagged(.wallDial, note: "Too early.")
        let second: GardenCurriculumManifest = try Self.smallManifest(authored: early)
        #expect(throws: GardenCurriculumError.recipe(index: 0, reason: "untaught")) {
            _ = try Compiler.compileBand(second, band: 0)
        }

        var repeated: [GardenRecipe] = Self.smallAuthored
        repeated[1] = repeated[0]
        let third: GardenCurriculumManifest = try Self.smallManifest(authored: repeated)
        #expect(throws: GardenCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.compileBand(third, band: 0)
        }

        var seen: Set<String> = []
        let checked = try Compiler.checkAuthored(Self.smallAuthored[0], index: 0, band: 0, seen: &seen)
        #expect(checked.witness.moves == Self.b1Wall.moves && seen.count == 2)
        #expect(throws: GardenCurriculumError.recipe(index: 0, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(Self.smallAuthored[0], index: 0, band: 0, seen: &seen)
        }
        #expect(throws: GardenCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }
    }

    @Test func mirrorAcrossBandsIsADuplicate() throws {
        var authored: [GardenRecipe] = Self.smallAuthored
        authored[6] = Self.even.recipe.tagged(.twoModes, note: "Even garden.")
        authored[8] = Self.evenMirror.tagged(.fourWalls, note: "Its mirror.")
        let manifest: GardenCurriculumManifest = try Self.smallManifest(authored: authored)
        #expect(throws: GardenCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }
}

extension GardenRecipe {
    /// This recipe with another target.
    func retargeted(_ target: GardenSetting) -> GardenRecipe {
        GardenRecipe(width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns, target: target,
                     slack: slack, idea: idea, note: note)
    }

    /// This recipe with other seeds.
    func replacingSeeds(_ seeds: [StandingWaveGardenLevel.Seed]) -> GardenRecipe {
        GardenRecipe(width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns, target: target,
                     slack: slack, idea: idea, note: note)
    }

    /// This recipe with other thorns.
    func replacingThorns(_ thorns: [StandingWaveGardenLevel.Thorn]) -> GardenRecipe {
        GardenRecipe(width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns, target: target,
                     slack: slack, idea: idea, note: note)
    }

    /// This recipe with an idea tag and a note.
    func tagged(_ idea: GardenIdea, note: String) -> GardenRecipe {
        GardenRecipe(width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns, target: target,
                     slack: slack, idea: idea, note: note)
    }
}
