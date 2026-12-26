// PendulumTimeglassCurriculumTests — feature R03-G19-03 T-R03G1903-006, 009, 013, 014, 018 (agent B)
// (FR-R03G1903-001 … 012; SC-R03G1903-001 … 007, 009; spec Q1 … Q9 and the clarify session; research D10 … D16;
// contracts/curriculum.md). The catalog under test is the bundled resource (`PendulumTimeglassCurriculum.load()`,
// decoded once per process): 100 entries, 20 per band in band order, ids pt-001 … pt-100, world index / 10 + 1 and
// tier = world; every witness verifies with `PendulumTimeglassReplay.verify` and its actions (the toggles, then the
// `.commit(tick:)` that `actions(for:in:)` appends) played through `PendulumTimeglassPlay.apply(_:)` end `solved` at
// the target with moveCount = moves.count ≤ budget = moveCount + slack ≤ 40; palettes and variety equal the
// compiler's `LevelVarietyPlanner` plan. The resource is the catalog `writeCurriculum` wrote (65,804 bytes; the
// bootstrap `{}` it replaced was only ever read by the host-bootstrap run, which skipped this suite).
//
// Recompilation: every band is compiled once per process (a shared static per band, `Compiler.compileBand`, printing
// `PROBE curriculum-compile-seconds <s> band <b>`; no time assertion), one parameterized case per band, each encoding
// byte for byte equal to the stored band; slot 2 of every band also runs `Compiler.compileSlot` with the seen set the
// filler holds there (`Compiler.seenKeys(of:)` of the band's 2 authored entries) and equals the stored entry after
// `Compiler.placed` (except index, id, world, tier, palette and variety).
//
// Uniqueness (one case per band): the solver re-finds the stored witness (one synchronizing schedule, the stored
// target, moves, work and contrast) with a certificate `PendulumTimeglassReplay.verifyCertificate` re-checks to 1;
// the plain count (`TimeglassSolverFixtures.plainCount`, the plain judgement over every schedule, at most 32,768) is
// 1; the plain breadth-first depth (`plainNearestDepth`) equals the move count; `PuzzleValidator.certify`
// (uniqueness `.goal`, `FairnessBudget(minLength: 1, maxLength: moveCount, maxBranching: 32, nodeBudget:
// FairnessBudget.maxNodes)`) is valid with one solved state and shortest = moveCount; for the entry's recipe
// (`Compiler.recipe(of:)`) the hidden schedule synchronizes at a window tick, `draftPositions` equals the run's
// positions and `TimeglassFixtures.plainPositions` (SC-R03G1903-009), `draftJudge` equals `physicalJudge` for the
// target and the start, `goal`, `values` and `schedule(_:values:)` equal the run's, `firstToggle` is the target's
// first listed toggle; the rows are exactly the (free pendulum, slot) entries where start and target differ, in run
// order (moves = Hamming distance), at most the band's walk upper bound. 100 distinct "pt-key" fingerprints, stored
// fingerprints and geometry keys. Authored 7 and its mirrored, relisted and both copies (`TimeglassCompilerFixtures`,
// lead-scripts/g1903 `dup.py`) share one geometry key, have four "pt-key" fingerprints, 1 solution and 4 moves each;
// each is refused `untaught` in band index 2 (the idea gate runs before the duplicate check) and `duplicate` in band
// index 3 with a seen set holding authored 7's keys.
//
// Teaching: the first 2 entries of each band are the authored recipes in order with idea and note, moves 2, 2, 2, 2,
// 3, 3, 4, 4, 9, 6, budgets 6, 6, 6, 6, 6, 6, 7, 7, 11, 8, the spec's witnesses, contrasts, work and certificate
// sizes, 0 repairs, slot = position and attempt 0; no level uses an idea before its band; generated move counts never
// decrease within a band and the medians of the 18 generated levels rise strictly.
//
// Resource: its digest equals the pinned 1a6bfd92… (pinned once the writing run and two host runs agreed; the test
// prints `PROBE curriculum-digest <value>`, never uses `TimeglassFixtures.checkPin` for the digest); hard model values
// through `TimeglassFixtures.checkPin`: authored 1's "pt-key" fingerprint begins d0348ab8d7025097552e, authored 7's
// f7543b6da48172052fc4, pt-001's stored fingerprint 98291b89a05141fc915f and its line ends " 2 0|0"; the 10 authored
// digest lines equal the model's (they hold no draw); model values of generated levels (pt-003's line start, pt-100's
// line end, the slot-2 attempts, the model digest) are printed as `PROBE curriculum-model …`, not asserted; the file is
// the canonical encoding of what it decodes to; band index 0 compiles to equal bytes twice; the seed + 1 changes a
// generated band-0 level and none of its authored ones; seeds 0 and UInt64.max compile band index 0. Refusals carry
// "r3-g19.curriculum": manifest, shape and recipe refusals in the check order, the small manifest with the exhausted
// shape fails `compile` with `.exhausted` and no partial catalog, the cx-slot recipe as an authored level is refused
// `ambiguous`, and the 36 stored-form tampers of D1 … D17 (the spec's 30 of SC-R03G1903-007, P1 … P6 among them, and
// six more) each refuse its copy with the stated case, the copy differing from an untampered sibling, rebuilt by the
// same path, only in the intended field (and the recomputed digest); the sibling decodes. Explicit types, plain loops
// (no nested literals), typed throws through `Result`; no `catch let … as`; no wall-clock assertion.
//
// Compiler internals used (each in the contract's internal list): `Compiler.recipe(of:)`, `Compiler.seenKeys(of:)`
// (`[String]`), `Compiler.checkAuthored(_:index:band:seen:)` (inout `Set<String>`, returns `Accepted` with
// `repairs`), `Compiler.placed(_:manifest:index:)`, `Compiler.varieties(_:)`, `Compiler.draftPositions(pivots:
// amplitudes:offsets:directions:loop:schedule:through:)` (`[[Int]]?`), `Compiler.draftJudge(_:_:)`,
// `Compiler.goal(_:)` and `Compiler.values(_:_:)` (`[Int]?`), `Compiler.schedule(_:values:)`,
// `Compiler.firstToggle(_:)`; agent A's `TimeglassCompilerFixtures` (`smallShapes`, `smallManifest(shapes:authored:)`,
// `exhaustedShape`, `cxSlotRecipe`, `mirrored(_:)`, `relisted(_:)`), each used in one adapter below so a rename is one
// line. Numbers marked `// MODEL:` come from lead-scripts/g1903 (`authored.json`, `dup.json`, `catalog.json`,
// `digest-lines.txt`).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

@Suite struct PendulumTimeglassCurriculumTests {
    typealias Curriculum = PendulumTimeglassCurriculum
    typealias Manifest = TimeglassCurriculumManifest
    typealias Compiler = PendulumTimeglassCompiler
    typealias Level = PendulumTimeglassLevel
    typealias Entry = TimeglassCurriculumEntry
    typealias Recipe = TimeglassRecipe
    typealias Shape = TimeglassBandShape
    typealias Puzzle = PendulumTimeglassPuzzle
    typealias Replay = PendulumTimeglassReplay
    typealias Run = PendulumTimeglassRun
    typealias Play = PendulumTimeglassPlay
    typealias Failure = TimeglassCurriculumError
    typealias X = TimeglassSolverFixtures
    typealias F = TimeglassFixtures

    /// The pinned catalog digest (spec Q9): the `resource-write` value, equal to the model's, after two agreeing runs.
    static let pinnedDigest: String = "1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b"
    /// The model's catalog digest (printed beside the Swift value, never a pin). // MODEL: catalog.json summary.
    static let modelDigest: String = "1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b"
    /// The reason code of every curriculum refusal.
    static let reasonCode: String = "r3-g19.curriculum"
    /// The authored ideas in written order (spec "Ideas").
    static let authoredIdeas: [TimeglassIdea] = [
        .hold, .release, .lock, .dodge, .duet, .window, .trio, .reach, .quartet, .cycle,
    ]
    /// The authored levels' fewest toggles (spec "Authored recipes").
    static let authoredMoves: [Int] = [2, 2, 2, 2, 3, 3, 4, 4, 9, 6]
    /// The authored levels' budgets (spec "Authored recipes").
    static let authoredBudgets: [Int] = [6, 6, 6, 6, 6, 6, 7, 7, 11, 8]
    /// The authored levels' slack (budget − moves).
    static let authoredSlack: [Int] = [4, 4, 4, 4, 3, 3, 3, 3, 2, 2]
    /// The authored levels' solver work (spec "Authored recipes").
    static let authoredWork: [Int] = [7, 7, 31, 15, 29, 91, 31, 151, 181, 125]
    /// The authored levels' certificate entries (spec "Authored recipes").
    static let authoredCertificates: [Int] = [4, 4, 16, 8, 15, 46, 16, 76, 91, 63]
    /// The contrast of each authored level as "p<k> s<slot> <judgement>" (spec "Authored recipes").
    static let authoredContrasts: [String] = [
        "p0 s0 unsynced", "p0 s0 unsynced", "p0 s0 unsynced", "p0 s0 unsynced", "p0 s0 contact:10:0,1",
        "p0 s0 unsynced", "p2 s0 contact:3:1,2", "p1 s0 contact:1:1,2", "p0 s0 unsynced", "p0 s0 unsynced",
    ]
    /// The 10 teaching notes verbatim (spec "Authored recipes").
    static let authoredNotes: [String] = [
        "A hold makes the pendulum wait one tick in its slot, every time round.",
        "Release a hold and the pendulum swings on toward its mark.",
        "A locked pendulum keeps its holds: time the free one around it.",
        "Bobs may never touch or pass through each other before the alignment.",
        "Two free pendulums: both shadows must land on their marks at once.",
        "The target window spans several ticks; the first aligned tick counts.",
        "Three shadows, one moment: every bob on its mark together.",
        "A wide swing takes longer to come back: count its ticks.",
        "Four pendulums share the line; one of them is locked.",
        "A five-slot loop: each hold repeats every five ticks.",
    ]
    /// The 0-based band in which each idea is introduced (spec "Ideas").
    static let introductionBand: [TimeglassIdea: Int] = [
        .hold: 0, .release: 0, .lock: 1, .dodge: 1, .duet: 2, .window: 2, .trio: 3, .reach: 3, .quartet: 4,
        .cycle: 4,
    ]
    /// The standard seed: the archive's first-row seed `0a0fb0d53eea` (spec Q6).
    static let standardSeed: UInt64 = 0x0000_0a0f_b0d5_3eea
    /// The generated slot recompiled through `compileSlot` in each band.
    static let checkedSlot: Int = 2
    /// The largest level budget: 40.
    static let budgetCap: Int = 40
    /// The authored move range: 1 … 12.
    static let authoredMoveRange: ClosedRange<Int> = 1...12
    /// The most repair rounds a stored entry may carry (P5).
    static let maxRepairs: Int = 8
    /// The catalog index of authored 7 (pt-061, band index 3, position 0).
    static let authoredSevenIndex: Int = 60

