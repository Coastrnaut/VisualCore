// PrismSymphonyCurriculumTests — feature R03-G03-03 T-R03G0303-009 (agent C) (FR-R03G0303-001 … 012;
// SC-R03G0303-001 … 007; clarifications 1 … 4; research D4 … D8; contracts/curriculum.md). The stored catalog
// (`PrismCurriculum.load()`, decoded once per process) is checked: 100 entries, 20 per band in band order, ids ps-001 …
// ps-100; per level the solver finds the stored witness with exactly one solving setting in the whole space and a
// certificate that `PrismSymphonyReplay.verifyCertificate` re-checks to 1, the witness verifies with
// `PrismSymphonyReplay.verify`, its turns played on a fresh `PrismSymphonyPlay` solve within the budget, and the
// contrast breaks the solution with the stored block; 0 duplicate fingerprints and geometry keys; on bands 1–4 (80
// levels, at most 3,125 settings each) a brute force with the public judge finds exactly the target, and
// `PuzzleValidator.certify` with `PrismSymphonyPuzzle` (uniqueness `.goal` within the turns) is valid with shortest
// == turns. The 10 authored recipes pass the compiler's acceptance on their own (one solving setting, the turn counts
// designed with a model of the judge: 3, 3, 4, 5, 5, 8, 7, 10, 9, 12) and use their idea and no later one. Each band
// of the standard manifest is compiled once per process (a shared static per band; `PROBE
// curriculum-compile-seconds <s> band <b>`, no time assertion) and its entries encode byte for byte equal to the
// stored band; the stored file is the canonical encoding of what it decodes to; with `VC_WRITE_CURRICULUM=<path>` the
// full catalog is compiled and written there instead (the band comparisons are skipped). The digest equals a pinned
// constant ("RECORD" until two host runs agree; the test prints `PROBE curriculum-digest <value>`); another seed
// changes each band's first drawn recipe and no authored level; the first 2 entries of each band are the authored
// recipes in order with idea and note, and no entry uses an idea before its introduction; generated turns never
// decrease within a band and band medians rise strictly; palettes and variety values equal `LevelVarietyPlanner.plan`
// of the compiler's variety specification (research D8); at least 6 refusals carry "r3-g03.curriculum"; a band with 1
// attempt and an unreachable turn range fails with `.exhausted`; seeds 0 and UInt64.max are accepted.
// Explicit types, plain loops, typed throws through `Result`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyCurriculumTests {
    typealias Curriculum = PrismCurriculum
    typealias Manifest = PrismCurriculumManifest
    typealias Compiler = PrismSymphonyCompiler
    typealias Level = PrismSymphonyLevel
    typealias Entry = PrismCurriculumEntry

    /// The pinned catalog digest; "RECORD" until two agreeing host runs (T-R03G0303-012).
    static let pinnedDigest: String = "d6850559af3f60a1156144d097dfcab0b3f381e57b011cea1baedb11cc456f65"
    /// The variety palettes of research D8, in planner order.
    static let paletteOrder: [String] = ["prism", "opal", "nebula", "glacier", "sunset"]
    /// The variety ranges of research D8.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "hueShift": -0.08...0.08, "tubeScale": 0.8...1.2,
    ]
    /// The catalog index at which each idea is introduced (spec clarification 3, data model).
    static let introductions: [PrismIdea: Int] = [
        .oneChord: 0, .turnBack: 1, .twoChords: 20, .sharedPrism: 21, .neighbours: 40, .fixedRoot: 60,
        .newChords: 80,
    ]
    /// The idea each band teaches first (the one a `practice` level repeats).
    static let bandIdeas: [PrismIdea] = [.turnBack, .sharedPrism, .neighbours, .fixedRoot, .newChords]
    /// The fewest turns of the authored recipes, measured with the model of the judge (research D7).
    static let authoredTurns: [Int] = [3, 3, 4, 5, 5, 8, 7, 10, 9, 12]
    /// The fewest sets of the authored recipes, measured with the model of the judge.
    static let authoredSets: [Int] = [2, 2, 3, 3, 4, 4, 4, 5, 5, 5]
    /// The largest setting count checked by the brute force (bands 1–4 stay within it).
    static let bruteForceCap: Int = 4_096
    /// The output path of the test-only write switch, or nil.
    static let writePath: String? = {
        guard let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty else { return nil }
        return path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, PrismCurriculumError> = Result { () throws(PrismCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, PrismCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, PrismCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, PrismCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, PrismCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, PrismCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, PrismCurriculumError> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
        }
    }

    /// Compiles `band` of the standard manifest, printing `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<BandPart, PrismCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, PrismCurriculumError> = Result { () throws(PrismCurriculumError) in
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
        let result: Result<Manifest, PrismCurriculumError> = Result { () throws(PrismCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "ps-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        return "ps-" + String(repeating: "0", count: max(0, 3 - number.count)) + number
    }

    /// The witness stored in `entry`, as `PrismSymphonyReplay.verify` and the compiler's `ideas` take it.
    static func witness(_ entry: Entry) -> PrismWitness {
        PrismWitness(target: entry.target, turns: entry.turns, fewestSets: entry.fewestSets,
                     solvingSettings: entry.solvingSettings, work: 0, contrast: entry.contrast, certificate: nil)
    }

    /// The number of settings of `level` (the product of the allowed-list lengths).
    static func settingsCount(_ level: Level) -> Int {
        var product: Int = 1
        for prism in level.prisms { product *= prism.allowed.count }
        return product
    }

    /// The setting after `setting` in odometer order (prism 0 fastest); wraps to all zero.
    static func advance(_ setting: inout PrismSettings, in level: Level) {
        for p in 0..<level.prisms.count {
            setting.indices[p] += 1
            if setting.indices[p] < level.prisms[p].allowed.count { return }
            setting.indices[p] = 0
        }
    }

    /// Every solving setting of `level`, by the public judge over the whole space.
    static func bruteForce(_ level: Level) -> [PrismSettings] {
        var setting: PrismSettings = PrismSettings(indices: [Int](repeating: 0, count: level.prisms.count))
        var found: [PrismSettings] = []
        for _ in 0..<settingsCount(level) {
            if PrismSymphonyField.judge(level, setting).isSolved { found.append(setting) }
            advance(&setting, in: level)
        }
        return found
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(PrismCurriculumError) -> Void) -> PrismCurriculumError? {
        let result: Result<Void, PrismCurriculumError> = Result { () throws(PrismCurriculumError) in try body() }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// `shape` with another turn range and attempt count.
    static func reshaped(_ shape: PrismBandShape, turns: ClosedRange<Int>, attempts: Int) -> PrismBandShape {
        PrismBandShape(name: shape.name, adjustable: shape.adjustable, listLengths: shape.listLengths,
                       fixed: shape.fixed, shared: shape.shared, junctions: shape.junctions, kinds: shape.kinds,
                       fixedRoots: shape.fixedRoots, pairs: shape.pairs, turns: turns, slack: shape.slack,
                       attempts: attempts)
    }

    /// `recipe` with another note.
    static func renoted(_ recipe: PrismRecipe, note: String?) -> PrismRecipe {
        PrismRecipe(prisms: recipe.prisms, voices: recipe.voices, junctions: recipe.junctions,
                    neighbours: recipe.neighbours, target: recipe.target, slack: recipe.slack, idea: recipe.idea,
                    note: note)
    }

    /// `recipe` with other prisms, voices, pairs and target.
    static func rebuilt(_ recipe: PrismRecipe, prisms: [SpectralPrism]? = nil, voices: [SpectralVoice]? = nil,
                        neighbours: [NeighbourPair]? = nil, target: PrismSettings? = nil) -> PrismRecipe {
        PrismRecipe(prisms: prisms ?? recipe.prisms, voices: voices ?? recipe.voices, junctions: recipe.junctions,
                    neighbours: neighbours ?? recipe.neighbours, target: target ?? recipe.target,
                    slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// The first recipe drawn for generated catalog index `index` of `shape` under `seed`: attempt k draws from
    /// `SeededRandom(derive(levelSeed, k))` with levelSeed = derive(seed, index) (research D1).
    static func firstDrawn(_ shape: PrismBandShape, seed: UInt64, index: Int) -> PrismRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    /// The idea an authored recipe must use: its own, or its band's idea for `practice`.
    static func taughtIdea(_ recipe: PrismRecipe, band: Int) -> PrismIdea? {
        recipe.idea == .practice ? bandIdeas[band] : recipe.idea
    }

    // MARK: Authored recipes (research D7)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: PrismRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = band * Manifest.perBand + index % Manifest.authoredPerBand
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: 50)
        let accepted: Result<PrismWitness, CurriculumRejection> = Compiler.accept(level, target: recipe.target,
                                                                                 turns: 1...50, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.solvingSettings == 1, "authored \(index)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(witness.turnCount == Self.authoredTurns[index], "authored \(index)")
        #expect(witness.fewestSets == Self.authoredSets[index], "authored \(index)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try PrismSymphonyReplay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        if Self.settingsCount(level) <= Self.bruteForceCap {
            let solutions: [PrismSettings] = Self.bruteForce(level)
            let expected: [PrismSettings] = [recipe.target]
            #expect(solutions == expected, "authored \(index)")
        }
        let used: Set<PrismIdea> = Compiler.ideas(level, witness: witness)
        let taught: PrismIdea = try #require(Self.taughtIdea(recipe, band: band))
        #expect(used.contains(taught), "authored \(index) does not use \(taught): \(used)")
        for idea in used where idea != .practice {
            let introduced: Int = Self.introductions[idea] ?? Int.max
            #expect(introduced <= catalogIndex, "authored \(index) uses \(idea) before \(introduced)")
        }
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "prism-symphony")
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
            #expect(entry.solvingSettings == 1, "\(entry.level.id)")
            #expect(Self.settingsCount(entry.level) <= Manifest.maxSettings, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "ps-001")
        #expect(Self.levelID(99) == "ps-100")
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

        let result: PrismSolverResult = try PrismSymphonySolver.solve(level, budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.solvingSettings == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.turns == entry.turns, "\(id)")
        #expect(solved.fewestSets == entry.fewestSets, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try PrismSymphonyReplay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(PrismSymphonyReplay.verify(level, witness: Self.witness(entry)), "\(id)")
        var play: PrismSymphonyPlay = PrismSymphonyPlay(level: level)
        for action in PrismSymphonyReplay.turnActions(for: Self.witness(entry)) {
            if case .failure(let refused) = play.apply(action) { Issue.record("\(id): \(action) refused \(refused)") }
        }
        #expect(play.state.status == .solved, "\(id)")
        #expect(play.state.movesSpent <= level.budget, "\(id)")

        let contrast: PrismContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: level)
        let moved: PrismSettings = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: PrismJudgement = PrismSymphonyField.judge(level, moved)
        #expect(!judgement.isSolved, "\(id)")
        #expect(PrismSymphonyPlay.block(of: judgement) == contrast.block, "\(id)")
    }

    /// Spec SC-002: bands 1–4 (catalog indices 0 … 79, at most 3,125 settings each).
    @Test(arguments: 0..<80) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        let count: Int = Self.settingsCount(level)
        #expect(count <= Self.bruteForceCap, "\(level.id) has \(count) settings")
        guard count <= Self.bruteForceCap else { return }

        let solutions: [PrismSettings] = Self.bruteForce(level)
        let expected: [PrismSettings] = [entry.target]
        #expect(solutions == expected, "\(level.id): solving settings \(solutions)")

        let puzzle: PrismSymphonyPuzzle = PrismSymphonyPuzzle(level: level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: entry.turnCount)
        let puzzleLevel: PuzzleLevel<PrismSymphonyPuzzle> = try PuzzleLevel<PrismSymphonyPuzzle>(
            rulesID: puzzle.rulesID, start: level.startSettings, solution: entry.turns, uniqueness: .goal,
            budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.turnCount, "\(level.id)")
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
            var indices: [String] = []
            for value in entry.target.indices { indices.append(String(value)) }
            text += "\(entry.level.fingerprint) \(entry.turnCount) \(indices.joined(separator: ","))\n"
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
        let freshBytes: Data = Curriculum(id: catalog.id, seed: catalog.seed, entries: fresh, rejections: [:]).encoded()
        let storedBytes: Data = Curriculum(id: catalog.id, seed: catalog.seed, entries: stored,
                                           rejections: [:]).encoded()
        #expect(freshBytes == storedBytes, "band \(band) differs from a fresh compile")
        if freshBytes != storedBytes {
            let partial: String = Curriculum(id: catalog.id, seed: catalog.seed, entries: fresh, rejections: [:]).digest
            print("PROBE curriculum-band-mismatch \(band) \(partial)")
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
        let stored: Data = try Curriculum.resourceData()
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
            let shape: PrismBandShape = standard.shapes[band]
            let first: PrismRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
            let second: PrismRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
            #expect(first != nil && second != nil, "band \(band)")
            #expect(first != second, "band \(band): another seed draws the same first recipe")
            for position in 0..<Manifest.authoredPerBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                let recipe: PrismRecipe = other.authored[band * Manifest.authoredPerBand + position]
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
            }
        }
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [PrismRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    continue
                }
                let recipe: PrismRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                #expect((entry.note ?? "").count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.budget == min(50, entry.turnCount + recipe.slack), "\(entry.level.id)")
                #expect(entry.level.startSettings != entry.target, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for (idea, index) in Self.introductions {
            #expect(catalog.entries[index].idea == idea, "\(idea) is introduced at \(index)")
        }
        for entry in catalog.entries {
            let used: Set<PrismIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.oneChord), "\(entry.level.id)")
            for idea in used where idea != .practice {
                let introduced: Int = Self.introductions[idea] ?? Int.max
                #expect(introduced <= entry.index, "\(entry.level.id) uses \(idea) before \(introduced)")
            }
            if let idea = entry.idea {
                let taught: PrismIdea = idea == .practice ? Self.bandIdeas[entry.band] : idea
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
            let shape: PrismBandShape = Manifest.standard.shapes[band]
            for value in turns { #expect(shape.turns.contains(value), "band \(band) turns \(value)") }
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
        var seeds: [UInt64] = []
        var bands: [Int] = []
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            #expect(palettes.contains(entry.palette), "\(entry.level.id) palette \(entry.palette)")
            #expect(Set(entry.variety.keys) == Set(Self.varietyRanges.keys), "\(entry.level.id)")
            for (name, range) in Self.varietyRanges {
                let value: Double = entry.variety[name] ?? .nan
                #expect(range.contains(value), "\(entry.level.id) \(name) \(value)")
            }
            seeds.append(SeedDerivation.derive(catalog.seed, index: UInt64(i)))
            bands.append(i / Manifest.perBand)
        }
        let spec: VarietySpec = Compiler.varietySpec
        #expect(spec.palettes == Self.paletteOrder)
        let planned: [LevelVariety] = LevelVarietyPlanner.plan(spec, seeds: seeds, bands: bands)
        #expect(planned.count == catalog.entries.count)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007)

    @Test func refusalsCarryTheReasonCode() {
        let standard: Manifest = Manifest.standard
        var shapes4: [PrismBandShape] = standard.shapes
        shapes4.removeLast()
        var authored9: [PrismRecipe] = standard.authored
        authored9.removeLast()
        var longNote: [PrismRecipe] = standard.authored
        longNote[0] = Self.renoted(longNote[0], note: String(repeating: "n", count: 81))
        var noAttempts: [PrismBandShape] = standard.shapes
        noAttempts[0] = Self.reshaped(noAttempts[0], turns: noAttempts[0].turns, attempts: 0)
        var longTurns: [PrismBandShape] = standard.shapes
        longTurns[1] = Self.reshaped(longTurns[1], turns: 3...31, attempts: longTurns[1].attempts)
        var startSolves: [PrismRecipe] = standard.authored
        var starts: [Int] = []
        for prism in startSolves[2].prisms { starts.append(prism.start) }
        startSolves[2] = Self.rebuilt(startSolves[2], target: PrismSettings(indices: starts))
        var missingPrism: [PrismRecipe] = standard.authored
        let badVoices: [SpectralVoice] = [SpectralVoice(source: 5, path: [0]), SpectralVoice(source: 4, path: [1]),
                                          SpectralVoice(source: 0, path: [7])]
        missingPrism[0] = Self.rebuilt(missingPrism[0], voices: badVoices)

        let empty: Curriculum = Curriculum(id: "refusal", seed: 1, entries: [], rejections: [:])
        let text: String = String(decoding: empty.encoded(), as: UTF8.self)
        let schemaTwo: Data = Data(text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2").utf8)
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: Data = Data(text.replacingOccurrences(of: empty.digest, with: zeros).utf8)
        let malformed: Data = Data("{\"schema\":1,\"entries\":[".utf8)
        let placeholder: Data = Data("{}\n".utf8)

        var cases: [(PrismCurriculumError?, PrismCurriculumError)] = []
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "Prism_Symphony", seed: 1, shapes: standard.shapes, authored: standard.authored)
        }, .manifest("id")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "prism-symphony", seed: 1, shapes: shapes4, authored: standard.authored)
        }, .manifest("shapes")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "prism-symphony", seed: 1, shapes: standard.shapes, authored: authored9)
        }, .manifest("authored")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "prism-symphony", seed: 1, shapes: standard.shapes, authored: longNote)
        }, .recipe(index: 0, reason: "note")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "prism-symphony", seed: 1, shapes: noAttempts, authored: standard.authored)
        }, .shape(band: 0, reason: "attempts")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "prism-symphony", seed: 1, shapes: longTurns, authored: standard.authored)
        }, .shape(band: 1, reason: "turns")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "prism-symphony", seed: 1, shapes: standard.shapes, authored: startSolves)
        }, .recipe(index: 2, reason: "start")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: "prism-symphony", seed: 1, shapes: standard.shapes, authored: missingPrism)
        }, .recipe(index: 0, reason: "voices")))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in _ = try Curriculum.decode(schemaTwo) },
                      .schema(2)))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in _ = try Curriculum.decode(tampered) },
                      .digest))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in _ = try Curriculum.decode(malformed) },
                      .resource))
        cases.append((Self.refusal { () throws(PrismCurriculumError) in _ = try Curriculum.decode(placeholder) },
                      .resource))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g03.curriculum")
        }
        let accepted: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// An authored recipe that passes the manifest but not the compiler's checks refuses the whole band: the band-3
    /// neighbours level without its listed pair has 3 solving settings (research D7).
    @Test func failingAuthoredRecipeRefusesTheBand() throws {
        let standard: Manifest = Manifest.standard
        var authored: [PrismRecipe] = standard.authored
        let noPairs: [NeighbourPair] = []
        authored[4] = Self.rebuilt(authored[4], neighbours: noPairs)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 2)
        }
        #expect(found == .recipe(index: 4, reason: "ambiguous"))
        #expect(found?.reasonCode == "r3-g03.curriculum")
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [PrismBandShape] = standard.shapes
        // Two prisms of 4 transfers are at most 4 turns from any target, so 25 … 30 turns cannot be accepted.
        shapes[0] = Self.reshaped(shapes[0], turns: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g03.curriculum")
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

    /// A geometry key repeated across bands refuses the whole compilation with the later level (T-R03G0303-020).
    @Test func crossBandDuplicateRefusesTheCatalog() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [PrismBandShape] = [PrismBandShape](repeating: standard.shapes[0], count: standard.shapes.count)
        var authored: [PrismRecipe] = standard.authored
        authored[Manifest.authoredPerBand] = authored[0]
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: authored)
        let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(found?.reasonCode == "r3-g03.curriculum")
        let expected: PrismCurriculumError = .exhausted(band: 1, level: Manifest.perBand,
                                                        rejections: ["duplicate": 1])
        #expect(found == expected, "found \(String(describing: found))")
    }

    @Test func extremeSeedsAreAccepted() {
        let zero: Manifest? = Self.reseeded(0)
        let largest: Manifest? = Self.reseeded(UInt64.max)
        #expect(zero?.seed == 0)
        #expect(largest?.seed == UInt64.max)
        #expect(Curriculum.hex(UInt64.max) == "ffffffffffffffff")
        #expect(Curriculum.hex(0) == "0000000000000000")
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "prism-symphony")
        #expect(standard.seed == 0x5052_4953_4D53_594D)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        let expectedNames: [String] = ["one-chord", "two-chords", "neighbours", "fixed-root", "new-chords"]
        #expect(names == expectedNames)
        // Spec clarification 2: adjustable (lists), fixed, shared, junctions, kinds, roots, pairs, turns, slack.
        let adjustable: [Int] = [2, 3, 4, 5, 6]
        let lists: [[Int]] = [[4], [5], [5], [5], [5]]
        let fixed: [ClosedRange<Int>] = [0...1, 0...2, 1...2, 1...3, 2...3]
        let shared: [ClosedRange<Int>] = [0...0, 0...1, 1...1, 1...2, 1...2]
        let junctions: [ClosedRange<Int>] = [1...1, 2...2, 2...3, 3...3, 3...4]
        let kindCounts: [Int] = [2, 3, 3, 4, 6]
        let roots: [ClosedRange<Int>] = [0...0, 0...0, 0...0, 1...1, 1...2]
        let pairs: [ClosedRange<Int>] = [0...0, 0...0, 0...2, 1...3, 2...4]
        let turns: [ClosedRange<Int>] = [2...4, 3...6, 4...8, 5...10, 6...12]
        let slack: [Int] = [4, 3, 3, 2, 2]
        let settings: [Int] = [16, 125, 625, 3_125, 15_625]
        for band in 0..<standard.shapes.count {
            let shape: PrismBandShape = standard.shapes[band]
            #expect(shape.adjustable == adjustable[band], "band \(band)")
            #expect(shape.listLengths == lists[band], "band \(band)")
            #expect(shape.fixed == fixed[band], "band \(band)")
            #expect(shape.shared == shared[band], "band \(band)")
            #expect(shape.junctions == junctions[band], "band \(band)")
            #expect(shape.kinds.count == kindCounts[band], "band \(band)")
            #expect(shape.fixedRoots == roots[band], "band \(band)")
            #expect(shape.pairs == pairs[band], "band \(band)")
            #expect(shape.turns == turns[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect((1...10_000).contains(shape.attempts), "band \(band)")
            var largest: Int = 1
            for _ in 0..<shape.adjustable { largest *= shape.listLengths.max() ?? 1 }
            #expect(largest == settings[band], "band \(band)")
            #expect(largest <= Manifest.maxSettings, "band \(band)")
        }
        let bandFour: [ChordKind] = [.major, .minor, .diminished, .suspended]
        #expect(standard.shapes[3].kinds == bandFour)
        #expect(standard.shapes[4].kinds == ChordKind.allCases)
        var ideas: [PrismIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [PrismIdea?] = [.oneChord, .turnBack, .twoChords, .sharedPrism, .neighbours, .practice,
                                      .fixedRoot, .practice, .newChords, .practice]
        #expect(ideas == expected)
        for recipe in standard.authored {
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
        }
    }
}
