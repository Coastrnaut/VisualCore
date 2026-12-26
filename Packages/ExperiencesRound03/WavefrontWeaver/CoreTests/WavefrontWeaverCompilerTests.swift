// WavefrontWeaverCompilerTests — feature R03-G18-03 T-R03G1803-004, 011, 016 and 020 (agent A) (spec clarifications
// Q2, Q4, Q5, the clarify session of 2026-12-25 (the nine draw-order details), §Ideas, §Counterexamples, §Model
// predictions; research D2 … D11, D15; contracts/curriculum.md §Tests). The compiler's exact level of a recipe; the
// five first drafts of spec "Model predictions" with their draw counts and verdicts (hard model values); the node
// helper, the first listed move and the pair rule against the field's readout, the field's move list and an
// every-permutation relabeling oracle on 20 seeded drafts per standard shape; every shape rule of the draft restated;
// `blocked` and `walk`; the walked start and the acceptance checks; the three spec counterexamples with the spec's
// numbers; the repair's nil paths and one target and one forbidden-cell repair; every key image of authored 8 against
// the solver and the geometry key under a mirror, an axis swap, a layer flip and a relisting of 5 authored recipes,
// and under four single changes; the ideas of one level per idea and their introduction, with the idea gate before
// the duplicate check; the compilation of a small five-band manifest (the catalog equals its bands, ids, budgets,
// worlds, slots, plain uniqueness, `compileSlot` per generated slot of its first band) with its rejection report, an
// exhausted band and the cross-band duplicate; every rejection reason of spec clarify Q2 reached by a named case or
// guarded by an asserting test of its argument (T-R03G1803-020), including the three stage guards of the converge
// task T-R03G1803-040: the draft's `invalidLevel` on a shape with no size or no pattern (no draw; the manifest
// refuses both shapes), the probe's goal of every recipe whose probe level builds, and the start's replay of every
// successful walk, the last two on the 20 seeded drafts per standard shape.
//
// `enum WeaveCompilerFixtures` (owned here, referenced by the curriculum and probe tests; tasks.md Ownership): the
// fixed test seed, the small manifest and its shapes (research D11), the exhausted shape, the cross-band manifest, the
// counterexample recipe forms (cx-pair, cx-corner, cx-strand), the five first drafts, the every-permutation relabeling
// oracle `relabelTwinAny(_:)`, the plain node list and `advanced(seed:draws:)`. The small manifest ("ww-small-test",
// seed `derive(0x5EED_1803, index: 0)`, the 10 standard authored recipes, which the authored check never compares with
// the shape) has five shapes "small-1" … "small-5", each with λ 12, walk 1 … 3, moves 1 … 3, slack 4, attempts 300
// and the cumulative standard ideas, and one (lattice size, source count) class per band that no other band and no
// authored recipe has: band index 0 3 × 4 × 1 with 1 source (patterns d, g; no rock; targets 1 … 2; most 4 targets,
// 0 forbidden), 1 4 × 2 × 1 with 1 (g; rocks 1 … 1; otherwise as band index 0), 2 3 × 3 × 1 with 2 (gd, dg; rocks
// 0 … 1; targets 1 … 2; forbidden 0 … 1; most 6 targets, 4 forbidden), 3 3 × 3 × 2 with 1 (g; otherwise as band index
// 2), 4 3 × 4 × 2 with 2 (gd, dg; as band index 2). The exhausted shape is 3 × 3 × 1, λ 12, pattern "ff", no rock,
// targets 1 … 1, forbidden 0 … 0 and attempts 5: every pair swap of two free sources is legal, so every draft is a
// twin.
//
// The expectations are restated from the rules, not from the compiler: node lists by plain ((12 / λ) · d + φ) mod 12
// arithmetic over plain |Δx| + |Δy| + |Δz|, lattice images by plain coordinate arithmetic from each symmetry's
// permutation and reversal flags, uniqueness by `WeaveSolverFixtures.plainCount`, judgements by
// `WeaverFixtures.plainJudge`. The numbers are the spec's (§Counterexamples, the authored table, §Model predictions)
// or the lead's exact model (`.autonomy/private/lead-scripts/g1803`, rerun read-only by agent A on 2026-12-25 for the
// two repair fixtures and the start's `invalidLevel` seed); each model-only number is marked `// MODEL:` with its
// source. Draw counts are compared by generator equality with `advanced(seed:draws:)` (research D15). Seeds derive
// from the fixed constant 0x5EED1803, the manifest seed or the probe's grounding seeds `derive(0x1803 ^ b, index: k)`
// through `SeedDerivation`; no clock, no system random source. Loops, not nested closure literals, build the
// expectations.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

/// One first draft of spec "Model predictions" (attempt 0 of position 2 of a band of the standard manifest).
struct WeaveFirstDraft: Sendable {
    /// The band index 0 … 4.
    let band: Int
    /// The level seed `derive(S, index: 20 · band + 2)`.
    let levelSeed: UInt64
    /// The attempt seed `derive(levelSeed, index: 0)`.
    let attemptSeed: UInt64
    /// The `int` draws of the draft (steps 1 … 5).
    let draftDraws: Int
    /// The `int` draws of the whole attempt (draft, walk length and walk steps).
    let attemptDraws: Int
    /// The drafted size, wavelength, hidden cells and phases, anchored and locked sources, rocks, targets and
    /// forbidden cells.
    let size: [Int]
    let wavelength: Int
    let cells: [[Int]]
    let phases: [Int]
    let anchored: [Int]
    let locked: [Int]
    let rocks: [[Int]]
    let targets: [[Int]]
    let forbidden: [[Int]]
    /// The candidate's verdict: "accepted" or the rejection key.
    let verdict: String
    /// For an accepted draft: the move count, the repair rounds and the hidden placement's line.
    let moves: Int?
    let repairs: Int?
    let line: String?
}

/// The compiler-test fixtures shared with the curriculum and probe tests (see the file header).
enum WeaveCompilerFixtures {
    typealias Compiler = WavefrontWeaverCompiler
    typealias Manifest = WeaveCurriculumManifest

    /// The fixed test constant every compiler-test seed derives from.
    static let testConstant: UInt64 = 0x5EED_1803

    /// The small manifest's seed: `derive(0x5EED_1803, index: 0)`.
    static let seed: UInt64 = SeedDerivation.derive(testConstant, index: 0)

    /// The generator of seeded draft `index` of standard shape `band` (tasks.md T-R03G1803-004, analyze F13):
    /// `SeededRandom(seed: derive(derive(0x5EED_1803, index: 1 + band), index: index))`.
    static func draftGenerator(band: Int, index: Int) -> SeededRandom {
        let shapeSeed: UInt64 = SeedDerivation.derive(testConstant, index: UInt64(1 + band))
        return SeededRandom(seed: SeedDerivation.derive(shapeSeed, index: UInt64(index)))
    }

    /// The probe's grounding generator of attempt `attempt` of band `band` (research D16):
    /// `SeededRandom(seed: derive(0x1803 ^ band, index: attempt))`.
    static func probeGenerator(band: Int, attempt: Int) -> SeededRandom {
        SeededRandom(seed: SeedDerivation.derive(0x1803 ^ UInt64(band), index: UInt64(attempt)))
    }

    /// A fresh generator of `seed` after `draws` calls of `next()` (research D15).
    static func advanced(seed: UInt64, draws: Int) -> SeededRandom {
        var random: SeededRandom = SeededRandom(seed: seed)
        for _ in 0..<max(0, draws) { _ = random.next() }
        return random
    }

    /// The ideas introduced by each band index 0 … 4 (spec §Ideas).
    static let introduced: [[WeaveIdea]] = [[.tune, .slide], [.rock, .detour], [.shadow, .duet], [.depth, .beacon],
                                            [.trio, .stride]]

    /// The cumulative ideas of band index `band` (every idea introduced at or before it).
    static func ideas(through band: Int) -> Set<WeaveIdea> {
        var result: Set<WeaveIdea> = []
        for index in 0...max(0, min(band, introduced.count - 1)) {
            for idea in introduced[index] { result.insert(idea) }
        }
        return result
    }

    /// The roles of the text `pattern` ("g", "d", "f", "b" per source).
    static func roles(_ pattern: String) -> [WeaveRole] {
        var result: [WeaveRole] = []
        for letter in pattern {
            guard let role = WeaveRole(rawValue: String(letter)) else { preconditionFailure("role \(letter)") }
            result.append(role)
        }
        return result
    }

    /// The weave state of `cells` (each [x, y, z]) and `phases`.
    static func state(_ cells: [[Int]], _ phases: [Int]) -> WeaveState {
        WeaverFixtures.state(cells, phases)
    }

    // MARK: The small manifest

    /// The small manifest's lattice size per band index (see the file header).
    static let smallSizes: [[Int]] = [[3, 4, 1], [4, 2, 1], [3, 3, 1], [3, 3, 2], [3, 4, 2]]
    /// The small manifest's role patterns per band index.
    static let smallPatterns: [[String]] = [["d", "g"], ["g"], ["gd", "dg"], ["g"], ["gd", "dg"]]

    /// The small manifest's five shapes (see the file header).
    static let smallShapes: [WeaveBandShape] = makeSmallShapes()

    /// Builds ``smallShapes``.
    static func makeSmallShapes() -> [WeaveBandShape] {
        var result: [WeaveBandShape] = []
        for band in 0..<5 {
            var patterns: [[WeaveRole]] = []
            for text in smallPatterns[band] { patterns.append(roles(text)) }
            let rocks: ClosedRange<Int> = band == 0 ? 0...0 : (band == 1 ? 1...1 : 0...1)
            let forbidden: ClosedRange<Int> = band >= 2 ? 0...1 : 0...0
            result.append(WeaveBandShape(name: "small-\(band + 1)", sizes: [smallSizes[band]], wavelengths: [12],
                                         patterns: patterns, rocks: rocks, targets: 1...2, forbidden: forbidden,
                                         mostTargets: band >= 2 ? 6 : 4, mostForbidden: band >= 2 ? 4 : 0,
                                         walk: 1...3, moves: 1...3, slack: 4, ideas: ideas(through: band),
                                         attempts: 300))
        }
        return result
    }

    /// The exhausted shape (research D11): 3 × 3 × 1, λ 12, pattern "ff", no rock, targets 1 … 1, forbidden 0 … 0,
    /// attempts 5.
    static let exhaustedShape: WeaveBandShape = WeaveBandShape(
        name: "exhausted", sizes: [[3, 3, 1]], wavelengths: [12], patterns: [roles("ff")], rocks: 0...0,
        targets: 1...1, forbidden: 0...0, mostTargets: 4, mostForbidden: 0, walk: 1...3, moves: 1...3, slack: 4,
        ideas: ideas(through: 0), attempts: 5)

    /// ``smallShapes`` with band index 0 replaced by ``exhaustedShape``.
    static let exhaustedShapes: [WeaveBandShape] = makeExhaustedShapes()

    /// Builds ``exhaustedShapes``.
    static func makeExhaustedShapes() -> [WeaveBandShape] {
        var result: [WeaveBandShape] = smallShapes
        result[0] = exhaustedShape
        return result
    }