    // MARK: Agent A's fixtures (one line each)

    /// The research small manifest with `shapes` and `authored` (agent A's `TimeglassCompilerFixtures`).
    static func smallManifest(shapes: [Shape], authored: [Recipe]) -> Manifest {
        TimeglassCompilerFixtures.smallManifest(shapes: shapes, authored: authored)
    }

    /// The small manifest's band shapes (agent A's `TimeglassCompilerFixtures`).
    static func smallShapes() -> [Shape] {
        TimeglassCompilerFixtures.smallShapes
    }

    /// The exhausted shape (agent A's `TimeglassCompilerFixtures`).
    static func exhaustedShape() -> Shape {
        TimeglassCompilerFixtures.exhaustedShape
    }

    /// Counterexample 1 (r03-g19-cx-slot) as a recipe with start "0|0|-", slack 4, idea `hold` (agent A's
    /// `TimeglassCompilerFixtures`).
    static func cxSlotRecipe() -> Recipe {
        TimeglassCompilerFixtures.cxSlotRecipe
    }

    /// The line mirror of `recipe` (agent A's `TimeglassCompilerFixtures`, as `dup.py`).
    static func mirrored(_ recipe: Recipe) -> Recipe {
        TimeglassCompilerFixtures.mirrored(recipe)
    }

    /// `recipe` with its pendulums listed in reverse order (agent A's `TimeglassCompilerFixtures`, as `dup.py`).
    static func relisted(_ recipe: Recipe) -> Recipe {
        TimeglassCompilerFixtures.relisted(recipe)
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
    /// `PROBE curriculum-compile-seconds <s> band <band>` (measured, never asserted).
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

    /// The id of catalog index `index`: "pt-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "pt", index: index)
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

    /// The "pt-key" level of `recipe` at budget 40 (the compiler's duplicate level).
    static func keyLevel(_ recipe: Recipe) throws -> Level {
        try Compiler.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
    }

    /// The fingerprint of the "pt-key" level of `recipe` at budget 40.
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

    /// The schedule of `holds` (one list per slot).
    static func schedule(_ holds: [[Int]]) -> TimeglassSchedule {
        F.schedule(holds)
    }

    /// The first `count` characters of `text`.
    static func prefix(_ text: String, _ count: Int) -> String {
        String(text.prefix(count))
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

    /// The solved witness of `level` from `start` (default the level's start; nil unless `solved`; any other result
    /// is recorded as an issue).
    static func solved(_ level: Level, start: TimeglassSchedule? = nil) throws -> TimeglassWitness? {
        let result: TimeglassSolverResult = try PendulumTimeglassSolver.solve(level, start: start,
                                                                              budget: Compiler.workBudget)
        switch result {
        case .solved(let found):
            return found
        case .trivial, .unsolvable, .undecided:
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
    static func refusal(shapes: [Shape], authored: [Recipe], id: String = "pendulum-timeglass") -> Failure? {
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
    static func reshaped(_ shape: Shape, name: String? = nil, patterns: [[TimeglassRole]]? = nil,
                         loops: [Int]? = nil, amplitudes: ClosedRange<Int>? = nil, overlap: ClosedRange<Int>? = nil,
                         margin: ClosedRange<Int>? = nil, ticks: ClosedRange<Int>? = nil,
                         before: ClosedRange<Int>? = nil, after: ClosedRange<Int>? = nil, mostLocked: Int? = nil,
                         walk: ClosedRange<Int>? = nil, moves: ClosedRange<Int>? = nil, slack: Int? = nil,
                         attempts: Int? = nil) -> Shape {
        Shape(name: name ?? shape.name, patterns: patterns ?? shape.patterns, loops: loops ?? shape.loops,
              amplitudes: amplitudes ?? shape.amplitudes, overlap: overlap ?? shape.overlap,
              margin: margin ?? shape.margin, ticks: ticks ?? shape.ticks, before: before ?? shape.before,
              after: after ?? shape.after, mostLocked: mostLocked ?? shape.mostLocked, walk: walk ?? shape.walk,
              moves: moves ?? shape.moves, slack: slack ?? shape.slack, ideas: shape.ideas,
              attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: Recipe, width: Int? = nil, locked: [Int]? = nil,
                        hidden: TimeglassSchedule? = nil, start: TimeglassSchedule? = nil, slack: Int? = nil,
                        idea: TimeglassIdea?? = nil, note: String?? = nil) -> Recipe {
        Recipe(width: width ?? recipe.width, pivots: recipe.pivots, amplitudes: recipe.amplitudes,
               offsets: recipe.offsets, directions: recipe.directions, marks: recipe.marks, loop: recipe.loop,
               window: recipe.window, locked: locked ?? recipe.locked, hidden: hidden ?? recipe.hidden,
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

    /// The number of entries (free pendulum, slot) in which `left` and `right` differ on `level`, by the plain
    /// hold-bit vectors (`TimeglassSolverFixtures.values`).
    static func hamming(_ level: Level, _ left: TimeglassSchedule, _ right: TimeglassSchedule) -> Int {
        let a: [Int] = X.values(level, left)
        let b: [Int] = X.values(level, right)
        var count: Int = 0
        for index in 0..<min(a.count, b.count) where a[index] != b[index] { count += 1 }
        return count
    }

    // MARK: Standard manifest (T-R03G1903-006, 015)

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "pendulum-timeglass")
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.standardSeed == Self.standardSeed)
        #expect(CurriculumText.seedHex(standard.seed) == "00000a0fb0d53eea")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "PendulumTimeglassCurriculum")
        #expect(Curriculum.idPrefix == "pt")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(Manifest.keyID == "pt-key")
        #expect(Manifest.keyBudget == 40)
        #expect(Manifest.moveBounds == 1...12)
        #expect(Manifest.slackBounds == 0...10)
        #expect(Failure.resource.reasonCode == Self.reasonCode)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        #expect(standard.authored == Manifest.standardAuthored)
        #expect(standard.shapes == Manifest.standardShapes)
        #expect(TimeglassRole.free.rawValue == "f" && TimeglassRole.locked.rawValue == "l")
        #expect(TimeglassRole.locked.isLocked && !TimeglassRole.free.isLocked)
        #expect(TimeglassIdea.allCases.count == 10)
        // The spec's band table.
        let names: [String] = ["first-swing", "held-neighbour", "two-hands", "three-shadows", "full-timeglass"]
        var patterns: [[String]] = []
        patterns.append(["f"])
        patterns.append(["fl", "lf"])
        patterns.append(["ff"])
        patterns.append(["fff", "ffl", "flf", "lff"])
        patterns.append(["fff", "fffl", "fflf", "flff", "lfff"])
        let loops: [[Int]] = [[2, 3], [3, 4], [3, 4], [3, 4], [4, 5]]
        let amplitudes: [ClosedRange<Int>] = [1...2, 1...2, 1...2, 2...3, 2...3]
        let overlap: [ClosedRange<Int>] = [0...0, 1...2, 1...2, 1...2, 1...2]
        let margin: [ClosedRange<Int>] = [0...2, 0...1, 0...1, 0...1, 0...1]
        let ticks: [ClosedRange<Int>] = [3...10, 4...12, 4...10, 4...10, 5...9]
        let before: [ClosedRange<Int>] = [0...0, 0...0, 0...1, 0...1, 0...1]
        let after: [ClosedRange<Int>] = [0...0, 0...0, 0...1, 0...1, 0...1]
        let mostLocked: [Int] = [0, 1, 0, 2, 2]
        let walk: [ClosedRange<Int>] = [1...2, 2...4, 3...5, 4...7, 6...9]
        let moves: [ClosedRange<Int>] = [1...2, 2...4, 3...5, 4...7, 6...9]
        let slack: [Int] = [4, 4, 3, 3, 2]
        for band in 0..<standard.shapes.count {
            let shape: Shape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            var letters: [String] = []
            for pattern in shape.patterns {
                var text: String = ""
                for role in pattern { text += role.rawValue }
                letters.append(text)
            }
            #expect(letters == patterns[band], "band \(band)")
            #expect(shape.loops == loops[band], "band \(band)")
            #expect(shape.amplitudes == amplitudes[band], "band \(band)")
            #expect(shape.overlap == overlap[band], "band \(band)")
            #expect(shape.margin == margin[band], "band \(band)")
            #expect(shape.ticks == ticks[band], "band \(band)")
            #expect(shape.before == before[band], "band \(band)")
            #expect(shape.after == after[band], "band \(band)")
            #expect(shape.mostLocked == mostLocked[band], "band \(band)")
            #expect(shape.walk == walk[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 2_000, "band \(band)")
            #expect(shape.moves.upperBound + shape.slack <= Self.budgetCap, "band \(band)")
            // The window bounds of spec §Input schema.
            #expect(shape.before.upperBound <= shape.ticks.lowerBound, "band \(band)")
            #expect(shape.ticks.upperBound + shape.after.upperBound <= 120, "band \(band)")
            var expected: Set<TimeglassIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
            #expect(Manifest.standardIdeas[band] == expected, "band \(band)")
        }
        var ideas: [TimeglassIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [TimeglassIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: Recipe = standard.authored[index]
            let label: String = "authored \(index + 1)"
            #expect(recipe.note == Self.authoredNotes[index], "\(label)")
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.locked == recipe.locked.sorted(), "\(label)")
            #expect(recipe.start != recipe.hidden, "\(label)")
            #expect(recipe.hidden.holds.count == recipe.loop && recipe.start.holds.count == recipe.loop, "\(label)")
            #expect(recipe.window.count == 2, "\(label)")
            #expect(recipe.slack == Self.authoredSlack[index], "\(label)")
            #expect(recipe.slack == Self.authoredBudgets[index] - Self.authoredMoves[index], "\(label)")
            let count: Int = recipe.pivots.count
            #expect(recipe.amplitudes.count == count && recipe.offsets.count == count, "\(label)")
            #expect(recipe.directions.count == count && recipe.marks.count == count, "\(label)")
            for pendulum in recipe.locked {
                for slot in 0..<recipe.loop {
                    #expect(recipe.hidden.holds[slot].contains(pendulum) == recipe.start.holds[slot].contains(pendulum),
                            "\(label) locked p\(pendulum) slot \(slot)")
                }
            }
        }
    }

    // MARK: Catalog (SC-001; T-R03G1903-006)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "pendulum-timeglass")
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
            #expect(level.startSchedule != entry.target, "\(level.id)")
            #expect(level.horizon == level.window[1], "\(level.id)")
            #expect((0...Self.maxRepairs).contains(entry.repairs), "\(level.id)")
            #expect(Puzzle(level: level).isBoard(entry.target), "\(level.id)")
            if entry.authored {
                #expect(entry.slot == position, "\(level.id) slot \(entry.slot)")
                #expect(entry.attempt == 0, "\(level.id)")
                #expect(entry.repairs == 0, "\(level.id)")
            } else {
                let shape: Shape = Manifest.standard.shapes[entry.band]
                #expect((0..<shape.attempts).contains(entry.attempt), "\(level.id) attempt \(entry.attempt)")
                #expect(shape.loops.contains(level.loop), "\(level.id) loop \(level.loop)")
                var roles: [TimeglassRole] = []
                for pendulum in 0..<level.pendulumCount {
                    #expect(shape.amplitudes.contains(level.amplitudes[pendulum]), "\(level.id) p\(pendulum)")
                    roles.append(level.locked.contains(pendulum) ? .locked : .free)
                }
                // The repair may lock pendulums of a drawn pattern, up to the band's most locked.
                #expect(level.locked.count <= shape.mostLocked, "\(level.id) locked \(level.locked)")
                var matches: Bool = false
                for pattern in shape.patterns where pattern.count == roles.count {
                    var fits: Bool = true
                    for k in 0..<roles.count where pattern[k] == .locked && roles[k] != .locked { fits = false }
                    if fits { matches = true }
                }
                #expect(matches, "\(level.id) roles \(roles)")
            }
        }
        // Every generated slot 2 … 19 of a band appears exactly once.
        for band in 0..<Manifest.bandCount {
            var slots: [Int] = []
            for entry in try Self.storedBand(band) where !entry.authored { slots.append(entry.slot) }
            let expected: [Int] = Array(Manifest.authoredPerBand..<Manifest.perBand)
            #expect(slots.sorted() == expected, "band \(band) slots \(slots)")
        }
        #expect(Self.levelID(0) == "pt-001")
        #expect(Self.levelID(99) == "pt-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1903-001: every witness verifies; its actions replay through the public play to `solved` at the target
    /// with moveCount = moves.count ≤ budget ≤ 40; the contrast breaks the synchronization with the stored judgement;
    /// moves lie in the band's range (authored: 1 … 12).
    @Test func witnessesVerifyAndReplay() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let level: Level = entry.level
            let id: String = level.id
            let witness: TimeglassWitness = Curriculum.witness(entry)
            #expect(Replay.verify(level, witness: witness), "\(id)")
            if entry.authored {
                #expect(Self.authoredMoveRange.contains(entry.moveCount), "\(id)")
            } else {
                #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
            }
            var play: Play = Play(level: level)
            let actions: [PendulumTimeglassAction] = Replay.actions(for: witness, in: level)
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
            #expect(play.schedule == entry.target, "\(id)")
            #expect(play.edits == entry.moveCount, "\(id)")
            #expect(play.edits <= level.budget && level.budget <= Self.budgetCap, "\(id)")

            let moved: TimeglassSchedule = try #require(Run.applied(level, entry.target, entry.contrast.move), "\(id)")
            let judgement: TimeglassJudgement = Run.physicalJudge(level, moved)
            if case .synced = judgement { Issue.record("\(id): the contrast still synchronizes") }
            #expect(judgement == entry.contrast.reason, "\(id)")
        }
    }

    // MARK: Variety (FR-011; T-R03G1903-006)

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

    // MARK: Uniqueness (SC-002, SC-009; T-R03G1903-013)

    /// Band `band` against the solver: each level solved with exactly one synchronizing schedule, the stored target,
    /// moves, work and contrast; the certificate re-checks to 1; the recipe's level-free helpers agree with the run;
    /// the rows are the start-to-target differences (moves = Hamming distance).
    @Test(arguments: 0..<5) func bandIsUniqueAndProven(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            let found: TimeglassWitness = try #require(try Self.solved(level), "\(id)")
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
            // The hidden schedule synchronizes at a window tick h.
            let judged: TimeglassJudgement = Run.physicalJudge(level, entry.target)
            guard case .synced(let tick) = judged else {
                Issue.record("\(id): the target reads \(judged.canonicalText)")
                continue
            }
            #expect(level.window[0] <= tick && tick <= level.window[1], "\(id) synced at \(tick)")
            // Moves = Hamming distance; the rows are the differing entries in run order.
            let start: TimeglassSchedule = level.startSchedule
            #expect(entry.moveCount == Self.hamming(level, start, entry.target), "\(id)")
            #expect(entry.moves == Curriculum.differences(level, from: start, to: entry.target), "\(id)")
            // The contrast is the target's first listed toggle with its judgement.
            let first: TimeglassToggle? = Puzzle(level: level).moves(in: entry.target).first
            #expect(entry.contrast.move == first, "\(id): contrast")
            // The recipe's level-free helpers (SC-R03G1903-009).
            let made: Recipe = Compiler.recipe(of: entry)
            #expect(made.hidden == entry.target, "\(id)")
            #expect(made.start == start, "\(id)")
            let horizon: Int = level.window[1]
            let drafted: [[Int]]? = Compiler.draftPositions(
                pivots: made.pivots, amplitudes: made.amplitudes, offsets: made.offsets, directions: made.directions,
                loop: made.loop, schedule: made.hidden, through: horizon)
            let runRows: [[Int]] = Run.positions(level, entry.target)
            #expect(drafted == runRows, "\(id): draftPositions differs from the run")
            #expect(drafted == F.plainPositions(level, entry.target), "\(id): draftPositions differs from plain")
            #expect(Compiler.draftJudge(made, entry.target) == judged, "\(id): draftJudge of the target")
            #expect(Compiler.draftJudge(made, start) == Run.physicalJudge(level, start), "\(id): draftJudge start")
            let goal: [Int] = X.values(level, entry.target)
            #expect(Compiler.goal(made) == goal, "\(id): goal")
            #expect(Compiler.values(made, start) == X.values(level, start), "\(id): values of the start")
            #expect(Compiler.schedule(made, values: goal) == Run.schedule(level, values: goal), "\(id): schedule")
            #expect(Compiler.schedule(made, values: goal) == entry.target, "\(id): schedule of the goal")
            #expect(Compiler.firstToggle(made) == Run.moves(level, entry.target).first, "\(id): firstToggle")
            print("PROBE curriculum-proof \(id) work \(found.work) certificate \(certificate.entries.count)")
        }
    }

