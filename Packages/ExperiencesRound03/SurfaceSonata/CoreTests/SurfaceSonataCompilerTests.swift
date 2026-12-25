// SurfaceSonataCompilerTests — feature R03-G14-03 T-R03G1403-009, 016, 021 (unit part) and 024 (agent C) (spec
// clarifications 2 … 5, clarify Q1 … Q3, §Ideas, §Counterexamples; research D2 … D5; contracts/curriculum.md
// §Tests). The compiler's exact level of a recipe; generation from every standard band shape with every rule restated
// and checked independently (the draw order replayed by a plain generator written here, heights by the plain cosine
// sum, rolls by a plain neighbour loop) and its determinism; `crowded`; the screen against the solver's count on
// seeded drafts of 1, 2 and 3 turnable patches and the three counterexamples; the aimed repair and the repair loop;
// the three spec counterexamples with the spec's numbers; the reflection and a patch reordering of three levels
// against the solver; the geometry key; every acceptance verdict a real level reaches; the ideas of one level per idea
// and their introduction; the authored checks; and the compilation of a small five-band manifest (the catalog equals
// its bands, ids, budgets, worlds, slots, brute-force uniqueness, `compileSlot` per generated slot of its first band)
// with its authored and cross-band refusals.
//
// The expectations are restated from the rules, not from the compiler: heights as Σ amplitude · C[(f · x + 2p) mod 24]
// over the shared table, rolls by their own neighbour loop, cradles by their own ring arithmetic, uniqueness by brute
// force over every setting with `physicalJudge`. The counterexample numbers are the spec's (reproduced on the
// specify-time exact model). The screen is compared with the solver on 40 seeded drafts of 1 and of 2 turnable
// patches but on 6 drafts of 3 turnable patches: a three-patch solve with its certificate costs about 2.5 s in the
// debug build, so 6 keep the case near 15 s. The small manifest's five shapes have 1 turnable patch each and differ
// in (patches, pinned, bead counts) so that no geometry key repeats across its bands; its authored recipes are the 10
// standard ones (the authored check never consults the shape). Seeds derive from one fixed constant
// (`SeedDerivation`); no clock, no system random source. Loops, not nested closure literals, build the expectations.
// Search work is printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SurfaceSonataCore

@Suite struct SurfaceSonataCompilerTests {
    typealias Compiler = SurfaceSonataCompiler
    typealias Level = SurfaceSonataLevel
    typealias Membrane = SurfaceSonataMembrane
    typealias Manifest = SonataCurriculumManifest

    /// The seed every draw of this suite derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x5353_434F_4D50_494C, label: "ss-compiler-tests")

    // MARK: Building blocks

    /// A recipe from flat parts; `beads` lists (bead, cradle start, cradle length).
    static func recipe(amplitudes: [Int], pinned: [Int] = [], targetF: [Int], targetP: [Int],
                       beads: [(Int, Int, Int)], startF: [Int], startP: [Int], slack: Int = 4,
                       idea: SonataIdea? = .settle, note: String? = "A test recipe.") -> SonataRecipe {
        var samples: [Int] = []
        var starts: [Int] = []
        var lengths: [Int] = []
        for bead in beads {
            samples.append(bead.0)
            starts.append(bead.1)
            lengths.append(bead.2)
        }
        return SonataRecipe(amplitudes: amplitudes, pinned: pinned,
                            target: SonataSetting(frequencies: targetF, phases: targetP), beads: samples,
                            cradleStarts: starts, cradleLengths: lengths,
                            start: SonataSetting(frequencies: startF, phases: startP), slack: slack, idea: idea,
                            note: note)
    }

    /// `recipe` with another target, start, slack, idea and/or note.
    static func retagged(_ recipe: SonataRecipe, target: SonataSetting? = nil, start: SonataSetting? = nil,
                         slack: Int? = nil, idea: SonataIdea?, note: String?) -> SonataRecipe {
        SonataRecipe(amplitudes: recipe.amplitudes, pinned: recipe.pinned, target: target ?? recipe.target,
                     beads: recipe.beads, cradleStarts: recipe.cradleStarts, cradleLengths: recipe.cradleLengths,
                     start: start ?? recipe.start, slack: slack ?? recipe.slack, idea: idea, note: note)
    }

    /// The witness of a `solved` or `trivial` result; nil otherwise.
    static func witness(_ result: SonataSolverResult) -> SonataWitness? {
        switch result {
        case .solved(let found), .trivial(let found): found
        default: nil
        }
    }