    /// The small manifest with `shapes` (default ``smallShapes``) and `authored` (default the 10 standard authored
    /// recipes).
    static func smallManifest(shapes: [WeaveBandShape]? = nil,
                              authored: [WeaveRecipe]? = nil) throws(WeaveCurriculumError) -> WeaveCurriculumManifest {
        try WeaveCurriculumManifest(id: "ww-small-test", seed: seed, shapes: shapes ?? smallShapes,
                                    authored: authored ?? Manifest.standardAuthored)
    }

    /// The x-mirrored copy of authored index 2 (authored 3; research D11): hidden glider (2, 1, 0) p11, rock
    /// (3, 2, 0), targets (2, 2, 0), (2, 0, 0), start (0, 2, 0) p11, slack 4, tagged `trio` with its own note.
    static let mirroredRock: WeaveRecipe = WeaveRecipe(
        size: [4, 3, 1], wavelength: 12, anchored: [], locked: [0], rockCells: [[3, 2, 0]],
        targetCells: [[2, 2, 0], [2, 0, 0]], forbiddenCells: [], target: state([[2, 1, 0]], [11]),
        start: state([[0, 2, 0]], [11]), slack: 4, idea: .trio, note: "A rock seen in a mirror.")

    /// The cross-band manifest (research D11, analyze F7): ``smallManifest(shapes:authored:)`` with authored index 8
    /// replaced by ``mirroredRock``.
    static func crossBandManifest() throws(WeaveCurriculumError) -> WeaveCurriculumManifest {
        var authored: [WeaveRecipe] = Manifest.standardAuthored
        authored[8] = mirroredRock
        return try smallManifest(authored: authored)
    }

    // MARK: Counterexample recipes (spec §Counterexamples)

    /// Counterexample 1 as a recipe: r03-g18-cx-pair (3 × 3 × 1, λ 12; two gliders locked at phase 9, hidden at
    /// (0, 0, 0) and (2, 0, 0); target (1, 2, 0); start s0 (0, 1, 0), s1 (2, 0, 0); slack 4).
    static let cxPairRecipe: WeaveRecipe = WeaveRecipe(
        size: [3, 3, 1], wavelength: 12, anchored: [], locked: [0, 1], rockCells: [], targetCells: [[1, 2, 0]],
        forbiddenCells: [], target: state([[0, 0, 0], [2, 0, 0]], [9, 9]), start: state([[0, 1, 0], [2, 0, 0]], [9, 9]),
        slack: 4, idea: .tune, note: "Two gliders that may trade places.")

    /// Counterexample 2 as a recipe: r03-g18-cx-corner (4 × 4 × 1, λ 12; one free source hidden at (0, 0, 0) phase 6;
    /// target (3, 3, 0); start (0, 0, 0) phase 0; slack 4).
    static let cxCornerRecipe: WeaveRecipe = WeaveRecipe(
        size: [4, 4, 1], wavelength: 12, anchored: [], locked: [], rockCells: [], targetCells: [[3, 3, 0]],
        forbiddenCells: [], target: state([[0, 0, 0]], [6]), start: state([[0, 0, 0]], [0]), slack: 4, idea: .tune,
        note: "One far corner seen from five cells.")

    /// Counterexample 3 as a recipe: r03-g18-cx-strand (3 × 1 × 1, λ 12; one glider locked at phase 0, rock
    /// (1, 0, 0), target (2, 0, 0)) with its only weaving placement hidden ((2, 0, 0) p0), start (0, 0, 0) p0, slack 4.
    static let cxStrandRecipe: WeaveRecipe = WeaveRecipe(
        size: [3, 1, 1], wavelength: 12, anchored: [], locked: [0], rockCells: [[1, 0, 0]], targetCells: [[2, 0, 0]],
        forbiddenCells: [], target: state([[2, 0, 0]], [0]), start: state([[0, 0, 0]], [0]), slack: 4, idea: .slide,
        note: "A glider behind a rock.")

    /// The level of counterexample 1 (r03-g18-cx-pair, budget 8).
    static func cxPair() throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try Compiler.level(from: cxPairRecipe, id: "r03-g18-cx-pair", budget: 8)
    }

    /// The level of counterexample 2 (r03-g18-cx-corner, budget 12).
    static func cxCorner() throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try Compiler.level(from: cxCornerRecipe, id: "r03-g18-cx-corner", budget: 12)
    }

    // MARK: First drafts (spec "Model predictions"; clarify_draws.json)

    /// The five first drafts of spec "Model predictions", band indices 0 … 4.
    static let firstDrafts: [WeaveFirstDraft] = [
        WeaveFirstDraft(band: 0, levelSeed: 0x3aaf_3520_231b_9acc, attemptSeed: 0xcefe_8aa3_bb42_7935, draftDraws: 9,
                        attemptDraws: 12, size: [4, 4, 1], wavelength: 12, cells: [[3, 1, 0]], phases: [10],
                        anchored: [0], locked: [], rocks: [], targets: [[2, 0, 0], [3, 3, 0]], forbidden: [],
                        verdict: "accepted", moves: 2, repairs: 0, line: "3,1,0p10"),
        WeaveFirstDraft(band: 1, levelSeed: 0x46e8_af86_d77d_d369, attemptSeed: 0x79c2_ec3a_78a4_7f15, draftDraws: 12,
                        attemptDraws: 16, size: [4, 3, 1], wavelength: 12, cells: [[3, 1, 0]], phases: [11],
                        anchored: [], locked: [], rocks: [[1, 0, 0], [1, 2, 0], [1, 1, 0]],
                        targets: [[2, 1, 0], [3, 0, 0]], forbidden: [], verdict: "outOfBand", moves: nil, repairs: nil,
                        line: nil),
        WeaveFirstDraft(band: 2, levelSeed: 0xa32d_783a_77e1_0157, attemptSeed: 0xb7f3_4770_d51e_1e60, draftDraws: 12,
                        attemptDraws: 12, size: [4, 4, 1], wavelength: 12, cells: [[3, 0, 0], [0, 1, 0]],
                        phases: [11, 9], anchored: [], locked: [0, 1], rocks: [[3, 3, 0], [1, 3, 0]],
                        targets: [[2, 0, 0]], forbidden: [[0, 2, 0]], verdict: "ambiguous", moves: nil, repairs: nil,
                        line: nil),
        WeaveFirstDraft(band: 3, levelSeed: 0x558b_37af_7b91_3d65, attemptSeed: 0x2698_9fbc_6bd3_0722, draftDraws: 11,
                        attemptDraws: 11, size: [4, 3, 2], wavelength: 12, cells: [[0, 1, 1], [1, 1, 1]],
                        phases: [0, 11], anchored: [], locked: [0, 1], rocks: [[0, 2, 0]], targets: [[0, 1, 1]],
                        forbidden: [[0, 0, 0]], verdict: "ambiguous", moves: nil, repairs: nil, line: nil),
        WeaveFirstDraft(band: 4, levelSeed: 0x3ed9_dafe_cc3f_c435, attemptSeed: 0x1d50_a575_de84_6bad, draftDraws: 14,
                        attemptDraws: 14, size: [4, 3, 3], wavelength: 4, cells: [[1, 0, 2], [3, 1, 0], [3, 0, 0]],
                        phases: [6, 3, 6], anchored: [2], locked: [0, 1, 2], rocks: [[0, 0, 0]],
                        targets: [[3, 0, 2], [2, 0, 1], [1, 0, 0]], forbidden: [[1, 1, 0]], verdict: "ambiguous",
                        moves: nil, repairs: nil, line: nil),
    ]

    // MARK: Plain oracles

    /// The cells of the box `size` ([sx, sy, sz]) as [x, y, z], x fastest, by plain loops.
    static func plainCells(_ size: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        guard size.count == 3 else { return result }
        for z in 0..<max(0, size[2]) {
            for y in 0..<max(0, size[1]) {
                for x in 0..<max(0, size[0]) { result.append([x, y, z]) }
            }
        }
        return result
    }

    /// The point [x, y, z] of a `GridPoint`.
    static func triple(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    /// Whether `cell` is a node of `state` at wavelength `wavelength` by plain arithmetic: every source's
    /// ((12 / λ) · (|Δx| + |Δy| + |Δz|) + φ) mod 12 is 0.
    static func plainIsNode(_ cell: [Int], wavelength: Int, state: WeaveState) -> Bool {
        let step: Int = 12 / wavelength
        for source in 0..<min(state.positions.count, state.phases.count) {
            let at: [Int] = triple(state.positions[source])
            let distance: Int = abs(at[0] - cell[0]) + abs(at[1] - cell[1]) + abs(at[2] - cell[2])
            if ((step * distance + state.phases[source]) % 12 + 12) % 12 != 0 { return false }
        }
        return true
    }

    /// The node list of `state` over every cell of `size` (rocks included), x fastest, by plain arithmetic.
    static func plainNodes(_ size: [Int], wavelength: Int, state: WeaveState) -> [[Int]] {
        var result: [[Int]] = []
        for cell in plainCells(size) where plainIsNode(cell, wavelength: wavelength, state: state) {
            result.append(cell)
        }
        return result
    }

    /// The next permutation of `values` in lexicographic order; nil after the last.
    static func nextPermutation(_ values: [Int]) -> [Int]? {
        var result: [Int] = values
        var pivot: Int = result.count - 2
        while pivot >= 0 && result[pivot] >= result[pivot + 1] { pivot -= 1 }
        guard pivot >= 0 else { return nil }
        var swap: Int = result.count - 1
        while result[swap] <= result[pivot] { swap -= 1 }
        result.swapAt(pivot, swap)
        result[(pivot + 1)...].reverse()
        return result
    }

    /// The first relabeling of the hidden placement of `recipe` other than the identity, over every source
    /// permutation in lexicographic order, that anchors and locks allow (an anchored source keeps its cell, a locked
    /// one its phase) and that shows the same plain node list over every cell (the model's `relabel_twin_any`); nil
    /// when there is none. The permutation p puts source p[k]'s cell and phase at source k.
    static func relabelTwinAny(_ recipe: WeaveRecipe) -> [Int]? {
        let count: Int = recipe.target.positions.count
        let hidden: WeaveState = recipe.target
        let wanted: [[Int]] = plainNodes(recipe.size, wavelength: recipe.wavelength, state: hidden)
        var permutation: [Int] = Array(0..<count)
        while let next = nextPermutation(permutation) {
            permutation = next
            var legal: Bool = true
            for source in 0..<count {
                if recipe.anchored.contains(source), hidden.positions[permutation[source]] != hidden.positions[source] {
                    legal = false
                }
                if recipe.locked.contains(source), hidden.phases[permutation[source]] != hidden.phases[source] {
                    legal = false
                }
            }
            guard legal else { continue }
            var positions: [GridPoint] = []
            var phases: [Int] = []
            for source in 0..<count {
                positions.append(hidden.positions[permutation[source]])
                phases.append(hidden.phases[permutation[source]])
            }
            let relabeled: WeaveState = WeaveState(positions: positions, phases: phases)
            if plainNodes(recipe.size, wavelength: recipe.wavelength, state: relabeled) == wanted { return permutation }
        }
        return nil
    }

    // MARK: Cached compilations

    /// The small manifest's compilation, compiled once per process.
    static let smallCatalog: Result<WavefrontWeaverCurriculum, WeaveCurriculumError> = compileSmall()

    /// Compiles the small manifest.
    static func compileSmall() -> Result<WavefrontWeaverCurriculum, WeaveCurriculumError> {
        do throws(WeaveCurriculumError) {
            return .success(try Compiler.compile(try smallManifest()))
        } catch {
            return .failure(error)
        }
    }
}

