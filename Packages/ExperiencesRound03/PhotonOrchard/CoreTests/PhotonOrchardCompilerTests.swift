// PhotonOrchardCompilerTests — feature R03-G17-03 T-R03G1703-008, 015, 020 and 024 (agent A) (spec clarifications Q2,
// Q4, Q5, the clarify session of 2026-12-25 (walk, trace level), §Ideas, §Counterexamples; research D2 … D9;
// contracts/curriculum.md §Tests). The compiler's exact level of a recipe; the construction walk against the field's
// trace and a plain trace on 20 seeded drafts per standard band, with every shape rule restated and the draw's
// determinism; `blocked`, `clash` and `sparse`; the trace level, the twin test and the screen against the solver's and
// a brute force's count on 20 seeded drafts per band; the leaf repair and its nil paths; the three spec counterexamples
// with the spec's numbers; every key image of authored 8 against the solver and the geometry key under hue rotation,
// hue reflection, a mirror, an axis swap and a relisting of 5 authored recipes, and under four single changes; the
// acceptance verdicts real levels reach; the ideas of one level per idea and their introduction, with an `untaught`
// refusal; the authored checks; the compilation of a small five-band manifest (the catalog equals its bands, ids,
// budgets, worlds, slots, brute-force uniqueness, `compileSlot` per generated slot of its first band) with its
// rejection report, an exhausted band, authored refusals and the cross-band duplicate; `noCandidate` reached through
// a move range beyond every ring distance (T-R03G1703-045); the idea gate before the duplicate check on authored 8 and
// the stored po-062 (T-R03G1703-047).
//
// `enum PhotonCompilerFixtures` (owned here, referenced by the curriculum tests; analyze F9): the fixed test seed,
// the recipe forms of the counterexamples (cx-spare with hidden target [3, 3, 2]; cx-still with hidden target +y,
// directions [1, 0, 4, 0, 2]; each with the level's start and slack 3), a repairable fork, the small manifest and the
// exhausted shape (research D9). The small manifest ("po-small-test", the fixed test seed, the 10 standard authored
// recipes, which the authored check never compares with the shape) has five shapes "small-1" … "small-5", each with 1
// turnable prism, bends 1 … 1, moves 1 … 3, slack 4, attempts 300 and the cumulative standard ideas, and one (lattice
// size, emitter count) class per band that no other band and no authored recipe of another band has: band index 0
// 4 × 4 × 1 with 1 emitter, 1 5 × 3 × 1 with 1, 2 4 × 4 × 1 with 2, 3 3 × 3 × 2 with 1, 4 4 × 4 × 2 with 2. Band index
// 0 draws no shifts; bands 1 … 4 draw shifts; band index 1 has decoys 0 … 1 (the others 0 … 0); bands 2 … 4 have
// foliage 0 … 1 and most 2 leaves (bands 0 and 1 foliage 0 … 0 and most 0). The exhausted shape is band index 0's
// with turnable 2 and attempts 5: one beam carries one prism, so every attempt ends `sparse` unless `blocked` first.
//
// The expectations are restated from the rules, not from the compiler: the plain trace and judgement of
// `OrchardFixtures`, uniqueness by brute force over every setting with the plain judgement
// (`PhotonSolverFixtures.brute`), lattice images by plain coordinate arithmetic from each symmetry's permutation and
// reversal flags, hues by plain ((x % 12) + 12) % 12. The numbers are the spec's (§Counterexamples, the authored table,
// §Model predictions) or the lead's exact model (`.autonomy/private/lead-scripts/g1703`: `authored.json`, `cx.json`,
// rerun by agent A on 2026-12-25 with three extra checks: the fork's repair, the key changes of 5 authored recipes and
// the mirrored copy of authored 3); each model-only number is marked `// MODEL:` with its source. Seeds derive from one
// fixed constant (0x5EED1703 through `SeedDerivation`); no clock, no system random source. Loops, not nested closure
// literals, build the expectations. Search work is printed only where the spec gives no number.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

/// The compiler-test fixtures shared with the curriculum tests (analyze F9): the test seed, the counterexample
/// recipes, the repairable fork, the small manifest and the exhausted shape (see the file header).
enum PhotonCompilerFixtures {
    typealias Manifest = PhotonCurriculumManifest
    typealias S = PhotonSolverFixtures

    /// The seed every draw of the compiler tests derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x5EED1703, label: "po-compiler-tests")

    /// The ideas introduced by each band index 0 … 4 (spec §Ideas).
    static let introduced: [[PhotonIdea]] = [[.aim, .wrap], [.tint, .pinned], [.pair, .leaf], [.lift, .bruise],
                                             [.trio, .grove]]

    /// The cumulative ideas of band index `band` (every idea introduced at or before it).
    static func ideas(through band: Int) -> Set<PhotonIdea> {
        var result: Set<PhotonIdea> = []
        for index in 0...max(0, min(band, introduced.count - 1)) {
            for idea in introduced[index] { result.insert(idea) }
        }
        return result
    }

    /// The recipe of `level` with the hidden target `target` (one direction per prism), the level's start, `slack`,
    /// `idea` and `note`.
    static func recipe(of level: PhotonOrchardLevel, target: [Int], slack: Int, idea: PhotonIdea?,
                       note: String?) -> PhotonRecipe {
        PhotonRecipe(size: level.size, emitterCells: level.emitterCells, emitterDirections: level.emitterDirections,
                     emitterHues: level.emitterHues, prismCells: level.prismCells, prismShifts: level.prismShifts,
                     pinned: level.pinned, fruitCells: level.fruitCells, fruitHues: level.fruitHues,
                     leafCells: level.leafCells, target: PhotonSetting(directions: target),
                     start: level.startSetting, slack: slack, idea: idea, note: note)
    }

    /// Counterexample 1 as a recipe (spec): r03-g17-cx-spare with hidden target [3, 3, 2], its start [3, 5, 2],
    /// slack 3.
    static func cxSpareRecipe() throws -> PhotonRecipe {
        recipe(of: try S.cxSpare(), target: [3, 3, 2], slack: 3, idea: .aim, note: "A spare prism off every beam.")
    }

    /// Counterexample 2 as a recipe (spec): r03-g17-cx-still with hidden target +y (directions [1, 0, 4, 0, 2]), its
    /// start [3, 0, 4, 0, 2], slack 3.
    static func cxStillRecipe() throws -> PhotonRecipe {
        recipe(of: try S.cxStill(), target: [1, 0, 4, 0, 2], slack: 3, idea: .pinned,
               note: "Three routes through pinned glass.")
    }

    /// A fork a leaf can separate (agent A, from the rules): 4 × 3 × 1; emitter (0, 1, 0) +x hue 0; prism 0 at
    /// (1, 1, 0) turnable, prism 1 at (1, 2, 0) +x pinned, prism 2 at (3, 1, 0) +y pinned, every shift 0; fruit
    /// (3, 2, 0) hue 0; hidden target +y ([1, 0, 1]), start −x (into the emitter). Prism 0 at +x also reaches the
    /// fruit, through the empty cell (2, 1, 0), which the target's beam never enters.
    /// MODEL: agent A's check of 2026-12-25 on the g1703 model (twin none, screen (0,), solutions (0, 0, 1) and
    /// (1, 0, 1); repair leaf (2, 1, 0); afterwards 1 solution, 2 moves, work 7, certificate 6, contrast p0 +1
    /// unripe:0::0).
    static let fork: PhotonRecipe = PhotonRecipe(
        size: [4, 3, 1], emitterCells: [[0, 1, 0]], emitterDirections: [0], emitterHues: [0],
        prismCells: [[1, 1, 0], [1, 2, 0], [3, 1, 0]], prismShifts: [0, 0, 0], pinned: [1, 2],
        fruitCells: [[3, 2, 0]], fruitHues: [0], leafCells: [], target: PhotonSetting(directions: [1, 0, 1]),
        start: PhotonSetting(directions: [3, 0, 1]), slack: 3, idea: .pinned, note: "Two routes to one fruit.")

    /// The small manifest's lattice size per band index (see the file header).
    static let smallSizes: [[Int]] = [[4, 4, 1], [5, 3, 1], [4, 4, 1], [3, 3, 2], [4, 4, 2]]
    /// The small manifest's emitter count per band index.
    static let smallEmitters: [Int] = [1, 1, 2, 1, 2]

    /// The small manifest's five shapes (see the file header).
    static let smallShapes: [PhotonBandShape] = makeSmallShapes()

