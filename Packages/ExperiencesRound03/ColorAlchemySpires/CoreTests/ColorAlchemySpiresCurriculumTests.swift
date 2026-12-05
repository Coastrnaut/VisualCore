// ColorAlchemySpiresCurriculumTests — feature R03-G05-03 T-R03G0503-012 (agent C) (FR-R03G0503-001 … 012;
// SC-R03G0503-001 … 007; clarifications 1 … 5; research D4 … D9; plan amendment A5; contracts/curriculum.md). The
// stored catalog (`SpireCurriculum.load()`, decoded once per process) is checked: 100 entries, 20 per band in band
// order, ids cas-001 … cas-100; per level the solver finds the stored witness with exactly one solving stacking in the
// whole space and a certificate that `ColorAlchemySpiresReplay.verifyCertificate` re-checks to 1, the witness verifies
// with `ColorAlchemySpiresReplay.verify` (which already replays its actions on a fresh `ColorAlchemySpiresPlay` with a
// commit and requires `solved`, amendment A5) and its move count is at most the budget, and the contrast breaks the
// solution with the stored reason; 0 duplicate fingerprints and geometry keys; on the levels of at most 4,096 boards
// (the product of the plinths' `BoundedStacks` domains, the judgement digest's limit) a brute force with the public
// judge finds exactly the target, and `PuzzleValidator.certify` with `ColorAlchemySpiresPuzzle` (uniqueness `.goal`
// within the move count) is valid with shortest == moves. The 10 authored recipes pass the compiler's acceptance on
// their own (one solving stacking; moves 1, 2, 2, 3, 4, 4, 6, 7, 6, 11 as designed) and use their idea and no later
// one. Each band of the standard manifest is compiled once per process (a shared static per band; `PROBE
// curriculum-compile-seconds <s> band <b>`, no time assertion) and its entries encode byte for byte equal to the
// stored band; the stored file is the canonical encoding of what it decodes to; with `VC_WRITE_CURRICULUM=<path>`
// the full catalog is compiled and written there instead (the band comparisons are skipped). The digest equals a
// pinned constant ("RECORD" until two host runs agree; the test prints `PROBE curriculum-digest <value>`); another
// seed changes each band's first drawn recipe and no authored level; the first 2 entries of each band are the
// authored recipes in order with idea and note, and no entry uses an idea before its introduction; generated moves
// never decrease within a band and band medians rise strictly; palettes and variety values equal
// `LevelVarietyPlanner.planCurriculum` of the compiler's variety specification (research D8); at least 6 refusals
// carry "r3-g05.curriculum"; a band with 1 attempt and an unreachable move range fails with `.exhausted`; seeds 0 and
// UInt64.max are accepted. Explicit types, plain loops, typed throws through `Result`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresCurriculumTests {
    typealias Curriculum = SpireCurriculum
    typealias Manifest = SpireCurriculumManifest
    typealias Compiler = ColorAlchemySpiresCompiler
    typealias Level = ColorAlchemySpiresLevel
    typealias Entry = SpireCurriculumEntry
    typealias Puzzle = ColorAlchemySpiresPuzzle
    typealias Replay = ColorAlchemySpiresReplay

    /// The pinned catalog digest; "RECORD" until two agreeing host runs (T-R03G0503-015).
    static let pinnedDigest: String = "9b05a9f4fd6cb3520afed89bcbd14310774162a2432b765fd076cf30ac9484a3"
    /// The variety palettes of research D8, in planner order.
    static let paletteOrder: [String] = ["prism", "dawn", "cobalt", "verdant", "ember"]
    /// The variety ranges of research D8.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "hueShift": -0.08...0.08, "spireScale": 0.85...1.15,
    ]
    /// The catalog index at which each idea is introduced (spec "Ideas", data model).
    static let introductions: [SpireIdea: Int] = [
        .oneBeam: 0, .liftFirst: 1, .crossing: 20, .rock: 21, .fixedSpire: 40, .scarceTray: 41, .stacking: 60,
        .deepStack: 61, .wideBoard: 80,
    ]
    /// The idea each band teaches last (the one a `practice` level repeats).
    static let bandIdeas: [SpireIdea] = [.liftFirst, .rock, .scarceTray, .deepStack, .wideBoard]
    /// The moves of the authored recipes, as designed (research D7).
    static let authoredMoves: [Int] = [1, 2, 2, 3, 4, 4, 6, 7, 6, 11]
    /// The lifts of the authored witnesses, as designed.
    static let authoredLifts: [Int] = [0, 1, 2, 1, 2, 2, 2, 2, 1, 3]
    /// The changed plinths of the authored witnesses, as designed.
    static let authoredChanged: [Int] = [1, 1, 2, 3, 4, 3, 3, 4, 5, 6]
    /// The largest board count checked by the brute force (the judgement digest's limit).
    static let bruteForceCap: Int = 4_096
    /// The output path of the test-only write switch, or nil.
    static let writePath: String? = {
        guard let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty else { return nil }
        return path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, SpireCurriculumError> = Result { () throws(SpireCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, SpireCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, SpireCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, SpireCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, SpireCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, SpireCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, SpireCurriculumError> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
        }
    }

    /// Compiles `band` of the standard manifest, printing `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<BandPart, SpireCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, SpireCurriculumError> = Result { () throws(SpireCurriculumError) in
            try Compiler.compileDetailed(Manifest.standard, band: band)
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

    /// The standard manifest with another seed (same shapes and authored recipes), or nil when refused.
    static func reseeded(_ seed: UInt64) -> Manifest? {
        let standard: Manifest = Manifest.standard
        let result: Result<Manifest, SpireCurriculumError> = Result { () throws(SpireCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "cas-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "cas", index: index)
    }

    /// The witness stored in `entry`, as `ColorAlchemySpiresReplay.verify` and the compiler's `ideas` take it.
    static func witness(_ entry: Entry) -> SpireWitness {
        SpireWitness(target: entry.target, moves: entry.moves, changedPlinths: entry.changedPlinths,
                     solvingStackings: entry.solvingStackings, work: 0, contrast: entry.contrast, certificate: nil)
    }

    /// The plinths of `level` in ascending cell order.
    static func plinths(_ level: Level) -> [Int] {
        var result: [Int] = []
        for cell in 0..<level.cells.count where level.isBuildable(cell) { result.append(cell) }
        return result
    }

    /// The stacks of one plinth (`BoundedStacks` over the tray kinds and the heights) in rank order.
    static func domain(_ level: Level) -> [[Int]] {
        let size: Int = BoundedStacks.count(alphabet: level.tray.count, maxHeight: level.heights) ?? 0
        var result: [[Int]] = []
        for rank in 0..<size {
            if let stack = BoundedStacks.stack(at: rank, alphabet: level.tray.count, maxHeight: level.heights) {
                result.append(stack)
            }
        }
        return result
    }

    /// The number of boards of `level` (the domain size to the power of the plinth count), saturating above 2²⁰.
    static func boardCount(_ level: Level) -> Int {
        let size: Int = domain(level).count
        var product: Int = 1
        for _ in plinths(level) {
            product *= size
            if product > 1 << 20 { return product }
        }
        return product
    }

    /// Every board the public rules solve (`ColorAlchemySpiresPuzzle.isSolved`: a board of the level within the tray
    /// and the judge's verdict), in odometer order over the plinths' rank vectors (T-R03G0503-012). Cost: one
    /// judgement per board; call only below ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> [SpireStacks] {
        let puzzle: Puzzle = Puzzle(level: level)
        let cells: [Int] = plinths(level)
        let stacks: [[Int]] = domain(level)
        var base: [[Int]] = []
        for cell in level.cells { base.append(cell.kind == .fixed ? cell.stack : []) }
        var ranks: [Int] = [Int](repeating: 0, count: cells.count)
        var found: [SpireStacks] = []
        for _ in 0..<boardCount(level) {
            var board: [[Int]] = base
            for position in 0..<cells.count { board[cells[position]] = stacks[ranks[position]] }
            let candidate: SpireStacks = SpireStacks(cells: board)
            if puzzle.isSolved(candidate) { found.append(candidate) }
            for position in 0..<ranks.count {
                ranks[position] += 1
                if ranks[position] < stacks.count { break }
                ranks[position] = 0
            }
        }
        return found
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(SpireCurriculumError) -> Void) -> SpireCurriculumError? {
        let result: Result<Void, SpireCurriculumError> = Result { () throws(SpireCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of the standard id and seed with `shapes` and `authored`, or its refusal.
    static func refusal(shapes: [SpireBandShape], authored: [SpireRecipe],
                        id: String = "color-alchemy-spires") -> SpireCurriculumError? {
        refusal { () throws(SpireCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other ranges and attempts (nil keeps the shape's own).
    static func reshaped(_ shape: SpireBandShape, rocks: ClosedRange<Int>? = nil, fixed: ClosedRange<Int>? = nil,
                         spare: ClosedRange<Int>? = nil, moves: ClosedRange<Int>? = nil,
                         attempts: Int? = nil) -> SpireBandShape {
        SpireBandShape(name: shape.name, rows: shape.rows, columns: shape.columns, heights: shape.heights,
                       kinds: shape.kinds, beams: shape.beams, rowsOnly: shape.rowsOnly, rocks: rocks ?? shape.rocks,
                       fixed: fixed ?? shape.fixed, spare: spare ?? shape.spare, moves: moves ?? shape.moves,
                       slack: shape.slack, attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: SpireRecipe, target: SpireStacks? = nil, start: SpireStacks? = nil,
                        beams: [SpireBeam]? = nil, slack: Int? = nil, idea: SpireIdea?? = nil,
                        note: String?? = nil) -> SpireRecipe {
        SpireRecipe(rows: recipe.rows, columns: recipe.columns, heights: recipe.heights, kinds: recipe.kinds,
                    target: target ?? recipe.target, start: start ?? recipe.start, tray: recipe.tray,
                    beams: beams ?? recipe.beams, slack: slack ?? recipe.slack, idea: idea ?? recipe.idea,
                    note: note ?? recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// The first recipe drawn for generated catalog index `index` of `shape` under `seed`: attempt k draws from
    /// `SeededRandom(derive(levelSeed, k))` with levelSeed = derive(seed, index) (the shared band filler's seeds).
    static func firstDrawn(_ shape: SpireBandShape, seed: UInt64, index: Int) -> SpireRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    /// The idea an authored recipe must use: its own, or its band's idea for `practice`.
    static func taughtIdea(_ recipe: SpireRecipe, band: Int) -> SpireIdea? {
        recipe.idea == .practice ? bandIdeas[band] : recipe.idea
    }

    /// The number of lifts in `moves`.
    static func lifts(_ moves: [SpireMove]) -> Int {
        var count: Int = 0
        for move in moves {
            if case .lift = move { count += 1 }
        }
        return count
    }

    // MARK: Authored recipes (research D7)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: SpireRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = band * Manifest.perBand + index % Manifest.authoredPerBand
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: 50)
        let accepted: Result<SpireWitness, CurriculumRejection> = Compiler.accept(
            level, target: recipe.target, moves: 1...50, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.solvingStackings == 1, "authored \(index)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(witness.moveCount == Self.authoredMoves[index], "authored \(index)")
        #expect(Self.lifts(witness.moves) == Self.authoredLifts[index], "authored \(index) moves \(witness.moves)")
        #expect(witness.changedPlinths == Self.authoredChanged[index], "authored \(index)")
        #expect(witness.moveCount + recipe.slack <= 50, "authored \(index)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        if Self.boardCount(level) <= Self.bruteForceCap {
            let solutions: [SpireStacks] = Self.bruteForce(level)
            let expected: [SpireStacks] = [recipe.target]
            #expect(solutions == expected, "authored \(index)")
        }
        let used: Set<SpireIdea> = Compiler.ideas(level, witness: witness)
        let taught: SpireIdea = try #require(Self.taughtIdea(recipe, band: band))
        #expect(used.contains(taught), "authored \(index) does not use \(taught): \(used)")
        for idea in used where idea != .practice {
            let introduced: Int = Self.introductions[idea] ?? Int.max
            #expect(introduced <= catalogIndex, "authored \(index) uses \(idea) before \(introduced)")
        }
        // Band rules of the authored levels: one height in bands 1–3, only band 5 on a 4 × 4 board.
        #expect(recipe.heights == (band < 3 ? 1 : 2), "authored \(index)")
        #expect((recipe.rows == 4 && recipe.columns == 4) == (band == 4), "authored \(index)")
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "color-alchemy-spires")
        #expect(catalog.id == Manifest.standard.id)
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.moveCount == entry.moves.count, "\(entry.level.id)")
            #expect(entry.moveCount >= 1, "\(entry.level.id)")
            #expect(entry.moveCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.solvingStackings == 1, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "cas-001")
        #expect(Self.levelID(99) == "cas-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected)")
    }

    @Test func noDuplicateFingerprintsOrGeometry() throws {
        let catalog: Curriculum = try Self.catalog()
        var fingerprints: Set<String> = []
        var keys: Set<String> = []
        for entry in catalog.entries {
            fingerprints.insert(entry.level.fingerprint)
            keys.insert(Compiler.geometryKey(entry.level))
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
    }

    // MARK: Uniqueness and witnesses (SC-001, SC-002)

    @Test(arguments: 0..<100) func uniqueCertifiedAnswerAndWitness(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        let id: String = level.id

        let result: SpireSolverResult = try ColorAlchemySpiresSolver.solve(level, budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.solvingStackings == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.moves == entry.moves, "\(id)")
        #expect(solved.changedPlinths == entry.changedPlinths, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")

        // `verify` checks the moves with the puzzle and replays them as actions on a fresh play with a commit,
        // requiring `solved` (plan amendment A5); the budget comparison completes the play check.
        #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
        #expect(entry.moveCount <= level.budget, "\(id)")
        let slack: Int = Manifest.standard.shapes[entry.band].slack
        #expect(level.budget == min(50, entry.moveCount + slack), "\(id)")

        let contrast: SpireContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: SpireStacks = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: SpireJudgement = ColorAlchemySpiresField.judge(level, stacks: moved)
        #expect(!judgement.isSolved, "\(id)")
        #expect(judgement.reason == contrast.reason, "\(id)")
    }

    /// Spec SC-002: the brute force and `PuzzleValidator.certify` on every level of at most 4,096 boards.
    @Test(arguments: 0..<100) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        guard Self.boardCount(level) <= Self.bruteForceCap else { return }

        let solutions: [SpireStacks] = Self.bruteForce(level)
        let expected: [SpireStacks] = [entry.target]
        #expect(solutions == expected, "\(level.id): solving stackings \(solutions)")

        let puzzle: Puzzle = Puzzle(level: level)
        let branching: Int = Self.plinths(level).count * (level.tray.count + 1)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: entry.moveCount,
                                                        maxBranching: branching, nodeBudget: 1_000_000)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.moves, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.moveCount, "\(level.id)")
    }

    /// At least the band-1 levels (6 plinths of 3 stacks each, 729 boards) reach the brute force.
    @Test func bruteForceCoversBandOne() throws {
        let catalog: Curriculum = try Self.catalog()
        var covered: Int = 0
        for entry in catalog.entries where Self.boardCount(entry.level) <= Self.bruteForceCap { covered += 1 }
        print("PROBE curriculum-brute-force-levels \(covered)")
        #expect(covered >= Manifest.perBand)
    }

    // MARK: Digest and resource (SC-004)

    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        #expect(digest.count == 64)
        if Self.pinnedDigest == "RECORD" {
            Issue.record("pin the curriculum digest \(digest) after two agreeing host runs")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func digestFollowsClarificationFour() throws {
        let catalog: Curriculum = try Self.catalog()
        var text: String = catalog.id + "\n"
        for entry in catalog.entries {
            var cells: [String] = []
            for stack in entry.target.cells {
                var kinds: [String] = []
                for kind in stack { kinds.append(String(kind)) }
                cells.append(kinds.joined(separator: ","))
            }
            text += "\(entry.level.fingerprint) \(entry.moveCount) " + cells.joined(separator: ";") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
    }

    @Test(arguments: 0..<5) func bandEqualsFreshCompile(band: Int) throws {
        guard Self.writePath == nil else { return }
        let fresh: [Entry] = try Self.freshPart(band).get().entries
        let catalog: Curriculum = try Self.catalog()
        let lower: Int = band * Manifest.perBand
        try #require(catalog.entries.count >= lower + Manifest.perBand)
        var stored: [Entry] = []
        for index in lower..<(lower + Manifest.perBand) { stored.append(catalog.entries[index]) }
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

    /// The stored rejection totals equal the sum of the five fresh bands' counts (FR-009, FR-010).
    @Test func rejectionTotalsEqualFreshCompile() throws {
        guard Self.writePath == nil else { return }
        let catalog: Curriculum = try Self.catalog()
        var totals: [String: Int] = [:]
        for band in 0..<Manifest.bandCount {
            let part: BandPart = try Self.freshPart(band).get()
            for (key, value) in part.rejections { totals[key, default: 0] += value }
        }
        #expect(totals == catalog.rejections)
    }

    @Test func writeFreshCatalogWhenAsked() throws {
        guard let path = Self.writePath else { return }
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let fresh: Curriculum = try Compiler.compile(Manifest.standard)
        print("PROBE curriculum-compile-seconds \(Self.seconds(clock.now - started))")
        let data: Data = fresh.encoded()
        try data.write(to: URL(fileURLWithPath: path))
        print("PROBE curriculum-digest \(fresh.digest)")
        print("PROBE curriculum-written \(data.count)")
        let decoded: Curriculum = try Curriculum.decode(data)
        #expect(decoded == fresh)
    }

    @Test func resourceIsCanonicalAndRoundTrips() throws {
        let catalog: Curriculum = try Self.catalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let stored: Data = try Curriculum.resourceBytes()
        #expect(stored == data, "the bundled resource is not the canonical encoding of its catalog")
        print("PROBE curriculum-bytes \(stored.count)")
        #expect(stored.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(data)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
    }

    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let catalog: Curriculum = try Self.catalog()
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed ^ 1))
        #expect(other.authored == standard.authored)
        for band in 0..<Manifest.bandCount {
            // The first generated position of the band: authored recipes use no draw.
            let index: Int = band * Manifest.perBand + Manifest.authoredPerBand
            let shape: SpireBandShape = standard.shapes[band]
            let first: SpireRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
            let second: SpireRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
            #expect(first != nil && second != nil, "band \(band)")
            #expect(first != second, "band \(band): another seed draws the same first recipe")
            for position in 0..<Manifest.authoredPerBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                let recipe: SpireRecipe = other.authored[band * Manifest.authoredPerBand + position]
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
            }
        }
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [SpireRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    continue
                }
                let recipe: SpireRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.budget == min(50, entry.moveCount + recipe.slack), "\(entry.level.id)")
                #expect(entry.level.startStacks != entry.target, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for (idea, index) in Self.introductions {
            #expect(catalog.entries[index].idea == idea, "\(idea) is introduced at \(index)")
        }
        for entry in catalog.entries {
            let used: Set<SpireIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.oneBeam), "\(entry.level.id)")
            for idea in used where idea != .practice {
                let introduced: Int = Self.introductions[idea] ?? Int.max
                #expect(introduced <= entry.index, "\(entry.level.id) uses \(idea) before \(introduced)")
            }
            if let idea = entry.idea {
                let taught: SpireIdea = idea == .practice ? Self.bandIdeas[entry.band] : idea
                #expect(used.contains(taught), "\(entry.level.id) does not use \(taught)")
            }
        }
    }

    // MARK: Progression (SC-006)

    @Test func movesRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            var moves: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                moves.append(catalog.entries[band * Manifest.perBand + position].moveCount)
            }
            for i in 1..<moves.count {
                #expect(moves[i - 1] <= moves[i], "band \(band) moves \(moves)")
            }
            let shape: SpireBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Variety (FR-011)

    @Test func varietyFromThePlanner() throws {
        let catalog: Curriculum = try Self.catalog()
        let palettes: Set<String> = Set(Self.paletteOrder)
        for entry in catalog.entries {
            #expect(palettes.contains(entry.palette), "\(entry.level.id) palette \(entry.palette)")
            #expect(Set(entry.variety.keys) == Set(Self.varietyRanges.keys), "\(entry.level.id)")
            for (name, range) in Self.varietyRanges {
                let value: Double = entry.variety[name] ?? .nan
                #expect(range.contains(value), "\(entry.level.id) \(name) \(value)")
            }
        }
        let spec: VarietySpec = Compiler.varietySpec
        #expect(spec.palettes == Self.paletteOrder)
        let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(
            spec, seed: catalog.seed, bands: Manifest.bandCount, perBand: Manifest.perBand)
        #expect(planned.count == catalog.entries.count)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007)

    @Test func manifestRefusalsCarryTheReasonCode() {
        let standard: Manifest = Manifest.standard
        let shapes: [SpireBandShape] = standard.shapes
        let authored: [SpireRecipe] = standard.authored
        var shapes4: [SpireBandShape] = shapes
        shapes4.removeLast()
        var authored9: [SpireRecipe] = authored
        authored9.removeLast()
        var noAttempts: [SpireBandShape] = shapes
        noAttempts[0] = Self.reshaped(noAttempts[0], attempts: 0)
        var longMoves: [SpireBandShape] = shapes
        longMoves[1] = Self.reshaped(longMoves[1], moves: 3...31)
        var wideSpare: [SpireBandShape] = shapes
        wideSpare[2] = Self.reshaped(wideSpare[2], spare: 0...2)
        var crowded: [SpireBandShape] = shapes
        crowded[3] = Self.reshaped(crowded[3], rocks: 0...6, fixed: 0...6)
        var longNote: [SpireRecipe] = authored
        let tooLong: String? = String(repeating: "n", count: 81)
        longNote[0] = Self.rebuilt(longNote[0], note: tooLong)
        var startSolves: [SpireRecipe] = authored
        startSolves[2] = Self.rebuilt(startSolves[2], start: startSolves[2].target)
        var badTarget: [SpireRecipe] = authored
        // Authored 0 with row 1 as ". A A": two A side by side and row 1's beam off its target.
        badTarget[0] = Self.rebuilt(badTarget[0], target: SpireStacks(cells: [[1], [0], [1], [], [0], [0]]))
        var badBeam: [SpireRecipe] = authored
        let strayBeams: [SpireBeam] = [SpireBeam(axis: .row, index: 5, height: 0, source: HueStep(wrapping: 0),
                                                 target: HueStep(wrapping: 0))]
        badBeam[1] = Self.rebuilt(badBeam[1], beams: strayBeams)
        var bigSlack: [SpireRecipe] = authored
        bigSlack[3] = Self.rebuilt(bigSlack[3], slack: 11)
        var noIdea: [SpireRecipe] = authored
        let missing: SpireIdea? = nil
        noIdea[4] = Self.rebuilt(noIdea[4], idea: .some(missing))

        var cases: [(SpireCurriculumError?, SpireCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Color_Alchemy"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        cases.append((Self.refusal(shapes: noAttempts, authored: authored), .shape(band: 0, reason: "attempts")))
        cases.append((Self.refusal(shapes: longMoves, authored: authored), .shape(band: 1, reason: "moves")))
        cases.append((Self.refusal(shapes: wideSpare, authored: authored), .shape(band: 2, reason: "spare")))
        cases.append((Self.refusal(shapes: crowded, authored: authored), .shape(band: 3, reason: "fixed")))
        cases.append((Self.refusal(shapes: shapes, authored: longNote), .recipe(index: 0, reason: "note")))
        cases.append((Self.refusal(shapes: shapes, authored: startSolves),
                      .recipe(index: 2, reason: "r3-g05.start")))
        cases.append((Self.refusal(shapes: shapes, authored: badTarget), .recipe(index: 0, reason: "target")))
        cases.append((Self.refusal(shapes: shapes, authored: badBeam), .recipe(index: 1, reason: "r3-g05.beam")))
        cases.append((Self.refusal(shapes: shapes, authored: bigSlack), .recipe(index: 3, reason: "slack")))
        cases.append((Self.refusal(shapes: shapes, authored: noIdea), .recipe(index: 4, reason: "idea")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g05.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
    }

    @Test func storedFormRefusalsCarryTheReasonCode() {
        let empty: Curriculum = Curriculum(id: "refusal", seed: 1, entries: [], rejections: [:])
        let text: String = String(decoding: empty.encoded(), as: UTF8.self)
        let schemaTwo: Data = Data(text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2").utf8)
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: Data = Data(text.replacingOccurrences(of: empty.digest, with: zeros).utf8)
        let shortSeed: Data = Data(text.replacingOccurrences(of: "\"0000000000000001\"", with: "\"1\"").utf8)
        let upperSeed: Data = Data(text.replacingOccurrences(of: "\"0000000000000001\"",
                                                             with: "\"000000000000000A\"").utf8)
        let malformed: Data = Data("{\"schema\":1,\"entries\":[".utf8)
        let placeholder: Data = Data("{}\n".utf8)
        let inputs: [(Data, SpireCurriculumError)] = [
            (schemaTwo, .schema(2)), (tampered, .digest), (shortSeed, .resource), (upperSeed, .resource),
            (malformed, .resource), (placeholder, .resource),
        ]
        for (data, expected) in inputs {
            let found: SpireCurriculumError? = Self.refusal { () throws(SpireCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g05.curriculum")
        }
        let accepted: SpireCurriculumError? = Self.refusal { () throws(SpireCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    @Test func storedRowsRoundTrip() {
        var reasons: [SpireBlock] = []
        reasons.append(.wrongHue(beam: 3))
        reasons.append(.conflict(SpireConflict(pair: CellPair(first: 1, second: 5), height: 1)))
        for reason in reasons {
            let text: String = Curriculum.reasonText(reason)
            #expect(Curriculum.reason(text: text) == reason, "\(text)")
        }
        #expect(Curriculum.reasonText(.wrongHue(beam: 0)) == "hue.0")
        let bad: [String] = ["", "-", "hue", "hue.", "hue.01", "hue.1.2", "conflict.1.0", "conflict.1-2", "beam.1",
                             "conflict.a-2.0", "conflict.1-2-3.0", "conflict.1-02.0"]
        for text in bad { #expect(Curriculum.reason(text: text) == nil, "\(text)") }
        let moves: [SpireMove] = [.place(cell: 4, kind: 0), .place(cell: 0, kind: 2), .lift(cell: 7)]
        for move in moves { #expect(Curriculum.move(row: Curriculum.moveRow(move)) == move, "\(move)") }
        #expect(Curriculum.moveRow(.lift(cell: 2)) == [2, -1])
        let badRows: [[Int]] = [[], [1], [1, -2], [1, 0, 0]]
        for row in badRows { #expect(Curriculum.move(row: row) == nil, "\(row)") }
    }

    /// An authored recipe that passes the manifest but not the compiler's checks refuses the whole band: authored 0
    /// with its row-1 beam removed leaves row 1 free for spare discs (more than one solving stacking).
    @Test func failingAuthoredRecipeRefusesTheBand() throws {
        let standard: Manifest = Manifest.standard
        var authored: [SpireRecipe] = standard.authored
        authored[0] = Self.rebuilt(authored[0], beams: [authored[0].beams[0]])
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: SpireCurriculumError? = Self.refusal { () throws(SpireCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found == .recipe(index: 0, reason: "ambiguous"))
        #expect(found?.reasonCode == "r3-g05.curriculum")
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [SpireBandShape] = standard.shapes
        // Six single-height plinths are at most 12 moves from any target, so 25 … 30 cannot be accepted.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: SpireCurriculumError? = Self.refusal { () throws(SpireCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g05.curriculum")
        guard case .some(.exhausted(let band, let level, let rejections)) = found else {
            Issue.record("expected exhaustion, found \(String(describing: found))")
            return
        }
        #expect(band == 0)
        #expect(level == Manifest.authoredPerBand)
        var total: Int = 0
        for (_, count) in rejections { total += count }
        #expect(total == 1, "rejections \(rejections)")
    }

    /// A geometry key repeated across bands refuses the whole compilation with the later level.
    @Test func crossBandDuplicateRefusesTheCatalog() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [SpireBandShape] = [SpireBandShape](repeating: standard.shapes[0], count: standard.shapes.count)
        var authored: [SpireRecipe] = standard.authored
        authored[Manifest.authoredPerBand] = authored[0]
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: authored)
        let found: SpireCurriculumError? = Self.refusal { () throws(SpireCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(found?.reasonCode == "r3-g05.curriculum")
        let expected: SpireCurriculumError = .exhausted(band: 1, level: Manifest.perBand, rejections: ["duplicate": 1])
        #expect(found == expected, "found \(String(describing: found))")
    }

    @Test func extremeSeedsAreAccepted() {
        let zero: Manifest? = Self.reseeded(0)
        let largest: Manifest? = Self.reseeded(UInt64.max)
        #expect(zero?.seed == 0)
        #expect(largest?.seed == UInt64.max)
        #expect(CurriculumText.seedHex(UInt64.max) == "ffffffffffffffff")
        #expect(CurriculumText.seedHex(0) == "0000000000000000")
        let catalogs: [Curriculum] = [Curriculum(id: "seeds", seed: 0, entries: [], rejections: [:]),
                                      Curriculum(id: "seeds", seed: UInt64.max, entries: [], rejections: [:])]
        for catalog in catalogs {
            let decoded: Result<Curriculum, SpireCurriculumError> = Result { () throws(SpireCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "color-alchemy-spires")
        #expect(standard.seed == 0x4341_5350_4952_4553)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        let expectedNames: [String] = ["one-beam", "crossing", "fixed-spire", "stacking", "wide-board"]
        #expect(names == expectedNames)
        // The spec's band table after the planning probe (research D6).
        let rows: [Int] = [2, 3, 3, 3, 4]
        let columns: [Int] = [3, 3, 4, 4, 4]
        let heights: [Int] = [1, 1, 1, 2, 2]
        let kinds: [Int] = [2, 3, 3, 2, 2]
        let beams: [ClosedRange<Int>] = [1...2, 3...4, 4...5, 4...6, 5...8]
        let rowsOnly: [Bool] = [true, false, false, false, false]
        let rocks: [ClosedRange<Int>] = [0...0, 1...2, 1...2, 1...2, 3...4]
        let fixed: [ClosedRange<Int>] = [0...0, 0...0, 1...2, 1...2, 1...2]
        let spare: [ClosedRange<Int>] = [1...1, 1...1, 0...1, 0...1, 0...0]
        let moves: [ClosedRange<Int>] = [1...3, 2...5, 3...7, 4...9, 5...11]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: SpireBandShape = standard.shapes[band]
            #expect(shape.rows == rows[band], "band \(band)")
            #expect(shape.columns == columns[band], "band \(band)")
            #expect(shape.heights == heights[band], "band \(band)")
            #expect(shape.kinds == kinds[band], "band \(band)")
            #expect(shape.beams == beams[band], "band \(band)")
            #expect(shape.rowsOnly == rowsOnly[band], "band \(band)")
            #expect(shape.rocks == rocks[band], "band \(band)")
            #expect(shape.fixed == fixed[band], "band \(band)")
            #expect(shape.spare == spare[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts == 400, "band \(band)")
        }
        var ideas: [SpireIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [SpireIdea?] = [.oneBeam, .liftFirst, .crossing, .rock, .fixedSpire, .scarceTray, .stacking,
                                      .deepStack, .wideBoard, .practice]
        #expect(ideas == expected)
        for index in 0..<standard.authored.count {
            let recipe: SpireRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            let band: Int = index / Manifest.authoredPerBand
            #expect(recipe.slack == slack[band], "authored \(index)")
            #expect(recipe.rows == rows[band] && recipe.columns == columns[band], "authored \(index)")
            #expect(recipe.heights == heights[band], "authored \(index)")
            #expect(recipe.kinds.count == recipe.rows * recipe.columns, "authored \(index)")
        }
    }
}