@Suite struct WavefrontWeaverCompilerTests {
    typealias Compiler = WavefrontWeaverCompiler
    typealias Level = WavefrontWeaverLevel
    typealias Field = WavefrontWeaverField
    typealias Manifest = WeaveCurriculumManifest
    typealias F = WeaveCompilerFixtures
    typealias S = WeaveSolverFixtures

    /// The named rejection keys of spec clarify Q2 (each key once).
    static let reasons: Set<String> = ["blocked", "twin", "frozen", "invalidLevel", "uncertified", "targetFails",
                                       "unsolvable", "undecided", "ambiguous", "walk", "stranded", "trivial",
                                       "outOfBand", "overBudget", "noContrast", "unverified", "untaught",
                                       "duplicate"]

    /// The ideas of each authored level, written out from spec §Ideas (MODEL: g1803/authored.json "ideas").
    static let authoredIdeas: [Set<WeaveIdea>] = [
        [.tune], [.slide], [.slide, .rock], [.slide, .rock, .detour], [.slide, .shadow],
        [.tune, .slide, .rock, .duet], [.slide, .rock, .shadow, .depth], [.slide, .shadow, .depth, .beacon],
        [.tune, .slide, .rock, .shadow, .duet, .depth, .trio],
        [.tune, .slide, .rock, .shadow, .duet, .depth, .beacon, .stride, .trio],
    ]

    // MARK: Building blocks

