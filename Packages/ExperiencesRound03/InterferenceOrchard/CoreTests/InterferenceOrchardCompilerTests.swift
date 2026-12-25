// InterferenceOrchardCompilerTests — feature R03-G15-03 T-R03G1503-004, 011, 016 and 019 (agent C) (spec
// clarifications 2 … 5, the clarify session Q1 … Q5 of 2026-12-25, §Ideas, §Counterexamples; research D2 … D5, D8;
// contracts/curriculum.md §Tests). The compiler's exact level of a recipe; a free cell's intensity against the field
// and a plain cosine sum; generation from every standard band shape with every rule restated and checked independently
// (the draw order replayed by a plain generator written here) and its determinism; `dark` and `crowded`; the screen
// against the solver's count on seeded drafts of 1, 2 and 3 turnable emitters and the counterexamples; the aimed
// repair and the repair loop; the three spec counterexamples with the spec's numbers; the 8 rotations and reflections
// and an emitter reordering against the solver; the geometry key; every acceptance verdict a real level reaches; the
// ideas of one level per idea and their introduction; the authored checks; the compilation of a small five-band
// manifest (the catalog equals its bands, ids, budgets, worlds, slots, brute-force uniqueness, `compileSlot` per
// generated slot of its first band) with its rejection report, authored refusals and the cross-band duplicate.
//
// The expectations are restated from the rules, not from the compiler: intensities as Σ power · C[(k · d + 2 · phase)
// mod 24] over the shared table with a plain |dx| + |dy|, classes by their own comparison, uniqueness by brute force
// over every setting with `physicalJudge`. The counterexample numbers are the spec's (reproduced on the specify-time
// exact model and again by agent C's plain model on 2026-12-25: cx-off 12 solutions; authored 6 and its copy 1
// solution at 5 turns to [3, 3] / [6, 7]; the hidden target's 7-spot level 2 solutions, the hidden target 9 turns and
// the competitor 12 turns from the start; the repair loop from the 2-spot draft "ambiguous" for every offset). The
// screen is compared with the solver on 40 seeded drafts of 1 and of 2 turnable emitters but on 6 drafts of 3
// turnable emitters: a three-emitter solve with its certificate (110,592 settings) costs seconds in the debug build,
// so 6 keep the case near 15 s. The small manifest's five shapes have 1 turnable emitter each and differ in (emitters,
// spot counts) so that no geometry key repeats across its bands; its authored recipes are the 10 standard ones (the
// authored check never consults the shape). Seeds derive from one fixed constant (0x5EED1503 through
// `SeedDerivation`); no clock, no system random source. Loops, not nested closure literals, build the expectations.
// Search work is printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

@Suite struct InterferenceOrchardCompilerTests {
    typealias Compiler = InterferenceOrchardCompiler
    typealias Level = InterferenceOrchardLevel
    typealias Field = InterferenceOrchardField
    typealias Manifest = OrchardCurriculumManifest

    /// The seed every draw of this suite derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x5EED1503, label: "io-compiler-tests")

    /// The 18 rejection keys of the candidate step, in the order they can arise.
    static let reasons: [String] = ["silent", "dark", "crowded", "targetFails", "ambiguous", "noCandidate",
                                    "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified", "outOfBand",
                                    "overBudget", "noContrast", "unverified", "turnsMismatch", "untaught",
                                    "duplicate"]

    // MARK: Building blocks

    /// A recipe from flat parts; `spots` lists (x, y, growth).
    static func recipe(width: Int, height: Int, wave: Int, threshold: Int, cap: Int, emitters: [[Int]],
                       pinned: [Int] = [], targetA: [Int], targetP: [Int], spots: [(Int, Int, Bool)],
                       startA: [Int], startP: [Int], slack: Int = 4, idea: OrchardIdea? = .light,
                       note: String? = "A test recipe.") -> OrchardRecipe {
        var cells: [[Int]] = []
        var growth: [Bool] = []
        for spot in spots {
            cells.append([spot.0, spot.1])
            growth.append(spot.2)
        }
        return OrchardRecipe(width: width, height: height, waveNumber: wave, lightThreshold: threshold,
                             scorchCap: cap, emitterCells: emitters, pinned: pinned,
                             target: OrchardSetting(powers: targetA, phases: targetP), spotCells: cells,
                             growth: growth, start: OrchardSetting(powers: startA, phases: startP), slack: slack,
                             idea: idea, note: note)
    }

    /// `recipe` with other parts.
    static func retagged(_ recipe: OrchardRecipe, width: Int? = nil, height: Int? = nil, wave: Int? = nil,
                         threshold: Int? = nil, emitters: [[Int]]? = nil, pinned: [Int]? = nil,
                         target: OrchardSetting? = nil, spotCells: [[Int]]? = nil, growth: [Bool]? = nil,
                         start: OrchardSetting? = nil, slack: Int? = nil, idea: OrchardIdea?,
                         note: String?) -> OrchardRecipe {
        OrchardRecipe(width: width ?? recipe.width, height: height ?? recipe.height,
                      waveNumber: wave ?? recipe.waveNumber, lightThreshold: threshold ?? recipe.lightThreshold,
                      scorchCap: recipe.scorchCap, emitterCells: emitters ?? recipe.emitterCells,
                      pinned: pinned ?? recipe.pinned, target: target ?? recipe.target,
                      spotCells: spotCells ?? recipe.spotCells, growth: growth ?? recipe.growth,
                      start: start ?? recipe.start, slack: slack ?? recipe.slack, idea: idea, note: note)
    }

    /// The witness of a `solved` or `trivial` result; nil otherwise.
    static func witness(_ result: OrchardSolverResult) -> OrchardWitness? {
        switch result {
        case .solved(let found), .trivial(let found): found
        default: nil
        }
    }