    /// The rejection key of an acceptance, or "accepted".
    static func outcome(_ result: Result<SonataWitness, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The solve of `level` from its start with the default budget; nil when no witness.
    static func solved(_ level: Level) throws -> SonataWitness? {
        witness(try SurfaceSonataSolver.solve(level))
    }

    // MARK: Plain evaluation (own arithmetic)

    /// The 24 heights Σ amplitude · C[(frequency · x + 2 · phase) mod 24] over the shared table.
    static func plainHeights(_ amplitudes: [Int], _ frequencies: [Int], _ phases: [Int]) -> [Int] {
        let table: [Int] = Membrane.table
        var result: [Int] = []
        for sample in 0..<24 {
            var sum: Int = 0
            for patch in 0..<amplitudes.count {
                sum += amplitudes[patch] * table[(frequencies[patch] * sample + 2 * phases[patch]) % 24]
            }
            result.append(sum)
        }
        return result
    }

    /// Where a bead started at `start` comes to rest on `heights` by strict steepest descent, and whether it teeters
    /// (both neighbours lower by the same amount); its own neighbour loop.
    static func plainRoll(_ heights: [Int], _ start: Int) -> (rest: Int, teeters: Bool) {
        var here: Int = start
        while true {
            let left: Int = (here + 23) % 24
            let right: Int = (here + 1) % 24
            let value: Int = heights[here]
            let leftLower: Bool = heights[left] < value
            let rightLower: Bool = heights[right] < value
            if !leftLower && !rightLower { return (rest: here, teeters: false) }
            if leftLower && rightLower && heights[left] == heights[right] { return (rest: here, teeters: true) }
            here = leftLower && (!rightLower || heights[left] < heights[right]) ? left : right
        }
    }

    /// The plain rest map of `heights`: nil where the roll teeters.
    static func plainRests(_ heights: [Int]) -> [Int?] {
        var result: [Int?] = []
        for sample in 0..<24 {
            let roll: (rest: Int, teeters: Bool) = plainRoll(heights, sample)
            result.append(roll.teeters ? nil : roll.rest)
        }
        return result
    }

    /// Whether `sample` lies in the cradle (start, length) by plain ring arithmetic.
    static func plainInCradle(_ sample: Int, start: Int, length: Int) -> Bool {
        ((sample - start) % 24 + 24) % 24 < length
    }

    /// Every setting of the turnable patches of `level` that `physicalJudge` solves, in solver entry order (first
    /// turnable patch slowest, frequency before phase), by brute force over all 48^m settings.
    static func bruteSolutions(_ level: Level) -> [SonataSetting] {
        let count: Int = level.turnablePatches.count
        var total: Int = 1
        for _ in 0..<count { total *= 48 }
        var values: [Int] = Array(repeating: 0, count: count)
        var found: [SonataSetting] = []
        for _ in 0..<total {
            if let setting = Membrane.setting(level, values: values),
               Membrane.physicalJudge(level, setting) == .solved {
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

    /// The plain turn distance between two settings: Σ |Δ frequency| + ring distance of the phases.
    static func plainDistance(_ from: SonataSetting, _ to: SonataSetting) -> Int {
        var total: Int = 0
        for patch in 0..<from.frequencies.count {
            total += abs(from.frequencies[patch] - to.frequencies[patch])
            let forward: Int = ((to.phases[patch] - from.phases[patch]) % 12 + 12) % 12
            total += min(forward, 12 - forward)
        }
        return total
    }

    /// The generation of the contract restated draw by draw: the draft (start = target) or "crowded", and the
    /// number of distinct settled rests at the target.
    static func plainDraft(_ shape: SonataBandShape,
                           random: inout SeededRandom) -> (draft: SonataRecipe?, reason: String?, distinct: Int) {
        let count: Int = random.int(shape.patches)
        let turnable: Int = shape.turnable
        var pool: [Int] = [1, 2, 3, 4]
        for index in 0..<turnable {
            let other: Int = random.int(index...3)
            let held: Int = pool[index]
            pool[index] = pool[other]
            pool[other] = held
        }
        var amplitudes: [Int] = []
        for index in 0..<turnable { amplitudes.append(pool[index]) }
        for _ in turnable..<count { amplitudes.append(random.int(1...4)) }
        var frequencies: [Int] = []
        var phases: [Int] = []
        for _ in 0..<count {
            frequencies.append(random.int(1...4))
            phases.append(random.int(0...11))
        }
        let restOf: [Int?] = plainRests(plainHeights(amplitudes, frequencies, phases))
        var settled: Set<Int> = []
        for rest in restOf { if let rest { settled.insert(rest) } }
        var beads: [Int] = []
        var used: Set<Int> = []
        for _ in 0..<shape.beads {
            var eligible: [Int] = []
            for sample in 0..<24 {
                if beads.contains(sample) { continue }
                guard let rest = restOf[sample], !used.contains(rest) else { continue }
                eligible.append(sample)
            }
            if eligible.isEmpty { return (draft: nil, reason: "crowded", distinct: settled.count) }
            let chosen: Int = eligible[random.int(0...(eligible.count - 1))]
            beads.append(chosen)
            if let rest = restOf[chosen] { used.insert(rest) }
        }
        beads.sort()
        var starts: [Int] = []
        var lengths: [Int] = []
        for bead in beads {
            let rest: Int = restOf[bead] ?? 0
            let length: Int = random.int(shape.cradleLengths)
            let offset: Int = random.int(0...(length - 1))
            starts.append(((rest - offset) % 24 + 24) % 24)
            lengths.append(length)
        }
        var pinned: [Int] = []
        for patch in turnable..<count { pinned.append(patch) }
        let target: SonataSetting = SonataSetting(frequencies: frequencies, phases: phases)
        let draft: SonataRecipe = SonataRecipe(amplitudes: amplitudes, pinned: pinned, target: target, beads: beads,
                                               cradleStarts: starts, cradleLengths: lengths, start: target,
                                               slack: shape.slack, idea: nil, note: nil)
        return (draft: draft, reason: nil, distinct: settled.count)
    }

    // MARK: Images

    /// `recipe` reflected x → −x: phases (12 − p) mod 12, beads (24 − b) mod 24, cradles ((25 − s − L) mod 24, L),
    /// the beads re-sorted with their cradles.
    static func reflected(_ recipe: SonataRecipe, idea: SonataIdea? = .settle,
                          note: String? = "A mirror image.") -> SonataRecipe {
        var triples: [(Int, Int, Int)] = []
        for index in 0..<recipe.beads.count {
            let length: Int = recipe.cradleLengths[index]
            triples.append(((24 - recipe.beads[index]) % 24,
                            ((25 - recipe.cradleStarts[index] - length) % 24 + 24) % 24, length))
        }
        triples.sort { (left: (Int, Int, Int), right: (Int, Int, Int)) -> Bool in left.0 < right.0 }
        var targetP: [Int] = []
        var startP: [Int] = []
        for phase in recipe.target.phases { targetP.append((12 - phase) % 12) }
        for phase in recipe.start.phases { startP.append((12 - phase) % 12) }
        return Self.recipe(amplitudes: recipe.amplitudes, pinned: recipe.pinned, targetF: recipe.target.frequencies,
                           targetP: targetP, beads: triples, startF: recipe.start.frequencies, startP: startP,
                           slack: recipe.slack, idea: idea, note: note)
    }

    /// `recipe` with its patches listed in reverse order (pins renumbered).
    static func reversed(_ recipe: SonataRecipe) -> SonataRecipe {
        let count: Int = recipe.amplitudes.count
        var pinned: [Int] = []
        for patch in recipe.pinned { pinned.append(count - 1 - patch) }
        var triples: [(Int, Int, Int)] = []
        for index in 0..<recipe.beads.count {
            triples.append((recipe.beads[index], recipe.cradleStarts[index], recipe.cradleLengths[index]))
        }
        return Self.recipe(amplitudes: Array(recipe.amplitudes.reversed()), pinned: pinned.sorted(),
                           targetF: Array(recipe.target.frequencies.reversed()),
                           targetP: Array(recipe.target.phases.reversed()), beads: triples,
                           startF: Array(recipe.start.frequencies.reversed()),
                           startP: Array(recipe.start.phases.reversed()), slack: recipe.slack, idea: recipe.idea,
                           note: recipe.note)
    }

    // MARK: Counterexamples (spec §Counterexamples)

    /// Counterexample 1: the twin (amplitudes [2, 2], both turnable); budget 12 = 3 moves + slack 9.
    static let cx1: SonataRecipe = recipe(
        amplitudes: [2, 2], targetF: [1, 3], targetP: [2, 7],
        beads: [(0, 0, 1), (3, 7, 1), (8, 8, 1), (12, 15, 1)], startF: [2, 3], startP: [4, 7], slack: 9,
        note: "A twin no bead can rescue.")

    /// Counterexample 2, the generated band-3 level; budget 8 = 5 moves + slack 3.
    static let cx2: SonataRecipe = recipe(
        amplitudes: [3, 1], targetF: [3, 4], targetP: [2, 6], beads: [(6, 2, 1), (12, 11, 1), (22, 18, 1)],
        startF: [4, 4], startP: [1, 9], slack: 3, idea: .pair, note: "The original.")

    /// Counterexample 2, its copy reflected x → −x with the two patches swapped.
    static let cx2Copy: SonataRecipe = recipe(
        amplitudes: [1, 3], targetF: [4, 3], targetP: [6, 10], beads: [(2, 6, 1), (12, 13, 1), (18, 22, 1)],
        startF: [4, 4], startP: [3, 11], slack: 3, idea: .pair, note: "The reflected, swapped copy.")

    /// Counterexample 3: the hidden target; budget 12 (slack 7 over the hidden target's 5 turns).
    static let cx3: SonataRecipe = recipe(
        amplitudes: [1, 4], targetF: [1, 3], targetP: [7, 3], beads: [(0, 2, 1), (7, 10, 1), (14, 18, 1)],
        startF: [1, 2], startP: [9, 1], slack: 7, idea: .stop, note: "A hidden target.")

    /// The two settings counterexample 3 cannot tell from its target.
    static let cx3Hidden: [SonataSetting] = [SonataSetting(frequencies: [2, 3], phases: [2, 3]),
                                             SonataSetting(frequencies: [4, 3], phases: [10, 3])]

    // MARK: Small manifest

    /// The small manifest's five shapes: 1 turnable patch each; (patches, pinned, beads … most beads) (1, 0, 1 … 2),
    /// (2, 1, 2 … 2), (3, 2, 2 … 3), (2, 1, 3 … 4), (1, 0, 3 … 4), so no key class repeats across bands (the authored
    /// classes of bands 1 and 2 are those of the first two shapes); moves 1 … 9, slack 4, attempts 300, cumulative
    /// ideas; cradle lengths 1 … 2 in band 4 only.
    static var smallShapes: [SonataBandShape] {
        let patches: [ClosedRange<Int>] = [1...1, 2...2, 3...3, 2...2, 1...1]
        let beads: [Int] = [1, 2, 2, 3, 3]
        let mostBeads: [Int] = [2, 2, 3, 4, 4]
        let shifts: [Int] = [0, 3, 3, 3, 3]
        let lengths: [ClosedRange<Int>] = [1...1, 1...1, 1...1, 1...2, 1...1]
        let added: [[SonataIdea]] = [[.settle, .wrap], [.stop, .pinned], [.pair, .chorus], [.wide, .teeter],
                                     [.trio, .clash]]
        var ideas: Set<SonataIdea> = []
        var result: [SonataBandShape] = []
        for band in 0..<5 {
            for idea in added[band] { ideas.insert(idea) }
            result.append(SonataBandShape(name: "small-\(band + 1)", patches: patches[band], turnable: 1,
                                          beads: beads[band], mostBeads: mostBeads[band],
                                          cradleLengths: lengths[band], frequencyShift: shifts[band], moves: 1...9,
                                          slack: 4, ideas: ideas, attempts: 300))
        }
        return result
    }

    /// The small manifest with `authored` (default: the 10 standard authored recipes).
    static func smallManifest(authored: [SonataRecipe]? = nil) throws -> Manifest {
        try Manifest(id: "ss-small-test", seed: seed, shapes: smallShapes,
                     authored: authored ?? Manifest.standardAuthored)
    }

    // MARK: Level of a recipe (T-R03G1403-009)

    @Test func levelOfARecipeIsExact() throws {
        var recipes: [SonataRecipe] = Manifest.standardAuthored
        for band in 0..<5 {
            let shape: SonataBandShape = Manifest.standard.shapes[band]
            var found: SonataRecipe? = nil
            for draw in 0..<50 where found == nil {
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                    index: UInt64(band * 100 + draw)))
                guard case .success(let draft) = Compiler.generate(shape, random: &random) else { continue }
                found = Compiler.started(draft, moves: 1...27, frequencyShift: shape.frequencyShift, random: &random)
            }
            recipes.append(try #require(found, "a started draft of band \(band + 1)"))
        }
        #expect(recipes.count == 15)
        for index in 0..<recipes.count {
            let recipe: SonataRecipe = recipes[index]
            let level: Level = try Compiler.level(from: recipe, id: "ss-test", budget: 59)
            #expect(level.id == "ss-test" && level.budget == 59 && level.version == 1 && !level.certifiedImpossible)
            #expect(level.amplitudes == recipe.amplitudes && level.pinned == recipe.pinned, "recipe \(index)")
            #expect(level.frequencies == recipe.start.frequencies && level.phases == recipe.start.phases)
            #expect(level.beads == recipe.beads && level.cradleStarts == recipe.cradleStarts)
            #expect(level.cradleLengths == recipe.cradleLengths)
            #expect(level.startSetting != recipe.target, "start, not target")
            let other: SonataRecipe = Self.retagged(recipe, target: recipe.start, idea: nil, note: nil)
            #expect(try Compiler.level(from: other, id: "ss-test", budget: 59) == level, "the target is not read")
            // Heights and rests as the membrane reads them.
            for setting in [recipe.start, recipe.target] {
                let heights: [Int] = Membrane.heights(level, setting)
                #expect(Compiler.heights(recipe, setting) == heights)
                #expect(heights == Self.plainHeights(recipe.amplitudes, setting.frequencies, setting.phases))
                #expect(Compiler.rests(recipe, setting) == CyclicProfile.rests(heights))
                #expect(Compiler.rests(recipe, setting) == Self.plainRests(heights))
            }
        }
    }

    @Test func levelRefusalsPassThrough() {
        do {
            _ = try Compiler.level(from: Manifest.standardAuthored[0], id: "ss-test", budget: 61)
            Issue.record("budget 61 was accepted")
        } catch {
            #expect(error.code == .budget && error.reasonCode == "r3-g14.budget")
        }
        let solvedStart: SonataRecipe = Self.retagged(Manifest.standardAuthored[0],
                                                      start: Manifest.standardAuthored[0].target, idea: nil,
                                                      note: nil)
        do {
            _ = try Compiler.level(from: solvedStart, id: "ss-test", budget: 6)
            Issue.record("a start that solves was accepted")
        } catch {
            #expect(error.code == .startSolved)
        }
        #expect(Compiler.rests(Manifest.standardAuthored[0], SonataSetting(frequencies: [1, 2], phases: [0])) == [])
    }

    // MARK: Generation (T-R03G1403-009)

    @Test(arguments: 0..<5) func generationStaysInsideEveryStandardShape(band: Int) throws {
        let shape: SonataBandShape = Manifest.standard.shapes[band]
        var accepted: Int = 0
        for draw in 0..<20 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(band * 1_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            let result: Result<SonataRecipe, CurriculumRejection> = Compiler.generate(shape, random: &random)
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            let repeated: Result<SonataRecipe, CurriculumRejection> = Compiler.generate(shape, random: &again)
            #expect(repeated == result && again == random, "deterministic")
            var plain: SeededRandom = SeededRandom(seed: drawSeed)
            let restated: (draft: SonataRecipe?, reason: String?, distinct: Int) = Self.plainDraft(shape,
                                                                                                   random: &plain)
            #expect(plain == random, "the same draws in the same order, band \(band + 1) draw \(draw)")
            switch result {
            case .failure(let rejection):
                #expect(rejection.reason == "crowded" && restated.reason == "crowded")
                #expect(restated.distinct < shape.beads, "crowded only without enough settled rests")
            case .success(let draft):
                accepted += 1
                #expect(restated.draft == draft, "the draft restated")
                try Self.confirmDraft(draft, shape: shape)
            }
        }
        #expect(accepted >= 10, "band \(band + 1): \(accepted) of 20 drafts")
    }

    /// Every rule of a draft, restated.
    static func confirmDraft(_ draft: SonataRecipe, shape: SonataBandShape) throws {
        let count: Int = draft.amplitudes.count
        #expect(shape.patches.contains(count))
        var pins: [Int] = []
        for patch in shape.turnable..<count { pins.append(patch) }
        #expect(draft.pinned == pins)
        let free: [Int] = Array(draft.amplitudes[0..<shape.turnable])
        #expect(Set(free).count == free.count, "distinct turnable amplitudes")
        for amplitude in draft.amplitudes { #expect((1...4).contains(amplitude)) }
        for patch in 0..<count {
            #expect((1...4).contains(draft.target.frequencies[patch]) && (0...11).contains(draft.target.phases[patch]))
        }
        #expect(draft.start == draft.target && draft.slack == shape.slack && draft.idea == nil && draft.note == nil)
        #expect(draft.beads.count == shape.beads && draft.beads == draft.beads.sorted())
        #expect(Set(draft.beads).count == draft.beads.count)
        let heights: [Int] = Self.plainHeights(draft.amplitudes, draft.target.frequencies, draft.target.phases)
        var rests: Set<Int> = []
        for index in 0..<draft.beads.count {
            #expect(shape.cradleLengths.contains(draft.cradleLengths[index]))
            let roll: (rest: Int, teeters: Bool) = Self.plainRoll(heights, draft.beads[index])
            #expect(!roll.teeters, "bead \(draft.beads[index]) settles at the target")
            #expect(Self.plainInCradle(roll.rest, start: draft.cradleStarts[index],
                                       length: draft.cradleLengths[index]))
            rests.insert(roll.rest)
        }
        #expect(rests.count == draft.beads.count, "distinct rests")
        #expect(Compiler.targetRejection(draft) == nil, "the target solves")
    }

    @Test func aShapeThatCannotPlaceItsBeadsIsCrowded() throws {
        let shape: SonataBandShape = SonataBandShape(
            name: "crowded", patches: 1...1, turnable: 1, beads: 4, mostBeads: 4, cradleLengths: 1...1,
            frequencyShift: 3, moves: 1...9, slack: 4, ideas: [.settle], attempts: 10)
        var crowded: Int = 0
        var placed: Int = 0
        for draw in 0..<40 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(50_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            var plain: SeededRandom = SeededRandom(seed: drawSeed)
            let restated: (draft: SonataRecipe?, reason: String?, distinct: Int) = Self.plainDraft(shape,
                                                                                                   random: &plain)
            switch Compiler.generate(shape, random: &random) {
            case .failure(let rejection):
                crowded += 1
                #expect(rejection.reason == "crowded" && restated.distinct < 4)
            case .success(let draft):
                placed += 1
                #expect(restated.distinct >= 4 && restated.draft == draft)
            }
            #expect(plain == random)
        }
        #expect(crowded >= 1, "one patch rarely has four settled rests")
        print("PROBE compiler-crowded \(crowded) of 40, placed \(placed)")
    }

    // MARK: Screen (T-R03G1403-009)

    /// Band 1, 3 and 5 of the standard shapes: 1, 2 and 3 turnable patches; 40, 40 and 6 drafts.
    @Test(arguments: [0, 2, 4]) func screenAgreesWithTheSolver(band: Int) throws {
        let shape: SonataBandShape = Manifest.standard.shapes[band]
        let wanted: Int = band == 4 ? 6 : 40
        var checked: Int = 0
        var unique: Int = 0
        for draw in 0..<400 where checked < wanted {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                index: UInt64(70_000 + band * 1_000
                                                                                              + draw)))
            guard case .success(let draft) = Compiler.generate(shape, random: &random),
                  let recipe = Compiler.started(draft, moves: 1...27, frequencyShift: 3, random: &random) else {
                continue
            }
            let level: Level = try Compiler.level(from: recipe, id: "ss-key", budget: 60)
            let witness: SonataWitness = try #require(try Self.solved(level))
            let rival: SonataSetting? = Compiler.screen(recipe)
            #expect((rival == nil) == (witness.solutionCount == 1), "draw \(draw): \(witness.solutionCount)")
            if let rival {
                #expect(rival != recipe.target && Membrane.physicalJudge(level, rival) == .solved)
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
        #expect(Compiler.screen(Self.cx1) == SonataSetting(frequencies: [3, 1], phases: [7, 2]), "the swap")
        #expect(Compiler.screen(Self.cx2) == nil && Compiler.screen(Self.cx2Copy) == nil)
        let rival: SonataSetting = try #require(Compiler.screen(Self.cx3))
        let level: Level = try Compiler.level(from: Self.cx3, id: "ss-key", budget: 12)
        #expect(rival != Self.cx3.target && Membrane.physicalJudge(level, rival) == .solved)
        for recipe in Manifest.standardAuthored { #expect(Compiler.screen(recipe) == nil, "authored are unique") }
    }

    // MARK: Repair (T-R03G1403-016, 017)

    @Test func theAimedRepairSeparatesTheCompetitor() throws {
        let shape: SonataBandShape = Manifest.standard.shapes[3]
        var repairs: Int = 0
        var shrunk: Int = 0
        var added: Int = 0
        var settledLoops: Int = 0
        for draw in 0..<60 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                index: UInt64(90_000 + draw)))
            guard case .success(let draft) = Compiler.generate(shape, random: &random) else { continue }
            let offset: Int = draw % 24
            if case .success(let fixed) = Compiler.repaired(draft, mostBeads: shape.mostBeads, offset: offset) {
                #expect(Compiler.screen(fixed.recipe) == nil && (0...8).contains(fixed.rounds))
                settledLoops += 1
            }
            guard let rival = Compiler.screen(draft),
                  let fixed = Compiler.repair(draft, competitor: rival, mostBeads: shape.mostBeads,
                                              offset: offset) else { continue }
            repairs += 1
            #expect(Compiler.targetRejection(fixed) == nil, "the target still solves")
            #expect(fixed.target == draft.target && fixed.start == draft.start && fixed.slack == draft.slack)
            let rivalLevel: Level = try Compiler.build(fixed, setting: rival, id: "ss-key", budget: 60)
            #expect(Membrane.physicalJudge(rivalLevel, rival) != .solved, "the competitor no longer solves")
            #expect(fixed.beads == fixed.beads.sorted())
            let wanted: [Int?] = Self.plainRests(Self.plainHeights(draft.amplitudes, draft.target.frequencies,
                                                                   draft.target.phases))
            let other: [Int?] = Self.plainRests(Self.plainHeights(draft.amplitudes, rival.frequencies, rival.phases))
            if fixed.beads == draft.beads {
                // (a): exactly the first wide cradle whose bead the competitor moves became length 1 at its rest.
                shrunk += 1
                var first: Int? = nil
                for index in 0..<draft.beads.count where first == nil && draft.cradleLengths[index] > 1 {
                    if other[draft.beads[index]] != wanted[draft.beads[index]] { first = index }
                }
                let index: Int = try #require(first)
                var lengths: [Int] = draft.cradleLengths
                var starts: [Int] = draft.cradleStarts
                lengths[index] = 1
                starts[index] = try #require(wanted[draft.beads[index]])
                #expect(fixed.cradleLengths == lengths && fixed.cradleStarts == starts)
            } else {
                // (b): one bead added at the first separating sample from the offset.
                added += 1
                #expect(fixed.beads.count == draft.beads.count + 1 && fixed.beads.count <= shape.mostBeads)
                for index in 0..<draft.beads.count where draft.cradleLengths[index] > 1 {
                    #expect(other[draft.beads[index]] == wanted[draft.beads[index]], "no wide cradle to shrink")
                }
                var used: Set<Int> = []
                for bead in draft.beads { if let rest = wanted[bead] { used.insert(rest) } }
                var expected: Int? = nil
                for step in 0..<24 where expected == nil {
                    let sample: Int = (offset + step) % 24
                    guard !draft.beads.contains(sample), let rest = wanted[sample], !used.contains(rest),
                          other[sample] != rest else { continue }
                    expected = sample
                }
                let sample: Int = try #require(expected)
                let position: Int = try #require(fixed.beads.firstIndex(of: sample))
                #expect(fixed.cradleLengths[position] == 1 && fixed.cradleStarts[position] == wanted[sample])
            }
        }
        #expect(repairs >= 1 && settledLoops >= 1)
        print("PROBE compiler-repair repairs \(repairs) shrunk \(shrunk) added \(added) settled \(settledLoops)")
    }