    /// The rejection key of a result, or "accepted".
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The "ww-key" level of `recipe` at budget 60.
    static func keyLevel(_ recipe: WeaveRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: "ww-key", budget: 60)
    }

    /// The standard shape of band index `band`.
    static func standardShape(_ band: Int) -> WeaveBandShape {
        Manifest.standard.shapes[band]
    }

    /// The draft of seeded draft `index` of standard shape `band`; nil when the draft is rejected.
    static func seededDraft(band: Int, index: Int) -> WeaveRecipe? {
        var random: SeededRandom = F.draftGenerator(band: band, index: index)
        guard case .success(let recipe) = Compiler.draft(standardShape(band), random: &random) else { return nil }
        return recipe
    }

    /// The level refusal of building `recipe` at `state`, or nil when it builds.
    static func buildRefusal(_ recipe: WeaveRecipe, state: WeaveState) -> WavefrontWeaverError? {
        do throws(WavefrontWeaverError) {
            _ = try Compiler.build(recipe, state: state, id: "ww-key", budget: 60)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `checkAuthored(recipe, index:, band:)` with `seen`, or nil when it passes.
    static func authoredRefusal(_ recipe: WeaveRecipe, index: Int, band: Int,
                                seen: Set<String> = []) -> WeaveCurriculumError? {
        var known: Set<String> = seen
        do throws(WeaveCurriculumError) {
            try Compiler.checkAuthored(recipe, index: index, band: band, seen: &known)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compileBand(manifest, band:)`, or nil when it compiles.
    static func bandRefusal(_ manifest: Manifest, band: Int) -> WeaveCurriculumError? {
        do throws(WeaveCurriculumError) {
            _ = try Compiler.compileBand(manifest, band: band)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compile(manifest)`, or nil when it compiles.
    static func compileRefusal(_ manifest: Manifest) -> WeaveCurriculumError? {
        do throws(WeaveCurriculumError) {
            _ = try Compiler.compile(manifest)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `compileSlot(manifest, band:, slot:, seen: [])`, or nil when it compiles.
    static func slotRefusal(_ manifest: Manifest, band: Int, slot: Int) -> WeaveCurriculumError? {
        do throws(WeaveCurriculumError) {
            _ = try Compiler.compileSlot(manifest, band: band, slot: slot, seen: [])
            return nil
        } catch {
            return error
        }
    }

    /// The solver refusal of solving `level` from `start` with `budget`, or nil when it solves.
    static func solveRefusal(_ level: Level, start: WeaveState?, budget: Int) -> WeaveSolverError? {
        do throws(WeaveSolverError) {
            _ = try WavefrontWeaverSolver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The small manifest's catalog (compiled once per process).
    static func smallCatalog() throws -> WavefrontWeaverCurriculum {
        try F.smallCatalog.get()
    }

    /// The image [x, y, z] of `cell` in `size` under `symmetry`, by plain arithmetic from its permutation and reversal
    /// flags: coordinate j is c[permutation[j]], reversed as size[j] − 1 − value when flag j is set.
    static func plainImage(_ cell: [Int], symmetry: LatticeSymmetry, size: [Int]) -> [Int] {
        var result: [Int] = [0, 0, 0]
        for axis in 0..<3 {
            let value: Int = cell[symmetry.permutation[axis]]
            result[axis] = symmetry.reversals[axis] ? size[axis] - 1 - value : value
        }
        return result
    }

    /// The cells of `list` under `symmetry` in `size`, in list order.
    static func plainImages(_ list: [[Int]], symmetry: LatticeSymmetry, size: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for cell in list { result.append(plainImage(cell, symmetry: symmetry, size: size)) }
        return result
    }

    /// `state` with every cell under `symmetry` in `size`.
    static func imageState(_ state: WeaveState, symmetry: LatticeSymmetry, size: [Int]) -> WeaveState {
        var cells: [[Int]] = []
        for position in state.positions { cells.append(F.triple(position)) }
        return F.state(plainImages(cells, symmetry: symmetry, size: size), state.phases)
    }

    /// `recipe` with every cell (hidden placement, start, rocks, targets, forbidden cells) under `symmetry`.
    static func image(_ recipe: WeaveRecipe, symmetry: LatticeSymmetry) -> WeaveRecipe {
        let size: [Int] = recipe.size
        return WeaveRecipe(size: size, wavelength: recipe.wavelength, anchored: recipe.anchored, locked: recipe.locked,
                           rockCells: plainImages(recipe.rockCells, symmetry: symmetry, size: size),
                           targetCells: plainImages(recipe.targetCells, symmetry: symmetry, size: size),
                           forbiddenCells: plainImages(recipe.forbiddenCells, symmetry: symmetry, size: size),
                           target: imageState(recipe.target, symmetry: symmetry, size: size),
                           start: imageState(recipe.start, symmetry: symmetry, size: size), slack: recipe.slack,
                           idea: recipe.idea, note: recipe.note)
    }

    /// The symmetry of the box `size` with `permutation` and `reversals` (one of `LatticeSymmetry.symmetries(of:)`).
    static func symmetry(_ size: [Int], permutation: [Int], reversals: [Bool]) -> LatticeSymmetry? {
        let box: GridPoint = GridPoint(x: size[0], y: size[1], z: size[2])
        for element in LatticeSymmetry.symmetries(of: box)
        where element.permutation == permutation && element.reversals == reversals {
            return element
        }
        return nil
    }

    /// `recipe` with its sources, rocks, targets and forbidden cells listed in reverse order (anchored and locked
    /// indices renamed to match).
    static func relisted(_ recipe: WeaveRecipe) -> WeaveRecipe {
        let count: Int = recipe.target.positions.count
        var anchored: [Int] = []
        for source in recipe.anchored { anchored.append(count - 1 - source) }
        var locked: [Int] = []
        for source in recipe.locked { locked.append(count - 1 - source) }
        let target: WeaveState = WeaveState(positions: recipe.target.positions.reversed(),
                                            phases: recipe.target.phases.reversed())
        let start: WeaveState = WeaveState(positions: recipe.start.positions.reversed(),
                                           phases: recipe.start.phases.reversed())
        return WeaveRecipe(size: recipe.size, wavelength: recipe.wavelength, anchored: anchored.sorted(),
                           locked: locked.sorted(), rockCells: recipe.rockCells.reversed(),
                           targetCells: recipe.targetCells.reversed(), forbiddenCells: recipe.forbiddenCells.reversed(),
                           target: target, start: start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with another hidden placement, lists or wavelength; everything else kept.
    static func changed(_ recipe: WeaveRecipe, wavelength: Int? = nil, locked: [Int]? = nil,
                        targetCells: [[Int]]? = nil, target: WeaveState? = nil) -> WeaveRecipe {
        WeaveRecipe(size: recipe.size, wavelength: wavelength ?? recipe.wavelength, anchored: recipe.anchored,
                    locked: locked ?? recipe.locked, rockCells: recipe.rockCells,
                    targetCells: targetCells ?? recipe.targetCells, forbiddenCells: recipe.forbiddenCells,
                    target: target ?? recipe.target, start: recipe.start, slack: recipe.slack, idea: recipe.idea,
                    note: recipe.note)
    }

    /// The domain-vector competitor of an ambiguous probe of `recipe`, as a state of its probe level; nil when the
    /// probe is not ambiguous.
    static func competitor(_ recipe: WeaveRecipe) -> WeaveState? {
        guard case .success(let level) = Compiler.probeLevel(recipe),
              case .success(.ambiguous(let goal, let solutions)) = Compiler.probe(recipe),
              let rival = CurriculumDraw.competitor(goal: goal, solutions: solutions) else { return nil }
        return Field.state(level, values: rival)
    }

    // MARK: T-R03G1803-004 — construction

    @Test func theLevelOfARecipeIsExact() throws {
        for index in 0..<Manifest.standardAuthored.count {
            let recipe: WeaveRecipe = Manifest.standardAuthored[index]
            let level: Level = try Compiler.level(from: recipe, id: "ww-test", budget: 30)
            #expect(level.id == "ww-test" && level.budget == 30, "authored \(index + 1)")
            #expect(level.size == recipe.size && level.wavelength == recipe.wavelength, "authored \(index + 1)")
            #expect(level.startState == recipe.start, "authored \(index + 1) sources at the start")
            #expect(level.anchored == recipe.anchored && level.locked == recipe.locked, "authored \(index + 1)")
            #expect(level.rockCells == recipe.rockCells, "authored \(index + 1)")
            #expect(level.targetCells == recipe.targetCells, "authored \(index + 1)")
            #expect(level.forbiddenCells == recipe.forbiddenCells, "authored \(index + 1)")
            #expect(!level.certifiedImpossible, "authored \(index + 1)")
            // The hidden placement is not read: another hidden placement gives the same level.
            let moved: WeaveRecipe = Self.changed(recipe, target: recipe.start)
            #expect(try Compiler.level(from: moved, id: "ww-test", budget: 30) == level, "authored \(index + 1)")
        }
        // The five first drafts carry start = target, which weaves: the level refuses it; built at the probe start
        // the lists are exact.
        for draft in F.firstDrafts {
            guard let recipe = Self.seededFirstDraft(draft) else {
                Issue.record("first draft of band \(draft.band) not drafted")
                continue
            }
            #expect(Self.buildRefusal(recipe, state: recipe.start)?.code == .startSolved, "band \(draft.band)")
            #expect(Self.buildRefusal(recipe, state: recipe.start)?.reasonCode == "r3-g18.startSolved")
            guard let start = Compiler.probeStart(recipe) else {
                Issue.record("band \(draft.band): no probe start")
                continue
            }
            let level: Level = try Compiler.build(recipe, state: start, id: "ww-key", budget: 60)
            #expect(level.startState == start && level.size == draft.size, "band \(draft.band)")
            #expect(level.wavelength == draft.wavelength && level.anchored == draft.anchored, "band \(draft.band)")
            #expect(level.locked == draft.locked && level.rockCells == draft.rocks, "band \(draft.band)")
            #expect(level.targetCells == draft.targets && level.forbiddenCells == draft.forbidden, "band \(draft.band)")
        }
    }

    /// The draft of first draft `draft` from its attempt seed; nil when rejected.
    static func seededFirstDraft(_ draft: WeaveFirstDraft) -> WeaveRecipe? {
        var random: SeededRandom = SeededRandom(seed: draft.attemptSeed)
        guard case .success(let recipe) = Compiler.draft(standardShape(draft.band), random: &random) else {
            return nil
        }
        return recipe
    }

    // MARK: T-R03G1803-004 — first drafts (hard model values)

    @Test(arguments: 0..<5) func theFirstDraftsEqualTheModel(band: Int) throws {
        let draft: WeaveFirstDraft = F.firstDrafts[band]
        let index: UInt64 = UInt64(20 * band + 2)
        #expect(SeedDerivation.derive(Manifest.standard.seed, index: index) == draft.levelSeed, "level seed")
        #expect(SeedDerivation.derive(draft.levelSeed, index: 0) == draft.attemptSeed, "attempt seed")
        let shape: WeaveBandShape = Self.standardShape(band)
        var random: SeededRandom = SeededRandom(seed: draft.attemptSeed)
        let drafted: Result<WeaveRecipe, CurriculumRejection> = Compiler.draft(shape, random: &random)
        guard case .success(let recipe) = drafted else {
            Issue.record("band \(band): draft rejected \(Self.outcome(drafted))")
            return
        }
        #expect(random == F.advanced(seed: draft.attemptSeed, draws: draft.draftDraws), "draft draws")
        #expect(recipe.size == draft.size && recipe.wavelength == draft.wavelength, "lattice")
        var cells: [[Int]] = []
        for position in recipe.target.positions { cells.append(F.triple(position)) }
        #expect(cells == draft.cells && recipe.target.phases == draft.phases, "hidden placement")
        for phase in recipe.target.phases { #expect(phase >= 0 && phase <= 11, "phase residue") }
        #expect(recipe.anchored == draft.anchored && recipe.locked == draft.locked, "roles")
        #expect(recipe.rockCells == draft.rocks && recipe.targetCells == draft.targets, "rocks and targets")
        #expect(recipe.forbiddenCells == draft.forbidden, "forbidden")
        #expect(recipe.start == recipe.target && recipe.slack == shape.slack, "start and slack")
        #expect(recipe.idea == nil && recipe.note == nil, "no idea, no note")
        var whole: SeededRandom = SeededRandom(seed: draft.attemptSeed)
        let verdict: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
            Compiler.candidate(shape, band: band, random: &whole, seen: [])
        #expect(Self.outcome(verdict) == draft.verdict, "verdict")
        #expect(whole == F.advanced(seed: draft.attemptSeed, draws: draft.attemptDraws), "attempt draws")
        if case .success(let accepted) = verdict {
            #expect(accepted.value.witness.moveCount == draft.moves, "moves")
            #expect(accepted.value.repairs == draft.repairs, "repairs")
            #expect(accepted.value.recipe.target.line == draft.line, "line")
            #expect(accepted.order == draft.moves, "order")
        }
    }

    // MARK: T-R03G1803-004 — node helper and first move; T-R03G1803-011 — the pair rule

    @Test(arguments: 0..<5) func theNodeHelperFirstMoveAndPairRuleAgreeWithTheirOracles(band: Int) throws {
        var drafted: Int = 0
        var frozen: Int = 0
        var twins: Int = 0
        var competitors: Int = 0
        for index in 0..<20 {
            guard let recipe = Self.seededDraft(band: band, index: index) else { continue }
            drafted += 1
            let label: String = "band \(band) draft \(index)"
            // The pair rule against every permutation (SC-R03G1803-009).
            let pair: WeaveState? = Compiler.twin(recipe)
            #expect((pair == nil) == (F.relabelTwinAny(recipe) == nil), "\(label): pair rule")
            if pair != nil { twins += 1 }
            let box: GridPoint = Compiler.boxOf(recipe.size)
            var plain: [GridPoint] = []
            for cell in F.plainNodes(recipe.size, wavelength: recipe.wavelength, state: recipe.target) {
                plain.append(GridPoint(x: cell[0], y: cell[1], z: cell[2]))
            }
            #expect(Compiler.nodes(box, wavelength: recipe.wavelength, state: recipe.target) == plain, "\(label)")
            guard case .success(let level) = Compiler.probeLevel(recipe) else {
                #expect(Compiler.firstMove(recipe) == nil && Compiler.probeStart(recipe) == nil, "\(label): frozen")
                #expect(Self.outcome(Compiler.probeLevel(recipe)) == "frozen", "\(label)")
                frozen += 1
                continue
            }
            #expect(Compiler.nodes(box, wavelength: recipe.wavelength, state: recipe.target)
                    == Field.readout(level, recipe.target).nodes, "\(label): nodes")
            #expect(Compiler.firstMove(recipe) == Field.moves(level, recipe.target).first, "\(label): first move")
            #expect(WavefrontWeaverPuzzle(level: level).isBoard(recipe.target), "\(label): board")
            #expect(Field.physicalJudge(level, recipe.target) == .woven, "\(label): woven")
            #expect(Field.physicalJudge(level, level.startState) != .woven, "\(label): probe start unwoven")
            if let rival = Self.competitor(recipe) {
                competitors += 1
                #expect(Compiler.nodes(box, wavelength: recipe.wavelength, state: rival)
                        == Field.readout(level, rival).nodes, "\(label): competitor nodes")
            }
        }
        #expect(drafted >= 1, "band \(band) drafts")
        print("WavefrontWeaverCompilerTests band \(band): drafts \(drafted), frozen \(frozen), twins \(twins), "
              + "competitors \(competitors)")
    }

    // MARK: T-R03G1803-004 — generation

    @Test(arguments: 0..<5) func draftsLieInsideTheirShape(band: Int) throws {
        let shape: WeaveBandShape = Self.standardShape(band)
        for index in 0..<20 {
            let label: String = "band \(band) draft \(index)"
            var first: SeededRandom = F.draftGenerator(band: band, index: index)
            var second: SeededRandom = F.draftGenerator(band: band, index: index)
            let one: Result<WeaveRecipe, CurriculumRejection> = Compiler.draft(shape, random: &first)
            let two: Result<WeaveRecipe, CurriculumRejection> = Compiler.draft(shape, random: &second)
            #expect(first == second, "\(label): same draws")
            guard case .success(let recipe) = one, case .success(let again) = two else {
                #expect(Self.outcome(one) == Self.outcome(two), "\(label)")
                continue
            }
            #expect(recipe == again, "\(label): same seed, same recipe")
            #expect(shape.sizes.contains(recipe.size) && shape.wavelengths.contains(recipe.wavelength), "\(label)")
            var roles: [WeaveRole] = []
            for source in 0..<recipe.target.positions.count {
                let anchored: Bool = recipe.anchored.contains(source)
                let locked: Bool = recipe.locked.contains(source)
                roles.append(anchored ? (locked ? .beacon : .dial) : (locked ? .glider : .free))
            }
            #expect(shape.patterns.contains(roles), "\(label): pattern")
            #expect(shape.rocks.contains(recipe.rockCells.count), "\(label): rocks")
            #expect(recipe.targetCells.count >= 1 && recipe.targetCells.count <= shape.targets.upperBound, "\(label)")
            #expect(recipe.forbiddenCells.count <= shape.forbidden.upperBound, "\(label): forbidden")
            var sources: [[Int]] = []
            for position in recipe.target.positions { sources.append(F.triple(position)) }
            for cell in recipe.targetCells {
                #expect(F.plainIsNode(cell, wavelength: recipe.wavelength, state: recipe.target), "\(label): target")
                #expect(!recipe.rockCells.contains(cell), "\(label): target on a rock")
            }
            for cell in recipe.forbiddenCells {
                #expect(!F.plainIsNode(cell, wavelength: recipe.wavelength, state: recipe.target), "\(label): dark")
                #expect(!recipe.rockCells.contains(cell), "\(label): forbidden on a rock")
            }
            for cell in sources { #expect(!recipe.rockCells.contains(cell), "\(label): source on a rock") }
            #expect(Set(sources).count == sources.count, "\(label): distinct sources")
            #expect(recipe.start == recipe.target && recipe.slack == shape.slack, "\(label): start and slack")
        }
    }

    @Test func blockedIsReached() {
        // Two gliders fill a 2 × 1 × 1 lattice, so the one rock finds no cell: size, λ, pattern, two cells and the
        // rock count are drawn (6 draws), then "blocked".
        let shape: WeaveBandShape = WeaveBandShape(
            name: "blocked", sizes: [[2, 1, 1]], wavelengths: [12], patterns: [F.roles("gg")], rocks: 1...1,
            targets: 1...1, forbidden: 0...0, mostTargets: 1, mostForbidden: 0, walk: 1...1, moves: 1...1, slack: 4,
            ideas: F.ideas(through: 0), attempts: 1)
        let seed: UInt64 = SeedDerivation.derive(F.testConstant, index: 100)
        var random: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.draft(shape, random: &random)) == "blocked")
        #expect(random == F.advanced(seed: seed, draws: 6))
        var again: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.generate(shape, random: &again)) == "blocked")
    }

    /// A glider hidden at (0, 0, 0) phase 11 in a 2 × 1 × 1 lattice with the target (1, 0, 0).
    static let boxedGlider: WeaveRecipe = WeaveRecipe(
        size: [2, 1, 1], wavelength: 12, anchored: [], locked: [0], rockCells: [], targetCells: [[1, 0, 0]],
        forbiddenCells: [], target: F.state([[0, 0, 0]], [11]), start: F.state([[0, 0, 0]], [11]), slack: 4,
        idea: nil, note: nil)

    @Test func walkIsReached() {
        // The walk's second step keeps no move: the glider's only move is the way back.
        let seed: UInt64 = SeedDerivation.derive(F.testConstant, index: 101)
        var random: SeededRandom = SeededRandom(seed: seed)
        #expect(Self.outcome(Compiler.started(Self.boxedGlider, walk: 2...2, random: &random)) == "walk")
        #expect(random == F.advanced(seed: seed, draws: 2), "the length and one step drawn")
        var once: SeededRandom = SeededRandom(seed: seed)
        guard case .success(let walked) = Compiler.started(Self.boxedGlider, walk: 1...1, random: &once) else {
            Issue.record("one step walks")
            return
        }
        #expect(walked.start == F.state([[1, 0, 0]], [11]))
    }

    // MARK: T-R03G1803-004 — walk and acceptance

    @Test func theWalkedStartReplaysFromTheHiddenPlacement() throws {
        let draft: WeaveFirstDraft = F.firstDrafts[0]
        let shape: WeaveBandShape = Self.standardShape(0)
        var random: SeededRandom = SeededRandom(seed: draft.attemptSeed)
        guard case .success(let recipe) = Compiler.generate(shape, random: &random),
              case .success(let fixed) = Compiler.repaired(recipe, mostTargets: shape.mostTargets,
                                                           mostForbidden: shape.mostForbidden) else {
            Issue.record("the first draft of band index 0 is repaired")
            return
        }
        #expect(fixed.rounds == 0)
        var oracle: SeededRandom = random
        guard case .success(let walked) = Compiler.started(fixed.recipe, walk: shape.walk, random: &random) else {
            Issue.record("the first draft of band index 0 walks")
            return
        }
        #expect(random == F.advanced(seed: draft.attemptSeed, draws: draft.attemptDraws), "1 + steps draws")
        let steps: Int = oracle.int(shape.walk)
        guard case .success(let level) = Compiler.probeLevel(fixed.recipe),
              let moves = PuzzleWalk.walk(WavefrontWeaverPuzzle(level: level), from: fixed.recipe.target, steps: steps,
                                          random: &oracle) else {
            Issue.record("the oracle walk")
            return
        }
        #expect(oracle == random && moves.count == steps)
        #expect(walked.start != walked.target && walked.target == fixed.recipe.target)
        var state: WeaveState = fixed.recipe.target
        for move in moves {
            guard let next = Field.applied(level, state, move) else {
                Issue.record("a walk move is listed")
                return
            }
            state = next
        }
        #expect(state == walked.start, "the walk replays to the start")
    }

    @Test func theAcceptanceChecksAreReached() throws {
        let authored: WeaveRecipe = Manifest.standardAuthored[0]
        let level: Level = try Self.keyLevel(authored)
        // A target that does not weave: "targetFails" before any solve.
        #expect(Self.outcome(Compiler.accept(level, target: authored.start, moves: 1...12, slack: 4)) == "targetFails")
        // Slack 60 passed directly: "overBudget".
        #expect(Self.outcome(Compiler.accept(level, target: authored.target, moves: 1...12, slack: 60))
                == "overBudget")
        // Every authored level is accepted; its witness ends at the hidden placement and replays at moves + slack.
        for index in 0..<Manifest.standardAuthored.count {
            let recipe: WeaveRecipe = Manifest.standardAuthored[index]
            let keyed: Level = try Self.keyLevel(recipe)
            let result: Result<WeaveWitness, CurriculumRejection> =
                Compiler.accept(keyed, target: recipe.target, moves: 1...12, slack: recipe.slack)
            guard case .success(let witness) = result else {
                Issue.record("authored \(index + 1): \(Self.outcome(result))")
                continue
            }
            #expect(witness.target == recipe.target, "authored \(index + 1)")
            let budget: Int = witness.moveCount + recipe.slack
            let final: Level = try Compiler.level(from: recipe, id: "ww-key", budget: budget)
            #expect(WavefrontWeaverReplay.verify(final, witness: witness), "authored \(index + 1)")
            #expect(Compiler.rebudgeted(keyed, budget: budget) == final, "authored \(index + 1)")
        }
    }

    // MARK: T-R03G1803-004 — compilation of the small manifest

    @Test func theSmallCatalogEqualsItsBands() throws {
        let catalog: WavefrontWeaverCurriculum = try Self.smallCatalog()
        let manifest: Manifest = try F.smallManifest()
        #expect(catalog.id == "ww-small-test" && catalog.seed == F.seed)
        #expect(catalog.entries.count == 100)
        var entries: [WeaveCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<5 {
            let part: (entries: [WeaveCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { totals[reason, default: 0] += count }
            #expect(try Compiler.compileBand(manifest, band: band) == part.entries, "band \(band)")
        }
        #expect(entries == catalog.entries, "the catalog is its bands in order")
        #expect(totals == catalog.rejections, "the rejections are summed")
        print("WavefrontWeaverCompilerTests small rejections \(catalog.rejections.sorted { $0.key < $1.key })")
    }

    @Test func theSmallCatalogHasIDsBudgetsWorldsAndSlots() throws {
        let catalog: WavefrontWeaverCurriculum = try Self.smallCatalog()
        for entry in catalog.entries {
            let index: Int = entry.index
            let label: String = "entry \(index)"
            #expect(entry.band == index / 20 && entry.authored == (index % 20 < 2), "\(label)")
            #expect(entry.level.id == CurriculumText.levelID(prefix: "ww", index: index), "\(label)")
            #expect(entry.level.id == "ww-" + String(repeating: "0", count: 3 - String(index + 1).count)
                    + String(index + 1), "\(label)")
            let slack: Int = entry.authored ? Manifest.standardAuthored[2 * entry.band + index % 20].slack : 4
            #expect(entry.level.budget == entry.moveCount + slack, "\(label): budget")
            #expect(entry.world == index / 10 + 1 && entry.tier == entry.world, "\(label)")
            #expect(entry.moveCount == entry.moves.count && entry.solutionCount == 1, "\(label)")
            if entry.authored {
                #expect(entry.slot == index % 20 && entry.attempt == 0 && entry.repairs == 0, "\(label)")
            } else {
                #expect(entry.slot >= 2 && entry.slot <= 19 && entry.attempt >= 0, "\(label)")
                #expect(F.smallShapes[entry.band].moves.contains(entry.moveCount), "\(label)")
            }
            #expect(S.plainCount(entry.level) == 1, "\(label): plain uniqueness")
        }
        for band in 0..<5 {
            var slots: [Int] = []
            for position in 2..<20 { slots.append(catalog.entries[20 * band + position].slot) }
            #expect(slots.sorted() == Array(2...19), "band \(band): every slot once")
            for position in 3..<20 {
                let before: WeaveCurriculumEntry = catalog.entries[20 * band + position - 1]
                let entry: WeaveCurriculumEntry = catalog.entries[20 * band + position]
                #expect(before.moveCount <= entry.moveCount, "band \(band) position \(position): sorted by moves")
            }
        }
    }

    @Test func compileSlotEqualsEveryGeneratedSlotOfTheFirstSmallBand() throws {
        let catalog: WavefrontWeaverCurriculum = try Self.smallCatalog()
        let manifest: Manifest = try F.smallManifest()
        let band: [WeaveCurriculumEntry] = Array(catalog.entries[0..<20])
        for slot in 2...19 {
            var seen: Set<String> = []
            var stored: WeaveCurriculumEntry? = nil
            for entry in band {
                if entry.authored || entry.slot < slot {
                    for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
                }
                if !entry.authored && entry.slot == slot { stored = entry }
            }
            guard let expected = stored else {
                Issue.record("slot \(slot) not stored")
                continue
            }
            let fresh: WeaveCurriculumEntry = try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: seen)
            #expect(fresh.slot == slot && fresh.attempt == expected.attempt, "slot \(slot)")
            #expect(try Compiler.placed(fresh, manifest: manifest, index: expected.index) == expected, "slot \(slot)")
        }
        #expect(Self.slotRefusal(manifest, band: 0, slot: 1) == .shape(band: 0, reason: "position"))
        #expect(Self.slotRefusal(manifest, band: 0, slot: 20) == .shape(band: 0, reason: "position"))
    }

    // MARK: T-R03G1803-011 — counterexamples

    @Test func counterexampleOneIsATwinByRelabeling() throws {
        let level: Level = try F.cxPair()
        let result: WeaveSolverResult = try WavefrontWeaverSolver.solve(level)
        guard case .solved(let witness) = result else {
            Issue.record("cx-pair: \(S.kind(result))")
            return
        }
        #expect(witness.solutionCount == 2 && S.texts(witness.moves) == ["s0 Y"])
        #expect(witness.searchWork == 28 && witness.states == 4)
        #expect(witness.certificate?.entries.count == 25)
        #expect(S.contrastText(witness.contrast) == "s0 x unwoven:0:")
        let recipe: WeaveRecipe = F.cxPairRecipe
        let swapped: WeaveState = F.state([[2, 0, 0], [0, 0, 0]], [9, 9])
        #expect(Compiler.twin(recipe) == swapped, "the (0, 1) swap")
        #expect(F.relabelTwinAny(recipe) == [1, 0])
        // Refused before any probe: the authored check says "twin", although the probe would say "ambiguous".
        #expect(Self.authoredRefusal(recipe, index: 0, band: 0) == .recipe(index: 0, reason: "twin"))
        guard case .success(.ambiguous(_, let solutions)) = Compiler.probe(recipe) else {
            Issue.record("cx-pair: the probe counts 2")
            return
        }
        #expect(solutions.count == 2)
        #expect(Self.competitor(recipe) == swapped, "the competitor is the relabeling")
        #expect(Compiler.repair(recipe, competitor: swapped, mostTargets: 8, mostForbidden: 8) == nil)
        #expect(Self.outcome(Compiler.repaired(recipe, mostTargets: 8, mostForbidden: 8)) == "ambiguous")
    }

    @Test func counterexampleTwoHasACompetitorNoCellSeparates() throws {
        let level: Level = try F.cxCorner()
        let result: WeaveSolverResult = try WavefrontWeaverSolver.solve(level)
        guard case .solved(let witness) = result else {
            Issue.record("cx-corner: \(S.kind(result))")
            return
        }
        #expect(witness.solutionCount == 16)
        #expect(S.texts(witness.moves) == ["s0 x", "s0 x", "s0 x", "s0 y", "s0 y", "s0 y"])
        #expect(witness.searchWork == 209 && witness.states == 82)
        #expect(witness.certificate?.entries.count == 192)
        #expect(S.contrastText(witness.contrast) == "s0 X unwoven:0:")
        let recipe: WeaveRecipe = F.cxCornerRecipe
        #expect(Compiler.twin(recipe) == nil && F.relabelTwinAny(recipe) == nil)
        guard case .success(.ambiguous(_, let solutions)) = Compiler.probe(recipe) else {
            Issue.record("cx-corner: the probe counts 16")
            return
        }
        #expect(solutions.count == 16)
        let rival: WeaveState = F.state([[1, 0, 0]], [7])
        #expect(Self.competitor(recipe) == rival)
        let box: GridPoint = Compiler.boxOf(recipe.size)
        #expect(Compiler.nodes(box, wavelength: 12, state: rival) == Compiler.nodes(box, wavelength: 12,
                                                                                     state: recipe.target))
        #expect(F.plainNodes(recipe.size, wavelength: 12, state: rival) == [[3, 3, 0]])
        #expect(Compiler.repair(recipe, competitor: rival, mostTargets: 8, mostForbidden: 8) == nil)
        for band in 0..<5 {
            let shape: WeaveBandShape = Self.standardShape(band)
            let settled: Result<Compiler.Repaired, CurriculumRejection> =
                Compiler.repaired(recipe, mostTargets: shape.mostTargets, mostForbidden: shape.mostForbidden)
            #expect(Self.outcome(settled) == "ambiguous", "band \(band)")
        }
    }

    @Test func counterexampleThreeIsStrandedFlaggedOrTight() throws {
        let strand: Level = try S.cxStrand()
        let stranded: WeaveSolverResult = try WavefrontWeaverSolver.solve(strand)
        guard case .stranded(let count, let reachable, let work, let certificate) = stranded else {
            Issue.record("cx-strand: \(S.kind(stranded))")
            return
        }
        #expect(count == 1 && reachable == 1 && work == 5 && certificate?.entries.count == 3)
        let hidden: WeaveState = F.state([[2, 0, 0]], [0])
        #expect(Self.outcome(Compiler.accept(strand, target: hidden, moves: 1...12, slack: 4)) == "stranded")
        #expect(Compiler.firstMove(F.cxStrandRecipe) == nil && Compiler.probeStart(F.cxStrandRecipe) == nil)
        #expect(Self.outcome(Compiler.probe(F.cxStrandRecipe)) == "frozen")
        #expect(Self.outcome(Compiler.repaired(F.cxStrandRecipe, mostTargets: 8, mostForbidden: 8)) == "frozen")
        // cx-flag: solved in 1 turn, the flag contradicted, the replay refused.
        let flag: Level = try S.cxFlag()
        guard case .solved(let flagged) = try WavefrontWeaverSolver.solve(flag) else {
            Issue.record("cx-flag solves")
            return
        }
        #expect(S.texts(flagged.moves) == ["s0 -1"] && flagged.solutionCount == 1 && flagged.work == 16)
        #expect(flagged.certificate?.entries.count == 12 && flagged.contradictsFlag)
        let woven: WeaveState = F.state([[0, 0, 0]], [11])
        #expect(Self.outcome(Compiler.accept(flag, target: woven, moves: 1...12, slack: 4)) == "unverified")
        let plain: Level = try WeaverFixtures.cxWrap()
        guard case .success(let accepted) = Compiler.accept(plain, target: woven, moves: 1...12, slack: 4) else {
            Issue.record("cx-wrap unflagged is accepted")
            return
        }
        #expect(accepted.moveCount == 1)
        // cx-tight: 4 turns at budget 3.
        let tight: Level = try S.cxTight()
        guard case .solved(let turns) = try WavefrontWeaverSolver.solve(tight) else {
            Issue.record("cx-tight solves")
            return
        }
        #expect(S.texts(turns.moves) == ["s0 +1", "s0 +1", "s0 +1", "s0 +1"] && turns.work == 21)
        let four: WeaveState = F.state([[0, 0, 0]], [4])
        #expect(Self.outcome(Compiler.accept(tight, target: four, moves: 1...12, slack: -1)) == "unverified")
        guard let wide = Compiler.rebudgeted(tight, budget: 60) else {
            Issue.record("cx-tight at budget 60")
            return
        }
        #expect(Self.outcome(Compiler.accept(wide, target: four, moves: 1...2, slack: 4)) == "outOfBand")
    }

    @Test func thePairRuleHoldsOnTheExhaustedShape() {
        for index in 0..<20 {
            var random: SeededRandom = F.draftGenerator(band: 5, index: index)
            var copy: SeededRandom = random
            guard case .success(let recipe) = Compiler.draft(F.exhaustedShape, random: &random) else {
                Issue.record("exhausted draft \(index)")
                continue
            }
            #expect(Compiler.twin(recipe) != nil && F.relabelTwinAny(recipe) != nil, "draft \(index)")
            #expect(Self.outcome(Compiler.generate(F.exhaustedShape, random: &copy)) == "twin", "draft \(index)")
        }
    }

    // MARK: T-R03G1803-011 — repair

    @Test func theRepairsNilPaths() throws {
        let recipe: WeaveRecipe = F.cxCornerRecipe
        // Not a full state of the recipe: a missing source, a cell outside the lattice, a phase outside 0 … 11.
        let none: WeaveState = WeaveState(positions: [], phases: [])
        #expect(Compiler.repair(recipe, competitor: none, mostTargets: 8, mostForbidden: 8) == nil)
        let outside: WeaveState = F.state([[4, 0, 0]], [7])
        #expect(Compiler.repair(recipe, competitor: outside, mostTargets: 8, mostForbidden: 8) == nil)
        let wrapped: WeaveState = F.state([[1, 0, 0]], [12])
        #expect(Compiler.repair(recipe, competitor: wrapped, mostTargets: 8, mostForbidden: 8) == nil)
        // The hidden placement itself.
        #expect(Compiler.repair(recipe, competitor: recipe.target, mostTargets: 8, mostForbidden: 8) == nil)
        // Both limits reached: the band index 0 repair fixture with no room for a target or a forbidden cell.
        let fixture: WeaveRecipe = try Self.targetRepairDraft()
        let rival: WeaveState = F.state([[0, 1, 0]], [9])
        #expect(Compiler.repair(fixture, competitor: rival, mostTargets: 2, mostForbidden: 0) == nil)
        #expect(Compiler.repair(fixture, competitor: rival, mostTargets: 3, mostForbidden: 0) != nil)
        // No separating cell: cx-corner.
        #expect(Compiler.repair(recipe, competitor: F.state([[1, 0, 0]], [7]), mostTargets: 8,
                                mostForbidden: 8) == nil)
    }

    /// The first probe-seed draft of band index 0 that one repair round fixes by a target: attempt 5 of
    /// `derive(0x1803 ^ 0, index: 5)` (MODEL: agent A's rerun of g1803/compiler.py, 2026-12-25): 4 × 3 × 1, λ 12, a
    /// glider hidden at (1, 0, 0) phase 9, targets (3, 1, 0), (2, 2, 0); competitor (0, 1, 0) phase 9; the repair
    /// appends the target (0, 2, 0).
    static func targetRepairDraft() throws -> WeaveRecipe {
        var random: SeededRandom = F.probeGenerator(band: 0, attempt: 5)
        return try Compiler.generate(Self.standardShape(0), random: &random).get()
    }

    /// The first probe-seed draft of band index 2 whose first repair adds a forbidden cell and settles it: attempt 2 of
    /// `derive(0x1803 ^ 2, index: 2)` (MODEL: as above): 4 × 3 × 1, λ 12, a glider hidden at (2, 0, 0) phase 10 and a
    /// dial at (1, 0, 0) phase 9, targets (3, 1, 0), (2, 2, 0), forbidden (0, 0, 0); competitor glider (1, 1, 0); the
    /// repair appends the forbidden cell (0, 2, 0).
    static func forbiddenRepairDraft() throws -> WeaveRecipe {
        var random: SeededRandom = F.probeGenerator(band: 2, attempt: 2)
        return try Compiler.generate(Self.standardShape(2), random: &random).get()
    }

    /// The first cell in index order that the repair may add against `rival` (by plain arithmetic): as a target when
    /// `asTarget`, else as a forbidden cell.
    static func firstSeparating(_ recipe: WeaveRecipe, rival: WeaveState, asTarget: Bool) -> [Int]? {
        for cell in F.plainCells(recipe.size) {
            let hidden: Bool = F.plainIsNode(cell, wavelength: recipe.wavelength, state: recipe.target)
            let rivalNode: Bool = F.plainIsNode(cell, wavelength: recipe.wavelength, state: rival)
            guard !recipe.rockCells.contains(cell) else { continue }
            if asTarget, hidden, !rivalNode, !recipe.targetCells.contains(cell) { return cell }
            if !asTarget, rivalNode, !hidden, !recipe.forbiddenCells.contains(cell) { return cell }
        }
        return nil
    }

    @Test func oneTargetRepairAndOneForbiddenRepair() throws {
        let cases: [(recipe: WeaveRecipe, band: Int, rival: WeaveState, added: [Int], asTarget: Bool)] = [
            (try Self.targetRepairDraft(), 0, F.state([[0, 1, 0]], [9]), [0, 2, 0], true),
            (try Self.forbiddenRepairDraft(), 2, F.state([[1, 1, 0], [1, 0, 0]], [10, 9]), [0, 2, 0], false),
        ]
        let hiddenCells: [[[Int]]] = [[[1, 0, 0]], [[2, 0, 0], [1, 0, 0]]]
        let hiddenPhases: [[Int]] = [[9], [10, 9]]
        for number in 0..<cases.count {
            let item: (recipe: WeaveRecipe, band: Int, rival: WeaveState, added: [Int], asTarget: Bool) = cases[number]
            let recipe: WeaveRecipe = item.recipe
            let shape: WeaveBandShape = Self.standardShape(item.band)
            #expect(recipe.target == F.state(hiddenCells[number], hiddenPhases[number]), "case \(number)")
            #expect(recipe.size == [4, 3, 1] && recipe.targetCells == [[3, 1, 0], [2, 2, 0]], "case \(number)")
            #expect(Self.competitor(recipe) == item.rival, "case \(number): competitor")
            guard let fixed = Compiler.repair(recipe, competitor: item.rival, mostTargets: shape.mostTargets,
                                              mostForbidden: shape.mostForbidden) else {
                Issue.record("case \(number): repaired")
                continue
            }
            #expect(Self.firstSeparating(recipe, rival: item.rival, asTarget: item.asTarget) == item.added)
            if item.asTarget {
                #expect(fixed.targetCells == recipe.targetCells + [item.added], "case \(number): appended target")
                #expect(fixed.forbiddenCells == recipe.forbiddenCells, "case \(number)")
            } else {
                #expect(fixed.forbiddenCells == recipe.forbiddenCells + [item.added], "case \(number): appended")
                #expect(fixed.targetCells == recipe.targetCells, "case \(number)")
            }
            let level: Level = try Compiler.build(fixed, state: try #require(Compiler.probeStart(fixed)),
                                                  id: "ww-key", budget: 60)
            #expect(WeaverFixtures.plainJudge(level, fixed.target) == "woven", "case \(number): hidden still woven")
            #expect(WeaverFixtures.plainJudge(level, item.rival) != "woven", "case \(number): competitor loses")
            guard case .success(let settled) = Compiler.repaired(recipe, mostTargets: shape.mostTargets,
                                                                 mostForbidden: shape.mostForbidden) else {
                Issue.record("case \(number): settles")
                continue
            }
            #expect(settled.rounds == 1 && settled.recipe == fixed, "case \(number): one round")
        }
    }

    // MARK: T-R03G1803-011 — the geometry key

    @Test func everyKeyImageOfAuthoredEightKeepsItsSolve() throws {
        let recipe: WeaveRecipe = Manifest.standardAuthored[7]
        let box: GridPoint = Compiler.boxOf(recipe.size)
        let symmetries: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: box)
        #expect(symmetries.count == 16)
        let key: String = Compiler.geometryKey(recipe)
        for element in symmetries {
            let copy: WeaveRecipe = Self.image(recipe, symmetry: element)
            let result: WeaveSolverResult = try WavefrontWeaverSolver.solve(try Self.keyLevel(copy))
            guard case .solved(let witness) = result else {
                Issue.record("image \(element.permutation) \(element.reversals): \(S.kind(result))")
                continue
            }
            #expect(witness.solutionCount == 1 && witness.moveCount == 5, "image \(element.permutation)")
            #expect(Compiler.geometryKey(copy) == key, "image \(element.permutation) \(element.reversals)")
        }
    }

    @Test func theKeyIgnoresSymmetriesAndRelistingAndSeesEveryChange() throws {
        for index in [0, 4, 7, 8, 9] {
            let recipe: WeaveRecipe = Manifest.standardAuthored[index]
            let size: [Int] = recipe.size
            let key: String = Compiler.geometryKey(recipe)
            let label: String = "authored \(index + 1)"
            let mirror: LatticeSymmetry = try #require(Self.symmetry(size, permutation: [0, 1, 2],
                                                                     reversals: [true, false, false]))
            let swap: LatticeSymmetry = try #require(Self.symmetry(size, permutation: [1, 0, 2],
                                                                   reversals: [false, false, false]))
            let flip: LatticeSymmetry = try #require(Self.symmetry(size, permutation: [0, 1, 2],
                                                                   reversals: [false, false, true]))
            #expect(Compiler.geometryKey(Self.image(recipe, symmetry: mirror)) == key, "\(label): x mirror")
            #expect(Compiler.geometryKey(Self.image(recipe, symmetry: swap)) == key, "\(label): x and y swapped")
            #expect(Compiler.geometryKey(Self.image(recipe, symmetry: flip)) == key, "\(label): layers flipped")
            #expect(Compiler.geometryKey(Self.relisted(recipe)) == key, "\(label): relisted")
            let other: WeaveRecipe = Self.changed(recipe, target: recipe.start)
            #expect(Compiler.geometryKey(other) != key || recipe.start == recipe.target, "\(label): hidden moved")
            // A change of one cell, phase, role or wavelength changes the key.
            var free: [Int]? = nil
            var used: Set<[Int]> = Set(recipe.rockCells).union(recipe.targetCells).union(recipe.forbiddenCells)
            for position in recipe.target.positions { used.insert(F.triple(position)) }
            for cell in F.plainCells(size) where !used.contains(cell) && free == nil { free = cell }
            var targets: [[Int]] = recipe.targetCells
            targets[0] = try #require(free)
            #expect(Compiler.geometryKey(Self.changed(recipe, targetCells: targets)) != key, "\(label): a cell")
            var phases: [Int] = recipe.target.phases
            phases[0] = (phases[0] + 1) % 12
            let turned: WeaveState = WeaveState(positions: recipe.target.positions, phases: phases)
            #expect(Compiler.geometryKey(Self.changed(recipe, target: turned)) != key, "\(label): a phase")
            let locked: [Int] = recipe.locked.contains(0) ? recipe.locked.filter { $0 != 0 } : ([0] + recipe.locked)
            #expect(Compiler.geometryKey(Self.changed(recipe, locked: locked.sorted())) != key, "\(label): a role")
            let wavelength: Int = recipe.wavelength == 12 ? 6 : 12
            #expect(Compiler.geometryKey(Self.changed(recipe, wavelength: wavelength)) != key, "\(label): λ")
        }
        // The key's image counts: 8 for 4 × 3 × 1, 48 for 3 × 3 × 3.
        #expect(LatticeSymmetry.symmetries(of: GridPoint(x: 4, y: 3, z: 1)).count == 8)
        #expect(LatticeSymmetry.symmetries(of: GridPoint(x: 3, y: 3, z: 3)).count == 48)
        let flat: WeaveRecipe = Manifest.standardAuthored[2]
        var flatImages: Set<String> = []
        for element in LatticeSymmetry.symmetries(of: Compiler.boxOf(flat.size)) {
            flatImages.insert(CanonicalJSON.fingerprint(Compiler.keyImage(flat, symmetry: element)))
        }
        #expect(flatImages.contains(Compiler.geometryKey(flat)) && flatImages.count <= 8)
        #expect(flatImages.min() == Compiler.geometryKey(flat))
    }

    // MARK: T-R03G1803-016 — ideas

    @Test func everyIdeaIsReadFromItsLevel() throws {
        for index in 0..<Manifest.standardAuthored.count {
            let recipe: WeaveRecipe = Manifest.standardAuthored[index]
            let level: Level = try Self.keyLevel(recipe)
            let witness: WeaveWitness = try Compiler.accept(level, target: recipe.target, moves: 1...12,
                                                            slack: recipe.slack).get()
            let found: Set<WeaveIdea> = Compiler.ideas(level, witness: witness)
            #expect(found == Self.authoredIdeas[index], "authored \(index + 1): \(found)")
            if let idea = recipe.idea { #expect(found.contains(idea), "authored \(index + 1) uses its own idea") }
            #expect(Compiler.introduction(of: try #require(recipe.idea)) == index / 2, "authored \(index + 1)")
        }
        // Authored 4: 4 steps for a distance of 2 (detour); authored 8's beacon and glider are no duet.
        let detour: WeaveRecipe = Manifest.standardAuthored[3]
        let start: GridPoint = detour.start.positions[0]
        #expect(start.manhattanDistance(to: detour.target.positions[0]) == 2)
        // A free source that turns and steps its taxicab distance: tune and slide, no detour.
        let level: Level = try Level(id: "ww-free", size: [3, 1, 1], wavelength: 12, sourceCells: [[0, 0, 0]],
                                     sourcePhases: [0], targetCells: [[2, 0, 0]], budget: 10)
        let east: WeaveMove = S.step(0, 0)
        let witness: WeaveWitness = WeaveWitness(
            target: F.state([[1, 0, 0]], [1]), moves: [east, S.turn(0, 1)], solutionCount: 1, searchWork: 0,
            states: 0, contrast: nil, certificate: nil, contradictsFlag: false)
        #expect(Compiler.ideas(level, witness: witness) == [.tune, .slide])
        let around: WeaveWitness = WeaveWitness(
            target: F.state([[1, 0, 0]], [1]), moves: [east, east, S.step(0, 3)], solutionCount: 1, searchWork: 0,
            states: 0, contrast: nil, certificate: nil, contradictsFlag: false)
        #expect(Compiler.ideas(level, witness: around) == [.slide, .detour])
        for idea in WeaveIdea.allCases {
            var band: Int = -1
            for index in 0..<F.introduced.count where F.introduced[index].contains(idea) { band = index }
            #expect(Compiler.introduction(of: idea) == band, "\(idea)")
        }
    }

    @Test func untaughtIdeasAreRefusedBeforeDuplicates() throws {
        // Authored 7 (depth) checked as band index 1's first authored recipe.
        let depth: WeaveRecipe = Manifest.standardAuthored[6]
        #expect(Self.authoredRefusal(depth, index: 2, band: 1) == .recipe(index: 2, reason: "untaught"))
        // Authored 8 with a seen set already holding its own keys: in band index 1 it is both untaught and seen and is
        // refused "untaught"; in its own band index 3 "duplicate".
        let beacon: WeaveRecipe = Manifest.standardAuthored[7]
        var fresh: Set<String> = []
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(beacon, index: 6, band: 3, seen: &fresh)
        let entry: WeaveCurriculumEntry = try Compiler.entry(
            Manifest.standard, band: 3, index: 61, accepted: accepted, authored: true,
            varieties: Compiler.varieties(Manifest.standard))
        let keys: [String] = Compiler.seenKeys(of: entry)
        #expect(keys == [Compiler.geometryKey(beacon), try Self.keyLevel(beacon).fingerprint])
        #expect(Set(keys) == fresh, "the seen keys are the ones the check recorded")
        #expect(Self.authoredRefusal(beacon, index: 2, band: 1, seen: Set(keys)) == .recipe(index: 2,
                                                                                             reason: "untaught"))
        #expect(Self.authoredRefusal(beacon, index: 7, band: 3, seen: Set(keys)) == .recipe(index: 7,
                                                                                             reason: "duplicate"))
        #expect(Compiler.isTaught([.depth], band: 3) && !Compiler.isTaught([.depth], band: 2))
    }

    // MARK: T-R03G1803-020 — reports

    @Test func theRejectionReportSumsTheAttempts() throws {
        let catalog: WavefrontWeaverCurriculum = try Self.smallCatalog()
        let manifest: Manifest = try F.smallManifest()
        for band in 0..<5 {
            let part: (entries: [WeaveCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            var attempts: Int = 0
            for entry in part.entries where !entry.authored { attempts += entry.attempt }
            var rejected: Int = 0
            for (reason, count) in part.rejections {
                rejected += count
                #expect(Self.reasons.contains(reason), "band \(band): \(reason) is a named reason")
            }
            #expect(rejected == attempts, "band \(band): every rejected attempt is counted")
        }
        for reason in catalog.rejections.keys { #expect(Self.reasons.contains(reason), "\(reason)") }
    }

    @Test func theExhaustedBandReportsItsCounts() throws {
        let manifest: Manifest = try F.smallManifest(shapes: F.exhaustedShapes)
        #expect(Self.bandRefusal(manifest, band: 0) == .exhausted(band: 0, level: 2, rejections: ["twin": 5]))
        #expect(Self.compileRefusal(manifest) == .exhausted(band: 0, level: 2, rejections: ["twin": 5]))
        var random: SeededRandom = F.draftGenerator(band: 5, index: 0)
        #expect(Self.outcome(Compiler.generate(F.exhaustedShape, random: &random)) == "twin")
    }

    @Test func aKeyRepeatedAcrossBandsIsRefused() throws {
        let copy: WeaveRecipe = F.mirroredRock
        let source: WeaveRecipe = Manifest.standardAuthored[2]
        let mirror: LatticeSymmetry = try #require(Self.symmetry(source.size, permutation: [0, 1, 2],
                                                                 reversals: [true, false, false]))
        let image: WeaveRecipe = Self.image(source, symmetry: mirror)
        #expect(image.target == copy.target && image.start == copy.start && image.rockCells == copy.rockCells)
        #expect(image.targetCells == copy.targetCells)
        #expect(Compiler.geometryKey(copy) == Compiler.geometryKey(source))
        #expect(try Self.keyLevel(copy).fingerprint != Self.keyLevel(source).fingerprint)
        var seen: Set<String> = []
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(copy, index: 8, band: 4, seen: &seen)
        #expect(accepted.witness.moveCount == 3)
        #expect(Compiler.ideas(try Self.keyLevel(copy), witness: accepted.witness) == [.slide, .rock])
        let manifest: Manifest = try F.crossBandManifest()
        #expect(Self.compileRefusal(manifest) == .exhausted(band: 4, level: 80, rejections: ["duplicate": 1]))
    }

    @Test func theProbeReachesItsReasons() throws {
        // A refused probe level: the dial's probe start builds a level whose target lies on a rock.
        let onRock: WeaveRecipe = WeaveRecipe(
            size: [3, 1, 1], wavelength: 12, anchored: [0], locked: [], rockCells: [[2, 0, 0]],
            targetCells: [[2, 0, 0]], forbiddenCells: [], target: F.state([[0, 0, 0]], [10]),
            start: F.state([[0, 0, 0]], [10]), slack: 4, idea: nil, note: nil)
        let probeStart: WeaveState = try #require(Compiler.probeStart(onRock))
        #expect(probeStart == F.state([[0, 0, 0]], [11]))
        #expect(Self.buildRefusal(onRock, state: probeStart)?.reasonCode == "r3-g18.cells")
        #expect(Self.outcome(Compiler.probeLevel(onRock)) == "invalidLevel")
        #expect(Self.outcome(Compiler.probe(onRock)) == "invalidLevel")
        // A thrown solve: the glider's hidden cell holds a rock, so the hidden placement is no board.
        let buried: WeaveRecipe = WeaveRecipe(
            size: [3, 1, 1], wavelength: 12, anchored: [], locked: [0], rockCells: [[0, 0, 0]],
            targetCells: [[2, 0, 0]], forbiddenCells: [], target: F.state([[0, 0, 0]], [10]),
            start: F.state([[0, 0, 0]], [10]), slack: 4, idea: nil, note: nil)
        let probeLevel: Level = try Compiler.probeLevel(buried).get()
        #expect(probeLevel.startState == F.state([[1, 0, 0]], [10]))
        #expect(Field.physicalJudge(probeLevel, probeLevel.startState) != .woven)
        #expect(Self.solveRefusal(probeLevel, start: buried.target, budget: Compiler.workBudget) == .start("board"))
        #expect(Self.outcome(Compiler.probe(buried)) == "invalidLevel")
        // A dial in 3 × 1 × 1: hidden phase 0 does not weave (phase 11 does): the probe solve is "solved".
        let dial: WeaveRecipe = WeaveRecipe(
            size: [3, 1, 1], wavelength: 12, anchored: [0], locked: [], rockCells: [], targetCells: [[1, 0, 0]],
            forbiddenCells: [], target: F.state([[0, 0, 0]], [0]), start: F.state([[0, 0, 0]], [0]), slack: 4,
            idea: nil, note: nil)
        #expect(Compiler.probeStart(dial) == F.state([[0, 0, 0]], [1]))
        #expect(Self.outcome(Compiler.probe(dial)) == "targetFails")
        // The same with targets (1, 0, 0) and (2, 0, 0): no phase weaves both.
        let split: WeaveRecipe = Self.changed(dial, targetCells: [[1, 0, 0], [2, 0, 0]])
        #expect(Self.outcome(Compiler.probe(split)) == "unsolvable")
        // The repair's "ambiguous" (cx-corner) and "frozen" (cx-strand) are counterexample cases above.
        #expect(Self.outcome(Compiler.repaired(F.cxCornerRecipe, mostTargets: 8, mostForbidden: 8)) == "ambiguous")
    }

    @Test func aWalkBackToAWovenStateIsAnInvalidLevel() throws {
        // MODEL: the first such attempt of the model's band index 2 grounding is attempt 8 (agent A's rerun of
        // g1803/compiler.py, 2026-12-25: draft 4 × 3 × 1, a glider hidden at (1, 0, 0) phase 10, targets (2, 1, 0),
        // (0, 1, 0), forbidden (0, 0, 0)).
        let shape: WeaveBandShape = Self.standardShape(2)
        var random: SeededRandom = F.probeGenerator(band: 2, attempt: 8)
        var whole: SeededRandom = random
        let draft: WeaveRecipe = try Compiler.generate(shape, random: &random).get()
        #expect(draft.target == F.state([[1, 0, 0]], [10]) && draft.targetCells == [[2, 1, 0], [0, 1, 0]])
        let fixed: Compiler.Repaired = try Compiler.repaired(draft, mostTargets: shape.mostTargets,
                                                             mostForbidden: shape.mostForbidden).get()
        let walked: WeaveRecipe = try Compiler.started(fixed.recipe, walk: shape.walk, random: &random).get()
        #expect(Self.buildRefusal(walked, state: walked.start)?.code == .startSolved, "the walk came back")
        #expect(Self.outcome(Compiler.candidate(shape, band: 2, random: &whole, seen: [])) == "invalidLevel")
    }

    @Test func theAcceptanceReachesItsReasons() throws {
        let corner: Level = try F.cxCorner()
        let hidden: WeaveState = F.cxCornerRecipe.target
        // A budget the solver refuses: "invalidLevel".
        #expect(Self.solveRefusal(corner, start: nil, budget: 0) == .budget(0))
        #expect(Self.outcome(Compiler.accept(corner, target: hidden, moves: 1...12, slack: 4, budget: 0))
                == "invalidLevel")
        // A budget of 1: "undecided".
        #expect(try WavefrontWeaverSolver.solve(corner, budget: 1) == .undecided(work: 1))
        #expect(Self.outcome(Compiler.accept(corner, target: hidden, moves: 1...12, slack: 4, budget: 1))
                == "undecided")
        // 16 weaving placements: "ambiguous".
        #expect(Self.outcome(Compiler.accept(corner, target: hidden, moves: 1...12, slack: 4)) == "ambiguous")
        // "stranded", "outOfBand", "unverified" and "overBudget" are reached above (counterexample 3, acceptance).
    }

    @Test func theUnreachableReasonsAreGuardedByTheirArguments() throws {
        // trivial: a level at a woven start is refused, so no acceptance solve starts woven.
        let authored: WeaveRecipe = Manifest.standardAuthored[0]
        #expect(Self.buildRefusal(authored, state: authored.target)?.code == .startSolved)
        // The probe's uncertified and undecided and the shared uncertified: per standard shape the placement space P
        // bounds the enumeration nodes and the certificate entries by 2 · P + 1 ≤ 13,825 < 65,536 ≤ 4,000,000.
        var largest: Int = 0
        for band in 0..<5 {
            let shape: WeaveBandShape = Self.standardShape(band)
            for size in shape.sizes {
                for pattern in shape.patterns {
                    let cells: Int = size[0] * size[1] * size[2]
                    var space: Int = 1
                    for role in pattern {
                        if !role.isAnchored { space *= cells }
                        if !role.isLocked { space *= 12 }
                    }
                    largest = max(largest, space)
                }
            }
        }
        #expect(largest <= 6_912, "largest placement space \(largest)")
        #expect(2 * largest + 1 <= 13_825)
        #expect(13_825 < WavefrontWeaverSolver.certificateLimit)
        #expect(WavefrontWeaverSolver.certificateLimit <= Compiler.workBudget)
        // The shared unsolvable and targetFails, and noContrast: every small catalog level's hidden placement weaves,
        // is the witness's target, and its contrast is the target's first listed move with its judgement.
        let catalog: WavefrontWeaverCurriculum = try Self.smallCatalog()
        for entry in catalog.entries {
            #expect(Field.physicalJudge(entry.level, entry.target) == .woven, "entry \(entry.index)")
            let first: WeaveMove? = Field.moves(entry.level, entry.target).first
            #expect(entry.contrast.move == first, "entry \(entry.index): contrast move")
            if let move = first, let next = Field.applied(entry.level, entry.target, move) {
                #expect(entry.contrast.reason == Field.physicalJudge(entry.level, next), "entry \(entry.index)")
            }
            let solved: WeaveSolverResult = try WavefrontWeaverSolver.solve(entry.level)
            #expect(S.witness(solved)?.target == entry.target, "entry \(entry.index): the witness ends at the target")
        }
    }

    // MARK: T-R03G1803-040 — the three stage guards

    /// `shape` with its sizes or its patterns replaced; every other field kept.
    static func reshaped(_ shape: WeaveBandShape, sizes: [[Int]]? = nil,
                         patterns: [[WeaveRole]]? = nil) -> WeaveBandShape {
        WeaveBandShape(name: shape.name, sizes: sizes ?? shape.sizes, wavelengths: shape.wavelengths,
                       patterns: patterns ?? shape.patterns, rocks: shape.rocks, targets: shape.targets,
                       forbidden: shape.forbidden, mostTargets: shape.mostTargets, mostForbidden: shape.mostForbidden,
                       walk: shape.walk, moves: shape.moves, slack: shape.slack, ideas: shape.ideas,
                       attempts: shape.attempts)
    }

    /// The refusal of a manifest with the standard authored recipes and `shapes`, or nil when it is accepted.
    static func manifestRefusal(_ shapes: [WeaveBandShape]) -> WeaveCurriculumError? {
        do throws(WeaveCurriculumError) {
            _ = try Manifest(id: "ww-guard-test", seed: F.seed, shapes: shapes, authored: Manifest.standardAuthored)
            return nil
        } catch {
            return error
        }
    }

    @Test func anUndrawableShapeIsAnInvalidLevelNoManifestHolds() {
        // The draft's guard: a shape without a size or without a pattern is "invalidLevel" before its first draw, and
        // the manifest check refuses that shape in every band ("sizes", "patterns"), so a checked manifest never
        // reaches the guard.
        let reasons: [String] = ["sizes", "patterns"]
        let seed: UInt64 = SeedDerivation.derive(F.testConstant, index: 102)
        #expect(Self.manifestRefusal(Manifest.standard.shapes) == nil, "the standard shapes are accepted")
        for band in 0..<5 {
            let shape: WeaveBandShape = Self.standardShape(band)
            var bad: [WeaveBandShape] = []
            bad.append(Self.reshaped(shape, sizes: []))
            bad.append(Self.reshaped(shape, patterns: []))
            for (which, undrawable) in bad.enumerated() {
                let label: String = "band \(band) without \(reasons[which])"
                var random: SeededRandom = SeededRandom(seed: seed)
                #expect(Self.outcome(Compiler.draft(undrawable, random: &random)) == "invalidLevel", "\(label)")
                #expect(random == SeededRandom(seed: seed), "\(label): the generator is unchanged")
                var shapes: [WeaveBandShape] = Manifest.standard.shapes
                shapes[band] = undrawable
                #expect(Self.manifestRefusal(shapes) == .shape(band: band, reason: reasons[which]), "\(label)")
            }
        }
    }

    @Test(arguments: 0..<5) func everyBuiltProbeLevelHasAGoal(band: Int) {
        // The probe's "invalidLevel" after a certified trivial solve with more than one solution needs `goal` nil;
        // `goal` is nil only for a recipe that is not well formed, and a probe level that builds implies one that is.
        let shape: WeaveBandShape = Self.standardShape(band)
        var built: Int = 0
        for index in 0..<20 {
            var random: SeededRandom = F.draftGenerator(band: band, index: index)
            guard case .success(let draft) = Compiler.draft(shape, random: &random),
                  case .success = Compiler.probeLevel(draft) else {
                continue
            }
            built += 1
            #expect(Compiler.goal(draft) != nil, "band \(band) draft \(index): a probe level without a goal")
        }
        #expect(built >= 1, "band \(band): a probe level builds")
        print("WavefrontWeaverCompilerTests band \(band): goals checked \(built)")
    }

    @Test(arguments: 0..<5) func everySuccessfulWalkReplays(band: Int) throws {
        // The start's second "walk" needs `PuzzleReplay.replayed` nil after a walk of listed moves; every walk the
        // start keeps replays from the hidden placement to the walked start.
        let shape: WeaveBandShape = Self.standardShape(band)
        var walked: Int = 0
        for index in 0..<20 {
            let label: String = "band \(band) draft \(index)"
            var random: SeededRandom = F.draftGenerator(band: band, index: index)
            guard case .success(let draft) = Compiler.draft(shape, random: &random),
                  case .success(let level) = Compiler.probeLevel(draft) else {
                continue
            }
            var oracle: SeededRandom = random
            guard case .success(let started) = Compiler.started(draft, walk: shape.walk, random: &random) else {
                continue
            }
            let steps: Int = oracle.int(shape.walk)
            let puzzle: WavefrontWeaverPuzzle = WavefrontWeaverPuzzle(level: level)
            let moves: [WeaveMove] = try #require(PuzzleWalk.walk(puzzle, from: draft.target, steps: steps,
                                                                  random: &oracle), "\(label): the oracle walk")
            #expect(oracle == random, "\(label): the start draws what the oracle walk draws")
            #expect(moves.count == steps, "\(label): every step walked")
            let replayed: WeaveState? = PuzzleReplay.replayed(puzzle, moves: moves, from: draft.target)
            #expect(replayed != nil && replayed == started.start, "\(label): the walk replays to the start")
            #expect(started.target == draft.target, "\(label): the hidden placement is kept")
            walked += 1
        }
        #expect(walked >= 1, "band \(band): a walk succeeds")
        print("WavefrontWeaverCompilerTests band \(band): walks replayed \(walked)")
    }
}
