// PhotonOrchardCurriculumTests — feature R03-G17-03 T-R03G1703-010, 013, 017, 018, 022 (agent B)
// (FR-R03G1703-001 … 012; SC-R03G1703-001 … 007; spec Q1 … Q9 and the clarify session; research D6, D9, D10;
// contracts/curriculum.md). The catalog under test is the bundled resource (`PhotonOrchardCurriculum.load()`, decoded
// once per process): 100 entries, 20 per band in band order, ids po-001 … po-100, world index / 10 + 1 and tier =
// world; every witness verifies with `PhotonOrchardReplay.verify` and its actions (`PhotonOrchardReplay.actions(for:
// in:)`: the turns, then `.commit(tick:)`; no second commit is appended) played through `PhotonOrchardPlay.apply(_:)`
// leave it solved at the target with moveCount = turns.count ≤ budget = moveCount + slack ≤ 60; palettes and variety
// equal the compiler's `LevelVarietyPlanner` plan for the standard seed.
//
// Recompilation (research D6): every band is compiled once per process (a shared static per band,
// `Compiler.compileBand`; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion), one parameterized case
// per band, and each encodes byte for byte equal to the stored band. One fixed generated slot per band (2, 7, 11, 15,
// 19) also runs `Compiler.compileSlot` with the seen set the filler would hold at that slot — the geometry keys and
// "po-key" fingerprints (`Compiler.seenKeys(of:)`) of the band's 2 authored levels and of the stored generated entries
// of earlier slots — and requires the stored entry of that slot field by field after `placed` (see `differences`).
//
// Uniqueness (one case per band): the solver re-finds the stored witness with exactly one solving setting and a
// certificate that `PhotonOrchardReplay.verifyCertificate` re-checks to 1, a contrast and moves in the band's range
// (authored: 1 … 12); the screen and the twin test find nothing; the stored level's trace at its target ends every
// beam on a fruit holding its hue; the brute force `PhotonSolverFixtures.brute` (the independent plain judgement
// `OrchardFixtures.plainJudge` over `OrchardFixtures.allSettings`) finds exactly the stored target, which
// `physicalJudge` alone solves among the same settings, and `PuzzleValidator.certify` (uniqueness `.goal`,
// `FairnessBudget(minLength: 1, maxLength: max(moveCount, 3 · turnable + 4), maxBranching: 2 · turnable, nodeBudget:
// FairnessBudget.maxNodes)`) is valid with one solved state, shortest = moveCount and explored = settingCount; 100
// distinct "po-key" fingerprints, level fingerprints and geometry keys. Authored 8 and its hue-rotated, hue-reflected,
// x-mirrored, x↔y-swapped, relisted and all-five copies (the recipes of the lead's model, `cx.json`) share one geometry
// key, have seven "po-key" fingerprints, 1 solution and 6 moves each, and each copy is refused `duplicate` by
// `Compiler.checkAuthored` with a seen set holding authored 8's keys (SC-R03G1703-003); every copy keeps two turnable
// prisms and two emitters, so it uses no idea past band index 3 and the idea gate (which runs first) passes.
//
// Teaching: the first 2 entries of each band are the authored recipes in order with idea and note, moves 1, 2, 3, 3,
// 5, 5, 5, 6, 7, 7, budgets 5, 6, 7, 7, 8, 8, 8, 9, 9, 9, work 7 ×4, 13 ×3, 19 ×3, certificates 6 ×4, 11 ×3, 16 ×3,
// 0 repairs, slot = position, attempt 0 and the contrasts of the spec's "Authored recipes" table; no level uses an
// idea before its band; generated move counts never decrease within a band and the medians of the 18 generated levels
// rise strictly.
//
// Resource: its digest equals a pinned constant ("RECORD" until the writing run and two host runs agree; the test
// prints `PROBE curriculum-digest <value>` and does not fail while the pin is "RECORD", never through
// `OrchardFixtures.checkPin`); the 10 authored digest lines equal the model's (po-001 begins db83e4f68c9cafe60196 and
// ends " 1 3"; po-082 ends " 7 3,2,5"); authored 1's "po-key" fingerprint begins 090cc5f4917a1b90; the file is the
// canonical encoding of what it decodes to; compiling band index 0 twice gives equal bytes; the seed + 1 changes a
// generated band-0 level and none of its authored ones; seeds 0 and UInt64.max compile band index 0. Refusals carry
// "r3-g17.curriculum": manifest, shape and recipe refusals in the check order with the contract's inputs, the small
// manifest with the exhausted shape fails `compile` with `.exhausted` and no partial catalog, the cx-spare recipe as
// an authored level is refused `twin`, and the stored-form refusals of clarify Q4 — each per-entry tampered copy
// differs from the stored document only in the intended entry field (and the recomputed digest), and its untampered
// sibling, rebuilt by the same path, decodes (analyze F8); since T-R03G1703-046 every per-entry decoder check and the
// idea-on-a-generated-entry catalog check has its own tampered copy (22 in all). Explicit types, plain loops (no
// nested literals), typed throws through `Result`; no `catch let … as`; no wall-clock assertion.
//
// ASSUMPTIONS (agent A's compiler and fixtures, beyond the contract's public declarations; modelled on Color Vaults):
// `Compiler.recipe(of:) -> PhotonRecipe`; `Compiler.seenKeys(of:)` returns a sequence of String (key, then "po-key"
// fingerprint); `Compiler.checkAuthored(_:index:band:seen:)` with `seen: inout Set<String>`, throwing
// `PhotonCurriculumError` (result discardable); `Compiler.varieties(_:) -> [LevelVariety]`; `compileSlot` returns the
// slot's entry at its filler index and `Compiler.placed(_:manifest:index:)` (throwing `PhotonCurriculumError`) moves
// it to the stored index (final budget moves + slack); after `placed` its index, id, world, tier, palette and variety
// are not compared field by field; `compileBand` checks the band's authored recipes first, in written order,
// with `recipe(index:reason:)` naming the index in `authored`. Agent A's test-side fixtures (analyze F9), each used in
// one helper below so a rename is one line: `PhotonCompilerFixtures.smallManifest()` (throws, the research D9 small
// manifest), `PhotonCompilerFixtures.exhaustedShape` (the research D9 exhausted shape),
// `PhotonCompilerFixtures.cxSpareRecipe()` (cx-spare with hidden target [3, 3, 2]) and
// `PhotonCompilerFixtures.cxStillRecipe()` (cx-still with hidden target +y). Numbers marked `// MODEL:` come from the
// lead's model scripts (lead-scripts/g1703 `authored.json`, `cx.json`, `catalog.json`); the Swift run host-core-r3
// (2026-12-25) confirmed them.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

@Suite struct PhotonOrchardCurriculumTests {
    typealias Curriculum = PhotonOrchardCurriculum
    typealias Manifest = PhotonCurriculumManifest
    typealias Compiler = PhotonOrchardCompiler
    typealias Level = PhotonOrchardLevel
    typealias Entry = PhotonCurriculumEntry
    typealias Recipe = PhotonRecipe
    typealias Shape = PhotonBandShape
    typealias Puzzle = PhotonOrchardPuzzle
    typealias Replay = PhotonOrchardReplay
    typealias Field = PhotonOrchardField
    typealias Play = PhotonOrchardPlay
    typealias Failure = PhotonCurriculumError
    typealias X = PhotonSolverFixtures
    typealias F = OrchardFixtures

    /// The pinned catalog digest ("RECORD" until the `resource-write` run and two agreeing host runs; spec Q9).
    static let pinnedDigest: String = "135b76fe8991144d9f1a79bb2c0c9ba6922f19849fca347c530d4ab92cfa92e6"
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [PhotonIdea] = [.aim, .wrap, .tint, .pinned, .pair, .leaf, .lift, .bruise, .trio, .grove]
    /// The authored levels' fewest turns (spec "Authored recipes").
    static let authoredMoves: [Int] = [1, 2, 3, 3, 5, 5, 5, 6, 7, 7]
    /// The authored levels' budgets (spec "Authored recipes").
    static let authoredBudgets: [Int] = [5, 6, 7, 7, 8, 8, 8, 9, 9, 9]
    /// The authored levels' slack (budget − moves; T-R03G1703-019).
    static let authoredSlack: [Int] = [4, 4, 4, 4, 3, 3, 3, 3, 2, 2]
    /// The authored levels' solver work (spec "Model predictions").
    static let authoredWork: [Int] = [7, 7, 7, 7, 13, 13, 13, 19, 19, 19]
    /// The authored levels' certificate entries (spec "Model predictions").
    static let authoredCertificates: [Int] = [6, 6, 6, 6, 11, 11, 11, 16, 16, 16]
    /// The contrast judgement of each authored level in written order (spec "Authored recipes").
    static let authoredContrasts: [String] = [
        "unripe:0::0", "unripe:0::0", "unripe:0::0", "unripe:0::0", "unripe:0::0", "unripe:0::0", "unripe:0::0",
        "unripe:0:1:", "unripe:0::0", "unripe:0::0",
    ]
    /// The contrast prism of each authored level: p0, except authored 8 and 9 (p1) (spec "Authored recipes").
    static let authoredContrastPrisms: [String] = ["p0", "p0", "p0", "p0", "p0", "p0", "p0", "p1", "p1", "p0"]
    /// The contrast direction of every authored level: +1 (spec "Authored recipes").
    static let authoredContrastDirection: Int = 1
    /// The witness of each authored level in run form (spec "Authored recipes", "Witnesses").
    static let authoredRuns: [[String]] = [
        ["p0+1"], ["p0+1 x2"], ["p0+1 x3"], ["p0+1 x3"], ["p0+1 x2", "p1+1 x3"], ["p0+1 x3", "p1-1 x2"],
        ["p0+1 x2", "p1+1 x3"], ["p1+1 x3", "p2+1 x3"], ["p1+1 x3", "p2+1 x3", "p3+1"],
        ["p0+1 x3", "p1-1 x2", "p2-1 x2"],
    ]
    /// The 10 teaching notes verbatim (spec "Authored recipes", "Notes").
    static let authoredNotes: [String] = [
        "Turn the prism until its beam lands on the fruit.",
        "Directions wrap: one more turn past down-z points along +x again.",
        "Glass shifts the colour; a fruit ripens only in its own hue.",
        "A pinned prism cannot be turned; route the light around it.",
        "Two free prisms: set the first, then follow the beam to the second.",
        "Leaves swallow light: a beam that touches foliage is lost.",
        "The orchard has height: beams climb and fall between layers.",
        "A beam that lands on the wrong fruit bruises it.",
        "Three free prisms, one orchard.",
        "Three beams, three fruits: every one must ripen at once.",
    ]
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [PhotonIdea: Int] = [
        .aim: 0, .wrap: 0, .tint: 1, .pinned: 1, .pair: 2, .leaf: 2, .lift: 3, .bruise: 3, .trio: 4, .grove: 4,
    ]
    /// The standard seed: the archive's first-row seed `35b065212463` (spec Q6).
    static let standardSeed: UInt64 = 0x0000_35b0_6521_2463
    /// The generated slot recompiled through `compileSlot` in each band (research D6).
    static let checkedSlots: [Int] = [2, 7, 11, 15, 19]
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The authored move range: 1 … 12.
    static let authoredMoveRange: ClosedRange<Int> = 1...12
    /// The bound on a level's solver work (spec "Model predictions").
    static let workBound: Int = 259
    /// The bound on a level's certificate entries (spec "Model predictions"; `PhotonOrchardSolver.certificateLimit`).
    static let certificateBound: Int = 2_048
    /// The hue ring: 12.
    static let ring: Int = 12

    // MARK: Agent A's fixtures (analyze F9; one line each)

    /// The research D9 small manifest (agent A's `PhotonCompilerFixtures`).
    static func smallManifest() throws -> Manifest {
        try PhotonCompilerFixtures.smallManifest()
    }

    /// The research D9 exhausted shape (agent A's `PhotonCompilerFixtures`).
    static func exhaustedShape() -> Shape {
        PhotonCompilerFixtures.exhaustedShape
    }

    /// r03-g17-cx-spare as a recipe with hidden target [3, 3, 2] (agent A's `PhotonCompilerFixtures`).
    static func cxSpareRecipe() throws -> Recipe {
        try PhotonCompilerFixtures.cxSpareRecipe()
    }