    /// Builds ``smallShapes``.
    static func makeSmallShapes() -> [PhotonBandShape] {
        var result: [PhotonBandShape] = []
        for band in 0..<5 {
            let emitters: Int = smallEmitters[band]
            let decoys: ClosedRange<Int> = band == 1 ? 0...1 : 0...0
            let foliage: ClosedRange<Int> = band >= 2 ? 0...1 : 0...0
            let most: Int = band >= 2 ? 2 : 0
            result.append(PhotonBandShape(name: "small-\(band + 1)", sizes: [smallSizes[band]],
                                          emitters: emitters...emitters, bends: 1...1, decoys: decoys,
                                          foliage: foliage, turnable: 1, shifts: band >= 1, mostLeaves: most,
                                          moves: 1...3, slack: 4, ideas: ideas(through: band), attempts: 300))
        }
        return result
    }

    /// The exhausted shape (research D9): band index 0's small shape with turnable 2 and attempts 5.
    static let exhaustedShape: PhotonBandShape = PhotonBandShape(
        name: "exhausted", sizes: [[4, 4, 1]], emitters: 1...1, bends: 1...1, decoys: 0...0, foliage: 0...0,
        turnable: 2, shifts: false, mostLeaves: 0, moves: 1...3, slack: 4, ideas: ideas(through: 0), attempts: 5)

    /// The small manifest with `shapes` (default ``smallShapes``) and `authored` (default the 10 standard authored
    /// recipes).
    static func smallManifest(shapes: [PhotonBandShape]? = nil,
                              authored: [PhotonRecipe]? = nil) throws -> PhotonCurriculumManifest {
        try PhotonCurriculumManifest(id: "po-small-test", seed: seed, shapes: shapes ?? smallShapes,
                                     authored: authored ?? Manifest.standardAuthored)
    }
}

@Suite struct PhotonOrchardCompilerTests {
    typealias Compiler = PhotonOrchardCompiler
    typealias Level = PhotonOrchardLevel
    typealias Field = PhotonOrchardField
    typealias Manifest = PhotonCurriculumManifest
    typealias F = PhotonCompilerFixtures
    typealias S = PhotonSolverFixtures
    typealias O = OrchardFixtures

    /// The 20 rejection keys of the candidate step, in the order they can arise (spec clarify Q2).
    static let reasons: [String] = ["blocked", "loop", "clash", "sparse", "targetFails", "invalidLevel", "twin",
                                    "ambiguous", "noCandidate", "trivial", "unsolvable", "undecided", "uncertified",
                                    "outOfBand", "overBudget", "noContrast", "unverified", "turnsMismatch",
                                    "untaught", "duplicate"]

    /// The spec's authored table: moves, solver work, certificate entries and contrast per authored recipe.
    static let authoredMoves: [Int] = [1, 2, 3, 3, 5, 5, 5, 6, 7, 7]
    static let authoredWork: [Int] = [7, 7, 7, 7, 13, 13, 13, 19, 19, 19]
    static let authoredCertificates: [Int] = [6, 6, 6, 6, 11, 11, 11, 16, 16, 16]
    static let authoredContrasts: [String] = ["p0+1 -> unripe:0::0", "p0+1 -> unripe:0::0", "p0+1 -> unripe:0::0",
                                              "p0+1 -> unripe:0::0", "p0+1 -> unripe:0::0", "p0+1 -> unripe:0::0",
                                              "p0+1 -> unripe:0::0", "p1+1 -> unripe:0:1:", "p1+1 -> unripe:0::0",
                                              "p0+1 -> unripe:0::0"]

    // MARK: Building blocks

