// WavefrontWeaverCurriculumTests — feature R03-G18-03 T-R03G1803-006, 009, 013, 014, 018 (agent B) (FR-R03G1803-001
// … 012; SC-R03G1803-001 … 007; spec Q1 … Q9 and the clarify session; research D10 … D16; contracts/curriculum.md).
// The catalog under test is the bundled resource (`WavefrontWeaverCurriculum.load()`, decoded once per process): 100
// entries, 20 per band in band order, ids ww-001 … ww-100, world index / 10 + 1 and tier = world; every witness
// verifies with `WavefrontWeaverReplay.verify` and its actions (the moves, then the `.commit(tick:)` that
// `actions(for:in:)` appends) played through `WavefrontWeaverPlay.apply(_:)` end `solved` at the target with moveCount
// = moves.count ≤ budget = moveCount + slack ≤ 60; palettes and variety equal the compiler's `LevelVarietyPlanner`
// plan. Tests that read the resource fail while it is the bootstrap `{}`; the host-bootstrap run skips this suite.
//
// Recompilation: every band is compiled once per process (a shared static per band, `Compiler.compileBand`,
// printing `PROBE curriculum-compile-seconds <s> band <b>`; no time assertion), one parameterized case per band, each
// encoding byte for byte equal to the stored band; slot 2 of every band also runs `Compiler.compileSlot` with the seen
// set the filler holds there (`Compiler.seenKeys(of:)` of the band's 2 authored entries) and equals the stored entry
// after `Compiler.placed`.
//
// Uniqueness (one case per band): the solver re-finds the stored witness (one weaving placement, the stored target,
// moves, work and contrast) with a certificate `WavefrontWeaverReplay.verifyCertificate` re-checks to 1; the plain
// count (`WeaveSolverFixtures.plainCount`, the independent plain judgement over every legal placement) is 1; the
// plain breadth-first walk (`plainNearest`) reaches a woven state first at depth moveCount; `PuzzleValidator.certify`
// (uniqueness `.goal`, `FairnessBudget(minLength: 1, maxLength: moveCount, maxBranching: 32, nodeBudget:
// FairnessBudget.maxNodes)`) is valid with one solved state and shortest = moveCount; the hidden placement weaves,
// has no legal pair swap and no twin (`Compiler.twin`, agent A's `relabelTwinAny`); `Compiler.nodes` equals the
// field's readout nodes; the contrast is `Compiler.firstMove` of the recipe and the target's first listed move; every
// source turns exactly its ring distance and steps at least its taxicab distance, `detour` exactly when some source
// steps more. 100 distinct "ww-key" fingerprints, level fingerprints and geometry keys. Authored 8 and its mirrored,
// axis-swapped, layer-flipped, relisted and all-four copies (lead-scripts/g1803 `cx.py`) share one geometry key, have
// six "ww-key" fingerprints, 1 solution and 5 moves each; each is refused `untaught` in band index 1 (the idea gate
// runs before the duplicate check) and `duplicate` in band index 3 with a seen set holding authored 8's keys.
//
// Teaching: the first 2 entries of each band are the authored recipes in order with idea and note, moves 1, 2, 3, 4,
// 3, 3, 5, 5, 7, 8, budgets 5, 6, 7, 8, 6, 6, 8, 8, 9, 10, the spec's witnesses, contrasts, work and certificate
// sizes, 0 repairs, slot = position and attempt 0; no level uses an idea before its band; generated move counts never
// decrease within a band and the medians of the 18 generated levels rise strictly.
//
// Resource: its digest equals the pinned 83abe769… (pinned once the writing run and two host runs agreed; the test
// prints `PROBE curriculum-digest <value>`, would skip the comparison only for a "RECORD" pin, and never uses
// `WeaverFixtures.checkPin`); the 10 authored digest lines equal the model's (they hold no draw; ww-001 begins
// 92ba12905b07cc131bc4 and ends " 1 0,0,0p10"; ww-082, authored 10, ends " 8 1,1,1p10;3,3,0p0;0,3,0p2", asserted
// twice); model values of generated levels (ww-003's line, the slot-2 attempts, the model digest) are printed as
// `PROBE curriculum-model …`, not asserted; the file is the canonical encoding of what it decodes to; band index 0
// compiles to equal bytes twice; the seed + 1 changes a generated band-0 level and none of its authored ones; seeds 0
// and UInt64.max compile band index 0. Refusals carry
// "r3-g18.curriculum": manifest, shape and recipe refusals in the check order, the small manifest with the exhausted
// shape fails `compile` with `.exhausted` and no partial catalog, the cx-pair recipe as an authored level is refused
// `twin`, and every stored-form refusal (W1 … W6 and every per-entry and catalog check) has its own tampered copy that
// differs from an untampered sibling, rebuilt by the same path, only in the intended field of the intended entry (and
// the recomputed digest); the sibling decodes. Explicit types, plain loops (no nested literals), typed throws through
// `Result`; no `catch let … as`; no wall-clock assertion.
//
// Compiler internals used (each in the contract's internal list with its installed signature): `Compiler.recipe(of:)`,
// `Compiler.seenKeys(of:)` (`[String]`), `Compiler.checkAuthored(_:index:band:seen:)` (inout `Set<String>`,
// `@discardableResult`), `Compiler.placed(_:manifest:index:)`, `Compiler.varieties(_:)`,
// `Compiler.nodes(_:wavelength:state:)` and `Compiler.firstMove(_:)`; the authored idea gate reason "untaught" and the
// duplicate reason "duplicate"; agent A's `WeaveCompilerFixtures.smallManifest()`, `.exhaustedShape`, `.cxPairRecipe`
// and `.relabelTwinAny(_:)`, each used in one helper below so a rename is one line. Numbers marked `// MODEL:` come
// from lead-scripts/g1803 (`authored.json`, `cx.json`, `catalog.json`).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

@Suite struct WavefrontWeaverCurriculumTests {
    typealias Curriculum = WavefrontWeaverCurriculum
    typealias Manifest = WeaveCurriculumManifest
    typealias Compiler = WavefrontWeaverCompiler
    typealias Level = WavefrontWeaverLevel
    typealias Entry = WeaveCurriculumEntry
    typealias Recipe = WeaveRecipe
    typealias Shape = WeaveBandShape
    typealias Puzzle = WavefrontWeaverPuzzle
    typealias Replay = WavefrontWeaverReplay
    typealias Field = WavefrontWeaverField
    typealias Play = WavefrontWeaverPlay
    typealias Failure = WeaveCurriculumError
    typealias X = WeaveSolverFixtures
    typealias F = WeaverFixtures

    /// The pinned catalog digest (spec Q9): the `resource-write` value, equal to the model's, after two agreeing runs.
    static let pinnedDigest: String =
        "83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842"
    /// The reason code of every curriculum refusal.
    static let reasonCode: String = "r3-g18.curriculum"
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [WeaveIdea] = [
        .tune, .slide, .rock, .detour, .shadow, .duet, .depth, .beacon, .trio, .stride,
    ]
    /// The authored levels' fewest moves (spec "Authored recipes").
    static let authoredMoves: [Int] = [1, 2, 3, 4, 3, 3, 5, 5, 7, 8]
    /// The authored levels' budgets (spec "Authored recipes").
    static let authoredBudgets: [Int] = [5, 6, 7, 8, 6, 6, 8, 8, 9, 10]
    /// The authored levels' slack (budget − moves).
    static let authoredSlack: [Int] = [4, 4, 4, 4, 3, 3, 3, 3, 2, 2]
    /// The authored levels' solver work (searchWork + states; spec "Authored recipes").
    static let authoredWork: [Int] = [16, 19, 20, 21, 24, 45, 45, 57, 743, 433]
    /// The authored levels' certificate entries (spec "Authored recipes").
    static let authoredCertificates: [Int] = [12, 12, 12, 12, 16, 23, 24, 32, 65, 59]
    /// The contrast of each authored level as "<move> <judgement>" (spec "Authored recipes").
    static let authoredContrasts: [String] = [
        "s0 +1 unwoven:0,1:", "s0 x unwoven:0,1,2:", "s0 x unwoven:0,1:", "s0 x unwoven:0,1:", "s0 y unwoven:0:",
        "s0 Y unwoven:0:", "s0 x unwoven:0,1,2:", "s1 x unwoven:0,1,2,3:", "s0 +1 unwoven:0,1:",
        "s0 +1 unwoven:0,1:",
    ]
    /// The 10 teaching notes verbatim (spec "Authored recipes").
    static let authoredNotes: [String] = [
        "Turn the dial until the waves meet in phase on the marked cell.",
        "Slide the source: its distance sets when its crest arrives.",
        "Rocks block a source's path; waves pass over them.",
        "When a rock stands in line, walk around it.",
        "A forbidden cell must stay dark: no bright node may land there.",
        "Two sources: the contour lights only where both crests arrive.",
        "The lattice has layers: waves travel up and down too.",
        "A beacon never moves or turns; tune the others to it.",
        "Three sources, one contour.",
        "Shorter waves: bright rings repeat every few cells.",
    ]
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [WeaveIdea: Int] = [
        .tune: 0, .slide: 0, .rock: 1, .detour: 1, .shadow: 2, .duet: 2, .depth: 3, .beacon: 3, .trio: 4, .stride: 4,
    ]
    /// The standard seed: the archive's first-row seed `48bc147bed29` (spec Q6).
    static let standardSeed: UInt64 = 0x0000_48bc_147b_ed29
    /// The generated slot recompiled through `compileSlot` in each band.
    static let checkedSlot: Int = 2
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The authored move range: 1 … 12.
    static let authoredMoveRange: ClosedRange<Int> = 1...12
    /// The most repair rounds a stored entry may carry (W5).
    static let maxRepairs: Int = 8
    /// The phase ring: 12.
    static let ring: Int = 12

    // MARK: Agent A's fixtures (one line each)

    /// The research small manifest (agent A's `WeaveCompilerFixtures`).
    static func smallManifest() throws -> Manifest {
        try WeaveCompilerFixtures.smallManifest()
    }

    /// The exhausted shape (agent A's `WeaveCompilerFixtures`).
    static func exhaustedShape() -> Shape {
        WeaveCompilerFixtures.exhaustedShape
    }

    /// Counterexample 1 (r03-g18-cx-pair) as a recipe (agent A's `WeaveCompilerFixtures`).
    static func cxPairRecipe() throws -> Recipe {
        WeaveCompilerFixtures.cxPairRecipe
    }

    /// Agent A's independent relabelled-twin search: nil when no relabelling of `recipe`'s sources weaves.
    static func relabelTwin(_ recipe: Recipe) -> [Int]? {
        WeaveCompilerFixtures.relabelTwinAny(recipe)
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

    /// The id of catalog index `index`: "ww-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "ww", index: index)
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

    /// The "ww-key" level of `recipe` at budget 60 (the compiler's duplicate level).
    static func keyLevel(_ recipe: Recipe) throws -> Level {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: budgetCap)
    }