    /// The rejection key of an acceptance, or "accepted".
    static func outcome(_ result: Result<OrchardWitness, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The solve of `level` from its start with the default budget; nil when no witness.
    static func solved(_ level: Level) throws -> OrchardWitness? {
        witness(try InterferenceOrchardSolver.solve(level))
    }

    /// A started draft of `shape` from the seed `index`: generate, then a start at 1 … 27 turns; nil when either
    /// fails.
    static func startedDraft(_ shape: OrchardBandShape, index: Int) -> OrchardRecipe? {
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(index)))
        guard case .success(let draft) = Compiler.generate(shape, random: &random) else { return nil }
        return Compiler.started(draft, moves: 1...27, powerShift: 3, random: &random)
    }

    // MARK: Plain evaluation (own arithmetic)

    /// Σ power · C[(k · d + 2 · phase) mod 24] at `cell` with d = |dx| + |dy|, over the shared table.
    static func plainIntensity(_ emitters: [[Int]], _ setting: OrchardSetting, wave: Int, cell: [Int]) -> Int {
        let table: [Int] = Field.table
        var sum: Int = 0
        for emitter in 0..<emitters.count {
            let travelled: Int = abs(emitters[emitter][0] - cell[0]) + abs(emitters[emitter][1] - cell[1])
            sum += setting.powers[emitter] * table[(wave * travelled + 2 * setting.phases[emitter]) % 24]
        }
        return sum
    }

    /// "s" scorched (above `cap`), "l" lit (`threshold` … `cap`), "d" dark.
    static func plainClass(_ value: Int, threshold: Int, cap: Int) -> String {
        if value > cap { return "s" }
        return value >= threshold ? "l" : "d"
    }

    /// Whether cell `left` comes before `right` with y first, then x.
    static func plainBefore(_ left: [Int], _ right: [Int]) -> Bool {
        left[1] < right[1] || (left[1] == right[1] && left[0] < right[0])
    }

    /// Every setting of the turnable emitters of `level` that `physicalJudge` solves, in solver entry order (first
    /// turnable emitter slowest, power before phase), by brute force over all 48^m settings.
    static func bruteSolutions(_ level: Level) -> [OrchardSetting] {
        let count: Int = level.turnableEmitters.count
        var total: Int = 1
        for _ in 0..<count { total *= 48 }
        var values: [Int] = Array(repeating: 0, count: count)
        var found: [OrchardSetting] = []
        for _ in 0..<total {
            if let setting = Field.setting(level, values: values), Field.physicalJudge(level, setting) == .solved {
                found.append(setting)
            }
            var position: Int = count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < 48 { break }
                values[position] = 0
                position -= 1
            }
        }
        return found
    }

    /// The plain turn distance between two settings: Σ |Δ power| + ring distance of the phases.
    static func plainDistance(_ from: OrchardSetting, _ to: OrchardSetting) -> Int {
        var total: Int = 0
        for emitter in 0..<from.powers.count {
            total += abs(from.powers[emitter] - to.powers[emitter])
            let forward: Int = ((to.phases[emitter] - from.phases[emitter]) % 12 + 12) % 12
            total += min(forward, 12 - forward)
        }
        return total
    }

    /// The generation of the contract restated draw by draw: the draft (start = target) or the rejection, and
    /// whether any free cell had a positive target intensity.
    static func plainDraft(_ shape: OrchardBandShape,
                           random: inout SeededRandom) -> (draft: OrchardRecipe?, reason: String?, positive: Bool) {
        let width: Int = random.int(shape.sides)
        let height: Int = random.int(shape.sides)
        let count: Int = random.int(shape.emitters)
        var cells: [[Int]] = []
        for y in 0..<height {
            for x in 0..<width { cells.append([x, y]) }
        }
        for index in 0..<count {
            let other: Int = random.int(index...(cells.count - 1))
            let held: [Int] = cells[index]
            cells[index] = cells[other]
            cells[other] = held
        }
        var emitters: [[Int]] = []
        for index in 0..<count { emitters.append(cells[index]) }
        let wave: Int = random.int(shape.waveNumbers)
        var powers: [Int] = []
        var phases: [Int] = []
        for _ in 0..<count {
            powers.append(random.int(1...3))
            phases.append(random.int(0...11))
        }
        let target: OrchardSetting = OrchardSetting(powers: powers, phases: phases)
        var free: [[Int]] = []
        for y in 0..<height {
            for x in 0..<width where !emitters.contains([x, y]) { free.append([x, y]) }
        }
        var values: [Int] = []
        for cell in free { values.append(Self.plainIntensity(emitters, target, wave: wave, cell: cell)) }
        var positive: [Int] = []
        for value in values where value > 0 && !positive.contains(value) { positive.append(value) }
        positive.sort()
        if positive.isEmpty { return (draft: nil, reason: "dark", positive: false) }
        let threshold: Int = positive[random.int(0...(positive.count - 1))]
        var above: [Int] = []
        for value in values where value >= threshold && !above.contains(value) { above.append(value) }
        above.sort()
        let cap: Int = above[random.int(0...(above.count - 1))]
        var chosen: [Int] = []
        for draw in 0..<shape.spots {
            var eligible: [Int] = []
            for position in 0..<free.count {
                if chosen.contains(position) { continue }
                let kind: String = Self.plainClass(values[position], threshold: threshold, cap: cap)
                if kind == "l" || (draw > 0 && shape.dormant && kind == "d") { eligible.append(position) }
            }
            if eligible.isEmpty { return (draft: nil, reason: "crowded", positive: true) }
            chosen.append(eligible[random.int(0...(eligible.count - 1))])
        }
        chosen.sort()
        var spots: [[Int]] = []
        var growth: [Bool] = []
        for position in chosen {
            spots.append(free[position])
            growth.append(Self.plainClass(values[position], threshold: threshold, cap: cap) == "l")
        }
        var pinned: [Int] = []
        for emitter in shape.turnable..<count { pinned.append(emitter) }
        let draft: OrchardRecipe = OrchardRecipe(
            width: width, height: height, waveNumber: wave, lightThreshold: threshold, scorchCap: cap,
            emitterCells: emitters, pinned: pinned, target: target, spotCells: spots, growth: growth, start: target,
            slack: shape.slack, idea: nil, note: nil)
        return (draft: draft, reason: nil, positive: true)
    }

    // MARK: Images

    /// `recipe` under image `image` (bit 2 swaps x and y, bit 0 negates x, bit 1 negates y), translated so the least
    /// x and y over its emitters and spots are 0 and shifted by (`dx`, `dy`), in the smallest grid that holds it
    /// grown by `extra` columns; spots re-sorted in row order with their growth flags; everything else kept.
    static func imaged(_ recipe: OrchardRecipe, image: Int, dx: Int = 0, dy: Int = 0, extra: Int = 0) -> OrchardRecipe {
        var emitters: [[Int]] = []
        var spots: [[Int]] = []
        for cell in recipe.emitterCells { emitters.append(Self.mapped(cell, image)) }
        for cell in recipe.spotCells { spots.append(Self.mapped(cell, image)) }
        var leastX: Int = 99
        var leastY: Int = 99
        for cell in emitters + spots {
            leastX = min(leastX, cell[0])
            leastY = min(leastY, cell[1])
        }
        var width: Int = 1
        var height: Int = 1
        for index in 0..<emitters.count {
            emitters[index] = [emitters[index][0] - leastX + dx, emitters[index][1] - leastY + dy]
            width = max(width, emitters[index][0] + 1)
            height = max(height, emitters[index][1] + 1)
        }
        var pairs: [([Int], Bool)] = []
        for index in 0..<spots.count {
            let cell: [Int] = [spots[index][0] - leastX + dx, spots[index][1] - leastY + dy]
            width = max(width, cell[0] + 1)
            height = max(height, cell[1] + 1)
            pairs.append((cell, recipe.growth[index]))
        }
        pairs.sort { (left: ([Int], Bool), right: ([Int], Bool)) -> Bool in Self.plainBefore(left.0, right.0) }
        var cells: [[Int]] = []
        var growth: [Bool] = []
        for pair in pairs {
            cells.append(pair.0)
            growth.append(pair.1)
        }
        return Self.retagged(recipe, width: width + extra, height: height, emitters: emitters, spotCells: cells,
                             growth: growth, idea: recipe.idea, note: recipe.note)
    }

    /// `cell` under image `image` (see ``imaged(_:image:dx:dy:extra:)``).
    static func mapped(_ cell: [Int], _ image: Int) -> [Int] {
        var x: Int = cell[0]
        var y: Int = cell[1]
        if image >= 4 {
            let held: Int = x
            x = y
            y = held
        }
        if image % 2 == 1 { x = -x }
        if (image / 2) % 2 == 1 { y = -y }
        return [x, y]
    }

    /// `recipe` with its emitters listed in reverse order (pins renumbered, target and start reversed).
    static func reversed(_ recipe: OrchardRecipe) -> OrchardRecipe {
        let count: Int = recipe.emitterCells.count
        var pinned: [Int] = []
        for emitter in recipe.pinned { pinned.append(count - 1 - emitter) }
        let target: OrchardSetting = OrchardSetting(powers: Array(recipe.target.powers.reversed()),
                                                    phases: Array(recipe.target.phases.reversed()))
        let start: OrchardSetting = OrchardSetting(powers: Array(recipe.start.powers.reversed()),
                                                   phases: Array(recipe.start.phases.reversed()))
        return Self.retagged(recipe, emitters: Array(recipe.emitterCells.reversed()), pinned: pinned.sorted(),
                             target: target, start: start, idea: recipe.idea, note: recipe.note)
    }

    // MARK: Counterexamples (spec §Counterexamples)

    /// Counterexample 2: authored 6 (`dormant`); budget 8 = 5 moves + slack 3.
    static let cx2: OrchardRecipe = recipe(
        width: 4, height: 6, wave: 1, threshold: 24, cap: 24, emitters: [[1, 0], [1, 2]], targetA: [3, 3],
        targetP: [6, 7], spots: [(0, 5, false), (3, 5, true)], startA: [3, 3], startP: [5, 3], slack: 3,
        idea: .dormant, note: "The original.")

    /// Counterexample 2, its copy mirrored x → 3 − x and shifted one column right in a 5 × 6 grid.
    static let cx2Copy: OrchardRecipe = recipe(
        width: 5, height: 6, wave: 1, threshold: 24, cap: 24, emitters: [[3, 0], [3, 2]], targetA: [3, 3],
        targetP: [6, 7], spots: [(1, 5, true), (4, 5, false)], startA: [3, 3], startP: [5, 3], slack: 3,
        idea: .dormant, note: "The mirrored, shifted copy.")

    /// Counterexample 3's draft: 3 × 3, emitters (0, 0) and (2, 0) both turnable, k 3, T 20, S 34, the hidden target
    /// powers [2, 1] phases [8, 1], growth spots on the two lit cells (1, 1) and (2, 1), start = target.
    static let cx3Draft: OrchardRecipe = recipe(
        width: 3, height: 3, wave: 3, threshold: 20, cap: 34, emitters: [[0, 0], [2, 0]], targetA: [2, 1],
        targetP: [8, 1], spots: [(1, 1, true), (2, 1, true)], startA: [2, 1], startP: [8, 1], slack: 4,
        idea: .pair, note: "A hidden target.")

    /// Counterexample 3 as a level: every free cell a spot ((1, 1) and (2, 1) growth, the other five dormant), start
    /// powers [3, 3] phases [2, 1].
    static let cx3Full: OrchardRecipe = recipe(
        width: 3, height: 3, wave: 3, threshold: 20, cap: 34, emitters: [[0, 0], [2, 0]], targetA: [2, 1],
        targetP: [8, 1],
        spots: [(1, 0, false), (0, 1, false), (1, 1, true), (2, 1, true), (0, 2, false), (1, 2, false),
                (2, 2, false)],
        startA: [3, 3], startP: [2, 1], slack: 4, idea: .pair, note: "A hidden target.")

    /// The setting counterexample 3 cannot tell from its target.
    static let cx3Hidden: OrchardSetting = OrchardSetting(powers: [1, 1], phases: [8, 11])

    /// Counterexample 1 as a recipe: the `r03-g15-cx-off` level with its nearest solution (emitter 0 off) as target.
    static func cx1() throws -> OrchardRecipe {
        let level: Level = try OrchardFixtures.cxOff()
        return OrchardRecipe(width: level.width, height: level.height, waveNumber: level.waveNumber,
                             lightThreshold: level.lightThreshold, scorchCap: level.scorchCap,
                             emitterCells: level.emitterCells, pinned: level.pinned,
                             target: OrchardFixtures.cxOffNearest, spotCells: level.spotCells, growth: level.growth,
                             start: level.startSetting, slack: 3, idea: .pinned, note: "A silent emitter.")
    }

    // MARK: Small manifest

    /// The small manifest's five shapes: 1 turnable emitter each; (emitters, spots … most spots, dormant) (1, 1 … 2,
    /// no), (2, 1 … 2, no), (1, 3 … 4, yes), (2, 3 … 4, yes), (3, 1 … 2, no), so no key class repeats across bands
    /// and none equals an authored recipe's; sides 2 … 4, moves 1 … 9, slack 4, attempts 300, cumulative ideas.
    static var smallShapes: [OrchardBandShape] {
        let emitters: [ClosedRange<Int>] = [1...1, 2...2, 1...1, 2...2, 3...3]
        let sides: [ClosedRange<Int>] = [2...3, 2...4, 3...4, 3...4, 3...4]
        let spots: [Int] = [1, 1, 3, 3, 1]
        let mostSpots: [Int] = [2, 2, 4, 4, 2]
        let dormant: [Bool] = [false, false, true, true, false]
        let shifts: [Int] = [0, 3, 3, 3, 3]
        let added: [[OrchardIdea]] = [[.light, .wrap], [.power, .pinned], [.pair, .dormant], [.scorch, .wake],
                                      [.trio, .crowd]]
        var ideas: Set<OrchardIdea> = []
        var result: [OrchardBandShape] = []
        for band in 0..<5 {
            for idea in added[band] { ideas.insert(idea) }
            result.append(OrchardBandShape(name: "small-\(band + 1)", sides: sides[band], emitters: emitters[band],
                                           turnable: 1, waveNumbers: 1...4, spots: spots[band],
                                           mostSpots: mostSpots[band], dormant: dormant[band],
                                           powerShift: shifts[band], moves: 1...9, slack: 4, ideas: ideas,
                                           attempts: 300))
        }
        return result
    }

    /// The small manifest with `authored` (default: the 10 standard authored recipes).
    static func smallManifest(authored: [OrchardRecipe]? = nil) throws -> Manifest {
        try Manifest(id: "io-small-test", seed: seed, shapes: smallShapes,
                     authored: authored ?? Manifest.standardAuthored)
    }

    // MARK: Level of a recipe and intensity (T-R03G1503-004)

    @Test func levelOfARecipeIsExact() throws {
        var recipes: [OrchardRecipe] = Manifest.standardAuthored
        for band in 0..<5 {
            let shape: OrchardBandShape = Manifest.standard.shapes[band]
            var found: OrchardRecipe? = nil
            for draw in 0..<50 where found == nil { found = Self.startedDraft(shape, index: band * 100 + draw) }
            recipes.append(try #require(found, "a started draft of band \(band + 1)"))
        }
        #expect(recipes.count == 15)
        for index in 0..<recipes.count {
            let recipe: OrchardRecipe = recipes[index]
            let level: Level = try Compiler.level(from: recipe, id: "io-test", budget: 59)
            #expect(level.id == "io-test" && level.budget == 59 && level.version == 1 && !level.certifiedImpossible)
            #expect(level.width == recipe.width && level.height == recipe.height, "recipe \(index)")
            #expect(level.emitterCells == recipe.emitterCells && level.pinned == recipe.pinned)
            #expect(level.powers == recipe.start.powers && level.phases == recipe.start.phases)
            #expect(level.spotCells == recipe.spotCells && level.growth == recipe.growth)
            #expect(level.waveNumber == recipe.waveNumber && level.lightThreshold == recipe.lightThreshold)
            #expect(level.scorchCap == recipe.scorchCap)
            #expect(level.startSetting != recipe.target, "start, not target")
            let other: OrchardRecipe = Self.retagged(recipe, target: recipe.start, idea: nil, note: nil)
            #expect(try Compiler.level(from: other, id: "io-test", budget: 59) == level, "the target is not read")
        }
    }

    @Test func levelRefusalsPassThrough() {
        do {
            _ = try Compiler.level(from: Manifest.standardAuthored[0], id: "io-test", budget: 61)
            Issue.record("budget 61 was accepted")
        } catch {
            #expect(error.code == .budget && error.reasonCode == "r3-g15.budget")
        }
        let solvedStart: OrchardRecipe = Self.retagged(Manifest.standardAuthored[0],
                                                       start: Manifest.standardAuthored[0].target, idea: nil,
                                                       note: nil)
        do {
            _ = try Compiler.level(from: solvedStart, id: "io-test", budget: 6)
            Issue.record("a start that solves was accepted")
        } catch {
            #expect(error.code == .startSolved)
        }
        let short: OrchardSetting = OrchardSetting(powers: [1, 2], phases: [0])
        #expect(Compiler.intensity(Manifest.standardAuthored[0], short, at: [0, 0]) == 0)
        #expect(Compiler.intensity(Manifest.standardAuthored[0], Manifest.standardAuthored[0].target, at: [0]) == 0)
    }

    @Test func intensityEqualsTheField() throws {
        var checked: Int = 0
        for band in 0..<5 {
            let shape: OrchardBandShape = Manifest.standard.shapes[band]
            var levels: Int = 0
            for draw in 0..<80 where levels < 8 {
                guard let recipe = Self.startedDraft(shape, index: 10_000 + band * 100 + draw) else { continue }
                let level: Level = try Compiler.level(from: recipe, id: "io-test", budget: 60)
                levels += 1
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                    index: UInt64(20_000 + draw)))
                var other: OrchardSetting = recipe.target
                for emitter in level.turnableEmitters {
                    other.powers[emitter] = random.int(0...3)
                    other.phases[emitter] = random.int(0...11)
                }
                for setting in [recipe.start, recipe.target, other] {
                    let field: [Int] = Field.intensities(level, setting)
                    for spot in 0..<recipe.spotCells.count {
                        let cell: [Int] = recipe.spotCells[spot]
                        #expect(Compiler.intensity(recipe, setting, at: cell) == field[spot])
                        #expect(field[spot] == Self.plainIntensity(recipe.emitterCells, setting,
                                                                   wave: recipe.waveNumber, cell: cell))
                    }
                }
            }
            #expect(levels == 8, "band \(band + 1)")
            checked += levels
        }
        #expect(checked == 40)
    }

    // MARK: Generation (T-R03G1503-004)

    @Test(arguments: 0..<5) func generationStaysInsideEveryStandardShape(band: Int) throws {
        let shape: OrchardBandShape = Manifest.standard.shapes[band]
        var accepted: Int = 0
        var reasons: [String: Int] = [:]
        for draw in 0..<20 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(30_000 + band * 1_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            let result: Result<OrchardRecipe, CurriculumRejection> = Compiler.generate(shape, random: &random)
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            let repeated: Result<OrchardRecipe, CurriculumRejection> = Compiler.generate(shape, random: &again)
            #expect(repeated == result && again == random, "deterministic")
            var plain: SeededRandom = SeededRandom(seed: drawSeed)
            let restated: (draft: OrchardRecipe?, reason: String?, positive: Bool) = Self.plainDraft(shape,
                                                                                                     random: &plain)
            #expect(plain == random, "the same draws in the same order, band \(band + 1) draw \(draw)")
            switch result {
            case .failure(let rejection):
                reasons[rejection.reason, default: 0] += 1
                #expect(rejection.reason == restated.reason, "band \(band + 1) draw \(draw)")
                #expect(rejection.reason == "dark" || rejection.reason == "crowded")
            case .success(let draft):
                accepted += 1
                #expect(restated.draft == draft, "the draft restated")
                try Self.confirmDraft(draft, shape: shape)
            }
        }
        #expect(accepted >= 5, "band \(band + 1): \(accepted) of 20 drafts")
        print("PROBE compiler-generate band \(band + 1) drafts \(accepted) of 20 rejections \(reasons)")
    }

    /// Every rule of a draft, restated.
    static func confirmDraft(_ draft: OrchardRecipe, shape: OrchardBandShape) throws {
        #expect(shape.sides.contains(draft.width) && shape.sides.contains(draft.height))
        let count: Int = draft.emitterCells.count
        #expect(shape.emitters.contains(count) && shape.waveNumbers.contains(draft.waveNumber))
        var pins: [Int] = []
        for emitter in shape.turnable..<count { pins.append(emitter) }
        #expect(draft.pinned == pins)
        #expect(Set(draft.emitterCells).count == count, "distinct emitter cells")
        for emitter in 0..<count {
            #expect((1...3).contains(draft.target.powers[emitter]) && (0...11).contains(draft.target.phases[emitter]))
            let cell: [Int] = draft.emitterCells[emitter]
            #expect(cell[0] >= 0 && cell[0] < draft.width && cell[1] >= 0 && cell[1] < draft.height)
        }
        #expect(draft.start == draft.target && draft.slack == shape.slack && draft.idea == nil && draft.note == nil)
        #expect(draft.spotCells.count == shape.spots && draft.growth.count == shape.spots)
        #expect(draft.growth[0] || draft.growth.contains(true), "at least one growth spot")
        var values: [Int] = []
        for y in 0..<draft.height {
            for x in 0..<draft.width where !draft.emitterCells.contains([x, y]) {
                values.append(Self.plainIntensity(draft.emitterCells, draft.target, wave: draft.waveNumber,
                                                  cell: [x, y]))
            }
        }
        #expect(values.contains(draft.lightThreshold) && values.contains(draft.scorchCap), "T and S are intensities")
        #expect(draft.lightThreshold >= 1 && draft.lightThreshold <= draft.scorchCap)
        for spot in 0..<draft.spotCells.count {
            let cell: [Int] = draft.spotCells[spot]
            #expect(!draft.emitterCells.contains(cell))
            if spot > 0 { #expect(Self.plainBefore(draft.spotCells[spot - 1], cell), "row order") }
            let kind: String = Self.plainClass(
                Self.plainIntensity(draft.emitterCells, draft.target, wave: draft.waveNumber, cell: cell),
                threshold: draft.lightThreshold, cap: draft.scorchCap)
            #expect(kind != "s", "never scorched")
            #expect(draft.growth[spot] == (kind == "l"), "growth exactly on lit cells")
            if !draft.growth[spot] { #expect(shape.dormant, "dormant only where allowed") }
        }
        #expect(Compiler.targetRejection(draft) == nil, "the target solves")
        #expect(!Compiler.isSilent(draft))
    }

    @Test func aGridWithTooFewLitCellsIsCrowded() throws {
        let shape: OrchardBandShape = OrchardBandShape(
            name: "crowded", sides: 2...2, emitters: 1...1, turnable: 1, waveNumbers: 1...6, spots: 3, mostSpots: 3,
            dormant: false, powerShift: 3, moves: 1...9, slack: 4, ideas: [.light], attempts: 10)
        var crowded: Int = 0
        var placed: Int = 0
        for draw in 0..<40 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(50_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            var plain: SeededRandom = SeededRandom(seed: drawSeed)
            let restated: (draft: OrchardRecipe?, reason: String?, positive: Bool) = Self.plainDraft(shape,
                                                                                                     random: &plain)
            switch Compiler.generate(shape, random: &random) {
            case .failure(let rejection):
                #expect(rejection.reason == restated.reason)
                if rejection.reason == "crowded" { crowded += 1 }
            case .success(let draft):
                placed += 1
                #expect(restated.draft == draft && draft.growth == [true, true, true])
            }
            #expect(plain == random)
        }
        #expect(crowded >= 1, "three free cells are rarely all lit")
        print("PROBE compiler-crowded \(crowded) of 40, placed \(placed)")
    }

    @Test func aDrawWithNoPositiveFreeCellIsDark() throws {
        // One emitter at k 6 on grids of 1 or 2 cells a side: a 1 × 1 grid has no free cell, and on the others the
        // drawn phase often leaves every free cell at or below 0.
        let shape: OrchardBandShape = OrchardBandShape(
            name: "dark", sides: 1...2, emitters: 1...1, turnable: 1, waveNumbers: 6...6, spots: 1, mostSpots: 1,
            dormant: false, powerShift: 0, moves: 1...9, slack: 4, ideas: [.light], attempts: 10)
        var dark: Int = 0
        for draw in 0..<40 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(55_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            var plain: SeededRandom = SeededRandom(seed: drawSeed)
            let restated: (draft: OrchardRecipe?, reason: String?, positive: Bool) = Self.plainDraft(shape,
                                                                                                     random: &plain)
            let result: Result<OrchardRecipe, CurriculumRejection> = Compiler.generate(shape, random: &random)
            #expect(plain == random)
            if case .failure(let rejection) = result, rejection.reason == "dark" {
                dark += 1
                #expect(!restated.positive)
            } else {
                #expect(restated.positive, "dark exactly without a positive free cell")
            }
        }
        #expect(dark >= 1)
        print("PROBE compiler-dark \(dark) of 40")
    }

    // MARK: Screen (T-R03G1503-004)

    /// Band 1, 3 and 5 of the standard shapes: 1, 2 and 3 turnable emitters; 40, 40 and 6 drafts.
    @Test(arguments: [0, 2, 4]) func screenAgreesWithTheSolver(band: Int) throws {
        let shape: OrchardBandShape = Manifest.standard.shapes[band]
        let wanted: Int = band == 4 ? 6 : 40
        var checked: Int = 0
        var unique: Int = 0
        for draw in 0..<400 where checked < wanted {
            guard let recipe = Self.startedDraft(shape, index: 70_000 + band * 1_000 + draw) else { continue }
            let level: Level = try Compiler.level(from: recipe, id: "io-key", budget: 60)
            let witness: OrchardWitness = try #require(try Self.solved(level))
            let rival: OrchardSetting? = Compiler.screen(recipe)
            #expect((rival == nil) == (witness.solutionCount == 1), "draw \(draw): \(witness.solutionCount)")
            if let rival {
                #expect(rival != recipe.target && Field.physicalJudge(level, rival) == .solved)
                if level.settingCount <= 2_304 {
                    let all: [OrchardSetting] = Self.bruteSolutions(level)
                    var first: OrchardSetting? = nil
                    for setting in all where first == nil && setting != recipe.target { first = setting }
                    #expect(first == rival, "the first other solution in entry order")
                }
            }
            if level.settingCount <= 2_304 {
                #expect(Self.bruteSolutions(level).count == witness.solutionCount)
            }
            checked += 1
            if witness.solutionCount == 1 { unique += 1 }
        }
        #expect(checked == wanted)
        print("PROBE compiler-screen band \(band + 1) drafts \(checked) unique \(unique)")
    }

    @Test func screenOnTheCounterexamples() throws {
        #expect(Compiler.screen(Self.cx3Full) == Self.cx3Hidden, "the hidden target")
        #expect(Compiler.screen(Self.cx2) == nil && Compiler.screen(Self.cx2Copy) == nil)
        let silent: OrchardRecipe = try Self.cx1()
        #expect(Compiler.screen(silent) == OrchardSetting(powers: [0, 2], phases: [0, 0]), "a silent twin")
        for recipe in Manifest.standardAuthored { #expect(Compiler.screen(recipe) == nil, "authored are unique") }
    }

    // MARK: Repair (T-R03G1503-011, 012)

    @Test(arguments: [false, true]) func theAimedRepairSeparatesTheCompetitor(dormant: Bool) throws {
        let shape: OrchardBandShape = Manifest.standard.shapes[3]
        var repairs: Int = 0
        var settledLoops: Int = 0
        for draw in 0..<60 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                index: UInt64(90_000 + draw)))
            guard case .success(let draft) = Compiler.generate(shape, random: &random) else { continue }
            let offset: Int = draw * 7
            if case .success(let fixed) = Compiler.repaired(draft, mostSpots: shape.mostSpots, dormant: dormant,
                                                             offset: offset) {
                #expect(Compiler.screen(fixed.recipe) == nil && (0...8).contains(fixed.rounds))
                settledLoops += 1
            }
            guard let rival = Compiler.screen(draft),
                  let fixed = Compiler.repair(draft, competitor: rival, mostSpots: shape.mostSpots, dormant: dormant,
                                              offset: offset) else { continue }
            repairs += 1
            #expect(Compiler.targetRejection(fixed) == nil, "the target still solves")
            #expect(fixed.target == draft.target && fixed.start == draft.start && fixed.slack == draft.slack)
            #expect(fixed.emitterCells == draft.emitterCells && fixed.lightThreshold == draft.lightThreshold)
            let rivalLevel: Level = try Compiler.build(fixed, setting: rival, id: "io-key", budget: 60)
            #expect(Field.physicalJudge(rivalLevel, rival) != .solved, "the competitor no longer solves")
            #expect(fixed.spotCells.count == draft.spotCells.count + 1, "exactly one spot added")
            for spot in 1..<fixed.spotCells.count {
                #expect(Self.plainBefore(fixed.spotCells[spot - 1], fixed.spotCells[spot]), "row order")
            }
            // The expected cell: the first separating allowed free cell from the offset.
            var free: [[Int]] = []
            for y in 0..<draft.height {
                for x in 0..<draft.width where !draft.emitterCells.contains([x, y]) { free.append([x, y]) }
            }
            var expected: [Int]? = nil
            for step in 0..<free.count where expected == nil {
                let cell: [Int] = free[(offset + step) % free.count]
                if draft.spotCells.contains(cell) { continue }
                let wanted: String = Self.plainClass(
                    Self.plainIntensity(draft.emitterCells, draft.target, wave: draft.waveNumber, cell: cell),
                    threshold: draft.lightThreshold, cap: draft.scorchCap)
                let other: String = Self.plainClass(
                    Self.plainIntensity(draft.emitterCells, rival, wave: draft.waveNumber, cell: cell),
                    threshold: draft.lightThreshold, cap: draft.scorchCap)
                guard wanted == "l" || (wanted == "d" && dormant), other != wanted else { continue }
                expected = cell
            }
            let cell: [Int] = try #require(expected)
            let position: Int = try #require(fixed.spotCells.firstIndex(of: cell))
            let kind: String = Self.plainClass(
                Self.plainIntensity(draft.emitterCells, draft.target, wave: draft.waveNumber, cell: cell),
                threshold: draft.lightThreshold, cap: draft.scorchCap)
            #expect(kind != "s", "never on a scorched cell")
            #expect(fixed.growth[position] == (kind == "l"), "growth on lit, dormant on dark")
            if !dormant { #expect(fixed.growth[position], "never dormant where forbidden") }
        }
        #expect(repairs >= 1 && settledLoops >= 1)
        print("PROBE compiler-repair dormant \(dormant) repairs \(repairs) settled \(settledLoops)")
    }

    @Test func theRepairStopsAtTheMostSpots() throws {
        let draft: OrchardRecipe = Self.cx3Draft
        let rival: OrchardSetting = try #require(Compiler.screen(draft))
        #expect(Compiler.repair(draft, competitor: rival, mostSpots: 2, dormant: true, offset: 0) == nil)
        let fixed: OrchardRecipe = try #require(Compiler.repair(draft, competitor: rival, mostSpots: 3, dormant: true,
                                                                offset: 0))
        #expect(fixed.spotCells.count == 3)
    }

    // MARK: Counterexamples (T-R03G1503-011)

    @Test func cx1TheSilentEmitterIsRefused() throws {
        let level: Level = try OrchardFixtures.cxOff()
        let witness: OrchardWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 12, "twelve phases of an emitter that is off")
        #expect(Self.bruteSolutions(level).count == 12)
        let silent: OrchardRecipe = try Self.cx1()
        #expect(Compiler.isSilent(silent))
        #expect(throws: CurriculumRejection(reason: "silent")) {
            _ = try Compiler.repaired(silent, mostSpots: 12, dormant: true, offset: 0).get()
        }
        var seen: Set<String> = []
        #expect(throws: OrchardCurriculumError.recipe(index: 0, reason: "silent")) {
            _ = try Compiler.checkAuthored(silent, index: 0, band: 4, seen: &seen)
        }
        #expect(seen.isEmpty)
        var authored: [OrchardRecipe] = Manifest.standardAuthored
        authored[0] = Self.retagged(Manifest.standardAuthored[0],
                                    target: OrchardSetting(powers: [0], phases: [11]), idea: .light,
                                    note: "Off at the target.")
        #expect(throws: OrchardCurriculumError.recipe(index: 0, reason: "silent")) {
            _ = try Self.smallManifest(authored: authored)
        }
    }

    @Test func cx2TheMirroredShiftedCopySharesTheKey() throws {
        let image: OrchardRecipe = Self.imaged(Self.cx2, image: 1, dx: 1)
        #expect(image.emitterCells == Self.cx2Copy.emitterCells && image.spotCells == Self.cx2Copy.spotCells)
        #expect(image.growth == Self.cx2Copy.growth && image.height == 6, "the spec's copy is the mirror shifted")
        let original: Level = try Compiler.level(from: Self.cx2, id: "io-key", budget: 8)
        let copy: Level = try Compiler.level(from: Self.cx2Copy, id: "io-key", budget: 8)
        #expect(original.fingerprint != copy.fingerprint)
        #expect(Compiler.geometryKey(Self.cx2) == Compiler.geometryKey(Self.cx2Copy))
        let target: OrchardSetting = OrchardSetting(powers: [3, 3], phases: [6, 7])
        for level in [original, copy] {
            let witness: OrchardWitness = try #require(try Self.solved(level))
            #expect(witness.solutionCount == 1 && witness.moveCount == 5 && witness.target == target)
            #expect(Self.bruteSolutions(level) == [target])
        }
        var seen: Set<String> = []
        try Compiler.checkAuthored(Self.cx2, index: 4, band: 2, seen: &seen)
        #expect(throws: OrchardCurriculumError.recipe(index: 5, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(Self.cx2Copy, index: 5, band: 2, seen: &seen)
        }
    }

    @Test func cx3TheHiddenTargetCannotBeRepaired() throws {
        // Every free cell has the same class under the hidden setting as at the target.
        var lit: [[Int]] = []
        for y in 0..<3 {
            for x in 0..<3 where ![[0, 0], [2, 0]].contains([x, y]) {
                let wanted: Int = Compiler.intensity(Self.cx3Draft, Self.cx3Draft.target, at: [x, y])
                let other: Int = Compiler.intensity(Self.cx3Draft, Self.cx3Hidden, at: [x, y])
                let wantedClass: String = Self.plainClass(wanted, threshold: 20, cap: 34)
                #expect(wantedClass == Self.plainClass(other, threshold: 20, cap: 34), "cell \(x), \(y)")
                #expect(wanted == Self.plainIntensity([[0, 0], [2, 0]], Self.cx3Draft.target, wave: 3, cell: [x, y]))
                if wantedClass == "l" { lit.append([x, y]) }
            }
        }
        #expect(lit == [[1, 1], [2, 1]], "lit at (1, 1) and (2, 1), dark at the other five")
        for offset in 0..<7 {
            #expect(Compiler.repair(Self.cx3Draft, competitor: Self.cx3Hidden, mostSpots: 12, dormant: true,
                                    offset: offset) == nil)
            #expect(throws: CurriculumRejection(reason: "ambiguous")) {
                _ = try Compiler.repaired(Self.cx3Draft, mostSpots: 12, dormant: true, offset: offset).get()
            }
        }
        #expect(Compiler.screen(Self.cx3Full) == Self.cx3Hidden)
        #expect(Compiler.repair(Self.cx3Full, competitor: Self.cx3Hidden, mostSpots: 12, dormant: true,
                                offset: 0) == nil)
        #expect(throws: CurriculumRejection(reason: "ambiguous")) {
            _ = try Compiler.repaired(Self.cx3Full, mostSpots: 12, dormant: true, offset: 0).get()
        }
        let level: Level = try Compiler.level(from: Self.cx3Full, id: "io-key", budget: 12)
        let witness: OrchardWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 2 && witness.moveCount == 9 && witness.target == Self.cx3Full.target)
        #expect(Self.bruteSolutions(level) == [Self.cx3Hidden, Self.cx3Full.target])
        #expect(Self.plainDistance(level.startSetting, Self.cx3Full.target) == 9, "the hidden target is 9 away")
        #expect(Self.plainDistance(level.startSetting, Self.cx3Hidden) == 12)
    }

    // MARK: Images and the geometry key (T-R03G1503-011, 012)

    /// The 8 authored recipes of at most 2 turnable emitters and 2 started drafts of the 2-turnable shapes.
    static func keyedRecipes() throws -> [OrchardRecipe] {
        var result: [OrchardRecipe] = Array(Manifest.standardAuthored[0..<8])
        for band in [2, 3] {
            var found: OrchardRecipe? = nil
            for draw in 0..<50 where found == nil {
                found = Self.startedDraft(Manifest.standard.shapes[band], index: 110_000 + band * 100 + draw)
            }
            result.append(try #require(found))
        }
        return result
    }

    @Test func everyImageAndEmitterOrderKeepTheSolutions() throws {
        let recipes: [OrchardRecipe] = try Self.keyedRecipes()
        #expect(recipes.count == 10)
        for index in 0..<recipes.count {
            let source: OrchardRecipe = recipes[index]
            let level: Level = try Compiler.level(from: source, id: "io-key", budget: 60)
            let expected: OrchardWitness = try #require(try Self.solved(level))
            let key: String = Compiler.geometryKey(source)
            var images: [OrchardRecipe] = []
            for image in 0..<8 { images.append(Self.imaged(source, image: image)) }
            images.append(Self.reversed(source))
            for image in images {
                let imageLevel: Level = try Compiler.level(from: image, id: "io-key", budget: 60)
                let found: OrchardWitness = try #require(try Self.solved(imageLevel))
                #expect(found.solutionCount == expected.solutionCount && found.moveCount == expected.moveCount,
                        "recipe \(index)")
                #expect(Compiler.geometryKey(image) == key, "recipe \(index)")
            }
        }
    }

    @Test func geometryKeyUnderImagesAndChanges() throws {
        let source: OrchardRecipe = Self.cx2
        let plain: Compiler.KeyText = Compiler.keyText(source, image: 0)
        #expect(plain == Compiler.KeyText(emitters: [[0, 3, 6, 1, 0], [0, 3, 7, 1, 2]], spots: [[0, 5, 0], [3, 5, 1]],
                                          thresholds: [24, 24], wave: 1))
        let mirror: Compiler.KeyText = Compiler.keyText(source, image: 1)
        #expect(mirror == Compiler.KeyText(emitters: [[0, 3, 6, 2, 0], [0, 3, 7, 2, 2]],
                                           spots: [[0, 5, 1], [3, 5, 0]], thresholds: [24, 24], wave: 1))
        var least: String = CanonicalJSON.fingerprint(plain)
        for image in 1..<8 { least = min(least, CanonicalJSON.fingerprint(Compiler.keyText(source, image: image))) }
        let key: String = Compiler.geometryKey(source)
        #expect(key.count == 64 && key == least)
        // Equal: start, slack (so budget), idea, note, a larger grid, a translation.
        let moved: OrchardSetting = OrchardSetting(powers: [1, 1], phases: [0, 0])
        #expect(Compiler.geometryKey(Self.retagged(source, start: moved, slack: 9, idea: nil, note: nil)) == key)
        #expect(Compiler.geometryKey(Self.retagged(source, width: 8, height: 8, idea: nil, note: nil)) == key)
        #expect(Compiler.geometryKey(Self.imaged(source, image: 0, dx: 2, dy: 1)) == key)
        // Different: a moved spot, a growth flag, a threshold, the wave number, a pin, a target phase, an emitter.
        var changed: [OrchardRecipe] = []
        changed.append(Self.retagged(source, spotCells: [[0, 4], [3, 5]], idea: nil, note: nil))
        changed.append(Self.retagged(source, growth: [true, true], idea: nil, note: nil))
        changed.append(Self.retagged(source, threshold: 20, idea: nil, note: nil))
        changed.append(Self.retagged(source, wave: 2, idea: nil, note: nil))
        changed.append(Self.retagged(source, pinned: [1], idea: nil, note: nil))
        changed.append(Self.retagged(source, target: OrchardSetting(powers: [3, 3], phases: [6, 8]), idea: nil,
                                     note: nil))
        changed.append(Self.retagged(source, emitters: [[1, 0], [2, 2]], idea: nil, note: nil))
        for recipe in changed { #expect(Compiler.geometryKey(recipe) != key) }
    }

    // MARK: Acceptance (T-R03G1503-004)

    @Test func everyAcceptanceVerdictFromARealLevel() throws {
        let source: OrchardRecipe = Manifest.standardAuthored[0]
        let level: Level = try Compiler.level(from: source, id: "io-key", budget: 60)
        let target: OrchardSetting = source.target
        let witness: OrchardWitness = try Compiler.accept(level, target: target, moves: 1...27, slack: 4).get()
        #expect(witness.target == target && witness.moveCount == 4 && witness.isUnique)
        #expect(witness.contrast != nil && witness.certificate != nil)
        let final: Level = try #require(Compiler.rebudgeted(level, budget: witness.moveCount + 4))
        #expect(final.budget == 8 && InterferenceOrchardReplay.verify(final, witness: witness))
        #expect(Self.outcome(Compiler.accept(level, target: source.start, moves: 1...27, slack: 4)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 5...27, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: 57)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: -4)) == "unverified")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: 4, budget: 0)) ==
                "invalidLevel")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: 4, budget: 1)) ==
                "undecided")
        let hidden: Level = try Compiler.level(from: Self.cx3Full, id: "io-key", budget: 60)
        #expect(Self.outcome(Compiler.accept(hidden, target: Self.cx3Full.target, moves: 1...27, slack: 4)) ==
                "ambiguous")
        // "trivial" and "unsolvable" need a level whose start solves or whose target does not: the level refuses the
        // first and the pre-solve "targetFails" check catches the second, so no real candidate reaches them.
        #expect(Compiler.targetRejection(Self.retagged(source, target: source.start, idea: nil, note: nil)) ==
                CurriculumRejection(reason: "targetFails"))
        #expect(Compiler.targetRejection(source) == nil)
    }

    // MARK: Ideas (T-R03G1503-016)

    @Test func ideasPerLevelAndTheirIntroduction() throws {
        let authored: [OrchardRecipe] = Manifest.standardAuthored
        for index in 0..<authored.count {
            let recipe: OrchardRecipe = authored[index]
            let level: Level = try Compiler.level(from: recipe, id: "io-key", budget: 60)
            let witness: OrchardWitness = try #require(try Self.solved(level))
            let ideas: Set<OrchardIdea> = Compiler.ideas(level, witness: witness)
            let idea: OrchardIdea = try #require(recipe.idea)
            #expect(ideas.contains(idea) && ideas.contains(.light), "authored \(index + 1) uses \(idea)")
            #expect(Compiler.isTaught(ideas, band: index / 2), "authored \(index + 1) within its band")
            // Restated from the level and the witness.
            #expect(ideas.contains(.pinned) == !level.pinned.isEmpty)
            #expect(ideas.contains(.pair) == (level.turnableEmitters.count >= 2))
            #expect(ideas.contains(.trio) == (level.turnableEmitters.count >= 3))
            #expect(ideas.contains(.dormant) == level.growth.contains(false))
            #expect(ideas.contains(.crowd) == (level.spotCells.count >= 6))
            var powerTurn: Bool = false
            for move in witness.moves where move.control % 2 == 0 { powerTurn = true }
            #expect(ideas.contains(.power) == powerTurn)
        }
        let first: Level = try Compiler.level(from: authored[0], id: "io-key", budget: 60)
        #expect(Compiler.ideas(first, witness: try #require(try Self.solved(first))) == [.light])
        let second: Level = try Compiler.level(from: authored[1], id: "io-key", budget: 60)
        #expect(Compiler.ideas(second, witness: try #require(try Self.solved(second))) == [.light, .wrap],
                "phase 0 turned down to 11")
        let bands: [OrchardIdea: Int] = [.light: 0, .wrap: 0, .power: 1, .pinned: 1, .pair: 2, .dormant: 2,
                                         .scorch: 3, .wake: 3, .trio: 4, .crowd: 4]
        for idea in OrchardIdea.allCases { #expect(Compiler.introduction(of: idea) == bands[idea], "\(idea)") }
        #expect(!Compiler.isTaught([.light, .scorch], band: 2) && Compiler.isTaught([.light, .scorch], band: 3))
        #expect(!Compiler.isTaught([.crowd], band: 3) && Compiler.isTaught([.crowd], band: 4))
    }

    @Test func authoredChecks() throws {
        let authored: [OrchardRecipe] = Manifest.standardAuthored
        let turns: [Int] = [4, 3, 4, 4, 8, 5, 8, 7, 11, 16]
        for index in 0..<authored.count {
            var seen: Set<String> = []
            let checked: InterferenceOrchardCompiler.Accepted = try Compiler.checkAuthored(
                authored[index], index: index, band: index / 2, seen: &seen)
            #expect(checked.witness.moveCount == turns[index] && checked.witness.target == authored[index].target)
            #expect(checked.repairs == 0 && checked.slot == index % 2 && checked.attempt == 0)
            #expect(seen.count == 2)
        }
        var other: Set<String> = []
        #expect(throws: OrchardCurriculumError.recipe(index: 2, reason: "untaught")) {
            _ = try Compiler.checkAuthored(authored[2], index: 2, band: 0, seen: &other)
        }
        #expect(other.isEmpty)
        try Compiler.checkAuthored(authored[0], index: 0, band: 0, seen: &other)
        #expect(throws: OrchardCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(authored[0], index: 1, band: 0, seen: &other)
        }
        let longBudget: OrchardRecipe = Self.retagged(authored[0], slack: 57, idea: .light, note: "Too long.")
        #expect(throws: OrchardCurriculumError.recipe(index: 1, reason: "overBudget")) {
            _ = try Compiler.checkAuthored(longBudget, index: 1, band: 0, seen: &other)
        }
        let solvedStart: OrchardRecipe = Self.retagged(authored[0], start: authored[0].target, idea: .light,
                                                       note: "Already solved.")
        #expect(throws: OrchardCurriculumError.recipe(index: 1, reason: "r3-g15.startSolved")) {
            _ = try Compiler.checkAuthored(solvedStart, index: 1, band: 0, seen: &other)
        }
        let wrongTarget: OrchardRecipe = Self.retagged(authored[0], target: OrchardSetting(powers: [3], phases: [10]),
                                                       idea: .light, note: "Wrong target.")
        #expect(throws: OrchardCurriculumError.recipe(index: 1, reason: "targetFails")) {
            _ = try Compiler.checkAuthored(wrongTarget, index: 1, band: 0, seen: &other)
        }
        #expect(throws: OrchardCurriculumError.recipe(index: 1, reason: "ambiguous")) {
            _ = try Compiler.checkAuthored(Self.cx3Full, index: 1, band: 4, seen: &other)
        }
    }

    // MARK: Compilation (T-R03G1503-004, 019)

    @Test func smallManifestCompilesBandByBand() throws {
        let manifest: Manifest = try Self.smallManifest()
        var entries: [OrchardCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part: (entries: [OrchardCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == 20, "band \(band)")
            if band == 0 { #expect(try Compiler.compileBand(manifest, band: band) == part.entries) }
            // The report: every key a named reason; the rejections are exactly the attempts before acceptance.
            var attempts: Int = 0
            for entry in part.entries where !entry.authored { attempts += entry.attempt }
            var counted: Int = 0
            for (reason, count) in part.rejections {
                #expect(Self.reasons.contains(reason), "reason \(reason)")
                #expect(count >= 1)
                counted += count
            }
            #expect(counted == attempts, "band \(band): rejections sum to the rejected attempts")
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { rejections[reason, default: 0] += count }
        }
        let catalog: InterferenceOrchardCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries && catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        let palettes: Set<String> = Set(Compiler.varietySpec.palettes)
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(Compiler.varietySpec, seed: manifest.seed,
                                                                           bands: 5, perBand: 20)
        var keys: Set<String> = []
        var slots: [Set<Int>] = Array(repeating: [], count: 5)
        for index in 0..<entries.count {
            let entry: OrchardCurriculumEntry = entries[index]
            #expect(entry.index == index && entry.band == index / 20)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "io", index: index))
            #expect(entry.level.id == "io-" + String(format: "%03d", index + 1))
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
            #expect(entry.authored == (index % 20 < 2))
            #expect(entry.moveCount == entry.turns.count && entry.solutionCount == 1)
            #expect(palettes.contains(entry.palette))
            #expect(entry.palette == varieties[index].paletteID && entry.variety == varieties[index].values)
            if entry.level.settingCount <= 2_304 {
                #expect(Self.bruteSolutions(entry.level) == [entry.target], "brute force, \(entry.level.id)")
            }
            if entry.authored {
                let authored: OrchardRecipe = Manifest.standardAuthored[entry.band * 2 + index % 20]
                #expect(entry.idea == authored.idea && entry.note == authored.note)
                #expect(entry.level.startSetting == authored.start && entry.target == authored.target)
                #expect(entry.level.budget == entry.moveCount + authored.slack)
                #expect(entry.slot == index % 20 && entry.attempt == 0 && entry.repairs == 0)
            } else {
                let shape: OrchardBandShape = manifest.shapes[entry.band]
                #expect(entry.idea == nil && entry.note == nil)
                #expect(entry.level.budget == entry.moveCount + 4 && entry.level.budget <= 60)
                #expect(shape.moves.contains(entry.moveCount))
                #expect(entry.slot >= 2 && entry.slot < 20 && entry.attempt >= 0 && entry.attempt < 300)
                #expect((0...8).contains(entry.repairs))
                #expect(entry.level.spotCells.count <= shape.mostSpots)
                #expect(entry.level.spotCells.count == shape.spots + entry.repairs, "one spot per repair round")
                #expect(shape.emitters.contains(entry.level.emitterCells.count))
                let fresh: Bool = slots[entry.band].insert(entry.slot).inserted
                #expect(fresh, "slots distinct in band \(entry.band)")
                if index % 20 >= 3 { #expect(entries[index - 1].moveCount <= entry.moveCount, "generated order") }
                for power in entry.target.powers { #expect(power >= 1, "no silent emitter") }
            }
            let witness: OrchardWitness = OrchardWitness(
                target: entry.target, moves: entry.turns, changedEntries: 0, solutionCount: entry.solutionCount,
                work: entry.work, contrast: entry.contrast, certificate: nil, contradictsFlag: false)
            #expect(InterferenceOrchardReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
            #expect(Compiler.isTaught(Compiler.ideas(entry.level, witness: witness), band: entry.band))
            #expect(Compiler.screen(Compiler.recipe(of: entry)) == nil, "\(entry.level.id)")
            keys.insert(Compiler.geometryKey(Compiler.recipe(of: entry)))
        }
        #expect(keys.count == 100)
        // compileSlot: every generated slot of the first band equals its stored entry once placed at its index.
        let first: [OrchardCurriculumEntry] = Array(entries[0..<20])
        for slot in 2..<20 {
            var seen: Set<String> = []
            for entry in first where entry.authored || entry.slot < slot {
                for text in Compiler.seenKeys(of: entry) { seen.insert(text) }
            }
            let found: OrchardCurriculumEntry = try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: seen)
            var match: OrchardCurriculumEntry? = nil
            for entry in first where !entry.authored && entry.slot == slot { match = entry }
            let stored: OrchardCurriculumEntry = try #require(match, "slot \(slot) is stored")
            #expect(found.index == slot && found.slot == slot && found.attempt == stored.attempt)
            #expect(found.target == stored.target && found.turns == stored.turns && found.work == stored.work)
            #expect(found.repairs == stored.repairs && found.contrast == stored.contrast)
            #expect(found.level.budget == stored.level.budget)
            #expect(try Compiler.placed(found, manifest: manifest, index: stored.index) == stored, "slot \(slot)")
        }
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    @Test func authoredFailureAndTheCrossBandDuplicate() throws {
        var failing: [OrchardRecipe] = Manifest.standardAuthored
        failing[2] = Self.retagged(Self.cx3Full, idea: .power, note: "A hidden target.")
        let first: Manifest = try Self.smallManifest(authored: failing)
        #expect(throws: OrchardCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }
        #expect(throws: OrchardCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }
        #expect(throws: OrchardCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 1, seen: [])
        }
        #expect(throws: OrchardCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 20, seen: [])
        }
        // A mirrored copy of band 2's first authored recipe opens band 5: the same orchard twice.
        let source: OrchardRecipe = Manifest.standardAuthored[2]
        let copy: OrchardRecipe = Self.retagged(Self.imaged(source, image: 1), idea: .trio, note: "Its mirror image.")
        let copyLevel: Level = try Compiler.level(from: copy, id: "io-key", budget: 60)
        let sourceLevel: Level = try Compiler.level(from: source, id: "io-key", budget: 60)
        #expect(copyLevel.fingerprint != sourceLevel.fingerprint)
        #expect(Compiler.geometryKey(copy) == Compiler.geometryKey(source), "the image is the same orchard")
        var authored: [OrchardRecipe] = Manifest.standardAuthored
        authored[8] = copy
        let manifest: Manifest = try Self.smallManifest(authored: authored)
        #expect(throws: OrchardCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }

    @Test func theCandidateStepReportsOnlyNamedReasons() throws {
        let shape: OrchardBandShape = Self.smallShapes[2]
        var counts: [String: Int] = [:]
        var accepted: Int = 0
        for draw in 0..<60 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                index: UInt64(130_000 + draw)))
            switch Compiler.candidate(shape, band: 2, random: &random, seen: []) {
            case .success(let found):
                accepted += 1
                #expect(found.order == found.value.witness.moveCount && found.value.witness.isUnique)
                #expect(found.key == Compiler.geometryKey(found.value.recipe))
                #expect(found.value.repairs >= 0 && found.value.repairs <= Compiler.maxRepairs)
                var again: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                   index: UInt64(130_000 + draw)))
                let seen: Set<String> = [found.key]
                #expect(throws: CurriculumRejection(reason: "duplicate")) {
                    _ = try Compiler.candidate(shape, band: 2, random: &again, seen: seen).get()
                }
            case .failure(let rejection):
                #expect(Self.reasons.contains(rejection.reason), "reason \(rejection.reason)")
                counts[rejection.reason, default: 0] += 1
            }
        }
        var total: Int = accepted
        for (_, count) in counts { total += count }
        #expect(total == 60 && accepted >= 1)
        print("PROBE compiler-candidate accepted \(accepted) rejections \(counts)")
    }
}