    /// The plain oracles agree: the plain count of synchronizing schedules is 1 (at most 32,768 schedules), the plain
    /// breadth-first depth equals the move count, and `PuzzleValidator.certify` (uniqueness `.goal`) is valid with
    /// one solved state and shortest = moveCount.
    @Test(arguments: 0..<5) func plainOraclesAndCertifyAgree(band: Int) throws {
        for entry in try Self.storedBand(band) {
            let level: Level = entry.level
            let id: String = level.id
            try #require(X.scheduleCount(level) <= 32_768, "\(id) has \(X.scheduleCount(level)) schedules")
            #expect(X.plainCount(level) == 1, "\(id): plain count")
            #expect(F.plainJudge(level, entry.target).hasPrefix("synced:"), "\(id)")
            let depth: Int? = X.plainNearestDepth(level)
            #expect(depth == Optional(entry.moveCount), "\(id): plain depth \(String(describing: depth))")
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

    // MARK: Authored 7 and its copies (SC-003; spec Q5; lead-scripts/g1903 dup.py)

    /// One copy of authored 7 with the model's "pt-key" fingerprint prefix (printed beside the Swift value).
    struct ModelCopy {
        let name: String
        let recipe: Recipe
        let prefix: String
    }

    /// Authored 7 and its three copies (mirrored, relisted, both = relisted(mirrored)) with the model's fingerprint
    /// prefixes. // MODEL: authored.json "keyfp" of authored 7, dup.json "fp".
    static func authoredSevenCopies() -> [ModelCopy] {
        let base: Recipe = Manifest.standard.authored[6]
        var copies: [ModelCopy] = []
        copies.append(ModelCopy(name: "original", recipe: base, prefix: "f7543b6da48172052fc4"))
        copies.append(ModelCopy(name: "mirrored", recipe: Self.mirrored(base), prefix: "cafd9a1fbb09b4ecf932"))
        copies.append(ModelCopy(name: "relisted", recipe: Self.relisted(base), prefix: "082b43e4522a3ec411f9"))
        copies.append(ModelCopy(name: "both", recipe: Self.relisted(Self.mirrored(base)),
                                prefix: "b8c7ca9eff9cfc8dd8d9"))
        return copies
    }

    /// SC-R03G1903-003: authored 7 and its three copies have one geometry key, four pairwise different "pt-key"
    /// fingerprints, 1 solution and 4 moves each; with a seen set holding authored 7's keys (`Compiler.seenKeys(of:)`
    /// of pt-061) each is refused `untaught` in band index 2 (the idea gate runs before the duplicate check: each is
    /// both untaught and seen there) and `duplicate` in band index 3, and each passes in band index 3 with an empty
    /// seen set.
    @Test func authoredSevenCopiesShareTheKeyAndAreRefused() throws {
        let base: Recipe = Manifest.standard.authored[6]
        #expect(base.idea == .trio)
        let key: String = Compiler.geometryKey(base)
        let stored: Entry = try Self.storedEntry(Self.authoredSevenIndex)
        #expect(stored.idea == .trio)
        let held: Set<String> = Self.seenKeys([stored])
        #expect(held.contains(key), "seenKeys(of:) of authored 7 holds its geometry key")
        #expect(held.contains(try Self.keyFingerprint(base)), "seenKeys(of:) of authored 7 holds its fingerprint")

        var fingerprints: Set<String> = []
        for copy in Self.authoredSevenCopies() {
            let label: String = "\(copy.name) copy of authored 7"
            let made: Recipe = copy.recipe
            #expect(made.width == base.width && made.loop == base.loop, "\(label)")
            #expect(made.slack == base.slack, "\(label)")
            #expect(made.idea == base.idea, "\(label)")
            #expect(Compiler.geometryKey(made) == key, "\(label)")
            let fingerprint: String = try Self.keyFingerprint(made)
            print("PROBE curriculum-model authored-7 \(copy.name) \(Self.prefix(fingerprint, 20)) model \(copy.prefix)")
            fingerprints.insert(fingerprint)

            let level: Level = try Self.keyLevel(made)
            if case .synced = Run.physicalJudge(level, made.hidden) {} else {
                Issue.record("\(label): the hidden schedule does not synchronize")
            }
            let witness: TimeglassWitness = try #require(try Self.solved(level), "\(label)")
            #expect(witness.solutionCount == 1, "\(label)")
            #expect(witness.moveCount == 4, "\(label)")
            #expect(witness.target == made.hidden, "\(label)")

            let untaught: Failure? = Self.authoredRefusal(made, index: 6, band: 2, seen: held)
            #expect(untaught == .recipe(index: 6, reason: "untaught"), "\(label): \(String(describing: untaught))")
            let duplicate: Failure? = Self.authoredRefusal(made, index: 6, band: 3, seen: held)
            #expect(duplicate == .recipe(index: 6, reason: "duplicate"),
                    "\(label): \(String(describing: duplicate))")
            #expect(duplicate?.reasonCode == Self.reasonCode, "\(label)")
            let accepted: Failure? = Self.authoredRefusal(made, index: 6, band: 3, seen: [])
            #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        }
        #expect(fingerprints.count == 4)
        // Hard model value: the original's "pt-key" fingerprint.
        F.checkPin("authored 7 pt-key fingerprint", Self.prefix(try Self.keyFingerprint(base), 20),
                   "f7543b6da48172052fc4")
    }

    // MARK: Digest and resource (SC-004; T-R03G1903-009)

    /// The digest pin: the catalog's digest equals ``pinnedDigest`` (spec Q9). The value is printed (`PROBE
    /// curriculum-digest <value>`) beside the model's; a "RECORD" pin would only print and pass, which is why the
    /// helper is not `TimeglassFixtures.checkPin` (it records an Issue on "RECORD").
    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        print("PROBE curriculum-model digest \(Self.modelDigest) \(digest == Self.modelDigest ? "equal" : "differ")")
        #expect(digest.count == 64)
        if Self.pinnedDigest != "RECORD" {
            #expect(digest == Self.pinnedDigest)
        }
    }

    /// The model's digest lines of the 10 authored entries (catalog index, line); they hold no draw.
    /// // MODEL: digest-lines.txt (catalog.json "line").
    static func authoredModelLines() -> [(Int, String)] {
        var model: [(Int, String)] = []
        model.append((0, "98291b89a05141fc915f2d00d2c83ba7374382b74d688549255369b47133751a 2 0|0"))
        model.append((1, "567839c3598ca9ee37b8ddfc0ffc24cd8fdd88754f67bd2aac74d5153b584ca3 2 -|-"))
        model.append((20, "2acf49393ff6badb9fc18894cca048de9dcce1f20af8f8920f4618bc6a1c6858 2 0,1|0|0|0,1"))
        model.append((21, "e74b945be34c526a6a174794c222849ce0aa61681f16169b153867778a29236f 2 0|0,1|0"))
        model.append((40, "9763357a39b704741847669735958d91bd052dcded6c36cc5e78b7f068e494ab 3 -|1|1"))
        model.append((41, "8116dbd04db63cfbabdfb56b224edd7479a6f8e4cabf6bb2a66d8daf591cd6fa 3 0|0|0|0"))
        model.append((60, "37eb82c7931bd94f1a48012394bd83a513cd5b7a18ea7e970507f5a2ede6aee0 4 -|0|0|0"))
        let reach: String = "0490255455f4d6147823589c8c8928c62e1679d43beb56630c955d4500cb5cd9"
        model.append((61, reach + " 4 0,1,2|0,1,2|1,2|1,2"))
        let quartet: String = "1d133f4ed946cb1d9ebbfc0a04ad8aed9b3be6848169d838b64fbdb9684a4f7c"
        model.append((80, quartet + " 9 1,2|1,2,3|1,2|1,2,3"))
        let cycle: String = "ca4bdf02f51e9a130f8dcb2a6f353cd99a84ea5376bc047bc7d812ed7042da96"
        model.append((81, cycle + " 6 0,2|0,2|0,2|0,1,2|0,1,2"))
        return model
    }

    /// The digest of spec Q9 rebuilt by hand; pt-001's hard model values; the 10 authored digest lines of the model;
    /// the generated model values printed, not asserted.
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
        F.checkPin("pt-001 stored fingerprint", Self.prefix(first.level.fingerprint, 20), "98291b89a05141fc915f")
        F.checkPin("pt-001 line end", String(firstLine.suffix(6)), " 2 0|0")
        for (index, line) in Self.authoredModelLines() {
            #expect(Curriculum.digestLine(try Self.storedEntry(index)) == line, "\(Self.levelID(index))")
        }
        // MODEL (generated levels; printed, not asserted).
        let third: String = Curriculum.digestLine(try Self.storedEntry(2))
        let thirdModel: String = "b8f4ddb3c1330a48f809"
        print("PROBE curriculum-model pt-003 \(third.hasPrefix(thirdModel) ? "equal" : "differ") \(third)")
        let last: String = Curriculum.digestLine(try Self.storedEntry(99))
        let lastModel: String = " 9 1,2|0,1,2|1,2|0,1,2|1,2"
        print("PROBE curriculum-model pt-100 \(last.hasSuffix(lastModel) ? "equal" : "differ") \(last)")
        var attempts: [Int] = []
        for band in 0..<Manifest.bandCount {
            for entry in try Self.storedBand(band) where !entry.authored && entry.slot == Self.checkedSlot {
                attempts.append(entry.attempt)
            }
        }
        print("PROBE curriculum-model slot-2 attempts \(attempts) model [0, 4, 7, 7, 0]")
    }