    /// The rejection key of a result, or "accepted".
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The "po-key" level of `recipe` at budget 60.
    static func keyLevel(_ recipe: PhotonRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: "po-key", budget: 60)
    }

    /// The solve of `level` from its start with the default budget; nil when no witness.
    static func solved(_ level: Level) throws -> PhotonWitness? {
        S.witness(try PhotonOrchardSolver.solve(level))
    }

    /// The generator of draw `index` of the compiler tests.
    static func generator(_ index: Int) -> SeededRandom {
        SeededRandom(seed: SeedDerivation.derive(F.seed, index: UInt64(index)))
    }

    /// A repaired, started recipe of `shape` from draw `index` (generate, the repair loop, the drawn move count and the
    /// start, as the candidate step draws them); nil when a step fails.
    static func startedDraft(_ shape: PhotonBandShape, index: Int) -> PhotonRecipe? {
        var random: SeededRandom = generator(index)
        guard case .success(let draft) = Compiler.generate(shape, random: &random) else { return nil }
        guard case .success(let fixed) = Compiler.repaired(draft, mostLeaves: shape.mostLeaves) else { return nil }
        let drawn: Int = random.int(shape.moves)
        return Compiler.started(fixed.recipe, moves: drawn...drawn, random: &random)
    }

    /// `recipe` with other parts.
    static func retagged(_ recipe: PhotonRecipe, pinned: [Int]? = nil, leafCells: [[Int]]? = nil,
                         target: [Int]? = nil, start: [Int]? = nil, idea: PhotonIdea?,
                         note: String?) -> PhotonRecipe {
        PhotonRecipe(size: recipe.size, emitterCells: recipe.emitterCells, emitterDirections: recipe.emitterDirections,
                     emitterHues: recipe.emitterHues, prismCells: recipe.prismCells, prismShifts: recipe.prismShifts,
                     pinned: pinned ?? recipe.pinned, fruitCells: recipe.fruitCells, fruitHues: recipe.fruitHues,
                     leafCells: leafCells ?? recipe.leafCells, target: setting(target, or: recipe.target),
                     start: setting(start, or: recipe.start), slack: recipe.slack, idea: idea, note: note)
    }

    /// The setting of `directions`, or `fallback` when nil.
    static func setting(_ directions: [Int]?, or fallback: PhotonSetting) -> PhotonSetting {
        guard let directions else { return fallback }
        return PhotonSetting(directions: directions)
    }

    /// The refusal of `checkAuthored` for `recipe`, or nil when it is accepted.
    static func authoredRefusal(_ recipe: PhotonRecipe, index: Int, band: Int,
                                seen: inout Set<String>) -> PhotonCurriculumError? {
        do throws(PhotonCurriculumError) {
            try Compiler.checkAuthored(recipe, index: index, band: band, seen: &seen)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Plain arithmetic (own)

    /// A hue on the ring of 12 by plain arithmetic.
    static func plainWrap(_ value: Int) -> Int {
        ((value % 12) + 12) % 12
    }

    /// The image of `cell` under the lattice map (`permutation`, `reversals`) of a box `size`, by plain arithmetic:
    /// coordinate j reads source coordinate permutation[j], counted from the far side when reversals[j].
    static func plainCell(_ cell: [Int], size: [Int], permutation: [Int], reversals: [Bool]) -> [Int] {
        var result: [Int] = []
        for axis in 0..<3 {
            let value: Int = cell[permutation[axis]]
            result.append(reversals[axis] ? size[axis] - 1 - value : value)
        }
        return result
    }

    /// The image of a direction raw value under (`permutation`, `reversals`), by plain arithmetic: source axis r mod 3
    /// lands on the axis j reading it, negative when the source was negative XOR axis j is reversed.
    static func plainDirection(_ direction: Int, permutation: [Int], reversals: [Bool]) -> Int {
        let source: Int = direction % 3
        var axis: Int = 0
        for candidate in 0..<3 where permutation[candidate] == source { axis = candidate }
        return (direction >= 3) != reversals[axis] ? axis + 3 : axis
    }

    /// The image of `recipe` under the lattice map (`permutation`, `reversals`) and the hue map h → sign · h + rotation
    /// (a shift δ → sign · δ): every cell and direction (emitters, prisms' target and start) mapped; pins, slack, idea
    /// and note kept.
    static func image(_ recipe: PhotonRecipe, permutation: [Int], reversals: [Bool], sign: Int, rotation: Int,
                      idea: PhotonIdea?, note: String?) -> PhotonRecipe {
        let size: [Int] = recipe.size
        var emitterCells: [[Int]] = []
        var emitterDirections: [Int] = []
        var emitterHues: [Int] = []
        for index in 0..<recipe.emitterCells.count {
            emitterCells.append(plainCell(recipe.emitterCells[index], size: size, permutation: permutation,
                                          reversals: reversals))
            emitterDirections.append(plainDirection(recipe.emitterDirections[index], permutation: permutation,
                                                    reversals: reversals))
            emitterHues.append(plainWrap(sign * recipe.emitterHues[index] + rotation))
        }
        var prismCells: [[Int]] = []
        var prismShifts: [Int] = []
        var target: [Int] = []
        var start: [Int] = []
        for index in 0..<recipe.prismCells.count {
            prismCells.append(plainCell(recipe.prismCells[index], size: size, permutation: permutation,
                                        reversals: reversals))
            prismShifts.append(plainWrap(sign * recipe.prismShifts[index]))
            target.append(plainDirection(recipe.target.directions[index], permutation: permutation,
                                         reversals: reversals))
            start.append(plainDirection(recipe.start.directions[index], permutation: permutation,
                                        reversals: reversals))
        }
        var fruitCells: [[Int]] = []
        var fruitHues: [Int] = []
        for index in 0..<recipe.fruitCells.count {
            fruitCells.append(plainCell(recipe.fruitCells[index], size: size, permutation: permutation,
                                        reversals: reversals))
            fruitHues.append(plainWrap(sign * recipe.fruitHues[index] + rotation))
        }
        var leafCells: [[Int]] = []
        for cell in recipe.leafCells {
            leafCells.append(plainCell(cell, size: size, permutation: permutation, reversals: reversals))
        }
        return PhotonRecipe(size: size, emitterCells: emitterCells, emitterDirections: emitterDirections,
                            emitterHues: emitterHues, prismCells: prismCells, prismShifts: prismShifts,
                            pinned: recipe.pinned, fruitCells: fruitCells, fruitHues: fruitHues, leafCells: leafCells,
                            target: PhotonSetting(directions: target), start: PhotonSetting(directions: start),
                            slack: recipe.slack, idea: idea, note: note)
    }

    /// `recipe` with every object list in reverse order (prism k becomes prism n − 1 − k; pins, target and start
    /// follow).
    static func relisted(_ recipe: PhotonRecipe) -> PhotonRecipe {
        let count: Int = recipe.prismCells.count
        var pinned: [Int] = []
        for prism in recipe.pinned { pinned.append(count - 1 - prism) }
        return PhotonRecipe(size: recipe.size, emitterCells: recipe.emitterCells.reversed(),
                            emitterDirections: recipe.emitterDirections.reversed(),
                            emitterHues: recipe.emitterHues.reversed(), prismCells: recipe.prismCells.reversed(),
                            prismShifts: recipe.prismShifts.reversed(), pinned: pinned.sorted(),
                            fruitCells: recipe.fruitCells.reversed(), fruitHues: recipe.fruitHues.reversed(),
                            leafCells: recipe.leafCells.reversed(),
                            target: PhotonSetting(directions: recipe.target.directions.reversed()),
                            start: PhotonSetting(directions: recipe.start.directions.reversed()), slack: recipe.slack,
                            idea: recipe.idea, note: recipe.note)
    }

    /// The prisms of `recipe` that are not pinned, ascending.
    static func plainTurnable(_ recipe: PhotonRecipe) -> [Int] {
        var result: [Int] = []
        for prism in 0..<recipe.prismCells.count where !recipe.pinned.contains(prism) { result.append(prism) }
        return result
    }

    /// The cells of a walk as stored triples.
    static func stored(_ cells: [GridPoint]) -> [[Int]] {
        var result: [[Int]] = []
        for cell in cells { result.append([cell.x, cell.y, cell.z]) }
        return result
    }

    // MARK: Level of a recipe (T-R03G1703-008)

    @Test func theLevelOfARecipeIsExact() throws {
        var recipes: [PhotonRecipe] = Manifest.standardAuthored
        for band in 0..<5 {
            var found: PhotonRecipe? = nil
            for draw in 0..<40 where found == nil {
                found = Self.startedDraft(Manifest.standard.shapes[band], index: 1_000 + band * 100 + draw)
            }
            recipes.append(try #require(found, "a started draft of band \(band)"))
        }
        #expect(recipes.count == 15)
        for recipe in recipes {
            let level: Level = try Compiler.level(from: recipe, id: "po-test", budget: 30)
            #expect(level.id == "po-test" && level.budget == 30 && !level.certifiedImpossible)
            #expect(level.size == recipe.size && level.emitterCells == recipe.emitterCells)
            #expect(level.emitterDirections == recipe.emitterDirections && level.emitterHues == recipe.emitterHues)
            #expect(level.prismCells == recipe.prismCells && level.prismShifts == recipe.prismShifts)
            #expect(level.prismDirections == recipe.start.directions && level.pinned == recipe.pinned)
            #expect(level.fruitCells == recipe.fruitCells && level.fruitHues == recipe.fruitHues)
            #expect(level.leafCells == recipe.leafCells)
            // The hidden target is not read.
            let other: PhotonRecipe = Self.retagged(recipe, target: recipe.start.directions, idea: nil, note: nil)
            #expect(try Compiler.level(from: other, id: "po-test", budget: 30) == level)
            #expect(try Compiler.build(recipe, setting: recipe.start, id: "po-test", budget: 30) == level)
            // A start that solves is refused with startSolved.
            let solving: PhotonRecipe = Self.retagged(recipe, start: recipe.target.directions, idea: nil, note: nil)
            do throws(PhotonOrchardError) {
                _ = try Compiler.level(from: solving, id: "po-test", budget: 30)
                Issue.record("a solving start was accepted")
            } catch {
                #expect(error.reasonCode == "r3-g17.startSolved")
            }
        }
        // build at every full setting of authored 2: built exactly when the plain judgement does not solve it.
        let recipe: PhotonRecipe = Manifest.standardAuthored[1]
        let reference: Level = try Self.keyLevel(recipe)
        for setting in O.allSettings(reference) {
            let solves: Bool = O.plainJudge(reference, setting) == "solved"
            do throws(PhotonOrchardError) {
                let built: Level = try Compiler.build(recipe, setting: setting, id: "po-key", budget: 60)
                #expect(!solves && built.prismDirections == setting.directions)
            } catch {
                #expect(solves && error.reasonCode == "r3-g17.startSolved")
            }
        }
    }

    // MARK: Walk = trace and generation (T-R03G1703-008)

    @Test(arguments: 0..<5) func theWalkEqualsTheTraceInEveryStandardShape(band: Int) throws {
        let shape: PhotonBandShape = Manifest.standard.shapes[band]
        var drafted: Int = 0
        var beams: Int = 0
        var rejections: [String: Int] = [:]
        for draw in 0..<20 {
            let index: Int = 10_000 + band * 100 + draw
            var random: SeededRandom = Self.generator(index)
            switch Compiler.draft(shape, random: &random) {
            case .failure(let rejection):
                #expect(["blocked", "loop", "clash", "sparse"].contains(rejection.reason))
                rejections[rejection.reason, default: 0] += 1
            case .success(let draft):
                drafted += 1
                beams += draft.beams.count
                try Self.confirmWalk(draft)
                Self.confirmInsideShape(draft, shape: shape)
                // The same seed gives the same draft and leaves the generator in the same state.
                var again: SeededRandom = Self.generator(index)
                if case .success(let repeated) = Compiler.draft(shape, random: &again) {
                    #expect(repeated.recipe == draft.recipe && repeated.beams == draft.beams)
                    #expect(again.int(0...1_000_000) == random.int(0...1_000_000))
                } else {
                    Issue.record("the same seed refused the draft")
                }
            }
        }
        #expect(drafted >= 1, "band \(band) drafts")
        print("PROBE compiler-walk band \(band) drafts \(drafted) beams \(beams) rejections \(rejections)")
    }

    /// Every beam of `draft` against `PhotonOrchardField.trace` and the plain trace at the hidden target (spec
    /// clarify Q2): cells, hues, final hue and fruit; no decoy or leaf on any path; every beam prism on a path; the
    /// target solves.
    static func confirmWalk(_ draft: PhotonOrchardCompiler.Draft) throws {
        let recipe: PhotonRecipe = draft.recipe
        let level: Level = try #require(Compiler.traceLevel(recipe), "a trace level")
        #expect(draft.beams.count == recipe.emitterCells.count)
        #expect(Field.physicalJudge(level, recipe.target) == .solved)
        #expect(O.plainJudge(level, recipe.target) == "solved")
        var onPaths: Set<[Int]> = []
        for beam in draft.beams {
            let traced: BeamReadout = Field.trace(level, recipe.target, emitter: beam.emitter)
            #expect(traced.path == beam.cells && traced.hues == beam.hues)
            #expect(traced.finalHue == beam.finalHue && traced.end == .fruit(beam.fruit))
            #expect(beam.fruit >= 0 && beam.fruit < recipe.fruitHues.count)
            if beam.fruit >= 0 && beam.fruit < recipe.fruitHues.count {
                #expect(recipe.fruitHues[beam.fruit] == beam.finalHue.rawValue, "the fruit holds the beam's hue")
            }
            let plain: O.PlainBeam = O.plainTrace(level, recipe.target, emitter: beam.emitter)
            let cells: [[Int]] = Self.stored(beam.cells)
            var hues: [Int] = []
            for hue in beam.hues { hues.append(hue.rawValue) }
            #expect(plain.cells == cells && plain.hues == hues && plain.end == "f\(beam.fruit)")
            for cell in cells { onPaths.insert(cell) }
        }
        for index in 0..<recipe.prismCells.count {
            #expect(onPaths.contains(recipe.prismCells[index]) == (index < draft.beamPrisms), "prism \(index)")
        }
        for cell in recipe.leafCells { #expect(!onPaths.contains(cell), "leaf \(cell)") }
    }

    /// The shape rules of a draft, restated (spec clarify Q2 and the band table).
    static func confirmInsideShape(_ draft: PhotonOrchardCompiler.Draft, shape: PhotonBandShape) {
        let recipe: PhotonRecipe = draft.recipe
        let prisms: Int = recipe.prismCells.count
        #expect(shape.sizes.contains(recipe.size))
        #expect(shape.emitters.contains(recipe.emitterCells.count))
        #expect(draft.beamPrisms <= recipe.emitterCells.count * shape.bends.upperBound)
        #expect(shape.decoys.contains(prisms - draft.beamPrisms))
        #expect(shape.foliage.contains(recipe.leafCells.count))
        let turnable: [Int] = Self.plainTurnable(recipe)
        #expect(turnable.count == shape.turnable)
        for prism in turnable { #expect(prism < draft.beamPrisms, "turnable prism \(prism) lies on a beam") }
        #expect(recipe.pinned == recipe.pinned.sorted())
        if !shape.shifts {
            for shift in recipe.prismShifts { #expect(shift == 0) }
        }
        if recipe.size[2] == 1 {
            for direction in recipe.emitterDirections { #expect(direction != 2 && direction != 5) }
            for index in 0..<draft.beamPrisms {
                let direction: Int = recipe.target.directions[index]
                #expect(direction != 2 && direction != 5)
            }
        }
        #expect(recipe.start == recipe.target && recipe.slack == shape.slack)
        #expect(recipe.idea == nil && recipe.note == nil)
    }

    @Test func blockedClashAndSparseAreReached() {
        var counts: [String: Int] = [:]
        for band in [3, 4] {
            let shape: PhotonBandShape = Manifest.standard.shapes[band]
            for draw in 0..<200 {
                var random: SeededRandom = Self.generator(30_000 + band * 1_000 + draw)
                switch Compiler.draft(shape, random: &random) {
                case .success: counts["drafted", default: 0] += 1
                case .failure(let rejection): counts[rejection.reason, default: 0] += 1
                }
            }
        }
        #expect(counts["blocked", default: 0] >= 1, "blocked reached")
        #expect(counts["clash", default: 0] >= 1, "clash reached")
        var sparse: Int = 0
        for draw in 0..<5 {
            var random: SeededRandom = Self.generator(40_000 + draw)
            let reason: String = Self.outcome(Compiler.generate(F.exhaustedShape, random: &random))
            #expect(reason == "sparse" || reason == "blocked", "exhausted draw \(draw): \(reason)")
            if reason == "sparse" { sparse += 1 }
        }
        #expect(sparse >= 1, "sparse reached")
        print("PROBE compiler-draft-reasons \(counts) sparse \(sparse)")
    }

    @Test func generationIsDeterministic() {
        for band in 0..<5 {
            let shape: PhotonBandShape = Manifest.standard.shapes[band]
            for draw in 0..<4 {
                var first: SeededRandom = Self.generator(50_000 + band * 10 + draw)
                var second: SeededRandom = Self.generator(50_000 + band * 10 + draw)
                let one: Result<PhotonRecipe, CurriculumRejection> = Compiler.generate(shape, random: &first)
                let two: Result<PhotonRecipe, CurriculumRejection> = Compiler.generate(shape, random: &second)
                #expect(Self.outcome(one) == Self.outcome(two))
                if case .success(let left) = one, case .success(let right) = two { #expect(left == right) }
                #expect(first.int(0...1_000_000) == second.int(0...1_000_000))
            }
        }
    }

    // MARK: Trace level, twin and screen (T-R03G1703-008, 015)

    @Test(arguments: 0..<5) func twinAndScreenAgreeWithTheSolver(band: Int) throws {
        let shape: PhotonBandShape = Manifest.standard.shapes[band]
        var generated: Int = 0
        var competitors: Int = 0
        for draw in 0..<20 {
            var random: SeededRandom = Self.generator(20_000 + band * 100 + draw)
            guard case .success(let recipe) = Compiler.generate(shape, random: &random) else { continue }
            generated += 1
            #expect(Compiler.twin(recipe) == nil, "a generated draft has no twin")
            let level: Level = try #require(Compiler.traceLevel(recipe), "band \(band) draw \(draw)")
            let witness: PhotonWitness = try #require(try Self.solved(level))
            let brute: [[Int]] = S.brute(level).solutions
            let goal: [Int] = S.values(level, recipe.target)
            #expect(brute.count == witness.solutionCount && brute.contains(goal))
            let rival: PhotonSetting? = Compiler.screen(recipe)
            #expect((rival == nil) == (witness.solutionCount == 1), "band \(band) draw \(draw)")
            var expected: [Int]? = nil
            for solution in brute where solution != goal && expected == nil { expected = solution }
            #expect(rival.map { S.values(level, $0) } == expected)
            if let rival {
                competitors += 1
                if let fixed = Compiler.repair(recipe, competitor: rival, mostLeaves: 16) {
                    try Self.confirmRepair(recipe, fixed: fixed, rival: rival)
                }
            }
        }
        #expect(generated >= 1, "band \(band) generated drafts")
        print("PROBE compiler-screen band \(band) generated \(generated) competitors \(competitors)")
    }

    /// A repair's effect, restated: one leaf appended on a cell of the competitor's traced beams that holds no object
    /// and no target beam enters; the target's beams unchanged; the competitor no longer solves.
    static func confirmRepair(_ recipe: PhotonRecipe, fixed: PhotonRecipe, rival: PhotonSetting) throws {
        #expect(fixed.leafCells.count == recipe.leafCells.count + 1)
        #expect(Array(fixed.leafCells.prefix(recipe.leafCells.count)) == recipe.leafCells)
        let leaf: [Int] = try #require(fixed.leafCells.last)
        let before: Level = try #require(Compiler.traceLevel(recipe))
        let after: Level = try #require(Compiler.traceLevel(fixed))
        var rivalCells: Set<[Int]> = []
        for emitter in 0..<recipe.emitterCells.count {
            for cell in Self.stored(Field.trace(before, rival, emitter: emitter).path) { rivalCells.insert(cell) }
            let old: BeamReadout = Field.trace(before, recipe.target, emitter: emitter)
            let new: BeamReadout = Field.trace(after, fixed.target, emitter: emitter)
            #expect(old == new, "target beam \(emitter) unchanged")
            #expect(!Self.stored(old.path).contains(leaf))
        }
        #expect(rivalCells.contains(leaf), "the leaf lies on the competitor's beams")
        #expect(Field.physicalJudge(after, rival) != .solved, "the competitor no longer solves")
        #expect(Field.physicalJudge(after, fixed.target) == .solved)
    }

    @Test func theForkIsRepairedByOneLeaf() throws {
        let recipe: PhotonRecipe = F.fork
        #expect(Compiler.twin(recipe) == nil)
        let rival: PhotonSetting = try #require(Compiler.screen(recipe))
        #expect(rival.directions == [0, 0, 1])  // MODEL: agent A check (screen (0,))
        let fixed: PhotonRecipe = try #require(Compiler.repair(recipe, competitor: rival, mostLeaves: 1))
        #expect(fixed.leafCells == [[2, 1, 0]])  // MODEL: agent A check (leaf (2, 1, 0))
        try Self.confirmRepair(recipe, fixed: fixed, rival: rival)
        let repaired: PhotonOrchardCompiler.Repaired = try Compiler.repaired(recipe, mostLeaves: 1).get()
        #expect(repaired.rounds == 1 && repaired.recipe == fixed && Compiler.screen(fixed) == nil)
        #expect(Self.outcome(Compiler.repaired(recipe, mostLeaves: 0)) == "ambiguous")
        #expect(Self.outcome(Compiler.repaired(recipe, mostLeaves: 1, maxRounds: 0)) == "ambiguous")
        // MODEL: agent A check (1 solution, 2 moves, work 7, certificate 6, contrast p0 +1 unripe:0::0).
        let fixedWitnessLevel: Level = try Self.keyLevel(fixed)
        let witness: PhotonWitness = try #require(try Self.solved(fixedWitnessLevel))
        #expect(witness.solutionCount == 1 && witness.moveCount == 2 && witness.work == 7)
        #expect(witness.certificate?.entries.count == 6)
        #expect(S.contrastText(witness.contrast) == "p0+1 -> unripe:0::0")
        let forkLevel: Level = try Self.keyLevel(recipe)
        let fixedLevel: Level = try Self.keyLevel(fixed)
        #expect(Self.outcome(Compiler.accept(forkLevel, target: recipe.target, moves: 1...12, slack: 3)) == "ambiguous")
        #expect(Self.outcome(Compiler.accept(fixedLevel, target: fixed.target, moves: 1...12, slack: 3)) == "accepted")
    }

    @Test func theRepairsNilPaths() throws {
        let recipe: PhotonRecipe = F.fork
        let rival: PhotonSetting = PhotonSetting(directions: [0, 0, 1])
        // Not a setting of the recipe: a short list, a direction outside 0 … 5, a pinned prism moved.
        #expect(Compiler.repair(recipe, competitor: PhotonSetting(directions: [0, 0]), mostLeaves: 4) == nil)
        #expect(Compiler.repair(recipe, competitor: PhotonSetting(directions: [6, 0, 1]), mostLeaves: 4) == nil)
        #expect(Compiler.repair(recipe, competitor: PhotonSetting(directions: [0, 1, 1]), mostLeaves: 4) == nil)
        // The leaves already number the most.
        #expect(Compiler.repair(recipe, competitor: rival, mostLeaves: 0) == nil)
        #expect(Compiler.repair(recipe, competitor: rival, mostLeaves: 1) != nil)
        // No trace level: cx-spare with prism 1 pinned (every setting solves).
        let spare: PhotonRecipe = try F.cxSpareRecipe()
        let stuck: PhotonRecipe = Self.retagged(spare, pinned: [1, 2], idea: .aim, note: "Stuck.")
        #expect(Compiler.traceLevel(stuck) == nil)
        #expect(Compiler.repair(stuck, competitor: PhotonSetting(directions: [0, 3, 2]), mostLeaves: 16) == nil)
        // No free cell the target's beam misses: cx-still's competitor +x enters only objects.
        let still: PhotonRecipe = try F.cxStillRecipe()
        #expect(Compiler.repair(still, competitor: PhotonSetting(directions: [0, 0, 4, 0, 2]), mostLeaves: 16) == nil)
    }

    // MARK: Counterexamples (T-R03G1703-015)

    @Test func cx1ASpareTwinNoLeafCanSeparate() throws {
        let level: Level = try S.cxSpare()
        let witness: PhotonWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 6 && S.values(level, witness.target) == [3, 3])
        #expect(witness.moves == S.turns(1, -1, 2) && witness.work == 43)
        #expect(witness.certificate?.entries.count == 36)
        #expect(S.contrastText(witness.contrast) == "p1+1 -> unripe:0::0")
        let recipe: PhotonRecipe = try F.cxSpareRecipe()
        #expect(Compiler.twin(recipe) == PhotonSetting(directions: [0, 3, 2]))
        #expect(Compiler.traceLevel(recipe) != nil)
        // Refused before any start or solve: the authored check's first step.
        var seen: Set<String> = []
        let refusal: PhotonCurriculumError? = Self.authoredRefusal(recipe, index: 0, band: 0, seen: &seen)
        #expect(refusal == .recipe(index: 0, reason: "twin") && seen.isEmpty)
        // Carried on: the screen finds the twin, no leaf separates it, the acceptance is ambiguous.
        let rival: PhotonSetting = try #require(Compiler.screen(recipe))
        #expect(rival == PhotonSetting(directions: [0, 3, 2]))
        #expect(Compiler.repair(recipe, competitor: rival, mostLeaves: 16) == nil)
        #expect(Self.outcome(Compiler.repaired(recipe, mostLeaves: 16)) == "ambiguous")
        #expect(Self.outcome(Compiler.accept(level, target: recipe.target, moves: 1...12, slack: 3)) == "ambiguous")
        // With prism 1 also pinned no trace level exists: every setting solves, every setting is a twin.
        let stuck: PhotonRecipe = Self.retagged(recipe, pinned: [1, 2], idea: .aim, note: "Stuck.")
        #expect(Compiler.traceLevel(stuck) == nil)
        #expect(Compiler.twin(stuck) == PhotonSetting(directions: [0, 3, 2]))
        var again: Set<String> = []
        let stuckRefusal: PhotonCurriculumError? = Self.authoredRefusal(stuck, index: 0, band: 0, seen: &again)
        #expect(stuckRefusal == .recipe(index: 0, reason: "twin"))
    }

    @Test func cx2AStillCompetitorNoLeafCanSeparate() throws {
        let level: Level = try S.cxStill()
        let witness: PhotonWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 3 && S.values(level, witness.target) == [1])
        #expect(witness.moves == S.turns(0, -1, 2) && witness.work == 7)
        #expect(witness.certificate?.entries.count == 6)
        #expect(S.contrastText(witness.contrast) == "p0+1 -> unripe:0::0")
        let recipe: PhotonRecipe = try F.cxStillRecipe()
        #expect(Compiler.twin(recipe) == nil, "the three routes enter different cells")
        let rival: PhotonSetting = try #require(Compiler.screen(recipe))
        #expect(rival == PhotonSetting(directions: [0, 0, 4, 0, 2]))
        #expect(Compiler.repair(recipe, competitor: rival, mostLeaves: 16) == nil)
        for band in 0..<5 {
            let shape: PhotonBandShape = Manifest.standard.shapes[band]
            #expect(Self.outcome(Compiler.repaired(recipe, mostLeaves: shape.mostLeaves)) == "ambiguous",
                    "band \(band)")
        }
        #expect(Self.outcome(Compiler.accept(level, target: recipe.target, moves: 1...12, slack: 3)) == "ambiguous")
    }

    @Test func cx3AFlaggedOrchardThatSolvesAndATightBudget() throws {
        let flagged: Level = try S.cxFlag()
        let result: PhotonSolverResult = try PhotonOrchardSolver.solve(flagged)
        #expect(S.kind(result) == "solved")
        let witness: PhotonWitness = try #require(S.witness(result))
        #expect(witness.solutionCount == 1 && witness.target == PhotonSetting(directions: [4]))
        #expect(witness.moves == S.turns(0, 1, 3) && witness.work == 7 && witness.contradictsFlag)
        #expect(witness.certificate?.entries.count == 6)
        #expect(S.contrastText(witness.contrast) == "p0+1 -> unripe:1::1")
        let target: PhotonSetting = PhotonSetting(directions: [4])
        #expect(Self.outcome(Compiler.accept(flagged, target: target, moves: 1...12, slack: 3)) == "unverified")
        let plain: Level = try O.cxStop()
        #expect(Self.outcome(Compiler.accept(plain, target: target, moves: 1...12, slack: 3)) == "accepted")
        #expect(Self.outcome(Compiler.accept(plain, target: target, moves: 1...2, slack: 4)) == "outOfBand")
        // cx-tight: rebudgeted to 3 − 1 = 2 turns, below its 3 (analyze F4).
        let tight: Level = try S.cxTight()
        #expect(Self.outcome(Compiler.accept(tight, target: target, moves: 1...12, slack: -1)) == "unverified")
    }

    // MARK: Geometry key (T-R03G1703-015)

    @Test func everyKeyImageOfAuthoredEightKeepsOneSolution() throws {
        let source: PhotonRecipe = Manifest.standardAuthored[7]
        #expect(source.size == [3, 3, 3])
        let key: String = Compiler.geometryKey(source)
        let symmetries: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: GridPoint(x: 3, y: 3, z: 3))
        #expect(symmetries.count == 48)
        var images: Int = 0
        var keyed: Int = 0
        for (index, symmetry) in symmetries.enumerated() {
            for sign in [1, -1] {
                for rotation in 0..<12 {
                    let copy: PhotonRecipe = Self.image(source, permutation: symmetry.permutation,
                                                        reversals: symmetry.reversals, sign: sign,
                                                        rotation: rotation, idea: source.idea, note: source.note)
                    let copyLevel: Level = try Self.keyLevel(copy)
                    let witness: PhotonWitness = try #require(try Self.solved(copyLevel))
                    #expect(witness.solutionCount == 1, "image \(index) \(sign) \(rotation)")
                    images += 1
                    // A sample of the keys: one image per fourth symmetry.
                    if index % 4 == 0 && sign == (index % 8 == 0 ? 1 : -1) && rotation == index % 12 {
                        #expect(Compiler.geometryKey(copy) == key, "image \(index) \(sign) \(rotation)")
                        keyed += 1
                    }
                }
            }
        }
        #expect(images == 1_152 && keyed == 12)
    }

    @Test func theGeometryKeyIgnoresSymmetriesAndSeesChanges() throws {
        // Authored 1, 2, 5, 6 and 8: square in x and y, so the x↔y swap keeps their box.
        // MODEL: agent A check (check2) — every copy keeps the model's key, every change gives another.
        for index in [0, 1, 4, 5, 7] {
            let source: PhotonRecipe = Manifest.standardAuthored[index]
            let key: String = Compiler.geometryKey(source)
            let identity: [Int] = [0, 1, 2]
            let straight: [Bool] = [false, false, false]
            var copies: [PhotonRecipe] = []
            copies.append(Self.image(source, permutation: identity, reversals: straight, sign: 1, rotation: 5,
                                     idea: source.idea, note: source.note))
            copies.append(Self.image(source, permutation: identity, reversals: straight, sign: -1, rotation: 0,
                                     idea: source.idea, note: source.note))
            copies.append(Self.image(source, permutation: identity, reversals: [true, false, false], sign: 1,
                                     rotation: 0, idea: source.idea, note: source.note))
            copies.append(Self.image(source, permutation: [1, 0, 2], reversals: straight, sign: 1, rotation: 0,
                                     idea: source.idea, note: source.note))
            copies.append(Self.relisted(source))
            copies.append(Self.retagged(source, start: source.target.directions, idea: nil, note: nil))
            for copy in copies { #expect(Compiler.geometryKey(copy) == key, "authored \(index + 1)") }
            // Four single changes: a fruit moved to the first empty cell, a shift, a pin, a target direction.
            var changes: [PhotonRecipe] = []
            changes.append(Self.movedFruit(source))
            var shifts: [Int] = source.prismShifts
            shifts[0] = Self.plainWrap(shifts[0] + 1)
            changes.append(Self.reshifted(source, shifts))
            var pinned: Set<Int> = Set(source.pinned)
            if pinned.contains(0) { pinned.remove(0) } else { pinned.insert(0) }
            changes.append(Self.retagged(source, pinned: pinned.sorted(), idea: source.idea, note: source.note))
            var target: [Int] = source.target.directions
            target[0] = (target[0] + 1) % 6
            changes.append(Self.retagged(source, target: target, idea: source.idea, note: source.note))
            for change in changes { #expect(Compiler.geometryKey(change) != key, "authored \(index + 1)") }
        }
    }

    /// `recipe` with fruit 0 moved to the first cell (x fastest, then y, then z) that holds no object.
    static func movedFruit(_ recipe: PhotonRecipe) -> PhotonRecipe {
        var taken: Set<[Int]> = []
        let lists: [[[Int]]] = [recipe.emitterCells, recipe.prismCells, recipe.fruitCells, recipe.leafCells]
        for list in lists {
            for cell in list { taken.insert(cell) }
        }
        var free: [Int] = [-1, -1, -1]
        search: for z in 0..<recipe.size[2] {
            for y in 0..<recipe.size[1] {
                for x in 0..<recipe.size[0] where !taken.contains([x, y, z]) {
                    free = [x, y, z]
                    break search
                }
            }
        }
        var fruits: [[Int]] = recipe.fruitCells
        fruits[0] = free
        return PhotonRecipe(size: recipe.size, emitterCells: recipe.emitterCells,
                            emitterDirections: recipe.emitterDirections, emitterHues: recipe.emitterHues,
                            prismCells: recipe.prismCells, prismShifts: recipe.prismShifts, pinned: recipe.pinned,
                            fruitCells: fruits, fruitHues: recipe.fruitHues, leafCells: recipe.leafCells,
                            target: recipe.target, start: recipe.start, slack: recipe.slack, idea: recipe.idea,
                            note: recipe.note)
    }

    /// `recipe` with other prism shifts.
    static func reshifted(_ recipe: PhotonRecipe, _ shifts: [Int]) -> PhotonRecipe {
        PhotonRecipe(size: recipe.size, emitterCells: recipe.emitterCells, emitterDirections: recipe.emitterDirections,
                     emitterHues: recipe.emitterHues, prismCells: recipe.prismCells, prismShifts: shifts,
                     pinned: recipe.pinned, fruitCells: recipe.fruitCells, fruitHues: recipe.fruitHues,
                     leafCells: recipe.leafCells, target: recipe.target, start: recipe.start, slack: recipe.slack,
                     idea: recipe.idea, note: recipe.note)
    }

    // MARK: Acceptance (T-R03G1703-008)

    @Test func acceptanceVerdictsOfRealLevels() throws {
        for index in 0..<10 {
            let recipe: PhotonRecipe = Manifest.standardAuthored[index]
            let level: Level = try Self.keyLevel(recipe)
            let witness: PhotonWitness = try Compiler.accept(level, target: recipe.target, moves: 1...12,
                                                             slack: recipe.slack).get()
            #expect(witness.target == recipe.target && witness.solutionCount == 1, "authored \(index + 1)")
            #expect(witness.moveCount == Self.authoredMoves[index] && witness.work == Self.authoredWork[index])
            #expect(witness.certificate?.entries.count == Self.authoredCertificates[index])
            #expect(S.contrastText(witness.contrast) == Self.authoredContrasts[index], "authored \(index + 1)")
            let final: Level = try Compiler.level(from: recipe, id: "po-final",
                                                  budget: witness.moveCount + recipe.slack)
            #expect(PhotonOrchardReplay.verify(final, witness: witness), "authored \(index + 1)")
        }
        let first: PhotonRecipe = Manifest.standardAuthored[0]
        let level: Level = try Self.keyLevel(first)
        #expect(Self.outcome(Compiler.accept(level, target: first.start, moves: 1...12, slack: 4)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: first.target, moves: 1...12, slack: 60)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: first.target, moves: 2...12, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: first.target, moves: 1...12, slack: 4,
                                             budget: 0)) == "invalidLevel")
    }

    // MARK: Ideas (T-R03G1703-020)

    @Test func theIdeasOfOneLevelPerIdea() throws {
        // MODEL: authored.json "ideas" of the 10 authored recipes (aim … grove).
        let expected: [[PhotonIdea]] = [
            [.aim], [.aim, .wrap], [.aim, .tint, .pinned], [.aim, .pinned], [.aim, .tint, .pinned, .pair],
            [.aim, .wrap, .tint, .pinned, .pair, .leaf], [.aim, .wrap, .tint, .pinned, .pair, .leaf, .lift],
            [.aim, .tint, .pinned, .pair, .leaf, .lift, .bruise],
            [.aim, .wrap, .tint, .pinned, .pair, .leaf, .lift, .trio],
            [.aim, .wrap, .tint, .pair, .leaf, .lift, .trio, .grove]]
        let tags: [PhotonIdea] = [.aim, .wrap, .tint, .pinned, .pair, .leaf, .lift, .bruise, .trio, .grove]
        for index in 0..<10 {
            let recipe: PhotonRecipe = Manifest.standardAuthored[index]
            #expect(recipe.idea == tags[index])
            let level: Level = try Self.keyLevel(recipe)
            let witness: PhotonWitness = try #require(try Self.solved(level))
            let ideas: Set<PhotonIdea> = Compiler.ideas(level, witness: witness)
            #expect(ideas == Set(expected[index]), "authored \(index + 1): \(ideas)")
            #expect(ideas.contains(tags[index]))
            #expect(Compiler.isTaught(ideas, band: index / 2) && !Compiler.isTaught(ideas, band: index / 2 - 1))
        }
        for idea in PhotonIdea.allCases {
            let position: Int = tags.firstIndex(of: idea) ?? -1
            #expect(Compiler.introduction(of: idea) == position / 2, "\(idea)")
        }
        // Authored 8 (`bruise`, `lift`) checked as band index 1's first authored recipe is untaught.
        let eight: PhotonRecipe = Manifest.standardAuthored[7]
        var seen: Set<String> = []
        let refusal: PhotonCurriculumError? = Self.authoredRefusal(eight, index: 2, band: 1, seen: &seen)
        #expect(refusal == .recipe(index: 2, reason: "untaught") && seen.isEmpty)
    }

    // MARK: Authored checks

    @Test func theAuthoredChecks() throws {
        for band in 0..<5 {
            var seen: Set<String> = []
            for position in 0..<2 {
                let index: Int = band * 2 + position
                let accepted: PhotonOrchardCompiler.Accepted =
                    try Compiler.checkAuthored(Manifest.standardAuthored[index], index: index, band: band,
                                               seen: &seen)
                #expect(accepted.slot == position && accepted.attempt == 0 && accepted.repairs == 0)
                #expect(accepted.witness.moveCount == Self.authoredMoves[index])
            }
            #expect(seen.count == 4, "band \(band): two keys and two fingerprints")
            let repeated: PhotonCurriculumError? = Self.authoredRefusal(Manifest.standardAuthored[band * 2],
                                                                        index: band * 2, band: band, seen: &seen)
            #expect(repeated == .recipe(index: band * 2, reason: "duplicate"))
        }
        var fresh: Set<String> = []
        let still: PhotonRecipe = try F.cxStillRecipe()
        let stillRefusal: PhotonCurriculumError? = Self.authoredRefusal(still, index: 3, band: 1, seen: &fresh)
        #expect(stillRefusal == .recipe(index: 3, reason: "ambiguous"))
        let forkRefusal: PhotonCurriculumError? = Self.authoredRefusal(F.fork, index: 1, band: 1, seen: &fresh)
        #expect(forkRefusal == .recipe(index: 1, reason: "ambiguous"))
        #expect(fresh.isEmpty)
    }

    // MARK: Compilation and the report (T-R03G1703-008, 024)

    @Test func theSmallManifestCompilesBandByBand() throws {
        let manifest: PhotonCurriculumManifest = try F.smallManifest()
        var entries: [PhotonCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part: (entries: [PhotonCurriculumEntry], rejections: [String: Int]) =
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
        let catalog: PhotonOrchardCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries && catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        var keys: Set<String> = []
        var fingerprints: Set<String> = []
        for index in 0..<entries.count {
            try Self.confirmEntry(entries[index], index: index, manifest: manifest,
                                  previous: index > 0 ? entries[index - 1] : nil)
            keys.insert(Compiler.geometryKey(Compiler.recipe(of: entries[index])))
            fingerprints.insert(entries[index].level.fingerprint)
        }
        #expect(keys.count == 100 && fingerprints.count == 100)
        var slots: [Set<Int>] = Array(repeating: [], count: 5)
        for entry in entries where !entry.authored {
            #expect(slots[entry.band].insert(entry.slot).inserted, "slots distinct in band \(entry.band)")
        }
        // compileSlot: every generated slot of the first band equals its stored entry once placed at its index
        // (the seen set of T-013: the band's authored keys and the earlier slots' keys and fingerprints).
        let first: [PhotonCurriculumEntry] = Array(entries[0..<20])
        for slot in 2..<20 {
            var seen: Set<String> = []
            for entry in first where entry.authored || entry.slot < slot {
                for text in Compiler.seenKeys(of: entry) { seen.insert(text) }
            }
            let found: PhotonCurriculumEntry = try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: seen)
            var match: PhotonCurriculumEntry? = nil
            for entry in first where !entry.authored && entry.slot == slot { match = entry }
            let stored: PhotonCurriculumEntry = try #require(match, "slot \(slot) is stored")
            #expect(found.index == slot && found.slot == slot && found.attempt == stored.attempt)
            #expect(found.target == stored.target && found.turns == stored.turns && found.work == stored.work)
            #expect(found.repairs == stored.repairs && found.contrast == stored.contrast)
            #expect(found.level.budget == stored.level.budget)
            #expect(try Compiler.placed(found, manifest: manifest, index: stored.index) == stored, "slot \(slot)")
        }
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    /// One compiled entry of the small manifest, restated.
    static func confirmEntry(_ entry: PhotonCurriculumEntry, index: Int, manifest: PhotonCurriculumManifest,
                             previous: PhotonCurriculumEntry?) throws {
        let varieties: [LevelVariety] = Compiler.varieties(manifest)
        #expect(varieties.count == 100)
        #expect(entry.index == index && entry.band == index / 20)
        #expect(entry.level.id == CurriculumText.levelID(prefix: "po", index: index))
        #expect(entry.level.id == "po-" + String(format: "%03d", index + 1))
        #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
        #expect(entry.authored == (index % 20 < 2))
        #expect(entry.moveCount == entry.turns.count && entry.solutionCount == 1)
        #expect(Compiler.varietySpec.palettes.contains(entry.palette))
        #expect(entry.palette == varieties[index].paletteID && entry.variety == varieties[index].values)
        #expect(S.brute(entry.level).solutions == [S.values(entry.level, entry.target)], "\(entry.level.id)")
        #expect(Field.physicalJudge(entry.level, entry.target) == .solved)
        #expect(!entry.level.certifiedImpossible)
        if entry.authored {
            let authored: PhotonRecipe = Manifest.standardAuthored[entry.band * 2 + index % 20]
            #expect(entry.idea == authored.idea && entry.note == authored.note)
            #expect(entry.level.startSetting == authored.start && entry.target == authored.target)
            #expect(entry.level.budget == entry.moveCount + authored.slack)
            #expect(entry.slot == index % 20 && entry.attempt == 0 && entry.repairs == 0)
        } else {
            let shape: PhotonBandShape = manifest.shapes[entry.band]
            #expect(entry.idea == nil && entry.note == nil)
            #expect(entry.level.budget == entry.moveCount + 4 && shape.moves.contains(entry.moveCount))
            #expect(entry.slot >= 2 && entry.slot < 20 && entry.attempt >= 0 && entry.attempt < 300)
            #expect((0...8).contains(entry.repairs) && entry.level.leafCells.count <= shape.mostLeaves)
            #expect(shape.sizes.contains(entry.level.size) && entry.level.turnablePrisms.count == 1)
            #expect(shape.emitters.contains(entry.level.emitterCells.count))
            if let previous, !previous.authored { #expect(previous.moveCount <= entry.moveCount, "generated order") }
        }
        let witness: PhotonWitness = PhotonWitness(
            target: entry.target, moves: entry.turns, changedEntries: 0, solutionCount: entry.solutionCount,
            work: entry.work, contrast: entry.contrast, certificate: nil, contradictsFlag: false)
        #expect(PhotonOrchardReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
        #expect(Compiler.isTaught(Compiler.ideas(entry.level, witness: witness), band: entry.band))
        let recipe: PhotonRecipe = Compiler.recipe(of: entry)
        #expect(Compiler.screen(recipe) == nil && Compiler.twin(recipe) == nil, "\(entry.level.id)")
    }

    @Test func anExhaustedBandReportsItsAttempts() throws {
        var shapes: [PhotonBandShape] = F.smallShapes
        shapes[0] = F.exhaustedShape
        let manifest: PhotonCurriculumManifest = try F.smallManifest(shapes: shapes)
        do throws(PhotonCurriculumError) {
            _ = try Compiler.compileBand(manifest, band: 0)
            Issue.record("the exhausted band compiled")
        } catch {
            guard case .exhausted(let band, let level, let rejections) = error else {
                Issue.record("unexpected refusal \(error)")
                return
            }
            #expect(band == 0 && level == 2)
            var total: Int = 0
            for (reason, count) in rejections {
                #expect(reason == "blocked" || reason == "sparse", "reason \(reason)")
                total += count
            }
            #expect(total == 5)
            print("PROBE compiler-exhausted rejections \(rejections)")
        }
    }

    @Test func authoredRefusalsAndTheCrossBandDuplicate() throws {
        var failing: [PhotonRecipe] = Manifest.standardAuthored
        failing[2] = try F.cxStillRecipe()
        let first: PhotonCurriculumManifest = try F.smallManifest(authored: failing)
        #expect(throws: PhotonCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }
        var spare: [PhotonRecipe] = Manifest.standardAuthored
        spare[0] = try F.cxSpareRecipe()
        let second: PhotonCurriculumManifest = try F.smallManifest(authored: spare)
        #expect(throws: PhotonCurriculumError.recipe(index: 0, reason: "twin")) {
            _ = try Compiler.compileBand(second, band: 0)
        }
        #expect(throws: PhotonCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }
        #expect(throws: PhotonCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 1, seen: [])
        }
        #expect(throws: PhotonCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 20, seen: [])
        }
        // An x-mirrored, hue-rotated (r = 5) copy of authored 3 opens band index 4: the same orchard twice.
        let source: PhotonRecipe = Manifest.standardAuthored[2]
        let copy: PhotonRecipe = Self.image(source, permutation: [0, 1, 2], reversals: [true, false, false], sign: 1,
                                            rotation: 5, idea: .trio, note: "A mirrored copy of the tinted glass.")
        // MODEL: agent A check (check3) of the mirrored copy of authored 3.
        #expect(copy.emitterCells == [[1, 1, 0]] && copy.emitterDirections == [0] && copy.emitterHues == [4])
        #expect(copy.prismCells == [[3, 1, 0], [3, 0, 0], [2, 0, 0], [0, 2, 0]])
        #expect(copy.prismShifts == [10, 7, 1, 4] && copy.pinned == [1, 2, 3])
        #expect(copy.fruitCells == [[0, 0, 0]] && copy.fruitHues == [10])
        #expect(copy.target.directions == [4, 3, 3, 5] && copy.start.directions == [1, 3, 3, 5])
        #expect(Compiler.geometryKey(copy) == Compiler.geometryKey(source), "the mirror is the same orchard")
        let copyLevel: Level = try Self.keyLevel(copy)
        let sourceLevel: Level = try Self.keyLevel(source)
        #expect(copyLevel.fingerprint != sourceLevel.fingerprint)
        var seen: Set<String> = []
        let accepted: PhotonOrchardCompiler.Accepted = try Compiler.checkAuthored(copy, index: 8, band: 4,
                                                                                  seen: &seen)
        #expect(accepted.witness.solutionCount == 1 && accepted.witness.moveCount == 3)
        var authored: [PhotonRecipe] = Manifest.standardAuthored
        authored[8] = copy
        let manifest: PhotonCurriculumManifest = try F.smallManifest(authored: authored)
        #expect(throws: PhotonCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }

    @Test func theCandidateStepReportsOnlyNamedReasons() throws {
        let shape: PhotonBandShape = F.smallShapes[2]
        var counts: [String: Int] = [:]
        var accepted: Int = 0
        for draw in 0..<60 {
            var random: SeededRandom = Self.generator(130_000 + draw)
            switch Compiler.candidate(shape, band: 2, random: &random, seen: []) {
            case .success(let found):
                accepted += 1
                #expect(found.order == found.value.witness.moveCount && found.value.witness.isUnique)
                #expect(found.key == Compiler.geometryKey(found.value.recipe))
                let keyed: Level = try Self.keyLevel(found.value.recipe)
                #expect(found.fingerprint == keyed.fingerprint)
                #expect(found.value.repairs >= 0 && found.value.repairs <= Compiler.maxRepairs)
                var again: SeededRandom = Self.generator(130_000 + draw)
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

    // MARK: Convergence (T-R03G1703-045, 047)

    /// The rejection keys the candidate step can give before it draws a start (generate, then the repair loop).
    static let beforeStart: [String] = ["blocked", "loop", "clash", "sparse", "targetFails", "invalidLevel", "twin",
                                        "ambiguous"]

    /// `shape` with the move range `moves` (everything else kept).
    static func reranged(_ shape: PhotonBandShape, moves: ClosedRange<Int>) -> PhotonBandShape {
        PhotonBandShape(name: shape.name, sizes: shape.sizes, emitters: shape.emitters, bends: shape.bends,
                        decoys: shape.decoys, foliage: shape.foliage, turnable: shape.turnable, shifts: shape.shifts,
                        mostLeaves: shape.mostLeaves, moves: moves, slack: shape.slack, ideas: shape.ideas,
                        attempts: shape.attempts)
    }

    /// `noCandidate` (spec edge cases): with 1 turnable prism a start lies at most 3 ring steps from the target (half
    /// width 3 on a ring of 6), so a move range of 4 … 4 has no start. `started(_:moves:random:)` returns nil for it
    /// on every repaired draft of band index 0's small shape, and `candidate` with that range refuses each attempt
    /// that passes generate and the repair loop as exactly `noCandidate` (deterministic seeds).
    @Test func noCandidateIsReachedBeyondTheRingDistances() throws {
        let base: PhotonBandShape = F.smallShapes[0]
        #expect(base.turnable == 1 && Compiler.directionHalfWidth == 3 && Compiler.ring == 6)
        let farthest: Int = base.turnable * Compiler.directionHalfWidth
        let beyond: ClosedRange<Int> = (farthest + 1)...(farthest + 1)
        let shape: PhotonBandShape = Self.reranged(base, moves: beyond)
        var counts: [String: Int] = [:]
        var repairedDrafts: Int = 0
        for draw in 0..<40 {
            let index: Int = 160_000 + draw
            // The steps before the start, drawn as the candidate step draws them.
            var replay: SeededRandom = Self.generator(index)
            var passed: Bool = false
            if case .success(let draft) = Compiler.generate(shape, random: &replay),
               case .success(let fixed) = Compiler.repaired(draft, mostLeaves: shape.mostLeaves) {
                passed = true
                repairedDrafts += 1
                let drawn: Int = replay.int(shape.moves)
                #expect(drawn == farthest + 1)
                var direct: SeededRandom = replay
                #expect(Compiler.started(fixed.recipe, moves: drawn...drawn, random: &direct) == nil, "draw \(draw)")
                var wide: SeededRandom = replay
                #expect(Compiler.started(fixed.recipe, moves: (farthest + 1)...12, random: &wide) == nil,
                        "draw \(draw)")
            }
            var random: SeededRandom = Self.generator(index)
            let result: Result<CurriculumCandidate<PhotonOrchardCompiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: 0, random: &random, seen: [])
            let reason: String = Self.outcome(result)
            counts[reason, default: 0] += 1
            if passed {
                #expect(reason == "noCandidate", "draw \(draw): \(reason)")
                #expect(throws: CurriculumRejection(reason: "noCandidate")) { _ = try result.get() }
            } else {
                #expect(Self.beforeStart.contains(reason), "draw \(draw): \(reason)")
            }
        }
        #expect(repairedDrafts >= 1 && counts["noCandidate", default: 0] == repairedDrafts)
        #expect(counts["accepted", default: 0] == 0)
        print("PROBE compiler-no-candidate repaired \(repairedDrafts) outcomes \(counts)")
    }

    /// The idea gate runs before the duplicate check (plan acceptance order; amendment F16): authored 8 (`bruise`,
    /// `lift`), already seen through the stored po-062 (its copy: `seenKeys(of:)` gives its geometry key and "po-key"
    /// fingerprint), is refused `duplicate` in its own band index 3 but `untaught` as band index 1's first authored
    /// recipe (index 2), and neither refusal changes the seen set.
    @Test func theIdeaGateRunsBeforeTheDuplicateCheck() throws {
        let eight: PhotonRecipe = Manifest.standardAuthored[7]
        #expect(eight.idea == .bruise)
        let catalog: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let stored: PhotonCurriculumEntry = catalog.entries[61]
        #expect(stored.level.id == "po-062" && stored.authored && stored.idea == .bruise && stored.band == 3)
        var held: Set<String> = []
        for text in Compiler.seenKeys(of: stored) { held.insert(text) }
        let keyed: Level = try Self.keyLevel(eight)
        let expected: Set<String> = [Compiler.geometryKey(eight), keyed.fingerprint]
        #expect(held == expected, "po-062 holds authored 8's key and fingerprint")
        // Seen and taught (band index 3): the duplicate check refuses it.
        var inBand: Set<String> = held
        let duplicate: PhotonCurriculumError? = Self.authoredRefusal(eight, index: 7, band: 3, seen: &inBand)
        #expect(duplicate == .recipe(index: 7, reason: "duplicate"))
        #expect(inBand == held)
        // Seen and untaught (band index 1): the idea gate refuses it first.
        var early: Set<String> = held
        let untaught: PhotonCurriculumError? = Self.authoredRefusal(eight, index: 2, band: 1, seen: &early)
        #expect(untaught == .recipe(index: 2, reason: "untaught"))
        #expect(early == held)
    }
}