    /// The fingerprint of the "ww-key" level of `recipe` at budget 60.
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

    /// The cell [x, y, z] of `point`.
    static func triple(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    /// The weave state of `cells` and `phases`.
    static func state(_ cells: [[Int]], _ phases: [Int]) -> WeaveState {
        F.state(cells, phases)
    }

    /// The names of the fields in which a freshly compiled slot entry differs from the stored one. Index-dependent
    /// fields (index, id, world, tier, palette, variety) are not compared.
    static func differences(_ fresh: Entry, _ stored: Entry) throws -> [String] {
        var names: [String] = []
        let freshRecipe: Recipe = Compiler.recipe(of: fresh)
        let storedRecipe: Recipe = Compiler.recipe(of: stored)
        if freshRecipe != storedRecipe { names.append("recipe") }
        if try keyFingerprint(freshRecipe) != keyFingerprint(storedRecipe) { names.append("fingerprint") }
        if fresh.level.budget != stored.level.budget { names.append("budget") }
        if fresh.target != stored.target { names.append("target") }
        if fresh.moves != stored.moves { names.append("moves") }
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
    static func solved(_ level: Level) throws -> WeaveWitness? {
        let result: WeaveSolverResult = try WavefrontWeaverSolver.solve(level, start: nil,
                                                                        budget: Compiler.workBudget)
        switch result {
        case .solved(let found):
            return found
        case .trivial, .stranded, .unsolvable, .undecided:
            Issue.record("\(level.id) does not solve from its start: \(X.kind(result))")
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
    static func refusal(shapes: [Shape], authored: [Recipe], id: String = "wavefront-weaver") -> Failure? {
        refusal { () throws(Failure) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// The refusal of the compiler's authored check of `recipe` as recipe `index` in `band` with `seen`, or nil.
    static func authoredRefusal(_ recipe: Recipe, index: Int, band: Int, seen: Set<String>) -> Failure? {
        var held: Set<String> = seen
        return refusal { () throws(Failure) in
            _ = try Compiler.checkAuthored(recipe, index: index, band: band, seen: &held)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: Shape, name: String? = nil, sizes: [[Int]]? = nil, wavelengths: [Int]? = nil,
                         patterns: [[WeaveRole]]? = nil, rocks: ClosedRange<Int>? = nil,
                         targets: ClosedRange<Int>? = nil, forbidden: ClosedRange<Int>? = nil,
                         mostTargets: Int? = nil, mostForbidden: Int? = nil, walk: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil) -> Shape {
        Shape(name: name ?? shape.name, sizes: sizes ?? shape.sizes, wavelengths: wavelengths ?? shape.wavelengths,
              patterns: patterns ?? shape.patterns, rocks: rocks ?? shape.rocks, targets: targets ?? shape.targets,
              forbidden: forbidden ?? shape.forbidden, mostTargets: mostTargets ?? shape.mostTargets,
              mostForbidden: mostForbidden ?? shape.mostForbidden, walk: walk ?? shape.walk,
              moves: moves ?? shape.moves, slack: slack ?? shape.slack, ideas: shape.ideas,
              attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: Recipe, size: [Int]? = nil, anchored: [Int]? = nil, locked: [Int]? = nil,
                        rockCells: [[Int]]? = nil, targetCells: [[Int]]? = nil, forbiddenCells: [[Int]]? = nil,
                        target: WeaveState? = nil, start: WeaveState? = nil, slack: Int? = nil,
                        idea: WeaveIdea?? = nil, note: String?? = nil) -> Recipe {
        Recipe(size: size ?? recipe.size, wavelength: recipe.wavelength, anchored: anchored ?? recipe.anchored,
               locked: locked ?? recipe.locked, rockCells: rockCells ?? recipe.rockCells,
               targetCells: targetCells ?? recipe.targetCells, forbiddenCells: forbiddenCells ?? recipe.forbiddenCells,
               target: target ?? recipe.target, start: start ?? recipe.start, slack: slack ?? recipe.slack,
               idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// The witness move counts of `entry` per source: (turn rows, step rows).
    static func perSource(_ entry: Entry) -> [(turns: Int, steps: Int)] {
        var counts: [(turns: Int, steps: Int)] = []
        for _ in 0..<entry.level.sourceCells.count { counts.append((0, 0)) }
        for move in entry.moves {
            switch move {
            case .move(let source, _):
                if source >= 0 && source < counts.count { counts[source].steps += 1 }
            case .turn(let turn):
                if turn.control >= 0 && turn.control < counts.count { counts[turn.control].turns += 1 }
            }
        }
        return counts
    }

    // MARK: Standard manifest (T-R03G1803-006)

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "wavefront-weaver")
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.standardSeed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "000048bc147bed29")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "WavefrontWeaverCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(Manifest.keyID == "ww-key")
        #expect(Manifest.keyBudget == 60)
        #expect(Manifest.moveBounds == 1...12)
        #expect(Manifest.slackBounds == 0...10)
        #expect(Failure.resource.reasonCode == Self.reasonCode)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        #expect(WeaveRole.glider.rawValue == "g" && WeaveRole.dial.rawValue == "d")
        #expect(WeaveRole.free.rawValue == "f" && WeaveRole.beacon.rawValue == "b")
        #expect(WeaveRole.dial.isAnchored && WeaveRole.beacon.isAnchored)
        #expect(!WeaveRole.glider.isAnchored && !WeaveRole.free.isAnchored)
        #expect(WeaveRole.glider.isLocked && WeaveRole.beacon.isLocked)
        #expect(!WeaveRole.dial.isLocked && !WeaveRole.free.isLocked)
        // The spec's band table.
        let names: [String] = ["first-ripple", "stepping-stones", "two-voices", "deep-water", "full-chorus"]
        var sizes: [[[Int]]] = []
        sizes.append([[3, 3, 1], [4, 3, 1], [4, 4, 1]])
        sizes.append([[4, 3, 1], [4, 4, 1]])
        sizes.append([[4, 3, 1], [4, 4, 1]])
        sizes.append([[3, 3, 2], [4, 3, 2], [4, 4, 2], [3, 3, 3]])
        sizes.append([[4, 4, 2], [4, 3, 3], [4, 4, 3]])
        let wavelengths: [[Int]] = [[12], [12], [12], [12], [4, 6, 12]]
        var patterns: [[String]] = []
        patterns.append(["d", "g", "f"])
        patterns.append(["g", "f"])
        patterns.append(["gd", "dg", "gg", "g"])
        patterns.append(["gd", "dg", "gb", "bg", "gg", "g"])
        patterns.append(["gdb", "dgb", "gbd", "gdd", "dgd", "ggb"])
        let rocks: [ClosedRange<Int>] = [0...0, 1...3, 0...2, 0...2, 0...3]
        let targets: [ClosedRange<Int>] = [1...2, 1...3, 1...3, 1...3, 2...4]
        let forbidden: [ClosedRange<Int>] = [0...0, 0...0, 0...1, 0...2, 0...2]
        let mostTargets: [Int] = [4, 6, 6, 7, 8]
        let mostForbidden: [Int] = [0, 0, 4, 5, 6]
        let walk: [ClosedRange<Int>] = [1...3, 2...5, 3...6, 5...9, 7...12]
        let moves: [ClosedRange<Int>] = [1...2, 2...4, 3...5, 5...7, 7...10]
        let slack: [Int] = [4, 4, 3, 3, 2]
        for band in 0..<standard.shapes.count {
            let shape: Shape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.sizes == sizes[band], "band \(band)")
            #expect(shape.wavelengths == wavelengths[band], "band \(band)")
            var letters: [String] = []
            for pattern in shape.patterns {
                var text: String = ""
                for role in pattern { text += role.rawValue }
                letters.append(text)
            }
            #expect(letters == patterns[band], "band \(band)")
            #expect(shape.rocks == rocks[band], "band \(band)")
            #expect(shape.targets == targets[band], "band \(band)")
            #expect(shape.forbidden == forbidden[band], "band \(band)")
            #expect(shape.mostTargets == mostTargets[band], "band \(band)")
            #expect(shape.mostForbidden == mostForbidden[band], "band \(band)")
            #expect(shape.walk == walk[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "band \(band)")
            var expected: Set<WeaveIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
            #expect(Manifest.standardIdeas[band] == expected, "band \(band)")
        }
        var ideas: [WeaveIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [WeaveIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: Recipe = standard.authored[index]
            #expect(recipe.note == Self.authoredNotes[index], "authored \(index)")
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.anchored == recipe.anchored.sorted(), "authored \(index)")
            #expect(recipe.locked == recipe.locked.sorted(), "authored \(index)")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect(recipe.target.positions.count == recipe.target.phases.count, "authored \(index)")
            #expect(recipe.start.positions.count == recipe.target.positions.count, "authored \(index)")
            #expect(recipe.start.phases.count == recipe.target.phases.count, "authored \(index)")
            #expect(recipe.slack == Self.authoredSlack[index], "authored \(index)")
            #expect(recipe.slack == Self.authoredBudgets[index] - Self.authoredMoves[index], "authored \(index)")
            for source in recipe.anchored {
                #expect(recipe.start.positions[source] == recipe.target.positions[source],
                        "authored \(index) source \(source)")
            }
            for source in recipe.locked {
                #expect(recipe.start.phases[source] == recipe.target.phases[source],
                        "authored \(index) source \(source)")
            }
        }
    }

    // MARK: Catalog (SC-001; T-R03G1803-006)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "wavefront-weaver")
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
            #expect(entry.moveCount == entry.moves.count, "\(level.id)")
            #expect(entry.moveCount >= 1, "\(level.id)")
            #expect(entry.moveCount <= level.budget, "\(level.id)")
            #expect(level.budget == entry.moveCount + Self.slack(of: entry), "\(level.id)")
            #expect(level.budget <= Self.budgetCap, "\(level.id)")
            #expect(entry.solutionCount == 1, "\(level.id)")
            #expect(!level.certifiedImpossible, "\(level.id)")
            #expect(level.startState != entry.target, "\(level.id)")
            #expect((0...Self.maxRepairs).contains(entry.repairs), "\(level.id)")
            #expect(Puzzle(level: level).isBoard(entry.target), "\(level.id)")
            if entry.authored {
                #expect(entry.slot == position, "\(level.id) slot \(entry.slot)")
                #expect(entry.attempt == 0, "\(level.id)")
                #expect(entry.repairs == 0, "\(level.id)")
            } else {
                let shape: Shape = Manifest.standard.shapes[entry.band]
                #expect((0..<shape.attempts).contains(entry.attempt), "\(level.id) attempt \(entry.attempt)")
                #expect(shape.sizes.contains(level.size), "\(level.id) size \(level.size)")
                #expect(shape.wavelengths.contains(level.wavelength), "\(level.id)")
                #expect(shape.rocks.contains(level.rockCells.count), "\(level.id)")
                #expect(level.targetCells.count <= shape.mostTargets, "\(level.id)")
                #expect(level.forbiddenCells.count <= shape.mostForbidden, "\(level.id)")
                var roles: [WeaveRole] = []
                for source in 0..<level.sourceCells.count {
                    let anchored: Bool = level.anchored.contains(source)
                    let locked: Bool = level.locked.contains(source)
                    if anchored && locked {
                        roles.append(.beacon)
                    } else if anchored {
                        roles.append(.dial)
                    } else if locked {
                        roles.append(.glider)
                    } else {
                        roles.append(.free)
                    }
                }
                #expect(shape.patterns.contains(roles), "\(level.id) roles \(roles)")
            }
        }
        // Every generated slot 2 … 19 of a band appears exactly once.
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "ww-001")
        #expect(Self.levelID(99) == "ww-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1803-001: every witness verifies; its actions replay through the public play to `solved` at the
    /// target with moveCount = moves.count ≤ budget ≤ 60; the contrast unweaves the contour with the stored judgement;
    /// moves lie in the band's range (authored: 1 … 12).
    @Test func witnessesVerifyAndReplay() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            let witness: WeaveWitness = Curriculum.witness(entry)
            #expect(Replay.verify(level, witness: witness), "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
            }
            var play: Play = Play(level: level)
            let actions: [WavefrontWeaverAction] = Replay.actions(for: witness, in: level)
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
            #expect(play.state == entry.target, "\(id)")
            #expect(play.moves == entry.moveCount, "\(id)")
            #expect(play.moves <= level.budget && level.budget <= Self.budgetCap, "\(id)")

            let moved: WeaveState = try #require(Field.applied(level, entry.target, entry.contrast.move), "\(id)")
            let judgement: WeaveJudgement = Field.physicalJudge(level, moved)
            #expect(judgement != .woven, "\(id)")
            #expect(judgement == entry.contrast.reason, "\(id)")
        }
    }

    // MARK: Variety (FR-011; T-R03G1803-006)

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

    // MARK: Uniqueness (SC-002; T-R03G1803-014)

    /// Band `band` against the solver: each level solved with exactly one weaving placement, the stored target,
    /// moves, work and contrast; the certificate re-checks to 1; the twin tests find nothing; the hidden placement
    /// weaves, has no legal pair swap and its nodes are the compiler's; the contrast is the first listed move.
    @Test(arguments: 0..<5) func bandIsUniqueAndProven(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            let found: WeaveWitness = try #require(try Self.solved(level), "\(id)")
            #expect(found.solutionCount == 1, "\(id) solutions \(found.solutionCount)")
            #expect(found.target == entry.target, "\(id)")
            #expect(found.moves == entry.moves, "\(id)")
            #expect(found.work == entry.work, "\(id)")
            #expect(found.contrast == entry.contrast, "\(id)")
            #expect(!found.contradictsFlag, "\(id)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
            #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                let shape: Shape = Manifest.standard.shapes[band]
                #expect(shape.moves.contains(entry.moveCount), "\(id)")
                #expect(entry.moveCount <= shape.walk.upperBound, "\(id)")
            }
            #expect(Field.physicalJudge(level, entry.target) == .woven, "\(id)")
            #expect(!Curriculum.hasLegalPairSwap(level, target: entry.target), "\(id): a legal pair swap")
            let made: Recipe = Compiler.recipe(of: entry)
            #expect(made.target == entry.target, "\(id)")
            #expect(Compiler.twin(made) == nil, "\(id): the target has a twin")
            #expect(Self.relabelTwin(made) == nil, "\(id): a relabelled twin weaves")
            let nodes: [GridPoint] = Compiler.nodes(level.latticeSize, wavelength: level.wavelength,
                                                    state: entry.target)
            #expect(nodes == Field.readout(level, entry.target).nodes, "\(id): nodes")
            let first: WeaveMove? = Puzzle(level: level).moves(in: entry.target).first
            #expect(Compiler.firstMove(made) == first, "\(id): first move")
            #expect(entry.contrast.move == first, "\(id): contrast")
            // Every source turns exactly its ring distance and steps at least its taxicab distance.
            let counts: [(turns: Int, steps: Int)] = Self.perSource(entry)
            let start: WeaveState = level.startState
            var detour: Bool = false
            for source in 0..<counts.count {
                let ringDistance: Int = RingTurns.distance(from: start.phases[source],
                                                           to: entry.target.phases[source], count: Self.ring)
                #expect(counts[source].turns == ringDistance, "\(id) source \(source) turns")
                let taxicab: Int = try #require(
                    start.positions[source].manhattanDistance(to: entry.target.positions[source]), "\(id)")
                #expect(counts[source].steps >= taxicab, "\(id) source \(source) steps")
                if counts[source].steps > taxicab { detour = true }
            }
            let ideas: Set<WeaveIdea> = Compiler.ideas(level, witness: Curriculum.witness(entry))
            #expect(ideas.contains(.detour) == detour, "\(id): detour \(detour) ideas \(ideas)")
            print("PROBE curriculum-proof \(id) work \(found.work) certificate \(certificate.entries.count)")
        }
    }

    /// The plain oracles agree: the plain count of weaving placements is 1, the plain breadth-first walk first
    /// weaves at depth moveCount, and `PuzzleValidator.certify` (uniqueness `.goal`) is valid with one solved state
    /// and shortest = moveCount.
    @Test(arguments: 0..<5) func plainOraclesAndCertifyAgree(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            try #require(X.isSmall(level), "\(id) has \(X.placements(level)) placements")
            #expect(X.plainCount(level) == 1, "\(id): plain count")
            #expect(F.plainJudge(level, entry.target) == "woven", "\(id)")
            let nearest: (depth: Int?, reachable: Int) = X.plainNearest(level)
            #expect(nearest.depth == entry.moveCount, "\(id): plain depth \(String(describing: nearest.depth))")
            let puzzle: Puzzle = Puzzle(level: level)
            let budget: FairnessBudget = try FairnessBudget(
                minLength: 1, maxLength: entry.moveCount, maxBranching: 32, nodeBudget: FairnessBudget.maxNodes)
            let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.moves, uniqueness: .goal,
                budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
            #expect(certificate.verdict == .valid, "\(id)")
            #expect(certificate.shortest == entry.moveCount, "\(id)")
            #expect(certificate.solvedStates == 1, "\(id)")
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

    // MARK: Exact images of authored 8 (spec Q5; lead-scripts/g1803 cx.py)

    /// The image of `cell` under the lattice map (permutation, reversals) into a lattice of `size` (the image size):
    /// entry j is cell[permutation[j]], reversed to size[j] − 1 − that when reversals[j].
    static func mappedCell(_ cell: [Int], size: [Int], permutation: [Int], reversals: [Bool]) -> [Int] {
        var result: [Int] = []
        for axis in 0..<3 {
            let value: Int = cell[permutation[axis]]
            result.append(reversals[axis] ? size[axis] - 1 - value : value)
        }
        return result
    }

    /// The images of `cells`, in order.
    static func mappedCells(_ cells: [[Int]], size: [Int], permutation: [Int], reversals: [Bool]) -> [[Int]] {
        var result: [[Int]] = []
        for cell in cells {
            result.append(mappedCell(cell, size: size, permutation: permutation, reversals: reversals))
        }
        return result
    }

    /// The image of `state` (phases kept).
    static func mappedState(_ state: WeaveState, size: [Int], permutation: [Int], reversals: [Bool]) -> WeaveState {
        var cells: [[Int]] = []
        for point in state.positions { cells.append(triple(point)) }
        return Self.state(mappedCells(cells, size: size, permutation: permutation, reversals: reversals), state.phases)
    }

    /// `recipe` under the lattice map (cx.py `img`): size permuted, every cell mapped, phases and roles kept.
    static func latticeMapped(_ recipe: Recipe, permutation: [Int], reversals: [Bool]) -> Recipe {
        var size: [Int] = []
        for axis in 0..<3 { size.append(recipe.size[permutation[axis]]) }
        return rebuilt(recipe, size: size,
                       rockCells: mappedCells(recipe.rockCells, size: size, permutation: permutation,
                                              reversals: reversals),
                       targetCells: mappedCells(recipe.targetCells, size: size, permutation: permutation,
                                                reversals: reversals),
                       forbiddenCells: mappedCells(recipe.forbiddenCells, size: size, permutation: permutation,
                                                   reversals: reversals),
                       target: mappedState(recipe.target, size: size, permutation: permutation, reversals: reversals),
                       start: mappedState(recipe.start, size: size, permutation: permutation, reversals: reversals))
    }

    /// The x mirror (permutation (0, 1, 2), reversals (1, 0, 0)).
    static func mirrored(_ recipe: Recipe) -> Recipe {
        latticeMapped(recipe, permutation: [0, 1, 2], reversals: [true, false, false])
    }

    /// The x↔y swap (permutation (1, 0, 2), no reversal).
    static func swapped(_ recipe: Recipe) -> Recipe {
        latticeMapped(recipe, permutation: [1, 0, 2], reversals: [false, false, false])
    }

    /// The layer flip (permutation (0, 1, 2), reversals (0, 0, 1)).
    static func flipped(_ recipe: Recipe) -> Recipe {
        latticeMapped(recipe, permutation: [0, 1, 2], reversals: [false, false, true])
    }

    /// `state` with its sources in reverse order.
    static func reversedState(_ state: WeaveState) -> WeaveState {
        WeaveState(positions: Array(state.positions.reversed()), phases: Array(state.phases.reversed()))
    }

    /// `recipe` with every list reversed (sources with their start and hidden cells and phases, rocks, targets,
    /// forbidden cells) and the anchored and locked sources renumbered k → S − 1 − k and sorted (cx.py `relist`).
    static func relisted(_ recipe: Recipe) -> Recipe {
        let count: Int = recipe.target.positions.count
        var anchored: [Int] = []
        for source in recipe.anchored { anchored.append(count - 1 - source) }
        var locked: [Int] = []
        for source in recipe.locked { locked.append(count - 1 - source) }
        return rebuilt(recipe, anchored: anchored.sorted(), locked: locked.sorted(),
                       rockCells: Array(recipe.rockCells.reversed()),
                       targetCells: Array(recipe.targetCells.reversed()),
                       forbiddenCells: Array(recipe.forbiddenCells.reversed()),
                       target: reversedState(recipe.target), start: reversedState(recipe.start))
    }

    /// One copy of authored 8 as the lead's model wrote it (`cx.json` "copies"): its "ww-key" fingerprint prefix.
    struct ModelCopy {
        let name: String
        let recipe: Recipe
        let prefix: String
    }

    /// Authored 8 and its five copies (cx.py order mirror → swap → flip → relist) with the model's fingerprint
    /// prefixes. // MODEL: cx.json "copies".*.fp.
    static func authoredEightCopies() -> [ModelCopy] {
        let base: Recipe = Manifest.standard.authored[7]
        let all: Recipe = relisted(flipped(swapped(mirrored(base))))
        var copies: [ModelCopy] = []
        copies.append(ModelCopy(name: "original", recipe: base, prefix: "65a704ee12e56498"))
        copies.append(ModelCopy(name: "mirrored", recipe: mirrored(base), prefix: "24ba5cc1135d50f1"))
        copies.append(ModelCopy(name: "axis-swapped", recipe: swapped(base), prefix: "354506961e830e0a"))
        copies.append(ModelCopy(name: "layer-flipped", recipe: flipped(base), prefix: "29cd3aed16707f18"))
        copies.append(ModelCopy(name: "relisted", recipe: relisted(base), prefix: "0f2e045f740425c4"))
        copies.append(ModelCopy(name: "all", recipe: all, prefix: "1e892fdc3aaaf499"))
        return copies
    }

    /// SC-R03G1803-003: authored 8 and its five copies have one geometry key, six "ww-key" fingerprints, 1 solution
    /// and 5 moves each with the ideas slide, shadow, depth and beacon; with a seen set holding authored 8's keys
    /// (`Compiler.seenKeys(of:)` of ww-062) each is refused `untaught` in band index 1 (the idea gate runs before the
    /// duplicate check) and `duplicate` in band index 3, and each is accepted in band index 3 with an empty seen set.
    @Test func authoredEightCopiesShareTheKeyAndAreRefused() throws {
        let base: Recipe = Manifest.standard.authored[7]
        #expect(base.idea == .beacon)
        let key: String = Compiler.geometryKey(base)
        let stored: Entry = try Self.storedEntry(Self.bandStart(3) + 1)
        #expect(stored.idea == .beacon)
        let held: Set<String> = Self.seenKeys([stored])
        let expectedHeld: Set<String> = [key, try Self.keyFingerprint(base)]
        #expect(held == expectedHeld, "seenKeys(of:) of authored 8")
        let expectedIdeas: Set<WeaveIdea> = [.slide, .shadow, .depth, .beacon]

        var fingerprints: Set<String> = []
        for copy in Self.authoredEightCopies() {
            let label: String = "\(copy.name) copy of authored 8"
            let made: Recipe = copy.recipe
            #expect(made.size == base.size, "\(label)")
            #expect(made.slack == base.slack, "\(label)")
            #expect(made.idea == base.idea && made.note == base.note, "\(label)")
            #expect(Compiler.geometryKey(made) == key, "\(label)")
            let fingerprint: String = try Self.keyFingerprint(made)
            #expect(fingerprint.hasPrefix(copy.prefix), "\(label): \(fingerprint)")
            fingerprints.insert(fingerprint)

            let level: Level = try Self.keyLevel(made)
            #expect(Field.physicalJudge(level, made.target) == .woven, "\(label)")
            let witness: WeaveWitness = try #require(try Self.solved(level), "\(label)")
            #expect(witness.solutionCount == 1, "\(label)")
            #expect(witness.moveCount == 5, "\(label)")
            #expect(witness.target == made.target, "\(label)")
            #expect(Compiler.ideas(level, witness: witness) == expectedIdeas, "\(label)")

            let untaught: Failure? = Self.authoredRefusal(made, index: 7, band: 1, seen: held)
            #expect(untaught == .recipe(index: 7, reason: "untaught"), "\(label): \(String(describing: untaught))")
            let duplicate: Failure? = Self.authoredRefusal(made, index: 7, band: 3, seen: held)
            #expect(duplicate == .recipe(index: 7, reason: "duplicate"),
                    "\(label): \(String(describing: duplicate))")
            #expect(duplicate?.reasonCode == Self.reasonCode, "\(label)")
            let accepted: Failure? = Self.authoredRefusal(made, index: 7, band: 3, seen: [])
            #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        }
        #expect(fingerprints.count == 6)
    }

    // MARK: Digest and resource (SC-004; T-R03G1803-009, 013)

    /// The digest pin. While it reads "RECORD" the value is printed (`PROBE curriculum-digest <value>`) and the test
    /// passes (spec Q9; never `WeaverFixtures.checkPin`, which fails on "RECORD").
    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        // MODEL: catalog.json "summary".model_digest (printed, not asserted).
        print("PROBE curriculum-model digest 83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842")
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
            text += "\(entry.level.fingerprint) \(entry.moveCount) \(entry.target.line)\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let first: Entry = try Self.storedEntry(0)
        let firstLine: String = Curriculum.digestLine(first)
        #expect(firstLine == first.level.fingerprint + " " + String(first.moveCount) + " " + first.target.line)
        #expect(firstLine.split(separator: " ").count == 3)
        #expect(firstLine.hasPrefix("92ba12905b07cc131bc4"), "\(firstLine)")
        #expect(firstLine.hasSuffix(" 1 0,0,0p10"), "\(firstLine)")
        // MODEL: catalog.json "line" of the 10 authored entries.
        var model: [(Int, String)] = []
        model.append((0, "92ba12905b07cc131bc4a830fdb57eee756abc1aec55cc942b03aa46a0015f96 1 0,0,0p10"))
        model.append((1, "ea12e66ac8cf87ef8530a754712518b7d1c3032ff56182fff9eef258565b547a 2 1,2,0p10"))
        model.append((20, "cf83d975e540bb2f2712173df0ec1a774bfc11d0dbeb30f4f8bcc30252bfce51 3 1,1,0p11"))
        model.append((21, "6780d7c2f7cb014472ce945a072c914c48d539d4447bf6754376247c3613ab43 4 2,2,0p9"))
        model.append((40, "b750ae6a44da3458e8a0bfb53eecdfdf3ff0b6f3de16418ec45df401097e61b3 3 3,0,0p7"))
        model.append((41, "341e099518ea7cc92bf82c8f5244fb01b18f23439debf7eae91fd391cd5467f2 3 0,2,0p0;2,1,0p9"))
        model.append((60, "f7c70793c0128ddee53355b529faef3bbc82f2a1562e06cd843b70a87bac2855 5 0,2,0p8"))
        model.append((61, "8e0b4c708a1706e7a671f046d6cde0470c25fdcd80df0f84c2e9846305c21447 5 3,0,1p8;0,2,0p10"))
        model.append((80, "720fab8951213ac20bad5e8e7a859e129e6c389bdcb3fb0e5bc7844db8f19035 7 3,3,1p7;3,0,1p8;3,1,1p9"))
        let chorus: String = "0a3ac6a8bb80238deae726c983a34e3ed9f0220ecb385e7ba033d8f8e45b4787"
        model.append((81, chorus + " 8 1,1,1p10;3,3,0p0;0,3,0p2"))
        for (index, line) in model {
            #expect(Curriculum.digestLine(try Self.storedEntry(index)) == line, "\(Self.levelID(index))")
        }
        // MODEL (generated levels; printed, not asserted): ww-003's line and the slot-2 attempts per band.
        let third: String = Curriculum.digestLine(try Self.storedEntry(2))
        print("PROBE curriculum-model ww-003 \(third.hasPrefix("be0cf6f8f0058b3449ce")) \(third)")
        var attempts: [Int] = []
        for band in 0..<Manifest.bandCount {
            for entry in try Self.storedBand(band) where !entry.authored && entry.slot == Self.checkedSlot {
                attempts.append(entry.attempt)
            }
        }
        print("PROBE curriculum-model slot-2 attempts \(attempts) model [0, 1, 3, 4, 3]")
    }

    /// Authored 1's "ww-key" level (budget 60) has the model's fingerprint; it needs no resource.
    @Test func authoredOneKeyFingerprint() throws {
        let fingerprint: String = try Self.keyFingerprint(Manifest.standard.authored[0])
        #expect(fingerprint.hasPrefix("35eaada716dc60ffed7c"), "\(fingerprint)")
        // MODEL: authored.json "fingerprint" of authored 1.
        #expect(fingerprint == "35eaada716dc60ffed7c6134f71a4c3dc56b3fe090475c5c8d38b96d6159ec56")
        let eight: String = try Self.keyFingerprint(Manifest.standard.authored[7])
        #expect(eight.hasPrefix("65a704ee12e564980658"), "\(eight)")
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

    /// Slot 2 of every band: `compileSlot` with the keys and "ww-key" fingerprints of the band's 2 authored levels
    /// equals the stored entry of that slot after `placed`.
    @Test(arguments: 0..<5) func oneSlotPerBandEqualsFreshCompile(band: Int) throws {
        let slot: Int = Self.checkedSlot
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

    /// The stored rejection totals equal the sum of the stored generated entries' accepted attempt indices (each
    /// slot's attempt index equals its own rejection count).
    @Test func rejectionTotalsEqualStoredAttempts() throws {
        let catalog: Curriculum = try Self.catalog()
        var stored: Int = 0
        for (_, count) in catalog.rejections { stored += count }
        var total: Int = 0
        for entry in catalog.entries where !entry.authored { total += entry.attempt }
        #expect(stored == total, "rejections \(catalog.rejections) attempts \(total)")
    }

    /// The bundled resource is the canonical encoding of what it decodes to; `encoded()` → `decode` round trips byte
    /// for byte.
    @Test func resourceIsCanonicalAndRoundTrips() throws {
        let catalog: Curriculum = try Self.catalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let stored: Data = try Curriculum.resourceBytes()
        #expect(stored == data, "the bundled resource is not the canonical encoding of its catalog")
        let text: String = String(decoding: stored, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        #expect(!text.contains("\r"))
        #expect(text.contains("{\"attempt\":"))
        #expect(text.contains("\"seed\":\"000048bc147bed29\""))
        #expect(text.contains("\"target\":{\"cells\":[["))
        #expect(text.contains("\"moves\":[[\"s0\",\"turn\",-1]]"))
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

    /// Band index 0 only: the seed + 1 changes at least one of the 18 generated levels and keeps the 2 authored
    /// levels (SC-R03G1803-004).
    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed &+ 1))
        #expect(other.authored == standard.authored)
        let mine: [Entry] = try Self.freshBand(0).get()
        let theirs: [Entry] = try Compiler.compileBand(other, band: 0)
        try #require(theirs.count == Manifest.perBand && mine.count == Manifest.perBand)
        for position in 0..<Manifest.authoredPerBand {
            let id: String = Self.levelID(position)
            #expect(theirs[position].level == mine[position].level, "\(id)")
            #expect(theirs[position].target == mine[position].target, "\(id)")
            #expect(theirs[position].moves == mine[position].moves, "\(id)")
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
        let mine: [Entry] = try Self.freshBand(0).get()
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
            for position in 0..<min(entries.count, mine.count, Manifest.authoredPerBand) {
                #expect(entries[position].level == mine[position].level, "seed \(manifest.seed)")
            }
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1803-015, 018)

    /// The witness of each authored level as move texts (spec "Authored recipes").
    static func authoredWitnesses() -> [[String]] {
        var result: [[String]] = []
        result.append(["s0 -1"])
        result.append(["s0 x", "s0 y"])
        result.append(["s0 X", "s0 X", "s0 Y"])
        result.append(["s0 X", "s0 y", "s0 y", "s0 x"])
        result.append(["s0 x", "s0 x", "s0 x"])
        result.append(["s0 y", "s1 +1", "s1 +1"])
        result.append(["s0 y", "s0 X", "s0 X", "s0 X", "s0 Z"])
        result.append(["s1 X", "s1 X", "s1 X", "s1 Y", "s1 Z"])
        result.append(X.run("s0 +1", 4) + ["s1 Y", "s1 z", "s2 -1"])
        result.append(X.run("s0 +1", 4) + ["s1 y", "s1 y", "s1 Z", "s1 Z"])
        return result
    }

    /// The "ww-key" fingerprints of the 10 authored recipes. // MODEL: authored.json "fingerprint".
    static func authoredKeyFingerprints() -> [String] {
        var result: [String] = []
        result.append("35eaada716dc60ffed7c6134f71a4c3dc56b3fe090475c5c8d38b96d6159ec56")
        result.append("efacb07ba5f610b6a476ca7a7bbb9e377d0f56ac0a3fdf07a2bac784cd9a7789")
        result.append("77622ff36f1d84c16004e455bd37c75af8ccfc115b7889747cacb76cb4797174")
        result.append("c15de168ec4de2d97660169187331a8c93234bac5e57949da7dff0dfc88c3d3d")
        result.append("c1935c92fdbe6bb532b909d6041e38728547d377da353ed8a6c9d822b951e1c1")
        result.append("f73c42b2574120f75a6e2fe3438f17efff8a4c34880f002d0fe5f066e1b79b48")
        result.append("e011f4aa437252037023fe8e5b3dbda8ae25b8df18546a12cb2e437dd6cb2c82")
        result.append("65a704ee12e564980658676296d07987abe548fb0c0d8977a1a565566ec4d1c7")
        result.append("ff943e15188f13aad557503067be0636fd5b827acd5c7680008bedd0040988d3")
        result.append("d5d9daf1f81989911bf0a91e597f2f3a9e0604e7334b4816db93eca4faed41e0")
        return result
    }

    /// The authored recipes alone (no resource): each "ww-key" level has the model's fingerprint and solves from
    /// its start with one solution, the spec's witness, contrast, work and certificate size.
    @Test func authoredRecipesSolveAsTheSpecSays() throws {
        let authored: [Recipe] = Manifest.standard.authored
        let witnesses: [[String]] = Self.authoredWitnesses()
        let fingerprints: [String] = Self.authoredKeyFingerprints()
        for index in 0..<authored.count {
            let recipe: Recipe = authored[index]
            let label: String = "authored \(index + 1)"
            let level: Level = try Self.keyLevel(recipe)
            #expect(level.fingerprint == fingerprints[index], "\(label) ww-key fingerprint")
            #expect(Field.physicalJudge(level, recipe.target) == .woven, "\(label)")
            let found: WeaveWitness = try #require(try Self.solved(level), "\(label)")
            #expect(found.solutionCount == 1, "\(label)")
            #expect(found.target == recipe.target, "\(label)")
            #expect(X.texts(found.moves) == witnesses[index], "\(label): \(X.texts(found.moves))")
            #expect(found.moveCount == Self.authoredMoves[index], "\(label)")
            #expect(X.contrastText(found.contrast) == Self.authoredContrasts[index], "\(label)")
            #expect(found.work == Self.authoredWork[index], "\(label) work \(found.work)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(label)")
            #expect(certificate.entries.count == Self.authoredCertificates[index], "\(label) certificate")
            #expect(Compiler.twin(recipe) == nil, "\(label)")
        }
    }

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [Recipe] = Manifest.standard.authored
        let witnesses: [[String]] = Self.authoredWitnesses()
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
                #expect(X.texts(entry.moves) == witnesses[recipeIndex], "\(id) moves \(X.texts(entry.moves))")
                #expect(X.contrastText(entry.contrast) == Self.authoredContrasts[recipeIndex], "\(id) contrast")
                // The catalog level is the recipe as written (0 repair rounds).
                let rebuiltLevel: Level = try Compiler.level(from: recipe, id: id, budget: entry.level.budget)
                #expect(rebuiltLevel == entry.level, "\(id)")
                #expect(entry.target == recipe.target, "\(id)")
                #expect(entry.level.startState == recipe.start, "\(id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(id)")
            }
        }
    }

    /// The authored recipes pass the compiler's authored check in their own band with 0 repair rounds and a fresh
    /// seen set per band (T-R03G1803-019).
    @Test func authoredRecipesPassTheAuthoredCheck() {
        let authored: [Recipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            var seen: Set<String> = []
            for position in 0..<Manifest.authoredPerBand {
                let index: Int = band * Manifest.authoredPerBand + position
                var repairs: Int = -1
                let found: Failure? = Self.refusal { () throws(Failure) in
                    repairs = try Compiler.checkAuthored(authored[index], index: index, band: band,
                                                         seen: &seen).repairs
                }
                #expect(found == nil, "authored \(index + 1): \(String(describing: found))")
                #expect(found != nil || repairs == 0, "authored \(index + 1) repairs \(repairs)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        // MODEL: authored.json "ideas" of each authored level.
        var modelIdeas: [Set<WeaveIdea>] = []
        modelIdeas.append([.tune])
        modelIdeas.append([.slide])
        modelIdeas.append([.slide, .rock])
        modelIdeas.append([.slide, .rock, .detour])
        modelIdeas.append([.slide, .shadow])
        modelIdeas.append([.tune, .slide, .rock, .duet])
        modelIdeas.append([.slide, .rock, .shadow, .depth])
        modelIdeas.append([.slide, .shadow, .depth, .beacon])
        modelIdeas.append([.tune, .slide, .rock, .shadow, .duet, .depth, .trio])
        modelIdeas.append([.tune, .slide, .rock, .shadow, .duet, .depth, .beacon, .stride, .trio])
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            let entry: Entry = catalog.entries[catalogIndex]
            #expect(entry.idea == Self.authoredIdeas[index], "authored \(index)")
            let used: Set<WeaveIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            #expect(used == modelIdeas[index], "authored \(index) uses \(used)")
        }
        var counts: [WeaveIdea: Int] = [:]
        for entry in catalog.entries {
            let used: Set<WeaveIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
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
        // MODEL: catalog.json "summary".generated_medians [2, 3, 4, 5, 7] (printed).
        print("PROBE curriculum-band-medians \(medians) model [2.0, 3.0, 4.0, 5.0, 7.0]")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
        let chorus: String = Curriculum.digestLine(try Self.storedEntry(81))
        #expect(chorus.hasSuffix(" 8 1,1,1p10;3,3,0p0;0,3,0p2"), "\(chorus)")
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1803-009, 010)

    /// The shape refusals, one per field and bound, in the check order: (band, shape, reason). Each changes one
    /// field of a standard shape.
    static func shapeCases(_ shapes: [Shape]) -> [(Int, Shape, String)] {
        var cases: [(Int, Shape, String)] = []
        cases.append((0, reshaped(shapes[0], name: ""), "name"))
        cases.append((0, reshaped(shapes[0], name: String(repeating: "w", count: 33)), "name"))
        let none: [[Int]] = []
        cases.append((0, reshaped(shapes[0], sizes: none), "sizes"))
        cases.append((1, reshaped(shapes[1], sizes: [[4, 3, 1], [5, 3, 1]]), "sizes"))
        cases.append((1, reshaped(shapes[1], sizes: [[1, 1, 1]]), "sizes"))
        cases.append((2, reshaped(shapes[2], sizes: [[4, 4]]), "sizes"))
        cases.append((3, reshaped(shapes[3], sizes: [[3, 3, 0]]), "sizes"))
        let noWavelength: [Int] = []
        cases.append((0, reshaped(shapes[0], wavelengths: noWavelength), "wavelengths"))
        cases.append((4, reshaped(shapes[4], wavelengths: [4, 5]), "wavelengths"))
        let noPattern: [[WeaveRole]] = []
        cases.append((0, reshaped(shapes[0], patterns: noPattern), "patterns"))
        cases.append((3, reshaped(shapes[3], patterns: [[.beacon]]), "patterns"))
        cases.append((4, reshaped(shapes[4], patterns: [[.glider, .dial, .dial, .free, .free]]), "patterns"))
        cases.append((2, reshaped(shapes[2], patterns: [[]]), "patterns"))
        cases.append((1, reshaped(shapes[1], rocks: -1...3), "rocks"))
        cases.append((1, reshaped(shapes[1], rocks: 1...17), "rocks"))
        cases.append((0, reshaped(shapes[0], targets: 0...2), "targets"))
        cases.append((4, reshaped(shapes[4], targets: 2...9, mostTargets: 9), "targets"))
        cases.append((2, reshaped(shapes[2], forbidden: -1...1), "forbidden"))
        cases.append((2, reshaped(shapes[2], forbidden: 0...9, mostForbidden: 9), "forbidden"))
        // Below the targets' upper bound (band index 4: targets 2 … 4) and above 8.
        cases.append((4, reshaped(shapes[4], mostTargets: 3), "mostTargets"))
        cases.append((4, reshaped(shapes[4], mostTargets: 9), "mostTargets"))
        // Below the forbidden upper bound (band index 3: forbidden 0 … 2) and above 8.
        cases.append((3, reshaped(shapes[3], mostForbidden: 1), "mostForbidden"))
        cases.append((3, reshaped(shapes[3], mostForbidden: 9), "mostForbidden"))
        cases.append((0, reshaped(shapes[0], walk: 0...3), "walk"))
        cases.append((4, reshaped(shapes[4], walk: 7...61), "walk"))
        cases.append((3, reshaped(shapes[3], moves: 0...6), "moves"))
        cases.append((4, reshaped(shapes[4], walk: 7...20, moves: 7...13), "moves"))
        // Within 1 … 12, but above the walk's upper bound (band index 0: walk 1 … 3).
        cases.append((0, reshaped(shapes[0], moves: 1...4), "moves"))
        cases.append((4, reshaped(shapes[4], slack: 11), "slack"))
        cases.append((4, reshaped(shapes[4], slack: -1), "slack"))
        cases.append((0, reshaped(shapes[0], attempts: 0), "attempts"))
        cases.append((4, reshaped(shapes[4], attempts: 10_001), "attempts"))
        return cases
    }

    /// The recipe refusals on the authored recipes, in the check order: (index, recipe, reason).
    static func recipeCases(_ authored: [Recipe]) -> [(Int, Recipe, String)] {
        var cases: [(Int, Recipe, String)] = []
        // A start equal to the target, checked before the build (authored 1 with start = its hidden placement).
        cases.append((0, rebuilt(authored[0], start: authored[0].target), "start"))
        // The level's own rules through the "ww-key" level: a rock on a target cell (authored 1, target (2,0,0)).
        cases.append((0, rebuilt(authored[0], rockCells: [[2, 0, 0]]), "r3-g18.cells"))
        // A start that weaves (authored 1's hidden phase 10 as the start, another target phase).
        let weaving: Recipe = rebuilt(authored[0], target: state([[0, 0, 0]], [3]), start: authored[0].target)
        cases.append((0, weaving, "r3-g18.startSolved"))
        // A 5-source start: more sources than a level allows.
        var five: [[Int]] = []
        for x in 0..<4 { five.append([x, 0, 0]) }
        five.append([0, 1, 0])
        let fivePhases: [Int] = [0, 0, 0, 0, 0]
        cases.append((1, rebuilt(authored[1], start: state(five, fivePhases)), "r3-g18.sources"))
        // The target: a phase off the ring, an anchored dial off its cell, a placement that does not weave, a
        // locked glider at another phase, a target of another source count.
        cases.append((2, rebuilt(authored[2], target: state([[1, 1, 0]], [12])), "target"))
        cases.append((0, rebuilt(authored[0], target: state([[1, 0, 0]], [10])), "target"))
        cases.append((1, rebuilt(authored[1], target: state([[0, 0, 0]], [10])), "target"))
        cases.append((3, rebuilt(authored[3], target: state([[2, 2, 0]], [8])), "target"))
        cases.append((5, rebuilt(authored[5], target: state([[0, 2, 0]], [0])), "target"))
        cases.append((0, rebuilt(authored[0], slack: 11), "slack"))
        cases.append((4, rebuilt(authored[4], slack: -1), "slack"))
        let missingIdea: WeaveIdea? = nil
        cases.append((5, rebuilt(authored[5], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        cases.append((6, rebuilt(authored[6], note: .some(tooLong)), "note"))
        let empty: String? = ""
        cases.append((7, rebuilt(authored[7], note: .some(empty)), "note"))
        let missingNote: String? = nil
        cases.append((8, rebuilt(authored[8], note: .some(missingNote)), "note"))
        // The idea is checked before the note.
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
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Wavefront Weaver"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "w", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in Self.shapeCases(shapes) {
            var list: [Shape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in Self.recipeCases(authored) {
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
        bothRecipes[9] = Self.rebuilt(authored[9], rockCells: [[1, 1, 2]])
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Weaver"), .manifest("id")))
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
        worst[3] = Self.rebuilt(authored[3], rockCells: [[3, 0, 0]], slack: 11, note: .some(tooLong))
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "r3-g18.cells")))
        worst[3] = Self.rebuilt(authored[3], rockCells: [[3, 0, 0]], start: authored[3].target)
        cases.append((Self.refusal(shapes: shapes, authored: worst), .recipe(index: 3, reason: "start")))

        #expect(cases.count >= 60)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == Self.reasonCode)
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "w", count: 64)) == nil)
    }

    /// The small manifest with band index 0 replaced by the exhausted shape: `compile` throws the exhaustion of band
    /// index 0 at its first generated level and returns no partial catalog.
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
        #expect(found?.reasonCode == Self.reasonCode)
        guard case .some(.exhausted(let band, let level, let rejections)) = found else {
            Issue.record("expected exhaustion, found \(String(describing: found))")
            return
        }
        #expect(band == 0)
        #expect(level == Manifest.authoredPerBand)
        print("PROBE curriculum-exhausted \(rejections)")
    }

    /// Counterexample 1 as an authored recipe: r03-g18-cx-pair (idea, note and slack added so the manifest checks
    /// pass) has a twin and is refused `twin` by the compiler's authored check before any solve.
    @Test func twinAuthoredRecipeIsRefused() throws {
        let standard: Manifest = Manifest.standard
        let pair: Recipe = try Self.cxPairRecipe()
        let tune: WeaveIdea? = .tune
        let note: String? = "Two equal sources may trade places."
        let recipe: Recipe = Self.rebuilt(pair, slack: 4, idea: .some(tune), note: .some(note))
        #expect(Compiler.twin(recipe) != nil)
        var authored: [Recipe] = standard.authored
        authored[0] = recipe
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found == .recipe(index: 0, reason: "twin"))
        #expect(found?.reasonCode == Self.reasonCode)
    }

    // MARK: Stored-form refusals (spec "Stored catalog refusals"; T-R03G1803-009, 013)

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
                         authored: Bool? = nil, level: Level? = nil, target: WeaveState? = nil,
                         moves: [WeaveMove]? = nil, moveCount: Int? = nil, solutionCount: Int? = nil,
                         repairs: Int? = nil, contrast: WeaveContrast? = nil,
                         idea: WeaveIdea?? = nil, note: String?? = nil) -> Entry {
        Entry(index: index ?? entry.index, band: band ?? entry.band, world: world ?? entry.world,
              tier: tier ?? entry.tier, slot: slot ?? entry.slot, attempt: attempt ?? entry.attempt,
              authored: authored ?? entry.authored, level: level ?? entry.level, target: target ?? entry.target,
              moves: moves ?? entry.moves, moveCount: moveCount ?? entry.moveCount,
              solutionCount: solutionCount ?? entry.solutionCount, work: entry.work,
              repairs: repairs ?? entry.repairs, contrast: contrast ?? entry.contrast, idea: idea ?? entry.idea,
              note: note ?? entry.note, palette: entry.palette, variety: entry.variety)
    }

    /// `level` rebuilt with another id, anchored or locked list, budget or flag (nil keeps its own).
    static func relevelled(_ level: Level, id: String? = nil, anchored: [Int]? = nil, locked: [Int]? = nil,
                           budget: Int? = nil, flagged: Bool? = nil) throws -> Level {
        try Level(id: id ?? level.id, size: level.size, wavelength: level.wavelength, sourceCells: level.sourceCells,
                  sourcePhases: level.sourcePhases, anchored: anchored ?? level.anchored,
                  locked: locked ?? level.locked, rockCells: level.rockCells, targetCells: level.targetCells,
                  forbiddenCells: level.forbiddenCells, budget: budget ?? level.budget,
                  certifiedImpossible: flagged ?? level.certifiedImpossible)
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

    /// One tampered copy: its label, the entry it changes, the field it changes, the tampered bytes, the untampered
    /// sibling's bytes (built by the same path without the edit) and whether the copy keeps the sibling's digest
    /// although it edits a digest field (a text edit of a level that no longer decodes, whose line cannot be
    /// recomputed; the entry check refuses it before the digest is compared).
    struct Tamper {
        let label: String
        let index: Int
        let field: String
        let tampered: Data
        let sibling: Data
        let staleDigest: Bool
    }

    /// The stored text of entry `index` of `catalog` (the exact bytes inside the full document).
    static func entryText(_ catalog: Curriculum, index: Int) throws -> String {
        let single: Curriculum = Curriculum(id: "x", seed: 1, entries: [catalog.entries[index]], rejections: [:])
        let singleText: String = String(decoding: single.encoded(), as: UTF8.self)
        let open: Range<String.Index> = try #require(singleText.range(of: "\"entries\":["))
        let close: Range<String.Index> = try #require(singleText.range(of: "],\"id\":\"x\"", options: .backwards))
        return String(singleText[open.upperBound..<close.lowerBound])
    }

    /// The stored document with `from` replaced by `to` inside the stored text of entry `index` only (the stored
    /// digest is kept).
    static func textTampered(_ catalog: Curriculum, index: Int, from: String, to: String) throws -> Data {
        let full: String = String(decoding: catalog.encoded(), as: UTF8.self)
        let text: String = try entryText(catalog, index: index)
        try #require(text.contains(from), "entry \(index) has no \(from)")
        let changed: String = text.replacingOccurrences(of: from, with: to)
        try #require(changed != text)
        try #require(full.contains(text))
        return Data(full.replacingOccurrences(of: text, with: changed).utf8)
    }

    /// The stored text of a move row on `level`, for example ["s0","turn",-1].
    static func rowText(_ move: WeaveMove, level: Level) throws -> String {
        let row: Curriculum.StoredMove = Curriculum.StoredMove(move, level: level)
        return String(decoding: try CanonicalJSON.encoder.encode(row), as: UTF8.self)
    }

    /// The stored text of a raw row.
    static func rawRowText(_ source: String, _ kind: String, _ value: Int) throws -> String {
        let row: Curriculum.StoredMove = Curriculum.StoredMove(source: source, kind: kind, value: value)
        return String(decoding: try CanonicalJSON.encoder.encode(row), as: UTF8.self)
    }

    /// The number of tampered copies: 25 per-entry checks and 6 catalog checks.
    static let tamperCount: Int = 31

    /// The stored entry fields that enter the digest line "<fingerprint> <moveCount> <target line>".
    static let digestFields: Set<String> = ["level", "moveCount", "target"]

    /// The first entry of `catalog` with two movable sources i < j of different hidden phases, i locked, for W3:
    /// ww-052 (index 51, two gliders) when it qualifies (// MODEL: catalog.json), else the first that does. Returns
    /// the entry and the pair.
    static func pairEntry(_ catalog: Curriculum) throws -> (entry: Entry, i: Int, j: Int) {
        var order: [Int] = [51]
        for index in 0..<catalog.entries.count where index != 51 { order.append(index) }
        var found: (entry: Entry, i: Int, j: Int)? = nil
        for index in order where index < catalog.entries.count && found == nil {
            let entry: Entry = catalog.entries[index]
            let level: Level = entry.level
            let count: Int = level.sourceCells.count
            for i in 0..<count where !level.anchored.contains(i) && level.locked.contains(i) && found == nil {
                for j in (i + 1)..<count where !level.anchored.contains(j) && found == nil {
                    if entry.target.phases[i] != entry.target.phases[j] { found = (entry, i, j) }
                }
            }
        }
        return try #require(found, "no entry has two movable sources of different phases")
    }

    /// The per-entry and catalog tampered copies (each refused `resource`).
    static func tampers(_ catalog: Curriculum) throws -> [Tamper] {
        var result: [Tamper] = []
        let stored: Data = catalog.encoded()
        let first: Entry = try #require(catalog.entries.first)
        let second: Entry = catalog.entries[1]
        try #require(first.level.anchored == [0] && first.level.locked.isEmpty, "ww-001 is one dial")
        try #require(second.level.locked == [0] && second.level.anchored.isEmpty, "ww-002 is one glider")

        // Check 1: a level its decoder refuses (budget 0, text edit) and a level id other than ww-NNN.
        let budgetText: String = "\"budget\":\(first.level.budget),"
        result.append(Tamper(label: "level refused", index: 0, field: "level",
                             tampered: try textTampered(catalog, index: 0, from: budgetText, to: "\"budget\":0,"),
                             sibling: stored, staleDigest: true))
        let wrongID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(1)))
        let rightID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(0)))
        result.append(Tamper(label: "level id", index: 0, field: "level",
                             tampered: replaced(catalog, index: 0, by: wrongID),
                             sibling: replaced(catalog, index: 0, by: rightID), staleDigest: false))
        // Check 2: an unknown idea.
        let idea: String = "\"idea\":\"" + (first.idea?.rawValue ?? "") + "\""
        result.append(Tamper(label: "unknown idea", index: 0, field: "idea",
                             tampered: try textTampered(catalog, index: 0, from: idea, to: "\"idea\":\"glow\""),
                             sibling: stored, staleDigest: false))
        // Check 3: a row naming no source, another kind, axis 6, turn 2, W1 a move row of the anchored dial of
        // ww-001 and a turn row of the locked glider of ww-002.
        let firstRow: String = "\"moves\":[" + (try rowText(try #require(first.moves.first), level: first.level))
        let secondRow: String = "\"moves\":[" + (try rowText(try #require(second.moves.first), level: second.level))
        var rows: [(String, Int, String, String)] = []
        rows.append(("row names no source", 0, firstRow, "\"moves\":[" + (try rawRowText("s9", "turn", -1))))
        rows.append(("row kind", 0, firstRow, "\"moves\":[" + (try rawRowText("s0", "spin", -1))))
        rows.append(("row axis 6", 1, secondRow, "\"moves\":[" + (try rawRowText("s0", "move", 6))))
        rows.append(("row turn 2", 0, firstRow, "\"moves\":[" + (try rawRowText("s0", "turn", 2))))
        rows.append(("W1 move row of an anchored source", 0, firstRow,
                     "\"moves\":[" + (try rawRowText("s0", "move", 0))))
        rows.append(("W1 turn row of a locked source", 1, secondRow,
                     "\"moves\":[" + (try rawRowText("s0", "turn", 1))))
        for (label, index, from, to) in rows {
            result.append(Tamper(label: label, index: index, field: "moves",
                                 tampered: try textTampered(catalog, index: index, from: from, to: to),
                                 sibling: stored, staleDigest: false))
        }
        // Check 4: a move count other than the row count, a target that is no board (phase 12), W2 a target that
        // does not weave (ww-001's dial one phase on, its start phase).
        result.append(Tamper(label: "move count not the row count", index: 0, field: "moveCount",
                             tampered: replaced(catalog, index: 0, by: modified(first, moveCount: first.moveCount + 1)),
                             sibling: replaced(catalog, index: 0, by: modified(first, moveCount: first.moveCount)),
                             staleDigest: false))
        let offBoard: WeaveState = WeaveState(positions: first.target.positions, phases: [12])
        result.append(Tamper(label: "target not a board", index: 0, field: "target",
                             tampered: replaced(catalog, index: 0, by: modified(first, target: offBoard)),
                             sibling: replaced(catalog, index: 0, by: modified(first, target: first.target)),
                             staleDigest: false))
        let shifted: [Int] = [(first.target.phases[0] + 1) % Self.ring]
        let unwoven: WeaveState = WeaveState(positions: first.target.positions, phases: shifted)
        try #require(Puzzle(level: first.level).isBoard(unwoven))
        result.append(Tamper(label: "W2 target does not weave", index: 0, field: "target",
                             tampered: replaced(catalog, index: 0, by: modified(first, target: unwoven)),
                             sibling: replaced(catalog, index: 0, by: modified(first, target: first.target)),
                             staleDigest: false))
        // Check 5, W3: a legal pair swap (two movable sources of different phases, both unlocked); the sibling
        // unlocks only the higher index.
        let pair: (entry: Entry, i: Int, j: Int) = try pairEntry(catalog)
        var bothFree: [Int] = []
        var oneFree: [Int] = []
        for source in pair.entry.level.locked where source != pair.i && source != pair.j { bothFree.append(source) }
        for source in pair.entry.level.locked where source != pair.j { oneFree.append(source) }
        let swapLevel: Level = try relevelled(pair.entry.level, locked: bothFree)
        let keptLevel: Level = try relevelled(pair.entry.level, locked: oneFree)
        try #require(Curriculum.hasLegalPairSwap(swapLevel, target: pair.entry.target))
        try #require(!Curriculum.hasLegalPairSwap(keptLevel, target: pair.entry.target))
        result.append(Tamper(label: "W3 legal pair swap", index: pair.entry.index, field: "level",
                             tampered: replaced(catalog, index: pair.entry.index,
                                                by: modified(pair.entry, level: swapLevel)),
                             sibling: replaced(catalog, index: pair.entry.index,
                                               by: modified(pair.entry, level: keptLevel)),
                             staleDigest: false))
        // Check 6: a contrast row failing check 3 (a move row of ww-001's anchored dial), another judgement's text,
        // W4 a move that is not the target's first listed move (s0 −1 with its own judgement).
        let contrastRow: String = "\"contrast\":{\"move\":" + (try rowText(first.contrast.move, level: first.level))
        result.append(Tamper(label: "contrast row", index: 0, field: "contrast",
                             tampered: try textTampered(catalog, index: 0, from: contrastRow,
                                                        to: "\"contrast\":{\"move\":"
                                                            + (try rawRowText("s0", "move", 0))),
                             sibling: stored, staleDigest: false))
        let reason: String = first.contrast.reason.canonicalText
        try #require(reason != "unwoven:0:", "ww-001's contrast is \(reason)")
        result.append(Tamper(label: "contrast reason not the judgement", index: 0, field: "contrast",
                             tampered: try textTampered(catalog, index: 0, from: "\"reason\":\"\(reason)\"",
                                                        to: "\"reason\":\"unwoven:0:\""),
                             sibling: stored, staleDigest: false))
        let back: WeaveMove = X.turn(0, -1)
        try #require(back != first.contrast.move)
        let backState: WeaveState = try #require(Field.applied(first.level, first.target, back))
        let backContrast: WeaveContrast = WeaveContrast(move: back, reason: Field.physicalJudge(first.level, backState))
        try #require(backContrast.reason != .woven)
        result.append(Tamper(label: "W4 contrast not the first listed move", index: 0, field: "contrast",
                             tampered: replaced(catalog, index: 0, by: modified(first, contrast: backContrast)),
                             sibling: replaced(catalog, index: 0, by: modified(first, contrast: first.contrast)),
                             staleDigest: false))
        // Check 7: slot 20, a negative attempt, a negative repair count, W5 9 repair rounds (ww-003, generated), a
        // solution count of 2 (ww-001).
        let third: Entry = catalog.entries[2]
        let thirdSibling: Data = replaced(catalog, index: 2, by: modified(third))
        var counts: [(String, String, Entry)] = []
        counts.append(("slot 20", "slot", modified(third, slot: Manifest.perBand)))
        counts.append(("negative attempt", "attempt", modified(third, attempt: -1)))
        counts.append(("negative repairs", "repairs", modified(third, repairs: -1)))
        counts.append(("W5 nine repairs", "repairs", modified(third, repairs: Self.maxRepairs + 1)))
        for (label, field, entry) in counts {
            result.append(Tamper(label: label, index: 2, field: field,
                                 tampered: replaced(catalog, index: 2, by: entry),
                                 sibling: thirdSibling, staleDigest: false))
        }
        result.append(Tamper(label: "solution count 2", index: 0, field: "solutionCount",
                             tampered: replaced(catalog, index: 0, by: modified(first, solutionCount: 2)),
                             sibling: replaced(catalog, index: 0, by: modified(first, solutionCount: 1)),
                             staleDigest: false))
        // Check 8: a budget one below the moves (the first entry with 2 or more moves) and a flagged level.
        var longIndex: Int = -1
        for entry in catalog.entries where entry.moveCount >= 2 && longIndex < 0 { longIndex = entry.index }
        let long: Entry = try #require(longIndex >= 0 ? catalog.entries[longIndex] : nil)
        let shortLevel: Level = try relevelled(long.level, budget: long.moveCount - 1)
        let ownLevel: Level = try relevelled(long.level, budget: long.level.budget)
        result.append(Tamper(label: "budget below the moves", index: long.index, field: "level",
                             tampered: replaced(catalog, index: long.index, by: modified(long, level: shortLevel)),
                             sibling: replaced(catalog, index: long.index, by: modified(long, level: ownLevel)),
                             staleDigest: false))
        let flagged: Level = try relevelled(first.level, flagged: true)
        let unflagged: Level = try relevelled(first.level, flagged: false)
        result.append(Tamper(label: "flagged level", index: 0, field: "level",
                             tampered: replaced(catalog, index: 0, by: modified(first, level: flagged)),
                             sibling: replaced(catalog, index: 0, by: modified(first, level: unflagged)),
                             staleDigest: false))
        // Check 9: a world other than index / 10 + 1, a tier other than the world.
        result.append(Tamper(label: "world", index: 0, field: "world",
                             tampered: replaced(catalog, index: 0, by: modified(first, world: first.world + 1)),
                             sibling: replaced(catalog, index: 0, by: modified(first, world: first.world)),
                             staleDigest: false))
        result.append(Tamper(label: "tier", index: 0, field: "tier",
                             tampered: replaced(catalog, index: 0, by: modified(first, tier: first.world + 1)),
                             sibling: replaced(catalog, index: 0, by: modified(first, tier: first.tier)),
                             staleDigest: false))
        // Catalog checks: an index other than the position, a band other than index / 20, an `authored` flag out of
        // place, an idea and a note on a generated entry (ww-003), no note on an authored entry (ww-001).
        var places: [(String, String, Entry)] = []
        places.append(("index", "index", modified(third, index: 3)))
        places.append(("band", "band", modified(third, band: 1)))
        places.append(("authored flag", "authored", modified(third, authored: true)))
        let generatedIdea: WeaveIdea? = .tune
        places.append(("idea on a generated entry", "idea", modified(third, idea: .some(generatedIdea))))
        let note: String? = "A note."
        places.append(("note on a generated entry", "note", modified(third, note: .some(note))))
        for (label, field, entry) in places {
            result.append(Tamper(label: label, index: 2, field: field,
                                 tampered: replaced(catalog, index: 2, by: entry),
                                 sibling: thirdSibling, staleDigest: false))
        }
        let missingNote: String? = nil
        result.append(Tamper(label: "no note on an authored entry", index: 0, field: "note",
                             tampered: replaced(catalog, index: 0, by: modified(first, note: .some(missingNote))),
                             sibling: replaced(catalog, index: 0, by: modified(first)), staleDigest: false))
        return result
    }

    /// The document refusals on the full stored catalog: schema 2, a changed digest, noncanonical seeds, unreadable
    /// bytes, no schema, the bootstrap `{}`, an entry without its contrast (W6), 99 entries and two entries out of
    /// position.
    @Test func documentRefusalsCarryTheReasonCode() throws {
        let catalog: Curriculum = try Self.catalog()
        let text: String = String(decoding: catalog.encoded(), as: UTF8.self)
        #expect(Self.decodeRefusal(Data(text.utf8)) == nil)
        var inputs: [(String, Data, Failure)] = []
        let schemaTwo: String = text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2")
        inputs.append(("schema 2", Data(schemaTwo.utf8), .schema(2)))
        let zeros: String = String(repeating: "0", count: 64)
        inputs.append(("digest", Data(text.replacingOccurrences(of: catalog.digest, with: zeros).utf8), .digest))
        let seed: String = "\"000048bc147bed29\""
        try #require(text.contains(seed))
        inputs.append(("short seed", Data(text.replacingOccurrences(of: seed, with: "\"48bc147bed29\"").utf8),
                       .resource))
        inputs.append(("upper seed", Data(text.replacingOccurrences(of: seed, with: "\"000048BC147BED29\"").utf8),
                       .resource))
        inputs.append(("unreadable", Data("{\"schema\":1,\"entries\":[".utf8), .resource))
        try #require(text.contains("\"schema\":1,"))
        inputs.append(("no schema", Data(text.replacingOccurrences(of: "\"schema\":1,", with: "").utf8), .resource))
        inputs.append(("bootstrap", Data("{}\n".utf8), .resource))
        // W6: ww-001 without its contrast (the key and its object removed; every other byte kept).
        let first: Entry = try Self.storedEntry(0)
        let contrast: Curriculum.StoredContrast = Curriculum.StoredContrast(
            move: Curriculum.StoredMove(first.contrast.move, level: first.level),
            reason: first.contrast.reason.canonicalText)
        let contrastText: String = "\"contrast\":"
            + String(decoding: try CanonicalJSON.encoder.encode(contrast), as: UTF8.self) + ","
        let firstText: String = try Self.entryText(catalog, index: 0)
        try #require(firstText.contains(contrastText), "ww-001 has no \(contrastText)")
        let withoutContrast: String = firstText.replacingOccurrences(of: contrastText, with: "")
        inputs.append(("W6 no contrast", Data(text.replacingOccurrences(of: firstText, with: withoutContrast).utf8),
                       .resource))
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
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
        }
    }

    /// Every per-entry and catalog check refuses its tampered copy as `resource`; each copy differs from its
    /// untampered sibling, rebuilt by the same path without the edit, only in the intended field of the intended
    /// entry and in the recomputed digest; the sibling decodes.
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
            #expect(tamper.tampered != tamper.sibling, "\(label): the sibling is the copy")
            let diff: (document: [String], entries: [Int], fields: [String]) = try Self.differingKeys(
                tamper.sibling, tamper.tampered, index: tamper.index)
            #expect(diff.entries == [tamper.index], "\(label): entries \(diff.entries) differ")
            #expect(diff.fields == [tamper.field], "\(label): fields \(diff.fields) differ")
            for key in diff.document { #expect(key == "digest", "\(label): document key \(key) differs") }
            let copied: [String: Any] = try Self.object(tamper.tampered)
            let siblingObject: [String: Any] = try Self.object(tamper.sibling)
            let copiedDigest: String? = copied["digest"] as? String
            let siblingDigest: String? = siblingObject["digest"] as? String
            #expect(copiedDigest != nil && siblingDigest != nil, "\(label)")
            let recomputed: Bool = Self.digestFields.contains(tamper.field) && !tamper.staleDigest
            #expect((copiedDigest != siblingDigest) == recomputed, "\(label): digest")
            let found: Failure? = Self.decodeRefusal(tamper.tampered)
            #expect(found == .resource, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
            let sibling: Failure? = Self.decodeRefusal(tamper.sibling)
            #expect(sibling == nil, "\(label): the untampered sibling is refused \(String(describing: sibling))")
        }
    }

    /// The stored-text helpers on ww-001 (one anchored dial) and ww-002 (one locked glider): rows parse only as a
    /// source's canonical id with a legal kind and value; a contrast must be the failing judgement and the first
    /// listed move; rows round trip through the stored form.
    @Test func storedTextRoundTrips() throws {
        let dial: Entry = try Self.storedEntry(0)
        let glider: Entry = try Self.storedEntry(1)
        let dialLevel: Level = dial.level
        let gliderLevel: Level = glider.level
        #expect(Curriculum.move(source: "s0", kind: "turn", value: 1, level: dialLevel) == X.turn(0, 1))
        #expect(Curriculum.move(source: "s0", kind: "turn", value: -1, level: dialLevel) == X.turn(0, -1))
        #expect(Curriculum.move(source: "s0", kind: "move", value: 4, level: gliderLevel) == X.step(0, 4))
        var refused: [(String, String, Int, Level)] = []
        refused.append(("s0", "move", 0, dialLevel))
        refused.append(("s0", "turn", 1, gliderLevel))
        refused.append(("s0", "move", 6, gliderLevel))
        refused.append(("s0", "move", -1, gliderLevel))
        refused.append(("s0", "turn", 0, dialLevel))
        refused.append(("s0", "turn", 2, dialLevel))
        refused.append(("s1", "turn", 1, dialLevel))
        refused.append(("s00", "turn", 1, dialLevel))
        refused.append(("S0", "turn", 1, dialLevel))
        refused.append(("", "turn", 1, dialLevel))
        refused.append(("s0 ", "turn", 1, dialLevel))
        refused.append(("s0", "Turn", 1, dialLevel))
        refused.append(("s0", "", 1, dialLevel))
        for (source, kind, value, level) in refused {
            #expect(Curriculum.move(source: source, kind: kind, value: value, level: level) == nil,
                    "\(source) \(kind) \(value) on \(level.id)")
        }
        let down: WeaveMove = X.turn(0, -1)
        let row: Curriculum.StoredMove = Curriculum.StoredMove(down, level: dialLevel)
        let bytes: Data = try CanonicalJSON.data(row)
        #expect(String(decoding: bytes, as: UTF8.self) == "[\"s0\",\"turn\",-1]\n")
        let back: Curriculum.StoredMove = try JSONDecoder().decode(Curriculum.StoredMove.self, from: bytes)
        #expect(back.value(level: dialLevel) == down)
        let step: Curriculum.StoredMove = Curriculum.StoredMove(X.step(0, 3), level: gliderLevel)
        #expect(String(decoding: try CanonicalJSON.data(step), as: UTF8.self) == "[\"s0\",\"move\",3]\n")
        var malformed: [String] = []
        malformed.append("[\"s0\",\"turn\"]")
        malformed.append("[\"s0\",\"turn\",1,1]")
        malformed.append("[\"s0\",1,1]")
        malformed.append("{\"source\":\"s0\"}")
        for text in malformed {
            let decoded: Curriculum.StoredMove? = try? JSONDecoder().decode(Curriculum.StoredMove.self,
                                                                             from: Data(text.utf8))
            #expect(decoded == nil, "\(text)")
        }
        let target: StoredTargetCheck = StoredTargetCheck(dial.target)
        #expect(target.roundTrips, "the stored target does not round trip")

        let judgement: WeaveJudgement = dial.contrast.reason
        let text: String = judgement.canonicalText
        #expect(text == "unwoven:0,1:")
        let found: WeaveContrast? = Curriculum.contrast(move: X.turn(0, 1), reason: text, target: dial.target,
                                                        level: dialLevel)
        #expect(found == dial.contrast)
        var reasons: [String] = ["", "woven", "impossible", "unwoven", "unwoven:0:", text + " ", " " + text]
        reasons.append(text.uppercased())
        for reason in reasons {
            #expect(Curriculum.contrast(move: X.turn(0, 1), reason: reason, target: dial.target,
                                        level: dialLevel) == nil, "\(reason)")
        }
        // A legal move with its own judgement that is not the first listed move (W4), and moves the field refuses.
        let backState: WeaveState = try #require(Field.applied(dialLevel, dial.target, X.turn(0, -1)))
        let backText: String = Field.physicalJudge(dialLevel, backState).canonicalText
        #expect(Curriculum.contrast(move: X.turn(0, -1), reason: backText, target: dial.target,
                                    level: dialLevel) == nil)
        #expect(Curriculum.contrast(move: X.step(0, 0), reason: text, target: dial.target, level: dialLevel) == nil)
        #expect(Curriculum.contrast(move: X.turn(1, 1), reason: text, target: dial.target, level: dialLevel) == nil)
        // Pair swaps: none for one source; two gliders of equal phase swap; a locked pair of different phases
        // does not; an anchored source never swaps.
        #expect(!Curriculum.hasLegalPairSwap(dialLevel, target: dial.target))
        let lattice: [Int] = [4, 3, 1]
        let gliders: Level = try Level(id: "ww-pair", size: lattice, wavelength: 12,
                                       sourceCells: [[0, 0, 0], [3, 2, 0]], sourcePhases: [2, 2], locked: [0, 1],
                                       targetCells: [[1, 1, 0]], budget: 5)
        #expect(Curriculum.hasLegalPairSwap(gliders, target: gliders.startState))
        let apart: Level = try Level(id: "ww-pair", size: lattice, wavelength: 12,
                                     sourceCells: [[0, 0, 0], [3, 2, 0]], sourcePhases: [2, 5], locked: [0, 1],
                                     targetCells: [[1, 1, 0]], budget: 5)
        #expect(!Curriculum.hasLegalPairSwap(apart, target: apart.startState))
        let free: Level = try Level(id: "ww-pair", size: lattice, wavelength: 12,
                                    sourceCells: [[0, 0, 0], [3, 2, 0]], sourcePhases: [2, 5],
                                    targetCells: [[1, 1, 0]], budget: 5)
        #expect(Curriculum.hasLegalPairSwap(free, target: free.startState))
        let anchoredPair: Level = try Level(id: "ww-pair", size: lattice, wavelength: 12,
                                            sourceCells: [[0, 0, 0], [3, 2, 0]], sourcePhases: [2, 2],
                                            anchored: [1], targetCells: [[1, 1, 0]], budget: 5)
        #expect(!Curriculum.hasLegalPairSwap(anchoredPair, target: anchoredPair.startState))
    }

    /// The stored target of a state, encoded and decoded back.
    struct StoredTargetCheck {
        let roundTrips: Bool

        init(_ state: WeaveState) {
            let stored: Curriculum.StoredTarget = Curriculum.StoredTarget(state)
            guard let data = try? CanonicalJSON.data(stored),
                  let back = try? JSONDecoder().decode(Curriculum.StoredTarget.self, from: data) else {
                roundTrips = false
                return
            }
            roundTrips = back.state == state && back == stored
        }
    }
}
