// GradientLocksmithCurriculumTests — feature R03-G06-03 T-R03G0603-012 (agent C) (FR-R03G0603-001 … 012;
// SC-R03G0603-001 … 007; clarifications 1 … 4 and second-pass clarifications 1 … 4; research D4 … D9; plan amendments
// A1, A4, A5; contracts/curriculum.md). The stored catalog (`LockCurriculum.load()`, decoded once per process) is
// checked: 100 entries, 20 per band in band order, ids gl-001 … gl-100; per level the solver finds the stored witness
// with exactly one opening setting in the whole space and a certificate that
// `GradientLocksmithReplay.verifyCertificate` re-checks to 1, the witness verifies with
// `GradientLocksmithReplay.verify`, its actions (`GradientLocksmithReplay.actions(for:)`: the turns, then
// `commit(control: "commit", …)`, amendment A4) played through `GradientLocksmithPlay` leave it solved at the target
// with turnCount ≤ budget, and the contrast closes the lock with the stored reason; 0 duplicate fingerprints and
// geometry keys; on the levels of at most 4,096 free settings (S^F, the judgement digest's limit) a brute force with
// the public judgement finds exactly the target, and `PuzzleValidator.certify` with `GradientLocksmithPuzzle`
// (uniqueness `.goal`) is valid with shortest == turnCount. The 10 authored recipes pass the compiler's acceptance on
// their own (one opening setting; turns 1, 2, 3, 4, 4, 5, 5, 6, 7, 12 as designed), lie within their band's shape and
// use their idea and no later one. Each band of the standard manifest is compiled once per process (a shared static per
// band; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion) and its entries encode byte for byte equal
// to the stored band; the stored file is the canonical encoding of what it decodes to; with
// `VC_WRITE_CURRICULUM=<path>` the full catalog is compiled and written there instead (the band comparisons are
// skipped). The digest equals a pinned constant ("RECORD" until two host runs agree; the test prints `PROBE
// curriculum-digest <value>`); another seed changes each band's first drawn recipe and no authored level; the first 2
// entries of each band are the authored recipes in order with idea and note, and no entry uses an idea before its
// introduction; generated turns never decrease within a band and band medians rise strictly; palettes and variety
// values equal `LevelVarietyPlanner.planCurriculum` of the compiler's variety specification (research D8); at least 6
// refusals carry "r3-g06.curriculum"; a band with 1 attempt and an unreachable move range fails with `.exhausted`;
// seeds 0 and UInt64.max are accepted. Explicit types, plain loops, typed throws through `Result`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithCurriculumTests {
    typealias Curriculum = LockCurriculum
    typealias Manifest = LockCurriculumManifest
    typealias Compiler = GradientLocksmithCompiler
    typealias Level = GradientLocksmithLevel
    typealias Entry = LockCurriculumEntry
    typealias Puzzle = GradientLocksmithPuzzle
    typealias Replay = GradientLocksmithReplay
    typealias Lock = GradientLocksmithLock
    typealias Play = GradientLocksmithPlay

    /// The pinned catalog digest (T-R03G0603-015: equal in the writing run and two host runs, 2026-12-05).
    static let pinnedDigest: String = "86a647185391f4b99ed1193fc8267f733a5542d9b90bf9c411e54df80a36cc80"
    /// The variety palettes of research D8, in planner order.
    static let paletteOrder: [String] = ["iris", "opal", "aurora", "nacre", "corona"]
    /// The variety ranges of research D8.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "hueShift": -0.08...0.08, "ringScale": 0.85...1.15,
    ]
    /// The catalog index at which each idea is introduced (spec "Ideas", contract "Idea use").
    static let introductions: [LockIdea: Int] = [
        .onePin: 0, .turnBack: 1, .twoWheels: 20, .outerSeam: 21, .gearWith: 40, .gearAgainst: 41, .fixedRing: 60,
        .chain: 61, .bigLock: 80,
    ]
    /// The idea each band teaches last (the one a `practice` level repeats); band 5's practice repeats `bigLock`.
    static let bandIdeas: [LockIdea] = [.turnBack, .outerSeam, .gearAgainst, .chain, .bigLock]
    /// The turns of the authored recipes, as designed (research D7).
    static let authoredTurns: [Int] = [1, 2, 3, 4, 4, 5, 5, 6, 7, 12]
    /// The changed free wheels of the authored witnesses, as designed.
    static let authoredChanged: [Int] = [1, 1, 2, 2, 2, 2, 2, 2, 3, 3]
    /// The pin counts of the authored recipes, as designed (authored 0 teaches exactly one pin).
    static let authoredPins: [Int] = [1, 2, 2, 3, 3, 3, 4, 4, 5, 6]
    /// The largest free-setting count checked by the brute force (the judgement digest's limit).
    static let bruteForceCap: Int = 4_096
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The output path of the test-only write switch, or nil.
    static let writePath: String? = {
        guard let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty else { return nil }
        return path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, LockCurriculumError> = Result { () throws(LockCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, LockCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, LockCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, LockCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, LockCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, LockCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, LockCurriculumError> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
        }
    }

    /// Compiles `band` of the standard manifest (`compileDetailed`, whose entries are `compileBand`'s), printing
    /// `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<BandPart, LockCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, LockCurriculumError> = Result { () throws(LockCurriculumError) in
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
        let result: Result<Manifest, LockCurriculumError> = Result { () throws(LockCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "gl-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "gl", index: index)
    }

    /// The witness stored in `entry`, as `GradientLocksmithReplay.verify` and the compiler's `ideas` take it.
    static func witness(_ entry: Entry) -> LockWitness {
        LockWitness(target: entry.target, turns: entry.turns, changedWheels: entry.changedWheels,
                    openingSettings: entry.openingSettings, work: 0, contrast: entry.contrast, certificate: nil)
    }

    /// The number of free-wheel settings of `level` (S to the power of the free wheel count), saturating above 2²⁰.
    static func settingCount(_ level: Level) -> Int {
        var product: Int = 1
        for _ in level.freeWheels {
            product *= level.sectors
            if product > 1 << 20 { return product }
        }
        return product
    }

    /// Every setting the public judgement opens, over all free-wheel values in odometer order (last free wheel
    /// fastest), each turned into offsets by `GradientLocksmithLock.prefixOffsets`. Cost: one judgement per setting;
    /// call only below ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> [LockOffsets] {
        let free: Int = level.freeWheels.count
        var values: [Int] = [Int](repeating: 0, count: free)
        var found: [LockOffsets] = []
        for _ in 0..<settingCount(level) {
            let offsets: LockOffsets = Lock.prefixOffsets(level, free: values).offsets
            if Lock.judge(level, offsets: offsets).isOpen { found.append(offsets) }
            var position: Int = free - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < level.sectors { break }
                values[position] = 0
                position -= 1
            }
        }
        return found
    }

    /// The number of links from wheel `wheel` of `recipe` to its free root (0 for a fixed or free wheel).
    static func chainLength(_ recipe: LockRecipe, wheel: Int) -> Int {
        var links: Int = 0
        var current: Int = wheel
        while current >= 0 && current < recipe.drivers.count, let driver = recipe.drivers[current] {
            links += 1
            current = driver
            if links > recipe.drivers.count { break }
        }
        return links
    }

    /// The number of wheels of `recipe` of `kind`, wheel 0 excluded.
    static func count(_ recipe: LockRecipe, kind: WheelKind) -> Int {
        var total: Int = 0
        for wheel in 1..<recipe.kinds.count where recipe.kinds[wheel] == kind { total += 1 }
        return total
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(LockCurriculumError) -> Void) -> LockCurriculumError? {
        let result: Result<Void, LockCurriculumError> = Result { () throws(LockCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of the standard id and seed with `shapes` and `authored`, or its refusal.
    static func refusal(shapes: [LockBandShape], authored: [LockRecipe],
                        id: String = "gradient-locksmith") -> LockCurriculumError? {
        refusal { () throws(LockCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other ranges and attempts (nil keeps the shape's own).
    static func reshaped(_ shape: LockBandShape, sectors: ClosedRange<Int>? = nil, free: ClosedRange<Int>? = nil,
                         geared: ClosedRange<Int>? = nil, chain: Int? = nil, pins: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, attempts: Int? = nil) -> LockBandShape {
        LockBandShape(name: shape.name, sectors: sectors ?? shape.sectors, wheels: shape.wheels,
                      free: free ?? shape.free, geared: geared ?? shape.geared, chain: chain ?? shape.chain,
                      fixedRings: shape.fixedRings, pins: pins ?? shape.pins, moves: moves ?? shape.moves,
                      slack: shape.slack, attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: LockRecipe, target: [Int]? = nil, pins: [LockPin]? = nil, start: [Int]? = nil,
                        slack: Int? = nil, idea: LockIdea?? = nil, note: String?? = nil) -> LockRecipe {
        LockRecipe(sectors: recipe.sectors, paintings: recipe.paintings, kinds: recipe.kinds,
                   drivers: recipe.drivers, signs: recipe.signs, target: target ?? recipe.target,
                   pins: pins ?? recipe.pins, start: start ?? recipe.start, slack: slack ?? recipe.slack,
                   idea: idea ?? recipe.idea, note: note ?? recipe.note)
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
    static func firstDrawn(_ shape: LockBandShape, seed: UInt64, index: Int) -> LockRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    /// The idea an authored recipe must use: its own, or its band's idea for `practice`.
    static func taughtIdea(_ recipe: LockRecipe, band: Int) -> LockIdea? {
        recipe.idea == .practice ? bandIdeas[band] : recipe.idea
    }

    /// Whether any turn of `turns` has direction −1.
    static func turnsBack(_ turns: [LockMove]) -> Bool {
        for move in turns where move.direction == -1 { return true }
        return false
    }

    // MARK: Authored recipes (research D7)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: LockRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = band * Manifest.perBand + index % Manifest.authoredPerBand
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: Self.budgetCap)
        let target: LockOffsets = LockOffsets(wheels: recipe.target)
        let accepted: Result<LockWitness, CurriculumRejection> = Compiler.accept(
            level, target: target, moves: 1...Self.budgetCap, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.openingSettings == 1, "authored \(index)")
        #expect(witness.target == target, "authored \(index)")
        #expect(witness.turnCount == Self.authoredTurns[index], "authored \(index) turns \(witness.turns)")
        #expect(witness.changedWheels == Self.authoredChanged[index], "authored \(index)")
        #expect(recipe.pins.count == Self.authoredPins[index], "authored \(index)")
        #expect(witness.turnCount + recipe.slack <= Self.budgetCap, "authored \(index)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        #expect(Self.settingCount(level) <= Self.bruteForceCap, "authored \(index)")
        let solutions: [LockOffsets] = Self.bruteForce(level)
        let expected: [LockOffsets] = [target]
        #expect(solutions == expected, "authored \(index)")

        let used: Set<LockIdea> = Compiler.ideas(level, witness: witness)
        let taught: LockIdea = try #require(Self.taughtIdea(recipe, band: band))
        #expect(used.contains(taught), "authored \(index) does not use \(taught): \(used)")
        for idea in used where idea != .practice {
            let introduced: Int = Self.introductions[idea] ?? Int.max
            #expect(introduced <= catalogIndex, "authored \(index) uses \(idea) before \(introduced)")
        }
        // The first lock turns forward only; the second needs the shorter way back.
        if index == 0 { #expect(!Self.turnsBack(witness.turns), "authored 0 turns back: \(witness.turns)") }
        if index == 1 { #expect(Self.turnsBack(witness.turns), "authored 1 does not turn back") }

        // Each authored recipe lies within its band's shape.
        let shape: LockBandShape = Manifest.standard.shapes[band]
        #expect(shape.sectors.contains(recipe.sectors), "authored \(index)")
        #expect(recipe.paintings.count == shape.wheels, "authored \(index)")
        #expect(shape.free.contains(Self.count(recipe, kind: .free)), "authored \(index)")
        #expect(shape.geared.contains(Self.count(recipe, kind: .geared)), "authored \(index)")
        #expect(shape.fixedRings.contains(Self.count(recipe, kind: .fixed)), "authored \(index)")
        #expect(shape.pins.contains(recipe.pins.count), "authored \(index)")
        #expect(shape.moves.contains(witness.turnCount), "authored \(index)")
        #expect(recipe.slack == shape.slack, "authored \(index)")
        for wheel in 0..<recipe.drivers.count {
            #expect(Self.chainLength(recipe, wheel: wheel) <= shape.chain, "authored \(index) wheel \(wheel)")
        }
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "gradient-locksmith")
        #expect(catalog.id == Manifest.standard.id)
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.turnCount == entry.turns.count, "\(entry.level.id)")
            #expect(entry.turnCount >= 1, "\(entry.level.id)")
            #expect(entry.turnCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.openingSettings == 1, "\(entry.level.id)")
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "gl-001")
        #expect(Self.levelID(99) == "gl-100")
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

        let result: LockSolverResult = try GradientLocksmithSolver.solve(level, budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.openingSettings == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.turns == entry.turns, "\(id)")
        #expect(solved.changedWheels == entry.changedWheels, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
        #expect(entry.turnCount <= level.budget, "\(id)")
        let slack: Int = Manifest.standard.shapes[entry.band].slack
        #expect(level.budget == min(Self.budgetCap, entry.turnCount + slack), "\(id)")

        // Amendment A4: the witness actions (turns, then a commit) played through the public play.
        var play: Play = Play(level: level)
        let actions: [GradientLocksmithAction] = Replay.actions(for: Self.witness(entry))
        #expect(actions.count == entry.turnCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.state.status == .solved, "\(id)")
        #expect(play.state.offsets == entry.target, "\(id)")
        #expect(play.state.movesSpent == entry.turnCount, "\(id)")

        let contrast: LockContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: LockOffsets = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: LockJudgement = Lock.judge(level, offsets: moved)
        #expect(!judgement.isOpen, "\(id)")
        #expect(judgement.reason == contrast.reason, "\(id)")
    }

    /// Spec SC-002: the brute force and `PuzzleValidator.certify` on every level of at most 4,096 free settings.
    @Test(arguments: 0..<100) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        guard Self.settingCount(level) <= Self.bruteForceCap else { return }

        let solutions: [LockOffsets] = Self.bruteForce(level)
        let expected: [LockOffsets] = [entry.target]
        #expect(solutions == expected, "\(level.id): opening settings \(solutions)")

        // Every free wheel reaches any offset within ⌊S/2⌋ turns, so this depth covers the shortest witness.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = max(1, level.freeWheels.count * (level.sectors / 2))
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth, maxBranching: 64,
                                                        nodeBudget: 1_000_000)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.turns, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.turnCount, "\(level.id)")
        #expect(certificate.solvedStates == 1, "\(level.id)")
    }

    /// Bands 1 … 3 (at most 8² = 64 free settings) always reach the brute force.
    @Test func bruteForceCoversTheFirstBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var covered: Int = 0
        for entry in catalog.entries where Self.settingCount(entry.level) <= Self.bruteForceCap { covered += 1 }
        print("PROBE curriculum-brute-force-levels \(covered)")
        #expect(covered >= 3 * Manifest.perBand)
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
            var offsets: [String] = []
            for offset in entry.target.wheels { offsets.append(String(offset)) }
            text += "\(entry.level.fingerprint) \(entry.turnCount) " + offsets.joined(separator: ",") + "\n"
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
            let shape: LockBandShape = standard.shapes[band]
            let first: LockRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
            let second: LockRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
            #expect(first != nil && second != nil, "band \(band)")
            #expect(first != second, "band \(band): another seed draws the same first recipe")
            for position in 0..<Manifest.authoredPerBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                let recipe: LockRecipe = other.authored[band * Manifest.authoredPerBand + position]
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
            }
        }
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [LockRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    continue
                }
                let recipe: LockRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target.wheels == recipe.target, "\(entry.level.id)")
                #expect(entry.level.startOffsets.wheels == recipe.start, "\(entry.level.id)")
                #expect(entry.level.budget == min(Self.budgetCap, entry.turnCount + recipe.slack),
                        "\(entry.level.id)")
                #expect(entry.level.startOffsets != entry.target, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for (idea, index) in Self.introductions {
            #expect(catalog.entries[index].idea == idea, "\(idea) is introduced at \(index)")
        }
        for entry in catalog.entries {
            let used: Set<LockIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.onePin), "\(entry.level.id)")
            for idea in used where idea != .practice {
                let introduced: Int = Self.introductions[idea] ?? Int.max
                #expect(introduced <= entry.index, "\(entry.level.id) uses \(idea) before \(introduced)")
            }
            if let idea = entry.idea {
                let taught: LockIdea = idea == .practice ? Self.bandIdeas[entry.band] : idea
                #expect(used.contains(taught), "\(entry.level.id) does not use \(taught)")
            }
        }
    }

    // MARK: Progression (SC-006)

    @Test func turnsRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            var turns: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                turns.append(catalog.entries[band * Manifest.perBand + position].turnCount)
            }
            for i in 1..<turns.count {
                #expect(turns[i - 1] <= turns[i], "band \(band) turns \(turns)")
            }
            let shape: LockBandShape = Manifest.standard.shapes[band]
            for value in turns { #expect(shape.moves.contains(value), "band \(band) turns \(value)") }
            medians.append(Self.median(turns))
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
        let shapes: [LockBandShape] = standard.shapes
        let authored: [LockRecipe] = standard.authored
        var shapes4: [LockBandShape] = shapes
        shapes4.removeLast()
        var authored9: [LockRecipe] = authored
        authored9.removeLast()
        var narrowSectors: [LockBandShape] = shapes
        narrowSectors[0] = Self.reshaped(narrowSectors[0], sectors: 2...6)
        var noAttempts: [LockBandShape] = shapes
        noAttempts[0] = Self.reshaped(noAttempts[0], attempts: 0)
        var longMoves: [LockBandShape] = shapes
        longMoves[1] = Self.reshaped(longMoves[1], moves: 3...31)
        var noChain: [LockBandShape] = shapes
        noChain[2] = Self.reshaped(noChain[2], chain: 0)
        var tooFew: [LockBandShape] = shapes
        // Band 4 (5 wheels) with at most 1 free, 1 geared and 1 fixed ring cannot fill its 4 rings.
        tooFew[3] = Self.reshaped(tooFew[3], free: 1...1, geared: 1...1)
        var noPins: [LockBandShape] = shapes
        noPins[4] = Self.reshaped(noPins[4], pins: 0...10)
        var longNote: [LockRecipe] = authored
        let tooLong: String? = String(repeating: "n", count: 81)
        longNote[0] = Self.rebuilt(longNote[0], note: tooLong)
        var startOpens: [LockRecipe] = authored
        startOpens[2] = Self.rebuilt(startOpens[2], start: startOpens[2].target)
        var badTarget: [LockRecipe] = authored
        // Authored 0 at offset 2: hue 11 under the pin that needs 7.
        badTarget[0] = Self.rebuilt(badTarget[0], target: [0, 2])
        var badPin: [LockRecipe] = authored
        var strayPins: [LockPin] = authored[1].pins
        strayPins.append(LockPin(seam: 5, spoke: 0, delta: 3))
        badPin[1] = Self.rebuilt(badPin[1], pins: strayPins)
        var bigSlack: [LockRecipe] = authored
        bigSlack[3] = Self.rebuilt(bigSlack[3], slack: 11)
        var noIdea: [LockRecipe] = authored
        let missing: LockIdea? = nil
        noIdea[4] = Self.rebuilt(noIdea[4], idea: .some(missing))

        var cases: [(LockCurriculumError?, LockCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Gradient_Locksmith"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        cases.append((Self.refusal(shapes: narrowSectors, authored: authored), .shape(band: 0, reason: "sectors")))
        cases.append((Self.refusal(shapes: noAttempts, authored: authored), .shape(band: 0, reason: "attempts")))
        cases.append((Self.refusal(shapes: longMoves, authored: authored), .shape(band: 1, reason: "moves")))
        cases.append((Self.refusal(shapes: noChain, authored: authored), .shape(band: 2, reason: "chain")))
        cases.append((Self.refusal(shapes: tooFew, authored: authored), .shape(band: 3, reason: "fixedRings")))
        cases.append((Self.refusal(shapes: noPins, authored: authored), .shape(band: 4, reason: "pins")))
        cases.append((Self.refusal(shapes: shapes, authored: longNote), .recipe(index: 0, reason: "note")))
        cases.append((Self.refusal(shapes: shapes, authored: startOpens),
                      .recipe(index: 2, reason: "r3-g06.start")))
        cases.append((Self.refusal(shapes: shapes, authored: badTarget), .recipe(index: 0, reason: "target")))
        cases.append((Self.refusal(shapes: shapes, authored: badPin), .recipe(index: 1, reason: "r3-g06.pin")))
        cases.append((Self.refusal(shapes: shapes, authored: bigSlack), .recipe(index: 3, reason: "slack")))
        cases.append((Self.refusal(shapes: shapes, authored: noIdea), .recipe(index: 4, reason: "idea")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g06.curriculum")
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
        let inputs: [(Data, LockCurriculumError)] = [
            (schemaTwo, .schema(2)), (tampered, .digest), (shortSeed, .resource), (upperSeed, .resource),
            (malformed, .resource), (placeholder, .resource),
        ]
        for (data, expected) in inputs {
            let found: LockCurriculumError? = Self.refusal { () throws(LockCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g06.curriculum")
        }
        let accepted: LockCurriculumError? = Self.refusal { () throws(LockCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// A stored entry whose turn count, turn row, contrast text or idea is malformed is refused as `resource`.
    @Test func malformedStoredEntriesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = try #require(catalog.entries.first)
        let single: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: [entry], rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        let count: String = "\"turnCount\":\(entry.turnCount)"
        #expect(text.contains(count))
        let wrongCount: String = text.replacingOccurrences(of: count, with: "\"turnCount\":\(entry.turnCount + 1)")
        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        let unknownIdea: String = text.replacingOccurrences(of: idea, with: "\"idea\":\"twoPins\"")
        var bad: [String] = [wrongCount, unknownIdea]
        if let contrast = entry.contrast {
            let reason: String = "\"reason\":\"" + Curriculum.reasonText(contrast.reason) + "\""
            #expect(text.contains(reason))
            bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"pin.01.0\""))
        }
        for corrupted in bad {
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: LockCurriculumError? = Self.refusal { () throws(LockCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
        }
        let intact: LockCurriculumError? = Self.refusal { () throws(LockCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    @Test func storedRowsRoundTrip() {
        var reasons: [LockReason] = []
        reasons.append(.pinUnmet(seam: 0, spoke: 3))
        reasons.append(.conflict(seam: 2, spoke: 11))
        for reason in reasons {
            let text: String = Curriculum.reasonText(reason)
            #expect(Curriculum.reason(text: text) == reason, "\(text)")
        }
        #expect(Curriculum.reasonText(.pinUnmet(seam: 1, spoke: 0)) == "pin.1.0")
        #expect(Curriculum.reasonText(.conflict(seam: 0, spoke: 4)) == "conflict.0.4")
        let bad: [String] = ["", "-", "pin", "pin.1", "pin.01.2", "pin.1.2.3", "conflict.a.1", "hue.1.2", "pin.-1.2",
                             "conflict.1.", "Pin.1.2"]
        for text in bad { #expect(Curriculum.reason(text: text) == nil, "\(text)") }
        let moves: [LockMove] = [LockMove(wheel: 1, direction: 1), LockMove(wheel: 4, direction: -1)]
        for move in moves { #expect(Curriculum.move(row: Curriculum.moveRow(move)) == move, "\(move)") }
        #expect(Curriculum.moveRow(LockMove(wheel: 2, direction: -1)) == [2, -1])
        let badRows: [[Int]] = [[], [1], [1, 0], [1, 2], [1, -2], [-1, 1], [1, 1, 1]]
        for row in badRows { #expect(Curriculum.move(row: row) == nil, "\(row)") }
    }

    /// An authored recipe that passes the manifest but not the compiler's checks refuses the whole band: authored 3
    /// without its two outer-seam pins leaves wheel 2 four opening offsets (more than one opening setting).
    @Test func failingAuthoredRecipeRefusesTheBand() throws {
        let standard: Manifest = Manifest.standard
        var authored: [LockRecipe] = standard.authored
        var innerPins: [LockPin] = []
        for pin in authored[3].pins where pin.seam == 0 { innerPins.append(pin) }
        authored[3] = Self.rebuilt(authored[3], pins: innerPins)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: LockCurriculumError? = Self.refusal { () throws(LockCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 1)
        }
        #expect(found == .recipe(index: 3, reason: "ambiguous"))
        #expect(found?.reasonCode == "r3-g06.curriculum")
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [LockBandShape] = standard.shapes
        // One free wheel of at most 6 sectors is at most 3 turns from any target, so 25 … 30 cannot be accepted.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: LockCurriculumError? = Self.refusal { () throws(LockCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g06.curriculum")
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
        let shapes: [LockBandShape] = [LockBandShape](repeating: standard.shapes[0], count: standard.shapes.count)
        var authored: [LockRecipe] = standard.authored
        authored[Manifest.authoredPerBand] = authored[0]
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: authored)
        let found: LockCurriculumError? = Self.refusal { () throws(LockCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(found?.reasonCode == "r3-g06.curriculum")
        let expected: LockCurriculumError = .exhausted(band: 1, level: Manifest.perBand, rejections: ["duplicate": 1])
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
            let decoded: Result<Curriculum, LockCurriculumError> = Result { () throws(LockCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "gradient-locksmith")
        #expect(standard.seed == 0x4752_4144_4C4F_434B)
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "GradientLocksmithCurriculum")
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        let expectedNames: [String] = ["one-wheel", "two-wheels", "gears", "rings-and-chains", "big-locks"]
        #expect(names == expectedNames)
        // The spec's band table (research D6: no band narrowed).
        let sectors: [ClosedRange<Int>] = [4...6, 5...7, 6...8, 7...10, 9...12]
        let wheels: [Int] = [2, 3, 4, 5, 6]
        let free: [ClosedRange<Int>] = [1...1, 2...2, 2...2, 2...3, 3...4]
        let geared: [ClosedRange<Int>] = [0...0, 0...0, 1...1, 1...2, 1...2]
        let chain: [Int] = [0, 0, 1, 2, 3]
        let fixedRings: [ClosedRange<Int>] = [0...0, 0...0, 0...0, 0...1, 0...1]
        let pins: [ClosedRange<Int>] = [1...2, 2...4, 3...6, 4...8, 5...10]
        let moves: [ClosedRange<Int>] = [1...3, 2...5, 3...7, 4...9, 5...12]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: LockBandShape = standard.shapes[band]
            #expect(shape.sectors == sectors[band], "band \(band)")
            #expect(shape.wheels == wheels[band], "band \(band)")
            #expect(shape.free == free[band], "band \(band)")
            #expect(shape.geared == geared[band], "band \(band)")
            #expect(shape.chain == chain[band], "band \(band)")
            #expect(shape.fixedRings == fixedRings[band], "band \(band)")
            #expect(shape.pins == pins[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts >= 1 && shape.attempts <= 10_000, "band \(band)")
        }
        var ideas: [LockIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [LockIdea?] = [.onePin, .turnBack, .twoWheels, .outerSeam, .gearWith, .gearAgainst, .fixedRing,
                                     .chain, .bigLock, .practice]
        #expect(ideas == expected)
        for index in 0..<standard.authored.count {
            let recipe: LockRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.kinds.first == .fixed, "authored \(index)")
            #expect(recipe.paintings.count == recipe.kinds.count, "authored \(index)")
            #expect(recipe.drivers.count == recipe.kinds.count && recipe.signs.count == recipe.kinds.count,
                    "authored \(index)")
        }
    }
}