    /// r03-g17-cx-still as a recipe with hidden target +y (agent A's `PhotonCompilerFixtures`).
    static func cxStillRecipe() throws -> Recipe {
        try PhotonCompilerFixtures.cxStillRecipe()
    }

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, Failure> = Result { () throws(Failure) in
        try Curriculum.load()
    }

    /// Band index 0 of the standard manifest, compiled once per process.
    static let band0: Result<[Entry], Failure> = timedBand(0)
    /// Band index 1 of the standard manifest, compiled once per process.
    static let band1: Result<[Entry], Failure> = timedBand(1)
    /// Band index 2 of the standard manifest, compiled once per process.
    static let band2: Result<[Entry], Failure> = timedBand(2)
    /// Band index 3 of the standard manifest, compiled once per process.
    static let band3: Result<[Entry], Failure> = timedBand(3)
    /// Band index 4 of the standard manifest, compiled once per process.
    static let band4: Result<[Entry], Failure> = timedBand(4)

    /// The shared compilation of band index `band` 0 … 4.
    static func freshBand(_ band: Int) -> Result<[Entry], Failure> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
        }
    }

    /// Compiles `band` of the standard manifest (`compileBand`), printing
    /// `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<[Entry], Failure> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<[Entry], Failure> = Result { () throws(Failure) in
            try Compiler.compileBand(Manifest.standard, band: band)
        }
        print("PROBE curriculum-compile-seconds \(seconds(clock.now - started)) band \(band)")
        return result
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The stored catalog, or its load error.
    static func catalog() throws -> Curriculum {
        try loaded.get()
    }

    /// Entry `index` of the stored catalog.
    static func storedEntry(_ index: Int) throws -> Entry {
        let entries: [Entry] = try catalog().entries
        try #require(index >= 0 && index < entries.count, "the catalog has \(entries.count) entries")
        return entries[index]
    }

    /// The stored entries of `band` in catalog order.
    static func storedBand(_ band: Int) throws -> [Entry] {
        let entries: [Entry] = try catalog().entries
        let lower: Int = bandStart(band)
        try #require(entries.count >= lower + Manifest.perBand, "the catalog has \(entries.count) entries")
        var result: [Entry] = []
        for index in lower..<(lower + Manifest.perBand) { result.append(entries[index]) }
        return result
    }

    /// The standard manifest with another seed (same shapes and authored recipes), or nil when refused.
    static func reseeded(_ seed: UInt64) -> Manifest? {
        let standard: Manifest = Manifest.standard
        let result: Result<Manifest, Failure> = Result { () throws(Failure) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "po-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "po", index: index)
    }

    /// The first catalog index of `band`.
    static func bandStart(_ band: Int) -> Int {
        band * Manifest.perBand
    }

    /// The slack of `entry`: its authored recipe's, or its band shape's.
    static func slack(of entry: Entry) -> Int {
        let position: Int = entry.index - bandStart(entry.band)
        if position < Manifest.authoredPerBand {
            return Manifest.standard.authored[entry.band * Manifest.authoredPerBand + position].slack
        }
        return Manifest.standard.shapes[entry.band].slack
    }

    /// The "po-key" level of `recipe` at budget 60 (the compiler's duplicate level).
    static func keyLevel(_ recipe: Recipe) throws -> Level {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: budgetCap)
    }

    /// The fingerprint of the "po-key" level of `recipe` at budget 60 (the compiler's duplicate fingerprint).
    static func keyFingerprint(_ recipe: Recipe) throws -> String {
        try keyLevel(recipe).fingerprint
    }

    /// The seen-set members of `entries`: each one's `Compiler.seenKeys(of:)`.
    static func seenKeys(_ entries: [Entry]) -> Set<String> {
        var seen: Set<String> = []
        for entry in entries {
            for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
        }
        return seen
    }

    /// The names of the fields in which a freshly compiled slot entry differs from the stored one: the recipe (level
    /// geometry, start, target, slack), its "po-key" fingerprint, the witness fields, repairs, slot, attempt and the
    /// authored fields. Index-dependent fields (index, id, world, tier, palette, variety) are not compared.
    static func differences(_ fresh: Entry, _ stored: Entry) throws -> [String] {
        var names: [String] = []
        let freshRecipe: Recipe = Compiler.recipe(of: fresh)
        let storedRecipe: Recipe = Compiler.recipe(of: stored)
        if freshRecipe != storedRecipe { names.append("recipe") }
        if try keyFingerprint(freshRecipe) != keyFingerprint(storedRecipe) { names.append("fingerprint") }
        if fresh.level.budget != stored.level.budget { names.append("budget") }
        if fresh.target != stored.target { names.append("target") }
        if fresh.turns != stored.turns { names.append("turns") }
        if fresh.moveCount != stored.moveCount { names.append("moveCount") }
        if fresh.solutionCount != stored.solutionCount { names.append("solutionCount") }
        if fresh.work != stored.work { names.append("work") }
        if fresh.repairs != stored.repairs { names.append("repairs") }
        if fresh.contrast != stored.contrast { names.append("contrast") }
        if fresh.slot != stored.slot { names.append("slot") }
        if fresh.attempt != stored.attempt { names.append("attempt") }
        if fresh.authored != stored.authored { names.append("authored") }
        if fresh.idea != stored.idea { names.append("idea") }
        if fresh.note != stored.note { names.append("note") }
        return names
    }

    /// The solved witness of `level` from its start (nil unless `solved`; any other result is recorded as an issue).
    static func solved(_ level: Level) throws -> PhotonWitness? {
        let result: PhotonSolverResult = try PhotonOrchardSolver.solve(level, start: nil, budget: Compiler.workBudget)
        switch result {
        case .solved(let found):
            return found
        case .trivial, .unsolvable:
            Issue.record("\(level.id) does not solve from its start: \(result)")
            return nil
        case .undecided(let work):
            Issue.record("\(level.id) undecided after \(work) nodes")
            return nil
        }
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(Failure) -> Void) -> Failure? {
        let result: Result<Void, Failure> = Result { () throws(Failure) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [Shape], authored: [Recipe], id: String = "photon-orchard") -> Failure? {
        refusal { () throws(Failure) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: Shape, name: String? = nil, sizes: [[Int]]? = nil, emitters: ClosedRange<Int>? = nil,
                         bends: ClosedRange<Int>? = nil, decoys: ClosedRange<Int>? = nil,
                         foliage: ClosedRange<Int>? = nil, turnable: Int? = nil, mostLeaves: Int? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil) -> Shape {
        Shape(name: name ?? shape.name, sizes: sizes ?? shape.sizes, emitters: emitters ?? shape.emitters,
              bends: bends ?? shape.bends, decoys: decoys ?? shape.decoys, foliage: foliage ?? shape.foliage,
              turnable: turnable ?? shape.turnable, shifts: shape.shifts, mostLeaves: mostLeaves ?? shape.mostLeaves,
              moves: moves ?? shape.moves, slack: slack ?? shape.slack, ideas: shape.ideas,
              attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: Recipe, emitterCells: [[Int]]? = nil, emitterDirections: [Int]? = nil,
                        emitterHues: [Int]? = nil, prismCells: [[Int]]? = nil, prismShifts: [Int]? = nil,
                        pinned: [Int]? = nil, fruitCells: [[Int]]? = nil, fruitHues: [Int]? = nil,
                        leafCells: [[Int]]? = nil, target: PhotonSetting? = nil, start: PhotonSetting? = nil,
                        slack: Int? = nil, idea: PhotonIdea?? = nil, note: String?? = nil) -> Recipe {
        Recipe(size: recipe.size, emitterCells: emitterCells ?? recipe.emitterCells,
               emitterDirections: emitterDirections ?? recipe.emitterDirections,
               emitterHues: emitterHues ?? recipe.emitterHues, prismCells: prismCells ?? recipe.prismCells,
               prismShifts: prismShifts ?? recipe.prismShifts, pinned: pinned ?? recipe.pinned,
               fruitCells: fruitCells ?? recipe.fruitCells, fruitHues: fruitHues ?? recipe.fruitHues,
               leafCells: leafCells ?? recipe.leafCells, target: target ?? recipe.target,
               start: start ?? recipe.start, slack: slack ?? recipe.slack, idea: idea ?? recipe.idea,
               note: note ?? recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "photon-orchard")
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.standardSeed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "000035b065212463")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "PhotonOrchardCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(Manifest.keyID == "po-key")
        #expect(Manifest.keyBudget == 60)
        #expect(Manifest.moveBounds == 1...12)
        #expect(Manifest.slackBounds == 0...10)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table.
        let names: [String] = ["first-beam", "tinted-glass", "hedgerow", "canopy", "full-orchard"]
        var sizes: [[[Int]]] = []
        sizes.append([[3, 3, 1], [4, 3, 1], [4, 4, 1]])
        sizes.append([[4, 3, 1], [4, 4, 1], [5, 4, 1]])
        sizes.append([[4, 4, 1], [5, 4, 1], [5, 5, 1]])
        sizes.append([[3, 3, 2], [4, 3, 2], [4, 4, 2], [3, 3, 3]])
        sizes.append([[4, 4, 2], [4, 4, 3], [5, 4, 3]])
        let emitters: [ClosedRange<Int>] = [1...1, 1...1, 1...2, 2...2, 2...3]
        let bends: [ClosedRange<Int>] = [1...1, 2...3, 1...2, 1...2, 1...2]
        let decoys: [ClosedRange<Int>] = [0...0, 0...1, 0...1, 1...2, 0...2]
        let foliage: [ClosedRange<Int>] = [0...0, 0...0, 0...2, 1...3, 1...4]
        let turnable: [Int] = [1, 1, 2, 2, 3]
        let shifts: [Bool] = [false, true, true, true, true]
        let mostLeaves: [Int] = [0, 0, 3, 5, 8]
        let moves: [ClosedRange<Int>] = [1...2, 2...3, 3...5, 4...6, 6...9]
        let slack: [Int] = [4, 4, 3, 3, 2]
        for band in 0..<standard.shapes.count {
            let shape: Shape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.sizes == sizes[band], "band \(band)")
            #expect(shape.emitters == emitters[band], "band \(band)")
            #expect(shape.bends == bends[band], "band \(band)")
            #expect(shape.decoys == decoys[band], "band \(band)")
            #expect(shape.foliage == foliage[band], "band \(band)")
            #expect(shape.turnable == turnable[band], "band \(band)")
            #expect(shape.shifts == shifts[band], "band \(band)")
            #expect(shape.mostLeaves == mostLeaves[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "band \(band)")
            // At most 8 prisms per draft (the largest is band index 4: 3 · 2 + 2).
            #expect(shape.emitters.upperBound * shape.bends.upperBound + shape.decoys.upperBound <= 8, "band \(band)")
            // A band's generated ideas are those introduced in it or earlier (spec table "Allowed").
            var expected: Set<PhotonIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
            #expect(Manifest.standardIdeas[band] == expected, "band \(band)")
        }
        var ideas: [PhotonIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [PhotonIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: Recipe = standard.authored[index]
            #expect(recipe.note == Self.authoredNotes[index], "authored \(index)")
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.pinned == recipe.pinned.sorted(), "authored \(index) pins not sorted")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect(recipe.target.directions.count == recipe.prismCells.count, "authored \(index)")
            #expect(recipe.start.directions.count == recipe.prismCells.count, "authored \(index)")
            #expect(recipe.prismShifts.count == recipe.prismCells.count, "authored \(index)")
            #expect(recipe.emitterDirections.count == recipe.emitterCells.count, "authored \(index)")
            #expect(recipe.emitterHues.count == recipe.emitterCells.count, "authored \(index)")
            #expect(recipe.fruitHues.count == recipe.fruitCells.count, "authored \(index)")
            #expect(recipe.slack == Self.authoredSlack[index], "authored \(index)")
            #expect(recipe.slack == Self.authoredBudgets[index] - Self.authoredMoves[index], "authored \(index)")
            for prism in recipe.pinned {
                #expect(recipe.start.directions[prism] == recipe.target.directions[prism],
                        "authored \(index) prism \(prism)")
            }
        }
    }

    // MARK: Catalog (SC-001; T-R03G1703-010)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "photon-orchard")
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            let level: Level = entry.level
            let position: Int = i % Manifest.perBand
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.world == i / 10 + 1, "\(level.id)")
            #expect(entry.tier == entry.world, "\(level.id)")
            #expect(entry.authored == (position < Manifest.authoredPerBand), "\(level.id)")
            #expect(level.id == Self.levelID(i))
            #expect(entry.moveCount == entry.turns.count, "\(level.id)")
            #expect(entry.moveCount >= 1, "\(level.id)")
            #expect(entry.moveCount <= level.budget, "\(level.id)")
            #expect(level.budget == entry.moveCount + Self.slack(of: entry), "\(level.id)")
            #expect(level.budget <= Self.budgetCap, "\(level.id)")
            #expect(entry.solutionCount == 1, "\(level.id)")
            #expect(!level.certifiedImpossible, "\(level.id)")
            #expect(level.startSetting != entry.target, "\(level.id)")
            #expect(entry.contrast != nil, "\(level.id)")
            #expect((0...Compiler.maxRepairs).contains(entry.repairs), "\(level.id)")
            #expect(Puzzle(level: level).isBoard(entry.target), "\(level.id)")
            if entry.authored {
                #expect(entry.slot == position, "\(level.id) slot \(entry.slot)")
                #expect(entry.attempt == 0, "\(level.id)")
                #expect(entry.repairs == 0, "\(level.id)")
            } else {
                let shape: Shape = Manifest.standard.shapes[entry.band]
                #expect((0..<shape.attempts).contains(entry.attempt), "\(level.id) attempt \(entry.attempt)")
                #expect(shape.sizes.contains(level.size), "\(level.id) size \(level.size)")
                #expect(shape.emitters.contains(level.emitterCells.count), "\(level.id)")
                #expect(level.turnablePrisms.count == shape.turnable, "\(level.id)")
                #expect(level.leafCells.count <= shape.mostLeaves, "\(level.id) leaves \(level.leafCells.count)")
                if !shape.shifts {
                    for shift in level.prismShifts { #expect(shift == 0, "\(level.id)") }
                }
            }
        }
        // Every generated slot 2 … 19 of a band appears exactly once.
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "po-001")
        #expect(Self.levelID(99) == "po-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1703-001: every witness verifies; its actions (turns, then the commit `actions(for:in:)` already
    /// appends) replay through the public play to `solved` at the target with moveCount = turns.count ≤ budget ≤ 60;
    /// the contrast unsolves the orchard with the stored judgement; moves lie in the band's range (authored: 1 … 12).
    @Test func witnessesVerifyAndReplay() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            let witness: PhotonWitness = Curriculum.witness(entry)
            #expect(Replay.verify(level, witness: witness), "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
            }
            var play: Play = Play(level: level)
            let actions: [PhotonOrchardAction] = Replay.actions(for: witness, in: level)
            #expect(actions.count == entry.moveCount + 1, "\(id)")
            if let last = actions.last {
                #expect(last == .commit(tick: entry.moveCount + 1), "\(id)")
            }
            for action in actions {
                if case .failure(let rejection) = play.apply(action) {
                    Issue.record("\(id) refuses \(action): \(rejection)")
                }
            }
            #expect(play.outcome == .solved, "\(id)")
            #expect(play.setting == entry.target, "\(id)")
            #expect(play.moves == entry.moveCount, "\(id)")
            #expect(play.moves <= level.budget && level.budget <= Self.budgetCap, "\(id)")

            let contrast: PhotonContrast = try #require(entry.contrast, "\(id) has no contrast")
            let moved: PhotonSetting = try #require(Puzzle(level: level).apply(contrast.move, to: entry.target),
                                                    "\(id)")
            let judgement: PhotonJudgement = Field.physicalJudge(level, moved)
            #expect(judgement != .solved, "\(id)")
            #expect(judgement == contrast.reason, "\(id)")
        }
    }

    // MARK: Variety (FR-011; T-R03G1703-010)

    @Test func varietyFromThePlanner() throws {
        let catalog: Curriculum = try Self.catalog()
        let planned: [LevelVariety] = Compiler.varieties(Manifest.standard)
        #expect(planned.count == catalog.entries.count)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(!entry.palette.isEmpty, "\(entry.level.id)")
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Uniqueness (SC-002; T-R03G1703-017)

    /// Whether every beam of `level` at `target` ends on a fruit whose target hue it holds (the stored level's trace
    /// at its target; clarify "walk = trace").
    static func everyBeamRipensItsFruit(_ level: Level, _ target: PhotonSetting) -> Bool {
        let readout: PhotonReadout = Field.readout(level, target)
        for beam in readout.beams {
            guard case .fruit(let fruit) = beam.end else { return false }
            guard fruit >= 0, fruit < level.fruitHues.count else { return false }
            if beam.finalHue.rawValue != level.fruitHues[fruit] { return false }
        }
        return !readout.beams.isEmpty
    }

    /// Band `band` against the solver: each level solved with exactly one solution, the stored target, turns, work
    /// and contrast; the certificate re-checks to 1; the screen and the twin test find nothing; every beam at the
    /// target ends on a fruit holding its hue.
    @Test(arguments: 0..<5) func bandIsUniqueAndProven(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            let found: PhotonWitness = try #require(try Self.solved(level), "\(id)")
            #expect(found.solutionCount == 1, "\(id) solutions \(found.solutionCount)")
            #expect(found.target == entry.target, "\(id)")
            #expect(found.moves == entry.turns, "\(id)")
            #expect(found.work == entry.work, "\(id)")
            #expect(found.work <= Self.workBound, "\(id) work \(found.work)")
            #expect(found.contrast == entry.contrast, "\(id)")
            #expect(found.contrast != nil, "\(id) has no contrast")
            #expect(!found.contradictsFlag, "\(id)")
            #expect(found.changedEntries == Curriculum.changedEntries(level, target: entry.target), "\(id)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
            #expect(certificate.entries.count <= Self.certificateBound, "\(id)")
            #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[band].moves.contains(entry.moveCount), "\(id)")
            }
            let made: Recipe = Compiler.recipe(of: entry)
            #expect(Compiler.screen(made) == nil, "\(id): the screen finds a competitor")
            #expect(Compiler.twin(made) == nil, "\(id): the target has a twin")
            #expect(Self.everyBeamRipensItsFruit(level, entry.target), "\(id): a beam misses its fruit")
            print("PROBE curriculum-proof \(id) work \(found.work) certificate \(certificate.entries.count)")
        }
    }

    /// The brute force (`PhotonSolverFixtures.brute`, the independent plain judgement over every setting of the
    /// turnable prisms) finds exactly the stored target at the stored move count; `physicalJudge` solves exactly that
    /// setting among the same settings; `PuzzleValidator.certify` (uniqueness `.goal`, `FairnessBudget(minLength: 1,
    /// maxLength: max(moveCount, 3 · turnable + 4), maxBranching: 2 · turnable, nodeBudget: FairnessBudget.maxNodes)`)
    /// is valid with one solved state, shortest = moveCount and explored = settingCount (analyze F23).
    @Test(arguments: 0..<5) func bruteForceAndCertifyAgree(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            let brute: PhotonBrute = X.brute(level)
            let expected: [[Int]] = [X.values(level, entry.target)]
            #expect(brute.solutions == expected, "\(id): solving settings \(brute.solutions)")
            #expect(brute.best == X.values(level, entry.target), "\(id)")
            #expect(brute.minCost == entry.moveCount, "\(id)")
            var physical: [PhotonSetting] = []
            for setting in F.allSettings(level) where Field.physicalJudge(level, setting) == .solved {
                physical.append(setting)
            }
            #expect(physical == [entry.target], "\(id): physicalJudge solves \(physical)")

            let turnable: Int = level.turnablePrisms.count
            let puzzle: Puzzle = Puzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(
                minLength: 1, maxLength: max(entry.moveCount, 3 * turnable + 4), maxBranching: 2 * turnable,
                nodeBudget: FairnessBudget.maxNodes)
            let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.turns, uniqueness: .goal,
                budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
            #expect(certificate.verdict == .valid, "\(id)")
            #expect(certificate.shortest == entry.moveCount, "\(id)")
            #expect(certificate.solvedStates == 1, "\(id)")
            #expect(certificate.explored == level.settingCount, "\(id)")
        }
    }

    @Test func noDuplicateFingerprintsOrGeometry() throws {
        let catalog: Curriculum = try Self.catalog()
        var fingerprints: Set<String> = []
        var keyFingerprints: Set<String> = []
        var keys: Set<String> = []
        for entry in catalog.entries {
            let made: Recipe = Compiler.recipe(of: entry)
            fingerprints.insert(entry.level.fingerprint)
            keyFingerprints.insert(try Self.keyFingerprint(made))
            keys.insert(Compiler.geometryKey(made))
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keyFingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
    }

    // MARK: Exact images of authored 8 (spec Q5; analyze F16; lead-scripts/g1703 cx.py)

    /// `value` on the 12-step hue ring, 0 … 11.
    static func wrapped(_ value: Int) -> Int {
        ((value % ring) + ring) % ring
    }

    /// The hue map h → sign · h + rotation on every emitter and fruit hue and δ → sign · δ on every prism shift
    /// (cx.py `hue_map`); geometry, directions and pins kept.
    static func hueMapped(_ recipe: Recipe, sign: Int, rotation: Int) -> Recipe {
        var emitterHues: [Int] = []
        for hue in recipe.emitterHues { emitterHues.append(wrapped(sign * hue + rotation)) }
        var fruitHues: [Int] = []
        for hue in recipe.fruitHues { fruitHues.append(wrapped(sign * hue + rotation)) }
        var shifts: [Int] = []
        for shift in recipe.prismShifts { shifts.append(wrapped(sign * shift)) }
        return rebuilt(recipe, emitterHues: emitterHues, prismShifts: shifts, fruitHues: fruitHues)
    }

    /// The cell `cell` under the lattice map (permutation, reversals) of a box of `size`: entry j is
    /// size[j] − 1 − cell[permutation[j]] when reversed, else cell[permutation[j]] (cx.py `mapped`; written here
    /// without `LatticeSymmetry`).
    static func mappedCell(_ cell: [Int], size: [Int], permutation: [Int], reversals: [Bool]) -> [Int] {
        var result: [Int] = []
        for j in 0..<3 {
            let value: Int = cell[permutation[j]]
            result.append(reversals[j] ? size[j] - 1 - value : value)
        }
        return result
    }

    /// The direction `direction` (0 … 5) under the lattice map: axis a = direction mod 3, sign s = direction ≥ 3;
    /// the axis j with permutation[j] = a, then j + 3 when s XOR reversals[j], else j (cx.py `mapped_dir`).
    static func mappedDirection(_ direction: Int, permutation: [Int], reversals: [Bool]) -> Int {
        let axis: Int = direction % 3
        var negative: Bool = direction >= 3
        var target: Int = 0
        for j in 0..<3 where permutation[j] == axis { target = j }
        if reversals[target] { negative.toggle() }
        return negative ? target + 3 : target
    }

    /// `recipe` under the lattice map (permutation, reversals) that keeps its box: every cell and every direction
    /// (emitters, target and start) mapped (cx.py `geo`).
    static func latticeMapped(_ recipe: Recipe, permutation: [Int], reversals: [Bool]) -> Recipe {
        let size: [Int] = recipe.size
        var emitterCells: [[Int]] = []
        for cell in recipe.emitterCells {
            emitterCells.append(mappedCell(cell, size: size, permutation: permutation, reversals: reversals))
        }
        var emitterDirections: [Int] = []
        for direction in recipe.emitterDirections {
            emitterDirections.append(mappedDirection(direction, permutation: permutation, reversals: reversals))
        }
        var prismCells: [[Int]] = []
        for cell in recipe.prismCells {
            prismCells.append(mappedCell(cell, size: size, permutation: permutation, reversals: reversals))
        }
        var fruitCells: [[Int]] = []
        for cell in recipe.fruitCells {
            fruitCells.append(mappedCell(cell, size: size, permutation: permutation, reversals: reversals))
        }
        var leafCells: [[Int]] = []
        for cell in recipe.leafCells {
            leafCells.append(mappedCell(cell, size: size, permutation: permutation, reversals: reversals))
        }
        var target: [Int] = []
        for direction in recipe.target.directions {
            target.append(mappedDirection(direction, permutation: permutation, reversals: reversals))
        }
        var start: [Int] = []
        for direction in recipe.start.directions {
            start.append(mappedDirection(direction, permutation: permutation, reversals: reversals))
        }
        return rebuilt(recipe, emitterCells: emitterCells, emitterDirections: emitterDirections,
                       prismCells: prismCells, fruitCells: fruitCells, leafCells: leafCells,
                       target: PhotonSetting(directions: target), start: PhotonSetting(directions: start))
    }

    /// `recipe` with every object list reversed (emitters, prisms with their shifts, target and start, fruits,
    /// leaves) and the pins renumbered and sorted (cx.py `relabel`).
    static func relisted(_ recipe: Recipe) -> Recipe {
        let count: Int = recipe.prismCells.count
        var pinned: [Int] = []
        for prism in recipe.pinned { pinned.append(count - 1 - prism) }
        pinned.sort()
        let target: [Int] = Array(recipe.target.directions.reversed())
        let start: [Int] = Array(recipe.start.directions.reversed())
        return rebuilt(recipe, emitterCells: Array(recipe.emitterCells.reversed()),
                       emitterDirections: Array(recipe.emitterDirections.reversed()),
                       emitterHues: Array(recipe.emitterHues.reversed()),
                       prismCells: Array(recipe.prismCells.reversed()),
                       prismShifts: Array(recipe.prismShifts.reversed()), pinned: pinned,
                       fruitCells: Array(recipe.fruitCells.reversed()), fruitHues: Array(recipe.fruitHues.reversed()),
                       leafCells: Array(recipe.leafCells.reversed()), target: PhotonSetting(directions: target),
                       start: PhotonSetting(directions: start))
    }

    /// The x mirror (permutation (0, 1, 2), reversals (1, 0, 0); cx.py line 88).
    static func mirrored(_ recipe: Recipe) -> Recipe {
        let reversals: [Bool] = [true, false, false]
        return latticeMapped(recipe, permutation: [0, 1, 2], reversals: reversals)
    }

    /// The x↔y swap (permutation (1, 0, 2), no reversal; cx.py line 89).
    static func swapped(_ recipe: Recipe) -> Recipe {
        let reversals: [Bool] = [false, false, false]
        return latticeMapped(recipe, permutation: [1, 0, 2], reversals: reversals)
    }

    /// One copy of authored 8 as the lead's model wrote it (`cx.json`): its target, start and "po-key" fingerprint.
    struct ModelCopy {
        let name: String
        let recipe: Recipe
        let target: [Int]
        let start: [Int]
        let fingerprint: String
    }

    /// The six copies of authored 8 (hue rotation by 5, hue reflection, x mirror, x↔y swap, relisting and all five,
    /// in cx.py's order rot → ref → mirror → swap → relabel) with the model's values. // MODEL: cx.json "dup.*".
    static func authoredEightCopies() -> [ModelCopy] {
        let base: Recipe = Manifest.standard.authored[7]
        let rotated: Recipe = hueMapped(base, sign: 1, rotation: 5)
        let reflected: Recipe = hueMapped(base, sign: -1, rotation: 0)
        let all: Recipe = relisted(swapped(mirrored(hueMapped(rotated, sign: -1, rotation: 0))))
        var copies: [ModelCopy] = []
        copies.append(ModelCopy(
            name: "rotated", recipe: rotated, target: [4, 4, 5, 2], start: [4, 1, 2, 2],
            fingerprint: "2bb6b82afa50e9a934541e96e16607524be82e473be5b8340f52432b2934140f"))
        copies.append(ModelCopy(
            name: "reflected", recipe: reflected, target: [4, 4, 5, 2], start: [4, 1, 2, 2],
            fingerprint: "bac4a6734a6148b656753e734bfcf02a62cba2fe58b267aed199e9a2e4d2ed46"))
        copies.append(ModelCopy(
            name: "mirrored", recipe: mirrored(base), target: [4, 4, 5, 2], start: [4, 1, 2, 2],
            fingerprint: "0fbb8dce6db374aa4a5261ce045874c96a524f745debeee1bb4015765b37309a"))
        copies.append(ModelCopy(
            name: "swapped", recipe: swapped(base), target: [3, 3, 5, 2], start: [3, 0, 2, 2],
            fingerprint: "a5e7719dabcc372adfe5a8c13eec179e515cd3e9f752e88d3ed00ac86f9dd6f1"))
        copies.append(ModelCopy(
            name: "relisted", recipe: relisted(base), target: [2, 5, 4, 4], start: [2, 2, 1, 4],
            fingerprint: "e70569aaade6b270d062666753327cee44eec1bd6dede04d64789210132da324"))
        copies.append(ModelCopy(
            name: "all five", recipe: all, target: [2, 5, 3, 3], start: [2, 2, 0, 3],
            fingerprint: "9dd9cfc87ad330e8763c86a35096ecac0712053f976f4c20b5117c6c172c4b49"))
        return copies
    }

    /// SC-R03G1703-003: authored 8 and its six copies have one geometry key, seven "po-key" fingerprints, 1 solution
    /// and 6 moves each; each copy is refused `duplicate` by `Compiler.checkAuthored` in band index 3 with a seen set
    /// holding authored 8's keys (`Compiler.seenKeys(of:)` of po-062) and accepted with an empty one, so the seen
    /// check alone refuses it. Every copy keeps 2 turnable prisms and 2 emitters (no `trio`, no `grove`), so its ideas
    /// are taught at band index 3 and the earlier idea gate passes (R03-G16-03 lesson I1).
    @Test func authoredEightCopiesShareTheKeyAndAreRefused() throws {
        let base: Recipe = Manifest.standard.authored[7]
        #expect(base.idea == .bruise)
        let key: String = Compiler.geometryKey(base)
        let baseFingerprint: String = try Self.keyFingerprint(base)
        // MODEL: cx.json "dup.base".fp (authored.json "bruise" fingerprint).
        #expect(baseFingerprint == "3244c165b418110a8577320856db1e7b97b56c0e82dd5c9e50258f0072397df1")
        let stored: Entry = try Self.storedEntry(Self.bandStart(3) + 1)
        #expect(stored.idea == .bruise)
        let held: Set<String> = Self.seenKeys([stored])
        let expectedHeld: Set<String> = [key, baseFingerprint]
        #expect(held == expectedHeld, "seenKeys(of:) of authored 8")

        var fingerprints: Set<String> = [baseFingerprint]
        for copy in Self.authoredEightCopies() {
            let label: String = "\(copy.name) copy of authored 8"
            let made: Recipe = copy.recipe
            // The transform reproduces the model's copy.
            #expect(made.target.directions == copy.target, "\(label)")
            #expect(made.start.directions == copy.start, "\(label)")
            #expect(made.size == base.size, "\(label)")
            #expect(made.slack == base.slack, "\(label)")
            #expect(made.idea == base.idea && made.note == base.note, "\(label)")

            #expect(Compiler.geometryKey(made) == key, "\(label)")
            let fingerprint: String = try Self.keyFingerprint(made)
            #expect(fingerprint == copy.fingerprint, "\(label)")
            #expect(fingerprint != baseFingerprint, "\(label)")
            fingerprints.insert(fingerprint)

            let level: Level = try Self.keyLevel(made)
            #expect(Field.physicalJudge(level, made.target) == .solved, "\(label)")
            let witness: PhotonWitness = try #require(try Self.solved(level), "\(label)")
            #expect(witness.solutionCount == 1, "\(label)")
            #expect(witness.moveCount == 6, "\(label)")
            #expect(witness.target == made.target, "\(label)")
            // MODEL: cx.json "dup.*".turns ("p1 +1 ×3, p2 +1 ×3" for every copy).
            let runs: [String] = ["p1+1 x3", "p2+1 x3"]
            #expect(X.runs(witness.moves) == runs, "\(label)")
            #expect(level.turnablePrisms.count == 2 && level.emitterCells.count == 2, "\(label)")

            var seen: Set<String> = held
            let refused: Failure? = Self.refusal { () throws(Failure) in
                _ = try Compiler.checkAuthored(made, index: 7, band: 3, seen: &seen)
            }
            #expect(refused == .recipe(index: 7, reason: "duplicate"), "\(label): \(String(describing: refused))")
            #expect(refused?.reasonCode == "r3-g17.curriculum", "\(label)")
            var empty: Set<String> = []
            let accepted: Failure? = Self.refusal { () throws(Failure) in
                _ = try Compiler.checkAuthored(made, index: 7, band: 3, seen: &empty)
            }
            #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        }
        #expect(fingerprints.count == 7)
    }

    // MARK: Digest and resource (SC-004; T-R03G1703-013)

    /// The digest pin. While it reads "RECORD" the value is printed (`PROBE curriculum-digest <value>`) and the test
    /// passes (spec Q9; never `OrchardFixtures.checkPin`, which fails on "RECORD").
    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        #expect(digest.count == 64)
        if Self.pinnedDigest != "RECORD" {
            #expect(digest == Self.pinnedDigest)
        }
    }

    /// The digest of spec Q9 rebuilt by hand, and the 10 authored digest lines of the model (they hold no draw).
    @Test func digestFollowsSpecQ9() throws {
        let catalog: Curriculum = try Self.catalog()
        var text: String = catalog.id + "\n"
        for entry in catalog.entries {
            var parts: [String] = []
            for direction in entry.target.directions { parts.append(String(direction)) }
            text += "\(entry.level.fingerprint) \(entry.moveCount) " + parts.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let first: Entry = try Self.storedEntry(0)
        let firstLine: String = Curriculum.digestLine(first)
        #expect(firstLine == first.level.fingerprint + " " + String(first.moveCount) + " " + first.target.line)
        #expect(firstLine.split(separator: " ").count == 3)
        // Spec Q9.
        #expect(firstLine.hasPrefix("db83e4f68c9cafe60196"), "\(firstLine)")
        #expect(firstLine.hasSuffix(" 1 3"), "\(firstLine)")
        let grove: Entry = try Self.storedEntry(81)
        #expect(Curriculum.digestLine(grove).hasSuffix(" 7 3,2,5"))
        // MODEL: catalog.json "line" of the 10 authored entries.
        var model: [(Int, String)] = []
        model.append((0, "db83e4f68c9cafe60196ee4d3e7af237d351379860d9f0504f6007a3f44733ac 1 3"))
        model.append((1, "4975bb7cdee535f9add2f099427498aef47c49142debbaf6d34cb527b3055e19 2 0"))
        model.append((20, "0c99710e702d5b7bf41c8f1deee63951033ea0c5603dbbcc8f517f2b796d34b2 3 4,0,0,5"))
        model.append((21, "ab42d60cc6532fd01a9663ce0ee3b4953c271aca9a6dfb43475dec980e886522 3 4,4,0,5"))
        model.append((40, "06101af2a665d343aaceaffa19c3b0cf9462bdcc168a0dcc3615d0335be96577 5 4,3,2"))
        model.append((41, "641dd82edd51cfc8bf514019aa333895d6e04596c35e626eba76813c1e879586 5 0,4,1"))
        model.append((60, "24d604a58745f15168c23c8e4e40bb8bed37b80497be44e803f619b4f8e05086 5 1,1,0,1"))
        model.append((61, "000ddd9934d92edaff7ee61dceaaef973afae60dba62b1ec09e6d4d8d3ee2538 6 4,4,5,2"))
        model.append((80, "d6db12cfe6b8d7f4a06d17eb4571322a136bce2caf12b8348b41fc79ef766231 7 0,2,0,2"))
        model.append((81, "7e68820763acadd228bd90ec342ce793d87734b01cc7af380ba4de6b3bacd976 7 3,2,5"))
        for (index, line) in model {
            #expect(Curriculum.digestLine(try Self.storedEntry(index)) == line, "\(Self.levelID(index))")
        }
    }

    /// Authored 1's "po-key" level (budget 60) has the model's fingerprint (spec "Model predictions"); it needs no
    /// resource.
    @Test func authoredOneKeyFingerprint() throws {
        let fingerprint: String = try Self.keyFingerprint(Manifest.standard.authored[0])
        #expect(fingerprint.hasPrefix("090cc5f4917a1b90"), "\(fingerprint)")
        // MODEL: authored.json "fingerprint" of authored 1.
        #expect(fingerprint == "090cc5f4917a1b90213160b5a86e538ff8855917cf408a1df025273bf543f25d")
    }

    /// Every band, one case each: the fresh compile (once per process) encodes byte for byte equal to the stored
    /// band.
    @Test(arguments: 0..<5) func bandEqualsFreshCompile(band: Int) throws {
        let fresh: [Entry] = try Self.freshBand(band).get()
        let catalog: Curriculum = try Self.catalog()
        let stored: [Entry] = try Self.storedBand(band)
        #expect(fresh.count == Manifest.perBand)
        let freshPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: fresh, rejections: [:])
        let storedPart: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: stored, rejections: [:])
        let freshBytes: Data = freshPart.encoded()
        let storedBytes: Data = storedPart.encoded()
        #expect(freshBytes == storedBytes, "band \(band) differs from a fresh compile")
        if freshBytes != storedBytes {
            print("PROBE curriculum-band-mismatch \(band) \(freshPart.digest)")
        }
    }

    /// One fixed generated slot per band (research D6): `compileSlot` with the keys and "po-key" fingerprints of the
    /// band's authored levels and of the stored generated entries of earlier slots equals the stored entry of that
    /// slot.
    @Test(arguments: 0..<5) func oneSlotPerBandEqualsFreshCompile(band: Int) throws {
        let slot: Int = Self.checkedSlots[band]
        let stored: [Entry] = try Self.storedBand(band)
        var earlier: [Entry] = []
        var target: Entry? = nil
        for entry in stored {
            if entry.authored || entry.slot < slot { earlier.append(entry) }
            if !entry.authored && entry.slot == slot { target = entry }
        }
        let expected: Entry = try #require(target, "band \(band) has no stored slot \(slot)")
        #expect(earlier.count == slot, "slot \(slot) follows \(earlier.count) levels")
        let seen: Set<String> = Self.seenKeys(earlier)
        let fresh: Entry = try Compiler.compileSlot(Manifest.standard, band: band, slot: slot, seen: seen)
        print("PROBE curriculum-slot band \(band) slot \(slot) attempt \(fresh.attempt)")
        let placed: Entry = try Compiler.placed(fresh, manifest: Manifest.standard, index: expected.index)
        #expect(placed.level == expected.level, "band \(band) slot \(slot) level")
        let names: [String] = try Self.differences(placed, expected)
        #expect(names.isEmpty, "band \(band) slot \(slot) differs in \(names)")
    }

    /// The stored rejection totals equal the per-band sum of the stored generated entries' accepted attempt indices
    /// (each slot's attempt index equals its own rejection count).
    @Test func rejectionTotalsEqualStoredAttempts() throws {
        let catalog: Curriculum = try Self.catalog()
        var stored: Int = 0
        for (_, count) in catalog.rejections { stored += count }
        var perBand: [Int] = []
        for band in 0..<Manifest.bandCount {
            var sum: Int = 0
            for entry in try Self.storedBand(band) where !entry.authored { sum += entry.attempt }
            perBand.append(sum)
        }
        var total: Int = 0
        for value in perBand { total += value }
        print("PROBE curriculum-band-rejections \(perBand)")
        #expect(stored == total, "rejections \(catalog.rejections) per band \(perBand)")
    }

    /// The bundled resource is the canonical encoding of what it decodes to; `encoded()` → `decode` round trips byte
    /// for byte.
    @Test func resourceIsCanonicalAndRoundTrips() throws {
        let catalog: Curriculum = try Self.catalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let stored: Data = try Curriculum.resourceBytes()
        #expect(stored == data, "the bundled resource is not the canonical encoding of its catalog")
        // Sorted keys: the document opens with its first key in byte order and ends with one LF.
        let text: String = String(decoding: stored, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        #expect(!text.contains("\r"))
        #expect(text.contains("{\"attempt\":"))
        #expect(text.contains("\"seed\":\"000035b065212463\""))
        #expect(text.contains("\"target\":{\"directions\":["))
        print("PROBE curriculum-bytes \(stored.count)")
        #expect(stored.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(stored)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
    }

    /// Compiling band index 0 twice gives the same bytes (the shared static is one compile, this test runs a second).
    @Test func bandZeroCompilesIdenticallyTwice() throws {
        let first: [Entry] = try Self.freshBand(0).get()
        let second: [Entry] = try Compiler.compileBand(Manifest.standard, band: 0)
        let standard: Manifest = Manifest.standard
        let firstBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: first,
                                          rejections: [:]).encoded()
        let secondBytes: Data = Curriculum(id: standard.id, seed: standard.seed, entries: second,
                                           rejections: [:]).encoded()
        #expect(firstBytes == secondBytes)
    }

    /// US2 scenario 2 (band index 0 only): the seed + 1 changes at least one of the 18 generated levels and keeps the
    /// 2 authored levels (SC-R03G1703-004).
    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed &+ 1))
        #expect(other.authored == standard.authored)
        let mine: [Entry] = try Self.storedBand(0)
        let theirs: [Entry] = try Compiler.compileBand(other, band: 0)
        try #require(theirs.count == Manifest.perBand)
        for position in 0..<Manifest.authoredPerBand {
            let id: String = Self.levelID(position)
            #expect(theirs[position].level == mine[position].level, "\(id)")
            #expect(theirs[position].target == mine[position].target, "\(id)")
            #expect(theirs[position].turns == mine[position].turns, "\(id)")
        }
        var mineGenerated: Set<String> = []
        var theirsGenerated: Set<String> = []
        for position in Manifest.authoredPerBand..<Manifest.perBand {
            mineGenerated.insert(try Self.keyFingerprint(Compiler.recipe(of: mine[position])))
            theirsGenerated.insert(try Self.keyFingerprint(Compiler.recipe(of: theirs[position])))
        }
        #expect(mineGenerated != theirsGenerated, "another seed generates the same band-0 levels")
    }

    /// Seeds 0 and UInt64.max are valid manifests and compile band index 0 (20 levels, the same authored ones).
    @Test func extremeSeedsCompileBandZero() throws {
        let zero: Manifest = try #require(Self.reseeded(0))
        let largest: Manifest = try #require(Self.reseeded(UInt64.max))
        #expect(zero.seed == 0)
        #expect(largest.seed == UInt64.max)
        #expect(CurriculumText.seedHex(UInt64.max) == "ffffffffffffffff")
        #expect(CurriculumText.seedHex(0) == "0000000000000000")
        let mine: [Entry] = try Self.storedBand(0)
        var manifests: [Manifest] = []
        manifests.append(zero)
        manifests.append(largest)
        for manifest in manifests {
            let entries: [Entry] = try Compiler.compileBand(manifest, band: 0)
            #expect(entries.count == Manifest.perBand, "seed \(manifest.seed)")
            for position in 0..<min(entries.count, Manifest.perBand) {
                #expect(entries[position].index == position, "seed \(manifest.seed)")
                #expect(entries[position].level.id == Self.levelID(position), "seed \(manifest.seed)")
                #expect(Replay.verify(entries[position].level, witness: Curriculum.witness(entries[position])))
            }
            for position in 0..<min(entries.count, Manifest.authoredPerBand) {
                #expect(entries[position].level == mine[position].level, "seed \(manifest.seed)")
            }
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1703-018)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [Recipe] = Manifest.standard.authored
        // MODEL: authored.json "fingerprint" ("po-key" level at budget 60) of the 10 authored recipes.
        var modelKeys: [String] = []
        modelKeys.append("090cc5f4917a1b90213160b5a86e538ff8855917cf408a1df025273bf543f25d")
        modelKeys.append("6c8fd0c22bcb98e3a3ff22f277dae8657c77854b29458959abe781b72b485609")
        modelKeys.append("53b9c07faef6e00625335d41049451812ef149b282582cada64dde8986616866")
        modelKeys.append("904fe311081e5da21dc15a16903b14efa06cdfaf54daa29e8e1ac7e16adb85dd")
        modelKeys.append("3f18b10238c17df846c477526508632b528376f5eb34928f080e8a1723345f81")
        modelKeys.append("b17a30cd648edf6f17aef6f397fa0d59f855e0bd9bddd1ede0b129ab414b2db1")
        modelKeys.append("7d0eb5372b1ce537e2056da18104705c6a0871d477bf8ab219029a8df40327c7")
        modelKeys.append("3244c165b418110a8577320856db1e7b97b56c0e82dd5c9e50258f0072397df1")
        modelKeys.append("4506f14c475fef05849251db5fb8a5d1cd6320ca46f279a95b112aa0f5a2465e")
        modelKeys.append("7d36a274df9a371819a66abf09adca8325c317d19267dc0f44f1d11a0da903df")
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                let id: String = entry.level.id
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(id)")
                    #expect(!entry.authored, "\(id)")
                    continue
                }
                let recipeIndex: Int = band * Manifest.authoredPerBand + position
                let recipe: Recipe = authored[recipeIndex]
                #expect(entry.authored, "\(id)")
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(id)")
                #expect(entry.idea == Self.authoredIdeas[recipeIndex], "\(id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(id)")
                #expect(entry.note == Self.authoredNotes[recipeIndex], "\(id)")
                #expect(entry.moveCount == Self.authoredMoves[recipeIndex], "\(id) moves \(entry.moveCount)")
                #expect(entry.level.budget == Self.authoredBudgets[recipeIndex], "\(id) budget")
                #expect(entry.work == Self.authoredWork[recipeIndex], "\(id) work \(entry.work)")
                #expect(entry.repairs == 0, "\(id) repairs \(entry.repairs)")
                #expect(entry.attempt == 0, "\(id)")
                #expect(entry.slot == position, "\(id)")
                #expect(X.runs(entry.turns) == Self.authoredRuns[recipeIndex], "\(id) turns \(X.runs(entry.turns))")
                // The catalog level is the recipe as written (0 repair rounds).
                let rebuiltLevel: Level = try Compiler.level(from: recipe, id: id, budget: entry.level.budget)
                #expect(rebuiltLevel == entry.level, "\(id)")
                #expect(entry.target == recipe.target, "\(id)")
                #expect(entry.level.startSetting == recipe.start, "\(id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(id)")
                #expect(try Self.keyFingerprint(recipe) == modelKeys[recipeIndex], "\(id) po-key fingerprint")
                // The contrast of the spec table: prism id, direction and judgement text.
                let contrast: PhotonContrast = try #require(entry.contrast, "\(id)")
                #expect(Field.prismID(entry.level, control: contrast.move.control)
                            == Self.authoredContrastPrisms[recipeIndex], "\(id)")
                #expect(contrast.move.direction == Self.authoredContrastDirection, "\(id)")
                #expect(contrast.reason.canonicalText == Self.authoredContrasts[recipeIndex], "\(id)")
                // The certificate size of the spec (the stored form keeps none, so the solver recomputes it).
                let found: PhotonWitness = try #require(try Self.solved(entry.level), "\(id)")
                let certificate: ProductRefutation = try #require(found.certificate, "\(id)")
                #expect(certificate.entries.count == Self.authoredCertificates[recipeIndex], "\(id) certificate")
                #expect(found.work == Self.authoredWork[recipeIndex], "\(id)")
            }
        }
    }

    /// The authored recipes pass the compiler's authored check in their own band with 0 repair rounds and a fresh
    /// seen set per band (T-R03G1703-019).
    @Test func authoredRecipesPassTheAuthoredCheck() {
        let authored: [Recipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            var seen: Set<String> = []
            for position in 0..<Manifest.authoredPerBand {
                let index: Int = band * Manifest.authoredPerBand + position
                let found: Failure? = Self.refusal { () throws(Failure) in
                    _ = try Compiler.checkAuthored(authored[index], index: index, band: band, seen: &seen)
                }
                #expect(found == nil, "authored \(index + 1): \(String(describing: found))")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        // MODEL: authored.json "ideas" of each authored level.
        var modelIdeas: [Set<PhotonIdea>] = []
        modelIdeas.append([.aim])
        modelIdeas.append([.aim, .wrap])
        modelIdeas.append([.aim, .tint, .pinned])
        modelIdeas.append([.aim, .pinned])
        modelIdeas.append([.aim, .tint, .pinned, .pair])
        modelIdeas.append([.aim, .wrap, .tint, .pinned, .pair, .leaf])
        modelIdeas.append([.aim, .wrap, .tint, .pinned, .pair, .leaf, .lift])
        modelIdeas.append([.aim, .tint, .pinned, .pair, .leaf, .lift, .bruise])
        modelIdeas.append([.aim, .wrap, .tint, .pinned, .pair, .leaf, .lift, .trio])
        modelIdeas.append([.aim, .wrap, .tint, .pair, .leaf, .lift, .trio, .grove])
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            let entry: Entry = catalog.entries[catalogIndex]
            #expect(entry.idea == Self.authoredIdeas[index], "authored \(index)")
            let used: Set<PhotonIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            #expect(used == modelIdeas[index], "authored \(index) uses \(used)")
        }
        var counts: [PhotonIdea: Int] = [:]
        for entry in catalog.entries {
            let used: Set<PhotonIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            #expect(used.contains(.aim), "\(entry.level.id)")
            for idea in used {
                counts[idea, default: 0] += 1
                let introduced: Int = Self.introductionBand[idea] ?? Int.max
                #expect(introduced <= entry.band, "\(entry.level.id) uses \(idea) before band \(introduced)")
                if !entry.authored {
                    #expect(Manifest.standard.shapes[entry.band].ideas.contains(idea), "\(entry.level.id) \(idea)")
                }
            }
            if let idea = entry.idea {
                #expect(used.contains(idea), "\(entry.level.id) does not use \(idea)")
            }
        }
        print("PROBE curriculum-idea-counts \(counts)")
    }

    @Test func movesRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            var moves: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                moves.append(catalog.entries[Self.bandStart(band) + position].moveCount)
            }
            #expect(moves.count == 18, "band \(band)")
            for i in 1..<moves.count {
                #expect(moves[i - 1] <= moves[i], "band \(band) moves \(moves)")
            }
            let shape: Shape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1703-022)

    /// The shape refusals, one per field and bound, in the check order: (band, shape, reason). Each changes one
    /// field of a standard shape.
    static func shapeCases(_ shapes: [Shape]) -> [(Int, Shape, String)] {
        var cases: [(Int, Shape, String)] = []
        cases.append((0, reshaped(shapes[0], name: ""), "name"))
        cases.append((0, reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        let none: [[Int]] = []
        cases.append((0, reshaped(shapes[0], sizes: none), "sizes"))
        cases.append((1, reshaped(shapes[1], sizes: [[4, 3, 1], [6, 3, 1]]), "sizes"))
        cases.append((1, reshaped(shapes[1], sizes: [[1, 1, 1]]), "sizes"))
        cases.append((2, reshaped(shapes[2], sizes: [[4, 4]]), "sizes"))
        cases.append((3, reshaped(shapes[3], sizes: [[3, 3, 0]]), "sizes"))
        cases.append((0, reshaped(shapes[0], emitters: 0...1), "emitters"))
        cases.append((4, reshaped(shapes[4], emitters: 2...5), "emitters"))
        cases.append((0, reshaped(shapes[0], bends: 0...1), "bends"))
        cases.append((0, reshaped(shapes[0], bends: 1...9), "bends"))
        cases.append((1, reshaped(shapes[1], decoys: -1...1), "decoys"))
        cases.append((0, reshaped(shapes[0], decoys: 0...8), "decoys"))
        // Within its own bounds, but 3 · 2 + 3 = 9 prisms exceed a level's 8.
        cases.append((4, reshaped(shapes[4], decoys: 0...3), "decoys"))
        cases.append((2, reshaped(shapes[2], foliage: -1...2), "foliage"))
        cases.append((2, reshaped(shapes[2], foliage: 0...17), "foliage"))
        cases.append((0, reshaped(shapes[0], turnable: 0), "turnable"))
        cases.append((4, reshaped(shapes[4], turnable: 5), "turnable"))
        // Below the foliage's upper bound (band index 3: foliage 1 … 3) and above 16.
        cases.append((3, reshaped(shapes[3], mostLeaves: 2), "mostLeaves"))
        cases.append((4, reshaped(shapes[4], mostLeaves: 17), "mostLeaves"))
        cases.append((3, reshaped(shapes[3], moves: 0...6), "moves"))
        cases.append((4, reshaped(shapes[4], moves: 6...13), "moves"))
        cases.append((4, reshaped(shapes[4], slack: 11), "slack"))
        cases.append((4, reshaped(shapes[4], slack: -1), "slack"))
        cases.append((0, reshaped(shapes[0], attempts: 0), "attempts"))
        cases.append((4, reshaped(shapes[4], attempts: 10_001), "attempts"))
        return cases
    }

    /// The recipe refusals on the authored recipes, with the contract's inputs, in the check order:
    /// (index, recipe, reason).
    static func recipeCases(_ authored: [Recipe]) throws -> [(Int, Recipe, String)] {
        var cases: [(Int, Recipe, String)] = []
        // A start equal to the target, checked before the build (authored 1 with start [3]).
        cases.append((0, rebuilt(authored[0], start: PhotonSetting(directions: [3])), "start"))
        // The level's own rules through the "po-key" level: a leaf on the fruit's cell (authored 1, fruit (0,0,0)).
        cases.append((0, rebuilt(authored[0], leafCells: [[0, 0, 0]]), "r3-g17.cells"))
        // A start that is another solving setting: the cx-still recipe with start +x and hidden target +y.
        let still: Recipe = try cxStillRecipe()
        try #require(still.target.directions == [1, 0, 4, 0, 2], "cx-still's hidden target is +y")
        cases.append((2, rebuilt(still, start: PhotonSetting(directions: [0, 0, 4, 0, 2])), "r3-g17.startSolved"))
        // The target: a 3-entry target, a target that does not solve, a direction off the ring (authored 3, 2).
        cases.append((2, rebuilt(authored[2], target: PhotonSetting(directions: [4, 0, 0])), "target"))
        cases.append((2, rebuilt(authored[2], target: PhotonSetting(directions: [3, 0, 0, 5])), "target"))
        cases.append((1, rebuilt(authored[1], target: PhotonSetting(directions: [6])), "target"))
        // A pinned prism away from its target: authored 3 with start [1, 1, 0, 5] (pinned prism 1 moved from +x to
        // +y; the level builds, its start loses the beam, and the target still solves under `physicalJudge`).
        cases.append((2, rebuilt(authored[2], start: PhotonSetting(directions: [1, 1, 0, 5])), "pinned"))
        cases.append((0, rebuilt(authored[0], slack: 11), "slack"))
        cases.append((4, rebuilt(authored[4], slack: -1), "slack"))
        let missingIdea: PhotonIdea? = nil
        cases.append((5, rebuilt(authored[5], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        cases.append((6, rebuilt(authored[6], note: .some(tooLong)), "note"))
        let empty: String? = ""
        cases.append((7, rebuilt(authored[7], note: .some(empty)), "note"))
        let missingNote: String? = nil
        cases.append((8, rebuilt(authored[8], note: .some(missingNote)), "note"))
        // The idea is checked before the note (R03-G16-03 analyze A9).
        cases.append((9, rebuilt(authored[9], idea: .some(missingIdea), note: .some(missingNote)), "idea"))
        return cases
    }

    @Test func manifestRefusalsCarryTheReasonCode() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [Shape] = standard.shapes
        let authored: [Recipe] = standard.authored
        var shapes4: [Shape] = shapes
        shapes4.removeLast()
        var authored9: [Recipe] = authored
        authored9.removeLast()

        var cases: [(Failure?, Failure)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Photon_Orchard"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "o", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in Self.shapeCases(shapes) {
            var list: [Shape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in try Self.recipeCases(authored) {
            var list: [Recipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [Shape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [Recipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], leafCells: [[0, 3, 0]])
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Orchard"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: Shape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [Shape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))
        // Within one recipe the start comes first, then the level rules (a refused level before a bad slack and note).
        let tooLong: String? = String(repeating: "n", count: 81)
        var worst: [Recipe] = authored
        worst[3] = Self.rebuilt(authored[3], leafCells: [[1, 0, 0]], slack: 11, note: .some(tooLong))
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "r3-g17.cells")))
        worst[3] = Self.rebuilt(authored[3], leafCells: [[1, 0, 0]], start: authored[3].target)
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "start")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g17.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "o", count: 64)) == nil)
    }

    /// The small manifest (research D9) with band index 0 replaced by the exhausted shape: `compile` throws the
    /// exhaustion of band index 0 at its first generated level and returns no partial catalog (analyze F10; the
    /// counts are agent A's `compileBand` case).
    @Test func exhaustedSmallBandLeavesNoPartialCatalog() throws {
        let small: Manifest = try Self.smallManifest()
        var shapes: [Shape] = small.shapes
        shapes[0] = Self.exhaustedShape()
        let manifest: Manifest = try Manifest(id: small.id, seed: small.seed, shapes: shapes, authored: small.authored)
        var compiled: Curriculum? = nil
        let found: Failure? = Self.refusal { () throws(Failure) in
            compiled = try Compiler.compile(manifest)
        }
        #expect(compiled == nil, "a partial catalog was returned")
        #expect(found?.reasonCode == "r3-g17.curriculum")
        guard case .some(.exhausted(let band, let level, let rejections)) = found else {
            Issue.record("expected exhaustion, found \(String(describing: found))")
            return
        }
        #expect(band == 0)
        #expect(level == Manifest.authoredPerBand)
        print("PROBE curriculum-exhausted \(rejections)")
    }

    /// Counterexample 1 as an authored recipe: r03-g17-cx-spare with hidden target [3, 3, 2] (idea and note added so
    /// the manifest checks pass) is refused `twin` by the compiler's authored check before any solve; its twin is the
    /// full setting [0, 3, 2] (spec §Counterexamples 1).
    @Test func twinAuthoredRecipeIsRefused() throws {
        let standard: Manifest = Manifest.standard
        let spare: Recipe = try Self.cxSpareRecipe()
        #expect(spare.target.directions == [3, 3, 2])
        let aim: PhotonIdea? = .aim
        let note: String? = "A spare prism off the beam changes nothing."
        let recipe: Recipe = Self.rebuilt(spare, slack: 4, idea: .some(aim), note: .some(note))
        #expect(Compiler.twin(recipe) == PhotonSetting(directions: [0, 3, 2]))
        var authored: [Recipe] = standard.authored
        authored[0] = recipe
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found == .recipe(index: 0, reason: "twin"))
        #expect(found?.reasonCode == "r3-g17.curriculum")
    }

    // MARK: Stored-form refusals (clarify Q4; T-R03G1703-022)

    /// The decode refusal of `data`, or nil when it decodes.
    static func decodeRefusal(_ data: Data) -> Failure? {
        refusal { () throws(Failure) in
            _ = try Curriculum.decode(data)
        }
    }

    /// The catalog `catalog` with entry `index` replaced by `entry`, encoded with its own (recomputed) digest.
    static func replaced(_ catalog: Curriculum, index: Int, by entry: Entry) -> Data {
        var entries: [Entry] = catalog.entries
        entries[index] = entry
        return Curriculum(id: catalog.id, seed: catalog.seed, entries: entries, rejections: catalog.rejections)
            .encoded()
    }

    /// `entry` with other fields (nil keeps the entry's own).
    static func modified(_ entry: Entry, index: Int? = nil, band: Int? = nil, world: Int? = nil,
                         tier: Int? = nil, slot: Int? = nil, attempt: Int? = nil,
                         authored: Bool? = nil, level: Level? = nil, target: PhotonSetting? = nil,
                         turns: [DialTurn]? = nil, moveCount: Int? = nil, solutionCount: Int? = nil,
                         work: Int? = nil, repairs: Int? = nil, contrast: PhotonContrast?? = nil,
                         idea: PhotonIdea?? = nil, note: String?? = nil) -> Entry {
        Entry(index: index ?? entry.index, band: band ?? entry.band, world: world ?? entry.world,
              tier: tier ?? entry.tier, slot: slot ?? entry.slot, attempt: attempt ?? entry.attempt,
              authored: authored ?? entry.authored,
              level: level ?? entry.level, target: target ?? entry.target, turns: turns ?? entry.turns,
              moveCount: moveCount ?? entry.moveCount, solutionCount: solutionCount ?? entry.solutionCount,
              work: work ?? entry.work, repairs: repairs ?? entry.repairs, contrast: contrast ?? entry.contrast,
              idea: idea ?? entry.idea, note: note ?? entry.note, palette: entry.palette, variety: entry.variety)
    }

    /// `level` rebuilt with another id, pinned list, budget or flag (nil keeps its own).
    static func relevelled(_ level: Level, id: String? = nil, pinned: [Int]? = nil, budget: Int? = nil,
                           flagged: Bool? = nil) throws -> Level {
        try Level(id: id ?? level.id, size: level.size, emitterCells: level.emitterCells,
                  emitterDirections: level.emitterDirections, emitterHues: level.emitterHues,
                  prismCells: level.prismCells, prismShifts: level.prismShifts,
                  prismDirections: level.prismDirections, pinned: pinned ?? level.pinned,
                  fruitCells: level.fruitCells, fruitHues: level.fruitHues, leafCells: level.leafCells,
                  budget: budget ?? level.budget, certifiedImpossible: flagged ?? level.certifiedImpossible)
    }

    /// Entry 0 of `catalog` carrying `level` (id po-001) with the solved witness `witness` (solution count 1; idea,
    /// note, palette and variety of po-001 kept).
    static func firstEntry(_ catalog: Curriculum, level: Level, witness: PhotonWitness) throws -> Entry {
        let first: Entry = try #require(catalog.entries.first)
        return modified(first, level: level, target: witness.target, turns: witness.moves,
                        moveCount: witness.moveCount, solutionCount: 1, work: witness.work,
                        contrast: .some(witness.contrast))
    }

    /// The top-level JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        let parsed: Any = try JSONSerialization.jsonObject(with: data)
        return try #require(parsed as? [String: Any], "not a JSON object")
    }

    /// The canonical text of a parsed JSON value (wrapped in an array, sorted keys), for comparisons.
    static func canonicalText(_ value: Any) throws -> String {
        let data: Data = try JSONSerialization.data(withJSONObject: [value], options: [.sortedKeys])
        return String(decoding: data, as: UTF8.self)
    }

    /// What differs between two stored documents: the document keys other than `entries` (sorted), the indices of
    /// the entries that differ, and the keys that differ inside entry `index` (sorted).
    static func differingKeys(_ original: Data, _ tampered: Data,
                              index: Int) throws -> (document: [String], entries: [Int], fields: [String]) {
        let left: [String: Any] = try object(original)
        let right: [String: Any] = try object(tampered)
        var document: [String] = []
        var keys: Set<String> = Set(left.keys)
        for key in right.keys { keys.insert(key) }
        for key in keys where key != "entries" {
            let a: String = try canonicalText(left[key] ?? NSNull())
            let b: String = try canonicalText(right[key] ?? NSNull())
            if a != b { document.append(key) }
        }
        let leftEntries: [Any] = try #require(left["entries"] as? [Any])
        let rightEntries: [Any] = try #require(right["entries"] as? [Any])
        try #require(leftEntries.count == rightEntries.count, "the entry counts differ")
        var entries: [Int] = []
        for position in 0..<leftEntries.count {
            if try canonicalText(leftEntries[position]) != canonicalText(rightEntries[position]) {
                entries.append(position)
            }
        }
        let leftEntry: [String: Any] = try #require(leftEntries[index] as? [String: Any])
        let rightEntry: [String: Any] = try #require(rightEntries[index] as? [String: Any])
        var fieldKeys: Set<String> = Set(leftEntry.keys)
        for key in rightEntry.keys { fieldKeys.insert(key) }
        var fields: [String] = []
        for key in fieldKeys {
            let a: String = try canonicalText(leftEntry[key] ?? NSNull())
            let b: String = try canonicalText(rightEntry[key] ?? NSNull())
            if a != b { fields.append(key) }
        }
        return (document.sorted(), entries, fields.sorted())
    }

    /// One tampered copy (analyze F8): its label, the entry it changes, the field it changes, the tampered bytes and
    /// the untampered sibling's bytes, built by the same path without the edit.
    struct Tamper {
        let label: String
        let index: Int
        let field: String
        let tampered: Data
        let sibling: Data
        /// Whether the sibling is the stored document itself (an edit of one stored entry); false for the copies
        /// that replace po-001's level and witness, whose sibling carries the same replacement without the edit.
        let fromStored: Bool
    }

    /// The tampered copy `text` with `from` replaced by `to` inside the stored text of entry `index` only (a field
    /// the digest does not cover, so the stored digest stays the recomputed one).
    static func textTampered(_ catalog: Curriculum, index: Int, from: String, to: String) throws -> Data {
        let full: String = String(decoding: catalog.encoded(), as: UTF8.self)
        let single: Curriculum = Curriculum(id: "x", seed: 1, entries: [catalog.entries[index]], rejections: [:])
        let singleText: String = String(decoding: single.encoded(), as: UTF8.self)
        let open: Range<String.Index> = try #require(singleText.range(of: "\"entries\":["))
        let close: Range<String.Index> = try #require(singleText.range(of: "],\"id\":\"x\"", options: .backwards))
        let entryText: String = String(singleText[open.upperBound..<close.lowerBound])
        try #require(entryText.contains(from), "entry \(index) has no \(from)")
        let changed: String = entryText.replacingOccurrences(of: from, with: to)
        try #require(changed != entryText)
        try #require(full.contains(entryText))
        return Data(full.replacingOccurrences(of: entryText, with: changed).utf8)
    }

    /// The number of tampered copies: 14 of T-R03G1703-022 and 8 of T-R03G1703-046.
    static let tamperCount: Int = 22

    /// The stored entry fields that enter the digest line "<fingerprint> <moveCount> <target line>".
    static let digestFields: Set<String> = ["level", "moveCount", "target"]

    /// The per-entry tampered copies of the clarify Q4 checks (each refused `resource`; analyze F8).
    static func tampers(_ catalog: Curriculum) throws -> [Tamper] {
        var result: [Tamper] = []
        let stored: Data = catalog.encoded()
        let first: Entry = try #require(catalog.entries.first)

        // Check 1: a level id other than po-NNN (po-001 relabelled po-002; the sibling keeps po-001).
        let wrongID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(1)))
        let rightID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(0)))
        result.append(Tamper(label: "level id", index: 0, field: "level",
                             tampered: replaced(catalog, index: 0, by: wrongID),
                             sibling: replaced(catalog, index: 0, by: rightID),
                             fromStored: true))
        // Check 2: an unknown idea.
        let idea: String = "\"idea\":\"" + (first.idea?.rawValue ?? "") + "\""
        result.append(Tamper(label: "unknown idea", index: 0, field: "idea",
                             tampered: try textTampered(catalog, index: 0, from: idea, to: "\"idea\":\"glow\""),
                             sibling: stored,
                             fromStored: true))
        // Check 3: a direction 2 row; a row naming a pinned prism (po-021, authored 3: prisms 1, 2, 3 pinned).
        let turn: DialTurn = try #require(first.turns.first)
        let prism: String = try #require(Field.prismID(first.level, control: turn.control))
        let row: String = "\"turns\":[[\"\(prism)\",\(turn.direction)]"
        result.append(Tamper(label: "direction 2", index: 0, field: "turns",
                             tampered: try textTampered(catalog, index: 0, from: row,
                                                        to: "\"turns\":[[\"\(prism)\",2]"),
                             sibling: stored,
                             fromStored: true))
        let tint: Entry = catalog.entries[Self.bandStart(1)]
        let pinnedPrism: Int = try #require(tint.level.pinned.first, "\(tint.level.id) pins nothing")
        var pinnedTurns: [DialTurn] = tint.turns
        try #require(!pinnedTurns.isEmpty)
        pinnedTurns[0] = try #require(DialTurn(control: pinnedPrism, direction: 1))
        result.append(Tamper(label: "turn row on a pinned prism", index: tint.index, field: "turns",
                             tampered: replaced(catalog, index: tint.index, by: modified(tint, turns: pinnedTurns)),
                             sibling: replaced(catalog, index: tint.index, by: modified(tint, turns: tint.turns)),
                             fromStored: true))
        // Check 6: a contrast row on a pinned prism (po-021).
        let tintContrast: PhotonContrast = try #require(tint.contrast)
        let pinnedMove: DialTurn = try #require(DialTurn(control: pinnedPrism, direction: 1))
        let pinnedContrast: PhotonContrast = PhotonContrast(move: pinnedMove, reason: tintContrast.reason)
        result.append(Tamper(label: "contrast row on a pinned prism", index: tint.index, field: "contrast",
                             tampered: replaced(catalog, index: tint.index,
                                                by: modified(tint, contrast: .some(pinnedContrast))),
                             sibling: replaced(catalog, index: tint.index,
                                               by: modified(tint, contrast: .some(tintContrast))),
                             fromStored: true))
        // Check 4 (T-R03G1703-046): a move count other than the row count (po-001: 1 row, stored 2), and a target
        // that is not a board (po-001 with a second direction for its one prism). Both fields enter the digest line,
        // so each copy carries its own recomputed digest.
        result.append(Tamper(label: "move count not the row count", index: 0, field: "moveCount",
                             tampered: replaced(catalog, index: 0, by: modified(first, moveCount: first.moveCount + 1)),
                             sibling: replaced(catalog, index: 0, by: modified(first, moveCount: first.moveCount)),
                             fromStored: true))
        var offBoard: [Int] = first.target.directions
        offBoard.append(0)
        try #require(offBoard.count != first.level.prismCells.count)
        result.append(Tamper(label: "target not a board", index: 0, field: "target",
                             tampered: replaced(catalog, index: 0,
                                                by: modified(first, target: PhotonSetting(directions: offBoard))),
                             sibling: replaced(catalog, index: 0, by: modified(first, target: first.target)),
                             fromStored: true))
        // Check 6 (T-R03G1703-046): a contrast reason that is a judgement, but not the one the field gives (po-062,
        // authored 8: p1 +1 bruises, "unripe:0:1:", stored as the plain unripe "unripe:0::0").
        let eight: Entry = catalog.entries[Self.bandStart(3) + 1]
        let eightContrast: PhotonContrast = try #require(eight.contrast)
        let eightReason: String = eightContrast.reason.canonicalText
        try #require(eightReason == "unripe:0:1:", "po-062's contrast is \(eightReason)")
        result.append(Tamper(label: "contrast reason not the judgement", index: eight.index, field: "contrast",
                             tampered: try textTampered(catalog, index: eight.index,
                                                        from: "\"reason\":\"\(eightReason)\"",
                                                        to: "\"reason\":\"unripe:0::0\""),
                             sibling: stored,
                             fromStored: true))
        // Check 7 (T-R03G1703-046): a slot outside 0 ..< 20, a negative attempt and a negative repair count (po-003,
        // a generated entry).
        let generated: Entry = catalog.entries[2]
        let generatedSibling: Data = replaced(catalog, index: 2, by: modified(generated))
        result.append(Tamper(label: "slot 20", index: 2, field: "slot",
                             tampered: replaced(catalog, index: 2,
                                                by: modified(generated, slot: Manifest.perBand)),
                             sibling: generatedSibling,
                             fromStored: true))
        result.append(Tamper(label: "negative attempt", index: 2, field: "attempt",
                             tampered: replaced(catalog, index: 2, by: modified(generated, attempt: -1)),
                             sibling: generatedSibling,
                             fromStored: true))
        result.append(Tamper(label: "negative repairs", index: 2, field: "repairs",
                             tampered: replaced(catalog, index: 2, by: modified(generated, repairs: -1)),
                             sibling: generatedSibling,
                             fromStored: true))
        // Check 5: a turnable prism off every beam: r03-g17-cx-spare as po-001 with prism 0 turnable (pinned [2]);
        // the sibling pins it too (pinned [0, 2]), which leaves one solving setting [3, 3, 2] (cx.json
        // "cx1.solutions"). Both carry the sibling's witness.
        let spare: Level = try X.cxSpare()
        let spareKept: Level = try relevelled(spare, id: Self.levelID(0), pinned: [0, 2])
        let spareOff: Level = try relevelled(spare, id: Self.levelID(0), pinned: [2])
        let spareWitness: PhotonWitness = try #require(try solved(spareKept), "cx-spare with prism 0 pinned")
        try #require(spareWitness.solutionCount == 1 && spareWitness.target.directions == [3, 3, 2])
        result.append(Tamper(label: "turnable prism off every beam", index: 0, field: "level",
                             tampered: replaced(catalog, index: 0, by: try firstEntry(catalog, level: spareOff,
                                                                                      witness: spareWitness)),
                             sibling: replaced(catalog, index: 0, by: try firstEntry(catalog, level: spareKept,
                                                                                     witness: spareWitness)),
                             fromStored: false))
        // Check 7: a solution count of 2.
        result.append(Tamper(label: "solution count 2", index: 0, field: "solutionCount",
                             tampered: replaced(catalog, index: 0, by: modified(first, solutionCount: 2)),
                             sibling: replaced(catalog, index: 0, by: modified(first, solutionCount: 1)),
                             fromStored: true))
        // Check 8: r03-g17-cx-tight (budget 2 below its 3 turns) and r03-g17-cx-flag (its commit ends `impossible`)
        // as po-001; the siblings are cx-tight at budget 3 and cx-flag without the flag.
        let tight: Level = try X.cxTight()
        try #require(tight.budget == 2)
        let tightTwo: Level = try relevelled(tight, id: Self.levelID(0))
        let tightThree: Level = try relevelled(tight, id: Self.levelID(0), budget: 3)
        let tightWitness: PhotonWitness = try #require(try solved(tightThree), "cx-tight at budget 3")
        try #require(tightWitness.moveCount == 3)
        result.append(Tamper(label: "cx-tight at budget 2", index: 0, field: "level",
                             tampered: replaced(catalog, index: 0, by: try firstEntry(catalog, level: tightTwo,
                                                                                      witness: tightWitness)),
                             sibling: replaced(catalog, index: 0, by: try firstEntry(catalog, level: tightThree,
                                                                                     witness: tightWitness)),
                             fromStored: false))
        let flag: Level = try X.cxFlag()
        try #require(flag.certifiedImpossible)
        let flagged: Level = try relevelled(flag, id: Self.levelID(0))
        let unflagged: Level = try relevelled(flag, id: Self.levelID(0), flagged: false)
        let flagWitness: PhotonWitness = try #require(try solved(unflagged), "cx-flag without the flag")
        result.append(Tamper(label: "flagged level", index: 0, field: "level",
                             tampered: replaced(catalog, index: 0, by: try firstEntry(catalog, level: flagged,
                                                                                      witness: flagWitness)),
                             sibling: replaced(catalog, index: 0, by: try firstEntry(catalog, level: unflagged,
                                                                                     witness: flagWitness)),
                             fromStored: false))
        // Check 9: a world other than index / 10 + 1.
        result.append(Tamper(label: "world", index: 0, field: "world",
                             tampered: replaced(catalog, index: 0, by: modified(first, world: first.world + 1)),
                             sibling: replaced(catalog, index: 0, by: modified(first, world: first.world)),
                             fromStored: true))
        // Check 9 (T-R03G1703-046): a tier other than the world.
        result.append(Tamper(label: "tier", index: 0, field: "tier",
                             tampered: replaced(catalog, index: 0, by: modified(first, tier: first.world + 1)),
                             sibling: replaced(catalog, index: 0, by: modified(first, tier: first.tier)),
                             fromStored: true))
        // Catalog checks: an index other than the position, a band other than index / 20, an `authored` flag out of
        // place and a note on a generated entry (po-003).
        let third: Entry = catalog.entries[2]
        let thirdSibling: Data = replaced(catalog, index: 2, by: modified(third))
        result.append(Tamper(label: "index", index: 2, field: "index",
                             tampered: replaced(catalog, index: 2, by: modified(third, index: 3)),
                             sibling: thirdSibling,
                             fromStored: true))
        result.append(Tamper(label: "band", index: 2, field: "band",
                             tampered: replaced(catalog, index: 2, by: modified(third, band: 1)),
                             sibling: thirdSibling,
                             fromStored: true))
        result.append(Tamper(label: "authored flag", index: 2, field: "authored",
                             tampered: replaced(catalog, index: 2, by: modified(third, authored: true)),
                             sibling: thirdSibling,
                             fromStored: true))
        let note: String? = "A note."
        result.append(Tamper(label: "note on a generated entry", index: 2, field: "note",
                             tampered: replaced(catalog, index: 2, by: modified(third, note: .some(note))),
                             sibling: thirdSibling,
                             fromStored: true))
        // T-R03G1703-046: an idea on a generated entry (po-003).
        let generatedIdea: PhotonIdea? = .aim
        result.append(Tamper(label: "idea on a generated entry", index: 2, field: "idea",
                             tampered: replaced(catalog, index: 2, by: modified(third, idea: .some(generatedIdea))),
                             sibling: thirdSibling,
                             fromStored: true))
        return result
    }

    /// The document refusals on the full stored catalog: schema 2, a changed digest, noncanonical seeds, unreadable
    /// bytes, the bootstrap `{}`, 99 entries and two entries out of position.
    @Test func documentRefusalsCarryTheReasonCode() throws {
        let catalog: Curriculum = try Self.catalog()
        let text: String = String(decoding: catalog.encoded(), as: UTF8.self)
        #expect(Self.decodeRefusal(Data(text.utf8)) == nil)
        var inputs: [(String, Data, Failure)] = []
        let schemaTwo: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        inputs.append(("schema 2", Data(schemaTwo.utf8), .schema(2)))
        let zeros: String = String(repeating: "0", count: 64)
        inputs.append(("digest", Data(text.replacingOccurrences(of: catalog.digest, with: zeros).utf8), .digest))
        let seed: String = "\"000035b065212463\""
        try #require(text.contains(seed))
        inputs.append(("short seed", Data(text.replacingOccurrences(of: seed, with: "\"35b065212463\"").utf8),
                       .resource))
        inputs.append(("upper seed", Data(text.replacingOccurrences(of: seed, with: "\"000035B065212463\"").utf8),
                       .resource))
        inputs.append(("unreadable", Data("{\"schema\":1,\"entries\":[".utf8), .resource))
        inputs.append(("bootstrap", Data("{}\n".utf8), .resource))
        // 99 entries (an internally consistent document with its own digest).
        let short: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed,
                                           entries: Array(catalog.entries.dropLast()), rejections: catalog.rejections)
        inputs.append(("99 entries", short.encoded(), .resource))
        // Entries 2 and 3 swapped (each keeps its own index; the digest is recomputed in the new order).
        var swappedEntries: [Entry] = catalog.entries
        swappedEntries.swapAt(2, 3)
        let outOfPlace: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: swappedEntries,
                                                rejections: catalog.rejections)
        inputs.append(("out of position", outOfPlace.encoded(), .resource))
        for (label, data, expected) in inputs {
            let found: Failure? = Self.decodeRefusal(data)
            #expect(found == expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == "r3-g17.curriculum", "\(label)")
        }
    }

    /// Every per-entry and catalog check of clarify Q4 refuses its tampered copy as `resource` (the five Photon
    /// Orchard additions included); each copy differs from its untampered sibling, rebuilt by the same path without
    /// the edit, only in the intended field of the intended entry and in the recomputed digest; the sibling decodes
    /// and, for an edit of a stored entry, is the stored document itself (analyze F8; SC-R03G1703-007).
    @Test func tamperedEntriesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = catalog.encoded()
        let tampers: [Tamper] = try Self.tampers(catalog)
        #expect(tampers.count == Self.tamperCount)
        var labels: Set<String> = []
        for tamper in tampers { #expect(labels.insert(tamper.label).inserted, "\(tamper.label) twice") }
        for tamper in tampers {
            let label: String = tamper.label
            #expect(tamper.tampered != stored, "\(label): no change")
            if tamper.fromStored {
                #expect(tamper.sibling == stored, "\(label): the sibling is not the stored document")
            }
            let diff: (document: [String], entries: [Int], fields: [String]) = try Self.differingKeys(
                tamper.sibling, tamper.tampered, index: tamper.index)
            #expect(diff.entries == [tamper.index], "\(label): entries \(diff.entries) differ")
            #expect(diff.fields == [tamper.field], "\(label): fields \(diff.fields) differ")
            for key in diff.document { #expect(key == "digest", "\(label): document key \(key) differs") }
            // A changed level, move count or target changes the digest line, so the copy carries its own recomputed
            // digest; every other field lies outside the digest, which stays the sibling's.
            let copied: [String: Any] = try Self.object(tamper.tampered)
            let siblingObject: [String: Any] = try Self.object(tamper.sibling)
            let copiedDigest: String? = copied["digest"] as? String
            let siblingDigest: String? = siblingObject["digest"] as? String
            #expect(copiedDigest != nil && siblingDigest != nil, "\(label)")
            #expect((copiedDigest != siblingDigest) == Self.digestFields.contains(tamper.field), "\(label): digest")
            let found: Failure? = Self.decodeRefusal(tamper.tampered)
            #expect(found == .resource, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == "r3-g17.curriculum", "\(label)")
            let sibling: Failure? = Self.decodeRefusal(tamper.sibling)
            #expect(sibling == nil, "\(label): the untampered sibling is refused \(String(describing: sibling))")
        }
    }

    /// The stored-text helpers on the stored po-021 (authored 3: prism 0 turnable, prisms 1, 2, 3 pinned): rows parse
    /// only as a turnable prism's canonical id with direction ±1; a contrast reason must be the failing judgement the
    /// level gives.
    @Test func storedTextRoundTrips() throws {
        let entry: Entry = try Self.storedEntry(Self.bandStart(1))
        let level: Level = entry.level
        #expect(level.pinned == [1, 2, 3])
        #expect(Curriculum.turn(id: "p0", direction: 1, level: level) == DialTurn(control: 0, direction: 1))
        #expect(Curriculum.turn(id: "p0", direction: -1, level: level) == DialTurn(control: 0, direction: -1))
        var refused: [(String, Int)] = []
        refused.append(("p1", 1))
        refused.append(("p2", -1))
        refused.append(("p3", 1))
        refused.append(("p4", 1))
        refused.append(("p00", 1))
        refused.append(("P0", 1))
        refused.append(("p", 1))
        refused.append(("p-0", 1))
        refused.append(("", 1))
        refused.append(("p0 ", 1))
        refused.append(("g0", 1))
        refused.append(("p0", 0))
        refused.append(("p0", 2))
        refused.append(("p0", -2))
        for (id, direction) in refused {
            #expect(Curriculum.turn(id: id, direction: direction, level: level) == nil, "\(id) \(direction)")
        }
        // Rows round trip through the stored form.
        let down: DialTurn = try #require(DialTurn(control: 0, direction: -1))
        let row: Curriculum.StoredTurn = Curriculum.StoredTurn(down, level: level)
        let bytes: Data = try CanonicalJSON.data(row)
        #expect(String(decoding: bytes, as: UTF8.self) == "[\"p0\",-1]\n")
        let back: Curriculum.StoredTurn = try JSONDecoder().decode(Curriculum.StoredTurn.self, from: bytes)
        #expect(back.value(level: level) == down)

        let target: PhotonSetting = entry.target
        #expect(Field.physicalJudge(level, target) == .solved)
        let turn: DialTurn = try #require(DialTurn(control: 0, direction: 1))
        let moved: PhotonSetting = try #require(Field.turned(level, target, turn))
        let judgement: PhotonJudgement = Field.physicalJudge(level, moved)
        #expect(judgement != .solved)
        let text: String = judgement.canonicalText
        #expect(text == "unripe:0::0")
        let found: PhotonContrast? = Curriculum.contrast(turn: turn, reason: text, target: target, level: level)
        #expect(found == PhotonContrast(move: turn, reason: judgement))
        var reasons: [String] = ["", "solved", "impossible", "unripe", "unripe:9::", text + " ", " " + text]
        reasons.append(text.uppercased())
        for reason in reasons {
            #expect(Curriculum.contrast(turn: turn, reason: reason, target: target, level: level) == nil, "\(reason)")
        }
        // Turns the field refuses at the target: a pinned prism and a prism the level lacks.
        var refusedTurns: [DialTurn] = []
        refusedTurns.append(try #require(DialTurn(control: 1, direction: 1)))
        refusedTurns.append(try #require(DialTurn(control: 4, direction: -1)))
        for refusedTurn in refusedTurns {
            #expect(Curriculum.contrast(turn: refusedTurn, reason: text, target: target, level: level) == nil,
                    "\(refusedTurn)")
        }
        // One turnable prism, moved from +y to −y.
        #expect(Curriculum.changedEntries(level, target: target) == 1)
        #expect(Curriculum.turnablePrismsOnBeams(level, target: target))
    }
}