    /// The "pt-key" levels (budget 40) of authored 1 and 7 have the model's fingerprints; no resource needed.
    @Test func authoredKeyFingerprintPins() throws {
        let one: String = try Self.keyFingerprint(Manifest.standard.authored[0])
        F.checkPin("authored 1 pt-key fingerprint", Self.prefix(one, 20), "d0348ab8d7025097552e")
        let seven: String = try Self.keyFingerprint(Manifest.standard.authored[6])
        F.checkPin("authored 7 pt-key fingerprint", Self.prefix(seven, 20), "f7543b6da48172052fc4")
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

    /// Slot 2 of every band: `compileSlot` with the band's authored keys and the stored earlier slots' geometry keys
    /// and "pt-key" fingerprints as the seen set equals the stored entry of that slot after `placed`.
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
        #expect(text.contains("\"seed\":\"00000a0fb0d53eea\""))
        #expect(text.contains("\"target\":{\"holds\":[["))
        #expect(text.contains("\"moves\":[[\"p0\",0],[\"p0\",1]]"))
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
    /// levels (SC-R03G1903-004, US2 scenario 2).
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

    // MARK: Teaching (SC-005, SC-006; T-R03G1903-014, 015)

    /// The witness of each authored level as toggle texts (spec "Authored recipes": + adds, − removes a hold).
    static func authoredWitnesses() -> [[String]] {
        var result: [[String]] = []
        result.append(["p0 s0", "p0 s1"])
        result.append(["p0 s0", "p0 s1"])
        result.append(["p0 s1", "p0 s3"])
        result.append(["p0 s0", "p0 s2"])
        result.append(["p0 s1", "p0 s2", "p1 s0"])
        result.append(["p0 s1", "p0 s3", "p1 s0"])
        result.append(["p2 s0", "p2 s1", "p2 s2", "p2 s3"])
        result.append(["p2 s0", "p2 s1", "p2 s2", "p2 s3"])
        result.append(["p0 s0", "p0 s1", "p0 s3", "p1 s1", "p1 s2", "p1 s3", "p2 s0", "p2 s1", "p2 s3"])
        result.append(["p0 s2", "p0 s3", "p2 s0", "p2 s1", "p2 s2", "p2 s3"])
        return result
    }

    /// The "pt-key" fingerprints of the 10 authored recipes. // MODEL: catalog.json "keyfpfull".
    static func authoredKeyFingerprints() -> [String] {
        var result: [String] = []
        result.append("d0348ab8d7025097552eeb713d28cf75fc75337dc68567a505a4dfdadaf3afdf")
        result.append("49c968547e1a24bce6eabeb59a51ce8294d7c330a83afab0924aee05475e3196")
        result.append("25492e97414aa15782f082fbff9b30505a9a0dbb3850ba8fee14dae62ee1cb6b")
        result.append("25204dda1af42cb74e8b585fbd88d7985e4b124744cf4bcead59512e6223ad03")
        result.append("757847a1758cfde7f40d1e987a56f33cb8dc7f6ccb79f8abf0ef8b78deb9033b")
        result.append("e1ddcc71ab2a2c5dbaab02c65e84c4af5604d0301af849029242694b8a3b85ed")
        result.append("f7543b6da48172052fc4d1f5a6fbeef64986c0540f513965c97ab25f772c0c47")
        result.append("1fee8dd37aba92115eacbb92a186d7d001975ae28f420202d771218e802d1a6f")
        result.append("52d414949a50c91e66a26e321aae41ce2ad14959b406e2b04edd6a22a52d3278")
        result.append("47b4c634f5434105f3285bd353440e6d191593525327ca80f9775bb15d20f3b7")
        return result
    }

    /// The ideas each authored level uses. // MODEL: authored.json "ideas".
    static func authoredModelIdeas() -> [Set<TimeglassIdea>] {
        var result: [Set<TimeglassIdea>] = []
        result.append([.hold])
        result.append([.release])
        result.append([.hold, .lock])
        result.append([.dodge, .hold, .lock])
        result.append([.duet, .release])
        result.append([.duet, .hold, .release, .window])
        result.append([.lock, .release, .trio, .window])
        result.append([.duet, .hold, .lock, .reach, .trio, .window])
        result.append([.duet, .hold, .lock, .quartet, .reach, .release, .trio])
        result.append([.cycle, .dodge, .duet, .hold, .lock, .reach, .trio])
        return result
    }

    /// The authored recipes alone (no resource): each "pt-key" level has the model's fingerprint and solves from
    /// its start with one solution, the spec's witness, contrast, work, certificate size and ideas.
    @Test func authoredRecipesSolveAsTheSpecSays() throws {
        let authored: [Recipe] = Manifest.standard.authored
        let witnesses: [[String]] = Self.authoredWitnesses()
        let fingerprints: [String] = Self.authoredKeyFingerprints()
        let ideas: [Set<TimeglassIdea>] = Self.authoredModelIdeas()
        for index in 0..<authored.count {
            let recipe: Recipe = authored[index]
            let label: String = "authored \(index + 1)"
            let level: Level = try Self.keyLevel(recipe)
            #expect(level.fingerprint == fingerprints[index], "\(label) pt-key fingerprint")
            if case .synced = Run.physicalJudge(level, recipe.hidden) {} else {
                Issue.record("\(label): the hidden schedule does not synchronize")
            }
            let found: TimeglassWitness = try #require(try Self.solved(level), "\(label)")
            #expect(found.solutionCount == 1, "\(label)")
            #expect(found.target == recipe.hidden, "\(label)")
            #expect(X.texts(found.moves) == witnesses[index], "\(label): \(X.texts(found.moves))")
            #expect(found.moveCount == Self.authoredMoves[index], "\(label)")
            #expect(X.contrastText(found.contrast) == Self.authoredContrasts[index], "\(label)")
            #expect(found.work == Self.authoredWork[index], "\(label) work \(found.work)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(label)")
            #expect(certificate.entries.count == Self.authoredCertificates[index], "\(label) certificate")
            #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(label)")
            let used: Set<TimeglassIdea> = Compiler.ideas(level, witness: found)
            #expect(used == ideas[index], "\(label) uses \(used)")
            if let tag = recipe.idea { #expect(used.contains(tag), "\(label) does not use \(tag)") }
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
                #expect(entry.target == recipe.hidden, "\(id)")
                #expect(entry.level.startSchedule == recipe.start, "\(id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(id)")
            }
        }
    }

    /// The authored recipes pass the compiler's authored check in their own band with 0 repair rounds and a fresh
    /// seen set per band (T-R03G1903-015).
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
        let modelIdeas: [Set<TimeglassIdea>] = Self.authoredModelIdeas()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            let entry: Entry = catalog.entries[catalogIndex]
            #expect(entry.idea == Self.authoredIdeas[index], "authored \(index + 1)")
            let used: Set<TimeglassIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            #expect(used == modelIdeas[index], "authored \(index + 1) uses \(used)")
        }
        var counts: [TimeglassIdea: Int] = [:]
        for entry in catalog.entries {
            let used: Set<TimeglassIdea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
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
        // MODEL: catalog.json "summary".medians [1, 2, 3, 4, 6] (printed).
        print("PROBE curriculum-band-medians \(medians) model [1.0, 2.0, 3.0, 4.0, 6.0]")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Manifest refusals (SC-007; T-R03G1903-018, 019)

    /// The shape refusals, one per field and bound, in the check order: (band, shape, reason). Each changes one
    /// field of a standard shape and leaves it otherwise valid.
    static func shapeCases(_ shapes: [Shape]) -> [(Int, Shape, String)] {
        var cases: [(Int, Shape, String)] = []
        cases.append((0, reshaped(shapes[0], name: ""), "name"))
        cases.append((0, reshaped(shapes[0], name: String(repeating: "w", count: 33)), "name"))
        let noPattern: [[TimeglassRole]] = []
        cases.append((0, reshaped(shapes[0], patterns: noPattern), "patterns"))
        cases.append((1, reshaped(shapes[1], patterns: [[.locked, .locked]]), "patterns"))
        cases.append((2, reshaped(shapes[2], patterns: [[]]), "patterns"))
        cases.append((4, reshaped(shapes[4], patterns: [[.free, .free, .free, .free, .free]]), "patterns"))
        let noLoop: [Int] = []
        cases.append((0, reshaped(shapes[0], loops: noLoop), "loops"))
        cases.append((1, reshaped(shapes[1], loops: [9]), "loops"))
        cases.append((0, reshaped(shapes[0], loops: [1, 2]), "loops"))
        cases.append((0, reshaped(shapes[0], amplitudes: 0...2), "amplitudes"))
        cases.append((3, reshaped(shapes[3], amplitudes: 2...5), "amplitudes"))
        cases.append((2, reshaped(shapes[2], overlap: 0...3), "overlap"))
        cases.append((2, reshaped(shapes[2], overlap: -1...1), "overlap"))
        cases.append((1, reshaped(shapes[1], margin: 0...5), "margin"))
        cases.append((1, reshaped(shapes[1], margin: -1...1), "margin"))
        // Ticks 1 … 3 with loop 4 (below the largest loop), and above 120.
        cases.append((1, reshaped(shapes[1], ticks: 1...3), "ticks"))
        cases.append((0, reshaped(shapes[0], ticks: 3...121), "ticks"))
        cases.append((0, reshaped(shapes[0], ticks: 0...10), "ticks"))
        // Before 0 … 4 with ticks 3 … 9 (4 > 3), and above 4.
        cases.append((0, reshaped(shapes[0], ticks: 3...9, before: 0...4), "before"))
        cases.append((2, reshaped(shapes[2], before: 0...5, after: 0...1), "before"))
        // After 0 … 4 with ticks 4 … 118 (118 + 4 > 120), and above 4.
        cases.append((2, reshaped(shapes[2], ticks: 4...118, after: 0...4), "after"))
        cases.append((3, reshaped(shapes[3], after: -1...1), "after"))
        cases.append((3, reshaped(shapes[3], mostLocked: 4), "mostLocked"))
        cases.append((3, reshaped(shapes[3], mostLocked: -1), "mostLocked"))
        cases.append((0, reshaped(shapes[0], walk: 0...3), "walk"))
        cases.append((4, reshaped(shapes[4], walk: 6...41), "walk"))
        cases.append((3, reshaped(shapes[3], moves: 0...6), "moves"))
        cases.append((4, reshaped(shapes[4], walk: 6...20, moves: 6...13), "moves"))
        // Within 1 … 12, but above the walk's upper bound (moves 1 … 4 with walk 1 … 3).
        cases.append((0, reshaped(shapes[0], walk: 1...3, moves: 1...4), "moves"))
        cases.append((4, reshaped(shapes[4], slack: 11), "slack"))
        cases.append((4, reshaped(shapes[4], slack: -1), "slack"))
        cases.append((0, reshaped(shapes[0], attempts: 0), "attempts"))
        cases.append((4, reshaped(shapes[4], attempts: 10_001), "attempts"))
        return cases
    }

    /// The recipe refusals, in the check order: (index, recipe, reason).
    static func recipeCases(_ authored: [Recipe]) -> [(Int, Recipe, String)] {
        var cases: [(Int, Recipe, String)] = []
        // A start equal to the hidden schedule, checked before the build (authored 1 with start "0|0").
        cases.append((0, rebuilt(authored[0], start: schedule([[0], [0]])), "start"))
        // The level's own rules through the "pt-key" level: width 25.
        cases.append((0, rebuilt(authored[0], width: 25), "r3-g19.width"))
        // A start that differs from the hidden schedule but synchronizes (cx-slot with start "-|-|0", synced:4 like
        // its hidden "-|0|-"; picked on the model at tasks time).
        let slotRecipe: Recipe = cxSlotRecipe()
        cases.append((0, rebuilt(slotRecipe, start: schedule([[], [], [0]])), "r3-g19.startSolved"))
        // The target: three slots (no board); authored 3 with the locked p1's hold removed from slot 3 (no board);
        // authored 1 with hidden "0|-" (a board that does not synchronize; unsynced on the model).
        cases.append((0, rebuilt(authored[0], hidden: schedule([[0], [0], [0]])), "target"))
        cases.append((2, rebuilt(authored[2], hidden: schedule([[0, 1], [0], [0], [0]])), "target"))
        cases.append((0, rebuilt(authored[0], hidden: schedule([[0], []])), "target"))
        cases.append((0, rebuilt(authored[0], slack: 11), "slack"))
        cases.append((4, rebuilt(authored[4], slack: -1), "slack"))
        let missingIdea: TimeglassIdea? = nil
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

        var cases: [(String, Failure?, Failure)] = []
        cases.append(("id with a space",
                      Self.refusal(shapes: shapes, authored: authored, id: "Pendulum Timeglass"), .manifest("id")))
        cases.append(("empty id", Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append(("65-character id",
                      Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "p", count: 65)),
                      .manifest("id")))
        cases.append(("4 shapes", Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append(("9 recipes", Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in Self.shapeCases(shapes) {
            var list: [Shape] = shapes
            list[band] = shape
            cases.append(("band \(band) \(reason)", Self.refusal(shapes: list, authored: authored),
                          .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in Self.recipeCases(authored) {
            var list: [Recipe] = authored
            list[index] = recipe
            cases.append(("recipe \(index) \(reason)", Self.refusal(shapes: shapes, authored: list),
                          .recipe(index: index, reason: reason)))
        }
        // The id before the shapes, the shape count before the recipe count, the shapes before the recipes, an
        // earlier band before a later one, an earlier recipe before a later one.
        var both: [Shape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [Recipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], width: 25)
        cases.append(("id first", Self.refusal(shapes: both, authored: bothRecipes, id: "Timeglass"), .manifest("id")))
        cases.append(("shapes first", Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append(("shape before recipe", Self.refusal(shapes: both, authored: bothRecipes),
                      .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append(("earlier band", Self.refusal(shapes: both, authored: bothRecipes),
                      .shape(band: 1, reason: "attempts")))
        cases.append(("earlier recipe", Self.refusal(shapes: shapes, authored: bothRecipes),
                      .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: Shape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [Shape] = shapes
        manyList[2] = many
        cases.append(("moves before slack", Self.refusal(shapes: manyList, authored: authored),
                      .shape(band: 2, reason: "moves")))
        // Within one recipe the start comes first, then the level rules (a refused level before a bad slack, note).
        let tooLong: String? = String(repeating: "n", count: 81)
        var worst: [Recipe] = authored
        worst[3] = Self.rebuilt(authored[3], width: 25, slack: 11, note: .some(tooLong))
        cases.append(("level before slack", Self.refusal(shapes: shapes, authored: worst),
                      .recipe(index: 3, reason: "r3-g19.width")))
        worst[3] = Self.rebuilt(authored[3], width: 25, start: authored[3].hidden)
        cases.append(("start before level", Self.refusal(shapes: shapes, authored: worst),
                      .recipe(index: 3, reason: "start")))

        #expect(cases.count >= 50)
        for (label, found, expected) in cases {
            #expect(found == expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "p", count: 64)) == nil)
        // The model picks of contract §Manifest checks 4.2 and 4.3, read on the Swift rules.
        let slotLevel: Level = try Compiler.level(from: Self.cxSlotRecipe(), id: Manifest.keyID,
                                                  budget: Manifest.keyBudget)
        #expect(Run.physicalJudge(slotLevel, Self.schedule([[], [], [0]])) == .synced(tick: 4))
        let oneLevel: Level = try Self.keyLevel(authored[0])
        #expect(Puzzle(level: oneLevel).isBoard(Self.schedule([[0], []])))
        #expect(Run.physicalJudge(oneLevel, Self.schedule([[0], []])) == .unsynced)
    }

    // MARK: Compilation refusals (US5; T-R03G1903-018)

    /// The small manifest with band index 0 replaced by the exhausted shape: `compile` throws the exhaustion of band
    /// index 0 at its first generated level (`["blocked": 5]`) and returns no partial catalog.
    @Test func exhaustedSmallBandLeavesNoPartialCatalog() throws {
        var shapes: [Shape] = Self.smallShapes()
        try #require(shapes.count == Manifest.bandCount)
        shapes[0] = Self.exhaustedShape()
        let manifest: Manifest = Self.smallManifest(shapes: shapes, authored: Manifest.standard.authored)
        var compiled: Curriculum? = nil
        let found: Failure? = Self.refusal { () throws(Failure) in
            compiled = try Compiler.compile(manifest)
        }
        #expect(compiled == nil, "a partial catalog was returned")
        #expect(found?.reasonCode == Self.reasonCode)
        let expected: Failure = .exhausted(band: 0, level: Manifest.authoredPerBand, rejections: ["blocked": 5])
        #expect(found == expected, "\(String(describing: found))")
    }

    /// Counterexample 1 as an authored recipe (cx-slot, start "0|0|-", slack 4, idea `hold`, its own note) passes the
    /// manifest checks and is refused `ambiguous` by the compiler's authored check (US5 scenario 3).
    @Test func ambiguousAuthoredRecipeIsRefused() throws {
        let standard: Manifest = Manifest.standard
        let recipe: Recipe = Self.cxSlotRecipe()
        var authored: [Recipe] = standard.authored
        authored[0] = recipe
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: Failure? = Self.refusal { () throws(Failure) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found == .recipe(index: 0, reason: "ambiguous"), "\(String(describing: found))")
        #expect(found?.reasonCode == Self.reasonCode)
        let direct: Failure? = Self.authoredRefusal(recipe, index: 0, band: 0, seen: [])
        #expect(direct == .recipe(index: 0, reason: "ambiguous"), "\(String(describing: direct))")
    }

    // MARK: Stored-form refusals D1 … D17 (spec "Stored catalog refusals"; SC-007; T-R03G1903-018)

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
                         authored: Bool? = nil, level: Level? = nil, target: TimeglassSchedule? = nil,
                         moves: [TimeglassToggle]? = nil, moveCount: Int? = nil, solutionCount: Int? = nil,
                         repairs: Int? = nil, contrast: TimeglassContrast? = nil,
                         idea: TimeglassIdea?? = nil, note: String?? = nil) -> Entry {
        Entry(index: index ?? entry.index, band: band ?? entry.band, world: world ?? entry.world,
              tier: tier ?? entry.tier, slot: slot ?? entry.slot, attempt: attempt ?? entry.attempt,
              authored: authored ?? entry.authored, level: level ?? entry.level, target: target ?? entry.target,
              moves: moves ?? entry.moves, moveCount: moveCount ?? entry.moveCount,
              solutionCount: solutionCount ?? entry.solutionCount, work: entry.work,
              repairs: repairs ?? entry.repairs, contrast: contrast ?? entry.contrast, idea: idea ?? entry.idea,
              note: note ?? entry.note, palette: entry.palette, variety: entry.variety)
    }

    /// `level` rebuilt with another id, budget or flag (nil keeps its own).
    static func relevelled(_ level: Level, id: String? = nil, budget: Int? = nil,
                           flagged: Bool? = nil) throws -> Level {
        try Level(id: id ?? level.id, width: level.width, pivots: level.pivots, amplitudes: level.amplitudes,
                  offsets: level.offsets, directions: level.directions, marks: level.marks, loop: level.loop,
                  startHolds: level.startHolds, locked: level.locked, horizon: level.horizon, window: level.window,
                  budget: budget ?? level.budget, certifiedImpossible: flagged ?? level.certifiedImpossible)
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
    /// the entries that differ, and the keys that differ inside entry `index` (sorted; none when the entry counts
    /// differ).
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
        var entries: [Int] = []
        for position in 0..<max(leftEntries.count, rightEntries.count) {
            guard position < leftEntries.count, position < rightEntries.count else {
                entries.append(position)
                continue
            }
            if try canonicalText(leftEntries[position]) != canonicalText(rightEntries[position]) {
                entries.append(position)
            }
        }
        guard leftEntries.count == rightEntries.count, index >= 0, index < leftEntries.count else {
            return (document.sorted(), entries, [])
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

    /// The parts of a stored entry the digest reads, decoded loosely (any JSON kind) so a tampered copy still yields
    /// a digest.
    struct LooseEntry: Decodable {
        let level: StoredJSONValue
        let moveCount: StoredJSONValue
        let target: StoredJSONValue
    }

    /// The parts of a stored document the digest reads.
    struct LooseDocument: Decodable {
        let id: String
        let entries: [LooseEntry]
    }

    /// The text of a loosely read JSON scalar: an integer or a string as written, anything else "?".
    static func scalarText(_ value: StoredJSONValue) -> String {
        switch value {
        case .int(let number): return String(number)
        case .string(let text): return text
        default: return "?"
        }
    }

    /// The schedule line of a loosely read target {"holds": [[…], …]} ("?" for any other shape).
    static func targetLine(_ value: StoredJSONValue) -> String {
        guard case .object(let fields) = value, case .some(.array(let slots)) = fields["holds"] else { return "?" }
        var parts: [String] = []
        for slot in slots {
            guard case .array(let members) = slot else { return "?" }
            var numbers: [Int] = []
            for member in members {
                guard case .int(let number) = member else { return "?" }
                numbers.append(number)
            }
            parts.append(numbers.isEmpty ? "-" : CurriculumText.joined(numbers))
        }
        return parts.joined(separator: "|")
    }

    /// The digest of spec Q9 recomputed from the stored text alone: each line the SHA-256 of the level object's
    /// `CanonicalJSON` bytes (the bytes the decoder re-encodes, D5), the move count and the target line. Equal to the
    /// catalog's digest for every stored catalog; for a tampered copy, its recomputed digest.
    static func textDigest(_ data: Data) throws -> String {
        let document: LooseDocument = try JSONDecoder().decode(LooseDocument.self, from: data)
        var lines: [String] = []
        for entry in document.entries {
            let fingerprint: String = StableHash.sha256Hex(Array(try CanonicalJSON.data(entry.level)))
            lines.append(fingerprint + " " + scalarText(entry.moveCount) + " " + targetLine(entry.target))
        }
        return CurriculumText.catalogDigest(id: document.id, lines: lines)
    }

    /// `data` (a stored document) with its digest replaced by ``textDigest(_:)`` of itself.
    static func redigested(_ data: Data) throws -> Data {
        let text: String = String(decoding: data, as: UTF8.self)
        let stored: String = try #require(try object(data)["digest"] as? String)
        let fresh: String = try textDigest(data)
        return Data(text.replacingOccurrences(of: "\"digest\":\"\(stored)\"", with: "\"digest\":\"\(fresh)\"").utf8)
    }

    /// The stored text of entry `index` of `catalog` (the exact bytes inside the full document).
    static func entryText(_ catalog: Curriculum, index: Int) throws -> String {
        let single: Curriculum = Curriculum(id: "x", seed: 1, entries: [catalog.entries[index]], rejections: [:])
        let singleText: String = String(decoding: single.encoded(), as: UTF8.self)
        let open: Range<String.Index> = try #require(singleText.range(of: "\"entries\":["))
        let close: Range<String.Index> = try #require(singleText.range(of: "],\"id\":\"x\"", options: .backwards))
        return String(singleText[open.upperBound..<close.lowerBound])
    }

    /// The stored document with `from` replaced by `to` inside the stored text of entry `index` only, its digest
    /// then recomputed from the text (``redigested(_:)``).
    static func textTampered(_ catalog: Curriculum, index: Int, from: String, to: String) throws -> Data {
        let full: String = String(decoding: catalog.encoded(), as: UTF8.self)
        let text: String = try entryText(catalog, index: index)
        try #require(text.contains(from), "entry \(index) has no \(from)")
        let changed: String = text.replacingOccurrences(of: from, with: to)
        try #require(changed != text)
        try #require(full.contains(text))
        return try redigested(Data(full.replacingOccurrences(of: text, with: changed).utf8))
    }

    /// The stored text of a move row on `level`, for example ["p0",1].
    static func rowText(_ toggle: TimeglassToggle, level: Level) throws -> String {
        let row: Curriculum.StoredMove = Curriculum.StoredMove(toggle, level: level)
        return String(decoding: try CanonicalJSON.encoder.encode(row), as: UTF8.self)
    }

    /// One tampered copy: its label, the refusal it names (D1 … D17, P1 … P6), the expected case, the copy, the
    /// untampered sibling (built by the same path without the edit), and what it changes: entry `index` and its
    /// field `field`, or the document key `field` (index nil); `recomputed` whether its digest is the recomputed one
    /// (all but D1's cut file and D17).
    struct Tamper {
        let label: String
        let check: String
        let expected: Failure
        let tampered: Data
        let sibling: Data
        let index: Int?
        let field: String?
        let recomputed: Bool
    }

    /// The number of tampered copies: the spec's 30 and six more (one per named sub-check without a tamper).
    static let tamperCount: Int = 36

    /// The 36 tampered copies of the stored catalog (spec "Stored catalog refusals" and T-R03G1903-018).
    static func tampers(_ catalog: Curriculum) throws -> [Tamper] {
        var result: [Tamper] = []
        let stored: Data = catalog.encoded()
        let text: String = String(decoding: stored, as: UTF8.self)
        let first: Entry = try #require(catalog.entries.first)
        let third: Entry = catalog.entries[2]
        try #require(first.level.pendulumCount == 1 && first.level.loop == 2, "pt-001 is one pendulum on loop 2")
        try #require(first.target.line == "0|0" && first.moves.count == 2, "pt-001's target is 0|0 in 2 toggles")
        let firstSibling: Data = replaced(catalog, index: 0, by: modified(first))
        let thirdSibling: Data = replaced(catalog, index: 2, by: modified(third))

        // Document (decodeCatalog): D1, D2, D3, P6, D4.
        let half: Data = stored.prefix(stored.count / 2)
        result.append(Tamper(label: "file cut in half", check: "D1", expected: .resource, tampered: half,
                             sibling: stored, index: nil, field: nil, recomputed: false))
        try #require(text.contains(",\"schema\":1,"))
        let noSchema: Data = try redigested(Data(text.replacingOccurrences(of: ",\"schema\":1,", with: ",").utf8))
        result.append(Tamper(label: "schema key removed", check: "D1", expected: .resource, tampered: noSchema,
                             sibling: stored, index: nil, field: "schema", recomputed: true))
        let schemaTwo: Data = try redigested(Data(text.replacingOccurrences(of: "\"schema\":1",
                                                                            with: "\"schema\":2").utf8))
        result.append(Tamper(label: "schema 2", check: "D2", expected: .schema(2), tampered: schemaTwo,
                             sibling: stored, index: nil, field: "schema", recomputed: true))
        result.append(Tamper(label: "pt-001 moveCount as a string", check: "D3", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"moveCount\":2,",
                                                        to: "\"moveCount\":\"2\","),
                             sibling: stored, index: 0, field: "moveCount", recomputed: true))
        let contrast: Curriculum.StoredContrast = Curriculum.StoredContrast(
            move: Curriculum.StoredMove(first.contrast.move, level: first.level),
            reason: first.contrast.reason.canonicalText)
        let contrastText: String = "\"contrast\":"
            + String(decoding: try CanonicalJSON.encoder.encode(contrast), as: UTF8.self) + ","
        result.append(Tamper(label: "pt-001 without contrast", check: "P6", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: contrastText, to: ""),
                             sibling: stored, index: 0, field: "contrast", recomputed: true))
        let seed: String = "\"00000a0fb0d53eea\""
        try #require(text.contains(seed))
        let upperSeed: Data = try redigested(Data(text.replacingOccurrences(of: seed,
                                                                            with: "\"00000A0FB0D53EEA\"").utf8))
        result.append(Tamper(label: "seed in upper case", check: "D4", expected: .resource, tampered: upperSeed,
                             sibling: stored, index: nil, field: "seed", recomputed: true))

        // D5: width 25 and an extra key (text edits of the level object), level id pt-002.
        try #require(first.level.width == 4)
        result.append(Tamper(label: "pt-001 width 25", check: "D5", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"width\":4,", to: "\"width\":25,"),
                             sibling: stored, index: 0, field: "level", recomputed: true))
        result.append(Tamper(label: "pt-001 level extra key", check: "D5", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"level\":{",
                                                        to: "\"level\":{\"extra\":0,"),
                             sibling: stored, index: 0, field: "level", recomputed: true))
        let wrongID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(1)))
        let rightID: Entry = modified(first, level: try relevelled(first.level, id: Self.levelID(0)))
        result.append(Tamper(label: "pt-001 level id pt-002", check: "D5", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: wrongID),
                             sibling: replaced(catalog, index: 0, by: rightID), index: 0, field: "level",
                             recomputed: true))
        // D6: an unknown idea.
        try #require(first.idea == .hold)
        result.append(Tamper(label: "pt-001 idea swing", check: "D6", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: "\"idea\":\"hold\"",
                                                        to: "\"idea\":\"swing\""),
                             sibling: stored, index: 0, field: "idea", recomputed: true))
        // D7: a row naming no pendulum, a slot outside the loop; P1 a row of a locked pendulum.
        let firstRow: String = "\"moves\":[" + (try rowText(first.moves[0], level: first.level))
        result.append(Tamper(label: "row p4", check: "D7", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: firstRow,
                                                        to: "\"moves\":[[\"p4\",0]"),
                             sibling: stored, index: 0, field: "moves", recomputed: true))
        var slotTwo: [TimeglassToggle] = first.moves
        slotTwo[1] = TimeglassToggle(pendulum: 0, slot: 2)
        result.append(Tamper(label: "pt-001 row p0 slot 2", check: "D7", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, moves: slotTwo)),
                             sibling: firstSibling, index: 0, field: "moves", recomputed: true))
        var lockedIndex: Int = -1
        for entry in catalog.entries where lockedIndex < 0 && !entry.level.locked.isEmpty && !entry.moves.isEmpty {
            lockedIndex = entry.index
        }
        let lockedEntry: Entry = try #require(lockedIndex >= 0 ? catalog.entries[lockedIndex] : nil)
        let lockedPendulum: Int = lockedEntry.level.locked[0]
        var lockedRows: [TimeglassToggle] = lockedEntry.moves
        lockedRows[0] = TimeglassToggle(pendulum: lockedPendulum, slot: lockedRows[0].slot)
        print("PROBE curriculum-p1-entry \(lockedEntry.level.id) locked p\(lockedPendulum) (reconciled)")
        let lockedSibling: Data = replaced(catalog, index: lockedIndex, by: modified(lockedEntry))
        result.append(Tamper(label: "P1 row of a locked pendulum", check: "P1", expected: .resource,
                             tampered: replaced(catalog, index: lockedIndex,
                                                by: modified(lockedEntry, moves: lockedRows)),
                             sibling: lockedSibling, index: lockedIndex, field: "moves", recomputed: true))
        // D8: a move count other than the rows', a target of three slots; P2 a target that does not synchronize.
        result.append(Tamper(label: "pt-001 moveCount 3", check: "D8", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, moveCount: 3)),
                             sibling: firstSibling, index: 0, field: "moveCount", recomputed: true))
        result.append(Tamper(label: "pt-001 target of three slots", check: "D8", expected: .resource,
                             tampered: replaced(catalog, index: 0,
                                                by: modified(first, target: Self.schedule([[0], [0], [0]]))),
                             sibling: firstSibling, index: 0, field: "target", recomputed: true))
        result.append(Tamper(label: "pt-001 target -|-", check: "P2", expected: .resource,
                             tampered: replaced(catalog, index: 0,
                                                by: modified(first, target: Self.schedule([[], []]))),
                             sibling: firstSibling, index: 0, field: "target", recomputed: true))
        // D9, P3: the two rows swapped.
        let swappedRows: [TimeglassToggle] = Array(first.moves.reversed())
        result.append(Tamper(label: "pt-001 rows swapped", check: "P3", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, moves: swappedRows)),
                             sibling: firstSibling, index: 0, field: "moves", recomputed: true))
        // D10: another reason, a row naming no pendulum; P4 a contrast that is not the first listed toggle.
        let falseReason: TimeglassContrast = TimeglassContrast(move: first.contrast.move,
                                                               reason: .synced(tick: 10))
        result.append(Tamper(label: "pt-001 contrast reason synced:10", check: "D10", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, contrast: falseReason)),
                             sibling: firstSibling, index: 0, field: "contrast", recomputed: true))
        let contrastRow: String = "\"contrast\":{\"move\":" + (try rowText(first.contrast.move, level: first.level))
        result.append(Tamper(label: "pt-001 contrast row p4", check: "D10", expected: .resource,
                             tampered: try textTampered(catalog, index: 0, from: contrastRow,
                                                        to: "\"contrast\":{\"move\":[\"p4\",0]"),
                             sibling: stored, index: 0, field: "contrast", recomputed: true))
        let second: TimeglassToggle = TimeglassToggle(pendulum: 0, slot: 1)
        try #require(second != first.contrast.move)
        let secondState: TimeglassSchedule = try #require(Run.applied(first.level, first.target, second))
        let secondContrast: TimeglassContrast = TimeglassContrast(
            move: second, reason: Run.physicalJudge(first.level, secondState))
        try #require(secondContrast.reason == .unsynced, "p0 s1 from 0|0 reads \(secondContrast.reason)")
        result.append(Tamper(label: "pt-001 contrast p0 s1", check: "P4", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, contrast: secondContrast)),
                             sibling: firstSibling, index: 0, field: "contrast", recomputed: true))
        // D11: slot 20, attempt −1, repairs −1; P5 repairs 9; a solution count of 2.
        var counts: [(String, String, String, Entry)] = []
        counts.append(("pt-001 slot 20", "D11", "slot", modified(first, slot: Manifest.perBand)))
        counts.append(("pt-001 attempt -1", "D11", "attempt", modified(first, attempt: -1)))
        counts.append(("pt-001 repairs -1", "D11", "repairs", modified(first, repairs: -1)))
        counts.append(("pt-001 repairs 9", "P5", "repairs", modified(first, repairs: Self.maxRepairs + 1)))
        counts.append(("pt-001 solutionCount 2", "D11", "solutionCount", modified(first, solutionCount: 2)))
        for (label, check, field, entry) in counts {
            result.append(Tamper(label: label, check: check, expected: .resource,
                                 tampered: replaced(catalog, index: 0, by: entry),
                                 sibling: firstSibling, index: 0, field: field, recomputed: true))
        }
        // D12: budget 1 (as r03-g19-tight; the sibling is the same entry rebuilt with its own budget) and the flag
        // (as r03-g19-cx-flag).
        let tight: Level = try relevelled(first.level, budget: 1)
        let own: Level = try relevelled(first.level, budget: first.level.budget)
        result.append(Tamper(label: "pt-001 budget 1", check: "D12", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, level: tight)),
                             sibling: replaced(catalog, index: 0, by: modified(first, level: own)), index: 0,
                             field: "level", recomputed: true))
        let flagged: Level = try relevelled(first.level, flagged: true)
        let unflagged: Level = try relevelled(first.level, flagged: false)
        result.append(Tamper(label: "pt-001 flagged", check: "D12", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, level: flagged)),
                             sibling: replaced(catalog, index: 0, by: modified(first, level: unflagged)), index: 0,
                             field: "level", recomputed: true))
        // D13: world 2, tier 2.
        result.append(Tamper(label: "pt-001 world 2", check: "D13", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, world: 2)),
                             sibling: firstSibling, index: 0, field: "world", recomputed: true))
        result.append(Tamper(label: "pt-001 tier 2", check: "D13", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, tier: 2)),
                             sibling: firstSibling, index: 0, field: "tier", recomputed: true))
        // D14: pt-100 removed (an internally consistent document with its own digest).
        let short: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed,
                                           entries: Array(catalog.entries.dropLast()), rejections: catalog.rejections)
        result.append(Tamper(label: "pt-100 removed", check: "D14", expected: .resource, tampered: short.encoded(),
                             sibling: stored, index: 99, field: nil, recomputed: true))
        // D15: pt-001 and pt-002 exchanged (each keeps its own index; the digest follows the new order), pt-001's
        // band 1.
        var exchanged: [Entry] = catalog.entries
        exchanged.swapAt(0, 1)
        let outOfPlace: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: exchanged,
                                                rejections: catalog.rejections)
        result.append(Tamper(label: "pt-001 and pt-002 exchanged", check: "D15", expected: .resource,
                             tampered: outOfPlace.encoded(), sibling: stored, index: nil, field: nil,
                             recomputed: true))
        result.append(Tamper(label: "pt-001 band 1", check: "D15", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, band: 1)),
                             sibling: firstSibling, index: 0, field: "band", recomputed: true))
        // D16: pt-003 marked authored, an idea on pt-003, pt-001 without its note.
        result.append(Tamper(label: "pt-003 marked authored", check: "D16", expected: .resource,
                             tampered: replaced(catalog, index: 2, by: modified(third, authored: true)),
                             sibling: thirdSibling, index: 2, field: "authored", recomputed: true))
        let generatedIdea: TimeglassIdea? = .hold
        result.append(Tamper(label: "pt-003 with an idea", check: "D16", expected: .resource,
                             tampered: replaced(catalog, index: 2, by: modified(third, idea: .some(generatedIdea))),
                             sibling: thirdSibling, index: 2, field: "idea", recomputed: true))
        let missingNote: String? = nil
        result.append(Tamper(label: "pt-001 without its note", check: "D16", expected: .resource,
                             tampered: replaced(catalog, index: 0, by: modified(first, note: .some(missingNote))),
                             sibling: firstSibling, index: 0, field: "note", recomputed: true))
        // D17: one hex digit of the stored digest changed, nothing recomputed.
        let digest: String = catalog.digest
        let flipped: String = (digest.first == "0" ? "1" : "0") + String(digest.dropFirst())
        let wrongDigest: Data = Data(text.replacingOccurrences(of: digest, with: flipped).utf8)
        result.append(Tamper(label: "digest digit changed", check: "D17", expected: .digest, tampered: wrongDigest,
                             sibling: stored, index: nil, field: "digest", recomputed: false))
        return result
    }

    /// The text digest equals the Swift digest on the stored catalog (so a recomputed copy's digest is the one the
    /// decoder would compute), and the bootstrap `{}` is refused `resource`.
    @Test func textDigestMatchesTheCatalog() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(try Self.textDigest(catalog.encoded()) == catalog.digest)
        #expect(Self.decodeRefusal(Data("{}\n".utf8)) == .resource)
        #expect(Self.decodeRefusal(Data()) == .resource)
    }

    /// Every refusal D1 … D17 (P1 … P6 among them) refuses its tampered copy with the stated case; each per-entry
    /// copy differs from its untampered sibling, rebuilt by the same path without the edit, only in the intended
    /// field of the intended entry and in the recomputed digest; each document copy only in the intended key (and
    /// the digest); every sibling decodes; every copy but D1's cut file and D17 carries its recomputed digest.
    @Test func tamperedCopiesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = catalog.encoded()
        let tampers: [Tamper] = try Self.tampers(catalog)
        #expect(tampers.count == Self.tamperCount)
        var labels: Set<String> = []
        var checks: Set<String> = []
        for tamper in tampers {
            #expect(labels.insert(tamper.label).inserted, "\(tamper.label) twice")
            checks.insert(tamper.check)
        }
        var expectedChecks: Set<String> = []
        for number in 1...17 { expectedChecks.insert("D\(number)") }
        for number in 1...6 { expectedChecks.insert("P\(number)") }
        // D9 is P3 (its only sub-check).
        expectedChecks.remove("D9")
        #expect(checks == expectedChecks, "checks \(checks.sorted())")
        for tamper in tampers {
            let label: String = "\(tamper.check) \(tamper.label)"
            #expect(tamper.tampered != stored, "\(label): no change")
            #expect(tamper.tampered != tamper.sibling, "\(label): the sibling is the copy")
            let found: Failure? = Self.decodeRefusal(tamper.tampered)
            #expect(found == tamper.expected, "\(label): \(String(describing: found))")
            #expect(found?.reasonCode == Self.reasonCode, "\(label)")
            let sibling: Failure? = Self.decodeRefusal(tamper.sibling)
            #expect(sibling == nil, "\(label): the untampered sibling is refused \(String(describing: sibling))")
            guard tamper.label != "file cut in half" else { continue }
            let copied: [String: Any] = try Self.object(tamper.tampered)
            let copiedDigest: String = try #require(copied["digest"] as? String, "\(label)")
            if tamper.recomputed {
                #expect(copiedDigest == (try Self.textDigest(tamper.tampered)), "\(label): digest not recomputed")
            } else {
                #expect(copiedDigest != (try Self.textDigest(tamper.tampered)), "\(label): digest recomputed")
            }
            let diff: (document: [String], entries: [Int], fields: [String]) = try Self.differingKeys(
                tamper.sibling, tamper.tampered, index: tamper.index ?? 0)
            var documentKeys: [String] = []
            for key in diff.document where key != "digest" { documentKeys.append(key) }
            if let index = tamper.index, let field = tamper.field {
                #expect(diff.entries == [index], "\(label): entries \(diff.entries) differ")
                #expect(diff.fields == [field], "\(label): fields \(diff.fields) differ")
                #expect(documentKeys.isEmpty, "\(label): document keys \(documentKeys) differ")
            } else if let field = tamper.field {
                #expect(diff.entries.isEmpty, "\(label): entries \(diff.entries) differ")
                if field == "digest" {
                    #expect(diff.document == ["digest"], "\(label): document keys \(diff.document)")
                } else {
                    #expect(documentKeys == [field], "\(label): document keys \(documentKeys) differ")
                }
            } else if let index = tamper.index {
                #expect(diff.entries == [index], "\(label): entries \(diff.entries) differ")
                #expect(documentKeys.isEmpty, "\(label): document keys \(documentKeys) differ")
            } else {
                #expect(diff.entries == [0, 1], "\(label): entries \(diff.entries) differ")
                #expect(documentKeys.isEmpty, "\(label): document keys \(documentKeys) differ")
            }
        }
    }

    /// The stored-text helpers on pt-001 (one free pendulum, loop 2): rows parse only as a pendulum's canonical id
    /// with a slot of the loop, never a locked pendulum's; a contrast must be the failing judgement and the first
    /// listed toggle; the differences list is the run order; rows round trip through the stored form.
    @Test func storedTextRoundTrips() throws {
        let first: Entry = try Self.storedEntry(0)
        let level: Level = first.level
        #expect(Curriculum.toggle(pendulum: "p0", slot: 1, level: level) == TimeglassToggle(pendulum: 0, slot: 1))
        var refused: [(String, Int)] = []
        refused.append(("p0", 2))
        refused.append(("p0", -1))
        refused.append(("p1", 0))
        refused.append(("p00", 0))
        refused.append(("P0", 0))
        refused.append(("", 0))
        refused.append(("p0 ", 0))
        refused.append(("p+0", 0))
        for (pendulum, slot) in refused {
            #expect(Curriculum.toggle(pendulum: pendulum, slot: slot, level: level) == nil, "\(pendulum) \(slot)")
        }
        // A locked pendulum's row is refused (P1) on the first stored entry with a locked pendulum.
        let catalog: Curriculum = try Self.catalog()
        var lockedEntry: Entry? = nil
        for entry in catalog.entries where lockedEntry == nil && !entry.level.locked.isEmpty { lockedEntry = entry }
        let locked: Entry = try #require(lockedEntry)
        let lockedID: String = "p" + String(locked.level.locked[0])
        #expect(Curriculum.toggle(pendulum: lockedID, slot: 0, level: locked.level) == nil)

        let row: Curriculum.StoredMove = Curriculum.StoredMove(TimeglassToggle(pendulum: 0, slot: 1), level: level)
        let bytes: Data = try CanonicalJSON.data(row)
        #expect(String(decoding: bytes, as: UTF8.self) == "[\"p0\",1]\n")
        let back: Curriculum.StoredMove = try JSONDecoder().decode(Curriculum.StoredMove.self, from: bytes)
        #expect(back.value(level: level) == TimeglassToggle(pendulum: 0, slot: 1))
        var malformed: [String] = []
        malformed.append("[\"p0\"]")
        malformed.append("[\"p0\",1,1]")
        malformed.append("[0,1]")
        malformed.append("{\"pendulum\":\"p0\"}")
        for text in malformed {
            let decoded: Curriculum.StoredMove? = try? JSONDecoder().decode(Curriculum.StoredMove.self,
                                                                             from: Data(text.utf8))
            #expect(decoded == nil, "\(text)")
        }
        let target: Data = try CanonicalJSON.data(first.target)
        #expect(String(decoding: target, as: UTF8.self) == "{\"holds\":[[0],[0]]}\n")

        let text: String = first.contrast.reason.canonicalText
        #expect(text == "unsynced")
        let found: TimeglassContrast? = Curriculum.contrast(move: TimeglassToggle(pendulum: 0, slot: 0), reason: text,
                                                            target: first.target, level: level)
        #expect(found == first.contrast)
        var reasons: [String] = ["", "synced:10", "impossible", "contact:1:0,1", text + " ", " " + text]
        reasons.append(text.uppercased())
        for reason in reasons {
            #expect(Curriculum.contrast(move: TimeglassToggle(pendulum: 0, slot: 0), reason: reason,
                                        target: first.target, level: level) == nil, "\(reason)")
        }
        // A legal toggle with its own judgement that is not the first listed toggle (P4), and toggles the run
        // refuses.
        #expect(Curriculum.contrast(move: TimeglassToggle(pendulum: 0, slot: 1), reason: text, target: first.target,
                                    level: level) == nil)
        #expect(Curriculum.contrast(move: TimeglassToggle(pendulum: 1, slot: 0), reason: text, target: first.target,
                                    level: level) == nil)
        // The differences from pt-001's start "-|-" to its target "0|0" are p0 s0, p0 s1, in that order.
        let expected: [TimeglassToggle] = [TimeglassToggle(pendulum: 0, slot: 0), TimeglassToggle(pendulum: 0, slot: 1)]
        #expect(Curriculum.differences(level, from: level.startSchedule, to: first.target) == expected)
        #expect(Curriculum.differences(level, from: first.target, to: first.target).isEmpty)
    }

    /// T-R03G1903-042: the decoder's D10 synced-contrast refusal (`if case .synced = judgement { return nil }` in
    /// `PendulumTimeglassCurriculum.contrast`) is reached on cx-still (3 synchronizing schedules): a synchronizing
    /// target whose first listed toggle leads to another synchronizing schedule, passed with that schedule's own
    /// `canonicalText` as the reason. Every later guard would accept the row, so the synced guard alone refuses it.
    @Test func aSynchronizingContrastIsRefused() throws {
        let level: Level = try X.cxStill()
        #expect(X.plainCount(level) == 3)
        var pairs: [(target: TimeglassSchedule, move: TimeglassToggle, moved: TimeglassSchedule)] = []
        for target in F.plainAllSchedules(level) {
            guard case .synced = Run.physicalJudge(level, target) else { continue }
            guard let first = Puzzle(level: level).moves(in: target).first,
                  let moved = Run.applied(level, target, first) else { continue }
            if case .synced = Run.physicalJudge(level, moved) { pairs.append((target, first, moved)) }
        }
        for pair in pairs {
            print("PROBE pt-synced-contrast cx-still target \(F.plainLine(pair.target)) move p\(pair.move.pendulum)"
                  + " s\(pair.move.slot) -> \(F.plainLine(pair.moved)) "
                  + Run.physicalJudge(level, pair.moved).canonicalText)
        }
        let pair = try #require(pairs.first, "cx-still has no synchronizing target with a synchronizing first toggle")
        let judgement: TimeglassJudgement = Run.physicalJudge(level, pair.moved)
        let reason: String = judgement.canonicalText
        #expect(reason.hasPrefix("synced:"))
        #expect(Curriculum.contrast(move: pair.move, reason: reason, target: pair.target, level: level) == nil)
        // The later guards all pass: the toggle is legal, the reason is the judgement's own text and the toggle is
        // the target's first listed toggle. Only the synced guard is left to refuse.
        #expect(Run.applied(level, pair.target, pair.move) == pair.moved)
        #expect(judgement.canonicalText == reason)
        #expect(Puzzle(level: level).moves(in: pair.target).first == pair.move)
        // Over every synchronizing target of cx-still, its first listed toggle with its own reason is refused exactly
        // when the toggled schedule synchronizes and accepted otherwise.
        var accepted: Int = 0
        for target in F.plainAllSchedules(level) {
            guard case .synced = Run.physicalJudge(level, target) else { continue }
            guard let first = Puzzle(level: level).moves(in: target).first,
                  let moved = Run.applied(level, target, first) else { continue }
            let text: String = Run.physicalJudge(level, moved).canonicalText
            let found: TimeglassContrast? = Curriculum.contrast(move: first, reason: text, target: target,
                                                                level: level)
            if case .synced = Run.physicalJudge(level, moved) {
                #expect(found == nil, "\(F.plainLine(target))")
            } else {
                #expect(found?.move == first, "\(F.plainLine(target))")
                accepted += 1
            }
        }
        print("PROBE pt-synced-contrast cx-still pairs=\(pairs.count) accepted=\(accepted)")
        #expect(Self.tamperCount == 36)
    }
}