    // MARK: Counterexamples (T-R03G1403-016)

    @Test func cx1TheTwinIsRefusedAndHasTwoSolutions() throws {
        var authored: [SonataRecipe] = Manifest.standardAuthored
        authored[0] = Self.cx1
        #expect(throws: SonataCurriculumError.recipe(index: 0, reason: "twin")) {
            _ = try Self.smallManifest(authored: authored)
        }
        let level: Level = try Compiler.level(from: Self.cx1, id: "ss-key", budget: 12)
        let witness: SonataWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 2 && witness.moveCount == 3 && witness.target == Self.cx1.target)
        let swap: SonataSetting = SonataSetting(frequencies: [3, 1], phases: [7, 2])
        #expect(Self.bruteSolutions(level) == [Self.cx1.target, swap])
        #expect(Membrane.heights(level, swap) == Membrane.heights(level, Self.cx1.target), "the same membrane")
        var checked: Set<String> = []
        #expect(throws: SonataCurriculumError.recipe(index: 0, reason: "ambiguous")) {
            _ = try Compiler.checkAuthored(Self.cx1, index: 0, band: 4, seen: &checked)
        }
    }

    @Test func cx2TheReflectedSwappedCopySharesTheKey() throws {
        #expect(Self.reversed(Self.reflected(Self.cx2, idea: .pair, note: "The reflected, swapped copy.")) ==
                Self.cx2Copy, "the spec's copy is the reflection with the patches swapped")
        let original: Level = try Compiler.level(from: Self.cx2, id: "ss-key", budget: 8)
        let copy: Level = try Compiler.level(from: Self.cx2Copy, id: "ss-key", budget: 8)
        #expect(original.fingerprint != copy.fingerprint)
        #expect(Compiler.geometryKey(Self.cx2) == Compiler.geometryKey(Self.cx2Copy))
        for level in [original, copy] {
            let witness: SonataWitness = try #require(try Self.solved(level))
            #expect(witness.solutionCount == 1 && witness.moveCount == 5)
        }
        var seen: Set<String> = []
        try Compiler.checkAuthored(Self.cx2, index: 0, band: 4, seen: &seen)
        #expect(throws: SonataCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(Self.cx2Copy, index: 1, band: 4, seen: &seen)
        }
    }

    @Test func cx3TheHiddenTargetCannotBeRepaired() throws {
        let target: [Int?] = Compiler.rests(Self.cx3, Self.cx3.target)
        #expect(target.count == 24)
        for hidden in Self.cx3Hidden {
            #expect(Compiler.rests(Self.cx3, hidden) == target, "equal rests at every sample")
            #expect(Self.plainRests(Self.plainHeights(Self.cx3.amplitudes, hidden.frequencies, hidden.phases)) ==
                    target)
            for offset in 0..<24 {
                #expect(Compiler.repair(Self.cx3, competitor: hidden, mostBeads: 4, offset: offset) == nil)
            }
        }
        var distinct: Set<Int> = []
        for rest in target { if let rest { distinct.insert(rest) } }
        #expect(distinct == [2, 10, 18], "the beads use the only three target rests")
        let rival: SonataSetting = try #require(Compiler.screen(Self.cx3))
        #expect(Compiler.repair(Self.cx3, competitor: rival, mostBeads: 4, offset: 0) == nil)
        #expect(throws: CurriculumRejection(reason: "ambiguous")) {
            _ = try Compiler.repaired(Self.cx3, mostBeads: 4, offset: 0).get()
        }
        let level: Level = try Compiler.level(from: Self.cx3, id: "ss-key", budget: 12)
        let witness: SonataWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 25 && witness.moveCount == 3)
        #expect(witness.target == SonataSetting(frequencies: [1, 3], phases: [9, 3]))
        #expect(Self.plainDistance(level.startSetting, Self.cx3.target) == 5, "the hidden target is 5 turns away")
        #expect(Self.bruteSolutions(level).count == 25)
    }

    // MARK: Images and the geometry key (T-R03G1403-016)

    /// One level each of 1, 2 and 3 turnable patches: authored 4, 6 and 9.
    @Test(arguments: [3, 5, 8]) func reflectionAndPatchOrderKeepTheSolutions(index: Int) throws {
        let source: SonataRecipe = Manifest.standardAuthored[index]
        let level: Level = try Compiler.level(from: source, id: "ss-key", budget: 60)
        let expected: SonataWitness = try #require(try Self.solved(level))
        let images: [SonataRecipe] = [Self.reflected(source), Self.reversed(source)]
        for image in images {
            let imageLevel: Level = try Compiler.level(from: image, id: "ss-key", budget: 60)
            let found: SonataWitness = try #require(try Self.solved(imageLevel))
            #expect(found.solutionCount == expected.solutionCount && found.moveCount == expected.moveCount,
                    "authored \(index + 1)")
            #expect(Compiler.geometryKey(image) == Compiler.geometryKey(source))
        }
        #expect(try Compiler.level(from: images[0], id: "ss-key", budget: 60).fingerprint != level.fingerprint)
    }

    @Test func geometryKeyUnderImagesAndChanges() throws {
        let source: SonataRecipe = Manifest.standardAuthored[5]
        let plain: Compiler.KeyText = Compiler.keyText(source, reflected: false)
        #expect(plain == Compiler.KeyText(beads: [[3, 1, 1], [5, 7, 1], [17, 17, 1]],
                                          patches: [[0, 2, 4, 4], [0, 3, 3, 6]]))
        let mirror: Compiler.KeyText = Compiler.keyText(source, reflected: true)
        #expect(mirror == Compiler.KeyText(beads: [[7, 7, 1], [19, 17, 1], [21, 23, 1]],
                                           patches: [[0, 2, 4, 8], [0, 3, 3, 6]]))
        let key: String = Compiler.geometryKey(source)
        #expect(key.count == 64 && key == min(CanonicalJSON.fingerprint(plain), CanonicalJSON.fingerprint(mirror)))
        // Equal: reflection, patch order, start, slack (so budget), idea and note.
        #expect(Compiler.geometryKey(Self.reflected(source)) == key)
        #expect(Compiler.geometryKey(Self.reversed(source)) == key)
        #expect(Compiler.geometryKey(Self.reversed(Self.reflected(source))) == key)
        let moved: SonataSetting = SonataSetting(frequencies: [1, 1], phases: [0, 0])
        #expect(Compiler.geometryKey(Self.retagged(source, start: moved, slack: 9, idea: nil, note: nil)) == key)
        // Different: a moved bead, a changed cradle length, a changed amplitude, a pin.
        var beads: [Int] = source.beads
        beads[0] = 2
        let movedBead: SonataRecipe = SonataRecipe(
            amplitudes: source.amplitudes, pinned: source.pinned, target: source.target, beads: beads,
            cradleStarts: source.cradleStarts, cradleLengths: source.cradleLengths, start: source.start,
            slack: source.slack, idea: source.idea, note: source.note)
        var lengths: [Int] = source.cradleLengths
        lengths[1] = 2
        let wider: SonataRecipe = SonataRecipe(
            amplitudes: source.amplitudes, pinned: source.pinned, target: source.target, beads: source.beads,
            cradleStarts: source.cradleStarts, cradleLengths: lengths, start: source.start, slack: source.slack,
            idea: source.idea, note: source.note)
        let louder: SonataRecipe = SonataRecipe(
            amplitudes: [3, 1], pinned: source.pinned, target: source.target, beads: source.beads,
            cradleStarts: source.cradleStarts, cradleLengths: source.cradleLengths, start: source.start,
            slack: source.slack, idea: source.idea, note: source.note)
        let pinnedCopy: SonataRecipe = SonataRecipe(
            amplitudes: source.amplitudes, pinned: [1], target: source.target, beads: source.beads,
            cradleStarts: source.cradleStarts, cradleLengths: source.cradleLengths, start: source.start,
            slack: source.slack, idea: source.idea, note: source.note)
        for changed in [movedBead, wider, louder, pinnedCopy] { #expect(Compiler.geometryKey(changed) != key) }
    }

    // MARK: Acceptance (T-R03G1403-009)

    @Test func everyAcceptanceVerdictFromARealLevel() throws {
        let source: SonataRecipe = Manifest.standardAuthored[0]
        let level: Level = try Compiler.level(from: source, id: "ss-key", budget: 60)
        let target: SonataSetting = source.target
        let witness: SonataWitness = try Compiler.accept(level, target: target, moves: 1...27, slack: 4).get()
        #expect(witness.target == target && witness.moveCount == 2 && witness.isUnique)
        #expect(witness.contrast != nil && witness.certificate != nil)
        let final: Level = try #require(Compiler.rebudgeted(level, budget: witness.moveCount + 4))
        #expect(final.budget == 6 && SurfaceSonataReplay.verify(final, witness: witness))
        #expect(Self.outcome(Compiler.accept(level, target: source.start, moves: 1...27, slack: 4)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 3...27, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: 59)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: -2)) == "unverified")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: 4, budget: 0)) ==
                "invalidLevel")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...27, slack: 4, budget: 1)) ==
                "undecided")
        let hidden: Level = try Compiler.level(from: Self.cx3, id: "ss-key", budget: 60)
        #expect(Self.outcome(Compiler.accept(hidden, target: Self.cx3.target, moves: 1...27, slack: 4)) ==
                "ambiguous")
        // "trivial" and "unsolvable" need a level whose start solves or whose target does not: the level refuses the
        // first and the pre-solve "targetFails" check catches the second, so no real candidate reaches them.
        #expect(Compiler.targetRejection(Self.retagged(source, target: source.start, idea: nil, note: nil)) ==
                CurriculumRejection(reason: "targetFails"))
        #expect(Compiler.targetRejection(source) == nil)
    }

    // MARK: Ideas (T-R03G1403-021)

    @Test func ideasPerLevelAndTheirIntroduction() throws {
        let authored: [SonataRecipe] = Manifest.standardAuthored
        var expected: [Set<SonataIdea>?] = []
        expected.append([.settle])
        expected.append([.settle, .wrap])
        expected.append([.settle, .wrap, .stop, .pinned])
        expected.append([.settle, .pinned])
        expected.append([.settle, .wrap, .stop, .pinned, .pair])
        expected.append([.settle, .stop, .pair, .chorus])
        expected.append(nil)
        expected.append([.settle, .wrap, .stop, .pinned, .pair, .chorus, .wide, .teeter])
        expected.append([.settle, .stop, .pair, .chorus, .trio, .clash])
        expected.append([.settle, .wrap, .stop, .pair, .chorus, .trio, .clash])
        for index in 0..<authored.count {
            let recipe: SonataRecipe = authored[index]
            let level: Level = try Compiler.level(from: recipe, id: "ss-key", budget: 60)
            let witness: SonataWitness = try #require(try Self.solved(level))
            let ideas: Set<SonataIdea> = Compiler.ideas(level, witness: witness)
            let idea: SonataIdea = try #require(recipe.idea)
            #expect(ideas.contains(idea) && ideas.contains(.settle), "authored \(index + 1) uses \(idea)")
            #expect(Compiler.isTaught(ideas, band: index / 2), "authored \(index + 1) within its band")
            if let exact = expected[index] {
                #expect(ideas == exact, "authored \(index + 1)")
            } else {
                // Authored 7 (wide): its contrast may teeter (allowed in band 4), never collide.
                #expect(ideas.isSuperset(of: [.settle, .stop, .pinned, .pair, .chorus, .wide]))
                #expect(ideas.isDisjoint(with: [.wrap, .trio, .clash]))
            }
        }
        let bands: [SonataIdea: Int] = [.settle: 0, .wrap: 0, .stop: 1, .pinned: 1, .pair: 2, .chorus: 2,
                                        .wide: 3, .teeter: 3, .trio: 4, .clash: 4]
        for idea in SonataIdea.allCases { #expect(Compiler.introduction(of: idea) == bands[idea], "\(idea)") }
        #expect(!Compiler.isTaught([.settle, .teeter], band: 2) && Compiler.isTaught([.settle, .teeter], band: 3))
        #expect(!Compiler.isTaught([.clash], band: 3) && Compiler.isTaught([.clash], band: 4))
    }

    @Test func authoredChecks() throws {
        let authored: [SonataRecipe] = Manifest.standardAuthored
        let turns: [Int] = [2, 3, 4, 3, 6, 5, 8, 9, 10, 12]
        for index in 0..<authored.count {
            var seen: Set<String> = []
            let checked: SurfaceSonataCompiler.Accepted = try Compiler.checkAuthored(
                authored[index], index: index, band: index / 2, seen: &seen)
            #expect(checked.witness.moveCount == turns[index] && checked.witness.target == authored[index].target)
            #expect(checked.repairs == 0 && checked.slot == index % 2 && checked.attempt == 0)
            #expect(seen.count == 2)
        }
        var other: Set<String> = []
        #expect(throws: SonataCurriculumError.recipe(index: 2, reason: "untaught")) {
            _ = try Compiler.checkAuthored(authored[2], index: 2, band: 0, seen: &other)
        }
        #expect(other.isEmpty)
        try Compiler.checkAuthored(authored[0], index: 0, band: 0, seen: &other)
        #expect(throws: SonataCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(authored[0], index: 1, band: 0, seen: &other)
        }
        let longBudget: SonataRecipe = Self.retagged(authored[0], slack: 59, idea: .settle, note: "Too long.")
        #expect(throws: SonataCurriculumError.recipe(index: 1, reason: "overBudget")) {
            _ = try Compiler.checkAuthored(longBudget, index: 1, band: 0, seen: &other)
        }
        let solvedStart: SonataRecipe = Self.retagged(authored[0], start: authored[0].target, idea: .settle,
                                                      note: "Already solved.")
        #expect(throws: SonataCurriculumError.recipe(index: 1, reason: "r3-g14.startSolved")) {
            _ = try Compiler.checkAuthored(solvedStart, index: 1, band: 0, seen: &other)
        }
        let wrongTarget: SonataRecipe = Self.retagged(authored[0], target: SonataSetting(frequencies: [1], phases: [9]),
                                                      idea: .settle, note: "Wrong target.")
        #expect(throws: SonataCurriculumError.recipe(index: 1, reason: "targetFails")) {
            _ = try Compiler.checkAuthored(wrongTarget, index: 1, band: 0, seen: &other)
        }
    }

    // MARK: Compilation (T-R03G1403-009, 024)

    @Test func smallManifestCompilesBandByBand() throws {
        let manifest: Manifest = try Self.smallManifest()
        var entries: [SonataCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part: (entries: [SonataCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == 20, "band \(band)")
            if band == 0 { #expect(try Compiler.compileBand(manifest, band: band) == part.entries) }
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { rejections[reason, default: 0] += count }
        }
        let catalog: SurfaceSonataCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries && catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        let palettes: Set<String> = Set(Compiler.varietySpec.palettes)
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(Compiler.varietySpec, seed: manifest.seed,
                                                                           bands: 5, perBand: 20)
        var keys: Set<String> = []
        var slots: [Set<Int>] = Array(repeating: [], count: 5)
        for index in 0..<entries.count {
            let entry: SonataCurriculumEntry = entries[index]
            #expect(entry.index == index && entry.band == index / 20)
            #expect(entry.level.id == CurriculumText.levelID(prefix: "ss", index: index))
            #expect(entry.level.id == "ss-" + String(format: "%03d", index + 1))
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
            #expect(entry.authored == (index % 20 < 2))
            #expect(entry.moveCount == entry.turns.count && entry.solutionCount == 1)
            #expect(palettes.contains(entry.palette))
            #expect(entry.palette == varieties[index].paletteID && entry.variety == varieties[index].values)
            if entry.level.settingCount <= 2_304 {
                #expect(Self.bruteSolutions(entry.level) == [entry.target], "brute force, \(entry.level.id)")
            }
            if entry.authored {
                let authored: SonataRecipe = Manifest.standardAuthored[entry.band * 2 + index % 20]
                #expect(entry.idea == authored.idea && entry.note == authored.note)
                #expect(entry.level.startSetting == authored.start && entry.target == authored.target)
                #expect(entry.level.budget == entry.moveCount + authored.slack)
                #expect(entry.slot == index % 20 && entry.attempt == 0 && entry.repairs == 0)
            } else {
                #expect(entry.idea == nil && entry.note == nil)
                #expect(entry.level.budget == entry.moveCount + 4 && entry.level.budget <= 60)
                #expect(manifest.shapes[entry.band].moves.contains(entry.moveCount))
                #expect(entry.slot >= 2 && entry.slot < 20 && entry.attempt >= 0 && entry.attempt < 300)
                #expect((0...8).contains(entry.repairs))
                #expect(entry.level.beads.count <= manifest.shapes[entry.band].mostBeads)
                let fresh: Bool = slots[entry.band].insert(entry.slot).inserted
                #expect(fresh, "slots distinct in band \(entry.band)")
                if index % 20 >= 3 { #expect(entries[index - 1].moveCount <= entry.moveCount, "generated order") }
            }
            let witness: SonataWitness = SonataWitness(
                target: entry.target, moves: entry.turns, changedEntries: 0, solutionCount: entry.solutionCount,
                work: entry.work, contrast: entry.contrast, certificate: nil, contradictsFlag: false)
            #expect(SurfaceSonataReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
            #expect(Compiler.isTaught(Compiler.ideas(entry.level, witness: witness), band: entry.band))
            #expect(Compiler.screen(Compiler.recipe(of: entry)) == nil, "\(entry.level.id)")
            keys.insert(Compiler.geometryKey(Compiler.recipe(of: entry)))
        }
        #expect(keys.count == 100)
        // compileSlot: every generated slot of the first band equals its stored entry once placed at its index.
        let first: [SonataCurriculumEntry] = Array(entries[0..<20])
        for slot in 2..<20 {
            var seen: Set<String> = []
            for entry in first where entry.authored || entry.slot < slot {
                for text in Compiler.seenKeys(of: entry) { seen.insert(text) }
            }
            let found: SonataCurriculumEntry = try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: seen)
            var match: SonataCurriculumEntry? = nil
            for entry in first where !entry.authored && entry.slot == slot { match = entry }
            let stored: SonataCurriculumEntry = try #require(match, "slot \(slot) is stored")
            #expect(found.index == slot && found.slot == slot && found.attempt == stored.attempt)
            #expect(try Compiler.placed(found, manifest: manifest, index: stored.index) == stored, "slot \(slot)")
        }
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    @Test func authoredFailureAndTheCrossBandDuplicate() throws {
        var failing: [SonataRecipe] = Manifest.standardAuthored
        failing[2] = Self.cx3
        let first: Manifest = try Self.smallManifest(authored: failing)
        #expect(throws: SonataCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }
        #expect(throws: SonataCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }
        #expect(throws: SonataCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 1, seen: [])
        }
        #expect(throws: SonataCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 20, seen: [])
        }
        // A reflected copy of band 2's first authored recipe opens band 5: the same membrane twice.
        let source: SonataRecipe = Manifest.standardAuthored[2]
        let copy: SonataRecipe = Self.reflected(source, idea: .trio, note: "Its mirror image.")
        let copyLevel: Level = try Compiler.level(from: copy, id: "ss-key", budget: 60)
        let sourceLevel: Level = try Compiler.level(from: source, id: "ss-key", budget: 60)
        #expect(copyLevel.fingerprint != sourceLevel.fingerprint)
        #expect(Compiler.geometryKey(copy) == Compiler.geometryKey(source), "the image is the same membrane")
        var authored: [SonataRecipe] = Manifest.standardAuthored
        authored[8] = copy
        let manifest: Manifest = try Self.smallManifest(authored: authored)
        #expect(throws: SonataCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }
}
